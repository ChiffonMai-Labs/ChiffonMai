import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../entity/DivingFish/Song.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../entity/LuoXue/Collection.dart';
import '../../manager/LuoXue/CollectionsManager.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/Collection/CollectionSearchService.dart';
import '../../service/Collection/PreviewChart.dart';
import '../../service/Collection/SubMonitorFontService.dart';
import '../../service/Collection/SubMonitorPresetStore.dart';
import '../../service/Library/SongSearchService.dart';
import '../../service/System/BackgroundExportService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/ExportQualitySelector.dart';
import '../../utils/PosterExportUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppSwitch.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/LxnsAssetImage.dart';
import '../../widgets/NoRipple.dart';
import '../../widgets/SettingsGroupUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/SubMonitorPreviewCanvas.dart';
import 'ScoreResultPreviewPage.dart';
import 'TrackStartPreviewPage.dart';

class SubMonitorPreviewPage extends StatefulWidget {
  const SubMonitorPreviewPage({super.key});

  @override
  State<SubMonitorPreviewPage> createState() => _SubMonitorPreviewPageState();
}

class _SubMonitorPreviewPageState extends State<SubMonitorPreviewPage> {
  static const List<String> _tabLabels = [
    '背景',
    '姓名框',
    '头像',
    '名片',
    '伙伴',
    '乐曲',
  ];

  static const List<String> _utageKanjiPresets = [
    '協',
    '光',
    '狂',
    '蔵',
    '宴',
    '覚',
    '傾',
    '逆',
    '蛸',
  ];

  static const int _maxUndoSteps = 30;

  PageController? _pageController;
  final CollectionSearchService _collectionSearch = CollectionSearchService();

  int _tabIndex = 0;
  SubMonitorConfig _config = const SubMonitorConfig();
  final List<SubMonitorConfig> _undoStack = [];
  DateTime? _lastCoalescedUndoAt;
  SubMonitorConfig? _compareBaseline;
  String? _comparePresetId;
  bool _holdingCompare = false;
  bool _showOcclusionGuide = false;
  bool _loadingDraft = true;
  bool _onlyOwned = false;
  bool _sortDescending = false;
  bool _travelParamsExpanded = false;
  int _activeTravelSlot = 0;

  List<SubMonitorPreset> _presets = const [];
  AwmcOwnedCollectionSnapshot? _ownedSnapshot;

  // Collection search results & request guards per type
  final Map<String, List<Collection>> _searchResults = {};
  final Set<String> _loadingTypes = {};
  final Map<String, int> _collectionRequestGen = {};
  final Map<String, int> _collectionResultRev = {};
  final Map<String, Timer?> _collectionTimers = {};

  // Song search state (powered by SongSearchService)
  List<Song> _songResults = const [];
  bool _loadingSongs = false;
  int _songRequestGen = 0;
  int _selectionGen = 0;
  int _songResultRev = 0;
  Timer? _songSearchTimer;

  // Entrance animations for search result lists/grids
  final ListEntrance _frameEntrance = ListEntrance();
  final ListEntrance _plateEntrance = ListEntrance();
  final ListEntrance _iconEntrance = ListEntrance();
  final ListEntrance _trophyEntrance = ListEntrance();
  final ListEntrance _buddyEntrance = ListEntrance();
  final ListEntrance _songEntrance = ListEntrance();

  // Search queries & persistent controllers
  String _frameQuery = '';
  String _plateQuery = '';
  String _iconQuery = '';
  String _trophyQuery = '';
  String _buddyQuery = '';
  String _songQuery = '';

  final TextEditingController _frameSearchCtrl = TextEditingController();
  final TextEditingController _plateSearchCtrl = TextEditingController();
  final TextEditingController _iconSearchCtrl = TextEditingController();
  final TextEditingController _trophySearchCtrl = TextEditingController();
  final TextEditingController _buddySearchCtrl = TextEditingController();
  final TextEditingController _songSearchCtrl = TextEditingController();

  // Text controllers initialized after draft load so saved values are never overwritten
  TextEditingController? _nameCtrl;
  TextEditingController? _ratingCtrl;
  TextEditingController? _trophyCtrl;
  TextEditingController? _circleCtrl;
  TextEditingController? _versionCtrl;
  TextEditingController? _songTitleCtrl;
  TextEditingController? _levelCtrl;
  TextEditingController? _achCtrl;
  TextEditingController? _maxSyncCtrl;
  TextEditingController? _utageKanjiCtrl;

  Timer? _saveDebounce;

  @override
  void initState() {
    super.initState();
    SubMonitorFontService.instance.addListener(_onFontStateChanged);
    unawaited(SubMonitorAssetCache.instance.warmCommonChrome());
    unawaited(_initAll());
  }

  @override
  void dispose() {
    SubMonitorFontService.instance.removeListener(_onFontStateChanged);
    _saveDebounce?.cancel();
    for (final timer in _collectionTimers.values) {
      timer?.cancel();
    }
    _songSearchTimer?.cancel();
    unawaited(SubMonitorPresetStore.instance.saveDraft(_config));
    unawaited(SubMonitorPresetStore.instance.saveUiState(_currentUiState()));
    _pageController?.dispose();
    _frameSearchCtrl.dispose();
    _plateSearchCtrl.dispose();
    _iconSearchCtrl.dispose();
    _trophySearchCtrl.dispose();
    _buddySearchCtrl.dispose();
    _songSearchCtrl.dispose();
    _nameCtrl?.dispose();
    _ratingCtrl?.dispose();
    _trophyCtrl?.dispose();
    _circleCtrl?.dispose();
    _versionCtrl?.dispose();
    _songTitleCtrl?.dispose();
    _levelCtrl?.dispose();
    _achCtrl?.dispose();
    _maxSyncCtrl?.dispose();
    _utageKanjiCtrl?.dispose();
    super.dispose();
  }

  SubMonitorUiState _currentUiState() => SubMonitorUiState(
        tabIndex: _tabIndex,
        activeTravelSlot: _activeTravelSlot,
        showOcclusionGuide: _showOcclusionGuide,
        onlyOwned: _onlyOwned,
        sortDescending: _sortDescending,
        comparePresetId: _comparePresetId,
      );

  void _saveUiStateNow() {
    unawaited(SubMonitorPresetStore.instance.saveUiState(_currentUiState()));
  }

  void _onFontStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initAll() async {
    final store = SubMonitorPresetStore.instance;
    final draft = await store.loadDraft();
    final uiState = await store.loadUiState();
    final presets = await store.loadPresets();
    final owned = await AwmcCabinetData.loadOwnedCollectionSnapshot();
    final fontLoaded =
        await SubMonitorFontService.instance.loadCachedIfPresent();
    final prompted = await SubMonitorFontService.instance.hasPrompted();
    if (!mounted) return;

    _pageController?.dispose();
    _pageController = PageController(initialPage: uiState.tabIndex);

    _nameCtrl = TextEditingController(text: draft.playerName);
    _ratingCtrl = TextEditingController(text: draft.rating.toString());
    _trophyCtrl = TextEditingController(text: draft.trophyText);
    _circleCtrl = TextEditingController(text: draft.circleName);
    _versionCtrl = TextEditingController(text: draft.versionLabel);
    _songTitleCtrl = TextEditingController(text: draft.music.songTitle);
    _levelCtrl = TextEditingController(text: draft.music.levelLabel);
    _achCtrl = TextEditingController(
      text: draft.music.achievement.toStringAsFixed(4),
    );
    _maxSyncCtrl = TextEditingController(text: draft.music.maxSync.toString());
    _utageKanjiCtrl = TextEditingController(text: draft.music.utageKanji);

    SubMonitorPreset? baselinePreset;
    if (uiState.comparePresetId != null) {
      for (final p in presets) {
        if (p.id == uiState.comparePresetId) {
          baselinePreset = p;
          break;
        }
      }
    }
    baselinePreset ??= presets.isNotEmpty ? presets.first : null;

    setState(() {
      _config = draft;
      _presets = presets;
      _ownedSnapshot = owned;
      _tabIndex = uiState.tabIndex;
      _activeTravelSlot = uiState.activeTravelSlot;
      _showOcclusionGuide = uiState.showOcclusionGuide;
      _onlyOwned = uiState.onlyOwned;
      _sortDescending = uiState.sortDescending;
      _comparePresetId = baselinePreset?.id;
      _compareBaseline = baselinePreset?.config;
      _loadingDraft = false;
    });

    unawaited(_searchCollectionType('frames', _frameQuery));
    unawaited(_searchCollectionType('plates', _plateQuery));
    unawaited(_searchCollectionType('icons', _iconQuery));
    _onTabActivated(_tabIndex);

    if (!fontLoaded && !prompted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) unawaited(_promptDownloadFont());
      });
    }
  }

  Future<void> _promptDownloadFont() async {
    final svc = SubMonitorFontService.instance;
    if (svc.isLoaded || svc.isDownloading) return;
    await svc.markPrompted();
    if (!mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        icon: appDialogIconTile(
          Icons.font_download_outlined,
          Theme.of(ctx).colorScheme.primary,
        ),
        title: const Text('下载机台官方字体？'),
        content: const Text(
          '预览画布可使用服务器托管的舞萌 DX 机台双字体「FOT-NewRodin Pro EB」+「SEGA_MaruGothicDB」（约 7.5 MB），仅在首次确认时下载并本地缓存；暂不下载将自动回退应用内置字体。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('暂不下载'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('下载字体'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      unawaited(_triggerFontDownload());
    }
  }

  Future<void> _triggerFontDownload() async {
    final ok = await SubMonitorFontService.instance.downloadAndLoad();
    if (!mounted) return;
    if (ok) {
      AppToast.show('机台双字体下载并启用成功', tone: AppToastTone.success);
    } else if (SubMonitorFontService.instance.isPartiallyLoaded) {
      AppToast.show('部分机台字体已启用，未成功部分已自动回退', tone: AppToastTone.warning);
    } else {
      AppToast.show('机台字体下载失败，已继续使用应用字体', tone: AppToastTone.warning);
    }
  }

  void _selectTab(int index) {
    if (index == _tabIndex) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _tabIndex = index);
    _pageController?.animateToPage(
      index,
      duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
      curve: AppDesignTokens.emphasizedCurve,
    );
    _onTabActivated(index);
    _saveUiStateNow();
  }

  void _onTabActivated(int index) {
    switch (index) {
      case 0:
        if (!_searchResults.containsKey('frames')) {
          unawaited(_searchCollectionType('frames', _frameQuery));
        }
        break;
      case 1:
        if (!_searchResults.containsKey('plates')) {
          unawaited(_searchCollectionType('plates', _plateQuery));
        }
        break;
      case 2:
        if (!_searchResults.containsKey('icons')) {
          unawaited(_searchCollectionType('icons', _iconQuery));
        }
        break;
      case 3:
        if (!_searchResults.containsKey('trophies')) {
          unawaited(_searchCollectionType('trophies', _trophyQuery));
        }
        break;
      case 4:
        if (!_searchResults.containsKey('travelBuddies')) {
          unawaited(_searchCollectionType('travelBuddies', _buddyQuery));
        }
        if (_config.mode != SubMonitorDisplayMode.travel) {
          _updateConfig(_config.copyWith(mode: SubMonitorDisplayMode.travel));
        }
        break;
      case 5:
        if (_songResults.isEmpty && !_loadingSongs) {
          unawaited(_searchSongs(_songQuery));
        }
        if (_config.mode != SubMonitorDisplayMode.music) {
          _updateConfig(_config.copyWith(mode: SubMonitorDisplayMode.music));
        }
        break;
    }
  }

  void _scheduleCollectionSearch(String type, String query) {
    _collectionTimers[type]?.cancel();
    _collectionTimers[type] = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_searchCollectionType(type, query)),
    );
  }

  Future<void> _searchCollectionType(
    String type,
    String query, {
    bool forceRefresh = false,
  }) async {
    final req = (_collectionRequestGen[type] ?? 0) + 1;
    _collectionRequestGen[type] = req;
    if (mounted) {
      setState(() => _loadingTypes.add(type));
    }
    try {
      if (forceRefresh) {
        await CollectionsManager().fetchCatalog(type, forceNetwork: true);
      }
      final results = await _collectionSearch.searchCollections(query, type);
      if (!mounted || _collectionRequestGen[type] != req) return;
      setState(() {
        _searchResults[type] = results;
        _collectionResultRev[type] = (_collectionResultRev[type] ?? 0) + 1;
      });
    } catch (e) {
      debugPrint('搜索收藏品 $type 失败: $e');
    } finally {
      if (mounted && _collectionRequestGen[type] == req) {
        setState(() => _loadingTypes.remove(type));
      }
    }
  }

  void _scheduleSongSearch(String query) {
    _songSearchTimer?.cancel();
    _songSearchTimer = Timer(
      const Duration(milliseconds: 250),
      () => unawaited(_searchSongs(query)),
    );
  }

  Future<void> _searchSongs(String query) async {
    final req = ++_songRequestGen;
    if (mounted) {
      setState(() => _loadingSongs = true);
    }
    try {
      final q = query.trim();
      final List<Song> results = q.isEmpty
          ? (await SongSearchService.loadAllSongs()) ?? const []
          : await SongSearchService.searchSongs(q);
      if (!mounted || req != _songRequestGen) return;
      setState(() {
        _songResults = results;
        _songResultRev++;
      });
    } catch (e) {
      debugPrint('搜索歌曲失败: $e');
    } finally {
      if (mounted && req == _songRequestGen) {
        setState(() => _loadingSongs = false);
      }
    }
  }

  List<Collection> _visibleCollectionItems(String type) {
    final raw = _searchResults[type] ?? const <Collection>[];
    final owned = _ownedSnapshot;
    final filterOwned = _onlyOwned && owned != null && owned.supportsType(type);
    final filtered = filterOwned
        ? raw.where((c) => owned.contains(type, c.id)).toList()
        : raw.toList();
    filtered.sort(
      (a, b) => _sortDescending ? b.id.compareTo(a.id) : a.id.compareTo(b.id),
    );
    return filtered;
  }

  void _updateConfig(
    SubMonitorConfig next, {
    bool syncControllers = false,
    bool recordUndo = true,
    bool coalesce = false,
  }) {
    // 手动编辑、撤销和恢复预设后，旧选曲请求都不得再写回。
    _selectionGen++;
    if (next == _config) return;
    if (recordUndo) {
      final now = DateTime.now();
      final shouldCoalesce = coalesce &&
          _lastCoalescedUndoAt != null &&
          now.difference(_lastCoalescedUndoAt!) <
              const Duration(milliseconds: 650);
      if (!shouldCoalesce) {
        _undoStack.add(_config);
        if (_undoStack.length > _maxUndoSteps) {
          _undoStack.removeAt(0);
        }
      }
      _lastCoalescedUndoAt = coalesce ? now : null;
    } else {
      _lastCoalescedUndoAt = null;
    }

    if (syncControllers) {
      _syncController(_nameCtrl, next.playerName);
      _syncController(_ratingCtrl, next.rating.toString());
      _syncController(_trophyCtrl, next.trophyText);
      _syncController(_circleCtrl, next.circleName);
      _syncController(_versionCtrl, next.versionLabel);
      _syncController(_songTitleCtrl, next.music.songTitle);
      _syncController(_levelCtrl, next.music.levelLabel);
      _syncController(_achCtrl, next.music.achievement.toStringAsFixed(4));
      _syncController(_maxSyncCtrl, next.music.maxSync.toString());
      _syncController(_utageKanjiCtrl, next.music.utageKanji);
    }
    setState(() => _config = next);
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(SubMonitorPresetStore.instance.saveDraft(_config));
    });
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final previous = _undoStack.removeLast();
    _updateConfig(previous, syncControllers: true, recordUndo: false);
  }

  void _syncController(TextEditingController? ctrl, String value) {
    if (ctrl != null && ctrl.text != value) {
      ctrl.text = value;
    }
  }

  Future<void> _importFromAccount() async {
    final next = await SubMonitorPresetStore.instance.importFromCurrentAccount(
      _config,
    );
    if (!mounted) return;
    _compareBaseline ??= _config;
    _updateConfig(next, syncControllers: true);
    AppToast.show('已导入当前账号的名片、装扮与伙伴配置', tone: AppToastTone.success);
  }

  Future<void> _exportWithQualitySheet() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final snapConfig = _config;
    final snapFont = SubMonitorFontService.instance.effectiveFontFamily;
    final snapMaruFont = SubMonitorFontService.instance.effectiveMaruFontFamily;
    await SubMonitorAssetCache.instance.preloadAll(snapConfig);
    if (!mounted) return;

    final quality = await ExportQualitySelector.show(
      context,
      estimatedPngSize: 1450 * 1024,
      showThemePicker: false,
      exportingLabel: '副屏搭配预览',
      previewBuilder: (_, __) => SizedBox(
        width: SubMonitorPreviewCanvas.canvasWidth,
        height: SubMonitorPreviewCanvas.canvasHeight,
        child: SubMonitorPreviewCanvas(
          config: snapConfig,
          fontFamily: snapFont,
          maruFontFamily: snapMaruFont,
        ),
      ),
    );
    if (quality == null || !mounted) return;

    final sid = snapConfig.music.songId;
    BackgroundExport.run(
      label: '副屏搭配预览',
      task: (exportContext) async {
        await SubMonitorAssetCache.instance.preloadAll(snapConfig);
        if (!exportContext.mounted) return null;
        return PosterExportUtil.captureAndSave(
          exportContext,
          width: SubMonitorPreviewCanvas.canvasWidth,
          filePrefix: 'submonitor_${snapConfig.mode.code}',
          subDir: '副屏搭配',
          songIds: sid != null && sid.isNotEmpty ? [sid] : const [],
          jpegQuality: quality.jpegQuality,
          logTag: 'SubMonitorPreviewPage',
          builder: (_) => SizedBox(
            width: SubMonitorPreviewCanvas.canvasWidth,
            height: SubMonitorPreviewCanvas.canvasHeight,
            child: SubMonitorPreviewCanvas(
              config: snapConfig,
              fontFamily: snapFont,
              maruFontFamily: snapMaruFont,
            ),
          ),
        );
      },
    );
  }

  Future<void> _openFullscreen() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final fontFamily = SubMonitorFontService.instance.effectiveFontFamily;
    final maruFontFamily =
        SubMonitorFontService.instance.effectiveMaruFontFamily;
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            SizedBox.expand(
              child: InteractiveViewer(
                minScale: 0.6,
                maxScale: 6.0,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                child: SizedBox(
                  width: MediaQuery.sizeOf(ctx).width,
                  height: MediaQuery.sizeOf(ctx).height,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SubMonitorPreviewCanvas(
                        config: _config,
                        showOcclusionGuide: _showOcclusionGuide,
                        fontFamily: fontFamily,
                        maruFontFamily: maruFontFamily,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: MediaQuery.of(ctx).padding.top + 12,
              right: 16,
              child: IconButton.filledTonal(
                onPressed: () => Navigator.of(ctx).pop(),
                icon: const Icon(Icons.close),
                tooltip: '关闭全屏预览',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPresetsSheet() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final cs = Theme.of(ctx).colorScheme;
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      '搭配预设方案',
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const Spacer(),
                    FilledButton.icon(
                      onPressed: () async {
                        final name = await _promptPresetName();
                        if (name == null || name.trim().isEmpty || !mounted) {
                          return;
                        }
                        final preset = SubMonitorPreset(
                          id: DateTime.now().microsecondsSinceEpoch.toString(),
                          name: name.trim(),
                          updatedAtMs: DateTime.now().millisecondsSinceEpoch,
                          config: _config,
                        );
                        await SubMonitorPresetStore.instance.savePreset(preset);
                        final updated =
                            await SubMonitorPresetStore.instance.loadPresets();
                        if (!mounted) return;
                        setState(() {
                          _presets = updated;
                          if (_compareBaseline == null) {
                            _compareBaseline = preset.config;
                            _comparePresetId = preset.id;
                          }
                        });
                        _saveUiStateNow();
                        if (ctx.mounted) {
                          setSheetState(() {});
                        }
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('保存当前搭配'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_presets.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        '暂无保存的预设。点击右上角「保存当前搭配」即可收藏方案或用于长按对比。',
                        textAlign: TextAlign.center,
                        style: Theme.of(ctx).textTheme.bodyMedium?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                      ),
                    ),
                  )
                else
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 360),
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _presets.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: AppSurfaces.hairline(ctx),
                      ),
                      itemBuilder: (_, idx) {
                        final p = _presets[idx];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 4,
                          ),
                          title: Text(p.name),
                          subtitle: Text(
                            '${_modeLabel(p.config.mode)} · 背景#${p.config.frameId} · 姓名框#${p.config.plateId}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _comparePresetId = p.id;
                                    _compareBaseline = p.config;
                                  });
                                  _saveUiStateNow();
                                  Navigator.of(ctx).pop();
                                  AppToast.show('已设为长按对比基准：${p.name}');
                                },
                                child: const Text('设为对比'),
                              ),
                              IconButton(
                                tooltip: '删除预设',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  await SubMonitorPresetStore.instance
                                      .deletePreset(p.id);
                                  final updated = await SubMonitorPresetStore
                                      .instance
                                      .loadPresets();
                                  if (!mounted) return;
                                  setState(() {
                                    _presets = updated;
                                    if (_comparePresetId == p.id) {
                                      final fallback = updated.isNotEmpty
                                          ? updated.first
                                          : null;
                                      _comparePresetId = fallback?.id;
                                      _compareBaseline = fallback?.config;
                                    }
                                  });
                                  _saveUiStateNow();
                                  if (ctx.mounted) {
                                    setSheetState(() {});
                                  }
                                },
                              ),
                            ],
                          ),
                          onTap: () {
                            _updateConfig(p.config, syncControllers: true);
                            Navigator.of(ctx).pop();
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<String?> _promptPresetName() {
    return showDialog<String>(
      context: context,
      builder: (_) => const _PresetNameDialog(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fontSvc = SubMonitorFontService.instance;
    final shownConfig = (_holdingCompare && _compareBaseline != null)
        ? _compareBaseline!
        : _config;

    return BackgroundPageScaffold(
      title: '副屏搭配预览',
      actionsEndInset: 4,
      resizeToAvoidBottomInset: false,
      actions: [
        IconButton(
          tooltip: _undoStack.isEmpty
              ? '暂无可撤销操作'
              : '撤销（可退 ${_undoStack.length} 步）',
          onPressed: _undoStack.isEmpty ? null : _undo,
          icon: const Icon(Icons.undo_rounded, size: 21),
        ),
        IconButton(
          tooltip: '搭配预设',
          onPressed: _openPresetsSheet,
          icon: const Icon(Icons.bookmarks_outlined, size: 21),
        ),
        IconButton(
          tooltip: '导出图片',
          onPressed: _exportWithQualitySheet,
          icon: const Icon(Icons.save_alt_rounded, size: 21),
        ),
      ],
      child: _loadingDraft
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    6,
                    AppDesignTokens.gutter,
                    14,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GestureDetector(
                        onLongPressStart: _compareBaseline == null
                            ? null
                            : (_) => setState(() => _holdingCompare = true),
                        onLongPressEnd: _compareBaseline == null
                            ? null
                            : (_) => setState(() => _holdingCompare = false),
                        onLongPressCancel: _compareBaseline == null
                            ? null
                            : () => setState(() => _holdingCompare = false),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium,
                            ),
                            border: Border.all(
                              color: cs.outlineVariant,
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.12),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Stack(
                            children: [
                              SubMonitorPreviewCanvas(
                                config: shownConfig,
                                showOcclusionGuide: _showOcclusionGuide,
                                fontFamily: fontSvc.effectiveFontFamily,
                                maruFontFamily: fontSvc.effectiveMaruFontFamily,
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium - 1,
                                ),
                              ),
                              if (_holdingCompare)
                                Positioned(
                                  left: 10,
                                  bottom: 10,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusSmall,
                                      ),
                                    ),
                                    child: const Text(
                                      '正在对比基准方案',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      NoRipple(
                        child: SegmentedTabs(
                          height: 42,
                          items: const [
                            SegmentedTabItem('纯享'),
                            SegmentedTabItem('旅行伙伴'),
                            SegmentedTabItem('乐曲达成率'),
                          ],
                          selectedIndex: _config.mode.index,
                          onChanged: (idx) {
                            final mode = SubMonitorDisplayMode.values[idx];
                            if (_config.mode != mode) {
                              _updateConfig(_config.copyWith(mode: mode));
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      // 第二层：轻量图标+短标签工具带，区分开关态与操作/跳转态。
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _buildCanvasToolChip(
                              context,
                              icon: Icons.grid_on_rounded,
                              label: '参考线',
                              isToggle: true,
                              selected: _showOcclusionGuide,
                              onTap: () {
                                setState(
                                  () => _showOcclusionGuide =
                                      !_showOcclusionGuide,
                                );
                                _saveUiStateNow();
                              },
                            ),
                            if (_ownedSnapshot != null) ...[
                              const SizedBox(width: 5),
                              _buildCanvasToolChip(
                                context,
                                icon: Icons.check_circle_outline_rounded,
                                label: '仅已持有',
                                isToggle: true,
                                selected: _onlyOwned,
                                onTap: () {
                                  setState(() => _onlyOwned = !_onlyOwned);
                                  _saveUiStateNow();
                                },
                              ),
                            ],
                            Container(
                              width: 1,
                              height: 22,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              color: AppSurfaces.hairline(context),
                            ),
                            _buildCanvasToolChip(
                              context,
                              icon: Icons.open_in_full_rounded,
                              label: '全屏',
                              onTap: _openFullscreen,
                            ),
                            const SizedBox(width: 5),
                            _buildCanvasToolChip(
                              context,
                              icon: Icons.smart_display_outlined,
                              label: '开场',
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => TrackStartPreviewPage(
                                      initialSongId: _config.music.songId,
                                      initialDifficulty:
                                          _config.music.difficulty,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 5),
                            _buildCanvasToolChip(
                              context,
                              icon: Icons.screenshot_monitor_outlined,
                              label: context.l10n.scoreResultShortLabel,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ScoreResultPreviewPage(
                                      initialSongId: _config.music.songId,
                                      initialDifficulty:
                                          _config.music.difficulty,
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 5),
                            _buildCanvasToolChip(
                              context,
                              icon: Icons.person_outline_rounded,
                              label: '导入',
                              onTap: _importFromAccount,
                            ),
                            const SizedBox(width: 5),
                            _buildCanvasToolChip(
                              context,
                              icon: fontSvc.isLoaded
                                  ? Icons.check_rounded
                                  : Icons.text_fields_rounded,
                              label: _fontShortLabel(fontSvc),
                              accent: fontSvc.isLoaded,
                              onTap: fontSvc.isDownloading
                                  ? null
                                  : fontSvc.isLoaded
                                      ? () => AppToast.show(
                                            '已启用 FOT-NewRodin Pro EB 与 SEGA_MaruGothicDB 机台字体',
                                            tone: AppToastTone.success,
                                          )
                                      : _triggerFontDownload,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppDesignTokens.radiusCard),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Container(
                          color: AppSurfaces.card(context),
                          padding: const EdgeInsets.only(top: 4),
                          child: NoRipple(
                            child: UnderlineTabs(
                              labels: _tabLabels,
                              selectedIndex: _tabIndex,
                              onChanged: _selectTab,
                            ),
                          ),
                        ),
                        Container(
                          height: 0.75,
                          color: AppSurfaces.hairline(context),
                        ),
                        Expanded(
                          child: PageView(
                            controller: _pageController,
                            onPageChanged: (idx) {
                              if (idx == _tabIndex) return;
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() => _tabIndex = idx);
                              _onTabActivated(idx);
                              _saveUiStateNow();
                            },
                            children: [
                              _buildFramesTab(context),
                              _buildPlatesTab(context),
                              _buildIconsTab(context),
                              _buildIdentityTab(context),
                              _buildTravelTab(context),
                              _buildMusicTab(context),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  String _fontShortLabel(SubMonitorFontService svc) {
    if (svc.isLoaded) return '字体';
    if (svc.isDownloading) {
      final pct = svc.downloadProgress;
      return pct == null ? '下载中' : '${(pct * 100).round()}%';
    }
    return '字体';
  }

  /// 画布下方轻量工具带：区分开关态（主色浅底+描边）与操作/跳转态（柔和凹槽）。
  Widget _buildCanvasToolChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    VoidCallback? onTap,
    bool isToggle = false,
    bool selected = false,
    bool accent = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    final active = (isToggle && selected) || accent;
    final bgColor = active
        ? cs.primary.withValues(alpha: 0.12)
        : (isToggle ? Colors.transparent : AppSurfaces.inset(context));
    final borderColor = active
        ? cs.primary.withValues(alpha: 0.35)
        : (isToggle ? cs.outlineVariant.withValues(alpha: 0.7) : Colors.transparent);
    final fgColor = active
        ? cs.primary
        : (isToggle ? cs.onSurfaceVariant : cs.onSurface);
    return PressScale(
      scale: 0.95,
      child: Material(
        color: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: borderColor, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fgColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFramesTab(BuildContext context) {
    final items = _visibleCollectionItems('frames');
    final loading = _loadingTypes.contains('frames');
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _frameSearchCtrl,
                      textAlignVertical: TextAlignVertical.center,
                      decoration: _searchInputDecoration(
                        context,
                        hintText: '搜索背景名称、描述或 #ID…',
                        query: _frameQuery,
                        onClear: () {
                          _frameSearchCtrl.clear();
                          setState(() => _frameQuery = '');
                          _scheduleCollectionSearch('frames', '');
                        },
                      ),
                      onChanged: (v) {
                        setState(() => _frameQuery = v);
                        _scheduleCollectionSearch('frames', v);
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  FilterPill(
                    label: _sortDescending ? 'ID↓' : 'ID↑',
                    selected: _sortDescending,
                    onTap: () {
                      setState(() => _sortDescending = !_sortDescending);
                      _saveUiStateNow();
                    },
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final bg in SubMonitorDefaultBg.values
                        .where((bg) => bg != SubMonitorDefaultBg.sub01)) ...[
                      FilterPill(
                        label: _defaultBgLabel(bg),
                        selected:
                            _config.frameId == 0 && _config.defaultBg == bg,
                        onTap: () => _updateConfig(
                          _config.copyWith(frameId: 0, defaultBg: bg),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        _searchRefreshProgressBar(context, loading && items.isNotEmpty),
        Container(height: 1, color: AppSurfaces.hairline(context)),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 220),
            ),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: loading && items.isEmpty
                ? const Center(
                    key: ValueKey('frames_loading'),
                    child: CircularProgressIndicator(),
                  )
                : items.isEmpty
                    ? KeyedSubtree(
                        key: ValueKey('frames_empty_$_frameQuery'),
                        child: _emptyCatalogHint('frames', _frameQuery),
                      )
                    : () {
                        final token =
                            'frames|$_frameQuery|$_onlyOwned|$_sortDescending|${_collectionResultRev['frames'] ?? 0}';
                        return GridView.builder(
                          key: ValueKey(token),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 1.95,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, idx) {
                            final item = items[idx];
                            final selected = _config.frameId == item.id;
                            return _frameEntrance.wrap(
                              token,
                              idx,
                              maxAnimatedIndex: 10,
                              PressScale(
                                scale: 0.97,
                                child: GestureDetector(
                                  onTap: () => _updateConfig(
                                    _config.copyWith(frameId: item.id),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusSmall,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? cs.primary
                                            : cs.outlineVariant,
                                        width: selected ? 2.2 : 1,
                                      ),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        LxnsAssetImage(
                                          url: lxnsFrameUrl(item.id),
                                          fit: BoxFit.cover,
                                        ),
                                        Align(
                                          alignment: Alignment.bottomCenter,
                                          child: Container(
                                            width: double.infinity,
                                            color: Colors.black
                                                .withValues(alpha: 0.58),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 4,
                                            ),
                                            child: Text(
                                              '${item.name} (#${item.id})',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }(),
          ),
        ),
      ],
    );
  }

  Widget _buildPlatesTab(BuildContext context) {
    final items = _visibleCollectionItems('plates');
    final loading = _loadingTypes.contains('plates');
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _plateSearchCtrl,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: _searchInputDecoration(
                    context,
                    hintText: '搜索姓名框名称、描述或 #ID…',
                    query: _plateQuery,
                    onClear: () {
                      _plateSearchCtrl.clear();
                      setState(() => _plateQuery = '');
                      _scheduleCollectionSearch('plates', '');
                    },
                  ),
                  onChanged: (v) {
                    setState(() => _plateQuery = v);
                    _scheduleCollectionSearch('plates', v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              _TransientCheckActionPill(
                label: '卸下',
                onTap: () => _updateConfig(_config.copyWith(plateId: 0)),
              ),
            ],
          ),
        ),
        _searchRefreshProgressBar(context, loading && items.isNotEmpty),
        Container(height: 1, color: AppSurfaces.hairline(context)),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 220),
            ),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: loading && items.isEmpty
                ? const Center(
                    key: ValueKey('plates_loading'),
                    child: CircularProgressIndicator(),
                  )
                : items.isEmpty
                    ? KeyedSubtree(
                        key: ValueKey('plates_empty_$_plateQuery'),
                        child: _emptyCatalogHint('plates', _plateQuery),
                      )
                    : () {
                        final token =
                            'plates|$_plateQuery|$_onlyOwned|$_sortDescending|${_collectionResultRev['plates'] ?? 0}';
                        return ListView.separated(
                          key: ValueKey(token),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                          itemCount: items.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            color: AppSurfaces.hairline(context),
                          ),
                          itemBuilder: (_, idx) {
                            final item = items[idx];
                            final selected = _config.plateId == item.id;
                            return _plateEntrance.wrap(
                              token,
                              idx,
                              maxAnimatedIndex: 10,
                              PressScale(
                                scale: 0.985,
                                child: InkWell(
                                  splashFactory: NoSplash.splashFactory,
                                  highlightColor: Colors.transparent,
                                  onTap: () => _updateConfig(
                                    _config.copyWith(plateId: item.id),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              AppDesignTokens.radiusSmall,
                                            ),
                                            border: Border.all(
                                              color: selected
                                                  ? cs.primary
                                                  : cs.outlineVariant,
                                              width: selected ? 2.2 : 1,
                                            ),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: AspectRatio(
                                            aspectRatio: 720 / 116,
                                            child: LxnsAssetImage(
                                              url: lxnsPlateUrl(item.id),
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.name,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      fontWeight: selected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      color: selected
                                                          ? cs.primary
                                                          : cs.onSurface,
                                                    ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '#${item.id}',
                                              style: AppTheme.number(
                                                fontSize: 12,
                                                color: cs.onSurfaceVariant,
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
                          },
                        );
                      }(),
          ),
        ),
      ],
    );
  }

  Widget _buildIconsTab(BuildContext context) {
    final items = _visibleCollectionItems('icons');
    final loading = _loadingTypes.contains('icons');
    final cs = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _iconSearchCtrl,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: _searchInputDecoration(
                    context,
                    hintText: '搜索头像名称、描述或 #ID…',
                    query: _iconQuery,
                    onClear: () {
                      _iconSearchCtrl.clear();
                      setState(() => _iconQuery = '');
                      _scheduleCollectionSearch('icons', '');
                    },
                  ),
                  onChanged: (v) {
                    setState(() => _iconQuery = v);
                    _scheduleCollectionSearch('icons', v);
                  },
                ),
              ),
              const SizedBox(width: 10),
              _TransientCheckActionPill(
                label: '卸下',
                onTap: () => _updateConfig(_config.copyWith(iconId: 0)),
              ),
            ],
          ),
        ),
        _searchRefreshProgressBar(context, loading && items.isNotEmpty),
        Container(height: 1, color: AppSurfaces.hairline(context)),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 220),
            ),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: loading && items.isEmpty
                ? const Center(
                    key: ValueKey('icons_loading'),
                    child: CircularProgressIndicator(),
                  )
                : items.isEmpty
                    ? KeyedSubtree(
                        key: ValueKey('icons_empty_$_iconQuery'),
                        child: _emptyCatalogHint('icons', _iconQuery),
                      )
                    : () {
                        final token =
                            'icons|$_iconQuery|$_onlyOwned|$_sortDescending|${_collectionResultRev['icons'] ?? 0}';
                        return GridView.builder(
                          key: ValueKey(token),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.80,
                          ),
                          itemCount: items.length,
                          itemBuilder: (_, idx) {
                            final item = items[idx];
                            final selected = _config.iconId == item.id;
                            return _iconEntrance.wrap(
                              token,
                              idx,
                              maxAnimatedIndex: 12,
                              PressScale(
                                scale: 0.96,
                                child: GestureDetector(
                                  onTap: () => _updateConfig(
                                    _config.copyWith(iconId: item.id),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? cs.primaryContainer
                                              .withValues(alpha: 0.35)
                                          : AppSurfaces.inset(context),
                                      borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusSmall,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? cs.primary
                                            : cs.outlineVariant,
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(6),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: LxnsAssetImage(
                                              url: lxnsIconUrl(item.id),
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          item.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }(),
          ),
        ),
      ],
    );
  }

  Widget _buildIdentityTab(BuildContext context) {
    final trophies = _visibleCollectionItems('trophies');
    final cs = Theme.of(context).colorScheme;
    final showTrophyResults = _trophyQuery.trim().isNotEmpty;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            14,
            AppDesignTokens.gutter,
            12,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SettingsGroup(
                  title: '玩家信息',
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: TextField(
                                  controller: _nameCtrl,
                                  decoration: _labeledInputDecoration(
                                    context,
                                    labelText: '玩家昵称（机台将转为全角）',
                                  ),
                                  onChanged: (v) => _updateConfig(
                                    _config.copyWith(playerName: v),
                                    coalesce: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: TextField(
                                  controller: _ratingCtrl,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(5),
                                  ],
                                  decoration: _labeledInputDecoration(
                                    context,
                                    labelText: 'Rating (0–99999)',
                                  ),
                                  onChanged: (v) {
                                    final parsed = int.tryParse(v.trim());
                                    if (parsed != null) {
                                      final clamped = parsed.clamp(0, 99999);
                                      _updateConfig(
                                        _config.copyWith(rating: clamped),
                                        coalesce: true,
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          const SettingsDivider(indented: false),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: _buildDialogPickerField(
                                  context,
                                  labelText: '友人对战阶级',
                                  displayText: _classRankNames[
                                      _config.classRank.clamp(0, 25)],
                                  leading: Image.asset(
                                    'assets/submonitor/UI_CMN_Class_S_${_config.classRank.clamp(0, 25).toString().padLeft(2, '0')}.webp',
                                    width: 44,
                                    height: 26,
                                    fit: BoxFit.contain,
                                  ),
                                  onTap: () => _pickClassRank(context),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _buildDialogPickerField(
                                  context,
                                  labelText: '段位徽章',
                                  displayText:
                                      _daniNames[_config.daniRank.clamp(0, 23)],
                                  leading: Image.asset(
                                    'assets/submonitor/UI_CMN_DaniPlate_${_config.daniRank.clamp(0, 23).toString().padLeft(2, '0')}.webp',
                                    width: 48,
                                    height: 22,
                                    fit: BoxFit.contain,
                                  ),
                                  onTap: () => _pickDaniRank(context),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDesignTokens.sectionGap),
                SettingsGroup(
                  title: '称号',
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextField(
                            controller: _trophyCtrl,
                            decoration: _labeledInputDecoration(
                              context,
                              labelText: '称号文案',
                            ),
                            onChanged: (v) => _updateConfig(
                              _config.copyWith(trophyText: v),
                              coalesce: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          NoRipple(
                            child: SegmentedTabs(
                              height: 40,
                              items: const [
                                SegmentedTabItem('普通'),
                                SegmentedTabItem('铜'),
                                SegmentedTabItem('银'),
                                SegmentedTabItem('金'),
                                SegmentedTabItem('虹'),
                              ],
                              selectedIndex: _config.trophyColor.index,
                              onChanged: (idx) => _updateConfig(
                                _config.copyWith(
                                  trophyColor:
                                      SubMonitorTrophyColor.values[idx],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _trophySearchCtrl,
                            textAlignVertical: TextAlignVertical.center,
                            decoration: _searchInputDecoration(
                              context,
                              hintText: '搜索游戏称号图鉴快速套用（支持 #ID / 条件）…',
                              query: _trophyQuery,
                              onClear: () {
                                _trophySearchCtrl.clear();
                                setState(() => _trophyQuery = '');
                                _scheduleCollectionSearch('trophies', '');
                              },
                            ),
                            onChanged: (v) {
                              setState(() => _trophyQuery = v);
                              _scheduleCollectionSearch('trophies', v);
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: AnimatedSize(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 220),
            ),
            curve: AppDesignTokens.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: AppDesignTokens.motion(
                context,
                const Duration(milliseconds: 220),
              ),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: !showTrophyResults
                  ? const SizedBox.shrink(key: ValueKey('trophies_hidden'))
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter,
                        0,
                        AppDesignTokens.gutter,
                        12,
                      ),
                      child: AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          key: ValueKey(
                            'trophies|$_trophyQuery|${_loadingTypes.contains('trophies')}|${trophies.length}|${_collectionResultRev['trophies'] ?? 0}',
                          ),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _searchRefreshProgressBar(
                              context,
                              _loadingTypes.contains('trophies') &&
                                  trophies.isNotEmpty,
                            ),
                            if (trophies.isEmpty)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                                child: Center(
                                  child: Text(
                                    _loadingTypes.contains('trophies')
                                        ? '正在检索称号…'
                                        : '没有匹配的称号',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: cs.onSurfaceVariant),
                                  ),
                                ),
                              )
                            else
                              () {
                                final visibleTrophies =
                                    trophies.take(40).toList(growable: false);
                                final token =
                                    'trophies|$_trophyQuery|${_collectionResultRev['trophies'] ?? 0}';
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    for (var idx = 0;
                                        idx < visibleTrophies.length;
                                        idx++) ...[
                                      if (idx > 0)
                                        const SettingsDivider(indented: false),
                                      _trophyEntrance.wrap(
                                        token,
                                        idx,
                                        maxAnimatedIndex: 10,
                                        ListTile(
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 4,
                                          ),
                                          title: Text(
                                            visibleTrophies[idx].name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: SettingsTypography.rowTitle(
                                              context,
                                            ),
                                          ),
                                          subtitle: visibleTrophies[idx]
                                                      .description
                                                      ?.isNotEmpty ==
                                                  true
                                              ? Text(
                                                  visibleTrophies[idx]
                                                      .description!,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: SettingsTypography
                                                      .rowSubtitle(context),
                                                )
                                              : null,
                                          trailing: Text(
                                            '#${visibleTrophies[idx].id}',
                                            style: AppTheme.number(
                                              fontSize: 12,
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                          onTap: () {
                                            FocusManager.instance.primaryFocus
                                                ?.unfocus();
                                            final t = visibleTrophies[idx];
                                            final col =
                                                SubMonitorTrophyColor.fromCode(
                                              t.color,
                                            );
                                            _updateConfig(
                                              _config.copyWith(
                                                trophyText: t.name,
                                                trophyColor: col,
                                              ),
                                              syncControllers: true,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                );
                              }(),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            2,
            AppDesignTokens.gutter,
            28,
          ),
          sliver: SliverToBoxAdapter(
            child: SettingsGroup(
              title: '附加显示',
              children: [
                SettingsSwitchRow(
                  icon: Icons.emoji_events_outlined,
                  title: '显示圈子横幅',
                  subtitle: '位于姓名框下方，用于测试人物避让',
                  value: _config.showCircle,
                  onChanged: (v) =>
                      _updateConfig(_config.copyWith(showCircle: v)),
                  footer: _config.showCircle
                      ? Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _circleCtrl,
                                decoration: _labeledInputDecoration(
                                  context,
                                  labelText: '圈子名称',
                                ),
                                onChanged: (v) => _updateConfig(
                                  _config.copyWith(circleName: v),
                                  coalesce: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: _buildDialogPickerField(
                                context,
                                labelText: '等级框',
                                displayText:
                                    'Rank ${_config.circleRank.clamp(1, 9)}',
                                leading: Image.asset(
                                  'assets/submonitor/UI_CMN_CircleRank_${_config.circleRank.clamp(1, 9).toString().padLeft(2, '0')}.png',
                                  width: 48,
                                  height: 16,
                                  fit: BoxFit.contain,
                                ),
                                onTap: () => _pickCircleRank(context),
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
                SettingsSwitchRow(
                  icon: Icons.display_settings_outlined,
                  title: '机台右上角状态',
                  subtitle: '在线标识 · 投币数 · 版本号',
                  value: _config.showArcadeHud,
                  onChanged: (v) =>
                      _updateConfig(_config.copyWith(showArcadeHud: v)),
                  footer: _config.showArcadeHud
                      ? Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _versionCtrl,
                                decoration: _labeledInputDecoration(
                                  context,
                                  labelText: '版本文本',
                                ),
                                onChanged: (v) => _updateConfig(
                                  _config.copyWith(versionLabel: v),
                                  coalesce: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: _buildDialogPickerField(
                                context,
                                labelText: '投币数',
                                displayText: '${_config.credits.clamp(0, 9)} 币',
                                onTap: () => _pickCredits(context),
                              ),
                            ),
                          ],
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTravelTab(BuildContext context) {
    final buddies = _visibleCollectionItems('travelBuddies');
    final loading = _loadingTypes.contains('travelBuddies');
    final activeSlot = _config.travelSlots[_activeTravelSlot];
    final cs = Theme.of(context).colorScheme;

    void updateActiveSlot(SubMonitorTravelSlot nextSlot) {
      final list = _config.travelSlots.toList();
      list[_activeTravelSlot] = nextSlot;
      _updateConfig(_config.copyWith(travelSlots: list));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              NoRipple(
                child: PillTabs(
                  items: const [
                    SegmentedTabItem('队长'),
                    SegmentedTabItem('队员 1'),
                    SegmentedTabItem('队员 2'),
                    SegmentedTabItem('队员 3'),
                    SegmentedTabItem('队员 4'),
                  ],
                  selectedIndex: _activeTravelSlot,
                  onChanged: (idx) {
                    setState(() => _activeTravelSlot = idx);
                    _saveUiStateNow();
                  },
                ),
              ),
              const SizedBox(height: 10),
              // 紧凑摘要条：默认折叠等级滑块与转生下拉，把竖屏高度优先让给伙伴列表。
              Row(
                children: [
                  Expanded(
                    child: PressScale(
                      scale: 0.985,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(
                          () => _travelParamsExpanded = !_travelParamsExpanded,
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: AppSurfaces.inset(context),
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall,
                            ),
                            border: Border.all(
                              color: cs.outlineVariant,
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            children: [
                              if (activeSlot.clampedReborn > 0) ...[
                                Image.asset(
                                  'assets/submonitor/UI_CMN_Chara_RebornStar.png',
                                  width: 16,
                                  height: 16,
                                ),
                                const SizedBox(width: 6),
                              ],
                              Expanded(
                                child: Text(
                                  'Lv.${activeSlot.clampedLevel} · ${activeSlot.clampedReborn == 0 ? '未转生' : '${activeSlot.clampedReborn} 转'}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.number(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w600,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _travelParamsExpanded ? '收起' : '调整等级',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: cs.primary,
                                ),
                              ),
                              const SizedBox(width: 2),
                              AnimatedRotation(
                                turns: _travelParamsExpanded ? 0.5 : 0,
                                duration: AppDesignTokens.motion(
                                  context,
                                  AppDesignTokens.fastMotion,
                                ),
                                curve: Curves.easeOutCubic,
                                child: Icon(
                                  Icons.expand_more_rounded,
                                  size: 18,
                                  color: cs.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (activeSlot.characterId > 0) ...[
                    const SizedBox(width: 8),
                    _TransientCheckActionPill(
                      label: '清空槽位',
                      onTap: () => updateActiveSlot(
                        const SubMonitorTravelSlot(characterId: 0, level: 99),
                      ),
                    ),
                  ],
                ],
              ),
              AnimatedSize(
                duration: AppDesignTokens.motion(
                  context,
                  AppDesignTokens.fastMotion,
                ),
                curve: Curves.easeOutCubic,
                alignment: Alignment.topCenter,
                child: _travelParamsExpanded
                    ? Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Lv.${activeSlot.clampedLevel}',
                                  style: AppTheme.number(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: cs.onSurface,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Slider(
                                    min: 1,
                                    max: 9999,
                                    value: activeSlot.clampedLevel
                                        .clamp(1, 9999)
                                        .toDouble(),
                                    onChanged: (v) {
                                      final list = _config.travelSlots.toList();
                                      list[_activeTravelSlot] =
                                          activeSlot.copyWith(level: v.round());
                                      _updateConfig(
                                        _config.copyWith(travelSlots: list),
                                        coalesce: true,
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                SizedBox(
                                  width: 116,
                                  child: _buildDialogPickerField(
                                    context,
                                    labelText: '转生',
                                    displayText: activeSlot.clampedReborn == 0
                                        ? '未转生'
                                        : '${activeSlot.clampedReborn} 转',
                                    leading: activeSlot.clampedReborn > 0
                                        ? Image.asset(
                                            'assets/submonitor/UI_CMN_Chara_RebornStar.png',
                                            width: 18,
                                            height: 18,
                                          )
                                        : null,
                                    onTap: () => _pickTravelReborn(
                                      context,
                                      activeSlot.clampedReborn.clamp(0, 10),
                                      (v) => updateActiveSlot(
                                          activeSlot.copyWith(reborn: v)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final lv in const [
                                    1,
                                    9,
                                    49,
                                    99,
                                    299,
                                    999,
                                    9999,
                                  ]) ...[
                                    FilterPill(
                                      label: 'Lv.$lv',
                                      selected: activeSlot.clampedLevel == lv,
                                      onTap: () => updateActiveSlot(
                                        activeSlot.copyWith(level: lv),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _buddySearchCtrl,
                textAlignVertical: TextAlignVertical.center,
                decoration: _searchInputDecoration(
                  context,
                  hintText: '搜索旅行伙伴名称或 #ID…',
                  query: _buddyQuery,
                  onClear: () {
                    _buddySearchCtrl.clear();
                    setState(() => _buddyQuery = '');
                    _scheduleCollectionSearch('travelBuddies', '');
                  },
                ),
                onChanged: (v) {
                  setState(() => _buddyQuery = v);
                  _scheduleCollectionSearch('travelBuddies', v);
                },
              ),
            ],
          ),
        ),
        _searchRefreshProgressBar(context, loading && buddies.isNotEmpty),
        Container(height: 1, color: AppSurfaces.hairline(context)),
        Expanded(
          child: AnimatedSwitcher(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 220),
            ),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: loading && buddies.isEmpty
                ? const Center(
                    key: ValueKey('buddies_loading'),
                    child: CircularProgressIndicator(),
                  )
                : buddies.isEmpty
                    ? KeyedSubtree(
                        key: ValueKey('buddies_empty_$_buddyQuery'),
                        child: _emptyCatalogHint('travelBuddies', _buddyQuery),
                      )
                    : () {
                        final token =
                            'travelBuddies|$_buddyQuery|$_onlyOwned|$_sortDescending|${_collectionResultRev['travelBuddies'] ?? 0}';
                        return GridView.builder(
                          key: ValueKey(token),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 0.78,
                          ),
                          itemCount: buddies.length,
                          itemBuilder: (_, idx) {
                            final item = buddies[idx];
                            final selected = activeSlot.characterId == item.id;
                            return _buddyEntrance.wrap(
                              token,
                              idx,
                              maxAnimatedIndex: 12,
                              PressScale(
                                scale: 0.96,
                                child: GestureDetector(
                                  onTap: () => updateActiveSlot(
                                    activeSlot.copyWith(
                                      characterId: item.id,
                                      name: item.name,
                                    ),
                                  ),
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? cs.primaryContainer
                                              .withValues(alpha: 0.35)
                                          : AppSurfaces.inset(context),
                                      borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusSmall,
                                      ),
                                      border: Border.all(
                                        color: selected
                                            ? cs.primary
                                            : cs.outlineVariant,
                                        width: selected ? 2 : 1,
                                      ),
                                    ),
                                    padding: const EdgeInsets.all(6),
                                    child: Column(
                                      children: [
                                        Expanded(
                                          child: LxnsAssetImage(
                                            url: travelBuddyImageUrl(item.id),
                                            fit: BoxFit.contain,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          item.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        );
                      }(),
          ),
        ),
      ],
    );
  }

  Widget _buildMusicTab(BuildContext context) {
    final m = _config.music;
    final isCn = _config.uiLanguage == SubMonitorUiLanguage.cn;
    final cs = Theme.of(context).colorScheme;
    final visibleSongs = _songResults.take(50).toList(growable: false);

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSectionLabel(context, '谱面与乐曲'),
                // 谱面类型：ST / DX / 宴会场
                NoRipple(
                  child: SegmentedTabs(
                    height: 40,
                    items: const [
                      SegmentedTabItem('ST'),
                      SegmentedTabItem('DX'),
                      SegmentedTabItem('宴会场'),
                    ],
                    selectedIndex: m.chartType.index,
                    onChanged: (idx) {
                      _selectChart(type: SubMonitorChartType.values[idx]);
                    },
                  ),
                ),
                const SizedBox(height: 12),
                if (m.chartType == SubMonitorChartType.utage) ...[
                  Row(
                    children: [
                      SizedBox(
                        width: 112,
                        child: TextField(
                          controller: _utageKanjiCtrl,
                          inputFormatters: [
                            LengthLimitingTextInputFormatter(2),
                          ],
                          decoration: _labeledInputDecoration(
                            context,
                            labelText: '宴谱分类字',
                          ),
                          onChanged: (v) => _updateConfig(
                            _config.copyWith(music: m.copyWith(utageKanji: v)),
                            coalesce: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final k in _utageKanjiPresets) ...[
                                FilterPill(
                                  label: k,
                                  selected: m.utageKanji.trim() == k,
                                  onTap: () {
                                    _syncController(_utageKanjiCtrl, k);
                                    _updateConfig(
                                      _config.copyWith(
                                        music: m.copyWith(utageKanji: k),
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(context),
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusMedium,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: AppSwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(isCn ? '伙伴 (双人搭档标记)' : 'バディ (双人搭档标记)'),
                      value: m.isUtageBuddy,
                      onChanged: (v) => _updateConfig(
                        _config.copyWith(music: m.copyWith(isUtageBuddy: v)),
                      ),
                    ),
                  ),
                ] else ...[
                  NoRipple(
                    child: PillTabs(
                      items: const [
                        SegmentedTabItem('BSC'),
                        SegmentedTabItem('ADV'),
                        SegmentedTabItem('EXP'),
                        SegmentedTabItem('MST'),
                        SegmentedTabItem('Re:MST'),
                      ],
                      selectedIndex: m.difficulty.levelIndex.clamp(0, 4),
                      onChanged: (idx) {
                        _selectChart(difficulty: SubMonitorChartDifficulty.values[idx]);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: _songTitleCtrl,
                        decoration: _labeledInputDecoration(
                          context,
                          labelText: '乐曲名称',
                        ),
                        onChanged: (v) => _updateConfig(
                          _config.copyWith(music: m.copyWith(songTitle: v)),
                          coalesce: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: _levelCtrl,
                        decoration: _labeledInputDecoration(
                          context,
                          labelText: '等级',
                          hintText: m.chartType == SubMonitorChartType.utage
                              ? '12?'
                              : '14+',
                        ),
                        onChanged: (v) => _updateConfig(
                          _config.copyWith(music: m.copyWith(levelLabel: v)),
                          coalesce: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                _buildSectionLabel(context, '曲目栏与显示'),
                // 副屏UI语言：全英文（国际/日服）vs 全中文（国服）
                NoRipple(
                  child: SegmentedTabs(
                    height: 40,
                    items: const [
                      SegmentedTabItem('副屏英文'),
                      SegmentedTabItem('副屏中文'),
                    ],
                    selectedIndex: _config.uiLanguage.index,
                    onChanged: (idx) {
                      final lang = SubMonitorUiLanguage.values[idx];
                      _updateConfig(_config.copyWith(uiLanguage: lang));
                    },
                  ),
                ),
                const SizedBox(height: 12),
                // TRACK 显示模式：常规 X/Y vs FREE 仅数字
                Row(
                  children: [
                    Expanded(
                      child: NoRipple(
                        child: SegmentedTabs(
                          height: 40,
                          items: [
                            SegmentedTabItem(isCn ? '曲目 X/Y' : 'TRACK X/Y'),
                            SegmentedTabItem(isCn ? '曲目 X' : 'TRACK X'),
                          ],
                          selectedIndex: m.trackMode.index,
                          onChanged: (idx) {
                            final mode = SubMonitorTrackDisplayMode.values[idx];
                            _updateConfig(
                              _config.copyWith(
                                music: m.copyWith(trackMode: mode),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilterPill(
                      label: 'LONG',
                      selected: m.isLong,
                      onTap: () => _updateConfig(
                        _config.copyWith(music: m.copyWith(isLong: !m.isLong)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _buildStepperChip(
                        context,
                        label: '当前',
                        value: m.trackNumber,
                        max: m.trackMode == SubMonitorTrackDisplayMode.normal
                            ? m.trackTotal
                            : 9,
                        onChanged: (v) => _updateConfig(
                          _config.copyWith(music: m.copyWith(trackNumber: v)),
                        ),
                      ),
                    ),
                    if (m.trackMode == SubMonitorTrackDisplayMode.normal) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildStepperChip(
                          context,
                          label: '总曲数',
                          value: m.trackTotal,
                          max: 9,
                          onChanged: (v) => _updateConfig(
                            _config.copyWith(music: m.copyWith(trackTotal: v)),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius: BorderRadius.circular(
                      AppDesignTokens.radiusMedium,
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  child: Column(
                    children: [
                      AppSwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('拼机状态预览 (2P)'),
                        subtitle: Text(
                          isCn
                              ? '展示 最大同步 与 第1~4名 顺位框'
                              : '展示 MAX SYNC 与 1st~4th 顺位框',
                        ),
                        value: m.isMultiPlay,
                        onChanged: (v) => _updateConfig(
                          _config.copyWith(music: m.copyWith(isMultiPlay: v)),
                        ),
                      ),
                      AnimatedSize(
                        duration: AppDesignTokens.motion(
                          context,
                          const Duration(milliseconds: 220),
                        ),
                        curve: AppDesignTokens.emphasizedCurve,
                        alignment: Alignment.topCenter,
                        child: m.isMultiPlay
                            ? Padding(
                                padding: const EdgeInsets.fromLTRB(0, 6, 0, 12),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 132,
                                      child: TextField(
                                        controller: _maxSyncCtrl,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        decoration: _labeledInputDecoration(
                                          context,
                                          labelText: isCn
                                              ? '最大同步 (0–9999)'
                                              : 'MAX SYNC (0–9999)',
                                          fillColor: AppSurfaces.card(context),
                                        ),
                                        onChanged: (v) {
                                          final parsed =
                                              int.tryParse(v.trim()) ?? 0;
                                          final clamped = parsed.clamp(0, 9999);
                                          if (clamped != parsed) {
                                            final s = clamped.toString();
                                            _maxSyncCtrl?.value =
                                                TextEditingValue(
                                              text: s,
                                              selection:
                                                  TextSelection.collapsed(
                                                offset: s.length,
                                              ),
                                            );
                                          }
                                          _updateConfig(
                                            _config.copyWith(
                                              music:
                                                  m.copyWith(maxSync: clamped),
                                            ),
                                            coalesce: true,
                                          );
                                        },
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: NoRipple(
                                        child: PillTabs(
                                          items: isCn
                                              ? const [
                                                  SegmentedTabItem('第1名'),
                                                  SegmentedTabItem('第2名'),
                                                  SegmentedTabItem('第3名'),
                                                  SegmentedTabItem('第4名'),
                                                ]
                                              : const [
                                                  SegmentedTabItem('1st'),
                                                  SegmentedTabItem('2nd'),
                                                  SegmentedTabItem('3rd'),
                                                  SegmentedTabItem('4th'),
                                                ],
                                          selectedIndex:
                                              (m.syncRank - 1).clamp(0, 3),
                                          onChanged: (idx) => _updateConfig(
                                            _config.copyWith(
                                              music:
                                                  m.copyWith(syncRank: idx + 1),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _buildSectionLabel(context, '达成率'),
                Row(
                  children: [
                    Expanded(
                      child: Slider(
                        min: 0,
                        max: 101,
                        value: m.achievement.clamp(0.0, 101.0),
                        onChanged: (v) {
                          final rounded = double.parse(v.toStringAsFixed(4));
                          _syncController(
                            _achCtrl,
                            rounded.toStringAsFixed(4),
                          );
                          _updateConfig(
                            _config.copyWith(
                              music: m.copyWith(achievement: rounded),
                            ),
                            coalesce: true,
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 132,
                      child: TextField(
                        controller: _achCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(
                            RegExp(r'^\d{0,3}(\.\d{0,4})?$'),
                          ),
                        ],
                        decoration: _labeledInputDecoration(
                          context,
                          labelText: '达成率 (≤999.9999)',
                        ),
                        onChanged: (v) {
                          final parsed = double.tryParse(v.trim());
                          if (parsed != null) {
                            final clamped = parsed.clamp(0.0, 999.9999);
                            if (clamped != parsed) {
                              final formatted = clamped.toStringAsFixed(4);
                              _achCtrl?.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                  offset: formatted.length,
                                ),
                              );
                            }
                            _updateConfig(
                              _config.copyWith(
                                music: m.copyWith(achievement: clamped),
                              ),
                              coalesce: true,
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final preset in const [
                        101.0,
                        100.5,
                        100.0,
                        97.5,
                        94.0,
                        75.0,
                      ]) ...[
                        FilterPill(
                          label: '${preset.toStringAsFixed(1)}%',
                          selected: (m.achievement - preset).abs() < 0.0001,
                          onTap: () {
                            _syncController(
                              _achCtrl,
                              preset.toStringAsFixed(4),
                            );
                            _updateConfig(
                              _config.copyWith(
                                music: m.copyWith(achievement: preset),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _buildSectionLabel(context, '从曲库选择'),
                TextField(
                  controller: _songSearchCtrl,
                  textAlignVertical: TextAlignVertical.center,
                  decoration: _searchInputDecoration(
                    context,
                    hintText: '搜索曲库（支持歌名 / 别名 / ID / 谱师）…',
                    icon: Icons.music_note,
                    query: _songQuery,
                    onClear: () {
                      _songSearchCtrl.clear();
                      setState(() => _songQuery = '');
                      _scheduleSongSearch('');
                    },
                  ),
                  onChanged: (v) {
                    setState(() => _songQuery = v);
                    _scheduleSongSearch(v);
                  },
                ),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Column(
            children: [
              _searchRefreshProgressBar(
                context,
                _loadingSongs && visibleSongs.isNotEmpty,
              ),
              Container(height: 1, color: AppSurfaces.hairline(context)),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: AnimatedSwitcher(
            duration: AppDesignTokens.motion(
              context,
              const Duration(milliseconds: 220),
            ),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: _loadingSongs && visibleSongs.isEmpty
                ? const Padding(
                    key: ValueKey('songs_loading'),
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : visibleSongs.isEmpty
                    ? Padding(
                        key: ValueKey('songs_empty_$_songQuery'),
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            '未找到匹配乐曲',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ),
                      )
                    : () {
                        final songToken = 'songs|$_songQuery|$_songResultRev';
                        return Padding(
                          key: ValueKey(songToken),
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var idx = 0;
                                  idx < visibleSongs.length;
                                  idx++) ...[
                                if (idx > 0)
                                  Divider(
                                    height: 1,
                                    indent: 16,
                                    endIndent: 16,
                                    color: AppSurfaces.hairline(context),
                                  ),
                                () {
                                  final s = visibleSongs[idx];
                                  final preview = PreviewChart(s, m.difficulty);
                                  final isUtageSong = preview.type == SubMonitorChartType.utage;
                                  final levelText = preview.level;
                                  return _songEntrance.wrap(
                                    songToken,
                                    idx,
                                    maxAnimatedIndex: 10,
                                    ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 6,
                                      ),
                                      leading: SizedBox(
                                        width: 40,
                                        height: 40,
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          child: CoverUtil.buildCoverWidget(
                                            s.id,
                                            40,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        s.basicInfo.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      subtitle: Text(
                                        '${isUtageSong ? '宴会场' : StringUtil.getTypeDisplay(s.type)} · $levelText · #${s.id}',
                                      ),
                                      onTap: () => _selectChart(song: s),
                                    ),
                                  );
                                }(),
                              ],
                            ],
                          ),
                        );
                      }(),
          ),
        ),
      ],
    );
  }

  Future<void> _selectChart({
    Song? song,
    SubMonitorChartDifficulty? difficulty,
    SubMonitorChartType? type,
  }) async {
    final current = _config.music;
    final request = ++_selectionGen;
    if (difficulty == current.difficulty || type == current.chartType) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final sid = current.songId;
    final targetType = type ?? current.chartType;
    final targetDiff = difficulty ?? current.difficulty;
    final resolved = song ??
        (sid == null || sid.isEmpty
            ? null
            : await PreviewChart.findSong(sid, type: targetType));
    if (!mounted || request != _selectionGen) return;
    if (resolved == null) {
      // 没有关联曲库谱面时保留自由编辑，避免沿用其他谱面的成绩。
      final utage = targetType == SubMonitorChartType.utage;
      final next = current.copyWith(
        chartType: targetType,
        difficulty: utage
            ? SubMonitorChartDifficulty.utage
            : targetDiff == SubMonitorChartDifficulty.utage
                ? SubMonitorChartDifficulty.master
                : targetDiff,
        levelLabel: type == null ? null : (utage ? '12?' : '14+'),
        achievement: sid == null ? null : 0,
      );
      _updateConfig(_config.copyWith(music: next), syncControllers: true);
      if (sid != null) AppToast.show(context.l10n.flowNoScoresYet);
      return;
    }

    final selected = PreviewChart(resolved, targetDiff);
    final record = await selected.lookup();
    if (!mounted || request != _selectionGen) return;
    final next = selected.applyToMusic(
      current,
      record,
      keepTitle: difficulty != null,
    );
    _updateConfig(_config.copyWith(music: next), syncControllers: true);
    if (record == null) {
      AppToast.show(PreviewChart.hasLocalScores
          ? context.l10n.flowNoScoresYet
          : context.l10n.cabinetNoMine);
    }
  }

  /// 分组小标题，统一留白与字重。
  Widget _buildSectionLabel(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }

  Widget _buildStepperChip(
    BuildContext context, {
    required String label,
    required int value,
    required int max,
    required ValueChanged<int> onChanged,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      ),
      child: Row(
        children: [
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .labelMedium
                ?.copyWith(color: cs.onSurfaceVariant),
          ),
          const Spacer(),
          PressScale(
            scale: 0.9,
            child: GestureDetector(
              onTap: value > 1 ? () => onChanged(value - 1) : null,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.remove_rounded,
                  size: 18,
                  color: value > 1 ? cs.onSurface : cs.outline,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            child: Center(
              child: Text(
                '$value',
                style: AppTheme.number(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: cs.onSurface,
                ),
              ),
            ),
          ),
          PressScale(
            scale: 0.9,
            child: GestureDetector(
              onTap: value < max ? () => onChanged(value + 1) : null,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.add_rounded,
                  size: 18,
                  color: value < max ? cs.onSurface : cs.outline,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _labeledInputDecoration(
    BuildContext context, {
    required String labelText,
    String? hintText,
    Color? fillColor,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: fillColor ?? AppSurfaces.inset(context),
      contentPadding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      floatingLabelStyle: TextStyle(
        fontSize: 12.5,
        height: 1.35,
        color: cs.onSurfaceVariant,
      ),
    ).insetLabel(context);
  }

  Widget _buildDialogPickerField(
    BuildContext context, {
    required String labelText,
    required String displayText,
    required VoidCallback onTap,
    Widget? leading,
    Color? fillColor,
  }) {
    final cs = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.985,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: InputDecorator(
          decoration: _labeledInputDecoration(
            context,
            labelText: labelText,
            fillColor: fillColor,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  displayText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: cs.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickClassRank(BuildContext context) async {
    final picked = await _showOptionPickerDialog<int>(
      context,
      title: '选择友人对战阶级',
      currentValue: _config.classRank.clamp(0, 25),
      options: [
        for (var i = 0; i < _classRankNames.length; i++)
          _PickerOption(
            value: i,
            label: _classRankNames[i],
            leading: Image.asset(
              'assets/submonitor/UI_CMN_Class_S_${i.toString().padLeft(2, '0')}.webp',
              width: 56,
              height: 34,
              fit: BoxFit.contain,
            ),
          ),
      ],
    );
    if (picked != null && mounted) {
      _updateConfig(_config.copyWith(classRank: picked));
    }
  }

  Future<void> _pickDaniRank(BuildContext context) async {
    final picked = await _showOptionPickerDialog<int>(
      context,
      title: '选择段位徽章',
      currentValue: _config.daniRank.clamp(0, 23),
      options: [
        for (var i = 0; i < _daniNames.length; i++)
          _PickerOption(
            value: i,
            label: _daniNames[i],
            leading: Image.asset(
              'assets/submonitor/UI_CMN_DaniPlate_${i.toString().padLeft(2, '0')}.webp',
              width: 64,
              height: 30,
              fit: BoxFit.contain,
            ),
          ),
      ],
    );
    if (picked != null && mounted) {
      _updateConfig(_config.copyWith(daniRank: picked));
    }
  }

  Future<void> _pickCircleRank(BuildContext context) async {
    final picked = await _showOptionPickerDialog<int>(
      context,
      title: '选择圈子等级框',
      currentValue: _config.circleRank.clamp(1, 9),
      options: [
        for (var i = 1; i <= 9; i++)
          _PickerOption(
            value: i,
            label: 'Rank $i',
            leading: Image.asset(
              'assets/submonitor/UI_CMN_CircleRank_${i.toString().padLeft(2, '0')}.png',
              width: 92,
              height: 22,
              fit: BoxFit.contain,
            ),
          ),
      ],
    );
    if (picked != null && mounted) {
      _updateConfig(_config.copyWith(circleRank: picked));
    }
  }

  Future<void> _pickCredits(BuildContext context) async {
    final picked = await _showOptionPickerDialog<int>(
      context,
      title: '选择投币数',
      currentValue: _config.credits.clamp(0, 9),
      options: [
        for (var i = 0; i <= 9; i++)
          _PickerOption(value: i, label: '$i 币'),
      ],
    );
    if (picked != null && mounted) {
      _updateConfig(_config.copyWith(credits: picked));
    }
  }

  Future<void> _pickTravelReborn(
    BuildContext context,
    int currentReborn,
    ValueChanged<int> onPicked,
  ) async {
    final picked = await _showOptionPickerDialog<int>(
      context,
      title: '选择旅行伙伴转生数',
      currentValue: currentReborn,
      options: [
        const _PickerOption(value: 0, label: '未转生'),
        for (var r = 1; r <= 10; r++)
          _PickerOption(
            value: r,
            label: '$r 转',
            leading: Image.asset(
              'assets/submonitor/UI_CMN_Chara_RebornStar.png',
              width: 22,
              height: 22,
              fit: BoxFit.contain,
            ),
          ),
      ],
    );
    if (picked != null && mounted) {
      onPicked(picked);
    }
  }

  Future<T?> _showOptionPickerDialog<T>(
    BuildContext context, {
    required String title,
    required T currentValue,
    required List<_PickerOption<T>> options,
  }) {
    FocusManager.instance.primaryFocus?.unfocus();
    return showDialog<T>(
      context: context,
      builder: (dCtx) {
        final cs = Theme.of(dCtx).colorScheme;
        return AppAlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 340,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: options.length,
                separatorBuilder: (_, __) => Divider(
                  height: 1,
                  color: AppSurfaces.hairline(dCtx),
                ),
                itemBuilder: (_, idx) {
                  final opt = options[idx];
                  final selected = opt.value == currentValue;
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    selected: selected,
                    selectedTileColor:
                        cs.primaryContainer.withValues(alpha: 0.32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusSmall,
                      ),
                    ),
                    leading: opt.leading,
                    title: Text(
                      opt.label,
                      style: Theme.of(dCtx).textTheme.bodyMedium?.copyWith(
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? cs.primary : cs.onSurface,
                          ),
                    ),
                    trailing: selected
                        ? Icon(Icons.check_rounded, size: 18, color: cs.primary)
                        : null,
                    onTap: () => Navigator.of(dCtx).pop(opt.value),
                  );
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dCtx).pop(),
              child: const Text('取消'),
            ),
          ],
        );
      },
    );
  }

  InputDecoration _searchInputDecoration(
    BuildContext context, {
    required String hintText,
    IconData icon = Icons.search,
    String? query,
    VoidCallback? onClear,
  }) {
    const border = OutlineInputBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(AppDesignTokens.radiusSmall),
      ),
      borderSide: BorderSide.none,
    );
    return InputDecoration(
      prefixIcon: Icon(icon, size: 20),
      prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      suffixIcon: (query != null && query.isNotEmpty && onClear != null)
          ? IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: onClear,
              visualDensity: VisualDensity.compact,
            )
          : null,
      suffixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      hintText: hintText,
      isDense: true,
      filled: true,
      fillColor: AppSurfaces.inset(context),
      contentPadding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
      border: border,
      enabledBorder: border,
      focusedBorder: border,
    );
  }

  Widget _searchRefreshProgressBar(BuildContext context, bool visible) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 2,
      child: visible
          ? SmoothLinearProgressIndicator(
              minHeight: 2,
              backgroundColor: Colors.transparent,
              valueColor: AlwaysStoppedAnimation(cs.primary),
            )
          : null,
    );
  }

  Widget _emptyCatalogHint(String type, String query) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('暂无匹配的收藏品资源'),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _searchCollectionType(
              type,
              query,
              forceRefresh: true,
            ),
            icon: const Icon(Icons.refresh),
            label: const Text('刷新图鉴目录'),
          ),
        ],
      ),
    );
  }
}

String _modeLabel(SubMonitorDisplayMode mode) => switch (mode) {
      SubMonitorDisplayMode.pure => '纯享',
      SubMonitorDisplayMode.travel => '旅行伙伴',
      SubMonitorDisplayMode.music => '乐曲达成率',
    };

String _defaultBgLabel(SubMonitorDefaultBg bg) => switch (bg) {
      SubMonitorDefaultBg.sub01 => '默认 Sub_01',
      SubMonitorDefaultBg.game2024 => '标准浅蓝',
      SubMonitorDefaultBg.prism => 'PRiSM 星云',
      SubMonitorDefaultBg.festa => 'FESTA 狂欢',
    };

const List<String> _classRankNames = [
  'B5', 'B4', 'B3', 'B2', 'B1',
  'A5', 'A4', 'A3', 'A2', 'A1',
  'S5', 'S4', 'S3', 'S2', 'S1',
  'SS5', 'SS4', 'SS3', 'SS2', 'SS1',
  'SSS5', 'SSS4', 'SSS3', 'SSS2', 'SSS1',
  'LEGEND',
];

const List<String> _daniNames = [
  '初学者',
  '初段', '二段', '三段', '四段', '五段',
  '六段', '七段', '八段', '九段', '十段',
  '皆传',
  '真初段', '真二段', '真三段', '真四段', '真五段',
  '真六段', '真七段', '真八段', '真九段', '真十段',
  '真皆传', '里皆传',
];

class _TransientCheckActionPill extends StatefulWidget {
  const _TransientCheckActionPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  State<_TransientCheckActionPill> createState() =>
      _TransientCheckActionPillState();
}

class _TransientCheckActionPillState extends State<_TransientCheckActionPill> {
  bool _showCheck = false;
  int _checkToken = 0;
  Timer? _resetTimer;

  @override
  void dispose() {
    _resetTimer?.cancel();
    super.dispose();
  }

  void _handleTap() {
    widget.onTap();
    _resetTimer?.cancel();
    setState(() {
      _showCheck = true;
      _checkToken++;
    });
    _resetTimer = Timer(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() => _showCheck = false);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final successColor =
        AppColors.successForeground(Theme.of(context).brightness);
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    final labelStyle = AppTheme.font(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: scheme.onSurfaceVariant,
    );
    return RepaintBoundary(
      child: Semantics(
        button: true,
        label: widget.label,
        onTap: _handleTap,
        excludeSemantics: true,
        child: PressScale(
          scale: 0.95,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _handleTap,
            child: Container(
              padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
              decoration: BoxDecoration(
                color: AppSurfaces.track(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Opacity(
                    opacity: 0,
                    child: Text(
                      widget.label,
                      maxLines: 1,
                      softWrap: false,
                      style: labelStyle,
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: AppDesignTokens.emphasizedCurve,
                    switchOutCurve: Curves.easeIn,
                    child: _showCheck
                        ? TweenAnimationBuilder<double>(
                            key: ValueKey('check_$_checkToken'),
                            tween: Tween(begin: 0, end: 1),
                            duration: AppDesignTokens.motion(
                              context,
                              const Duration(milliseconds: 420),
                            ),
                            curve: const Interval(
                              0.12,
                              1,
                              curve: Curves.easeOutCubic,
                            ),
                            builder: (context, progress, _) => CustomPaint(
                              size: const Size.square(17),
                              painter: _StrokeCheckPainter(
                                color: successColor,
                                progress: progress,
                              ),
                            ),
                          )
                        : Text(
                            widget.label,
                            key: const ValueKey('label'),
                            maxLines: 1,
                            softWrap: false,
                            style: labelStyle,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StrokeCheckPainter extends CustomPainter {
  const _StrokeCheckPainter({
    required this.color,
    required this.progress,
  });

  final Color color;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 20;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(4 * s, 10.5 * s)
      ..lineTo(8.5 * s, 15 * s)
      ..lineTo(16 * s, 5.5 * s);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final m = metrics.first;
    canvas.drawPath(
      m.extractPath(0, math.min(m.length * progress, m.length)),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _StrokeCheckPainter old) =>
      old.color != color || old.progress != progress;
}

class _PickerOption<T> {
  const _PickerOption({
    required this.value,
    required this.label,
    this.leading,
  });

  final T value;
  final String label;
  final Widget? leading;
}

class _PresetNameDialog extends StatefulWidget {
  const _PresetNameDialog();

  @override
  State<_PresetNameDialog> createState() => _PresetNameDialogState();
}

class _PresetNameDialogState extends State<_PresetNameDialog> {
  late final TextEditingController _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AppAlertDialog(
      title: const Text('保存搭配预设'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: 24,
        decoration: InputDecoration(
          labelText: '预设名称',
          hintText: '例如：星见纯白套装 / PRiSM 推分配装',
          filled: true,
          fillColor: AppSurfaces.inset(context),
          contentPadding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          floatingLabelStyle: TextStyle(
            fontSize: 12.5,
            height: 1.35,
            color: cs.onSurfaceVariant,
          ),
        ).insetLabel(context),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_ctrl.text),
          child: const Text('保存'),
        ),
      ],
    );
  }
}
