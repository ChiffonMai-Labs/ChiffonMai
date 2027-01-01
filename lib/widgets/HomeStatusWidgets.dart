import '../l10n/LocalizationsExtension.dart';
import '../l10n/FeatureLocalizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../entity/chongxi/MaimaiServerStatusModel.dart';
import '../service/Sync/AutoSyncService.dart';
import '../service/Home/HomeWidgetService.dart';
import '../service/Sync/SyncStatsService.dart';
import '../service/chongxi/MaimaiServerStatusService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppUi.dart';

/// 首页「同步 / 更新」整张大白卡（款式 5）：
/// 左右双栏共用一张 `radiusCard (22)` 白卡、中间极细竖线轻分隔；
/// 每栏上半为主操作区（占主导高度），下半为单行从属状态入口（直达自动同步 / 服务器详情页）。
class HomeActionStatusBar extends StatelessWidget {
  final Widget left;
  final Widget right;

  const HomeActionStatusBar({
    super.key,
    required this.left,
    required this.right,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: AppDesignTokens.radiusCard,
      padding: EdgeInsets.zero,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: left),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: VerticalDivider(
                width: 0.75,
                thickness: 0.75,
                color: scheme.outlineVariant.withValues(alpha: 0.5),
              ),
            ),
            Expanded(child: right),
          ],
        ),
      ),
    );
  }
}

/// 首页大白卡单栏：上半为主操作（图标底块 + 醒目主标题），下半为单行从属状态入口。
class _HomeActionStatusCard extends StatelessWidget {
  final IconData actionIcon;
  final String actionHeadline;
  final String secondaryLabel;
  final String statusText;
  final Color statusAccent;
  final VoidCallback? onPrimaryTap;
  final VoidCallback onSecondaryTap;
  final bool busy;

  const _HomeActionStatusCard({
    required this.actionIcon,
    required this.actionHeadline,
    required this.secondaryLabel,
    required this.statusText,
    required this.statusAccent,
    required this.onPrimaryTap,
    required this.onSecondaryTap,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final disabled = busy || onPrimaryTap == null;
    final primaryColor = disabled
        ? scheme.onSurface.withValues(alpha: 0.45)
        : scheme.onSurface;
    final iconColor = disabled
        ? scheme.primary.withValues(alpha: 0.45)
        : scheme.primary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 主操作区：横排柔和图标底块 + 粗体主标题，占绝大部分视觉重心。
        Expanded(
          child: InkWell(
            onTap: disabled ? null : onPrimaryTap,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 12, 6),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer.withValues(
                        alpha: dark ? 0.42 : 0.65,
                      ),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    alignment: Alignment.center,
                    child: Icon(actionIcon, size: 16.5, color: iconColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        actionHeadline,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 从属状态行：单行轻巧呈现，整行可点直达对应设置或详情页。
        Semantics(
          button: true,
          label: '$secondaryLabel, $statusText',
          excludeSemantics: true,
          child: InkWell(
            onTap: onSecondaryTap,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 5, 10, 12),
              child: Row(
                children: [
                  Container(
                    width: 5.5,
                    height: 5.5,
                    decoration: BoxDecoration(
                      color: statusAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: secondaryLabel,
                            style: TextStyle(
                              fontSize: 10.8,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          TextSpan(
                            text: ' · $statusText',
                            style: TextStyle(
                              fontSize: 10.8,
                              fontWeight: FontWeight.w400,
                              color: scheme.onSurfaceVariant
                                  .withValues(alpha: 0.82),
                            ),
                          ),
                        ],
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 13,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.55),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// 定时刷新：只在页面可见且 App 在前台时轮询，离开后立刻停。
abstract class _PollingState<T extends StatefulWidget> extends State<T>
    with WidgetsBindingObserver {
  Duration get interval;
  Future<void> refresh();

  Timer? _timer;
  bool _visible = false;
  bool _active = true;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _active = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    _restart();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _active = state == AppLifecycleState.resumed;
    _restart();
  }

  void _restart() {
    _timer?.cancel();
    if (!_visible || !_active) return;
    runRefresh();
    _timer = Timer.periodic(interval, (_) => runRefresh());
  }

  Future<void> runRefresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await refresh();
    } finally {
      _refreshing = false;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}

/// 同步成绩 + 自动同步状态融合卡：
/// 主点击触发当前数据源普通同步，右上角进入自动同步设置页，同时维持 1 分钟轮询与桌面小组件推送。
class HomeAutoSyncWidget extends StatefulWidget {
  final VoidCallback? onPrimaryTap;
  final VoidCallback onSecondaryTap;
  final String primaryLabel;
  final bool busy;

  const HomeAutoSyncWidget({
    super.key,
    required this.onPrimaryTap,
    required this.onSecondaryTap,
    required this.primaryLabel,
    this.busy = false,
  });

  @override
  State<HomeAutoSyncWidget> createState() => _HomeAutoSyncWidgetState();
}

class _HomeAutoSyncWidgetState extends _PollingState<HomeAutoSyncWidget> {
  Map<SyncPlatform, AutoSyncTask>? _tasks;
  bool _allFailed = false;

  @override
  Duration get interval => const Duration(minutes: 1);

  @override
  void initState() {
    super.initState();
    AutoSyncService.changes.addListener(runRefresh);
  }

  @override
  void dispose() {
    AutoSyncService.changes.removeListener(runRefresh);
    super.dispose();
  }

  @override
  Future<void> refresh() async {
    final tasks = <SyncPlatform, AutoSyncTask>{};
    var failures = 0;
    await Future.wait(SyncPlatform.values.map((platform) async {
      try {
        tasks[platform] = await AutoSyncService.instance.status(platform);
      } catch (_) {
        failures++;
      }
    }));
    if (!mounted) return;
    setState(() {
      _tasks = tasks;
      _allFailed = failures == SyncPlatform.values.length;
    });
    _pushToDesktop();
  }

  /// 同样的结论也给系统桌面小组件一份。
  void _pushToDesktop() {
    final tasks = _tasks;
    if (tasks == null) return;
    final summary = _summary();
    unawaited(HomeWidgetService.pushSync(
      headline: summary.headline,
      detail: summary.detail,
      tone: summary.tone,
      time: summary.time,
      sources: [
        for (final platform in SyncPlatform.values)
          _sourceBrief(platform, tasks[platform]),
      ],
    ));
  }

  (String, String, String) _sourceBrief(
      SyncPlatform platform, AutoSyncTask? task) {
    final String value;
    final String tone;
    final result = task?.lastResult;
    if (task == null) {
      value = context.featureText('暂时未知');
      tone = 'off';
    } else if (!task.enabled) {
      value = context.featureText('未开启');
      tone = 'off';
    } else if (task.status == 'running') {
      value = task.waiting ? context.featureText('等待上游') : context.featureText('同步中');
      tone = task.waiting ? 'warn' : 'active';
    } else if (result == null) {
      value = context.featureText('已开启');
      tone = 'active';
    } else if (result.status == 'failed') {
      value = context.featureText('上次未完成');
      tone = 'warn';
    } else if (result.submitted > 0) {
      value = context.l10n.homeSyncSubmitted(result.submitted);
      tone = 'ok';
    } else {
      value = context.featureText('已是最新');
      tone = 'ok';
    }
    return (context.featureText(platform.label), value, tone);
  }

  /// 一句结论、一行说明、语气，以及不含时间的说明对应的时间。
  ({String headline, String detail, String tone, DateTime? time}) _summary() {
    final tasks = _tasks;
    if (tasks == null) {
      return (headline: context.featureText('读取中…'), detail: context.featureText('正在获取同步状态'), tone: 'off', time: null);
    }
    if (_allFailed) {
      return (headline: context.featureText('状态未知'), detail: context.featureText('暂时读取不到'), tone: 'warn', time: null);
    }
    // 状态并行返回，摘要按平台顺序选取运行中的任务。
    final enabled = SyncPlatform.values
        .map((platform) => tasks[platform])
        .whereType<AutoSyncTask>()
        .where((task) => task.enabled)
        .toList();
    if (enabled.isEmpty) {
      return (headline: context.featureText('未开启'), detail: context.featureText('点这里设置'), tone: 'off', time: null);
    }
    final running = enabled.where((task) => task.status == 'running');
    if (running.isNotEmpty) {
      final task = running.first;
      return (
        headline: task.waiting ? context.featureText('等待上游') : context.featureText('同步中'),
        detail: _progressBrief(task),
        tone: task.waiting ? 'warn' : 'active',
        time: null,
      );
    }
    final results = enabled
        .map((task) => task.lastResult)
        .whereType<AutoSyncRunResult>()
        .toList();
    DateTime? latest;
    for (final task in enabled) {
      final run = task.lastRunAt;
      if (run != null && (latest == null || run.isAfter(latest))) latest = run;
    }
    final failed = results.where((r) => r.status == 'failed').length;
    final submitted = results.fold<int>(0, (sum, r) => sum + r.submitted);
    final String headline;
    final String tone;
    if (results.isEmpty) {
      headline = context.featureText('已开启');
      tone = 'active';
    } else if (failed > 0) {
      headline = context.l10n.homeSyncIncomplete(failed);
      tone = 'error';
    } else if (submitted > 0) {
      headline = context.l10n.homeSyncSubmitted(submitted);
      tone = 'ok';
    } else {
      headline = context.featureText('已是最新');
      tone = 'ok';
    }
    return (
      headline: headline,
      detail: latest == null
          ? context.l10n.homeSyncSourcesWaiting(enabled.length)
          : context.l10n.homeSyncSources(enabled.length),
      tone: tone,
      time: latest,
    );
  }

  String _progressBrief(AutoSyncTask task) {
    final progress = task.progress;
    if (progress == null) return context.featureText('正在同步…');
    return switch (progress.stage) {
      'uploading' => context.l10n.homeSyncUpload(progress.completed, progress.total) +
          (progress.submitted > 0 ? ' · ${context.l10n.homeSyncSubmitted(progress.submitted)}' : ''),
      'reading' => progress.completed > 0
          ? context.l10n.homeSyncReadPage(progress.completed)
          : context.featureText('读取机台成绩…'),
      _ => context.l10n.localeName.startsWith('zh') ? progress.label : context.featureText('正在同步…'),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final summary = _summary();
    final accent = switch (summary.tone) {
      'ok' => AppColors.successForeground(theme.brightness),
      'warn' => AppColors.warningOrange(theme.brightness),
      'error' => scheme.error,
      'active' => scheme.primary,
      _ => scheme.outline,
    };
    return _HomeActionStatusCard(
      actionIcon: Icons.cloud_sync_outlined,
      actionHeadline: widget.primaryLabel,
      secondaryLabel: context.featureText('自动同步'),
      statusText: summary.headline,
      statusAccent: accent,
      onPrimaryTap: widget.onPrimaryTap,
      onSecondaryTap: widget.onSecondaryTap,
      busy: widget.busy,
    );
  }
}

/// 更新成绩数据 + 服务器状态融合卡：
/// 主点击拉取成绩并更新数据，右上角进入服务器状态详情页，同时维持 3 分钟轮询与桌面小组件推送。
class HomeServerStatusWidget extends StatefulWidget {
  final VoidCallback? onPrimaryTap;
  final VoidCallback onSecondaryTap;
  final bool busy;

  const HomeServerStatusWidget({
    super.key,
    required this.onPrimaryTap,
    required this.onSecondaryTap,
    this.busy = false,
  });

  @override
  State<HomeServerStatusWidget> createState() => _HomeServerStatusWidgetState();
}

class _HomeServerStatusWidgetState
    extends _PollingState<HomeServerStatusWidget> {
  MaimaiServerStatusEntity? _status;
  bool _failed = false;

  Timer? _expiry;

  @override
  Duration get interval => const Duration(minutes: 1);

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  @override
  Future<void> refresh() async {
    final status = await MaimaiServerStatusService.getServerStatus();
    if (mounted) _showStatus(status);
  }

  void _showStatus(MaimaiServerStatusEntity? status) {
    _expiry?.cancel();
    setState(() {
      _status = status;
      _failed = status == null;
    });
    if (status == null) {
      unawaited(HomeWidgetService.pushServer(
        headline: context.l10n.featureStatusUnknown,
        detail: context.l10n.flowServerStatusIsTemporarilyUnavailable,
        tone: 'neutral',
      ));
      return;
    }
    _expiry = Timer(MaimaiServerStatusService.remaining(status), () {
      if (mounted) _showStatus(null);
    });
    unawaited(HomeWidgetService.pushServer(
      headline: _headlineOf(status),
      detail: _detailOf(status),
      tone: status.status == 'normal' ? 'ok' : 'warn',
    ));
  }

  /// 接口的 `status_text` 只有「好」「坏」一个字，`verdict_text` 才是一句描述。
  String _headlineOf(MaimaiServerStatusEntity status) {
    if (!context.l10n.localeName.startsWith('zh')) {
      if (status.isHealthy) return context.featureText('服务正常');
      if (status.status == 'unknown') return context.featureText('暂时未知');
      return context.featureText('服务异常');
    }
    if (status.verdictText.isNotEmpty) return status.verdictText;
    return status.statusText.isEmpty ? context.featureText('暂时未知') : status.statusText;
  }

  String _detailOf(MaimaiServerStatusEntity status) {
    final total = status.services.length;
    final healthy = status.services.where((s) => s.isHealthy).length;
    final latency = status.latency.currentMs;
    final speed = [
      if (context.l10n.localeName.startsWith('zh') && status.latency.loadText.isNotEmpty) status.latency.loadText,
      if (latency != null) '$latency ms',
    ].join(' ');
    return [
      if (total > 0) context.l10n.homeServerHealthy(healthy, total),
      if (speed.isNotEmpty) speed,
    ].join(' · ');
  }

  /// 首页紧凑行只展示极简短词，避免被窄屏省略号截断。
  String _compactStatusText(
    BuildContext context,
    MaimaiServerStatusEntity? status,
  ) {
    if (status == null) {
      return _failed
          ? context.featureText('状态未知')
          : context.featureText('读取中…');
    }
    if (status.isHealthy) return context.l10n.homeServerAllGood;
    if (status.status == 'unknown') return context.featureText('状态未知');
    if (status.services.isNotEmpty) {
      final hasHealthy = status.services.any((s) => s.isHealthy);
      final hasUnhealthy = status.services.any((s) => !s.isHealthy);
      if (hasHealthy && hasUnhealthy) {
        return context.l10n.homeServerPartialIssue;
      }
    }
    return context.featureText('服务异常');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final status = _status;

    final Color accent;
    if (status == null) {
      accent = scheme.outline;
    } else {
      accent = status.status == 'normal'
          ? AppColors.successForeground(theme.brightness)
          : AppColors.warningOrange(theme.brightness);
    }
    return _HomeActionStatusCard(
      actionIcon: Icons.refresh_rounded,
      actionHeadline: context.featureText('更新成绩数据'),
      secondaryLabel: context.featureText('服务器'),
      statusText: _compactStatusText(context, status),
      statusAccent: accent,
      onPrimaryTap: widget.onPrimaryTap,
      onSecondaryTap: widget.onSecondaryTap,
      busy: widget.busy,
    );
  }
}
