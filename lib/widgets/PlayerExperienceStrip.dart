import 'package:flutter/material.dart';

import '../l10n/FeatureLocalizations.dart';
import '../l10n/LocalizationsExtension.dart';
import '../page/Community/GrowthCenterPage.dart';
import '../service/Community/PlayerExperienceService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppUi.dart';
import 'SmoothLinearProgressIndicator.dart';

class PlayerExperienceStrip extends StatelessWidget {
  final Map<String, dynamic> data;
  final String? message;

  /// 放在等级这一行末尾，和等级垂直居中。
  final Widget? trailing;

  const PlayerExperienceStrip({
    super.key,
    required this.data,
    this.message,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final current = (data['levelExperience'] as num?) ?? 0;
    final rawNext = (data['nextLevelExperience'] as num?) ?? 100;
    final next = rawNext <= 0 ? 100 : rawNext;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(
          'Lv.${data['level'] ?? 1}',
          style: AppTheme.number(
            fontSize: 22,
            fontWeight: FontWeight.w800,
            height: 1.0,
            color: AppColors.experienceLevel(scheme, (data['level'] as num?)?.toInt() ?? 1),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text.rich(
                TextSpan(
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.2,
                    color: scheme.onSurfaceVariant,
                  ),
                  children: [
                    TextSpan(
                      text: context.l10n
                          .homeStreak((data['streak'] as num?)?.toInt() ?? 0),
                    ),
                    const WidgetSpan(
                      alignment: PlaceholderAlignment.baseline,
                      baseline: TextBaseline.alphabetic,
                      child: SizedBox(width: 10),
                    ),
                    TextSpan(
                      text: '$current / $next EXP',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.2,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                maxLines: 1,
                softWrap: false,
              ),
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ]),
      const SizedBox(height: 8),
      SmoothLinearProgressIndicator(
        value: (current / next).clamp(0.0, 1.0),
        minHeight: 6,
      ),
      if (message != null && message!.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            message!,
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ),
    ]);
  }
}

/// 自己的成长信息与排行榜公开开关无关，切换账号时读取该账号缓存。
class MyPlayerExperience extends StatelessWidget {
  const MyPlayerExperience({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<Map<String, dynamic>?>(
      valueListenable: PlayerExperienceService.instance,
      builder: (context, data, _) {
        if (data == null) {
          return Row(children: [
            Expanded(
              child: Text(
                // 启动后读到缓存之前还没有文案
                PlayerExperienceService.instance.message.isEmpty
                    ? context.featureText('正在读取成长记录…')
                    : PlayerExperienceService.instance.message,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 13,
                ),
              ),
            ),
            const _GrowthRulesButton(),
          ]);
        }

        final level = (data['level'] as num?)?.toInt() ?? 1;
        final streak = (data['streak'] as num?)?.toInt() ?? 0;
        final totalDays = ((data['growth'] as Map?)?['days'] as num?)?.toInt();
        final daysLabel = totalDays != null && totalDays > 0
            ? context.l10n.xpTotalCheckinDays('$totalDays')
            : (streak > 0 ? context.l10n.homeStreak(streak) : '');
        final current = (data['levelExperience'] as num?)?.toInt() ?? 0;
        final rawNext = (data['nextLevelExperience'] as num?)?.toInt() ?? 100;
        final next = rawNext <= 0 ? 100 : rawNext;
        final statusMessage = PlayerExperienceService.instance.message;

        return PressScale(
          scale: 0.98,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openGrowth(context, data),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'Lv.$level',
                      maxLines: 1,
                      softWrap: false,
                      style: AppTheme.number(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.0,
                        color: AppColors.experienceLevel(scheme, level),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: daysLabel.isEmpty
                            ? const SizedBox.shrink()
                            : FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Text(
                                  daysLabel,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w500,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.fromLTRB(10, 4, 6, 4),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.11),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            context.l10n.xpCenter,
                            maxLines: 1,
                            softWrap: false,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.primary,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 16,
                            color: scheme.primary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SmoothLinearProgressIndicator(
                  value: (current / next).clamp(0.0, 1.0),
                  minHeight: 7,
                  backgroundColor: AppSurfaces.track(context),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        statusMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      '$current / $next',
                      maxLines: 1,
                      softWrap: false,
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// 成长规则按钮：图标贴右，和下方经验条的右端对齐。
class _GrowthRulesButton extends StatelessWidget {
  const _GrowthRulesButton();

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: context.l10n.xpRulesTitle,
        icon: const Icon(Icons.info_outline, size: 20),
        padding: EdgeInsets.zero,
        alignment: Alignment.centerRight,
        constraints: const BoxConstraints.tightFor(width: 32, height: 32),
        style: IconButton.styleFrom(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        onPressed: () => showGrowthRulesSheet(context),
      );
}

void _openGrowth(BuildContext context, Map<String, dynamic> data) {
  final player = data['playerId'];
  if (player is! String) return;
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => GrowthCenterPage(playerId: player)),
  );
}
