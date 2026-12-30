import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/Account/AccountStore.dart';
import '../../service/History/RecentPlayService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/MarqueeText.dart';
import '../song_info/SongInfoPage.dart';

/// 最近游玩页（#35）：展示落雪查分器最近 50 局游玩记录。
/// 优先走服务端只读代理（短缓存 + 限流），也支持自备落雪开发者密钥直连。
class RecentPlayPage extends StatefulWidget {
  const RecentPlayPage({super.key});

  @override
  State<RecentPlayPage> createState() => _RecentPlayPageState();
}

class _RecentPlayPageState extends State<RecentPlayPage> {
  static const RecentPlayMode _mode = RecentPlayMode.recent50;
  int _requestId = 0;

  bool _initializing = true;
  bool _loading = false;
  bool _notLuoxue = false;
  String _friendCode = '';
  bool _hasPersonalKey = false;

  RecentPlayResult? _result;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    CurrentDataSourceNotifier.instance.addListener(_onSourceChanged);
    unawaited(_bootstrapAndLoad());
  }

  @override
  void dispose() {
    CurrentDataSourceNotifier.instance.removeListener(_onSourceChanged);
    super.dispose();
  }

  void _onSourceChanged() {
    if (!mounted) return;
    unawaited(_bootstrapAndLoad(forceRefresh: false));
  }

  Future<void> _bootstrapAndLoad({bool forceRefresh = false}) async {
    final req = ++_requestId;
    final source = CurrentDataSourceNotifier.instance.value;
    if (source != RefreshDataSource.luoxue) {
      setState(() {
        _initializing = false;
        _loading = false;
        _notLuoxue = true;
        _friendCode = '';
        _result = null;
        _error = null;
      });
      return;
    }

    setState(() {
      _notLuoxue = false;
      _loading = true;
      _error = null;
    });

    try {
      final accountId =
          (await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue))
              .trim();
      if (!mounted || req != _requestId) return;
      if (accountId.isEmpty) {
        setState(() {
          _initializing = false;
          _loading = false;
          _notLuoxue = true;
          _friendCode = '';
          _result = null;
        });
        return;
      }

      final savedKey = await RecentPlayService.instance.readSavedKey(accountId);
      final cached =
          await RecentPlayService.instance.readLocalCache(accountId, _mode);
      if (!mounted || req != _requestId) return;

      setState(() {
        _friendCode = accountId;
        _hasPersonalKey = savedKey != null && savedKey.isNotEmpty;
        _initializing = false;
        if (cached != null) {
          _result = cached;
        }
      });

      final fetched = await RecentPlayService.instance.fetch(
        friendCode: accountId,
        mode: _mode,
        forceRefresh: forceRefresh,
      );
      if (!mounted || req != _requestId) return;
      setState(() {
        _result = fetched;
        _error = null;
        _loading = false;
      });
    } on AppError catch (e) {
      if (!mounted || req != _requestId) return;
      setState(() {
        _initializing = false;
        _loading = false;
        _error = e;
      });
    } catch (e, stack) {
      if (!mounted || req != _requestId) return;
      setState(() {
        _initializing = false;
        _loading = false;
        _error = AppErrorMapper.from(
          e,
          stack: stack,
          stage: '读取最近游玩记录',
        );
      });
    }
  }

  Future<void> _openPersonalKeyDialog() async {
    if (_friendCode.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final action = await showDialog<_PersonalKeyAction>(
      context: context,
      builder: (_) => _PersonalKeyDialog(hasSavedKey: _hasPersonalKey),
    );
    if (!mounted || action == null) return;
    if (action.clear) {
      await RecentPlayService.instance.clearPersonalKey(_friendCode);
      if (!mounted) return;
      setState(() => _hasPersonalKey = false);
      AppToast.show(context.l10n.recentPlayPersonalKeyCleared,
          tone: AppToastTone.success);
      await _bootstrapAndLoad(forceRefresh: true);
      return;
    }
    final key = action.key?.trim() ?? '';
    if (key.isNotEmpty) {
      await RecentPlayService.instance.savePersonalKey(_friendCode, key);
      if (!mounted) return;
      setState(() => _hasPersonalKey = true);
      AppToast.show(context.l10n.recentPlayPersonalKeySavedToast,
          tone: AppToastTone.success);
    }
    await _bootstrapAndLoad(forceRefresh: true);
  }

  void _openSongDetail(RecentPlayRecord record) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => SongInfoPage(
          songId: record.songId.toString(),
          initialLevelIndex: record.levelIndex,
        ),
      ),
    );
  }

  /// 按日期分组生成扁平列表项（字符串为日期头，[RecentPlayRecord] 为单条记录）。
  List<Object> _groupedEntries(List<RecentPlayRecord> records) {
    final entries = <Object>[];
    String? lastDay;
    for (final r in records) {
      final t = r.effectiveTime?.toLocal();
      final day = t == null
          ? '—'
          : '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
      if (day != lastDay) {
        entries.add(day);
        lastDay = day;
      }
      entries.add(r);
    }
    return entries;
  }

  String _formatClock(DateTime? raw) {
    if (raw == null) return '--:--';
    final t = raw.toLocal();
    return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
  }

  Widget _buildStatusBanner(BuildContext context, RecentPlayResult res) {
    final scheme = Theme.of(context).colorScheme;
    final l = context.l10n;
    final String statusText;
    if (res.fromLocalCache && _loading) {
      statusText = l.recentPlayCacheHint;
    } else if (res.usedPersonalKey) {
      statusText = l.recentPlayUsingPersonalKey;
    } else if (res.fromServerCache && res.fetchedAt != null) {
      statusText = l.recentPlayServerCacheHint(_formatClock(res.fetchedAt));
    } else {
      statusText = l.recentPlayCountSummary(res.records.length);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        6,
        AppDesignTokens.gutter,
        8,
      ),
      child: Row(
        children: [
          if (_loading) ...[
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: scheme.primary,
              ),
            ),
            const SizedBox(width: 6),
          ] else
            Icon(
              res.usedPersonalKey
                  ? Icons.vpn_key_outlined
                  : Icons.cloud_done_outlined,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              statusText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (!res.fromLocalCache || !_loading)
            Text(
              l.recentPlayCountSummary(res.records.length),
              style: AppTheme.number(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        6,
        AppDesignTokens.gutter,
        24,
      ),
      itemCount: 8,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: 10),
        child: SkeletonPulse(
          child: AppCard(
            padding: EdgeInsets.all(12),
            child: Row(
              children: [
                SkeletonBox(
                  width: 48,
                  height: 48,
                  radius: AppDesignTokens.radiusSmall,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 148, height: 14),
                      SizedBox(height: 8),
                      SkeletonBox(width: 96, height: 11),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    SkeletonBox(width: 68, height: 15),
                    SizedBox(height: 8),
                    SkeletonBox(width: 42, height: 14),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRecordCard(BuildContext context, RecentPlayRecord record) {
    final scheme = Theme.of(context).colorScheme;
    final l = context.l10n;
    final ach = record.achievements;
    final rankLabel = record.rate != null && record.rate!.trim().isNotEmpty
        ? StringUtil.formatRate(record.rate!.trim().toLowerCase())
        : _rankFromAchievements(ach);
    final fcLabel = record.fc != null && record.fc!.trim().isNotEmpty
        ? StringUtil.formatFC(record.fc!.trim().toLowerCase())
        : '';
    final fsLabel = record.fs != null && record.fs!.trim().isNotEmpty
        ? StringUtil.formatFS(record.fs!.trim().toLowerCase())
        : '';
    final timeStr = record.playTime != null
        ? l.recentPlayPlayedAt(_formatClock(record.playTime))
        : l.recentPlayUploadedAt(_formatClock(record.uploadTime));

    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () => _openSongDetail(record),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CoverUtil.buildCoverWidgetWithContextRRect(
            context,
            record.songId.toString(),
            48,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                MarqueeText(
                  text: record.songName.isNotEmpty
                      ? record.songName
                      : '#${record.songId}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SongTypeBadge(
                      songId: record.songId.toString(),
                      type: record.songType,
                    ),
                    ChartDifficultyBadge(
                      songId: record.songId.toString(),
                      levelIndex: record.levelIndex,
                      label: record.isUtage ? '宴' : null,
                    ),
                    Text(
                      timeStr,
                      style: AppTheme.number(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${ach.toStringAsFixed(4)}%',
                style: AppTheme.number(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 5),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  RankBadge(rank: rankLabel, fontSize: 10.5),
                  if (fcLabel.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    ComboBadge(text: fcLabel),
                  ],
                  if (fsLabel.isNotEmpty) ...[
                    const SizedBox(width: 4),
                    ComboBadge(text: fsLabel, sync: true),
                  ],
                ],
              ),
              if (record.dxRating > 0) ...[
                const SizedBox(height: 3),
                Text(
                  'RA ${record.dxRating.round()}',
                  style: AppTheme.number(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _rankFromAchievements(double ach) {
    if (ach >= 100.5) return 'SSS+';
    if (ach >= 100.0) return 'SSS';
    if (ach >= 99.5) return 'SS+';
    if (ach >= 99.0) return 'SS';
    if (ach >= 98.0) return 'S+';
    if (ach >= 97.0) return 'S';
    if (ach >= 94.0) return 'AAA';
    if (ach >= 90.0) return 'AA';
    if (ach >= 80.0) return 'A';
    if (ach >= 75.0) return 'BBB';
    if (ach >= 70.0) return 'BB';
    if (ach >= 60.0) return 'B';
    if (ach >= 50.0) return 'C';
    return 'D';
  }

  Widget _buildBody(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    if (_notLuoxue) {
      return EmptyState(
        icon: Icons.swap_horiz_rounded,
        title: l.recentPlayNeedLuoxueTitle,
        message: l.recentPlayNeedLuoxueHint,
      );
    }

    if (_initializing || (_loading && _result == null)) {
      return _buildSkeleton();
    }

    final err = _error;
    final res = _result;
    if (err != null && (res == null || res.records.isEmpty)) {
      final canUseKey = err.code == 'LXNS_DEV_KEY_UNCONFIGURED' ||
          err.code == 'LXNS_PRIVACY_DENIED' ||
          err.code == 'LXNS_RATE_LIMITED';
      return EmptyState(
        error: err,
        actionLabel: canUseKey ? l.recentPlayPrivacyAction : l.recentPlayRefreshTooltip,
        actionIcon: canUseKey ? Icons.vpn_key_outlined : Icons.refresh_rounded,
        onAction: canUseKey
            ? _openPersonalKeyDialog
            : () => _bootstrapAndLoad(forceRefresh: true),
      );
    }

    final records = res?.records ?? const <RecentPlayRecord>[];
    if (records.isEmpty) {
      return EmptyState(
        icon: Icons.history_rounded,
        title: l.recentPlayEmptyTitle,
        message: l.recentPlayEmptyHint,
        actionLabel: l.recentPlayRefreshTooltip,
        actionIcon: Icons.refresh_rounded,
        onAction: () => _bootstrapAndLoad(forceRefresh: true),
      );
    }

    final entries = _groupedEntries(records);
    return Column(
      children: [
        if (res != null) _buildStatusBanner(context, res),
        if (err != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              0,
              AppDesignTokens.gutter,
              8,
            ),
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 16, color: scheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      err.userMessage,
                      style: TextStyle(fontSize: 12, color: scheme.onSurface),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _bootstrapAndLoad(forceRefresh: true),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                2,
                AppDesignTokens.gutter,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                if (entry is String) {
                  return Padding(
                    padding: EdgeInsets.only(
                      top: index == 0 ? 2 : 12,
                      bottom: 6,
                      left: 4,
                    ),
                    child: Text(
                      entry,
                      style: AppTheme.number(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  );
                }
                final record = entry as RecentPlayRecord;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _buildRecordCard(context, record),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return BackgroundPageScaffold(
      title: l.recentPlayTitle,
      actions: [
        if (!_notLuoxue && _friendCode.isNotEmpty)
          IconButton(
            tooltip: l.recentPlayPrivacyAction,
            icon: Icon(
              _hasPersonalKey ? Icons.vpn_key_rounded : Icons.vpn_key_outlined,
              size: 20,
            ),
            onPressed: _openPersonalKeyDialog,
          ),
        IconButton(
          tooltip: l.recentPlayRefreshTooltip,
          icon: const Icon(Icons.refresh_rounded, size: 22),
          onPressed: _loading || _notLuoxue
              ? null
              : () => _bootstrapAndLoad(forceRefresh: true),
        ),
      ],
      child: _buildBody(context),
    );
  }
}

class _PersonalKeyAction {
  final String? key;
  final bool clear;

  const _PersonalKeyAction({this.key, this.clear = false});
}

class _PersonalKeyDialog extends StatefulWidget {
  final bool hasSavedKey;

  const _PersonalKeyDialog({required this.hasSavedKey});

  @override
  State<_PersonalKeyDialog> createState() => _PersonalKeyDialogState();
}

class _PersonalKeyDialogState extends State<_PersonalKeyDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppAlertDialog(
      title: Text(l.recentPlayPersonalKeyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.recentPlayPersonalKeyHint,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _controller,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            decoration: InputDecoration(
              labelText: widget.hasSavedKey
                  ? l.recentPlayPersonalKeySaved
                  : l.recentPlayPersonalKeyInputLabel,
            ).insetLabel(context),
          ),
        ],
      ),
      actions: [
        if (widget.hasSavedKey)
          TextButton(
            onPressed: () =>
                Navigator.pop(context, const _PersonalKeyAction(clear: true)),
            child: Text(l.recentPlayPersonalKeyClear),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(
            context,
            _PersonalKeyAction(key: _controller.text.trim()),
          ),
          child: Text(l.recentPlaySaveAndRefresh),
        ),
      ],
    );
  }
}
