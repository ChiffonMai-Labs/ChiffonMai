import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../entity/Score/FriendComparisonResult.dart';
import '../Account/AccountStore.dart';

class RivalChartScore {
  final double achievements;
  final int dxScore, ra;
  final String rate, fc, fs;

  const RivalChartScore(
      {required this.achievements,
      required this.dxScore,
      required this.ra,
      required this.rate,
      required this.fc,
      required this.fs});

  factory RivalChartScore.fromJson(Map<String, dynamic> json) =>
      RivalChartScore(
          achievements: (json['achievements'] as num).toDouble(),
          dxScore: json['dxScore'],
          ra: json['ra'],
          rate: json['rate'],
          fc: json['fc'],
          fs: json['fs']);

  Map<String, dynamic> toJson() => {
        'achievements': achievements,
        'dxScore': dxScore,
        'ra': ra,
        'rate': rate,
        'fc': fc,
        'fs': fs
      };
}

class SavedRivalProfile {
  final String id, friendId, friendSourceKey, nickname;
  final int rating, updatedAtMs, chartCount;
  final bool enabled;
  final Map<String, RivalChartScore> scores;

  SavedRivalProfile(
      {required this.id,
      required this.friendId,
      required this.friendSourceKey,
      required this.nickname,
      required this.rating,
      required this.updatedAtMs,
      required this.enabled,
      required this.chartCount,
      required Map<String, RivalChartScore> scores})
      : scores = Map.unmodifiable(scores);

  factory SavedRivalProfile.fromJson(Map<String, dynamic> json) =>
      SavedRivalProfile(
          id: json['id'],
          friendId: json['friendId'],
          friendSourceKey: json['friendSourceKey'],
          nickname: json['nickname'],
          rating: json['rating'],
          updatedAtMs: json['updatedAtMs'],
          enabled: json['enabled'],
          chartCount: json['chartCount'],
          scores: (json['scores'] as Map<String, dynamic>)
              .map((k, v) => MapEntry(k, RivalChartScore.fromJson(v))));

  Map<String, dynamic> toJson() => {
        'id': id,
        'friendId': friendId,
        'friendSourceKey': friendSourceKey,
        'nickname': nickname,
        'rating': rating,
        'updatedAtMs': updatedAtMs,
        'enabled': enabled,
        'chartCount': chartCount,
        'scores': scores.map((k, v) => MapEntry(k, v.toJson()))
      };

  SavedRivalProfile copyWith(
          {String? id,
          String? friendId,
          String? friendSourceKey,
          String? nickname,
          int? rating,
          int? updatedAtMs,
          bool? enabled,
          int? chartCount,
          Map<String, RivalChartScore>? scores}) =>
      SavedRivalProfile(
          id: id ?? this.id,
          friendId: friendId ?? this.friendId,
          friendSourceKey: friendSourceKey ?? this.friendSourceKey,
          nickname: nickname ?? this.nickname,
          rating: rating ?? this.rating,
          updatedAtMs: updatedAtMs ?? this.updatedAtMs,
          enabled: enabled ?? this.enabled,
          chartCount: chartCount ?? scores?.length ?? this.chartCount,
          scores: scores ?? this.scores);
}

class RivalChartMatch {
  final String rivalId, friendId, friendSourceKey, nickname;
  final int rating, updatedAtMs;
  final RivalChartScore score;
  const RivalChartMatch(
      {required this.rivalId,
      required this.friendId,
      required this.friendSourceKey,
      required this.nickname,
      required this.rating,
      required this.updatedAtMs,
      required this.score});
}

class RivalSnapshotStore {
  RivalSnapshotStore._();
  static final instance = RivalSnapshotStore._();
  static const int maxRivals = 5;
  final ValueNotifier<int> revision = ValueNotifier<int>(0);
  @visibleForTesting
  static String? debugDirectoryOverride;

  final _cache = <String, List<SavedRivalProfile>>{};
  Future<void> _tail = Future.value();

  // 将整个读改写过程排队，失败不阻塞后续操作。
  Future<T> _serial<T>(Future<T> Function() run) {
    final result = _tail.then((_) => run());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  Future<String> _key(String? accountKey) async {
    final raw = (accountKey ?? await AccountStore.accountKey()).trim();
    return raw.isEmpty ? 'default' : Uri.encodeComponent(raw);
  }

  Future<File> _file(String key) async {
    final root =
        debugDirectoryOverride ?? (await getApplicationSupportDirectory()).path;
    return File('$root/rivals/$key.json');
  }

  Future<List<SavedRivalProfile>> _load(String key) async {
    final cached = _cache[key];
    if (cached != null) return cached;
    final file = await _file(key);
    final profiles = <SavedRivalProfile>[];
    if (await file.exists()) {
      for (final item in jsonDecode(await file.readAsString()) as List) {
        profiles.add(SavedRivalProfile.fromJson(item));
      }
      profiles.sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
    }
    return _cache[key] = List.unmodifiable(profiles);
  }

  Future<void> _write(String key, List<SavedRivalProfile> profiles) async {
    final file = await _file(key);
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(jsonEncode(profiles), flush: true);
    await tmp.rename(file.path);
    _cache[key] = List.unmodifiable(profiles);
    revision.value++;
  }

  Future<List<SavedRivalProfile>> listRivals({String? accountKey}) {
    final key = _key(accountKey);
    return _serial(() async => _load(await key));
  }

  Future<SavedRivalProfile> saveFromComparison(
      {required String friendId,
      required String friendSourceKey,
      required ComparisonResult comparison,
      bool enabled = true,
      String? accountKey}) {
    final pending = _key(accountKey);
    return _serial(() async {
      final key = await pending;
      final list = await _load(key);
      final id = '${friendSourceKey}_$friendId';
      final old = list.where((p) => p.id == id).firstOrNull;
      final scores = comparison.friendRecordsByKey
          .map((k, v) => MapEntry(k, RivalChartScore.fromJson(v)));
      final now = DateTime.now().millisecondsSinceEpoch;
      final latest = list.firstOrNull?.updatedAtMs ?? 0;
      final profile = SavedRivalProfile(
          id: id,
          friendId: friendId,
          friendSourceKey: friendSourceKey,
          nickname: comparison.friendNickname,
          rating: comparison.friendRating,
          updatedAtMs: now > latest ? now : latest + 1,
          enabled: old?.enabled ?? enabled,
          chartCount: scores.length,
          scores: scores);
      await _write(
          key, [profile, ...list.where((p) => p.id != id).take(maxRivals - 1)]);
      return profile;
    });
  }

  Future<void> _change(String id, String? accountKey, bool? enabled) {
    final pending = _key(accountKey);
    return _serial(() async {
      final key = await pending;
      final list = [...await _load(key)];
      final i = list.indexWhere((p) => p.id == id);
      if (i < 0 || list[i].enabled == enabled) return;
      if (enabled == null) {
        list.removeAt(i);
      } else {
        list[i] = list[i].copyWith(enabled: enabled);
      }
      await _write(key, list);
    });
  }

  Future<void> removeRival(String id, {String? accountKey}) =>
      _change(id, accountKey, null);
  Future<void> toggleRivalEnabled(String id, bool enabled,
          {String? accountKey}) =>
      _change(id, accountKey, enabled);

  Future<List<RivalChartMatch>> lookupChart(int songId, int levelIndex,
      {String? accountKey}) async {
    final chart = '${songId}_$levelIndex';
    return [
      for (final p in await listRivals(accountKey: accountKey))
        if (p.enabled && p.scores.containsKey(chart))
          RivalChartMatch(
              rivalId: p.id,
              friendId: p.friendId,
              friendSourceKey: p.friendSourceKey,
              nickname: p.nickname,
              rating: p.rating,
              updatedAtMs: p.updatedAtMs,
              score: p.scores[chart]!)
    ];
  }

  Future<void> clearCache() => _serial(() async {
        _cache.clear();
      });
}
