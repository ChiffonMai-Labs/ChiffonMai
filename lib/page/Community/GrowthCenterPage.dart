import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/FeatureLocalizations.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../l10n/app_localizations.dart';
import '../../service/Community/PlayerExperienceService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppHeader.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

const List<(int, int)> _kCheckinMilestones = <(int, int)>[
  (7, 30),
  (30, 100),
  (60, 150),
  (100, 300),
  (180, 500),
  (365, 1000),
  (730, 2000),
];

/// 成长规则底部面板，供入口卡与成长中心页复用。
Future<void> showGrowthRulesSheet(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => const _GrowthRulesSheet(),
  );
}

class _GrowthRulesSheet extends StatelessWidget {
  const _GrowthRulesSheet();

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;
    final xpParagraphs = l.xpRules
        .split('\n\n')
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty)
        .toList(growable: false);
    final sectionTitles = [
      l.xpRulesSecDailyTitle,
      l.xpRulesSecMilestoneTitle,
    ];
    final sections = <(String?, String)>[
      for (var i = 0; i < xpParagraphs.length; i++)
        (i < sectionTitles.length ? sectionTitles[i] : null, i == 0 ? "${xpParagraphs[i]} ${l.xpInteraction}" : xpParagraphs[i]),
      if (l.growthRulesBody.trim().isNotEmpty)
        (l.xpRulesSecResetTitle, l.growthRulesBody.trim()),
    ];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l.xpRulesTitle,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              PressScale(
                scale: 0.92,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(context),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < sections.length; i++) ...[
                    if (i > 0) const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMedium),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sections[i].$1 != null) ...[
                            Text(
                              sections[i].$1!,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(height: 6),
                          ],
                          Text(
                            sections[i].$2,
                            style: TextStyle(
                              fontSize: 13,
                              height: 1.55,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _GrowthActionButton(
            label: context.featureText('知道了'),
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

/// 成长中心极简页面：等级总览 + 下一里程碑进度 + 按天分组经验明细。
class GrowthCenterPage extends StatefulWidget {
  const GrowthCenterPage({super.key, required this.playerId});

  final String playerId;

  @override
  State<GrowthCenterPage> createState() => _GrowthCenterPageState();
}

class _GrowthCenterPageState extends State<GrowthCenterPage> {
  final PlayerExperienceService _service = PlayerExperienceService.instance;

  bool _busy = false;
  String? _errorMessage;
  bool _todayExpanded = false;

  @override
  void initState() {
    super.initState();
    _service.addListener(_onServiceChanged);
    unawaited(_loadCenter());
  }

  @override
  void dispose() {
    _service.removeListener(_onServiceChanged);
    super.dispose();
  }

  void _onServiceChanged() {
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _loadCenter() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _errorMessage = null;
    });
    try {
      await _service.loadCenter(widget.playerId);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = context.l10n.xpFailed;
      });
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
        });
      }
    }
  }

  (int, int)? _resolveNextMilestone(Map<String, dynamic> growth, int? days) {
    final remote = growth['nextMilestone'];
    if (remote is Map) {
      final target = (remote['days'] as num?)?.toInt();
      final reward = (remote['reward'] as num?)?.toInt();
      if (target != null && reward != null && target > 0 && reward > 0) {
        return (target, reward);
      }
      return null;
    }
    if (days == null) return null;
    for (final item in _kCheckinMilestones) {
      if (item.$1 > days) return item;
    }
    return null;
  }

  Map<String, String> _kindNames(AppLocalizations l) => {
        'checkin': l.xpCheckin,
        'post': l.xpPost,
        'rate': l.xpRate,
        'sync': l.xpSync,
        'best': l.xpBest,
        'rating': l.xpRating,
        'quiz': l.xpQuiz,
        'multi': l.xpMulti,
        'bug': l.xpBug,
        'feature': l.xpFeature,
        'survey': l.xpSurvey,
        'review': l.xpReview,
        'comment': l.xpComment,
        'attendance': l.xpAttendance,
        'explore': l.xpExplore,
        'jump': l.xpJump,
        'plan': l.xpPlan,
        'goal': l.xpGoal,
        'longGoal': l.xpLongGoal,
        'library': l.xpLibrary,
        'band': l.xpBand,
        'b50': 'Best 50',
        'fc': 'FC',
        'sss': 'SSS',
        'sssp': 'SSS+',
        'ap': 'AP',
        'app': 'AP+',
        'streak': l.xpStreak,
        'tenWins': l.xpStreak,
        'variety': l.xpVariety,
        'win': l.xpWin,
        'group': l.xpGroup,
        'event': l.xpEvent,
        'grant': l.xpGrant,
        'plate': l.xpPlate,
        'collection': l.xpCollection,
        'correction': l.xpCorrection,
        'weekly': l.xpWeek,
        'weekBonus': l.xpBonus,
      };

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final data = _service.value;
    final names = _kindNames(l);

    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            AppHeader(
              title: l.xpCenter,
              actionsEndInset: 4,
              actions: [
                IconButton(
                  tooltip: l.xpRulesTitle,
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed: () => showGrowthRulesSheet(context),
                ),
              ],
            ),
            Expanded(
              child: data?['playerId'] != widget.playerId
                  ? _buildMismatchView(context, l)
                  : _buildContent(context, l, data!, names),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMismatchView(BuildContext context, AppLocalizations l) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: AppCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.account_circle_outlined,
                  size: 36, color: scheme.outline),
              const SizedBox(height: 12),
              Text(
                l.helpCheckInAccount,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    AppLocalizations l,
    Map<String, dynamic> data,
    Map<String, String> names,
  ) {
    final today = Map<String, dynamic>.from(data['today'] as Map? ?? const {});
    final growth =
        Map<String, dynamic>.from(data['growth'] as Map? ?? const {});
    final history = data['history'] as List?;
    final hasLoadedCenter = history != null;
    final totalDays = (growth['days'] as num?)?.toInt();
    final nextMilestone = _resolveNextMilestone(growth, totalDays);
    final bottomPadding = MediaQuery.viewPaddingOf(context).bottom;

    return RefreshIndicator(
      onRefresh: _loadCenter,
      child: Center(
        child: ConstrainedBox(
          constraints:
              const BoxConstraints(maxWidth: AppDesignTokens.maxPageWidth),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              8,
              AppDesignTokens.gutter,
              28 + bottomPadding,
            ),
            children: [
              _buildHeroCard(context, l, data, today, totalDays, names),
              if (totalDays != null && nextMilestone != null) ...[
                const SizedBox(height: AppDesignTokens.cardGap),
                _buildMilestoneCard(
                  context,
                  l,
                  totalDays: totalDays,
                  targetDays: nextMilestone.$1,
                  reward: nextMilestone.$2,
                ),
              ],
              if (_busy && hasLoadedCenter) ...[
                const SizedBox(height: 10),
                const ClipRRect(
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                  child: SmoothLinearProgressIndicator(minHeight: 3),
                ),
              ],
              if (_errorMessage != null && hasLoadedCenter) ...[
                const SizedBox(height: AppDesignTokens.cardGap),
                _buildInlineErrorBanner(context, l),
              ],
              const SizedBox(height: 18),
              if (!hasLoadedCenter && _busy)
                _buildLoadingCard()
              else if (!hasLoadedCenter && _errorMessage != null)
                _buildErrorCard(context, l)
              else
                _buildHistorySection(context, l, history ?? const [], names),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard(
    BuildContext context,
    AppLocalizations l,
    Map<String, dynamic> data,
    Map<String, dynamic> today,
    int? totalDays,
    Map<String, String> names,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final level = (data['level'] as num?)?.toInt() ?? 1;
    final current = (data['levelExperience'] as num?)?.toInt() ?? 0;
    final rawNext = (data['nextLevelExperience'] as num?)?.toInt() ?? 100;
    final next = rawNext <= 0 ? 100 : rawNext;
    final remaining = (next - current).clamp(0, next);

    final todayItems = <(String, int)>[];
    var todayTotal = 0;
    for (final entry in today.entries) {
      final value = entry.value;
      if (value is num && value.toInt() > 0) {
        final amount = value.toInt();
        todayTotal += amount;
        todayItems.add((names[entry.key] ?? 'EXP', amount));
      }
    }

    return AppCard(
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
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  height: 1.0,
                  color: AppColors.experienceLevel(scheme, level),
                ),
              ),
              if (totalDays != null) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.11),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusPill),
                      ),
                      child: Text(
                        l.xpTotalCheckinDays('$totalDays'),
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          SmoothLinearProgressIndicator(
            value: (current / next).clamp(0.0, 1.0),
            minHeight: 8,
            backgroundColor: AppSurfaces.track(context),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              Text(
                '$current / $next EXP',
                maxLines: 1,
                softWrap: false,
                style: AppTheme.number(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerEnd,
                    child: Text(
                      l.xpNeedToLevelUp('$remaining'),
                      maxLines: 1,
                      softWrap: false,
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          PressScale(
            scale: 0.985,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: todayItems.isEmpty
                  ? null
                  : () => setState(() => _todayExpanded = !_todayExpanded),
              child: AnimatedSize(
                duration:
                    AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
                curve: AppDesignTokens.emphasizedCurve,
                alignment: Alignment.topCenter,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              todayTotal > 0
                                  ? l.xpTodayEarned('$todayTotal')
                                  : l.xpTodayEmpty,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: todayTotal > 0
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          if (todayItems.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              _todayExpanded
                                  ? l.xpCollapseDetails
                                  : l.xpExpandDetails,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              _todayExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ],
                      ),
                      if (_todayExpanded && todayItems.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Container(
                          height: 1,
                          color: AppSurfaces.hairline(context),
                        ),
                        const SizedBox(height: 6),
                        for (final item in todayItems)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.$1,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                Text(
                                  '+${item.$2}',
                                  style: AppTheme.number(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMilestoneCard(
    BuildContext context,
    AppLocalizations l, {
    required int totalDays,
    required int targetDays,
    required int reward,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final success = AppColors.successGreen(theme.brightness);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l.xpNextMilestoneTitle('$targetDays'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(
                    l.xpNextMilestoneProgress(
                      '$totalDays',
                      '$targetDays',
                      '$reward',
                    ),
                    maxLines: 1,
                    softWrap: false,
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: success,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          SmoothLinearProgressIndicator(
            value: (totalDays / targetDays).clamp(0.0, 1.0),
            minHeight: 6,
            color: success,
            backgroundColor: AppSurfaces.track(context),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingCard() {
    return const AppCard(
      padding: EdgeInsets.symmetric(vertical: 36, horizontal: 16),
      child: Center(child: CircularProgressIndicator.adaptive()),
    );
  }

  Widget _buildErrorCard(BuildContext context, AppLocalizations l) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 34, color: scheme.outline),
          const SizedBox(height: 10),
          Text(
            _errorMessage ?? l.xpFailed,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 14),
          _GrowthActionButton(label: l.flowRetry, onTap: _loadCenter),
        ],
      ),
    );
  }

  Widget _buildInlineErrorBanner(BuildContext context, AppLocalizations l) {
    final warning = AppColors.warningOrange(Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: warning.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline_rounded, size: 18, color: warning),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage ?? l.xpFailed,
              style: TextStyle(fontSize: 12, height: 1.4, color: warning),
            ),
          ),
          const SizedBox(width: 8),
          PressScale(
            scale: 0.95,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _busy ? null : _loadCenter,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  l.flowRetry,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: warning,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorySection(
    BuildContext context,
    AppLocalizations l,
    List<dynamic> history,
    Map<String, String> names,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final rows = history.whereType<Map>().toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.xpTabHistory,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                l.xpHistory,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (rows.isEmpty)
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 20),
            child: Column(
              children: [
                Icon(Icons.history_rounded, size: 36, color: scheme.outline),
                const SizedBox(height: 10),
                Text(
                  l.xpHistoryEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        else
          ..._buildGroupedDayCards(context, rows, names),
      ],
    );
  }

  List<Widget> _buildGroupedDayCards(
    BuildContext context,
    List<Map> rows,
    Map<String, String> names,
  ) {
    // 保留服务端原始顺序，按天分组汇总当日小计。
    final groups = <({String day, int total, List<Map> items})>[];
    final indexByDay = <String, int>{};
    for (final row in rows) {
      final day = row['day']?.toString() ?? '';
      final amount = (row['amount'] as num?)?.toInt() ?? 0;
      final existingIdx = indexByDay[day];
      if (existingIdx == null) {
        indexByDay[day] = groups.length;
        groups.add((day: day, total: amount, items: [row]));
      } else {
        final prev = groups[existingIdx];
        prev.items.add(row);
        groups[existingIdx] = (
          day: prev.day,
          total: prev.total + amount,
          items: prev.items,
        );
      }
    }

    return [
      for (var i = 0; i < groups.length; i++) ...[
        if (i > 0) const SizedBox(height: AppDesignTokens.cardGap),
        _buildHistoryDayCard(context, groups[i], names),
      ],
    ];
  }

  Widget _buildHistoryDayCard(
    BuildContext context,
    ({String day, int total, List<Map> items}) group,
    Map<String, String> names,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  group.day,
                  style: AppTheme.number(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                '+${group.total} EXP',
                style: AppTheme.number(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: AppSurfaces.hairline(context)),
          const SizedBox(height: 8),
          for (var i = 0; i < group.items.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _buildHistoryEntryRow(
              context,
              kind: group.items[i]['kind']?.toString() ?? '',
              label: names[group.items[i]['kind']] ?? 'EXP',
              amount: (group.items[i]['amount'] as num?)?.toInt() ?? 0,
              brightness: brightness,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHistoryEntryRow(
    BuildContext context, {
    required String kind,
    required String label,
    required int amount,
    required Brightness brightness,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final style = _historyVisualOf(kind, scheme, brightness);

    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: style.color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(style.icon, size: 17, color: style.color),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '+$amount',
          style: AppTheme.number(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: scheme.primary,
          ),
        ),
      ],
    );
  }

  ({IconData icon, Color color}) _historyVisualOf(
    String kind,
    ColorScheme scheme,
    Brightness brightness,
  ) {
    final success = AppColors.successGreen(brightness);
    final warning = AppColors.warningOrange(brightness);
    return switch (kind) {
      'checkin' => (icon: Icons.event_available_rounded, color: scheme.primary),
      'attendance' => (icon: Icons.auto_awesome_rounded, color: success),
      'sync' => (icon: Icons.sync_rounded, color: scheme.primary),
      'survey' => (icon: Icons.edit_note_rounded, color: warning),
      'post' || 'comment' => (
          icon: Icons.chat_bubble_outline_rounded,
          color: warning,
        ),
      'rate' || 'review' => (icon: Icons.star_outline_rounded, color: warning),
      'bug' || 'feature' || 'correction' => (
          icon: Icons.assignment_turned_in_outlined,
          color: warning,
        ),
      'quiz' || 'streak' || 'tenWins' || 'variety' => (
          icon: Icons.music_note_rounded,
          color: success,
        ),
      'multi' || 'win' || 'group' => (
          icon: Icons.groups_rounded,
          color: warning,
        ),
      'best' || 'rating' || 'jump' || 'explore' || 'goal' || 'plan' || 'longGoal' || 'fc' || 'sss' || 'sssp' || 'ap' || 'app' || 'b50' || 'band' || 'library' || 'plate' || 'collection' => (
          icon: Icons.trending_up_rounded,
          color: success,
        ),
      _ => (icon: Icons.auto_awesome_rounded, color: scheme.primary),
    };
  }
}

class _GrowthActionButton extends StatelessWidget {
  const _GrowthActionButton({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.96,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: scheme.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
