import 'dart:async';

import 'package:flutter/material.dart';

import '../../entity/DivingFish/Song.dart';
import '../../entity/LuoXue/Collection.dart';
import '../../l10n/FeatureLocalizations.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../manager/LuoXue/CollectionsManager.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/Community/CommunityAvatarStore.dart';
import '../../service/Library/SongSearchService.dart';
import '../../service/LivePortrait/LivePortraitStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CoverUtil.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/LxnsAssetImage.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/TrophyTitleBadge.dart';
import '../Collection/CollectionInfoPage.dart';
import '../KaleidXScope/KaleidXScopeGatePage.dart';
import '../System/LivePortraitPreviewPage.dart';
import '../song_info/SongInfoPage.dart';
import 'AwmcUi.dart';
import 'AwmcCommunityPage.dart';
import 'AwmcPersonalPage.dart';

enum _Mode { regions, items }

/// 游玩地区与已有收藏品查询页面。
class AwmcCabinetPage extends StatefulWidget {
  /// 是否默认定位到「已拥有道具」页签（如从收藏品详情页跳转）。
  final bool initialItemsTab;

  const AwmcCabinetPage({
    super.key,
    this.initialItemsTab = false,
  });

  @override
  State<AwmcCabinetPage> createState() => _AwmcCabinetPageState();
}

class _AwmcCabinetPageState extends State<AwmcCabinetPage> {
  static const _pageSize = 24;
  static const _catalogTypes = <String>[
    'plates',
    'trophies',
    'icons',
    'frames',
    'partners',
    'travelBuddies',
  ];
  static const _rainbowGradient = LinearGradient(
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

  late _Mode _mode = widget.initialItemsTab ? _Mode.items : _Mode.regions;
  bool _busy = false;

  // 游玩地区与已拥有道具分别维护内存缓存状态，切模式时保留各自结果。
  Object? _regionsData;
  int? _regionsUpdatedAtMs;
  bool _regionsLoaded = false;

  Object? _itemsData;
  int? _itemsUpdatedAtMs;
  bool _itemsLoaded = false;

  /// 本地收藏品目录索引（按类型 -> ID 映射），用于补全名称、简介、称号底色等元数据。
  Map<String, Map<int, Collection>> _catalogByType = const {};

  /// 非收藏品道具详情的内存缓存，避免反复请求同一道具。
  final Map<String, ({String title, String description})> _itemInfoCache = {};

  /// 本地曲库索引（按曲目 ID 映射），用于解析曲目解锁、高难度解锁及歌曲类礼物。
  Map<String, Song> _songsById = const {};

  /// 当前机台装备的搭档 ID，以及支持动态立绘预览的搭档 ID 集合。
  int? _equippedPartnerId;
  Set<int> _livePortraitPartnerIds = const <int>{};

  /// 保持类别筛选横向滚动条位置，避免切换后续选项时强制跳回最左侧。
  final ScrollController _kindFilterScrollController = ScrollController();

  String? _selectedKindFilter;
  String? _error;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    AwmcCabinetData.cabinetAppearanceRevision
        .addListener(_onPartnerStateChanged);
    CommunityAvatarStore.instance.addListener(_onPartnerStateChanged);
    _loadCachedData();
    _loadCollectionCatalogs();
    _loadSongs();
    unawaited(_loadPartnerLinkage());
  }

  @override
  void dispose() {
    AwmcCabinetData.cabinetAppearanceRevision
        .removeListener(_onPartnerStateChanged);
    CommunityAvatarStore.instance.removeListener(_onPartnerStateChanged);
    _kindFilterScrollController.dispose();
    super.dispose();
  }

  void _onPartnerStateChanged() {
    unawaited(_loadEquippedPartner());
  }

  Future<void> _loadEquippedPartner() async {
    final ownership = await AwmcCabinetData.loadPartnerOwnershipState();
    if (!mounted) return;
    if (_equippedPartnerId != ownership.equippedPartnerId) {
      setState(() => _equippedPartnerId = ownership.equippedPartnerId);
    }
  }

  Future<void> _loadPartnerLinkage() async {
    final ownership = await AwmcCabinetData.loadPartnerOwnershipState();
    final ids = <int>{};
    try {
      final installed = await LivePortraitStore.instance.listInstalledPacks();
      for (final pack in installed) {
        if (pack.partnerId != null && pack.partnerId! > 0) {
          ids.add(pack.partnerId!);
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _equippedPartnerId = ownership.equippedPartnerId;
        if (ids.isNotEmpty) _livePortraitPartnerIds = ids;
      });
    }
    try {
      final url = await LivePortraitStore.instance.loadCatalogUrl();
      if (url.isEmpty) return;
      final remote = await LivePortraitStore.instance.fetchRemoteCatalog(url);
      final merged = <int>{
        ...ids,
        for (final entry in remote)
          if (entry.partnerId != null && entry.partnerId! > 0) entry.partnerId!,
      };
      if (!mounted || merged.isEmpty) return;
      setState(() => _livePortraitPartnerIds = merged);
    } catch (_) {
      // 离线或远端目录未开启时静默忽略，不影响收藏品页面展示。
    }
  }

  void _openLivePortraitForPartner(int partnerId) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => LivePortraitPreviewPage(initialPartnerId: partnerId),
      ),
    );
  }

  /// 进入页面时异步加载两份无过期时间的本地缓存，有缓存则自动展示。
  Future<void> _loadCachedData() async {
    final results = await Future.wait([
      AwmcCabinetData.loadCachedRegions(),
      AwmcCabinetData.loadCachedOwnedItems(),
    ]);
    if (!mounted) return;
    final cachedRegions = results[0];
    final cachedItems = results[1];
    var changed = false;
    if (!_regionsLoaded && cachedRegions != null) {
      _regionsData = cachedRegions.data;
      _regionsUpdatedAtMs = cachedRegions.updatedAtMs;
      _regionsLoaded = true;
      changed = true;
    }
    if (!_itemsLoaded && cachedItems != null) {
      _itemsData = cachedItems.data;
      _itemsUpdatedAtMs = cachedItems.updatedAtMs;
      _itemsLoaded = true;
      changed = true;
    }
    if (changed) {
      setState(() {});
    }
  }

  /// 并发预加载全部分类收藏品目录（含旅行伙伴），用于补全名称、图片与称号底色。
  Future<void> _loadCollectionCatalogs() async {
    final manager = CollectionsManager();
    final map = <String, Map<int, Collection>>{};
    await Future.wait(
      _catalogTypes.map((type) async {
        try {
          final data = await manager.fetchCatalog(type);
          final entries = data?.entriesFor(type);
          if (entries != null && entries.isNotEmpty) {
            map[type] = {for (final item in entries) item.id: item};
          }
        } catch (_) {
          // 单个目录失败不影响列表展示，走 ID 图片与原始名称兜底
        }
      }),
    );
    if (!mounted || map.isEmpty) return;
    setState(() => _catalogByType = map);
  }

  /// 预加载曲库索引，用于解析曲目解锁、高难度解锁及礼物中的曲目。
  Future<void> _loadSongs() async {
    try {
      final songs = await SongSearchService.loadAllSongs();
      if (!mounted || songs == null || songs.isEmpty) return;
      setState(() {
        _songsById = {for (final song in songs) song.id: song};
      });
    } catch (_) {
      // 曲库加载失败时不阻塞道具列表展示
    }
  }

  bool get _currentLoaded => switch (_mode) {
        _Mode.regions => _regionsLoaded,
        _Mode.items => _itemsLoaded,
      };

  Object? get _currentData => switch (_mode) {
        _Mode.regions => _regionsData,
        _Mode.items => _itemsData,
      };

  int? get _currentUpdatedAtMs => switch (_mode) {
        _Mode.regions => _regionsUpdatedAtMs,
        _Mode.items => _itemsUpdatedAtMs,
      };

  String _formatTimestamp(int timestampMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs).toLocal();
    final year = dt.year.toString().padLeft(4, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$year-$month-$day $hour:$minute';
  }

  String? _lastFetchedSubtitle(BuildContext context) {
    final updatedAtMs = _currentUpdatedAtMs;
    if (updatedAtMs == null) return null;
    return context.l10n.awmcLastFetchedTime(_formatTimestamp(updatedAtMs));
  }

  String _label(_Mode mode) {
    final l10n = context.l10n;
    return switch (mode) {
      _Mode.items => l10n.awmcOwnedItems,
      _Mode.regions => l10n.awmcPlayRegions,
    };
  }

  void _setMode(_Mode mode) {
    if (mode == _mode) return;
    setState(() {
      _mode = mode;
      // 切模式时保留各自缓存结果，仅清理错误提示与翻页位置。
      _error = null;
      _page = 0;
    });
  }

  Future<void> _query() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final l10n = context.l10n;
      final mode = _mode;
      final qr = await AwmcUi.askQrcode(
        context,
        title: _label(mode),
        body: l10n.flowQrPrivateNotice,
      );
      if (!mounted || qr == null) return;
      // 新查询前仅清除上次错误提示，保留已有缓存数据，避免查询失败时界面变空。
      setState(() {
        _error = null;
      });
      final response = await switch (mode) {
        _Mode.items => AwmcApiService.userItemList(token: '', qrcode: qr),
        _Mode.regions => AwmcApiService.userRegion(token: '', qrcode: qr),
      };
      if (!mounted) return;
      if (response.ok) {
        final data = response.businessData;
        final savedAt = await switch (mode) {
          _Mode.items => AwmcCabinetData.saveCachedOwnedItems(data),
          _Mode.regions => AwmcCabinetData.saveCachedRegions(data),
        };
        if (!mounted) return;
        if (mode == _Mode.items && savedAt == null) {
          setState(() => _error = context.l10n.awmcChartUnavailable);
          return;
        }
        final updatedAtMs = savedAt ?? DateTime.now().millisecondsSinceEpoch;
        setState(() {
          _error = null;
          switch (mode) {
            case _Mode.regions:
              _regionsData = data;
              _regionsUpdatedAtMs = updatedAtMs;
              _regionsLoaded = true;
            case _Mode.items:
              _itemsData = data;
              _itemsUpdatedAtMs = updatedAtMs;
              _itemsLoaded = true;
              _page = 0;
          }
        });
      } else {
        // 查询失败不覆盖本地缓存与内存已有结果，仅提示错误信息。
        setState(() {
          _error = response.displayMessage;
        });
      }
    } on Exception {
      if (mounted) setState(() => _error = context.l10n.awmcChartUnavailable);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openCollectionDetail(String collectionType, int numericId) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => CollectionInfoPage(
          collectionId: numericId,
          collectionType: collectionType,
        ),
      ),
    );
  }

  Future<void> _openSongDetail(String songId, {int? initialLevelIndex}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => SongInfoPage(
          songId: songId,
          initialLevelIndex: initialLevelIndex,
        ),
      ),
    );
  }

  Future<void> _itemDetails(AwmcOwnedItem item) async {
    final l10n = context.l10n;
    final slug = item.slug;
    if (slug == null) return;
    final collectionType = AwmcCabinetData.collectionTypeForSlug(slug);
    final numericId = int.tryParse(item.id);
    if (collectionType != null && numericId != null) {
      var exists = _catalogByType[collectionType]?.containsKey(numericId);
      if (exists == true) {
        await _openCollectionDetail(collectionType, numericId);
        return;
      }
      // 本地目录尚未加载或未命中时，立即给出进度提示再拉取目录并回填缓存。
      final progress = showAppProgressDialog(
        context,
        title: l10n.flowPleaseWait,
        message: l10n.flowLoading2,
      );
      try {
        final catalog = await CollectionsManager().fetchCatalog(collectionType);
        final entries = catalog?.entriesFor(collectionType);
        if (entries != null && mounted) {
          setState(() {
            _catalogByType = {
              ..._catalogByType,
              collectionType: {for (final c in entries) c.id: c},
            };
          });
        }
        exists = entries?.any((c) => c.id == numericId) == true;
      } catch (e, stack) {
        dismissAppProgressDialog(progress);
        if (mounted) {
          AppToast.showError(
            e,
            stack: stack,
            title: l10n.awmcChartUnavailable,
            stage: '读取 AWMC 道具详情',
            source: 'awmc',
          );
        }
        return;
      }
      dismissAppProgressDialog(progress);
      if (!mounted) return;
      if (exists == true) {
        await _openCollectionDetail(collectionType, numericId);
        return;
      }
    }

    // 非收藏品或未在目录中找到的道具：先立即打开详情弹窗，再在框内异步请求。
    final fallbackTitle = item.name.isNotEmpty ? item.name : item.id;
    await showDialog<void>(
      context: context,
      builder: (_) => _AwmcItemDetailDialog(
        slug: slug,
        fallbackTitle: fallbackTitle,
        cachedInfo: _itemInfoCache[slug],
        onLoaded: (info) => _itemInfoCache[slug] = info,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final ownedAll = _currentLoaded && _mode == _Mode.items
        ? AwmcCabinetData.ownedItems(_currentData)
        : const <AwmcOwnedItem>[];
    final availableKinds = <String>[];
    for (final item in ownedAll) {
      if (item.kind.isNotEmpty && !availableKinds.contains(item.kind)) {
        availableKinds.add(item.kind);
      }
    }
    final activeKindFilter = _selectedKindFilter != null &&
            availableKinds.contains(_selectedKindFilter)
        ? _selectedKindFilter
        : null;
    final filteredOwned = activeKindFilter == null
        ? ownedAll
        : ownedAll.where((e) => e.kind == activeKindFilter).toList();
    final ownedPageCount =
        (filteredOwned.length + _pageSize - 1) ~/ _pageSize;
    final safePage = ownedPageCount == 0
        ? 0
        : _page.clamp(0, ownedPageCount - 1);

    return BackgroundPageScaffold(
      title: context.featureText('机台足迹与道具'),
      actions: [
        IconButton(
          tooltip: l10n.communityTitle,
          icon: const Icon(Icons.groups_outlined, size: 20),
          onPressed: _busy ? null : () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => const AwmcCommunityPage())),
        ),
      ],
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                  AppDesignTokens.gutter, 4, AppDesignTokens.gutter, 24),
              children: [
                AnimatedChoiceBar<_Mode>(
                  values: _Mode.values,
                  value: _mode,
                  label: _label,
                  onChanged: _busy ? null : _setMode,
                ),
                const SizedBox(height: AppDesignTokens.cardGap),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppSectionHeader(
                        title: _label(_mode),
                        padding: const EdgeInsets.only(bottom: 8),
                      ),
                      Text(
                        l10n.flowQrPrivateNotice,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 44,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium),
                            ),
                          ),
                          onPressed: _busy ? null : _query,
                          icon: const Icon(Icons.qr_code_scanner_rounded,
                              size: 18),
                          label: Text(l10n.flowEnterCabinetQRCode),
                        ),
                      ),
                      if (_busy) ...[
                        const SizedBox(height: 12),
                        const ClipRRect(
                          borderRadius: BorderRadius.all(Radius.circular(4)),
                          child: SmoothLinearProgressIndicator(minHeight: 5),
                        ),
                      ],
                      if (_error case final error?) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color:
                                scheme.errorContainer.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusSmall),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.error_outline_rounded,
                                  size: 18, color: scheme.error),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  error,
                                  style: TextStyle(
                                      fontSize: 13, color: scheme.error),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.cardGap),
                AppCard(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  onTap: _busy
                      ? null
                      : () {
                          FocusManager.instance.primaryFocus?.unfocus();
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const AwmcPersonalPage(
                                initial: CabinetSection.cards,
                              ),
                            ),
                          );
                        },
                  child: Row(
                    children: [
                      const AwmcIconBadge(icon: Icons.badge_outlined),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.cabinetDataTitle,
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${l10n.cabinetDataCards} · ${l10n.cabinetDataTickets} · ${l10n.cabinetDataFavorites}',
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDesignTokens.cardGap),
                // 仅按模式与数据源时间切换外层内容，防止切换类别时销毁横向筛选条滚动位置。
                AnimatedSwitcher(
                  duration: AppDesignTokens.motion(
                      context, AppDesignTokens.mediumMotion),
                  child: KeyedSubtree(
                    key: ValueKey((
                      _mode,
                      _currentLoaded,
                      _currentUpdatedAtMs,
                    )),
                    child: !_currentLoaded
                        ? const SizedBox.shrink()
                        : switch (_mode) {
                            _Mode.items => _owned(
                                context,
                                all: ownedAll,
                                filtered: filteredOwned,
                                availableKinds: availableKinds,
                                activeKindFilter: activeKindFilter,
                                page: safePage,
                              ),
                            _Mode.regions => _regions(context),
                          },
                  ),
                ),
              ],
            ),
          ),
          if (_currentLoaded &&
              _mode == _Mode.items &&
              ownedPageCount > 1)
            PagerBar(
              page: safePage + 1,
              totalPages: ownedPageCount,
              onPrevious: safePage == 0 || _busy
                  ? null
                  : () => setState(() => _page = safePage - 1),
              onNext: safePage + 1 >= ownedPageCount || _busy
                  ? null
                  : () => setState(() => _page = safePage + 1),
            ),
        ],
      ),
    );
  }

  Widget _emptyCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final subtitle = _lastFetchedSubtitle(context);
    return AppCard(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 32, color: scheme.outline),
            const SizedBox(height: 8),
            Text(
              context.l10n.flowNoData,
              style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _regions(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final rows = AwmcCabinetData.regions(_regionsData);
    if (rows.isEmpty) return _emptyCard(context);
    final maximum = rows.first.count ?? 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: l10n.awmcPlayRegions,
            subtitle: _lastFetchedSubtitle(context),
            padding: const EdgeInsets.only(bottom: 12),
            trailing: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: AppBadge(
                text: '${rows.length}',
                background: AppSurfaces.inset(context),
                foreground: scheme.onSurfaceVariant,
              ),
            ),
          ),
          for (final (index, row) in rows.indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
                          row.name,
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        row.count?.toString() ?? '—',
                        style: AppTheme.number(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  if (maximum > 0 && row.count != null) ...[
                    const SizedBox(height: 6),
                    SmoothLinearProgressIndicator(
                      value: row.count! / maximum,
                      minHeight: 5,
                      backgroundColor: AppSurfaces.track(context),
                      color: scheme.primary,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _owned(
    BuildContext context, {
    required List<AwmcOwnedItem> all,
    required List<AwmcOwnedItem> filtered,
    required List<String> availableKinds,
    required String? activeKindFilter,
    required int page,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    if (all.isEmpty) return _emptyCard(context);
    final entries = filtered.skip(page * _pageSize).take(_pageSize).toList();

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: l10n.awmcOwnedItems,
            subtitle: _lastFetchedSubtitle(context),
            padding: const EdgeInsets.only(bottom: 10),
            trailing: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: AppBadge(
                text: activeKindFilter == null
                    ? '${all.length}'
                    : '${filtered.length}/${all.length}',
                background: AppSurfaces.inset(context),
                foreground: scheme.onSurfaceVariant,
              ),
            ),
          ),
          if (availableKinds.length > 1) ...[
            SingleChildScrollView(
              controller: _kindFilterScrollController,
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.hardEdge,
              child: Row(
                children: [
                  FilterPill(
                    label: l10n.flowAll,
                    selected: activeKindFilter == null,
                    onTap: () => setState(() {
                      _selectedKindFilter = null;
                      _page = 0;
                    }),
                  ),
                  for (final kind in availableKinds) ...[
                    const SizedBox(width: 6),
                    FilterPill(
                      label: kind,
                      selected: activeKindFilter == kind,
                      onTap: () => setState(() {
                        _selectedKindFilter =
                            activeKindFilter == kind ? null : kind;
                        _page = 0;
                      }),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
          ] else
            const SizedBox(height: 2),
          // 仅切换并过渡下方列表内容，保持上方横向筛选条实例与滚动偏移量不变。
          AnimatedSwitcher(
            duration:
                AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
            child: Column(
              key: ValueKey((activeKindFilter, page)),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, item) in entries.indexed) ...[
                  if (index > 0) const SizedBox(height: 8),
                  _buildOwnedItemRow(context, item),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// 对齐收藏品查询页并解析全部已拥有道具：
  /// 涵盖收藏品（称号/姓名框/头像/背景/搭档）、礼物拆解、曲目/高难度解锁、票券与万花筒钥匙。
  Widget _buildOwnedItemRow(BuildContext context, AwmcOwnedItem item) {
    final numericId = int.tryParse(item.id);
    final slugCollectionType = AwmcCabinetData.collectionTypeForSlug(item.slug);

    // 1. 直接为收藏品 slug（姓名框/称号/头像/背景/搭档）
    if (slugCollectionType != null && numericId != null) {
      return _buildCollectionItemCard(
        context,
        collectionType: slugCollectionType,
        collectionId: numericId,
        rawName: item.name,
        kindLabel: item.kind,
        onTap: _busy ? null : () => _itemDetails(item),
      );
    }

    // 2. 礼物：尝试按 innerKind * 1000000 + innerId 拆解内部目标实体
    if (item.kind == '礼物' && numericId != null) {
      final decoded = AwmcCabinetData.decodePresentItemId(numericId);
      if (decoded != null) {
        final innerType =
            AwmcCabinetData.collectionTypeForItemKind(decoded.innerKind);
        if (innerType != null) {
          return _buildCollectionItemCard(
            context,
            collectionType: innerType,
            collectionId: decoded.innerId,
            rawName: item.name,
            kindLabel: _kindLabelForItemKind(decoded.innerKind),
            extraBadge: '礼物',
            onTap: _busy
                ? null
                : () => _openCollectionDetail(innerType, decoded.innerId),
          );
        }
        if (decoded.innerKind == 5 ||
            decoded.innerKind == 6 ||
            decoded.innerKind == 7) {
          return _buildSongUnlockCard(
            context,
            songId: '${decoded.innerId}',
            rawName: item.name,
            kindLabel: _kindLabelForItemKind(decoded.innerKind),
            unlockLevelIndex: _unlockLevelForItemKind(decoded.innerKind),
            extraBadge: '礼物',
          );
        }
        if (decoded.innerKind == 12) {
          return _buildTicketCard(
            context,
            ticketId: decoded.innerId,
            rawName: item.name,
            extraBadge: '礼物',
          );
        }
        if (decoded.innerKind == 14) {
          return _buildKaleidxKeyCard(
            context,
            keyId: decoded.innerId,
            rawName: item.name,
            extraBadge: '礼物',
          );
        }
      }
      return _buildGenericPresentCard(context, item);
    }

    // 3. 乐曲解锁 / MASTER 解锁 / Re:MASTER 解锁
    if (item.kind == '乐曲解锁' ||
        item.kind == 'MASTER 解锁' ||
        item.kind == 'Re:MASTER 解锁') {
      final unlockLevel = switch (item.kind) {
        'MASTER 解锁' => ChartDifficulty.master,
        'Re:MASTER 解锁' => ChartDifficulty.reMaster,
        _ => null,
      };
      return _buildSongUnlockCard(
        context,
        songId: item.id,
        rawName: item.name,
        kindLabel: item.kind,
        unlockLevelIndex: unlockLevel,
      );
    }

    // 4. 票券
    if (item.kind == '票券' && numericId != null) {
      return _buildTicketCard(
        context,
        ticketId: numericId,
        rawName: item.name,
      );
    }

    // 5. 万花筒钥匙
    if (item.kind == '万花筒钥匙' && numericId != null) {
      return _buildKaleidxKeyCard(
        context,
        keyId: numericId,
        rawName: item.name,
      );
    }

    // 6. 其它未分类活动道具
    return _buildOtherItemCard(context, item);
  }

  static String _kindLabelForItemKind(int kind) => switch (kind) {
        1 => '姓名框',
        2 => '称号',
        3 => '头像',
        5 => '乐曲解锁',
        6 => 'MASTER 解锁',
        7 => 'Re:MASTER 解锁',
        9 => '旅行伙伴',
        10 => '搭档',
        11 => '背景',
        12 => '票券',
        14 => '万花筒钥匙',
        _ => '道具',
      };

  static int? _unlockLevelForItemKind(int kind) => switch (kind) {
        6 => ChartDifficulty.master,
        7 => ChartDifficulty.reMaster,
        _ => null,
      };

  String? _collectionImageUrl(String collectionType, int id) =>
      switch (collectionType) {
        'plates' => lxnsPlateUrl(id),
        'frames' => lxnsFrameUrl(id),
        'icons' => lxnsIconUrl(id),
        'partners' => partnerImageUrl(id),
        'travelBuddies' => travelBuddyImageUrl(id),
        _ => null,
      };

  Widget _buildCollectionItemCard(
    BuildContext context, {
    required String collectionType,
    required int collectionId,
    required String rawName,
    required String kindLabel,
    String? extraBadge,
    VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final typeMap = _catalogByType[collectionType];
    final Collection? catalogEntry =
        typeMap == null ? null : typeMap[collectionId];
    final resolvedCatalogName = catalogEntry?.name.trim() ?? '';
    final fallbackRawName = rawName.trim();
    final displayName = resolvedCatalogName.isNotEmpty
        ? resolvedCatalogName
        : (fallbackRawName.isNotEmpty
            ? fallbackRawName
            : '$kindLabel #$collectionId');
    final description = catalogEntry?.description?.trim();
    final imageUrl = _collectionImageUrl(collectionType, collectionId);
    final isEquippedPartner =
        collectionType == 'partners' && collectionId == _equippedPartnerId;
    final hasLivePortrait = collectionType == 'partners' &&
        _livePortraitPartnerIds.contains(collectionId);
    final equippedAccent =
        AppColors.warningOrange(Theme.of(context).brightness);

    Widget buildMeta({bool showName = true}) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showName) ...[
              Text(
                displayName,
                style: TextStyle(
                  fontSize: 14.5,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 3),
            ],
            Wrap(
              spacing: 6,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '#$collectionId',
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (collectionType == 'trophies' &&
                    catalogEntry?.color != null)
                  _buildTrophyColorChip(context, catalogEntry!.color!),
                if (isEquippedPartner)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: equippedAccent,
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusPill,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.stars_rounded,
                          size: 11,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          context.l10n.livePortraitEquippedBadge,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (hasLivePortrait)
                  Material(
                    color: scheme.primaryContainer.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(
                      AppDesignTokens.radiusPill,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      onTap: () => _openLivePortraitForPartner(collectionId),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.auto_awesome_rounded,
                              size: 11,
                              color: scheme.onPrimaryContainer,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              context.l10n.livePortraitCabinetJumpBadge,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (extraBadge != null && extraBadge.isNotEmpty)
                  AppBadge(
                    text: extraBadge,
                    background: AppSurfaces.card(context),
                    foreground: scheme.primary,
                    numeric: false,
                    fontSize: 11,
                  ),
                if (kindLabel.isNotEmpty)
                  AppBadge(
                    text: kindLabel,
                    background: AppSurfaces.card(context),
                    foreground: scheme.onSurfaceVariant,
                    numeric: false,
                    fontSize: 11,
                  ),
              ],
            ),
            if (description != null && description.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.35,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        );

    final Widget content = switch (collectionType) {
      'trophies' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TrophyTitleBadge(
              name: displayName,
              color: catalogEntry?.color,
              trophyId: collectionId,
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(child: buildMeta(showName: false)),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: scheme.onSurfaceVariant),
              ],
            ),
          ],
        ),
      'plates' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: AspectRatio(
                aspectRatio: 720 / 116,
                child: LxnsAssetImage(url: imageUrl!),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: buildMeta()),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: scheme.onSurfaceVariant),
              ],
            ),
          ],
        ),
      'frames' => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: AspectRatio(
                aspectRatio: 1080 / 452,
                child: ColoredBox(
                  color: AppSurfaces.card(context),
                  child: LxnsAssetImage(url: imageUrl!),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: buildMeta()),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: scheme.onSurfaceVariant),
              ],
            ),
          ],
        ),
      _ => Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius:
                  BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: SizedBox(
                width: 60,
                height: 60,
                child: ColoredBox(
                  color: AppSurfaces.card(context),
                  child: imageUrl != null
                      ? LxnsAssetImage(url: imageUrl)
                      : Icon(Icons.inventory_2_outlined,
                          size: 24, color: scheme.primary),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(child: buildMeta()),
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: scheme.onSurfaceVariant),
          ],
        ),
    };

    return _buildItemShell(context, onTap: onTap, child: content);
  }

  Widget _buildSongUnlockCard(
    BuildContext context, {
    required String songId,
    required String rawName,
    required String kindLabel,
    int? unlockLevelIndex,
    String? extraBadge,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final song = _songsById[songId];
    final resolvedTitle = song?.title.trim() ?? '';
    final fallbackName = rawName.trim();
    final displayTitle = resolvedTitle.isNotEmpty
        ? resolvedTitle
        : (fallbackName.isNotEmpty ? fallbackName : '乐曲 #$songId');
    final artist = song?.basicInfo.artist.trim() ?? '';

    final Color kindBadgeBg;
    final Color kindBadgeFg;
    if (unlockLevelIndex == ChartDifficulty.master ||
        unlockLevelIndex == ChartDifficulty.reMaster) {
      final badgeColors = AppColors.difficultyBadge(unlockLevelIndex!, brightness);
      kindBadgeBg = badgeColors.background;
      kindBadgeFg = badgeColors.foreground;
    } else {
      kindBadgeBg = scheme.primary.withValues(alpha: 0.12);
      kindBadgeFg = scheme.primary;
    }

    return _buildItemShell(
      context,
      onTap: _busy || song == null
          ? null
          : () => _openSongDetail(
                song.id,
                initialLevelIndex: unlockLevelIndex,
              ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: SizedBox(
              width: 60,
              height: 60,
              child: CoverUtil.buildCoverWidgetWithContext(
                context,
                song?.id ?? songId,
                60,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                if (artist.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '#$songId',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (song != null)
                      SongTypeBadge(
                        songId: song.id,
                        type: song.type,
                        fontSize: 10.5,
                      ),
                    if (extraBadge != null && extraBadge.isNotEmpty)
                      AppBadge(
                        text: extraBadge,
                        background: AppSurfaces.card(context),
                        foreground: scheme.primary,
                        numeric: false,
                        fontSize: 10.5,
                      ),
                    AppBadge(
                      text: kindLabel,
                      background: kindBadgeBg,
                      foreground: kindBadgeFg,
                      numeric: false,
                      fontSize: 11,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (song != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: scheme.onSurfaceVariant),
          ],
        ],
      ),
    );
  }

  Widget _buildTicketCard(
    BuildContext context, {
    required int ticketId,
    required String rawName,
    String? extraBadge,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final ticket = AwmcCabinetData.resolveTicketInfo(ticketId);
    final accent = Color(ticket.accentArgb);
    final fallbackRaw = rawName.trim();
    final displayName = fallbackRaw.isNotEmpty ? fallbackRaw : ticket.name;

    return _buildItemShell(
      context,
      onTap: null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  accent.withValues(alpha: 0.24),
                  accent.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              border: Border.all(color: accent.withValues(alpha: 0.45)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.confirmation_number_rounded,
                    size: 20, color: accent),
                const SizedBox(height: 2),
                Text(
                  ticket.badge,
                  style: AppTheme.number(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  ticket.description,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '#$ticketId',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (extraBadge != null && extraBadge.isNotEmpty)
                      AppBadge(
                        text: extraBadge,
                        background: AppSurfaces.card(context),
                        foreground: scheme.primary,
                        numeric: false,
                        fontSize: 11,
                      ),
                    AppBadge(
                      text: '票券',
                      background: accent.withValues(alpha: 0.14),
                      foreground: accent,
                      numeric: false,
                      fontSize: 11,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildKaleidxKeyCard(
    BuildContext context, {
    required int keyId,
    required String rawName,
    String? extraBadge,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final keyInfo = AwmcCabinetData.resolveKaleidxScopeKey(keyId);
    final accent =
        keyInfo != null ? Color(keyInfo.accentArgb) : scheme.primary;
    final fallbackRaw = rawName.trim();
    final displayName = fallbackRaw.isNotEmpty
        ? fallbackRaw
        : (keyInfo?.name ?? '万花筒钥匙 #$keyId');
    final subtitle = keyInfo?.subtitle ?? 'KALEIDXSCOPE 钥匙道具';
    final assetPath = keyInfo?.assetPath;

    return _buildItemShell(
      context,
      onTap: _busy || keyInfo == null
          ? null
          : () {
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) => KaleidXScopeGatePage(
                    color: keyInfo.gateColor,
                    title: keyInfo.gateTitle,
                  ),
                ),
              );
            },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: SizedBox(
              width: 60,
              height: 60,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (assetPath != null)
                    Image.asset(assetPath, fit: BoxFit.cover)
                  else
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            accent.withValues(alpha: 0.30),
                            const Color(0xFF1A1624),
                          ],
                        ),
                      ),
                      child: Icon(Icons.vpn_key_rounded,
                          size: 26, color: accent),
                    ),
                  Positioned(
                    right: 4,
                    bottom: 4,
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      alignment: Alignment.center,
                      child: Icon(Icons.vpn_key_rounded,
                          size: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '#$keyId',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (extraBadge != null && extraBadge.isNotEmpty)
                      AppBadge(
                        text: extraBadge,
                        background: AppSurfaces.card(context),
                        foreground: scheme.primary,
                        numeric: false,
                        fontSize: 11,
                      ),
                    AppBadge(
                      text: '万花筒钥匙',
                      background: accent.withValues(alpha: 0.14),
                      foreground: accent,
                      numeric: false,
                      fontSize: 11,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (keyInfo != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: scheme.onSurfaceVariant),
          ],
        ],
      ),
    );
  }

  Widget _buildGenericPresentCard(BuildContext context, AwmcOwnedItem item) {
    final scheme = Theme.of(context).colorScheme;
    final rawName = item.name.trim();
    final displayName = rawName.isNotEmpty ? rawName : '机台配布礼物';
    return _buildItemShell(
      context,
      onTap: _busy || item.slug == null ? null : () => _itemDetails(item),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  scheme.primary.withValues(alpha: 0.22),
                  scheme.primary.withValues(alpha: 0.08),
                ],
              ),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            alignment: Alignment.center,
            child: Icon(Icons.card_giftcard_rounded,
                size: 26, color: scheme.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '#${item.id}',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    AppBadge(
                      text: '礼物',
                      background: AppSurfaces.card(context),
                      foreground: scheme.primary,
                      numeric: false,
                      fontSize: 11,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (item.slug != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: scheme.onSurfaceVariant),
          ],
        ],
      ),
    );
  }

  Widget _buildOtherItemCard(BuildContext context, AwmcOwnedItem item) {
    final scheme = Theme.of(context).colorScheme;
    final rawName = item.name.trim();
    final kindLabel = item.kind.isEmpty ? '道具' : item.kind;
    final displayName =
        rawName.isNotEmpty ? rawName : '$kindLabel #${item.id}';
    return _buildItemShell(
      context,
      onTap: _busy || item.slug == null ? null : () => _itemDetails(item),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppSurfaces.card(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.inventory_2_outlined,
              size: 20,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  style: TextStyle(
                    fontSize: 14.5,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '#${item.id}',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.kind.isNotEmpty)
                      AppBadge(
                        text: item.kind,
                        background: AppSurfaces.card(context),
                        foreground: scheme.onSurfaceVariant,
                        numeric: false,
                        fontSize: 11,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (item.slug != null) ...[
            const SizedBox(width: 6),
            Icon(Icons.chevron_right_rounded,
                size: 18, color: scheme.onSurfaceVariant),
          ],
        ],
      ),
    );
  }

  Widget _buildItemShell(
    BuildContext context, {
    required VoidCallback? onTap,
    required Widget child,
  }) {
    return Material(
      color: AppSurfaces.inset(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      ),
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: child,
        ),
      ),
    );
  }

  Widget _buildTrophyColorChip(BuildContext context, String color) {
    final scheme = Theme.of(context).colorScheme;
    final isRainbow = color == 'Rainbow';
    final bg = switch (color) {
      'Bronze' => const Color(0xFFCD7F32),
      'Silver' => const Color(0xFFC0C0C0),
      'Gold' => const Color(0xFFFFD700),
      'Rainbow' => const Color(0xFF9400D3),
      _ => Colors.white,
    };
    final fg = switch (color) {
      'Bronze' || 'Silver' || 'Gold' || 'Rainbow' => Colors.white,
      _ => Colors.grey,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: isRainbow ? null : bg,
        gradient: isRainbow ? _rainbowGradient : null,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Text(
        color,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// AWMC 道具详情弹窗：先立即打开，再在内部异步拉取道具标题与描述。
class _AwmcItemDetailDialog extends StatefulWidget {
  final String slug;
  final String fallbackTitle;
  final ({String title, String description})? cachedInfo;
  final ValueChanged<({String title, String description})> onLoaded;

  const _AwmcItemDetailDialog({
    required this.slug,
    required this.fallbackTitle,
    this.cachedInfo,
    required this.onLoaded,
  });

  @override
  State<_AwmcItemDetailDialog> createState() => _AwmcItemDetailDialogState();
}

class _AwmcItemDetailDialogState extends State<_AwmcItemDetailDialog> {
  late bool _loading = widget.cachedInfo == null;
  late ({String title, String description})? _info = widget.cachedInfo;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (_loading) {
      _loadItem(fromInit: true);
    }
  }

  Future<void> _loadItem({bool fromInit = false}) async {
    if (!fromInit) {
      setState(() {
        _loading = true;
        _failed = false;
      });
    }
    try {
      final fetched = await AwmcCabinetData.item(widget.slug);
      if (!mounted) return;
      if (fetched == null) {
        setState(() {
          _loading = false;
          _failed = true;
        });
        return;
      }
      final record = (title: fetched.title, description: fetched.description);
      widget.onLoaded(record);
      setState(() {
        _info = record;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final titleText = (_info != null && _info!.title.isNotEmpty)
        ? _info!.title
        : widget.fallbackTitle;

    return AppAlertDialog(
      icon: appDialogIconTile(
        Icons.inventory_2_outlined,
        scheme.primary,
      ),
      title: Text(titleText),
      content: _loading
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ExpressiveLoadingIndicator.contained(size: 40),
                  const SizedBox(height: 12),
                  Text(
                    l10n.flowLoading2,
                    style: TextStyle(
                      fontSize: 13,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            )
          : _failed || _info == null
              ? Text(
                  l10n.awmcChartUnavailable,
                  style: TextStyle(color: scheme.error),
                )
              : SingleChildScrollView(
                  child: Text(_info!.description.isEmpty
                      ? l10n.flowNoData
                      : _info!.description),
                ),
      actions: [
        if (_failed)
          TextButton(
            onPressed: _loadItem,
            child: Text(l10n.flowRetry),
          ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.flowConfirm),
        ),
      ],
    );
  }
}
