import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'ChartHistoryStore.dart';
import 'LxnsLocalHistory.dart';
import 'RecentPlayService.dart';

class ChartLastPlayEntry {
  final double achievements;
  final int? dxScore;
  final String? fc, fs, rate;
  final DateTime? playedAt;
  final String source;

  const ChartLastPlayEntry(
      {required this.achievements,
      this.dxScore,
      this.fc,
      this.fs,
      this.rate,
      this.playedAt,
      required this.source});

  int get _detail =>
      [dxScore, fc, fs, rate].where((v) => v != null && v != '').length;
}

class ChartLastPlayService {
  ChartLastPlayService._();
  static final instance = ChartLastPlayService._();

  @visibleForTesting
  Future<RecentPlayResult?> Function(String, RecentPlayMode)? debugRecentLoader;
  @visibleForTesting
  Future<List<LxnsRow>> Function(LxnsLocalHistory)? debugHistoryLoader;

  Future<List<ChartLastPlayEntry>> loadForChart(
      {required int songId,
      required int levelIndex,
      String? lxnsFriendCode,
      String? sourceKey,
      String? accountId,
      int limit = 10}) async {
    if (limit <= 0) return [];
    final entries = <ChartLastPlayEntry>[];
    Future<void> attempt(Future<void> Function() load) async {
      try {
        await load();
      } catch (_) {
        // 一份缓存损坏时仍展示其他来源。
      }
    }

    String? key;
    String? code = lxnsFriendCode?.trim();
    await attempt(() async {
      key = await ChartHistoryStore.storageKey(
          sourceKey: sourceKey, accountId: accountId);
      if (code == null && key!.startsWith('luoxue__')) {
        final encoded = key!.substring('luoxue__'.length);
        code = utf8.decode(base64Url.decode(base64Url.normalize(encoded)));
      }
    });

    void add(RecentPlayRecord r, String source, {bool missingDx = false}) {
      if (r.songId != songId ||
          r.levelIndex != levelIndex ||
          !r.achievements.isFinite) return;
      entries.add(ChartLastPlayEntry(
          achievements: r.achievements,
          dxScore: missingDx ? null : r.dxScore,
          fc: r.fc,
          fs: r.fs,
          rate: r.rate,
          playedAt: r.effectiveTime,
          source: source));
    }

    final friend = code;
    if (friend != null && RegExp(r'^[1-9]\d{0,19}$').hasMatch(friend)) {
      for (final mode in RecentPlayMode.values) {
        await attempt(() async {
          final result = await (debugRecentLoader ??
              RecentPlayService.instance.readLocalCache)(friend, mode);
          for (final record in result?.records ?? const <RecentPlayRecord>[]) {
            add(record, 'recent');
          }
        });
      }
      for (final history in [
        LxnsLocalHistory(friend, chart: (song: songId, level: levelIndex)),
        LxnsLocalHistory(friend, recent: true)
      ]) {
        await attempt(() async {
          final rows =
              await (debugHistoryLoader?.call(history) ?? history.read());
          for (final row in rows) {
            // 复用最近游玩的谱面编号偏移与时间解析。
            add(RecentPlayRecord.fromLxnsJson(row),
                history.recent ? 'recent' : 'lxns_history',
                missingDx: row['dx_score'] == null && row['dxScore'] == null);
          }
        });
      }
    }
    await attempt(() async {
      final events = await ChartHistoryStore.instance.chartEvents(
          songId, levelIndex,
          sourceKey: key ?? sourceKey, accountId: accountId);
      for (final e in events) {
        if (e.achievement.isFinite) {
          entries.add(ChartLastPlayEntry(
              achievements: e.achievement,
              dxScore: e.dxScore,
              playedAt: DateTime.fromMillisecondsSinceEpoch(e.tMs),
              source: e.manual ? 'manual' : 'local_history'));
        }
      }
    });
    return _select(entries, limit);
  }

  static List<ChartLastPlayEntry> _select(
      List<ChartLastPlayEntry> entries, int limit) {
    const order = ['recent', 'lxns_history', 'local_history', 'manual'];
    entries.sort((a, b) {
      final priority =
          order.indexOf(a.source).compareTo(order.indexOf(b.source));
      return priority != 0 ? priority : b._detail.compareTo(a._detail);
    });
    final groups = <(int?, int), Map<int?, ChartLastPlayEntry>>{};
    for (final e in entries) {
      final key = (
        e.playedAt?.millisecondsSinceEpoch == null
            ? null
            : e.playedAt!.millisecondsSinceEpoch ~/ 1000,
        (e.achievements * 10000).round()
      );
      final scores = groups[key] ??= {};
      // 缺失 DX 分时只合并一次，不能让两个不同的已知分数互相覆盖。
      if (e.dxScore == null && scores.isNotEmpty) continue;
      final unknown = scores.remove(null);
      scores.putIfAbsent(e.dxScore, () => unknown ?? e);
    }
    final result = groups.values.expand((g) => g.values).toList()
      ..sort((a, b) {
        final x = a.playedAt, y = b.playedAt;
        if (x == null) return y == null ? 0 : 1;
        return y == null ? -1 : y.compareTo(x);
      });
    return result.take(limit).toList();
  }
}
