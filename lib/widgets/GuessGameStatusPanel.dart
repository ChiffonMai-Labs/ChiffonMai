import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppDialogs.dart';
import 'AppUi.dart';
import 'MarqueeText.dart';
import 'SmoothLinearProgressIndicator.dart';

/// 单人猜歌共用的单行紧凑 HUD 与可展开今日战绩卡片。
///
/// 默认仅占约 48px 高度（剩余机会进度条 + 限时倒计时 + 连胜/胜率胶囊），
/// 点击右侧胶囊平滑展开完整 7 项今日统计、重置入口与当前题库筛选摘要。
class GuessGameStatusPanel extends StatefulWidget {
  const GuessGameStatusPanel({
    super.key,
    required this.roundLabel,
    required this.roundValue,
    required this.roundTotal,
    required this.stats,
    required this.onResetStats,
    required this.isGameOver,
    required this.isWon,
    this.timeLimit = 0,
    this.remainingTime = 0,
    this.answer,
    this.winMessage = '恭喜你猜对了！',
    this.filterSummary,
    this.onEditSettings,
    this.isSongCountMode = false,
  });

  final String roundLabel;
  final String roundValue;
  final String roundTotal;
  final Map<String, dynamic> stats;
  final Future<void> Function() onResetStats;
  final bool isGameOver;
  final bool isWon;
  final int timeLimit;
  final int remainingTime;
  final String? answer;
  final String winMessage;

  /// 当前生效的题库筛选摘要（展示在展开区底部）。
  final String? filterSummary;

  /// 点击筛选摘要「修改」时打开局内设置。
  final VoidCallback? onEditSettings;

  /// 是否为开字母「剩余曲数」模式。
  final bool isSongCountMode;

  @override
  State<GuessGameStatusPanel> createState() => _GuessGameStatusPanelState();
}

class _GuessGameStatusPanelState extends State<GuessGameStatusPanel> {
  bool _expanded = false;
  bool _resetting = false;

  num _stat(String key) => widget.stats[key] as num? ?? 0;

  Future<void> _resetStats() async {
    if (_resetting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlertDialog(
        title: Text(context.l10n.flowResetTodaySStatistics),
        content: Text(context.l10n.flowClearTodaySCorrectIncorrectGuessesTimes),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.featureCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.flowReset),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _resetting = true);
    try {
      await widget.onResetStats();
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  Widget _buildMetric(
    BuildContext context, {
    required String value,
    required String label,
    Color? valueColor,
    Widget? valueLeading,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (valueLeading != null) ...[
                valueLeading,
                const SizedBox(width: 2),
              ],
              Text(
                value,
                style: AppTheme.number(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color: valueColor ?? scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final l10n = context.l10n;
    final motion =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);

    final remaining = widget.remainingTime
        .clamp(0, widget.timeLimit > 0 ? widget.timeLimit : 0);
    final roundCount = int.tryParse(widget.roundValue)?.toDouble();
    final roundTotal = int.tryParse(widget.roundTotal);
    final remainingRatio =
        roundCount != null && roundTotal != null && roundTotal > 0
            ? (roundCount / roundTotal).clamp(0.0, 1.0)
            : null;
    final accentColor = remainingRatio == null
        ? scheme.primary
        : remainingRatio < 0.25
            ? AppColors.errorRed(brightness)
            : remainingRatio < 0.5
                ? AppColors.warningOrange(brightness)
                : scheme.primary;

    final correct = _stat('correct').toInt();
    final wrong = _stat('wrong').toInt();
    final totalGames = correct + wrong;
    final accuracyRaw = widget.stats['accuracy'] as num?;
    final accuracy = accuracyRaw != null
        ? accuracyRaw.toDouble()
        : (totalGames > 0 ? correct * 100.0 / totalGames : 0.0);
    final avgTime = _stat('avgTime').toDouble();
    final streak = _stat('streak').toInt();
    final bestStreak = _stat('bestStreak').toInt();
    final timerUrgent = widget.timeLimit > 0 &&
        !widget.isGameOver &&
        remaining / widget.timeLimit <= 0.3;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(
              alpha: brightness == Brightness.dark ? 0.28 : 0.06,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // 顶行：单行紧凑 HUD
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  // 左：剩余机会 / 剩余曲数 + 细进度条
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  '${widget.isSongCountMode ? l10n.guessRemainingSongsShort : l10n.guessRemainingShort} ',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            TextSpan(
                              text: widget.roundValue,
                              style: AppTheme.number(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: accentColor,
                              ),
                            ),
                            TextSpan(
                              text: '/${widget.roundTotal}',
                              style: AppTheme.number(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        width: 64,
                        child: SmoothLinearProgressIndicator(
                          value: remainingRatio ?? 1.0,
                          minHeight: 5,
                          color: accentColor,
                          backgroundColor: AppSurfaces.track(context),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // 中：限时倒计时胶囊（仅在开启限时时显示）
                  if (widget.timeLimit > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 14,
                            color: timerUrgent
                                ? scheme.error
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.isGameOver
                                ? l10n.guessEndedTag
                                : '${remaining}s',
                            style: AppTheme.number(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: timerUrgent
                                  ? scheme.error
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                  ],
                  // 右：连胜 + 胜率 + 折叠箭头
                  PressScale(
                    scale: 0.96,
                    child: Semantics(
                      button: true,
                      toggled: _expanded,
                      label: l10n.flowAccuracy,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _expanded = !_expanded),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusPill),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '🔥 $streak · ${accuracy.round()}%',
                                style: AppTheme.number(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                              const SizedBox(width: 2),
                              AnimatedRotation(
                                turns: _expanded ? 0.5 : 0,
                                duration: motion,
                                curve: AppDesignTokens.emphasizedCurve,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: scheme.onPrimaryContainer,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // 展开区：完整 7 项今日战绩 + 重置 + 筛选摘要
          ClipRect(
            child: AnimatedSize(
              duration: motion,
              curve: AppDesignTokens.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: AppSurfaces.hairline(context),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: _buildMetric(
                                      context,
                                      value: '$correct',
                                      label: l10n.flowCorrect2,
                                      valueColor:
                                          AppColors.successForeground(
                                              brightness),
                                      valueLeading: Icon(
                                        Icons.check_rounded,
                                        size: 15,
                                        color: AppColors.successForeground(
                                            brightness),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildMetric(
                                      context,
                                      value: '$wrong',
                                      label: '错误',
                                      valueColor: AppColors.errorRed(brightness),
                                      valueLeading: Icon(
                                        Icons.close_rounded,
                                        size: 15,
                                        color: AppColors.errorRed(brightness),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildMetric(
                                      context,
                                      value: '${accuracy.toStringAsFixed(1)}%',
                                      label: l10n.flowAccuracy,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildMetric(
                                      context,
                                      value:
                                          '${avgTime.toStringAsFixed(1)}${l10n.flowS}',
                                      label: l10n.flowAverageTime,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: _buildMetric(
                                      context,
                                      value: '$streak',
                                      label: l10n.flowCurrentStreak,
                                      valueColor: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: _buildMetric(
                                      context,
                                      value: '$bestStreak',
                                      label: l10n.flowBestStreak,
                                      valueColor: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 2,
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: PressScale(
                                        scale: 0.96,
                                        child: GestureDetector(
                                          behavior: HitTestBehavior.opaque,
                                          onTap:
                                              _resetting ? null : _resetStats,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppSurfaces.inset(context),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                      AppDesignTokens
                                                          .radiusSmall),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.restart_alt_rounded,
                                                  size: 15,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                                const SizedBox(width: 4),
                                                Flexible(
                                                  child: Text(
                                                    l10n.flowResetTodaySStatistics2,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.filterSummary != null &&
                                  widget.filterSummary!.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                PressScale(
                                  scale: 0.98,
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: widget.onEditSettings,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppSurfaces.inset(context),
                                        borderRadius: BorderRadius.circular(
                                            AppDesignTokens.radiusSmall),
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: MarqueeText(
                                              text: l10n.guessFilterSummary(
                                                widget.filterSummary!,
                                              ),
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: scheme.onSurface,
                                              ),
                                            ),
                                          ),
                                          if (widget.onEditSettings !=
                                              null) ...[
                                            const SizedBox(width: 8),
                                            Text(
                                              l10n.guessModify,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: scheme.primary,
                                              ),
                                            ),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 16,
                                              color: scheme.primary,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}
