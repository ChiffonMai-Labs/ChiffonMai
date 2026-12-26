import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 「下次想玩」队列。每条记录都有自己的 occurrenceId，因此允许同一首歌重复加入。
class NextPlayQueueStore extends ChangeNotifier {
  static final instance = NextPlayQueueStore._();
  NextPlayQueueStore._();
  static const _key = 'next_play_queue_v1';

  List<NextPlayEntry> _items = const [];
  Set<String> _songIds = const {};
  List<NextPlayEntry> get _entries => _items;
  set _entries(List<NextPlayEntry> value) {
    _items = value;
    _songIds = {for (final entry in value) entry.songId};
  }

  bool containsSong(String songId) => _songIds.contains(songId);

  Future<void>? _loading;
  Future<void>? _writing;

  List<NextPlayEntry> get entries => List.unmodifiable(_entries);

  Future<void> flush() async {
    await _writing;
  }

  Future<void> reload() async {
    await _writing;
    await _loading;
    _loading = null;
    _entries = const [];
    await ensureLoaded();
    notifyListeners();
  }

  // 首次加载完成后复用内存队列，备份恢复通过 reload 显式重读。
  Future<void> ensureLoaded() => _loading ??= _load().catchError((Object error) {
        _loading = null;
        throw error;
      });

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return;
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        final parsed = <NextPlayEntry>[];
        for (final item in list) {
          if (item is Map) {
            final entry = NextPlayEntry.tryParse(item);
            if (entry != null) parsed.add(entry);
          }
        }
        _entries = parsed;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('读取下次想玩队列失败: $e');
    }
  }

  Future<void> add({
    required String songId,
    required String title,
    String artist = '',
    String? type,
    int? coverId,
    List<int> difficultyIndices = const [],
    String note = '',
    int count = 1,
    double? targetAchievement,
    double? initialAchievement,
    Map<int, double> initialAchievements = const {},
  }) async {
    await ensureLoaded();
    final entries = <NextPlayEntry>[];
    for (var i = 0; i < count.clamp(1, 99); i++) {
      entries.add(NextPlayEntry(
        occurrenceId:
            '${DateTime.now().microsecondsSinceEpoch}_${_entries.length + i}',
        songId: songId,
        title: title,
        artist: artist,
        type: type,
        coverId: coverId,
        difficultyIndices: difficultyIndices,
        note: note,
        targetAchievement: targetAchievement,
        initialAchievement: initialAchievement,
        initialAchievements: initialAchievements,
      ));
    }
    _entries = [..._entries, ...entries];
    notifyListeners();
    await _save();
  }

  /// 推荐页批量补齐缺少的歌曲，保留原队列中同曲的多次安排。
  Future<int> addMissingSongs(
    Iterable<({
      String songId,
      String title,
      String artist,
      String? type,
      List<int> difficultyIndices,
    })> songs,
  ) async {
    await ensureLoaded();
    final seen = {..._songIds};
    final added = <NextPlayEntry>[];
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    for (final song in songs) {
      if (!seen.add(song.songId)) continue;
      added.add(NextPlayEntry(
        occurrenceId: '${timestamp}_${_entries.length + added.length}',
        songId: song.songId,
        title: song.title,
        artist: song.artist,
        type: song.type,
        difficultyIndices: song.difficultyIndices,
      ));
    }
    if (added.isEmpty) return 0;
    _entries = [..._entries, ...added];
    notifyListeners();
    await _save();
    return added.length;
  }

  Future<void> remove(String occurrenceId) async {
    await ensureLoaded();
    final next = _entries.where((e) => e.occurrenceId != occurrenceId).toList();
    if (next.length == _entries.length) return;
    await _saveEdit(next);
  }

  /// 更新指定条目的难度、目标达成率、初始基准成绩与备注，保留原队列顺序和曲目信息。
  Future<void> update(
    String occurrenceId, {
    required List<int> difficultyIndices,
    required String note,
    required double? targetAchievement,
    double? initialAchievement,
    Map<int, double>? initialAchievements,
  }) async {
    await ensureLoaded();
    final idx = _entries.indexWhere((e) => e.occurrenceId == occurrenceId);
    if (idx < 0) return;
    final old = _entries[idx];
    final next = [..._entries];
    next[idx] = NextPlayEntry(
      occurrenceId: old.occurrenceId,
      songId: old.songId,
      title: old.title,
      artist: old.artist,
      type: old.type,
      coverId: old.coverId,
      difficultyIndices: difficultyIndices,
      note: note,
      targetAchievement: targetAchievement,
      initialAchievement: targetAchievement == null ? null : initialAchievement,
      initialAchievements: targetAchievement == null
          ? const {}
          : (initialAchievements ?? const {}),
    );
    await _saveEdit(next);
  }

  /// 按指定位置插回条目（用于左滑移出后的撤销恢复，按 occurrenceId 去重）。
  Future<void> insertAt(int index, NextPlayEntry entry) async {
    await ensureLoaded();
    if (_entries.any((e) => e.occurrenceId == entry.occurrenceId)) return;
    final next = [..._entries];
    final safeIndex = index.clamp(0, next.length).toInt();
    next.insert(safeIndex, entry);
    await _saveEdit(next);
  }

  Future<void> _saveEdit(List<NextPlayEntry> next) async {
    final previous = _entries;
    _entries = next;
    notifyListeners();
    try {
      await _save();
    } catch (_) {
      // 写入期间若已有后续操作，不能用旧快照覆盖新队列。
      if (identical(_entries, next)) {
        _entries = previous;
        notifyListeners();
      }
      rethrow;
    }
  }

  /// 按曲目 ID 批量移出队列中对应的所有记录，返回被移出的唯一曲目数量。
  Future<int> removeBySongIds(Iterable<String> songIds) async {
    final targetIds = songIds.toSet();
    if (targetIds.isEmpty) return 0;
    await ensureLoaded();
    final removedIds = <String>{};
    final remaining = <NextPlayEntry>[];
    for (final entry in _entries) {
      if (targetIds.contains(entry.songId)) {
        removedIds.add(entry.songId);
      } else {
        remaining.add(entry);
      }
    }
    if (removedIds.isEmpty) return 0;
    _entries = remaining;
    notifyListeners();
    await _save();
    return removedIds.length;
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    await ensureLoaded();
    if (oldIndex < 0 || oldIndex >= _entries.length) return;
    if (newIndex > oldIndex) newIndex--;
    newIndex = newIndex.clamp(0, _entries.length - 1).toInt();
    final next = [..._entries];
    final item = next.removeAt(oldIndex);
    next.insert(newIndex, item);
    _entries = next;
    notifyListeners();
    await _save();
  }

  Future<void> _save() async {
    final snapshot = jsonEncode([for (final e in _entries) e.toJson()]);
    final previous = _writing ?? Future<void>.value();
    // 本次失败仍交给调用方处理，后续写入可继续执行。
    _writing = previous.catchError((Object _) {}).then((_) async {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(_key, snapshot)) {
        throw StateError('下次想玩队列写入失败');
      }
    });
    await _writing;
  }
}

class NextPlayEntry {
  final String occurrenceId;
  final String songId;
  final String title;
  final String artist;
  final String? type;
  final int? coverId;
  final List<int> difficultyIndices;
  final String note;
  final double? targetAchievement;
  final double? initialAchievement;
  final Map<int, double> initialAchievements;

  const NextPlayEntry({
    required this.occurrenceId,
    required this.songId,
    required this.title,
    required this.artist,
    this.type,
    this.coverId,
    this.difficultyIndices = const [],
    this.note = '',
    this.targetAchievement,
    this.initialAchievement,
    this.initialAchievements = const {},
  });

  double? initialAchievementFor(int? levelIndex) {
    if (levelIndex != null && initialAchievements.containsKey(levelIndex)) {
      return initialAchievements[levelIndex];
    }
    return initialAchievement;
  }

  Map<String, dynamic> toJson() => {
        'occurrenceId': occurrenceId,
        'songId': songId,
        'title': title,
        'artist': artist,
        if (type != null) 'type': type,
        if (coverId != null) 'coverId': coverId,
        'difficultyIndices': difficultyIndices,
        if (note.trim().isNotEmpty) 'note': note.trim(),
        if (targetAchievement != null) 'targetAchievement': targetAchievement,
        if (initialAchievement != null) 'initialAchievement': initialAchievement,
        if (initialAchievements.isNotEmpty)
          'initialAchievements': {
            for (final entry in initialAchievements.entries)
              '${entry.key}': entry.value,
          },
      };

  static NextPlayEntry? tryParse(Map item) {
    final occurrenceId = item['occurrenceId'];
    final songId = item['songId'];
    final title = item['title'];
    if (occurrenceId is! String || songId is! String || title is! String) {
      return null;
    }
    final parsedInitials = <int, double>{};
    final rawInitials = item['initialAchievements'];
    if (rawInitials is Map) {
      for (final entry in rawInitials.entries) {
        final key = int.tryParse('${entry.key}');
        final val = entry.value;
        if (key != null && val is num) {
          parsedInitials[key] = val.toDouble();
        }
      }
    }
    return NextPlayEntry(
      occurrenceId: occurrenceId,
      songId: songId,
      title: title,
      artist: item['artist'] is String ? item['artist'] as String : '',
      type: item['type'] is String ? item['type'] as String : null,
      coverId: item['coverId'] is int ? item['coverId'] as int : null,
      difficultyIndices: item['difficultyIndices'] is List
          ? (item['difficultyIndices'] as List)
              .whereType<num>()
              .map((e) => e.toInt())
              .toList()
          : const [],
      note: item['note'] is String ? item['note'] as String : '',
      targetAchievement: item['targetAchievement'] is num
          ? (item['targetAchievement'] as num).toDouble()
          : null,
      initialAchievement: item['initialAchievement'] is num
          ? (item['initialAchievement'] as num).toDouble()
          : null,
      initialAchievements: parsedInitials,
    );
  }
}
