import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constant/CacheKeyConstant.dart';
import '../../entity/Community/AppIssue.dart';
import 'IssuesService.dart';

/// 单条反馈的已读游标（按账号/匿名设备作用域独立持久化）。
class IssueReadCursor {
  final int readReplyId;
  final int readProgressEventId;
  final String? lastSeenStatus;
  final String? lastSeenTargetVersion;

  const IssueReadCursor({
    this.readReplyId = 0,
    this.readProgressEventId = 0,
    this.lastSeenStatus,
    this.lastSeenTargetVersion,
  });

  factory IssueReadCursor.fromJson(Map<String, dynamic> json) => IssueReadCursor(
        readReplyId: (json['r'] as num?)?.toInt() ?? 0,
        readProgressEventId: (json['p'] as num?)?.toInt() ?? 0,
        lastSeenStatus: json['s']?.toString(),
        lastSeenTargetVersion: json['v']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'r': readReplyId,
        'p': readProgressEventId,
        if (lastSeenStatus != null) 's': lastSeenStatus,
        if (lastSeenTargetVersion != null) 'v': lastSeenTargetVersion,
      };
}

/// 单条反馈的未读官方动态分类信息。
class IssueUnreadItem {
  final AppIssueSummary issue;
  final bool hasNewReply;
  final bool hasStatusChange;
  final bool hasVersionChange;
  final bool hasOtherProgress;

  const IssueUnreadItem({
    required this.issue,
    required this.hasNewReply,
    required this.hasStatusChange,
    required this.hasVersionChange,
    required this.hasOtherProgress,
  });

  bool get hasUnread =>
      hasNewReply || hasStatusChange || hasVersionChange || hasOtherProgress;
}

/// 当前账号/匿名设备下的反馈未读快照。
class IssueUnreadSnapshot {
  final String scopeKey;
  final Map<int, IssueUnreadItem> unreadByIssueId;
  final DateTime? lastSyncedAt;

  const IssueUnreadSnapshot({
    this.scopeKey = '',
    this.unreadByIssueId = const {},
    this.lastSyncedAt,
  });

  static const empty = IssueUnreadSnapshot();

  int get unreadCount => unreadByIssueId.length;

  List<IssueUnreadItem> get sortedUnreadItems {
    final list = unreadByIssueId.values.toList(growable: false);
    list.sort((a, b) {
      final ta = a.issue.updatedAt ??
          a.issue.createdAt ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final tb = b.issue.updatedAt ??
          b.issue.createdAt ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final byTime = tb.compareTo(ta);
      return byTime != 0 ? byTime : b.issue.id.compareTo(a.issue.id);
    });
    return list;
  }

  IssueUnreadItem? itemOf(int issueId) => unreadByIssueId[issueId];
}

class _ScopeState {
  bool baseline;
  final Map<int, IssueReadCursor> cursors;

  _ScopeState({
    required this.baseline,
    required this.cursors,
  });

  factory _ScopeState.fromJson(Map<String, dynamic> json) {
    final rawCursors = json['cursors'];
    final map = <int, IssueReadCursor>{};
    if (rawCursors is Map) {
      rawCursors.forEach((key, value) {
        final id = int.tryParse(key.toString());
        if (id != null && value is Map) {
          map[id] = IssueReadCursor.fromJson(Map<String, dynamic>.from(value));
        }
      });
    }
    return _ScopeState(
      baseline: json['baseline'] == true,
      cursors: map,
    );
  }

  Map<String, dynamic> toJson() {
    // 超过上限时保留反馈编号最大的 500 条，避免本地存储无限增长。
    final entries = cursors.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));
    final trimmed = entries.length > 500 ? entries.sublist(0, 500) : entries;
    return {
      'baseline': baseline,
      'cursors': {
        for (final entry in trimmed) '${entry.key}': entry.value.toJson(),
      },
    };
  }
}

/// 反馈中心官方动态未读提醒服务（仅跟踪官方回复与处理进度事件，不包含普通评论/点赞/置顶）。
class IssueUnreadService {
  IssueUnreadService._();

  static final IssueUnreadService instance = IssueUnreadService._();
  static const Duration _cacheTtl = Duration(minutes: 3);
  static const int _pageSize = 50;
  static const int _maxPages = 6;

  final ValueNotifier<IssueUnreadSnapshot> notifier =
      ValueNotifier<IssueUnreadSnapshot>(IssueUnreadSnapshot.empty);

  Map<String, _ScopeState>? _scopesCache;
  Future<void>? _loadFuture;
  Future<void>? _refreshFuture;
  String? _activeScope;
  DateTime? _lastSuccessAt;
  int _requestGen = 0;

  Future<void> _ensureLoaded() async {
    if (_scopesCache != null) return;
    _loadFuture ??= _readFromPrefs();
    await _loadFuture;
  }

  Future<void> _readFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(CacheKeyConstant.issueUnreadState);
      if (raw == null || raw.trim().isEmpty) {
        _scopesCache = <String, _ScopeState>{};
        return;
      }
      final decoded = jsonDecode(raw);
      final scopes = <String, _ScopeState>{};
      if (decoded is Map && decoded['scopes'] is Map) {
        (decoded['scopes'] as Map).forEach((key, value) {
          if (value is Map) {
            scopes[key.toString()] =
                _ScopeState.fromJson(Map<String, dynamic>.from(value));
          }
        });
      }
      _scopesCache = scopes;
    } catch (_) {
      _scopesCache = <String, _ScopeState>{};
    }
  }

  Future<void> _persist() async {
    final cache = _scopesCache;
    if (cache == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode({
        'scopes': {
          for (final entry in cache.entries) entry.key: entry.value.toJson(),
        },
      });
      await prefs.setString(CacheKeyConstant.issueUnreadState, encoded);
    } catch (_) {
      // 写盘失败不影响本轮界面状态展示。
    }
  }

  Future<String> resolveScopeKey() async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    if (identity.playerId != null && identity.playerId!.isNotEmpty) {
      return 'player:${identity.playerId}';
    }
    final token = await IssuesService.instance.getOrCreateClientToken();
    return 'client:$token';
  }

  /// 获取指定反馈当前的已读游标，供详情页高亮新官方回复与进度事件。
  Future<IssueReadCursor?> cursorFor(int issueId) async {
    await _ensureLoaded();
    final scope = await resolveScopeKey();
    return _scopesCache?[scope]?.cursors[issueId];
  }

  /// 切换账号后立即重置当前未读提醒并重新按新账号作用域静默刷新。
  Future<void> onAccountChanged() async {
    _requestGen++;
    _refreshFuture = null;
    _activeScope = null;
    _lastSuccessAt = null;
    notifier.value = IssueUnreadSnapshot.empty;
    await refresh(force: true);
  }

  /// 静默刷新「我的提交」官方未读提醒；遵守 TTL 缓存并避免并发重复请求。
  Future<void> refresh({bool force = false}) async {
    await _ensureLoaded();
    final scope = await resolveScopeKey();
    if (_activeScope != null && _activeScope != scope) {
      _requestGen++;
      _refreshFuture = null;
      _lastSuccessAt = null;
      notifier.value = IssueUnreadSnapshot(scopeKey: scope);
    }
    _activeScope = scope;

    if (!force &&
        _lastSuccessAt != null &&
        DateTime.now().difference(_lastSuccessAt!) < _cacheTtl &&
        notifier.value.scopeKey == scope) {
      return;
    }
    if (!force && _refreshFuture != null) {
      await _refreshFuture;
      return;
    }

    final gen = ++_requestGen;
    final task = _runRefresh(gen, scope);
    _refreshFuture = task;
    try {
      await task;
    } finally {
      if (identical(_refreshFuture, task)) _refreshFuture = null;
    }
  }

  Future<void> _runRefresh(int gen, String expectedScope) async {
    try {
      final collected = <AppIssueSummary>[];
      var offset = 0;
      for (var pageIndex = 0; pageIndex < _maxPages; pageIndex++) {
        final page = await IssuesService.instance.fetchIssues(
          mineOnly: true,
          sort: IssueSort.updated,
          offset: offset,
          limit: _pageSize,
        );
        final currentScope = await resolveScopeKey();
        if (gen != _requestGen || currentScope != expectedScope) return;
        collected.addAll(page.items);
        final next = page.nextOffset;
        if (next == null || next <= offset) break;
        offset = next;
      }
      await _applyMineItems(
        expectedScope,
        collected,
        replaceSnapshot: true,
        allowBaselineInit: true,
      );
      if (gen == _requestGen) {
        _lastSuccessAt = DateTime.now();
      }
    } catch (_) {
      // 未读提醒失败时保持现有状态，绝不阻塞首页或弹出错误打扰玩家。
    }
  }

  /// 供「反馈中心 → 我的提交」列表或分页加载完成后增量同步未读状态。
  Future<void> syncFromMineIssues(
    List<AppIssueSummary> items, {
    required bool isCompleteList,
  }) async {
    await _ensureLoaded();
    final scope = await resolveScopeKey();
    _activeScope = scope;
    await _applyMineItems(
      scope,
      items,
      replaceSnapshot: isCompleteList,
      allowBaselineInit: isCompleteList,
    );
    if (isCompleteList) {
      _lastSuccessAt = DateTime.now();
    }
  }

  Future<void> _applyMineItems(
    String scope,
    List<AppIssueSummary> items, {
    required bool replaceSnapshot,
    required bool allowBaselineInit,
  }) async {
    final cache = _scopesCache!;
    final state = cache.putIfAbsent(
      scope,
      () => _ScopeState(baseline: false, cursors: <int, IssueReadCursor>{}),
    );

    final hasNewSchemaFields = items.any(
      (e) => e.lastOfficialReplyId != null || e.lastProgressEventId != null,
    );
    // 兼容旧接口：若非空列表但完全缺少两个新字段，不建立基线且不覆盖本地记录。
    if (items.isNotEmpty && !hasNewSchemaFields) return;

    if (!state.baseline) {
      if (!allowBaselineInit) return;
      for (final item in items) {
        if (item.lastOfficialReplyId == null &&
            item.lastProgressEventId == null) {
          continue;
        }
        state.cursors[item.id] = IssueReadCursor(
          readReplyId: item.lastOfficialReplyId ?? 0,
          readProgressEventId: item.lastProgressEventId ?? 0,
          lastSeenStatus: item.status.apiValue,
          lastSeenTargetVersion: item.targetVersion,
        );
      }
      state.baseline = true;
      await _persist();
      notifier.value = IssueUnreadSnapshot(
        scopeKey: scope,
        unreadByIssueId: const {},
        lastSyncedAt: DateTime.now(),
      );
      return;
    }

    final nextUnread = replaceSnapshot
        ? <int, IssueUnreadItem>{}
        : Map<int, IssueUnreadItem>.of(notifier.value.scopeKey == scope
            ? notifier.value.unreadByIssueId
            : const <int, IssueUnreadItem>{});

    for (final item in items) {
      final serverReplyId = item.lastOfficialReplyId;
      final serverProgressId = item.lastProgressEventId;
      if (serverReplyId == null && serverProgressId == null) continue;

      final cursor = state.cursors[item.id] ?? const IssueReadCursor();
      final hasNewReply =
          serverReplyId != null && serverReplyId > cursor.readReplyId;
      final hasNewProgress =
          serverProgressId != null && serverProgressId > cursor.readProgressEventId;
      final hasStatusChange = hasNewProgress &&
          cursor.lastSeenStatus != null &&
          item.status.apiValue != cursor.lastSeenStatus;
      final hasVersionChange = hasNewProgress &&
          cursor.lastSeenStatus != null &&
          (item.targetVersion ?? '') != (cursor.lastSeenTargetVersion ?? '');
      final hasOtherProgress =
          hasNewProgress && !hasStatusChange && !hasVersionChange;

      final unreadItem = IssueUnreadItem(
        issue: item,
        hasNewReply: hasNewReply,
        hasStatusChange: hasStatusChange,
        hasVersionChange: hasVersionChange,
        hasOtherProgress: hasOtherProgress,
      );
      if (unreadItem.hasUnread) {
        nextUnread[item.id] = unreadItem;
      } else {
        nextUnread.remove(item.id);
      }
    }

    notifier.value = IssueUnreadSnapshot(
      scopeKey: scope,
      unreadByIssueId: Map<int, IssueUnreadItem>.unmodifiable(nextUnread),
      lastSyncedAt: DateTime.now(),
    );
  }

  /// 新建反馈成功后初始化游标，确保后续首次状态或目标版本变更即可精确识别变化类型。
  Future<void> seedCreatedIssue(AppIssueDetail detail) async {
    await _ensureLoaded();
    final scope = await resolveScopeKey();
    final state = _scopesCache!.putIfAbsent(
      scope,
      () => _ScopeState(baseline: true, cursors: <int, IssueReadCursor>{}),
    );
    state.cursors[detail.issue.id] = IssueReadCursor(
      readReplyId: detail.maxOfficialReplyId,
      readProgressEventId: detail.maxProgressEventId,
      lastSeenStatus: detail.issue.status.apiValue,
      lastSeenTargetVersion: detail.issue.targetVersion,
    );
    await _persist();
  }

  /// 仅在详情页成功加载并渲染后调用：按新旧最大值更新已读游标并移除对应未读提醒。
  Future<void> markDetailRead(AppIssueDetail detail) async {
    await _ensureLoaded();
    final scope = await resolveScopeKey();
    final currentUnread = notifier.value.scopeKey == scope
        ? notifier.value.unreadByIssueId
        : const <int, IssueUnreadItem>{};
    if (!detail.issue.isMine && !currentUnread.containsKey(detail.issue.id)) {
      return;
    }
    final state = _scopesCache!.putIfAbsent(
      scope,
      () => _ScopeState(baseline: true, cursors: <int, IssueReadCursor>{}),
    );
    final old = state.cursors[detail.issue.id] ?? const IssueReadCursor();
    final maxReply = detail.maxOfficialReplyId > old.readReplyId
        ? detail.maxOfficialReplyId
        : old.readReplyId;
    final maxProgress = detail.maxProgressEventId > old.readProgressEventId
        ? detail.maxProgressEventId
        : old.readProgressEventId;

    state.cursors[detail.issue.id] = IssueReadCursor(
      readReplyId: maxReply,
      readProgressEventId: maxProgress,
      lastSeenStatus: detail.issue.status.apiValue,
      lastSeenTargetVersion: detail.issue.targetVersion,
    );
    await _persist();

    if (currentUnread.containsKey(detail.issue.id)) {
      final updated = Map<int, IssueUnreadItem>.of(currentUnread)
        ..remove(detail.issue.id);
      notifier.value = IssueUnreadSnapshot(
        scopeKey: scope,
        unreadByIssueId: Map<int, IssueUnreadItem>.unmodifiable(updated),
        lastSyncedAt: notifier.value.lastSyncedAt,
      );
    }
  }
}
