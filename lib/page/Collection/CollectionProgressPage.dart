import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/entity/LuoXue/Collection.dart';
import 'package:my_first_flutter_app/l10n/FeatureLocalizations.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UserBest50Manager.dart';
import 'package:my_first_flutter_app/page/Collection/CollectionInfoPage.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcCabinetData.dart';
import 'package:my_first_flutter_app/service/Collection/CollectionProgressService.dart';
import 'package:my_first_flutter_app/utils/AppDesignTokens.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/CollectionsImageUtil.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/SongDetailPreferences.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/widgets/AppDialogs.dart';
import 'package:my_first_flutter_app/widgets/AppToast.dart';
import 'package:my_first_flutter_app/widgets/AppUi.dart';
import 'package:my_first_flutter_app/widgets/BackgroundPageScaffold.dart';
import 'package:my_first_flutter_app/widgets/MarqueeText.dart';
import 'package:my_first_flutter_app/widgets/ProgressUi.dart';
import 'package:my_first_flutter_app/widgets/SmoothLinearProgressIndicator.dart';
import 'package:my_first_flutter_app/widgets/TrophyTitleBadge.dart';

enum _CollectionProgressStatusFilter {
  all,
  inProgress,
  readyToClaim,
  completed,
  unstarted,
  owned,
}

enum _CollectionProgressSortMode {
  smart,
  percentDesc,
  idAsc,
  idDesc,
}

/// 带有歌曲要求的收藏品（称号 / 姓名框 / 背景 / 头像）达成进度总览页。
class CollectionProgressPage extends StatefulWidget {
  const CollectionProgressPage({super.key});

  @override
  State<CollectionProgressPage> createState() => _CollectionProgressPageState();
}

class _CollectionProgressPageState extends State<CollectionProgressPage> {
  final TextEditingController _searchController = TextEditingController();
  final CollectionProgressService _service = CollectionProgressService();
  final ListEntrance _entrance = ListEntrance();
  static const int _entranceItems = 10;

  static const List<({String value, String labelSource})> _typeTabs = [
    (value: 'all', labelSource: '全部'),
    (value: 'trophies', labelSource: '称号'),
    (value: 'plates', labelSource: '姓名框'),
    (value: 'frames', labelSource: '背景'),
    (value: 'icons', labelSource: '头像'),
  ];

  static const LinearGradient _rainbowGradient = LinearGradient(
    colors: [
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.green,
      Colors.blue,
      Colors.indigo,
      Colors.purple,
    ],
  );

  Timer? _debounceTimer;
  CollectionProgressDataset? _dataset;
  List<CollectionProgressEntry> _filtered = const [];
  bool _loading = true;
  int _loadRequest = 0;

  String _selectedType = 'all';
  _CollectionProgressStatusFilter _statusFilter =
      _CollectionProgressStatusFilter.all;
  _CollectionProgressSortMode _sortMode = _CollectionProgressSortMode.smart;

  @override
  void initState() {
    super.initState();
    UserBest50Manager.dataRevision.addListener(_handleExternalDataChanged);
    AwmcCabinetData.ownedItemsRevision.addListener(_handleExternalDataChanged);
    _load();
  }

  @override
  void dispose() {
    UserBest50Manager.dataRevision.removeListener(_handleExternalDataChanged);
    AwmcCabinetData.ownedItemsRevision
        .removeListener(_handleExternalDataChanged);
    _debounceTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _handleExternalDataChanged() {
    if (!mounted) return;
    _service.clearCache();
    _load();
  }

  Future<void> _load({bool forceRefresh = false}) async {
    final request = ++_loadRequest;
    setState(() => _loading = true);
    try {
      final dataset = await _service.loadOverview(forceRefresh: forceRefresh);
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _dataset = dataset;
        if (!dataset.hasOwnedSnapshot &&
            (_statusFilter == _CollectionProgressStatusFilter.readyToClaim ||
                _statusFilter == _CollectionProgressStatusFilter.owned)) {
          _statusFilter = _CollectionProgressStatusFilter.all;
        }
        _applyFilterAndSortLocked();
        _loading = false;
      });
      if (forceRefresh && mounted) {
        AppToast.show(context.l10n.flowCollectibleDataRefreshed,
            tone: AppToastTone.success);
      }
    } catch (e) {
      if (!mounted || request != _loadRequest) return;
      setState(() => _loading = false);
      AppToast.show(e.toString(), tone: AppToastTone.error);
    }
  }

  void _debouncedFilter() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      setState(_applyFilterAndSortLocked);
    });
  }

  void _applyFilterAndSortLocked() {
    final all = _dataset?.entries ?? const <CollectionProgressEntry>[];
    final query = _searchController.text.trim().toLowerCase();
    final hasOwnedSnapshot = _dataset?.hasOwnedSnapshot ?? false;
    final hasUserRecords = _dataset?.hasUserRecords ?? false;

    final list = all.where((entry) {
      if (_selectedType != 'all' && entry.collectionType != _selectedType) {
        return false;
      }
      switch (_statusFilter) {
        case _CollectionProgressStatusFilter.all:
          break;
        case _CollectionProgressStatusFilter.inProgress:
          if (!entry.isInProgress) return false;
        case _CollectionProgressStatusFilter.readyToClaim:
          if (!entry.isReadyToClaim) return false;
        case _CollectionProgressStatusFilter.completed:
          if (!entry.isCompleted) return false;
        case _CollectionProgressStatusFilter.unstarted:
          if (!entry.isUnstarted) return false;
        case _CollectionProgressStatusFilter.owned:
          if (!entry.owned) return false;
      }
      if (query.isNotEmpty && !entry.searchIndex.contains(query)) {
        return false;
      }
      return true;
    }).toList();

    int smartTier(CollectionProgressEntry e) {
      if (hasOwnedSnapshot && e.isReadyToClaim) return 0;
      if (e.isInProgress) return 1;
      if (e.isCompleted) return 2;
      return 3;
    }

    list.sort((a, b) {
      switch (_sortMode) {
        case _CollectionProgressSortMode.smart:
          if (hasUserRecords) {
            final ta = smartTier(a);
            final tb = smartTier(b);
            if (ta != tb) return ta.compareTo(tb);
            if (ta == 1) {
              final progCmp = b.progress.compareTo(a.progress);
              if (progCmp != 0) return progCmp;
              final cntCmp = b.completedCount.compareTo(a.completedCount);
              if (cntCmp != 0) return cntCmp;
            }
          }
          return a.collection.id.compareTo(b.collection.id);
        case _CollectionProgressSortMode.percentDesc:
          final progCmp = b.progress.compareTo(a.progress);
          if (progCmp != 0) return progCmp;
          final cntCmp = b.completedCount.compareTo(a.completedCount);
          if (cntCmp != 0) return cntCmp;
          return a.collection.id.compareTo(b.collection.id);
        case _CollectionProgressSortMode.idAsc:
          return a.collection.id.compareTo(b.collection.id);
        case _CollectionProgressSortMode.idDesc:
          return b.collection.id.compareTo(a.collection.id);
      }
    });

    _filtered = list;
  }

  String _typeLabel(BuildContext context, String type) => switch (type) {
        'trophies' => context.l10n.flowTitleCollectible,
        'plates' => context.l10n.flowPlateCollectible,
        'frames' => context.l10n.flowFrameCollectible,
        'icons' => context.l10n.flowIconCollectible,
        _ => context.l10n.flowAll,
      };

  String _sortLabel(BuildContext context, _CollectionProgressSortMode mode) =>
      switch (mode) {
        _CollectionProgressSortMode.smart =>
          context.l10n.collectibleProgressSortSmart,
        _CollectionProgressSortMode.percentDesc =>
          context.l10n.collectibleProgressSortPercentDesc,
        _CollectionProgressSortMode.idAsc => context.l10n.flowIDAscending,
        _CollectionProgressSortMode.idDesc => context.l10n.flowIDDescending,
      };

  Future<void> _showSortDialog() async {
    final chosen = await showDialog<_CollectionProgressSortMode>(
      context: context,
      builder: (dialogContext) => AppAlertDialog(
        title: Text(context.l10n.flowChooseSortOrder),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final mode in _CollectionProgressSortMode.values)
              AppDialogOption(
                title: _sortLabel(dialogContext, mode),
                selected: _sortMode == mode,
                trailing: _sortMode == mode
                    ? Icon(Icons.check_rounded,
                        color: Theme.of(dialogContext).colorScheme.primary)
                    : null,
                onTap: () => Navigator.of(dialogContext).pop(mode),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || chosen == _sortMode || !mounted) return;
    setState(() {
      _sortMode = chosen;
      _applyFilterAndSortLocked();
    });
  }

  void _openDetail(CollectionProgressEntry entry) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CollectionProgressDetailPage(
          collectionType: entry.collectionType,
          collection: entry.collection,
        ),
      ),
    );
  }

  Widget _buildSearchField() {
    final scheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    return TextField(
      controller: _searchController,
      style: TextStyle(color: scheme.onSurface),
      decoration: InputDecoration(
        hintText: context.l10n.collectibleProgressSearchHint,
        hintStyle: TextStyle(color: scheme.onSurfaceVariant),
        filled: true,
        fillColor: AppSurfaces.card(context),
        prefixIcon:
            Icon(Icons.search_rounded, size: 22, color: scheme.onSurfaceVariant),
        suffixIcon: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: context.l10n.featureClear,
                icon: const Icon(Icons.close_rounded, size: 20),
                onPressed: () {
                  _searchController.clear();
                  _debounceTimer?.cancel();
                  setState(_applyFilterAndSortLocked);
                },
              ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        border: border,
        enabledBorder: border,
        focusedBorder:
            border.copyWith(borderSide: BorderSide(color: scheme.primary)),
      ),
      onChanged: (_) => _debouncedFilter(),
      onSubmitted: (_) {
        _debounceTimer?.cancel();
        setState(_applyFilterAndSortLocked);
      },
    );
  }

  Widget _buildFilterRow() {
    final scheme = Theme.of(context).colorScheme;
    final hasOwned = _dataset?.hasOwnedSnapshot ?? false;
    final statusOptions = <(_CollectionProgressStatusFilter, String)>[
      (_CollectionProgressStatusFilter.all, context.l10n.flowAll),
      (
        _CollectionProgressStatusFilter.inProgress,
        context.l10n.collectibleProgressInProgress,
      ),
      if (hasOwned)
        (
          _CollectionProgressStatusFilter.readyToClaim,
          context.l10n.collectibleProgressReadyToClaim,
        ),
      (
        _CollectionProgressStatusFilter.completed,
        context.l10n.collectibleProgressCompleted,
      ),
      (
        _CollectionProgressStatusFilter.unstarted,
        context.l10n.collectibleProgressUnstarted,
      ),
      if (hasOwned)
        (
          _CollectionProgressStatusFilter.owned,
          context.l10n.collectibleProgressOwned,
        ),
    ];

    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.hardEdge,
            child: Row(
              children: [
                for (var i = 0; i < statusOptions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  FilterPill(
                    label: statusOptions[i].$2,
                    selected: _statusFilter == statusOptions[i].$1,
                    onTap: () {
                      if (_statusFilter == statusOptions[i].$1) return;
                      setState(() {
                        _statusFilter = statusOptions[i].$1;
                        _applyFilterAndSortLocked();
                      });
                    },
                  ),
                ],
                const SizedBox(width: 6),
                FilterPill(
                  label: _sortLabel(context, _sortMode),
                  selected: _sortMode != _CollectionProgressSortMode.smart,
                  onTap: _showSortDialog,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          context.l10n.flowP0Items((_filtered.length).toString()),
          style: AppTheme.number(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildScopeSummaryStrip() {
    final all = _dataset?.entries ?? const <CollectionProgressEntry>[];
    if (all.isEmpty) return const SizedBox.shrink();
    final scoped = _selectedType == 'all'
        ? all
        : all.where((e) => e.collectionType == _selectedType).toList();
    final total = scoped.length;
    final completed = scoped.where((e) => e.isCompleted).length;
    final inProgress = scoped.where((e) => e.isInProgress).length;
    final owned = scoped.where((e) => e.owned).length;
    final hasOwned = _dataset?.hasOwnedSnapshot ?? false;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        hasOwned
            ? '${context.l10n.collectibleProgressOverviewStats(total, completed, inProgress)} · ${context.l10n.collectibleProgressOwnedCount(owned)}'
            : context.l10n
                .collectibleProgressOverviewStats(total, completed, inProgress),
        style: TextStyle(
          fontSize: 12,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildNoRecordsHint() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final accent = AppColors.warningOrange(brightness);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        0,
        AppDesignTokens.gutter,
        8,
      ),
      child: AppCard(
        radius: AppDesignTokens.radiusMedium,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.info_outline_rounded, size: 18, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n.collectibleProgressNoRecordsHint,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEntryCard(CollectionProgressEntry entry, int index) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final collection = entry.collection;
    final type = entry.collectionType;
    final green = AppColors.successGreen(brightness);
    final orange = AppColors.warningOrange(brightness);
    final percentText = '${(entry.progress * 100).toStringAsFixed(0)}%';
    final progressColor = entry.isCompleted ? green : scheme.primary;

    Widget metaBlock({required bool showName}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showName) ...[
              Text(
                collection.name,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
            ],
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '#${collection.id}',
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (_selectedType == 'all')
                  AppBadge(
                    text: _typeLabel(context, type),
                    fontSize: 10.5,
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurfaceVariant,
                  ),
                if (type == 'trophies' && collection.color != null)
                  _TrophyColorPill(
                    colorName: collection.color!,
                    rainbowGradient: _rainbowGradient,
                  ),
                if (entry.isCompleted && !entry.condition.hasSpecialCondition)
                  AppBadge(
                    text: context.l10n.collectibleProgressCompleted,
                    fontSize: 10.5,
                    background: scheme.primary.withValues(alpha: 0.14),
                    foreground: scheme.primary,
                  ),
                if (entry.owned)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.14),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusPill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle_rounded,
                            size: 12, color: green),
                        const SizedBox(width: 3),
                        Text(
                          context.l10n.collectionOwnedBadge,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: green,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (entry.condition.hasSpecialCondition)
                  Icon(Icons.tips_and_updates_outlined,
                      size: 14, color: orange),
              ],
            ),
            const SizedBox(height: 6),
            _ConditionSummaryBadges(
              condition: entry.condition,
              compact: true,
            ),
            if (collection.description?.isNotEmpty ?? false) ...[
              const SizedBox(height: 5),
              Text(
                collection.description!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: SmoothLinearProgressIndicator(
                    value: entry.progress,
                    minHeight: 6,
                    color: progressColor,
                    backgroundColor: AppSurfaces.inset(context),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(width: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      context.l10n.collectibleProgressTargetsCount(
                        entry.completedCount,
                        entry.totalCount,
                      ),
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Transform.translate(
                      offset: const Offset(0, -1),
                      child: Text(
                        percentText,
                        style: AppTheme.number(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: progressColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        );

    final Widget content = switch (type) {
      'icons' => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: SizedBox(
                width: 60,
                height: 60,
                child: CollectionsImageUtil.getIconImageURL(collection),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: metaBlock(showName: true)),
          ],
        ),
      'plates' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: AspectRatio(
                aspectRatio: 720 / 116,
                child: CollectionsImageUtil.getPlateImageURL(collection),
              ),
            ),
            const SizedBox(height: 8),
            metaBlock(showName: true),
          ],
        ),
      'frames' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: AspectRatio(
                aspectRatio: 1080 / 452,
                child: ColoredBox(
                  color: AppSurfaces.inset(context),
                  child: CollectionsImageUtil.getFrameImageURL(collection),
                ),
              ),
            ),
            const SizedBox(height: 8),
            metaBlock(showName: true),
          ],
        ),
      _ => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TrophyTitleBadge(
              name: collection.name,
              color: collection.color,
              trophyId: collection.id,
            ),
            const SizedBox(height: 6),
            metaBlock(showName: false),
          ],
        ),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: _entrance.wrap(
        _filtered,
        index,
        AppCard(
          radius: AppDesignTokens.radiusMedium,
          padding: const EdgeInsets.all(12),
          onTap: () => _openDetail(entry),
          child: content,
        ),
        maxAnimatedIndex: _entranceItems,
      ),
    );
  }

  Widget _buildResults() {
    final scheme = Theme.of(context).colorScheme;
    final bottom =
        AppDesignTokens.gutter + MediaQuery.paddingOf(context).bottom;
    const horizontal = AppDesignTokens.gutter;

    if (_filtered.isEmpty) {
      if (_loading && _dataset == null) {
        return const SingleChildScrollView(
          key: ValueKey('loading'),
          physics: NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          child: ProgressListSkeleton(),
        );
      }
      return Center(
        key: const ValueKey('empty'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.fact_check_outlined,
                size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: 10),
            Text(
              context.l10n.collectibleProgressEmpty,
              style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      key: ValueKey(
          '$_selectedType-${_statusFilter.name}-${_sortMode.name}-progress'),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, bottom),
      itemCount: _filtered.length,
      itemBuilder: (context, index) => _buildEntryCard(_filtered[index], index),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return BackgroundPageScaffold(
      title: context.l10n.featureCollectibleProgress,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          onPressed: () => _load(forceRefresh: true),
          tooltip: context.l10n.flowClearCacheAndReload,
        ),
      ],
      resizeToAvoidBottomInset: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.gutter, 4, AppDesignTokens.gutter, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSearchField(),
                const SizedBox(height: 10),
                SegmentedTabs(
                  height: 40,
                  items: [
                    for (final tab in _typeTabs)
                      SegmentedTabItem(context.featureText(tab.labelSource)),
                  ],
                  selectedIndex:
                      _typeTabs.indexWhere((t) => t.value == _selectedType),
                  onChanged: (index) {
                    final next = _typeTabs[index].value;
                    if (next == _selectedType) return;
                    setState(() {
                      _selectedType = next;
                      _applyFilterAndSortLocked();
                    });
                  },
                ),
                const SizedBox(height: 8),
                _buildFilterRow(),
                _buildScopeSummaryStrip(),
              ],
            ),
          ),
          if (_dataset != null && !_dataset!.hasUserRecords)
            _buildNoRecordsHint(),
          SizedBox(
            height: 2,
            child: _loading && _filtered.isNotEmpty
                ? SmoothLinearProgressIndicator(
                    minHeight: 2,
                    backgroundColor: Colors.transparent,
                    valueColor: AlwaysStoppedAnimation(scheme.primary),
                  )
                : null,
          ),
          const SizedBox(height: 6),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppDesignTokens.motion(
                  context, const Duration(milliseconds: 220)),
              child: _buildResults(),
            ),
          ),
        ],
      ),
    );
  }
}

/// 单个带歌曲要求收藏品的达成进度详情页。
class CollectionProgressDetailPage extends StatefulWidget {
  final String collectionType;
  final Collection collection;
  final bool fromInfoPage;

  const CollectionProgressDetailPage({
    super.key,
    required this.collectionType,
    required this.collection,
    this.fromInfoPage = false,
  });

  @override
  State<CollectionProgressDetailPage> createState() =>
      _CollectionProgressDetailPageState();
}

class _CollectionProgressDetailPageState
    extends State<CollectionProgressDetailPage> {
  final CollectionProgressService _service = CollectionProgressService();
  CollectionProgressDetail? _detail;
  bool _loading = true;
  int _loadRequest = 0;

  String _filterMode = 'all';
  bool _useLevelDisplay = true;
  bool _showListMode = true;

  @override
  void initState() {
    super.initState();
    UserBest50Manager.dataRevision.addListener(_onExternalChange);
    AwmcCabinetData.ownedItemsRevision.addListener(_onExternalChange);
    _load();
  }

  @override
  void dispose() {
    UserBest50Manager.dataRevision.removeListener(_onExternalChange);
    AwmcCabinetData.ownedItemsRevision.removeListener(_onExternalChange);
    super.dispose();
  }

  void _onExternalChange() {
    if (!mounted) return;
    _service.clearCache();
    _load();
  }

  Future<void> _load({bool forceReload = false}) async {
    final request = ++_loadRequest;
    setState(() => _loading = true);
    try {
      final detail = await _service.evaluateSingle(
        widget.collectionType,
        widget.collection,
        forceReload: forceReload,
      );
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || request != _loadRequest) return;
      setState(() => _loading = false);
      AppToast.show(e.toString(), tone: AppToastTone.error);
    }
  }

  String _levelDisplay(double ds) {
    final integerPart = ds.floor();
    final decimalPart = ds - integerPart;
    return decimalPart <= 0.5 ? '$integerPart' : '$integerPart+';
  }

  List<ProgressSongGroup> _groupTargets(List<CollectionProgressTarget> items) {
    double dsOf(CollectionProgressTarget target) {
      final song = target.song;
      final diff = target.difficultyIndex;
      if (song != null && diff != null && diff >= 0 && diff < song.ds.length) {
        return song.ds[diff];
      }
      if (song != null && song.ds.isNotEmpty) {
        final masterIdx = 3.clamp(0, song.ds.length - 1).toInt();
        return song.ds[masterIdx];
      }
      return target.record?.ds ?? 0.0;
    }

    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final target in items) {
      final ds = dsOf(target);
      final key = ds > 0
          ? (_useLevelDisplay ? _levelDisplay(ds) : ds.toStringAsFixed(1))
          : context.l10n.flowUnknown;
      grouped.putIfAbsent(key, () => []).add({
        'target': target,
        'song': target.song,
        'difficulty':
            target.difficultyIndex ?? SongDetailPreferences.instance.difficulty,
        'usesDefaultDifficulty': target.isAnyDifficulty &&
            target.difficultyIndex == null,
        'completed': target.completed,
      });
    }

    double parseLevel(String level) {
      if (_useLevelDisplay && level.endsWith('+')) {
        return (double.tryParse(level.substring(0, level.length - 1)) ?? 0) +
            0.5;
      }
      return double.tryParse(level) ?? -1.0;
    }

    final keys = grouped.keys.toList()
      ..sort((a, b) => parseLevel(b).compareTo(parseLevel(a)));

    return [
      for (final key in keys)
        ProgressSongGroup(
          title: key == context.l10n.flowUnknown
              ? key
              : '${_useLevelDisplay ? 'Lv.' : ''}$key',
          items: grouped[key]!
            ..sort((a, b) => dsOf(b['target'] as CollectionProgressTarget)
                .compareTo(dsOf(a['target'] as CollectionProgressTarget))),
        ),
    ];
  }

  void _openSong(CollectionProgressTarget target) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SongInfoPage(
          songId: target.resolvedSongId,
          initialLevelIndex: target.difficultyIndex,
        ),
      ),
    );
  }

  String _extraText(CollectionConditionSummary condition) {
    final l = context.l10n;
    final lines = condition.extras.map((rule) {
      final (kind, value) = rule;
      return switch (kind) {
        CollectionExtra.credit => l.extraCredit,
        CollectionExtra.repeat => l.extraRepeat(value),
        CollectionExtra.plays => l.extraPlays(value),
        CollectionExtra.sonic => l.extraSpeed,
        CollectionExtra.stars => l.extraStars(value),
        CollectionExtra.miss => l.extraMiss(value),
        CollectionExtra.players => l.extraPlayers(value),
        CollectionExtra.minimum => l.extraMinimum(value),
        CollectionExtra.side => l.extraSide(value),
        CollectionExtra.matching => l.extraMatch,
        CollectionExtra.win => l.extraWin,
        CollectionExtra.loss => l.extraLoss,
        CollectionExtra.title => l.extraTitle(value),
        CollectionExtra.partner => l.extraPartner(value),
        CollectionExtra.dark => l.extraDark,
        CollectionExtra.bright => l.extraBright,
        CollectionExtra.unknown => value,
      };
    });
    return [...lines, l.extraReference].join('\n');
  }

  Widget _buildPreviewCard(BuildContext context, CollectionProgressDetail detail) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final collection = widget.collection;
    final type = widget.collectionType;
    final green = AppColors.successGreen(brightness);
    final orange = AppColors.warningOrange(brightness);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (type == 'trophies') ...[
            TrophyTitleBadge(
              name: collection.name,
              color: collection.color,
              trophyId: collection.id,
            ),
            const SizedBox(height: 12),
          ] else if (type == 'plates') ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: AspectRatio(
                aspectRatio: 720 / 116,
                child: CollectionsImageUtil.getPlateImageURL(collection),
              ),
            ),
            const SizedBox(height: 12),
          ] else if (type == 'frames') ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: AspectRatio(
                aspectRatio: 1080 / 452,
                child: ColoredBox(
                  color: AppSurfaces.inset(context),
                  child: CollectionsImageUtil.getFrameImageURL(collection),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ] else ...[
            Center(
              child: ClipRRect(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: CollectionsImageUtil.getIconImageURL(collection),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            collection.name,
            style: TextStyle(
              fontSize: 18,
              height: 1.25,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '#${collection.id}',
                style: AppTheme.number(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (detail.summary.owned)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: green.withValues(alpha: 0.14),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.check_circle_rounded, size: 12, color: green),
                      const SizedBox(width: 3),
                      Text(
                        context.l10n.collectionOwnedBadge,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: green,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (collection.description?.isNotEmpty ?? false) ...[
            const SizedBox(height: 8),
            Text(
              collection.description!,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: _ConditionSummaryBadges(
              condition: detail.summary.condition,
              compact: false,
            ),
          ),
          if (detail.summary.condition.hasSpecialCondition) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: orange.withValues(alpha: 0.12),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(Icons.tips_and_updates_outlined,
                      size: 16, color: orange),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _extraText(detail.summary.condition),
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: orange,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTargetRow(Map<String, dynamic> item, bool showDivider) {
    final target = item['target'] as CollectionProgressTarget;
    final song = target.song;
    final rec = target.record;
    final scheme = Theme.of(context).colorScheme;
    final statusColor =
        target.completed ? scheme.primary : scheme.onSurfaceVariant;
    final title = song?.title ?? target.requiredSong.title;
    final songType = song?.type ?? target.requiredSong.type;
    final diff = target.difficultyIndex;
    final dsText = (song != null &&
            diff != null &&
            diff >= 0 &&
            diff < song.ds.length)
        ? song.ds[diff].toStringAsFixed(1)
        : '';

    return InkWell(
      onTap: () => _openSong(target),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          border: showDivider
              ? Border(top: BorderSide(color: AppSurfaces.hairline(context)))
              : null,
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: CoverUtil.buildCoverWidget(target.resolvedSongId, 44),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      SongTypeBadge(
                        songId: target.resolvedSongId,
                        type: songType.toUpperCase() == 'DX' ? 'DX' : 'SD',
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: MarqueeText(
                          text: title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (diff != null)
                        ChartDifficultyBadge(
                          levelIndex: diff,
                          songId: target.resolvedSongId,
                        )
                      else
                        AppBadge(
                          text: context.l10n.collectibleProgressAnyDifficulty,
                          fontSize: 10,
                          background: AppSurfaces.inset(context),
                          foreground: scheme.onSurfaceVariant,
                        ),
                      if (dsText.isNotEmpty)
                        Text(
                          dsText,
                          style: AppTheme.number(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      if (rec != null) ...[
                        Text(
                          '${rec.achievements.toDouble().toStringAsFixed(4)}%',
                          style: AppTheme.number(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: target.completed
                                ? scheme.primary
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                        if (rec.fc.isNotEmpty)
                          ComboLabelBadge(raw: rec.fc, fontSize: 10),
                        if (rec.fs.isNotEmpty)
                          ComboLabelBadge(raw: rec.fs, fontSize: 10),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              target.completed
                  ? Icons.check_circle_rounded
                  : Icons.circle_outlined,
              size: 18,
              color: statusColor,
            ),
            const SizedBox(width: 4),
            Text(
              target.completed
                  ? context.l10n.flowCompleted
                  : context.l10n.flowIncomplete,
              style: TextStyle(fontSize: 11, color: statusColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverTile(Map<String, dynamic> item) {
    final target = item['target'] as CollectionProgressTarget;
    final levelIndex = target.difficultyIndex ??
        (target.song != null && target.song!.ds.isNotEmpty
            ? 3.clamp(0, target.song!.ds.length - 1).toInt()
            : SongDetailPreferences.instance.difficulty);
    return ProgressCoverTile(
      songId: target.resolvedSongId,
      levelIndex: levelIndex,
      completed: target.completed,
      onTap: () => _openSong(target),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final detail = _detail;
    final targets = detail?.targets ?? const <CollectionProgressTarget>[];
    final filteredTargets = switch (_filterMode) {
      'completed' => targets.where((t) => t.completed).toList(),
      'uncompleted' => targets.where((t) => !t.completed).toList(),
      _ => targets,
    };

    return BackgroundPageScaffold(
      title: widget.collection.name,
      actions: [
        if (!widget.fromInfoPage)
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: context.l10n.collectibleProgressViewDetail,
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CollectionInfoPage(
                    collectionId: widget.collection.id,
                    collectionType: widget.collectionType,
                  ),
                ),
              );
            },
          ),
      ],
      child: CustomScrollView(
        slivers: [
          if (_loading && detail == null)
            const SliverPadding(
              padding: EdgeInsets.all(AppDesignTokens.gutter),
              sliver: SliverToBoxAdapter(child: ProgressListSkeleton()),
            )
          else if (detail != null) ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                6,
                AppDesignTokens.gutter,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildPreviewCard(context, detail),
                    const SizedBox(height: AppDesignTokens.cardGap),
                    ProgressSummaryCard(
                      title: widget.collection.name,
                      total: detail.summary.totalCount,
                      completed: detail.summary.completedCount,
                      averageAchievement: detail.summary.averageAchievement,
                    ),
                    if (!detail.hasUserRecords) ...[
                      const SizedBox(height: AppDesignTokens.cardGap),
                      AppCard(
                        radius: AppDesignTokens.radiusMedium,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        child: Row(
                          children: [
                            Icon(Icons.info_outline_rounded,
                                size: 18,
                                color: AppColors.warningOrange(brightness)),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                context.l10n.collectibleProgressNoRecordsHint,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: AppDesignTokens.cardGap),
                    ProgressDisplayControls(
                      filterMode: _filterMode,
                      useLevelDisplay: _useLevelDisplay,
                      showListMode: _showListMode,
                      onFilterChanged: (mode) =>
                          setState(() => _filterMode = mode),
                      onLevelDisplayChanged: (useLevel) =>
                          setState(() => _useLevelDisplay = useLevel),
                      onListModeChanged: (showList) =>
                          setState(() => _showListMode = showList),
                    ),
                  ],
                ),
              ),
            ),
            if (filteredTargets.isEmpty)
              SliverPadding(
                padding: const EdgeInsets.all(32),
                sliver: SliverToBoxAdapter(
                  child: Center(
                    child: Text(
                      context.l10n.collectibleProgressEmpty,
                      style: TextStyle(
                        fontSize: 14,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              )
            else
              ProgressSliverFade(
                key: ValueKey('$_filterMode-$_useLevelDisplay-$_showListMode'),
                sliver: ProgressSongSliver(
                  groups: _groupTargets(filteredTargets),
                  showListMode: _showListMode,
                  rowBuilder: _buildTargetRow,
                  coverBuilder: _buildCoverTile,
                ),
              ),
          ],
          SliverPadding(
            padding: EdgeInsets.only(
              bottom:
                  AppDesignTokens.gutter + MediaQuery.paddingOf(context).bottom,
            ),
          ),
        ],
      ),
    );
  }
}

class _TrophyColorPill extends StatelessWidget {
  final String colorName;
  final LinearGradient rainbowGradient;

  const _TrophyColorPill({
    required this.colorName,
    required this.rainbowGradient,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = switch (colorName) {
      'Bronze' => const Color(0xFFCD7F32),
      'Silver' => const Color(0xFFC0C0C0),
      'Gold' => const Color(0xFFFFD700),
      _ => Colors.white,
    };
    final fg = switch (colorName) {
      'Bronze' || 'Silver' || 'Gold' || 'Rainbow' => Colors.white,
      _ => scheme.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: colorName == 'Rainbow' ? null : bg,
        gradient: colorName == 'Rainbow' ? rainbowGradient : null,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        colorName,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

class _ConditionSummaryBadges extends StatelessWidget {
  final CollectionConditionSummary condition;
  final bool compact;

  const _ConditionSummaryBadges({
    required this.condition,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final badgeFontSize = compact ? 11.0 : 12.0;
    final diffs = condition.difficulties.toList()..sort();

    return Wrap(
      spacing: 6,
      runSpacing: 5,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (diffs.isEmpty)
          AppBadge(
            text: context.l10n.collectibleProgressAnyDifficulty,
            fontSize: badgeFontSize,
            background: AppSurfaces.inset(context),
            foreground: scheme.onSurfaceVariant,
          )
        else
          for (final d in diffs)
            ChartDifficultyBadge(
              levelIndex: d,
              songId: '',
              fontSize: badgeFontSize,
            ),
        if (condition.minRate != null)
          RankBadge(
            rank: StringUtil.formatRate(condition.minRate!),
            fontSize: badgeFontSize,
          ),
        if (condition.minFc != null)
          ComboLabelBadge(
            raw: condition.minFc!,
            fontSize: badgeFontSize,
          ),
        if (condition.minFs != null)
          ComboLabelBadge(
            raw: condition.minFs!,
            fontSize: badgeFontSize,
          ),
        if (condition.hasSonicSpeed)
          AppBadge(
            text: 'SONIC',
            fontSize: badgeFontSize,
            background: AppColors.linkBlue(Theme.of(context).brightness)
                .withValues(alpha: 0.14),
            foreground: AppColors.linkBlue(Theme.of(context).brightness),
          ),
        if (condition.isPlayOnly)
          AppBadge(
            text: context.l10n.collectibleProgressPlayRequired,
            fontSize: badgeFontSize,
            background: AppSurfaces.inset(context),
            foreground: scheme.onSurfaceVariant,
          ),
      ],
    );
  }
}
