import 'package:flutter/material.dart';

import '../l10n/AppMessages.dart';
import '../l10n/LocalizationsExtension.dart';
import '../l10n/app_localizations.dart';
import '../page/History/ScoreImprovementHistoryPage.dart';
import '../page/song_info/SongInfoPage.dart';
import '../service/History/ChartHistoryStore.dart';
import '../service/History/ScoreChangeSummary.dart';
import '../service/System/BackgroundExportService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppToast.dart';
import 'AppUi.dart';
import 'ScoreImprovementCard.dart';

/// 刷新成功后用轻提示告诉玩家「与上次相比」的变化，点「查看」展开明细。
///
/// 没有变化时什么都不做。[leading] 是调用方刚弹出的成功提示，
/// 摘要会接在它下面，避免把同步结果盖掉。
Future<void> showScoreChangeSummary({String? leading}) async {
  final pending = PendingScoreChange.take();
  if (pending == null) return;
  try {
    final summary = await pending.resolve();
    // 计算期间可能切换了账号或数据源，这时不再展示。
    if (summary == null || !await _isCurrentAccount(summary)) return;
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

/// 轻提示里的摘要文案：只取最重要的三项，避免提示过高，其余在明细里看。
String scoreChangeSummaryText(AppLocalizations l10n, ScoreChangeSummary s) {
  if (s.isBaseline) return l10n.scoreChangeBaseline;
  final before = s.ratingBefore, after = s.ratingAfter;
  final entered = s.enteredBest50Count ?? 0;
  final parts = [
    if (before != null && after != null && before != after)
      l10n.scoreChangeRating('$before', '$after', _signed(after - before)),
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

Future<void> _openSheet(ScoreChangeSummary summary) async {
  // 提示停留期间也可能切换账号，打开前再核对一次。
  if (!await _isCurrentAccount(summary)) return;
  final context = BackgroundExport.navigatorKey.currentState?.overlay?.context;
  if (context == null || !context.mounted) return;
  FocusManager.instance.primaryFocus?.unfocus();
  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    // 里面是一张张卡片，底色用页面底色才有层次。
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => ScoreChangeSheet(summary: summary),
  );
}

/// 「与上次相比」的明细：总览在上，逐张谱面复用成绩提升历史的卡片。
class ScoreChangeSheet extends StatelessWidget {
  const ScoreChangeSheet({super.key, required this.summary});

  final ScoreChangeSummary summary;

  @override
  Widget build(BuildContext context) {
    final entries = summary.entries;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, controller) => ListView.builder(
        controller: controller,
        padding: EdgeInsets.fromLTRB(AppDesignTokens.gutter, 0,
            AppDesignTokens.gutter, 16 + MediaQuery.paddingOf(context).bottom),
        // 首次同步的旧成绩可能有上百张，按需构建。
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
    final before = summary.ratingBefore, after = summary.ratingAfter;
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
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface),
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
                  StatTile(
                    label: 'Rating',
                    value: before == after ? '$after' : '$before → $after',
                    valueSize: 24,
                    trailing: before == after
                        ? null
                        : Text(
                            _signed(after - before),
                            style: AppTheme.number(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: after > before
                                  ? AppColors.successForeground(
                                      theme.brightness)
                                  : AppColors.errorRed(theme.brightness),
                            ),
                          ),
                  ),
                  const SizedBox(height: 12),
                ],
                for (var i = 0; i < stats.length; i += 3) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Row(children: [
                    for (var j = i; j < i + 3; j++) ...[
                      if (j > i) const SizedBox(width: 10),
                      Expanded(
                        child: j < stats.length
                            ? StatTile(
                                label: stats[j].$1, value: '${stats[j].$2}')
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ]),
                ],
              ],
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                      builder: (_) => const ScoreImprovementHistoryPage())),
              child: Text(l10n.featureScoreImprovementHistory),
            ),
          ),
        ],
      ),
    );
  }
}
