import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/AppMessages.dart';
import '../l10n/LocalizationsExtension.dart';
import '../l10n/app_localizations.dart';
import '../page/Attendance/NextPlayQueuePage.dart';
import '../page/History/ScoreImprovementHistoryPage.dart';
import '../page/song_info/SongInfoPage.dart';
import '../service/History/ChartHistoryStore.dart';
import '../service/History/ScoreChangeSummary.dart';
import '../service/History/ScoreImprovementCore.dart';
import '../service/System/BackgroundExportService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/CoverUtil.dart';
import 'AppToast.dart';
import 'AppUi.dart';
import 'MarqueeText.dart';
import 'ScoreImprovementCard.dart';

/// 刷新成功后持久化本次变化摘要并弹出轻提示，点「查看」展开明细面板。
///
/// 没有变化时什么都不做。[leading] 是调用方刚弹出的成功提示，
/// 摘要会接在它下面，避免把同步结果盖掉。
Future<void> showScoreChangeSummary({String? leading}) async {
  final pending = PendingScoreChange.take();
  if (pending == null) return;
  try {
    final summary = await pending.resolve();
    // 计算期间可能切换了账号或数据源，这时不再展示也不覆盖持久化记录。
    if (summary == null || !await _isCurrentAccount(summary)) return;
    if (!summary.isBaseline && summary.entries.isNotEmpty) {
      unawaited(LatestSyncSummaryStore.instance.record(summary));
    }
    final text = scoreChangeSummaryText(appL10n, summary);
    AppToast.show(
      leading == null ? text : '$leading\n$text',
      tone: AppToastTone.success,
      actionLabel: summary.isBaseline ? null : appL10n.flowView,
      onAction: summary.isBaseline ? null : () => _openSheet(summary),
    );
  } catch (error) {
    // 摘要只是附加信息，算不出来不影响刷新结果。
    debugPrint('[History] 生成刷新摘要失败（忽略）: $error');
  }
}

Future<bool> _isCurrentAccount(ScoreChangeSummary summary) async =>
    await ChartHistoryStore.storageKey() == summary.accountKey;

/// 轻提示里的摘要文案：只取最重要的三项，避免提示过高，其余在首页卡片和明细里看。
String scoreChangeSummaryText(AppLocalizations l10n, ScoreChangeSummary s) {
  if (s.isBaseline) return l10n.scoreChangeBaseline;
  final before = s.ratingBefore, after = s.ratingAfter;
  final entered = s.enteredBest50Count ?? 0;
  final parts = [
    if (before != null && after != null && before != after)
      l10n.scoreChangeRating('$before', '$after', _signed(after - before)),
    if (s.completedNextPlay.isNotEmpty)
      l10n.scoreChangeNextPlayCompleted(s.completedNextPlay.length),
    if (s.improvedCount > 0) l10n.scoreChangeImproved(s.improvedCount),
    if (entered > 0) l10n.scoreChangeEnteredBest50(entered),
    if (s.firstApCount > 0) l10n.scoreChangeFirstAp(s.firstApCount),
    if (s.firstSssPlusCount > 0)
      l10n.scoreChangeFirstSssPlus(s.firstSssPlusCount),
    if (s.newChartCount > 0) l10n.scoreChangeNewCharts(s.newChartCount),
  ];
  return [l10n.scoreChangeSinceLast, ...parts.take(3)].join(' · ');
}

String _signed(int value) => value > 0 ? '+$value' : '$value';

String _relativeTimeLabel(BuildContext context, int recordedAtMs) {
  final l10n = context.l10n;
  if (recordedAtMs <= 0) return '';
  final diff =
      DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(recordedAtMs));
  if (diff.inSeconds < 60) return l10n.scoreChangeJustNow;
  if (diff.inMinutes < 60) return l10n.scoreChangeMinutesAgo(diff.inMinutes);
  if (diff.inHours < 24) return l10n.scoreChangeHoursAgo(diff.inHours);
  return l10n.scoreChangeDaysAgo(diff.inDays.clamp(1, 30));
}

Future<void> _openSheet(ScoreChangeSummary summary) async {
  // 提示停留期间也可能切换账号，打开前再核对一次。
  if (!await _isCurrentAccount(summary)) return;
  final context = BackgroundExport.navigatorKey.currentState?.overlay?.context;
  if (context == null || !context.mounted) return;
  FocusManager.instance.primaryFocus?.unfocus();
  await showScoreChangeSheet(context, summary);
}

/// 打开「与上次相比」明细底部面板。
Future<void> showScoreChangeSheet(
  BuildContext context,
  ScoreChangeSummary summary,
) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => ScoreChangeSheet(summary: summary),
  );
}

/// 首页「上次同步变化」可展开卡片：收起态一眼读出 Rating 涨幅、突破计数与下次想玩完成数，
/// 展开态呈现代表性提升谱面、想玩完成清单及完整明细入口。
class HomeSyncSummaryCard extends StatefulWidget {
  const HomeSyncSummaryCard({
    super.key,
    required this.summary,
    required this.onDismiss,
  });

  final ScoreChangeSummary summary;
  final VoidCallback onDismiss;

  @override
  State<HomeSyncSummaryCard> createState() => _HomeSyncSummaryCardState();
}

class _HomeSyncSummaryCardState extends State<HomeSyncSummaryCard> {
  bool _expanded = false;

  void _toggleExpanded() => setState(() => _expanded = !_expanded);

  void _openSong(BuildContext context, DailyScoreImprovement entry) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => SongInfoPage(
        songId: entry.after.songId.toString(),
        initialLevelIndex: entry.after.levelIndex,
      ),
    ));
  }

  void _openNextPlayQueue(BuildContext context) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const NextPlayQueuePage(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final s = widget.summary;
    final motion =
        AppDesignTokens.motion(context, const Duration(milliseconds: 240));
    final relativeTime = _relativeTimeLabel(context, s.recordedAtMs);

    final before = s.ratingBefore;
    final after = s.ratingAfter;
    final ratingDelta =
        before != null && after != null ? after - before : null;
    final entered = s.enteredBest50Count ?? 0;
    final previewEntries = s.entries.take(3).toList(growable: false);

    return AppCard(
      radius: AppDesignTokens.radiusCard,
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 顶行：图标 + 标题与相对时间 + 展开箭头 + 关闭按钮（零波纹）
          Row(
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: _expanded,
                  label: l10n.scoreChangeExpandTooltip,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleExpanded,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 18,
                              color: scheme.onPrimaryContainer,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  l10n.scoreChangeHomeCardTitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                if (relativeTime.isNotEmpty)
                                  Text(
                                    relativeTime,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              _QuietIconAction(
                tooltip: l10n.scoreChangeExpandTooltip,
                onTap: _toggleExpanded,
                child: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0.0,
                  duration: motion,
                  curve: AppDesignTokens.emphasizedCurve,
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 20,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              _QuietIconAction(
                tooltip: l10n.scoreChangeDismissTooltip,
                onTap: widget.onDismiss,
                child: Icon(
                  Icons.close_rounded,
                  size: 17,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // 亮点胶囊区
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Wrap(
              spacing: 5.5,
              runSpacing: 5.5,
              children: [
                if (ratingDelta != null && ratingDelta != 0)
                  _HighlightPill(
                    icon: ratingDelta > 0
                        ? Icons.trending_up_rounded
                        : Icons.trending_down_rounded,
                    text: 'Rating ${_signed(ratingDelta)}',
                    background: ratingDelta > 0
                        ? AppColors.successSurface(brightness)
                        : AppColors.dangerSurface(brightness),
                    foreground: ratingDelta > 0
                        ? AppColors.successForeground(brightness)
                        : AppColors.dangerForeground(brightness),
                    numeric: true,
                  ),
                if (s.completedNextPlay.isNotEmpty)
                  _HighlightPill(
                    icon: Icons.task_alt_rounded,
                    text: l10n
                        .scoreChangeNextPlayCompleted(s.completedNextPlay.length),
                    background: scheme.primaryContainer,
                    foreground: scheme.onPrimaryContainer,
                  ),
                if (s.improvedCount > 0)
                  _HighlightPill(
                    text:
                        '${l10n.scoreChangeImprovedLabel} ${s.improvedCount}',
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurface,
                    borderColor: scheme.outlineVariant,
                    numeric: true,
                  ),
                if (entered > 0)
                  _HighlightPill(
                    text: '${l10n.scoreChangeEnteredBest50Label} $entered',
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurface,
                    borderColor: scheme.outlineVariant,
                    numeric: true,
                  ),
                if (s.firstApCount > 0)
                  _HighlightPill(
                    text: '${l10n.scoreChangeFirstApLabel} ${s.firstApCount}',
                    background: AppColors.warningSurface(brightness),
                    foreground: AppColors.warningForeground(brightness),
                    numeric: true,
                  ),
                if (s.firstSssPlusCount > 0)
                  _HighlightPill(
                    text:
                        '${l10n.scoreChangeFirstSssPlusLabel} ${s.firstSssPlusCount}',
                    background: AppColors.warningSurface(brightness),
                    foreground: AppColors.warningForeground(brightness),
                    numeric: true,
                  ),
                if (s.newChartCount > 0)
                  _HighlightPill(
                    text:
                        '${l10n.scoreChangeNewChartsLabel} ${s.newChartCount}',
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurface,
                    borderColor: scheme.outlineVariant,
                    numeric: true,
                  ),
              ],
            ),
          ),
          // 展开明细区
          AnimatedSize(
            duration: motion,
            curve: AppDesignTokens.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: !_expanded
                ? const SizedBox.shrink()
                : AnimatedOpacity(
                    opacity: _expanded ? 1 : 0,
                    duration: motion,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 6, top: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Divider(
                            height: 1,
                            color: scheme.outlineVariant.withValues(alpha: 0.7),
                          ),
                          if (before != null &&
                              after != null &&
                              before != after) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Text(
                                  'Rating',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$before → $after',
                                  style: AppTheme.number(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (previewEntries.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            for (var i = 0; i < previewEntries.length; i++) ...[
                              if (i > 0) const SizedBox(height: 8),
                              _CompactScoreRow(
                                entry: previewEntries[i],
                                onTap: () =>
                                    _openSong(context, previewEntries[i]),
                              ),
                            ],
                          ],
                          if (s.completedNextPlay.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            _NextPlayCompletedStrip(
                              items: s.completedNextPlay,
                              onViewQueue: () => _openNextPlayQueue(context),
                            ),
                          ],
                          const SizedBox(height: 10),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: LinkPill(
                              label: l10n.scoreChangeViewAllDetail(
                                s.entries.length,
                              ),
                              onTap: () => showScoreChangeSheet(context, s),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _QuietIconAction extends StatelessWidget {
  const _QuietIconAction({
    required this.tooltip,
    required this.onTap,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: SizedBox(width: 34, height: 34, child: Center(child: child)),
        ),
      ),
    );
  }
}

class _HighlightPill extends StatelessWidget {
  const _HighlightPill({
    this.icon,
    required this.text,
    required this.background,
    required this.foreground,
    this.borderColor,
    this.numeric = false,
  });

  final IconData? icon;
  final String text;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final bool numeric;

  @override
  Widget build(BuildContext context) {
    final textStyle = numeric
        ? AppTheme.number(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: foreground,
          )
        : TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: foreground,
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        border: borderColor == null
            ? null
            : Border.all(color: borderColor!, width: 0.75),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: foreground),
            const SizedBox(width: 3.5),
          ],
          Text(text, style: textStyle),
        ],
      ),
    );
  }
}

class _CompactScoreRow extends StatelessWidget {
  const _CompactScoreRow({
    required this.entry,
    required this.onTap,
  });

  final DailyScoreImprovement entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final after = entry.after;
    final before = entry.before;
    final songId = after.songId.toString();
    final delta = before == null ? null : after.achievement - before.achievement;
    final showDelta = delta != null && delta.abs() >= 0.0001;
    final deltaPositive = (delta ?? 0) > 0;

    return PressScale(
      scale: 0.985,
      child: Material(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 10, 7),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: CoverUtil.buildCoverWidgetWithContext(
                      context,
                      songId,
                      38,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      MarqueeText(
                        text: after.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          ChartDifficultyBadge(
                            levelIndex: after.levelIndex,
                            songId: songId,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            after.ds.toStringAsFixed(1),
                            style: AppTheme.number(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${after.achievement.toStringAsFixed(4)}%',
                      style: AppTheme.number(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (showDelta)
                      Text(
                        '${deltaPositive ? '+' : ''}${delta.toStringAsFixed(4)}%',
                        style: AppTheme.number(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: deltaPositive
                              ? AppColors.successForeground(brightness)
                              : AppColors.dangerForeground(brightness),
                        ),
                      )
                    else if (entry.isNewChart)
                      Text(
                        context.l10n.flowFirstRecord,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: scheme.primary,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NextPlayCompletedStrip extends StatelessWidget {
  const _NextPlayCompletedStrip({
    required this.items,
    required this.onViewQueue,
  });

  final List<NextPlayCompletedItem> items;
  final VoidCallback onViewQueue;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final names = items.take(3).map((e) => e.title).join('、');
    final suffix = items.length > 3 ? '…' : '';
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 9, 10, 9),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withValues(alpha: 0.42),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.75),
          width: 0.75,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.task_alt_rounded, size: 17, color: scheme.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.scoreChangeNextPlayBannerTitle(items.length),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  '$names$suffix',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LinkPill(
            label: l10n.scoreChangeNextPlayViewQueue,
            onTap: onViewQueue,
          ),
        ],
      ),
    );
  }
}

/// 「与上次相比」的明细：总览在上，联动下次想玩达成卡片，逐张谱面复用成绩提升历史的卡片。
class ScoreChangeSheet extends StatelessWidget {
  const ScoreChangeSheet({super.key, required this.summary});

  final ScoreChangeSummary summary;

  @override
  Widget build(BuildContext context) {
    final entries = summary.entries;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.68,
      minChildSize: 0.42,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView.builder(
        controller: controller,
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        // 首次同步的旧成绩可能有上百张，按需构建（§22.14）。
        itemCount: entries.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) return _buildHeader(context);
          final entry = entries[index - 1];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppDesignTokens.cardGap),
            child: ScoreImprovementCard(
              entry: entry,
              onOpen: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => SongInfoPage(
                  songId: entry.after.songId.toString(),
                  initialLevelIndex: entry.after.levelIndex,
                ),
              )),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final before = summary.ratingBefore, after = summary.ratingAfter;
    final delta = before != null && after != null ? after - before : null;
    final entered = summary.enteredBest50Count ?? 0;
    final stats = [
      if (summary.improvedCount > 0)
        (l10n.scoreChangeImprovedLabel, summary.improvedCount),
      if (summary.newChartCount > 0)
        (l10n.scoreChangeNewChartsLabel, summary.newChartCount),
      if (entered > 0) (l10n.scoreChangeEnteredBest50Label, entered),
      if (summary.firstSssPlusCount > 0)
        (l10n.scoreChangeFirstSssPlusLabel, summary.firstSssPlusCount),
      if (summary.firstApCount > 0)
        (l10n.scoreChangeFirstApLabel, summary.firstApCount),
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDesignTokens.cardGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.scoreChangeSinceLast,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.scoreChangeNote,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: AppDesignTokens.cardGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (before != null && after != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rating',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 3),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                before == after
                                    ? '$after'
                                    : '$before → $after',
                                style: AppTheme.number(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (delta != null && delta != 0)
                        _HighlightPill(
                          icon: delta > 0
                              ? Icons.trending_up_rounded
                              : Icons.trending_down_rounded,
                          text: _signed(delta),
                          background: delta > 0
                              ? AppColors.successSurface(brightness)
                              : AppColors.dangerSurface(brightness),
                          foreground: delta > 0
                              ? AppColors.successForeground(brightness)
                              : AppColors.dangerForeground(brightness),
                          numeric: true,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                for (var i = 0; i < stats.length; i += 3) ...[
                  if (i > 0) const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var j = i; j < i + 3; j++) ...[
                        if (j > i) const SizedBox(width: 8),
                        Expanded(
                          child: j < stats.length
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppSurfaces.inset(context),
                                    borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusSmall,
                                    ),
                                  ),
                                  child: StatTile(
                                    label: stats[j].$1,
                                    value: '${stats[j].$2}',
                                    valueSize: 18,
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (summary.completedNextPlay.isNotEmpty) ...[
            const SizedBox(height: AppDesignTokens.cardGap),
            _buildNextPlayCard(context, summary.completedNextPlay),
          ],
          const SizedBox(height: 4),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ScoreImprovementHistoryPage(),
                ),
              ),
              child: Text(l10n.featureScoreImprovementHistory),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextPlayCard(
    BuildContext context,
    List<NextPlayCompletedItem> items,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.task_alt_rounded, size: 17, color: scheme.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.scoreChangeNextPlayBannerTitle(items.length),
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              LinkPill(
                label: l10n.scoreChangeNextPlayViewQueue,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const NextPlayQueuePage(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            PressScale(
              scale: 0.985,
              child: Material(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SongInfoPage(
                        songId: items[i].songId,
                        initialLevelIndex: items[i].levelIndex,
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        ChartDifficultyBadge(
                          levelIndex: items[i].levelIndex,
                          songId: items[i].songId,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MarqueeText(
                            text: items[i].title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${items[i].achievement.toStringAsFixed(4)}%',
                              style: AppTheme.number(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                              ),
                            ),
                            if (items[i].reachedTarget)
                              Text(
                                l10n.nextPlayTargetReached,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      AppColors.successForeground(brightness),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
