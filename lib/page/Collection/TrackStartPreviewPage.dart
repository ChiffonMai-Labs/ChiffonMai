import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../entity/DivingFish/Song.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../service/Collection/SubMonitorFontService.dart';
import '../../service/Collection/SubMonitorPresetStore.dart';
import '../../service/Collection/TrackStartPresetStore.dart';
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
import '../../widgets/NoRipple.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/TrackStartPreviewCanvas.dart';

class TrackStartPreviewPage extends StatefulWidget {
  const TrackStartPreviewPage({
    super.key,
    this.initialSongId,
    this.initialDifficulty,
    this.initialSong,
    this.initialRecord,
  });

  final String? initialSongId;
  final SubMonitorChartDifficulty? initialDifficulty;
  final Song? initialSong;
  final Map<String, dynamic>? initialRecord;

  @override
  State<TrackStartPreviewPage> createState() => _TrackStartPreviewPageState();
}

class _TrackStartPreviewPageState extends State<TrackStartPreviewPage> {
  static const List<String> _tabLabels = ['乐曲与成绩', '主题与外观', '文本与细节'];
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
  int _tabIndex = 0;
  TrackStartConfig _config = const TrackStartConfig();
  final List<TrackStartConfig> _undoStack = [];
  DateTime? _lastCoalescedUndoAt;
  bool _loadingDraft = true;

  // 曲库搜索状态
  List<Song> _songResults = const [];
  bool _loadingSongs = false;
  int _songRequestGen = 0;
  int _songResultRev = 0;
  Timer? _songSearchTimer;
  String _songQuery = '';
  final TextEditingController _songSearchCtrl = TextEditingController();
  final ListEntrance _songEntrance = ListEntrance();

  // 配置文本控制器（在草稿与初始上下文加载完后再创建）
  TextEditingController? _titleCtrl;
  TextEditingController? _artistCtrl;
  TextEditingController? _charterCtrl;
  TextEditingController? _bpmCtrl;
  TextEditingController? _levelCtrl;
  TextEditingController? _achCtrl;
  TextEditingController? _dxCtrl;
  TextEditingController? _maxDxCtrl;
  TextEditingController? _utageKanjiCtrl;

  Timer? _saveDebounce;

  @override
  void initState() {
    super.initState();
    SubMonitorFontService.instance.addListener(_onFontStateChanged);
    unawaited(_initAll());
  }

  @override
  void dispose() {
    SubMonitorFontService.instance.removeListener(_onFontStateChanged);
    _saveDebounce?.cancel();
    _songSearchTimer?.cancel();
    unawaited(TrackStartPresetStore.instance.saveDraft(_config));
    _pageController?.dispose();
    _songSearchCtrl.dispose();
    _titleCtrl?.dispose();
    _artistCtrl?.dispose();
    _charterCtrl?.dispose();
    _bpmCtrl?.dispose();
    _levelCtrl?.dispose();
    _achCtrl?.dispose();
    _dxCtrl?.dispose();
    _maxDxCtrl?.dispose();
    _utageKanjiCtrl?.dispose();
    super.dispose();
  }

  void _onFontStateChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initAll() async {
    unawaited(SubMonitorFontService.instance.loadCachedIfPresent());
    var initial = await TrackStartPresetStore.instance.loadDraft();
    if (!mounted) return;

    if (widget.initialSong != null) {
      var rec = widget.initialRecord;
      if (rec == null) {
        final diffIdx = (widget.initialDifficulty ?? initial.difficulty).levelIndex;
        rec = await _lookupCachedRecord(widget.initialSong!.id, diffIdx);
      }
      if (!mounted) return;
      initial = initial.applySongAndRecord(
        song: widget.initialSong!,
        preferredDifficulty: widget.initialDifficulty,
        record: rec,
      );
    } else if (widget.initialSongId != null &&
        widget.initialSongId!.trim().isNotEmpty) {
      final sid = widget.initialSongId!.trim();
      final songs = await SongSearchService.loadAllSongs();
      if (!mounted) return;
      Song? found;
      if (songs != null) {
        for (final s in songs) {
          if (s.id == sid) {
            found = s;
            break;
          }
        }
      }
      if (found != null) {
        final targetDiff = widget.initialDifficulty ?? initial.difficulty;
        final rec = widget.initialRecord ??
            await _lookupCachedRecord(found.id, targetDiff.levelIndex);
        if (!mounted) return;
        initial = initial.applySongAndRecord(
          song: found,
          preferredDifficulty: widget.initialDifficulty,
          record: rec,
        );
      } else if (widget.initialDifficulty != null) {
        initial = initial.copyWith(
          songId: sid,
          difficulty: widget.initialDifficulty,
        );
      }
    }

    _config = initial;
    _pageController = PageController(initialPage: 0);
    _titleCtrl = TextEditingController(text: initial.songTitle);
    _artistCtrl = TextEditingController(text: initial.artist);
    _charterCtrl = TextEditingController(text: initial.charter);
    _bpmCtrl = TextEditingController(text: initial.bpmText);
    _levelCtrl = TextEditingController(text: initial.levelLabel);
    _achCtrl = TextEditingController(
      text: initial.achievement.toStringAsFixed(4),
    );
    _dxCtrl = TextEditingController(text: initial.dxScore.toString());
    _maxDxCtrl = TextEditingController(text: initial.maxDxScore.toString());
    _utageKanjiCtrl = TextEditingController(text: initial.utageKanji);

    setState(() => _loadingDraft = false);
    unawaited(TrackStartAssetCache.instance.preloadAll(_config));
    unawaited(_searchSongs(''));

    if (!SubMonitorFontService.instance.isLoaded && mounted) {
      Future<void>.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          unawaited(_maybePromptFontDownload());
        }
      });
    }
  }

  Future<Map<String, dynamic>?> _lookupCachedRecord(
    String songId,
    int levelIndex,
  ) async {
    try {
      final data = await UserPlayDataManager().getCachedUserPlayData();
      final records = data?['records'];
      if (records is! List) return null;
      for (final r in records) {
        if (r is! Map) continue;
        if (r['song_id']?.toString() == songId &&
            r['level_index']?.toString() == levelIndex.toString()) {
          return Map<String, dynamic>.from(r);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<void> _maybePromptFontDownload() async {
    final svc = SubMonitorFontService.instance;
    if (!mounted || svc.isLoaded || svc.isDownloading) return;
    final prompted = await svc.hasPrompted();
    if (!mounted || prompted) return;
    await svc.markPrompted();
    if (!mounted) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: const Text('启用舞萌机台字体'),
        content: const Text(
          '主屏开场预览支持加载街机同款 FOT-NewRodin Pro EB 与 SEGA_MaruGothicDB 字体（共约 3.1 MB，缓存在本地一次生效）。\n\n若暂不下载，将继续使用应用内置字体预览。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('暂不下载'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('立即下载'),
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

  void _updateConfig(
    TrackStartConfig next, {
    bool syncControllers = false,
    bool recordUndo = true,
    bool coalesce = false,
  }) {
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
      _syncController(_titleCtrl, next.songTitle);
      _syncController(_artistCtrl, next.artist);
      _syncController(_charterCtrl, next.charter);
      _syncController(_bpmCtrl, next.bpmText);
      _syncController(_levelCtrl, next.levelLabel);
      _syncController(_achCtrl, next.achievement.toStringAsFixed(4));
      _syncController(_dxCtrl, next.dxScore.toString());
      _syncController(_maxDxCtrl, next.maxDxScore.toString());
      _syncController(_utageKanjiCtrl, next.utageKanji);
    }

    setState(() => _config = next);
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(TrackStartPresetStore.instance.saveDraft(_config));
    });
  }

  void _syncController(TextEditingController? ctrl, String value) {
    if (ctrl != null && ctrl.text != value) {
      ctrl.text = value;
    }
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final previous = _undoStack.removeLast();
    _updateConfig(previous, syncControllers: true, recordUndo: false);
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

  bool _looksLikeUtageSong(Song s) {
    final upper = s.type.toUpperCase();
    if (upper == 'UTG' || upper == 'UTAGE') return true;
    return s.id.length >= 6 &&
        s.id.startsWith('1') &&
        s.level.length == 1 &&
        s.level.first.contains('?');
  }

  Future<void> _applySongSelection(Song s) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final isUtage = _looksLikeUtageSong(s);
    final diffIdx = isUtage ? 0 : _config.difficulty.levelIndex;
    final rec = await _lookupCachedRecord(s.id, diffIdx);
    if (!mounted) return;
    final next = _config.applySongAndRecord(
      song: s,
      preferredDifficulty: _config.difficulty,
      record: rec,
    );
    _updateConfig(next, syncControllers: true);
    if (rec != null) {
      AppToast.show('已带入乐曲元数据与本地成绩', tone: AppToastTone.success);
    } else {
      AppToast.show('已带入乐曲元数据（本地暂无该难度成绩）');
    }
  }

  Future<void> _pullCurrentSongRecord() async {
    final sid = _config.songId;
    if (sid == null || sid.isEmpty) {
      AppToast.show('请先从下方曲库选择一首乐曲', tone: AppToastTone.warning);
      return;
    }
    final rec = await _lookupCachedRecord(sid, _config.difficulty.levelIndex);
    if (!mounted) return;
    if (rec == null) {
      AppToast.show('本地暂无该谱面的成绩缓存', tone: AppToastTone.warning);
      return;
    }
    final parsedAch = rec['achievements'] is num
        ? (rec['achievements'] as num).toDouble()
        : double.tryParse(rec['achievements']?.toString() ?? '');
    final parsedDx = rec['dxScore'] is num
        ? (rec['dxScore'] as num).toInt()
        : int.tryParse(rec['dxScore']?.toString() ?? '');
    _updateConfig(
      _config.copyWith(
        showScore: true,
        achievement: parsedAch ?? _config.achievement,
        dxScore: parsedDx ?? _config.dxScore,
        clearDxStarOverride: true,
        clearBadge: TrackStartClearBadge.fromCode(rec['fc']?.toString()),
        syncBadge: TrackStartSyncBadge.fromCode(rec['fs']?.toString()),
      ),
      syncControllers: true,
    );
    AppToast.show('已同步本地真实成绩', tone: AppToastTone.success);
  }

  Future<void> _exportWithQualitySheet() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final snapConfig = _config;
    final snapFont = SubMonitorFontService.instance.effectiveFontFamily;
    final snapMaruFont = SubMonitorFontService.instance.effectiveMaruFontFamily;
    await TrackStartAssetCache.instance.preloadAll(snapConfig);
    if (!mounted) return;

    final canvasW = TrackStartPreviewCanvas.canvasWidthFor(
      snapConfig.frameAspect,
    );
    final quality = await ExportQualitySelector.show(
      context,
      estimatedPngSize: snapConfig.frameAspect == TrackStartFrameAspect.widescreen16x9
          ? 2400 * 1024
          : 1650 * 1024,
      showThemePicker: false,
      exportingLabel: '主屏开场预览',
      previewBuilder: (_, __) => SizedBox(
        width: canvasW,
        height: TrackStartPreviewCanvas.canvasHeight,
        child: TrackStartPreviewCanvas(
          config: snapConfig,
          fontFamily: snapFont,
          maruFontFamily: snapMaruFont,
        ),
      ),
    );
    if (quality == null || !mounted) return;

    final isTransparent =
        snapConfig.frameAspect == TrackStartFrameAspect.circleTransparent;
    if (isTransparent && quality.jpegQuality != null) {
      AppToast.show('纯圆透明画幅将自动以 PNG 保存以保留透明通道');
    }
    final effectiveJpegQuality = isTransparent ? null : quality.jpegQuality;
    final sid = snapConfig.songId;

    BackgroundExport.run(
      label: '主屏开场预览',
      task: (exportContext) async {
        await TrackStartAssetCache.instance.preloadAll(snapConfig);
        if (!exportContext.mounted) return null;
        return PosterExportUtil.captureAndSave(
          exportContext,
          width: canvasW,
          filePrefix: 'trackstart_${snapConfig.theme.code}',
          subDir: '主屏开场',
          songIds: sid != null && sid.isNotEmpty ? [sid] : const [],
          jpegQuality: effectiveJpegQuality,
          logTag: 'TrackStartPreviewPage',
          builder: (_) => SizedBox(
            width: canvasW,
            height: TrackStartPreviewCanvas.canvasHeight,
            child: TrackStartPreviewCanvas(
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
                      child: TrackStartPreviewCanvas(
                        config: _config,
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

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fontSvc = SubMonitorFontService.instance;

    return BackgroundPageScaffold(
      title: '主屏开场预览',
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
                        onTap: _openFullscreen,
                        child: Container(
                          constraints: const BoxConstraints(maxHeight: 230),
                          decoration: BoxDecoration(
                            color: _config.frameAspect ==
                                    TrackStartFrameAspect.circleTransparent
                                ? AppSurfaces.inset(context)
                                : Colors.black,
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
                          child: Center(
                            child: TrackStartPreviewCanvas(
                              config: _config,
                              fontFamily: fontSvc.effectiveFontFamily,
                              maruFontFamily: fontSvc.effectiveMaruFontFamily,
                              borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusMedium - 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      NoRipple(
                        child: SegmentedTabs(
                          height: 42,
                          items: const [
                            SegmentedTabItem('16:9 机台'),
                            SegmentedTabItem('1:1 黑底'),
                            SegmentedTabItem('纯圆透明'),
                          ],
                          selectedIndex: _config.frameAspect.index,
                          onChanged: (idx) {
                            final aspect = TrackStartFrameAspect.values[idx];
                            if (_config.frameAspect != aspect) {
                              _updateConfig(_config.copyWith(frameAspect: aspect));
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterPill(
                              label: '全屏放大',
                              selected: false,
                              onTap: _openFullscreen,
                            ),
                            const SizedBox(width: 10),
                            FilterPill(
                              label: '同步本地成绩',
                              selected: false,
                              onTap: _pullCurrentSongRecord,
                            ),
                            const SizedBox(width: 10),
                            FilterPill(
                              label: _fontPillLabel(fontSvc),
                              selected: fontSvc.isLoaded,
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
                      color: AppSurfaces.card(context),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(AppDesignTokens.radiusCard),
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: NoRipple(
                            child: UnderlineTabs(
                              labels: _tabLabels,
                              selectedIndex: _tabIndex,
                              onChanged: _selectTab,
                            ),
                          ),
                        ),
                        Expanded(
                          child: PageView(
                            controller: _pageController,
                            onPageChanged: (idx) {
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() => _tabIndex = idx);
                            },
                            children: [
                              _buildMusicScoreTab(context),
                              _buildThemeAppearanceTab(context),
                              _buildDetailsTab(context),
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

  String _fontPillLabel(SubMonitorFontService svc) {
    if (svc.isLoaded) return '机台字体 ✓';
    if (svc.isDownloading) {
      final pct = svc.downloadProgress;
      return pct == null ? '字体下载中…' : '下载 ${(pct * 100).round()}%';
    }
    return '下载机台字体';
  }

  // -------------------------------------------------------------------------
  // Tab 1: 乐曲与成绩
  // -------------------------------------------------------------------------
  Widget _buildMusicScoreTab(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final visibleSongs = _songResults.take(50).toList(growable: false);
    final diffColors = const {
      SubMonitorChartDifficulty.basic: Color(0xFF28B446),
      SubMonitorChartDifficulty.advanced: Color(0xFFE69819),
      SubMonitorChartDifficulty.expert: Color(0xFFE64650),
      SubMonitorChartDifficulty.master: Color(0xFF9A3EE6),
      SubMonitorChartDifficulty.remaster: Color(0xFFD6A8FF),
      SubMonitorChartDifficulty.utage: Color(0xFFFF66CC),
    };

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSectionLabel(context, '谱面类型与难度'),
                NoRipple(
                  child: SegmentedTabs(
                    height: 40,
                    items: const [
                      SegmentedTabItem('ST'),
                      SegmentedTabItem('DX'),
                      SegmentedTabItem('宴会场'),
                    ],
                    selectedIndex: _config.chartType.index,
                    onChanged: (idx) {
                      final type = SubMonitorChartType.values[idx];
                      final nextDiff = type == SubMonitorChartType.utage
                          ? SubMonitorChartDifficulty.utage
                          : (_config.difficulty == SubMonitorChartDifficulty.utage
                              ? SubMonitorChartDifficulty.master
                              : _config.difficulty);
                      final nextLv = type == SubMonitorChartType.utage &&
                              !_config.levelLabel.contains('?')
                          ? '12?'
                          : (type != SubMonitorChartType.utage &&
                                  _config.levelLabel.contains('?')
                              ? '14+'
                              : _config.levelLabel);
                      _syncController(_levelCtrl, nextLv);
                      _updateConfig(
                        _config.copyWith(
                          chartType: type,
                          difficulty: nextDiff,
                          levelLabel: nextLv,
                        ),
                      );
                    },
                  ),
                ),
                if (_config.chartType != SubMonitorChartType.utage) ...[
                  const SizedBox(height: 12),
                  NoRipple(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final diff in const [
                            SubMonitorChartDifficulty.basic,
                            SubMonitorChartDifficulty.advanced,
                            SubMonitorChartDifficulty.expert,
                            SubMonitorChartDifficulty.master,
                            SubMonitorChartDifficulty.remaster,
                          ]) ...[
                            ChoiceChip(
                              label: Text(_diffLabel(diff)),
                              selected: _config.difficulty == diff,
                              selectedColor:
                                  diffColors[diff]!.withValues(alpha: 0.22),
                              side: BorderSide(
                                color: _config.difficulty == diff
                                    ? diffColors[diff]!
                                    : cs.outlineVariant,
                              ),
                              onSelected: (_) => _updateConfig(
                                _config.copyWith(difficulty: diff),
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppSwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('显示成绩信息'),
                        subtitle: const Text('关闭后呈现未游玩状态（仅曲名、曲师、谱师与 BPM）'),
                        value: _config.showScore,
                        onChanged: (v) => _updateConfig(
                          _config.copyWith(showScore: v),
                        ),
                      ),
                      if (_config.showScore) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: _achCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                  decimal: true,
                                ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d{0,3}(\.\d{0,4})?'),
                                  ),
                                ],
                                decoration: _labeledInputDecoration(
                                  context,
                                  labelText: '达成率 (%)',
                                  fillColor: AppSurfaces.card(context),
                                ),
                                onChanged: (v) {
                                  final parsed = double.tryParse(v.trim());
                                  if (parsed != null) {
                                    _updateConfig(
                                      _config.copyWith(
                                        achievement: parsed.clamp(0.0, 999.9999),
                                      ),
                                      coalesce: true,
                                    );
                                  }
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _dxCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _labeledInputDecoration(
                                  context,
                                  labelText: 'DX 分数',
                                  fillColor: AppSurfaces.card(context),
                                ),
                                onChanged: (v) {
                                  final parsed = int.tryParse(v.trim()) ?? 0;
                                  _updateConfig(
                                    _config.copyWith(dxScore: parsed),
                                    coalesce: true,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: _maxDxCtrl,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: _labeledInputDecoration(
                                  context,
                                  labelText: 'DX 满分',
                                  fillColor: AppSurfaces.card(context),
                                ),
                                onChanged: (v) {
                                  final parsed = int.tryParse(v.trim()) ?? 0;
                                  _updateConfig(
                                    _config.copyWith(maxDxScore: parsed),
                                    coalesce: true,
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              for (final p in const [
                                101.0,
                                100.9837,
                                100.5,
                                100.0,
                                97.5,
                              ]) ...[
                                FilterPill(
                                  label: p == 100.9837
                                      ? '100.9837%'
                                      : '${p.toStringAsFixed(1)}%',
                                  selected:
                                      (_config.achievement - p).abs() < 0.0001,
                                  onTap: () {
                                    _syncController(
                                      _achCtrl,
                                      p.toStringAsFixed(4),
                                    );
                                    _updateConfig(
                                      _config.copyWith(achievement: p),
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                              ],
                              FilterPill(
                                label: 'AP+ 满星',
                                selected: false,
                                onTap: () {
                                  final maxDx = _config.maxDxScore > 0
                                      ? _config.maxDxScore
                                      : 3000;
                                  _syncController(_achCtrl, '101.0000');
                                  _syncController(_dxCtrl, maxDx.toString());
                                  _updateConfig(
                                    _config.copyWith(
                                      achievement: 101.0,
                                      dxScore: maxDx,
                                      clearDxStarOverride: true,
                                      clearBadge: TrackStartClearBadge.app,
                                      syncBadge: TrackStartSyncBadge.fdxp,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              Text(
                                'Clear：',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(color: cs.onSurfaceVariant),
                              ),
                              const SizedBox(width: 4),
                              for (final cb in TrackStartClearBadge.values) ...[
                                FilterPill(
                                  label: cb.label,
                                  selected: _config.clearBadge == cb,
                                  onTap: () => _updateConfig(
                                    _config.copyWith(clearBadge: cb),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              Text(
                                'Sync：',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(color: cs.onSurfaceVariant),
                              ),
                              const SizedBox(width: 4),
                              for (final sb in TrackStartSyncBadge.values) ...[
                                FilterPill(
                                  label: sb.label,
                                  selected: _config.syncBadge == sb,
                                  onTap: () => _updateConfig(
                                    _config.copyWith(syncBadge: sb),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              Text(
                                'DX星：',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(color: cs.onSurfaceVariant),
                              ),
                              const SizedBox(width: 4),
                              FilterPill(
                                label: '自动(${_config.effectiveDxStars}★)',
                                selected: _config.dxStarOverride == null,
                                onTap: () => _updateConfig(
                                  _config.copyWith(clearDxStarOverride: true),
                                ),
                              ),
                              const SizedBox(width: 8),
                              for (var s = 0; s <= 5; s++) ...[
                                FilterPill(
                                  label: '$s★',
                                  selected: _config.dxStarOverride == s,
                                  onTap: () => _updateConfig(
                                    _config.copyWith(dxStarOverride: s),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                            ],
                          ),
                        ),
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
              SizedBox(
                height: 2,
                child: (_loadingSongs && visibleSongs.isNotEmpty)
                    ? SmoothLinearProgressIndicator(
                        minHeight: 2,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation(cs.primary),
                      )
                    : null,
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
            child: _loadingSongs && visibleSongs.isEmpty
                ? const Padding(
                    key: ValueKey('ts_songs_loading'),
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : visibleSongs.isEmpty
                    ? Padding(
                        key: ValueKey('ts_songs_empty_$_songQuery'),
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
                        final token = 'ts_songs|$_songQuery|$_songResultRev';
                        return Padding(
                          key: ValueKey(token),
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (var i = 0; i < visibleSongs.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    indent: 16,
                                    endIndent: 16,
                                    color: AppSurfaces.hairline(context),
                                  ),
                                () {
                                  final s = visibleSongs[i];
                                  final isUtg = _looksLikeUtageSong(s);
                                  final idx = _config.difficulty.levelIndex;
                                  final lvText = isUtg
                                      ? (s.level.isNotEmpty
                                          ? s.level.first
                                          : '12?')
                                      : (idx < s.level.length
                                          ? s.level[idx]
                                          : (s.level.isNotEmpty
                                              ? s.level.last
                                              : '13+'));
                                  return _songEntrance.wrap(
                                    token,
                                    i,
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
                                        '${isUtg ? '宴会场' : StringUtil.getTypeDisplay(s.type)} · $lvText · #${s.id}',
                                      ),
                                      onTap: () => unawaited(
                                        _applySongSelection(s),
                                      ),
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

  // -------------------------------------------------------------------------
  // Tab 2: 主题与外观
  // -------------------------------------------------------------------------
  Widget _buildThemeAppearanceTab(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const themeSwatches = <TrackStartTheme, List<Color>>{
      TrackStartTheme.deluxe: [Color(0xFFC2EBFF), Color(0xFFFFD8C8), Color(0xFF14D6C8)],
      TrackStartTheme.festival: [Color(0xFFC2EBFF), Color(0xFFFFAC38), Color(0xFF2834A6)],
      TrackStartTheme.buddies: [Color(0xFF5DC7FF), Color(0xFFFF962E), Color(0xFF1A845B)],
      TrackStartTheme.prism: [Color(0xFFC7E9FF), Color(0xFFE7DCFF), Color(0xFF5D53BA)],
      TrackStartTheme.universe: [Color(0xFF14184D), Color(0xFF6A52D1), Color(0xFFA9B8FF)],
      TrackStartTheme.splash: [Color(0xFF2DB6FF), Color(0xFF8BE2FF), Color(0xFF0E68B8)],
      TrackStartTheme.utage: [Color(0xFF42104F), Color(0xFFD63CB8), Color(0xFFFFD859)],
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        _buildSectionLabel(context, '主屏版本主题'),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.55,
          children: [
            for (final t in TrackStartTheme.values)
              () {
                final selected = _config.theme == t;
                final colors = themeSwatches[t]!;
                return PressScale(
                  scale: 0.97,
                  child: InkWell(
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    onTap: () => _updateConfig(_config.copyWith(theme: t)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.primaryContainer.withValues(alpha: 0.38)
                            : AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                        border: Border.all(
                          color: selected ? cs.primary : cs.outlineVariant,
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: colors,
                              ),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.7),
                                width: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              t.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }(),
          ],
        ),
        const SizedBox(height: 24),
        _buildSectionLabel(context, '底部小角色'),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2.30,
          children: [
            for (final m in TrackStartMascot.values)
              () {
                final selected = _config.mascot == m;
                final asset = TrackStartAssetCache.mascotAssetPath(m);
                return PressScale(
                  scale: 0.97,
                  child: InkWell(
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    onTap: () => _updateConfig(_config.copyWith(mascot: m)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? cs.primaryContainer.withValues(alpha: 0.38)
                            : AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                        border: Border.all(
                          color: selected ? cs.primary : cs.outlineVariant,
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 34,
                            height: 34,
                            child: asset != null
                                ? Image.asset(asset, fit: BoxFit.contain)
                                : Icon(
                                    Icons.visibility_off_outlined,
                                    size: 20,
                                    color: cs.onSurfaceVariant,
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              m.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }(),
          ],
        ),
        const SizedBox(height: 24),
        _buildSectionLabel(context, '语言与 TRACK 栏'),
        NoRipple(
          child: SegmentedTabs(
            height: 40,
            items: const [
              SegmentedTabItem('英文 TRACK / DXSCORE'),
              SegmentedTabItem('中文 曲目 / DX分数'),
            ],
            selectedIndex: _config.uiLanguage.index,
            onChanged: (idx) => _updateConfig(
              _config.copyWith(
                uiLanguage: SubMonitorUiLanguage.values[idx],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        NoRipple(
          child: SegmentedTabs(
            height: 40,
            items: const [
              SegmentedTabItem('常规 TRACK X/Y'),
              SegmentedTabItem('仅数字 TRACK X'),
            ],
            selectedIndex: _config.trackMode.index,
            onChanged: (idx) => _updateConfig(
              _config.copyWith(
                trackMode: SubMonitorTrackDisplayMode.values[idx],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStepperChip(
                context,
                label: '当前',
                value: _config.trackNumber,
                max: _config.trackMode == SubMonitorTrackDisplayMode.normal
                    ? _config.trackTotal
                    : 9,
                onChanged: (v) => _updateConfig(
                  _config.copyWith(trackNumber: v),
                ),
              ),
            ),
            if (_config.trackMode == SubMonitorTrackDisplayMode.normal) ...[
              const SizedBox(width: 12),
              Expanded(
                child: _buildStepperChip(
                  context,
                  label: '总曲数',
                  value: _config.trackTotal,
                  max: 9,
                  onChanged: (v) => _updateConfig(
                    _config.copyWith(trackTotal: v),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  // -------------------------------------------------------------------------
  // Tab 3: 文本与细节
  // -------------------------------------------------------------------------
  Widget _buildDetailsTab(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
      children: [
        _buildSectionLabel(context, '乐曲文本'),
        TextField(
          controller: _titleCtrl,
          decoration: _labeledInputDecoration(
            context,
            labelText: '乐曲标题',
          ),
          onChanged: (v) => _updateConfig(
            _config.copyWith(songTitle: v),
            coalesce: true,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _artistCtrl,
          decoration: _labeledInputDecoration(
            context,
            labelText: '曲师 / 艺术家',
          ),
          onChanged: (v) => _updateConfig(
            _config.copyWith(artist: v),
            coalesce: true,
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _charterCtrl,
          decoration: _labeledInputDecoration(
            context,
            labelText: '谱师 (NOTES DESIGNER)',
          ),
          onChanged: (v) => _updateConfig(
            _config.copyWith(charter: v),
            coalesce: true,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _bpmCtrl,
                decoration: _labeledInputDecoration(
                  context,
                  labelText: 'BPM',
                ),
                onChanged: (v) => _updateConfig(
                  _config.copyWith(bpmText: v),
                  coalesce: true,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _levelCtrl,
                decoration: _labeledInputDecoration(
                  context,
                  labelText: '等级（如 14+ / 12?）',
                ),
                onChanged: (v) => _updateConfig(
                  _config.copyWith(levelLabel: v),
                  coalesce: true,
                ),
              ),
            ),
          ],
        ),
        if (_config.chartType == SubMonitorChartType.utage) ...[
          const SizedBox(height: 22),
          _buildSectionLabel(context, '宴会场选项'),
          Row(
            children: [
              SizedBox(
                width: 112,
                child: TextField(
                  controller: _utageKanjiCtrl,
                  inputFormatters: [LengthLimitingTextInputFormatter(2)],
                  decoration: _labeledInputDecoration(
                    context,
                    labelText: '宴谱分类字',
                  ),
                  onChanged: (v) => _updateConfig(
                    _config.copyWith(utageKanji: v),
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
                          selected: _config.utageKanji.trim() == k,
                          onTap: () {
                            _syncController(_utageKanjiCtrl, k);
                            _updateConfig(_config.copyWith(utageKanji: k));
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
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: AppSwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('双人协力标签 (2P)'),
              value: _config.isUtageBuddy,
              onChanged: (v) => _updateConfig(
                _config.copyWith(isUtageBuddy: v),
              ),
            ),
          ),
        ],
        const SizedBox(height: 22),
        _buildSectionLabel(context, '额外标识'),
        Container(
          decoration: BoxDecoration(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: AppSwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('显示 LONG 徽章'),
            subtitle: const Text('在卡片顶部显示长曲标识'),
            value: _config.isLong,
            onChanged: (v) => _updateConfig(_config.copyWith(isLong: v)),
          ),
        ),
      ],
    );
  }

  String _diffLabel(SubMonitorChartDifficulty d) => switch (d) {
        SubMonitorChartDifficulty.basic => 'BASIC',
        SubMonitorChartDifficulty.advanced => 'ADVANCED',
        SubMonitorChartDifficulty.expert => 'EXPERT',
        SubMonitorChartDifficulty.master => 'MASTER',
        SubMonitorChartDifficulty.remaster => 'Re:MASTER',
        SubMonitorChartDifficulty.utage => '宴会场',
      };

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
    Color? fillColor,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InputDecoration(
      labelText: labelText,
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
}
