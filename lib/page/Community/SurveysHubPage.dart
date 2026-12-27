import 'package:flutter/material.dart';

import '../../entity/Community/AppSurvey.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssuesService.dart';
import '../../service/Community/SurveysService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import 'SurveyFillPage.dart';
import 'SurveyResultPage.dart';
import 'SurveyUiWidgets.dart';

/// 自建问卷调查中心：展示总览统计、状态筛选与问卷卡片列表。
class SurveysHubPage extends StatefulWidget {
  const SurveysHubPage({super.key});

  @override
  State<SurveysHubPage> createState() => _SurveysHubPageState();
}

class _SurveysHubPageState extends State<SurveysHubPage> {
  final ListEntrance _entrance = ListEntrance();

  SurveyHubStats _stats = const SurveyHubStats();
  List<AppSurveySummary> _items = const [];
  bool _loading = true;
  AppError? _loadError;

  String _statusFilter = 'all';
  bool _mineOnly = false;
  bool _isAdmin = false;
  int _queryRevision = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final key = await IssuesService.instance.loadAdminKey();
    if (mounted) {
      setState(() => _isAdmin = key != null);
    }
    await _load();
  }

  Future<void> _load() async {
    final rev = ++_queryRevision;
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final result = await SurveysService.instance.fetchSurveys(
        status: _statusFilter,
        mineOnly: _mineOnly,
        includeDrafts: _isAdmin,
      );
      if (!mounted || rev != _queryRevision) return;
      // 客户端兜底防御：普通玩家绝对不显示草稿态问卷。
      final visibleItems = _isAdmin
          ? result.items
          : result.items
              .where((e) => e.status != SurveyStatus.draft)
              .toList(growable: false);
      setState(() {
        _stats = result.stats;
        _items = visibleItems;
        _loading = false;
      });
    } catch (e, stack) {
      if (!mounted || rev != _queryRevision) return;
      setState(() {
        _loading = false;
        _loadError = e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '加载问卷列表',
                source: 'chiffonmai',
              );
      });
    }
  }

  void _selectFilter({String status = 'all', bool mine = false}) {
    if (_statusFilter == status && _mineOnly == mine) return;
    setState(() {
      _statusFilter = status;
      _mineOnly = mine;
    });
    _load();
  }

  Future<void> _unlockAdminMode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final unlocked = await showDialog<bool>(
      context: context,
      builder: (_) => const SurveyAdminUnlockDialog(),
    );
    if (!mounted || unlocked != true) return;
    setState(() => _isAdmin = true);
    AppToast.show(l10n.issueAdminKeyUnlocked, tone: AppToastTone.success);
    await _load();
  }

  Future<void> _exitAdminMode() async {
    final l10n = context.l10n;
    await IssuesService.instance.clearAdminKey();
    if (!mounted) return;
    setState(() {
      _isAdmin = false;
      if (_statusFilter == 'draft') _statusFilter = 'all';
    });
    AppToast.show(l10n.issueAdminKeyCleared, tone: AppToastTone.info);
    await _load();
  }

  Future<void> _openSurvey(AppSurveySummary item) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final shouldFill = item.isAcceptingResponses && !item.hasSubmitted;
    await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => shouldFill
            ? SurveyFillPage(
                surveyKey: item.slug,
                initialSummary: item,
                isAdmin: _isAdmin,
              )
            : SurveyResultPage(
                surveyKey: item.slug,
                initialSummary: item,
                isAdmin: _isAdmin,
              ),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return BackgroundPageScaffold(
      title: l10n.featureSurvey,
      resizeToAvoidBottomInset: false,
      actions: [
        IconButton(
          tooltip: l10n.flowRetry,
          onPressed: _loading ? null : _load,
          icon: _loading && _items.isNotEmpty
              ? const ExpressiveLoadingIndicator(size: 20)
              : const Icon(Icons.refresh_rounded),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz_rounded),
          onSelected: (value) {
            if (value == 'admin') {
              if (_isAdmin) {
                _exitAdminMode();
              } else {
                _unlockAdminMode();
              }
            }
          },
          itemBuilder: (ctx) => [
            PopupMenuItem(
              value: 'admin',
              child: Row(
                children: [
                  Icon(
                    _isAdmin
                        ? Icons.lock_open_rounded
                        : Icons.admin_panel_settings_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(_isAdmin ? l10n.issueAdminModeExit : l10n.issueAdminMode),
                ],
              ),
            ),
          ],
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              4,
              AppDesignTokens.gutter,
              8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildOverviewCard(context),
                if (_isAdmin) ...[
                  const SizedBox(height: 8),
                  AppCard(
                    radius: AppDesignTokens.radiusSmall,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    color: scheme.primaryContainer.withValues(alpha: 0.45),
                    child: Row(
                      children: [
                        Icon(Icons.admin_panel_settings_rounded,
                            size: 16, color: scheme.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.issueAdminModeActiveBanner,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _exitAdminMode,
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          child: Text(l10n.issueAdminModeExit),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      FilterPill(
                        label: l10n.surveyFilterAll,
                        selected: !_mineOnly && _statusFilter == 'all',
                        onTap: () => _selectFilter(status: 'all'),
                      ),
                      const SizedBox(width: 6),
                      FilterPill(
                        label: l10n.surveyFilterOpen,
                        selected: !_mineOnly && _statusFilter == 'open',
                        onTap: () => _selectFilter(status: 'open'),
                      ),
                      const SizedBox(width: 6),
                      FilterPill(
                        label: l10n.surveyFilterSubmitted,
                        selected: _mineOnly,
                        onTap: () =>
                            _selectFilter(status: 'all', mine: !_mineOnly),
                      ),
                      const SizedBox(width: 6),
                      FilterPill(
                        label: l10n.surveyFilterClosed,
                        selected: !_mineOnly && _statusFilter == 'closed',
                        onTap: () => _selectFilter(status: 'closed'),
                      ),
                      if (_isAdmin) ...[
                        const SizedBox(width: 6),
                        FilterPill(
                          label: l10n.surveyFilterDraft,
                          selected: !_mineOnly && _statusFilter == 'draft',
                          onTap: () => _selectFilter(status: 'draft'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _items.isEmpty
                ? _loading
                    ? _buildLoadingSkeleton(safeBottom)
                    : _loadError != null
                        ? Center(
                            child: EmptyState(
                              error: _loadError,
                              actionLabel: l10n.flowRetry,
                              onAction: _load,
                            ),
                          )
                        : Center(
                            child: EmptyState(
                              icon: Icons.poll_outlined,
                              title: l10n.surveyEmptyTitle,
                              message: l10n.surveyEmptySubtitle,
                            ),
                          )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView.separated(
                      padding: EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter,
                        2,
                        AppDesignTokens.gutter,
                        24 + safeBottom,
                      ),
                      itemCount: _items.length,
                      separatorBuilder: (_, __) =>
                          const SizedBox(height: AppDesignTokens.cardGap),
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return _entrance.wrap(
                          _items.first.id.toString(),
                          index,
                          _buildSurveyCard(context, item),
                          key: ValueKey(item.id),
                          maxAnimatedIndex: 8,
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final openCol = AppColors.surveyStatusColors('open', brightness).dot;
    final closedCol = AppColors.surveyStatusColors('closed', brightness).dot;
    final scheme = Theme.of(context).colorScheme;

    Widget statTile(String label, int value, Color color, VoidCallback onTap) {
      return Expanded(
        child: InkWell(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Text(
                  '$value',
                  style: AppTheme.number(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              statTile(
                l10n.surveyStatsOpen,
                _stats.openCount,
                openCol,
                () => _selectFilter(status: 'open'),
              ),
              Container(
                width: 1,
                height: 26,
                color: AppSurfaces.hairline(context),
              ),
              statTile(
                l10n.surveyStatsSubmitted,
                _stats.submittedCount,
                scheme.primary,
                () => _selectFilter(status: 'all', mine: true),
              ),
              Container(
                width: 1,
                height: 26,
                color: AppSurfaces.hairline(context),
              ),
              statTile(
                l10n.surveyStatsResponses,
                _stats.totalResponses,
                scheme.onSurface,
                () => _selectFilter(status: 'all'),
              ),
            ],
          ),
          if (_stats.openCount + _stats.closedCount > 0) ...[
            const SizedBox(height: 10),
            StackedBar(
              height: 6.5,
              segments: [
                (count: _stats.openCount, color: openCol),
                (count: _stats.closedCount, color: closedCol),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton(double safeBottom) {
    return SkeletonPulse(
      child: ListView.separated(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          2,
          AppDesignTokens.gutter,
          24 + safeBottom,
        ),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 2,
        separatorBuilder: (_, __) =>
            const SizedBox(height: AppDesignTokens.cardGap),
        itemBuilder: (_, __) => const AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SkeletonBox(
                    width: 64,
                    height: 22,
                    radius: AppDesignTokens.radiusPill,
                  ),
                  Spacer(),
                  SkeletonBox(width: 96, height: 14),
                ],
              ),
              SizedBox(height: 14),
              SkeletonBox(height: 20, width: 220),
              SizedBox(height: 10),
              SkeletonBox(height: 13),
              SizedBox(height: 6),
              SkeletonBox(height: 13, width: 190),
              SizedBox(height: 16),
              SkeletonBox(height: 44, radius: 14),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSurveyCard(BuildContext context, AppSurveySummary item) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final openPalette = AppColors.surveyStatusColors('open', brightness);
    final canFill = item.isAcceptingResponses && !item.hasSubmitted;
    final ctaLabel = canFill
        ? l10n.surveyActionStart
        : item.showResults || _isAdmin
            ? l10n.surveyActionViewResult
            : l10n.surveyActionMyResponse;

    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: () => _openSurvey(item),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SurveyStatusBadge(status: item.status),
                    if (item.hasSubmitted)
                      SurveyMetaChip(
                        icon: Icons.check_circle_rounded,
                        label: l10n.surveySubmittedBadge,
                        background: openPalette.background,
                        foreground: openPalette.foreground,
                      ),
                    if (item.isPinned)
                      Icon(
                        Icons.push_pin_rounded,
                        size: 14,
                        color: scheme.primary,
                      ),
                    if (item.endsAt != null)
                      SurveyMetaChip(
                        icon: Icons.event_outlined,
                        label: l10n.surveyDeadlineLabel(
                          formatSurveyDateTime(item.endsAt),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${l10n.surveyQuestionCount('${item.questionCount}')} · ${l10n.surveyEstimatedMinutes('${item.estimatedMinutes}')}',
                style: AppTheme.number(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            item.title,
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
              height: 1.32,
            ),
          ),
          if (item.description.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              item.description,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                height: 1.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.people_outline_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.surveyParticipantCount('${item.responseCount}'),
                    style: AppTheme.number(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: canFill ? scheme.primary : scheme.primaryContainer,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        ctaLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: canFill
                              ? scheme.onPrimary
                              : scheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: canFill
                            ? scheme.onPrimary
                            : scheme.onPrimaryContainer,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
