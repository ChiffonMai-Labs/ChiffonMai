import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Account/AccountStore.dart';

/// 账号当前使用的「下次想玩」队列模式。
enum NextPlayQueueMode {
  /// 默认共用队列（所有未单独隔离的账号共享）。
  shared,

  /// 独立队列（当前仅此账号使用）。
  isolated,

  /// 联动共用（2 个及以上账号共同使用同一个非默认队列）。
  linked,
}

/// 独立队列唯一持有者离开当前队列时，原队列曲目的处理方式。
enum NextPlayBucketLeaveAction {
  /// 合并到目标队列（按曲目与设置去重）。
  mergeIntoTarget,

  /// 放弃并清空原独立队列。
  discardOld,
}

/// 非默认队列摘要信息，用于「队列归属」弹窗展示与联动选择。
class NextPlayBucketSummary {
  final String bucketId;
  final List<String> memberAccountKeys;
  final int entryCount;

  const NextPlayBucketSummary({
    required this.bucketId,
    required this.memberAccountKeys,
    required this.entryCount,
  });
}

/// 「下次想玩」队列。每条记录都有自己的 occurrenceId，因此允许同一首歌重复加入。
///
/// 存储模型（全部存于 SharedPreferences，天然纳入整机备份）：
/// - `next_play_queue_v1`：默认共用队列（`bucketId == 'shared'`），兼容旧版数据；
/// - `next_play_queue_bindings_v1`：`accountKey -> nonSharedBucketId` 直连映射表，
///   不保存指向 `'shared'` 的记录，避免指针链与环；
/// - `next_play_queue_v2_<bucketId>`：各独立 / 联动共用队列数据。
class NextPlayQueueStore extends ChangeNotifier {
  static final instance = NextPlayQueueStore._();
  NextPlayQueueStore._();

  static const String sharedBucketId = 'shared';
  static const String _legacyKey = 'next_play_queue_v1';
  static const String _bindingsKey = 'next_play_queue_bindings_v1';
  static const String _bucketPrefix = 'next_play_queue_v2_';

  /// 测试时替换当前账号键解析逻辑。
  @visibleForTesting
  Future<String> Function()? debugAccountKeyResolver;

  static String bucketPrefsKey(String bucketId) =>
      bucketId == sharedBucketId ? _legacyKey : '$_bucketPrefix$bucketId';

  static bool isNamedAccountKey(String accountKey) =>
      accountKey.contains('__');

  List<NextPlayEntry> _items = const [];
  Set<String> _songIds = const {};
  Map<String, String> _bindings = const {};
  String _activeAccountKey = '';
  String _activeBucketId = sharedBucketId;
  bool _loaded = false;
  int _loadGeneration = 0;
  int _copySeq = 0;

  Future<void>? _loading;
  Future<void> _tail = Future<void>.value();

  List<NextPlayEntry> get _entries => _items;
  set _entries(List<NextPlayEntry> value) {
    _items = value;
    _songIds = {for (final entry in value) entry.songId};
  }

  bool containsSong(String songId) => _songIds.contains(songId);

  List<NextPlayEntry> get entries => List.unmodifiable(_entries);

  String get activeAccountKey => _activeAccountKey;

  String get activeBucketId => _activeBucketId;

  Map<String, String> get bindings => Map.unmodifiable(_bindings);

  /// 串行执行所有磁盘读写与映射变更，单个任务失败不阻塞后续任务。
  Future<T> _serial<T>(Future<T> Function() run) {
    final result = _tail.then((_) => run());
    _tail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<String> _resolveAccountKey() async {
    final resolver = debugAccountKeyResolver;
    final raw = resolver != null
        ? await resolver()
        : await AccountStore.accountKey();
    return raw.trim();
  }

  String _bucketIdForAccountIn(
    String accountKey,
    Map<String, String> bindings,
  ) {
    if (!isNamedAccountKey(accountKey)) return sharedBucketId;
    final bound = bindings[accountKey];
    if (bound == null || bound.isEmpty || bound == sharedBucketId) {
      return sharedBucketId;
    }
    return bound;
  }

  String bucketIdForAccount(String accountKey) =>
      _bucketIdForAccountIn(accountKey.trim(), _bindings);

  List<String> _membersOfBucketIn(
    String bucketId,
    Map<String, String> bindings,
  ) {
    if (bucketId == sharedBucketId) return const [];
    final members = <String>[
      for (final entry in bindings.entries)
        if (entry.value == bucketId) entry.key,
    ]..sort();
    return members;
  }

  List<String> membersOfBucket(String bucketId) =>
      List.unmodifiable(_membersOfBucketIn(bucketId, _bindings));

  NextPlayQueueMode modeForAccount(String accountKey) {
    final bucketId = bucketIdForAccount(accountKey);
    if (bucketId == sharedBucketId) return NextPlayQueueMode.shared;
    final count = _membersOfBucketIn(bucketId, _bindings).length;
    return count > 1 ? NextPlayQueueMode.linked : NextPlayQueueMode.isolated;
  }

  Future<void> flush() => _tail;

  @visibleForTesting
  void resetForTest() {
    _items = const [];
    _songIds = const {};
    _bindings = const {};
    _activeAccountKey = '';
    _activeBucketId = sharedBucketId;
    _loaded = false;
    _loading = null;
    _tail = Future<void>.value();
    _loadGeneration = 0;
    _copySeq = 0;
    debugAccountKeyResolver = null;
  }

  /// 首次加载完成后复用内存队列；切换账号或备份恢复请使用对应重载方法。
  Future<void> ensureLoaded() {
    if (_loaded) return Future<void>.value();
    return _loading ??= _serial(() => _loadCurrentAccountUnlocked())
        .catchError((Object error) {
      _loading = null;
      throw error;
    });
  }

  /// 切号或账号初始化完成后重新解析并加载当前账号对应的队列。
  Future<void> activateForCurrentAccount() {
    final gen = ++_loadGeneration;
    return _serial(() async {
      await _loadCurrentAccountUnlocked(expectedGeneration: gen);
    });
  }

  /// 备份恢复后强制清空旧内存态并按恢复后的当前账号重新读取。
  Future<void> reload() {
    final gen = ++_loadGeneration;
    _loading = null;
    return _serial(() async {
      await _loadCurrentAccountUnlocked(
        expectedGeneration: gen,
        alwaysNotify: true,
      );
    });
  }

  Future<void> _loadCurrentAccountUnlocked({
    int? expectedGeneration,
    bool alwaysNotify = false,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final accountKey = await _resolveAccountKey();
    final bindings = _readBindingsFromPrefs(prefs);
    final bucketId = _bucketIdForAccountIn(accountKey, bindings);
    final parsed = _readBucketFromPrefs(prefs, bucketId);
    if (expectedGeneration != null && expectedGeneration != _loadGeneration) {
      return;
    }
    _activeAccountKey = accountKey;
    _bindings = bindings;
    _activeBucketId = bucketId;
    _entries = parsed;
    _loaded = true;
    if (alwaysNotify || expectedGeneration != null || parsed.isNotEmpty) {
      notifyListeners();
    }
  }

  Future<int> entryCountForBucket(String bucketId) async {
    await ensureLoaded();
    return _serial(() async {
      if (bucketId == _activeBucketId) return _entries.length;
      final prefs = await SharedPreferences.getInstance();
      return _readBucketFromPrefs(prefs, bucketId).length;
    });
  }

  /// 读取指定账号对应的队列快照（不改变当前活跃队列状态）。
  Future<List<NextPlayEntry>> entriesForAccount(String accountKey) async {
    await ensureLoaded();
    return _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final bindings = _readBindingsFromPrefs(prefs);
      final bucketId = _bucketIdForAccountIn(accountKey.trim(), bindings);
      if (bucketId == _activeBucketId) {
        return List.unmodifiable(_entries);
      }
      return List.unmodifiable(_readBucketFromPrefs(prefs, bucketId));
    });
  }

  /// 列出全部非默认（独立或联动共用）队列及其成员与曲目数。
  Future<List<NextPlayBucketSummary>> listNonSharedBuckets() async {
    await ensureLoaded();
    return _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final bindings = _readBindingsFromPrefs(prefs);
      final grouped = <String, List<String>>{};
      for (final entry in bindings.entries) {
        if (entry.value == sharedBucketId || entry.value.isEmpty) continue;
        grouped.putIfAbsent(entry.value, () => <String>[]).add(entry.key);
      }
      final bucketIds = grouped.keys.toList()..sort();
      return [
        for (final bucketId in bucketIds)
          NextPlayBucketSummary(
            bucketId: bucketId,
            memberAccountKeys: (grouped[bucketId]!..sort()),
            entryCount: bucketId == _activeBucketId
                ? _entries.length
                : _readBucketFromPrefs(prefs, bucketId).length,
          ),
      ];
    });
  }

  /// 将指定账号切换到新的独立队列。
  Future<String> isolateAccount({
    String? accountKey,
    bool copyCurrentEntries = false,
  }) async {
    await ensureLoaded();
    return _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final targetAccount = (accountKey ?? await _resolveAccountKey()).trim();
      if (!isNamedAccountKey(targetAccount)) {
        throw StateError('未绑定具名账号，无法启用独立队列');
      }
      final bindings = _readBindingsFromPrefs(prefs);
      final oldBucket = _bucketIdForAccountIn(targetAccount, bindings);
      if (oldBucket != sharedBucketId &&
          _membersOfBucketIn(oldBucket, bindings).length == 1) {
        return oldBucket;
      }

      final newBucket = _allocateNewBucketId(targetAccount, bindings);
      final nextEntries = copyCurrentEntries
          ? _cloneEntriesWithFreshIds(
              oldBucket == _activeBucketId
                  ? _entries
                  : _readBucketFromPrefs(prefs, oldBucket),
            )
          : <NextPlayEntry>[];

      // 先落盘目标队列数据，再更新绑定映射，避免出现悬空引用。
      await _writeBucketToPrefs(prefs, newBucket, nextEntries);
      final nextBindings = Map<String, String>.from(bindings)
        ..[targetAccount] = newBucket;
      await _writeBindingsToPrefs(prefs, nextBindings);
      await _gcIfOrphaned(prefs, oldBucket, nextBindings);

      _bindings = nextBindings;
      if (targetAccount == _activeAccountKey) {
        _activeBucketId = newBucket;
        _entries = nextEntries;
      }
      notifyListeners();
      return newBucket;
    });
  }

  /// 将指定账号切回默认共用队列。
  Future<void> switchAccountToShared({
    String? accountKey,
    NextPlayBucketLeaveAction leaveAction =
        NextPlayBucketLeaveAction.mergeIntoTarget,
  }) async {
    await ensureLoaded();
    await _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final targetAccount = (accountKey ?? await _resolveAccountKey()).trim();
      if (!isNamedAccountKey(targetAccount)) return;
      final bindings = _readBindingsFromPrefs(prefs);
      final oldBucket = _bucketIdForAccountIn(targetAccount, bindings);
      if (oldBucket == sharedBucketId) return;

      final isSoleOwner = _membersOfBucketIn(oldBucket, bindings).length == 1;
      List<NextPlayEntry>? mergedTargetEntries;
      if (isSoleOwner &&
          leaveAction == NextPlayBucketLeaveAction.mergeIntoTarget) {
        final oldEntries = oldBucket == _activeBucketId
            ? _entries
            : _readBucketFromPrefs(prefs, oldBucket);
        final sharedEntries = _activeBucketId == sharedBucketId
            ? _entries
            : _readBucketFromPrefs(prefs, sharedBucketId);
        mergedTargetEntries = _mergeEntries(sharedEntries, oldEntries);
        await _writeBucketToPrefs(prefs, sharedBucketId, mergedTargetEntries);
      }

      final nextBindings = Map<String, String>.from(bindings)
        ..remove(targetAccount);
      await _writeBindingsToPrefs(prefs, nextBindings);
      await _gcIfOrphaned(prefs, oldBucket, nextBindings);

      _bindings = nextBindings;
      if (targetAccount == _activeAccountKey) {
        _activeBucketId = sharedBucketId;
        _entries =
            mergedTargetEntries ?? _readBucketFromPrefs(prefs, sharedBucketId);
      } else if (_activeBucketId == sharedBucketId &&
          mergedTargetEntries != null) {
        _entries = mergedTargetEntries;
      }
      notifyListeners();
    });
  }

  /// 将指定账号联动到已存在的目标队列。
  Future<void> linkAccountToBucket(
    String targetBucketId, {
    String? accountKey,
    NextPlayBucketLeaveAction leaveAction =
        NextPlayBucketLeaveAction.mergeIntoTarget,
  }) async {
    if (targetBucketId == sharedBucketId) {
      await switchAccountToShared(
        accountKey: accountKey,
        leaveAction: leaveAction,
      );
      return;
    }
    await ensureLoaded();
    await _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final sourceAccount = (accountKey ?? await _resolveAccountKey()).trim();
      if (!isNamedAccountKey(sourceAccount)) {
        throw StateError('未绑定具名账号，无法联动共用队列');
      }
      final bindings = _readBindingsFromPrefs(prefs);
      if (!bindings.values.contains(targetBucketId)) {
        throw StateError('目标队列不存在');
      }
      final oldBucket = _bucketIdForAccountIn(sourceAccount, bindings);
      if (oldBucket == targetBucketId) return;

      final isSoleOwner = oldBucket != sharedBucketId &&
          _membersOfBucketIn(oldBucket, bindings).length == 1;
      List<NextPlayEntry>? mergedTargetEntries;
      if (isSoleOwner &&
          leaveAction == NextPlayBucketLeaveAction.mergeIntoTarget) {
        final oldEntries = oldBucket == _activeBucketId
            ? _entries
            : _readBucketFromPrefs(prefs, oldBucket);
        final targetEntries = targetBucketId == _activeBucketId
            ? _entries
            : _readBucketFromPrefs(prefs, targetBucketId);
        mergedTargetEntries = _mergeEntries(targetEntries, oldEntries);
        await _writeBucketToPrefs(prefs, targetBucketId, mergedTargetEntries);
      }

      final nextBindings = Map<String, String>.from(bindings)
        ..[sourceAccount] = targetBucketId;
      await _writeBindingsToPrefs(prefs, nextBindings);
      await _gcIfOrphaned(prefs, oldBucket, nextBindings);

      _bindings = nextBindings;
      if (sourceAccount == _activeAccountKey) {
        _activeBucketId = targetBucketId;
        _entries =
            mergedTargetEntries ?? _readBucketFromPrefs(prefs, targetBucketId);
      } else if (_activeBucketId == targetBucketId &&
          mergedTargetEntries != null) {
        _entries = mergedTargetEntries;
      }
      notifyListeners();
    });
  }

  /// 账号被彻底移除时解绑；仅在该账号独享非默认队列时清理对应存储。
  Future<void> onAccountRemoved(String accountKey) {
    final normalized = accountKey.trim();
    if (normalized.isEmpty) return Future<void>.value();
    return _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final bindings = _readBindingsFromPrefs(prefs);
      if (!bindings.containsKey(normalized)) return;
      final oldBucket = bindings[normalized]!;
      final nextBindings = Map<String, String>.from(bindings)
        ..remove(normalized);
      await _writeBindingsToPrefs(prefs, nextBindings);
      await _gcIfOrphaned(prefs, oldBucket, nextBindings);

      _bindings = nextBindings;
      if (_loaded) {
        if (normalized == _activeAccountKey) {
          _activeBucketId = sharedBucketId;
          _entries = _readBucketFromPrefs(prefs, sharedBucketId);
        }
        notifyListeners();
      }
    });
  }

  /// 按 occurrenceId 在当前队列或其他队列中移出对应条目（供小组件「打完」回写使用）。
  Future<bool> removeByOccurrenceIdAcrossBuckets(String occurrenceId) async {
    await ensureLoaded();
    if (_entries.any((e) => e.occurrenceId == occurrenceId)) {
      await remove(occurrenceId);
      return true;
    }
    return _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      final bindings = _readBindingsFromPrefs(prefs);
      final candidateBuckets = <String>{
        sharedBucketId,
        ...bindings.values,
      }..remove(_activeBucketId);
      for (final bucketId in candidateBuckets) {
        final list = _readBucketFromPrefs(prefs, bucketId);
        final next =
            list.where((e) => e.occurrenceId != occurrenceId).toList();
        if (next.length != list.length) {
          await _writeBucketToPrefs(prefs, bucketId, next);
          return true;
        }
      }
      return false;
    });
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
    final targetBucket = _activeBucketId;
    final entries = <NextPlayEntry>[];
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    for (var i = 0; i < count.clamp(1, 99); i++) {
      entries.add(NextPlayEntry(
        occurrenceId: '${timestamp}_${_entries.length + i}',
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
    final next = [..._entries, ...entries];
    _entries = next;
    notifyListeners();
    await _saveSnapshot(targetBucket, next);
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
    final targetBucket = _activeBucketId;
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
    final next = [..._entries, ...added];
    _entries = next;
    notifyListeners();
    await _saveSnapshot(targetBucket, next);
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
    final targetBucket = _activeBucketId;
    final previous = _entries;
    _entries = next;
    notifyListeners();
    try {
      await _saveSnapshot(targetBucket, next);
    } catch (_) {
      // 写入期间若已有后续操作或已切换队列，不能用旧快照覆盖新队列。
      if (identical(_entries, next) && _activeBucketId == targetBucket) {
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
    final targetBucket = _activeBucketId;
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
    await _saveSnapshot(targetBucket, remaining);
    return removedIds.length;
  }

  Future<void> reorder(int oldIndex, int newIndex) async {
    await ensureLoaded();
    if (oldIndex < 0 || oldIndex >= _entries.length) return;
    if (newIndex > oldIndex) newIndex--;
    newIndex = newIndex.clamp(0, _entries.length - 1).toInt();
    final targetBucket = _activeBucketId;
    final next = [..._entries];
    final item = next.removeAt(oldIndex);
    next.insert(newIndex, item);
    _entries = next;
    notifyListeners();
    await _saveSnapshot(targetBucket, next);
  }

  Future<void> _saveSnapshot(
    String targetBucketId,
    List<NextPlayEntry> entriesSnapshot,
  ) {
    final snapshot = jsonEncode([for (final e in entriesSnapshot) e.toJson()]);
    return _serial(() async {
      final prefs = await SharedPreferences.getInstance();
      if (!await prefs.setString(bucketPrefsKey(targetBucketId), snapshot)) {
        throw StateError('下次想玩队列写入失败');
      }
    });
  }

  String _freshOccurrenceId() =>
      '${DateTime.now().microsecondsSinceEpoch}_c${++_copySeq}';

  String _allocateNewBucketId(
    String accountKey,
    Map<String, String> bindings,
  ) {
    final used = bindings.values.toSet();
    final base = 'acct_$accountKey';
    if (!used.contains(base)) return base;
    while (true) {
      final candidate =
          '${base}_${DateTime.now().microsecondsSinceEpoch}_${++_copySeq}';
      if (!used.contains(candidate)) return candidate;
    }
  }

  List<NextPlayEntry> _cloneEntriesWithFreshIds(List<NextPlayEntry> source) => [
        for (var i = 0; i < source.length; i++)
          source[i]._copyWithOccurrenceId('${_freshOccurrenceId()}_$i'),
      ];

  String _logicalKey(NextPlayEntry e) {
    final diffs = [...e.difficultyIndices]..sort();
    return '${e.songId}|${diffs.join(",")}|${e.targetAchievement ?? ""}|${e.note.trim()}';
  }

  List<NextPlayEntry> _mergeEntries(
    List<NextPlayEntry> target,
    List<NextPlayEntry> incoming,
  ) {
    final result = [...target];
    final seenLogical = {for (final e in target) _logicalKey(e)};
    final seenOccurrence = {for (final e in target) e.occurrenceId};
    for (final entry in incoming) {
      if (!seenLogical.add(_logicalKey(entry))) continue;
      final occId = seenOccurrence.contains(entry.occurrenceId)
          ? _freshOccurrenceId()
          : entry.occurrenceId;
      seenOccurrence.add(occId);
      result.add(entry._copyWithOccurrenceId(occId));
    }
    return result;
  }

  Map<String, String> _readBindingsFromPrefs(SharedPreferences prefs) {
    final raw = prefs.getString(_bindingsKey);
    if (raw == null || raw.isEmpty) return <String, String>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return <String, String>{};
      final parsed = <String, String>{};
      decoded.forEach((key, value) {
        if (key is! String || value is! String) return;
        final trimmedKey = key.trim();
        final trimmedValue = value.trim();
        if (!isNamedAccountKey(trimmedKey)) return;
        if (trimmedValue.isEmpty || trimmedValue == sharedBucketId) return;
        parsed[trimmedKey] = trimmedValue;
      });
      return parsed;
    } catch (e) {
      debugPrint('读取下次想玩队列归属映射失败: $e');
      return <String, String>{};
    }
  }

  Future<void> _writeBindingsToPrefs(
    SharedPreferences prefs,
    Map<String, String> bindings,
  ) async {
    final cleaned = <String, String>{
      for (final entry in bindings.entries)
        if (isNamedAccountKey(entry.key) &&
            entry.value.isNotEmpty &&
            entry.value != sharedBucketId)
          entry.key: entry.value,
    };
    if (!await prefs.setString(_bindingsKey, jsonEncode(cleaned))) {
      throw StateError('下次想玩队列归属映射写入失败');
    }
  }

  List<NextPlayEntry> _readBucketFromPrefs(
    SharedPreferences prefs,
    String bucketId,
  ) {
    final raw = prefs.getString(bucketPrefsKey(bucketId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      final parsed = <NextPlayEntry>[];
      for (final item in list) {
        if (item is Map) {
          final entry = NextPlayEntry.tryParse(item);
          if (entry != null) parsed.add(entry);
        }
      }
      return parsed;
    } catch (e) {
      debugPrint('读取下次想玩队列失败($bucketId): $e');
      return const [];
    }
  }

  Future<void> _writeBucketToPrefs(
    SharedPreferences prefs,
    String bucketId,
    List<NextPlayEntry> entries,
  ) async {
    final snapshot = jsonEncode([for (final e in entries) e.toJson()]);
    if (!await prefs.setString(bucketPrefsKey(bucketId), snapshot)) {
      throw StateError('下次想玩队列写入失败');
    }
  }

  Future<void> _gcIfOrphaned(
    SharedPreferences prefs,
    String oldBucketId,
    Map<String, String> nextBindings,
  ) async {
    if (oldBucketId == sharedBucketId || oldBucketId.isEmpty) return;
    if (nextBindings.values.contains(oldBucketId)) return;
    await prefs.remove(bucketPrefsKey(oldBucketId));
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

  NextPlayEntry _copyWithOccurrenceId(String newOccurrenceId) => NextPlayEntry(
        occurrenceId: newOccurrenceId,
        songId: songId,
        title: title,
        artist: artist,
        type: type,
        coverId: coverId,
        difficultyIndices: List<int>.unmodifiable(difficultyIndices),
        note: note,
        targetAchievement: targetAchievement,
        initialAchievement: initialAchievement,
        initialAchievements: Map<int, double>.unmodifiable(initialAchievements),
      );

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
