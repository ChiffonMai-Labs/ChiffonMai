import 'dart:async';

import 'package:flutter/material.dart';

import '../../constant/AppLinks.dart';
import '../../entity/Community/AppIssue.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssueModerationStore.dart';
import '../../service/Community/IssuesService.dart';
import '../../service/Community/IssueUnreadService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/CharterWidgets.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/RefreshDataDialog.dart' show launchUrlFallback;
import 'IssueCreatePage.dart';
import 'IssueDetailPage.dart';
import 'IssueUiWidgets.dart';

/// 仿 GitHub Issues 的问题上报、功能许愿与实时处理进度看板。
class IssuesBoardPage extends StatefulWidget {
  const IssuesBoardPage({super.key, this.charterProposals = false});

  final bool charterProposals;

  @override
  State<IssuesBoardPage> createState() => _IssuesBoardPageState();
}

class _IssuesBoardPageState extends State<IssuesBoardPage> {
  static const double _fabScrollThreshold = 12.0;

  final _searchController = TextEditingController();
  final ListEntrance _entrance = ListEntrance();
  Timer? _searchDebounce;

  IssueStats _stats = const IssueStats();
  final List<AppIssueSummary> _items = <AppIssueSummary>[];
  int? _nextOffset;
  bool _loading = false;
  bool _loadingMore = false;
  AppError? _loadError;

  String _statusFilter = 'all';
  String _typeFilter = 'all';
  bool _mineOnly = false;
  IssueSort _sort = IssueSort.updated;
  bool _isAdmin = false;
  int _queryRevision = 0;
  bool _fabExtended = true;
  double _fabScrollAccum = 0.0;
  bool _filtersExpanded = false;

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
    if (!widget.charterProposals) {
      unawaited(IssueUnreadService.instance.refresh(force: true));
    }
    await _load(append: false);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (append) {
      if (_loadingMore || _loading || _nextOffset == null) return;
    }
    final rev = ++_queryRevision;
    var offset = append ? (_nextOffset ?? 0) : 0;

    setState(() {
      if (append) {
        _loadingMore = true;
      } else {
        _loading = true;
        _loadError = null;
        _fabExtended = true;
        _fabScrollAccum = 0.0;
      }
    });

    try {
      final filter = await IssueModerationStore.load();
      late IssuePageResult page;
      late List<AppIssueSummary> visible;
      // 整页都被屏蔽时继续取下一页，避免误显示为空列表。
      while (true) {
        page = await IssuesService.instance.fetchIssues(
          status: _statusFilter,
          type: _typeFilter,
          query: widget.charterProposals
              ? IssueCreatePage.charterPrefix
              : _searchController.text.trim(),
          sort: _sort,
          mineOnly: _mineOnly,
          includeHidden: _isAdmin,
          offset: offset,
        );
        if (!mounted || rev != _queryRevision) return;
        visible = _isAdmin
            ? page.items
            : page.items.where((e) => !filter.hidesIssue(e)).toList();
        final next = page.nextOffset;
        if (visible.isNotEmpty || next == null || next <= offset) break;
        offset = next;
      }
      final revMatches = mounted && rev == _queryRevision;
      final mineSnapshot = _mineOnly;
      setState(() {
        _stats = page.stats;
        if (!append) _items.clear();
        final existingIds = _items.map((e) => e.id).toSet();
        _items.addAll(visible.where((e) => existingIds.add(e.id)));
        _nextOffset = page.nextOffset;
        _loading = false;
        _loadingMore = false;
      });
      if (revMatches &&
          mineSnapshot &&
          !widget.charterProposals &&
          _statusFilter == 'all' &&
          _typeFilter == 'all' &&
          _searchController.text.trim().isEmpty) {
        unawaited(
          IssueUnreadService.instance.syncFromMineIssues(
            List<AppIssueSummary>.of(_items),
            isCompleteList: page.nextOffset == null,
          ),
        );
      }
    } catch (e, stack) {
      if (!mounted || rev != _queryRevision) return;
      setState(() {
        _loading = false;
        _loadingMore = false;
        if (!append) {
          _loadError = e is AppError
              ? e
              : AppErrorMapper.from(
                  e,
                  stack: stack,
                  stage: '加载反馈列表',
                  source: 'chiffonmai',
                );
        }
      });
    }
  }

  void _setFabExtended(bool extended) {
    if (_fabExtended == extended) return;
    setState(() => _fabExtended = extended);
  }

  /// 监听反馈列表纵向滚动：下滑浏览时收起 FAB，上滑返回或回到顶部时展开。
  bool _handleListScroll(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is ScrollEndNotification) {
      _fabScrollAccum = 0.0;
      return false;
    }
    if (notification is ScrollUpdateNotification) {
      final metrics = notification.metrics;
      if (metrics.maxScrollExtent <= 0 ||
          metrics.pixels <= metrics.minScrollExtent + 4) {
        _fabScrollAccum = 0.0;
        _setFabExtended(true);
        return false;
      }
      if (metrics.outOfRange) {
        _fabScrollAccum = 0.0;
        return false;
      }
      final delta = notification.scrollDelta ?? 0.0;
      if (delta == 0.0) return false;
      if ((delta > 0 && _fabScrollAccum < 0) ||
          (delta < 0 && _fabScrollAccum > 0)) {
        _fabScrollAccum = 0.0;
      }
      _fabScrollAccum += delta;
      if (_fabScrollAccum >= _fabScrollThreshold) {
        _fabScrollAccum = 0.0;
        _setFabExtended(false);
      } else if (_fabScrollAccum <= -_fabScrollThreshold) {
        _fabScrollAccum = 0.0;
        _setFabExtended(true);
      }
    }
    return false;
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 380), () {
      if (mounted) _load(append: false);
    });
  }

  void _selectStatusChip({String status = 'all', bool mine = false}) {
    if (_statusFilter == status && _mineOnly == mine) return;
    setState(() {
      _statusFilter = status;
      _mineOnly = mine;
    });
    _load(append: false);
  }

  void _selectType(String type) {
    if (_typeFilter == type) return;
    setState(() => _typeFilter = type);
    _load(append: false);
  }

  void _selectSort(IssueSort sort) {
    if (_sort == sort) return;
    setState(() => _sort = sort);
    _load(append: false);
  }

  Future<void> _toggleUpvote(AppIssueSummary item) async {
    final idx = _items.indexWhere((e) => e.id == item.id);
    if (idx < 0) return;

    final optimisticHas = !item.hasUpvoted;
    final optimisticCount =
        (item.upvoteCount + (optimisticHas ? 1 : -1)).clamp(0, 999999);
    setState(() {
      _items[idx] = item.copyWith(
        hasUpvoted: optimisticHas,
        upvoteCount: optimisticCount,
      );
    });

    try {
      final res = await IssuesService.instance.toggleUpvote(item.id);
      if (!mounted) return;
      final currentIdx = _items.indexWhere((e) => e.id == item.id);
      if (currentIdx >= 0) {
        setState(() {
          _items[currentIdx] = _items[currentIdx].copyWith(
            hasUpvoted: res.hasUpvoted,
            upvoteCount: res.upvoteCount,
          );
        });
      }
    } catch (e, stack) {
      if (!mounted) return;
      final currentIdx = _items.indexWhere((e) => e.id == item.id);
      if (currentIdx >= 0) {
        setState(() => _items[currentIdx] = item);
      }
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '同求投票',
                source: 'chiffonmai',
              ),
      );
    }
  }

  Future<void> _openCreate() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final created = await Navigator.of(context).push<AppIssueDetail?>(
      MaterialPageRoute(
        builder: (_) => IssueCreatePage(charterProposal: widget.charterProposals),
      ),
    );
    if (!mounted || created == null) return;
    if (!widget.charterProposals) {
      unawaited(IssueUnreadService.instance.seedCreatedIssue(created));
    }
    await _load(append: false);
    if (!mounted) return;
    await _openDetail(created.issue);
  }

  Future<void> _openDetail(AppIssueSummary item) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => IssueDetailPage(
          issueId: item.id,
          initialSummary: item,
          isAdmin: _isAdmin,
        ),
      ),
    );
    if (!mounted) return;
    if (result == 'deleted') {
      await _load(append: false);
    } else if (result is AppIssueSummary) {
      final idx = _items.indexWhere((e) => e.id == result.id);
      if (idx >= 0) {
        setState(() => _items[idx] = result);
      } else {
        await _load(append: false);
      }
    }
  }

  Future<void> _openFallbackSurvey() async {
    final uri = Uri.parse(AppLinks.feedbackUrl);
    try {
      if (await ExternalLaunchUtil.open(uri)) return;
    } catch (_) {}
    if (mounted) launchUrlFallback(uri.toString(), context);
  }

  Future<void> _unlockAdminMode() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final unlocked = await showDialog<bool>(
      context: context,
      builder: (_) => const _AdminUnlockDialog(),
    );
    if (!mounted || unlocked != true) return;
    setState(() => _isAdmin = true);
    AppToast.show(l10n.issueAdminKeyUnlocked, tone: AppToastTone.success);
    await _load(append: false);
  }

  Future<void> _exitAdminMode() async {
    final l10n = context.l10n;
    await IssuesService.instance.clearAdminKey();
    if (!mounted) return;
    setState(() => _isAdmin = false);
    AppToast.show(l10n.issueAdminKeyCleared, tone: AppToastTone.info);
    await _load(append: false);
  }

  int get _activeFilterCount {
    var count = 0;
    if (_mineOnly) count++;
    if (_statusFilter != 'all') count++;
    if (_typeFilter != 'all') count++;
    if (_sort != IssueSort.updated) count++;
    return count;
  }

  Widget _buildCollapsibleFilters(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final activeCount = _activeFilterCount;
    final filterLabel = activeCount > 0
        ? l10n.issueFilterSummaryCount('$activeCount')
        : (_filtersExpanded
            ? l10n.issueFilterCollapse
            : l10n.issueFilterExpand);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterPill(
                      label: l10n.issueFilterAll,
                      selected: !_mineOnly && _statusFilter == 'all',
                      onTap: () => _selectStatusChip(status: 'all'),
                    ),
                    const SizedBox(width: 6),
                    FilterPill(
                      label: l10n.issueFilterActive,
                      selected: !_mineOnly && _statusFilter == 'active',
                      onTap: () => _selectStatusChip(status: 'active'),
                    ),
                    const SizedBox(width: 6),
                    FilterPill(
                      label: l10n.issueStatusResolved,
                      selected: !_mineOnly && _statusFilter == 'resolved',
                      onTap: () => _selectStatusChip(status: 'resolved'),
                    ),
                    const SizedBox(width: 6),
                    ValueListenableBuilder<IssueUnreadSnapshot>(
                      valueListenable: IssueUnreadService.instance.notifier,
                      builder: (ctx, unreadSnapshot, _) => FilterPill(
                        label: l10n.issueFilterMine,
                        selected: _mineOnly,
                        badgeCount: widget.charterProposals
                            ? 0
                            : unreadSnapshot.unreadCount,
                        onTap: () => _selectStatusChip(
                          status: 'all',
                          mine: !_mineOnly,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            PressScale(
              scale: 0.96,
              child: Material(
                color: _filtersExpanded || activeCount > 0
                    ? scheme.primaryContainer
                    : AppSurfaces.track(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  onTap: () =>
                      setState(() => _filtersExpanded = !_filtersExpanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.tune_rounded,
                          size: 14,
                          color: _filtersExpanded || activeCount > 0
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          filterLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _filtersExpanded || activeCount > 0
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          _filtersExpanded
                              ? Icons.expand_less_rounded
                              : Icons.expand_more_rounded,
                          size: 15,
                          color: _filtersExpanded || activeCount > 0
                              ? scheme.onPrimaryContainer
                              : scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: AppDesignTokens.motion(
            context,
            AppDesignTokens.fastMotion,
          ),
          curve: AppDesignTokens.emphasizedCurve,
          alignment: Alignment.topCenter,
          child: !_filtersExpanded
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterPill(
                              label: l10n.issueStatusOpen,
                              selected: !_mineOnly && _statusFilter == 'open',
                              onTap: () => _selectStatusChip(status: 'open'),
                            ),
                            const SizedBox(width: 6),
                            FilterPill(
                              label: l10n.issueStatusTriaging,
                              selected:
                                  !_mineOnly && _statusFilter == 'triaging',
                              onTap: () =>
                                  _selectStatusChip(status: 'triaging'),
                            ),
                            const SizedBox(width: 6),
                            FilterPill(
                              label: l10n.issueStatusInProgress,
                              selected:
                                  !_mineOnly && _statusFilter == 'working',
                              onTap: () => _selectStatusChip(status: 'working'),
                            ),
                            const SizedBox(width: 6),
                            FilterPill(
                              label: l10n.issueStatusPartial,
                              selected:
                                  !_mineOnly && _statusFilter == 'partial',
                              onTap: () => _selectStatusChip(status: 'partial'),
                            ),
                            const SizedBox(width: 6),
                            FilterPill(
                              label: l10n.issueStatusDeferred,
                              selected:
                                  !_mineOnly && _statusFilter == 'deferred',
                              onTap: () =>
                                  _selectStatusChip(status: 'deferred'),
                            ),
                            const SizedBox(width: 6),
                            FilterPill(
                              label: l10n.issueStatusClosed,
                              selected: !_mineOnly && _statusFilter == 'closed',
                              onTap: () => _selectStatusChip(status: 'closed'),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          if (widget.charterProposals)
                            const Spacer()
                          else
                            Expanded(
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    FilterPill(
                                      label: l10n.issueFilterAll,
                                      selected: _typeFilter == 'all',
                                      onTap: () => _selectType('all'),
                                    ),
                                    const SizedBox(width: 6),
                                    FilterPill(
                                      label: l10n.issueTypeBug,
                                      selected: _typeFilter == 'bug',
                                      onTap: () => _selectType('bug'),
                                    ),
                                    const SizedBox(width: 6),
                                    FilterPill(
                                      label: l10n.issueTypeFeature,
                                      selected: _typeFilter == 'feature',
                                      onTap: () => _selectType('feature'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(width: 8),
                          PopupMenuButton<IssueSort>(
                            onSelected: _selectSort,
                            itemBuilder: (ctx) => [
                              PopupMenuItem(
                                value: IssueSort.updated,
                                child: Text(l10n.issueSortUpdated),
                              ),
                              PopupMenuItem(
                                value: IssueSort.votes,
                                child: Text(l10n.issueSortVotes),
                              ),
                              PopupMenuItem(
                                value: IssueSort.newest,
                                child: Text(l10n.issueSortNewest),
                              ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppSurfaces.track(context),
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusPill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.sort_rounded,
                                    size: 14,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    switch (_sort) {
                                      IssueSort.updated =>
                                        l10n.issueSortUpdated,
                                      IssueSort.votes => l10n.issueSortVotes,
                                      IssueSort.newest => l10n.issueSortNewest,
                                    },
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildListHeaderContent(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        4,
        AppDesignTokens.gutter,
        10,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.charterProposals)
            CharterProposalNoticeCard(message: l10n.charterReview)
          else ...[
            _buildProgressOverviewCard(context),
            ValueListenableBuilder<IssueUnreadSnapshot>(
              valueListenable: IssueUnreadService.instance.notifier,
              builder: (ctx, unreadSnapshot, _) {
                if (unreadSnapshot.unreadCount == 0) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _buildUnreadSummaryBanner(ctx, unreadSnapshot),
                );
              },
            ),
          ],
          if (_isAdmin) ...[
            const SizedBox(height: 8),
            AppCard(
              radius: AppDesignTokens.radiusSmall,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              color: scheme.primaryContainer.withValues(alpha: 0.45),
              child: Row(
                children: [
                  Icon(
                    Icons.admin_panel_settings_rounded,
                    size: 16,
                    color: scheme.primary,
                  ),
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
          if (!widget.charterProposals) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              maxLines: 1,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(append: false),
              decoration: InputDecoration(
                hintText: l10n.issueSearchHint,
                hintMaxLines: 1,
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (_, val, __) => val.text.isEmpty
                      ? const SizedBox.shrink()
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _load(append: false);
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
                isDense: true,
                filled: true,
                fillColor: AppSurfaces.card(context),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusMedium),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          _buildCollapsibleFilters(context),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return BackgroundPageScaffold(
      title: widget.charterProposals
          ? l10n.charterContribute
          : l10n.featureReportAnIssue,
      resizeToAvoidBottomInset: false,
      actions: [
        IconButton(
          tooltip: l10n.flowRetry,
          onPressed: _loading ? null : () => _load(append: false),
          icon: _loading && _items.isNotEmpty
              ? const ExpressiveLoadingIndicator(size: 20)
              : const Icon(Icons.refresh_rounded),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_horiz_rounded),
          onSelected: (value) {
            if (value == 'survey') {
              _openFallbackSurvey();
            } else if (value == 'admin') {
              if (_isAdmin) {
                _exitAdminMode();
              } else {
                _unlockAdminMode();
              }
            }
          },
          itemBuilder: (ctx) => [
            PopupMenuItem(
              value: 'survey',
              child: Row(
                children: [
                  const Icon(Icons.open_in_new_rounded, size: 18),
                  const SizedBox(width: 8),
                  Text(l10n.issueFallbackSurvey),
                ],
              ),
            ),
            // 普通发行版隐藏解锁入口，已登录的管理员仍可退出。
            if (_isAdmin || const bool.fromEnvironment('CHIFFON_ISSUE_ADMIN'))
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
                    Text(_isAdmin
                        ? l10n.issueAdminModeExit
                        : l10n.issueAdminMode),
                  ],
                ),
              ),
          ],
        ),
      ],
      child: Stack(
        children: [
          NotificationListener<ScrollNotification>(
            onNotification: _handleListScroll,
            child: RefreshIndicator(
              onRefresh: () => _load(append: false),
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: _buildListHeaderContent(context),
                  ),
                  if (_items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.only(bottom: 72 + safeBottom),
                        child: _loading
                            ? const Center(
                                child: ExpressiveLoadingIndicator.contained(
                                  size: 48,
                                ),
                              )
                            : _loadError != null
                                ? Center(
                                    child: EmptyState(
                                      error: _loadError,
                                      actionLabel: l10n.flowRetry,
                                      onAction: () => _load(append: false),
                                    ),
                                  )
                                : Center(
                                    child: EmptyState(
                                      icon: Icons.inbox_outlined,
                                      title: widget.charterProposals
                                          ? l10n.charterEmpty
                                          : l10n.issueEmptyTitle,
                                      message: widget.charterProposals
                                          ? l10n.charterEvidence
                                          : l10n.issueEmptySubtitle,
                                    ),
                                  ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter,
                        0,
                        AppDesignTokens.gutter,
                        84 + safeBottom,
                      ),
                      sliver: SliverList.separated(
                        itemCount: _items.length +
                            (_nextOffset != null || _loadingMore ? 1 : 0),
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: AppDesignTokens.cardGap),
                        itemBuilder: (context, index) {
                          if (index == _items.length) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: _loadingMore
                                  ? const Center(
                                      child: ExpressiveLoadingIndicator(
                                        size: 28,
                                      ),
                                    )
                                  : Center(
                                      child: TextButton(
                                        onPressed: () => _load(append: true),
                                        child: Text(l10n.issueLoadMore),
                                      ),
                                    ),
                            );
                          }
                          final item = _items[index];
                          return _entrance.wrap(
                            _items.first.id.toString(),
                            index,
                            _buildIssueCard(context, item),
                            key: ValueKey(item.id),
                            maxAnimatedIndex: 8,
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ),
          Positioned(
            right: 16,
            bottom: 16 + safeBottom,
            child: PressScale(
              scale: 0.96,
              child: _ExpandableIssueFab(
                extended: _fabExtended,
                icon: Icons.edit_outlined,
                label: widget.charterProposals
                    ? l10n.charterNew
                    : l10n.issueNewButton,
                onPressed: _openCreate,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressOverviewCard(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final openCol = AppColors.issueStatusColors('open', brightness).dot;
    final workCol = AppColors.issueStatusColors('in_progress', brightness).dot;
    final partialCol = AppColors.issueStatusColors('partial', brightness).dot;
    final deferredCol = AppColors.issueStatusColors('deferred', brightness).dot;
    final resCol = AppColors.issueStatusColors('resolved', brightness).dot;
    final closedCol = AppColors.issueStatusColors('closed', brightness).dot;

    Widget statTile(String label, int value, VoidCallback onTap, Color color) {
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
                    fontSize: 17,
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
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        children: [
          Row(
            children: [
              statTile(
                l10n.issueStatsOpen,
                _stats.open,
                () => _selectStatusChip(status: 'open'),
                openCol,
              ),
              statTile(
                l10n.issueStatsWorking,
                _stats.working,
                () => _selectStatusChip(status: 'working'),
                workCol,
              ),
              statTile(
                l10n.issueStatsResolved,
                _stats.resolved,
                () => _selectStatusChip(status: 'resolved'),
                resCol,
              ),
              statTile(
                l10n.issueStatsTotal,
                _stats.total,
                () => _selectStatusChip(status: 'all'),
                Theme.of(context).colorScheme.onSurface,
              ),
            ],
          ),
          if (_stats.total > 0) ...[
            const SizedBox(height: 8),
            StackedBar(
              height: 7,
              segments: [
                (count: _stats.resolved, color: resCol),
                (count: _stats.partial, color: partialCol),
                (count: _stats.working, color: workCol),
                (count: _stats.deferred, color: deferredCol),
                (count: _stats.open, color: openCol),
                (count: _stats.closed, color: closedCol),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildUnreadSummaryBanner(
    BuildContext context,
    IssueUnreadSnapshot snapshot,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final items = snapshot.sortedUnreadItems;
    final preview = items.take(3).toList(growable: false);
    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      color: Color.alphaBlend(
        scheme.primaryContainer.withValues(alpha: 0.28),
        AppSurfaces.card(context),
      ),
      outlined: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.mark_chat_unread_outlined,
                size: 16,
                color: scheme.primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.issueUnreadBannerTitle('${snapshot.unreadCount}'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _selectStatusChip(status: 'all', mine: true),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(
                  l10n.issueUnreadBannerViewMine,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < preview.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _buildUnreadBannerRow(context, preview[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildUnreadBannerRow(BuildContext context, IssueUnreadItem unread) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: AppSurfaces.card(context),
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        onTap: () => _openDetail(unread.issue),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '#${unread.issue.id}',
                    style: AppTheme.number(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      unread.issue.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 5,
                runSpacing: 4,
                children: _buildUnreadBadges(context, unread),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildUnreadBadges(
    BuildContext context,
    IssueUnreadItem unread,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return [
      if (unread.hasNewReply)
        AppBadge(
          text: l10n.issueUnreadNewReply,
          background: scheme.errorContainer,
          foreground: scheme.onErrorContainer,
          numeric: false,
          fontSize: 10.5,
        ),
      if (unread.hasStatusChange)
        AppBadge(
          text: l10n.issueUnreadStatusChanged,
          background: scheme.primaryContainer,
          foreground: scheme.onPrimaryContainer,
          numeric: false,
          fontSize: 10.5,
        ),
      if (unread.hasVersionChange)
        AppBadge(
          text: l10n.issueUnreadVersionChanged,
          background: scheme.tertiaryContainer,
          foreground: scheme.onTertiaryContainer,
          numeric: false,
          fontSize: 10.5,
        ),
      if (unread.hasOtherProgress)
        AppBadge(
          text: l10n.issueUnreadProgressUpdated,
          background: scheme.secondaryContainer,
          foreground: scheme.onSecondaryContainer,
          numeric: false,
          fontSize: 10.5,
        ),
    ];
  }

  Widget _buildIssueCard(BuildContext context, AppIssueSummary item) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<IssueUnreadSnapshot>(
      valueListenable: IssueUnreadService.instance.notifier,
      builder: (context, unreadSnapshot, _) {
        final unread = widget.charterProposals
            ? null
            : unreadSnapshot.itemOf(item.id);
        return AppCard(
          padding: const EdgeInsets.all(14),
          outlined: unread != null,
          onTap: () => _openDetail(item),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IssueStatusBadge(status: item.status),
                  Text(
                    '#${item.id}',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  IssueTypeBadge(type: item.type),
                  if (item.verificationStatus ==
                          IssueVerificationStatus.verified ||
                      item.status == IssueStatus.resolved ||
                      item.status == IssueStatus.partial)
                    IssueVerificationBadge(
                      status: item.verificationStatus,
                      fontSize: 10.5,
                    ),
                  if (item.isPinned)
                    Icon(Icons.push_pin_rounded,
                        size: 14, color: scheme.primary),
                  if (item.isHidden)
                    AppBadge(
                      text: l10n.issueHiddenTag,
                      background: scheme.errorContainer,
                      foreground: scheme.onErrorContainer,
                      numeric: false,
                      fontSize: 10.5,
                    ),
                  if (item.targetVersion != null)
                    AppBadge(
                      text: l10n.issueTargetVersionBadge(item.targetVersion!),
                      background: scheme.secondaryContainer,
                      foreground: scheme.onSecondaryContainer,
                      numeric: false,
                      fontSize: 10.5,
                    ),
                  if (unread != null) ..._buildUnreadBadges(context, unread),
                ],
              ),
          const SizedBox(height: 8),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
          ),
          if (item.body.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              item.body.replaceAll(RegExp(r'\s+'), ' '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    height: 1.4,
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ],
          if (item.labels.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final key in item.labels)
                  AppBadge(
                    text: issueLabelText(context, key),
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurfaceVariant,
                    numeric: false,
                    fontSize: 10.5,
                  ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              // 用 Expanded 包裹左侧作者与时间区域，避免 Flexible + Spacer 对半平分导致昵称过窄。
              Expanded(
                child: Row(
                  children: [
                    IssueAuthorAvatar(avatarId: item.authorAvatarId, size: 20),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        item.authorNickname,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '· ${formatIssueRelativeTime(context, item.updatedAt ?? item.createdAt)}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (item.images.isNotEmpty) ...[
                Icon(Icons.photo_outlined,
                    size: 14, color: scheme.onSurfaceVariant),
                const SizedBox(width: 3),
                Text(
                  '${item.images.length}',
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Icon(Icons.chat_bubble_outline_rounded,
                  size: 14, color: scheme.onSurfaceVariant),
              const SizedBox(width: 4),
              Text(
                '${item.commentCount}',
                style: AppTheme.number(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              IssueUpvoteButton(
                count: item.upvoteCount,
                hasUpvoted: item.hasUpvoted,
                onTap: () => _toggleUpvote(item),
              ),
            ],
          ),
        ],
      ),
    );
      },
    );
  }
}

/// 支持随滚动平滑展开/收起的反馈悬浮按钮，替代会瞬跳宽度的默认 Extended FAB。
class _ExpandableIssueFab extends StatelessWidget {
  const _ExpandableIssueFab({
    required this.extended,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final bool extended;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fabTheme = theme.floatingActionButtonTheme;
    final backgroundColor =
        fabTheme.backgroundColor ?? scheme.primaryContainer;
    final foregroundColor =
        fabTheme.foregroundColor ?? scheme.onPrimaryContainer;
    final elevation = fabTheme.elevation ?? 6.0;
    final shape = fabTheme.shape ??
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        );
    final labelStyle = (fabTheme.extendedTextStyle ??
            theme.textTheme.labelLarge ??
            const TextStyle(fontSize: 14))
        .copyWith(
      color: foregroundColor,
      fontWeight: FontWeight.w700,
    );
    final duration = AppDesignTokens.motion(
      context,
      AppDesignTokens.mediumMotion,
    );

    return Tooltip(
      message: label,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        child: Material(
          color: backgroundColor,
          elevation: elevation,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: SizedBox(
              height: 56,
              child: TweenAnimationBuilder<double>(
                tween: Tween<double>(begin: 1.0, end: extended ? 1.0 : 0.0),
                duration: duration,
                curve: AppDesignTokens.emphasizedCurve,
                builder: (context, t, _) {
                  final textOpacity = ((t - 0.2) / 0.8).clamp(0.0, 1.0);
                  return Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: 16,
                      end: 16.0 + 4.0 * t,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(icon, size: 24, color: foregroundColor),
                        ClipRect(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: t,
                            child: Opacity(
                              opacity: textOpacity,
                              child: Padding(
                                padding:
                                    const EdgeInsetsDirectional.only(start: 8),
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  softWrap: false,
                                  style: labelStyle,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 开发者管理密钥解锁弹窗：独立 StatefulWidget 持有控制器并在 dispose 释放。
class _AdminUnlockDialog extends StatefulWidget {
  const _AdminUnlockDialog();

  @override
  State<_AdminUnlockDialog> createState() => _AdminUnlockDialogState();
}

class _AdminUnlockDialogState extends State<_AdminUnlockDialog> {
  final _keyController = TextEditingController();
  bool _verifying = false;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_verifying) return;
    final key = _keyController.text.trim();
    if (key.isEmpty) return;
    setState(() => _verifying = true);
    try {
      await IssuesService.instance.verifyAndSaveAdminKey(key);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '验证开发者密钥',
                source: 'chiffonmai',
              ),
      );
      setState(() => _verifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppAlertDialog(
      title: Text(l10n.issueAdminKeyTitle),
      content: TextField(
        controller: _keyController,
        enabled: !_verifying,
        maxLines: 1,
        obscureText: true,
        autofocus: true,
        onSubmitted: (_) => _submit(),
        decoration: const InputDecoration()
            .insetLabel(context)
            .copyWith(
              labelText: l10n.issueAdminKeyHint,
              hintMaxLines: 1,
            ),
      ),
      actions: [
        TextButton(
          onPressed: _verifying ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.featureCancel),
        ),
        FilledButton(
          onPressed: _verifying ? null : _submit,
          child: Text(l10n.flowConfirm),
        ),
      ],
    );
  }
}
