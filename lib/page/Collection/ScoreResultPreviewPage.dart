import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../entity/DivingFish/Song.dart';
import '../../entity/LuoXue/Collection.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Account/AccountStore.dart';
import '../../service/Collection/CollectionSearchService.dart';
import '../../service/Collection/PreviewChart.dart';
import '../../service/Collection/ScoreResultPresetStore.dart';
import '../../service/Collection/SubMonitorFontService.dart';
import '../../service/Collection/SubMonitorPresetStore.dart';
import '../../service/Collection/TrackStartPresetStore.dart';
import '../../service/History/ChartLastPlayService.dart';
import '../../service/Library/SongSearchService.dart';
import '../../service/System/BackgroundExportService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/ExportQualitySelector.dart';
import '../../utils/PosterExportUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AppSwitch.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/ScoreResultPreviewCanvas.dart';
import 'SubMonitorPreviewPage.dart';

/// 单首谱面官机结算预览与导出页（#48）：联动副屏搭配（背景/姓名框）与图鉴搭档。
class ScoreResultPreviewPage extends StatefulWidget {
  const ScoreResultPreviewPage({
    super.key,
    this.initialSongId,
    this.initialDifficulty,
    this.initialLevelIndex,
    this.initialSong,
    this.initialRecord,
  });

  final String? initialSongId;
  final SubMonitorChartDifficulty? initialDifficulty;
  final int? initialLevelIndex;
  final Song? initialSong;
  final Map<String, dynamic>? initialRecord;

  @override
  State<ScoreResultPreviewPage> createState() => _ScoreResultPreviewPageState();
}

class _ScoreResultPreviewPageState extends State<ScoreResultPreviewPage> {
  ScoreResultConfig _config = const ScoreResultConfig();
  SubMonitorConfig _subConfig = const SubMonitorConfig();
  bool _loading = true;
  int _tabIndex = 0;
  Timer? _saveDebounce;

  // 搜索状态
  final _songSearchCtrl = TextEditingController();
  final _partnerSearchCtrl = TextEditingController();
  List<Song> _songResults = const [];
  List<Collection> _partnerResults = const [];
  bool _loadingSongs = false;
  bool _loadingPartners = false;
  Timer? _songTimer;
  Timer? _partnerTimer;
  int _songGen = 0;
  int _partnerGen = 0;

  // 配置控制器（在草稿加载完成后创建）
  TextEditingController? _achCtrl;
  TextEditingController? _prevBestCtrl;
  TextEditingController? _dxCtrl;
  TextEditingController? _maxDxCtrl;
  TextEditingController? _dxDeltaCtrl;
  TextEditingController? _ratingCtrl;
  TextEditingController? _ratingDeltaCtrl;
  TextEditingController? _versionCtrl;
  TextEditingController? _critCtrl;
  TextEditingController? _perfCtrl;
  TextEditingController? _greatCtrl;
  TextEditingController? _goodCtrl;
  TextEditingController? _missCtrl;
  TextEditingController? _fastCtrl;
  TextEditingController? _lateCtrl;
  TextEditingController? _maxComboCtrl;
  TextEditingController? _totalComboCtrl;
  TextEditingController? _maxSyncCtrl;
  TextEditingController? _totalSyncCtrl;

  @override
  void initState() {
    super.initState();
    SubMonitorFontService.instance.addListener(_onFontChanged);
    unawaited(_initAll());
  }

  @override
  void dispose() {
    SubMonitorFontService.instance.removeListener(_onFontChanged);
    _saveDebounce?.cancel();
    _songTimer?.cancel();
    _partnerTimer?.cancel();
    unawaited(ScoreResultPresetStore.instance.saveDraft(_config));
    _songSearchCtrl.dispose();
    _partnerSearchCtrl.dispose();
    _achCtrl?.dispose();
    _prevBestCtrl?.dispose();
    _dxCtrl?.dispose();
    _maxDxCtrl?.dispose();
    _dxDeltaCtrl?.dispose();
    _ratingCtrl?.dispose();
    _ratingDeltaCtrl?.dispose();
    _versionCtrl?.dispose();
    _critCtrl?.dispose();
    _perfCtrl?.dispose();
    _greatCtrl?.dispose();
    _goodCtrl?.dispose();
    _missCtrl?.dispose();
    _fastCtrl?.dispose();
    _lateCtrl?.dispose();
    _maxComboCtrl?.dispose();
    _totalComboCtrl?.dispose();
    _maxSyncCtrl?.dispose();
    _totalSyncCtrl?.dispose();
    super.dispose();
  }

  void _onFontChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _initAll() async {
    unawaited(SubMonitorFontService.instance.loadCachedIfPresent());
    var initial = await ScoreResultPresetStore.instance.loadDraft();
    final subDraft = await SubMonitorPresetStore.instance.loadDraft();
    if (!mounted) return;

    final sid = widget.initialSongId?.trim();
    if (widget.initialSong != null || (sid != null && sid.isNotEmpty)) {
      final song = widget.initialSong ?? await PreviewChart.findSong(sid!);
      if (!mounted) return;
      if (song != null) {
        final selected = PreviewChart(
          song,
          widget.initialDifficulty ?? initial.difficulty,
          utageIndex: widget.initialLevelIndex ?? 0,
        );
        final record = await selected.lookup(initial: widget.initialRecord);
        if (!mounted) return;
        initial = initial.applySongAndRecord(
          selected,
          record,
          playerRating:
              subDraft.rating > 0 ? subDraft.rating : initial.playerRating,
        );
      }
    }

    _config = initial;
    _subConfig = subDraft;
    _createControllers(initial);
    setState(() => _loading = false);
    unawaited(_searchSongs(''));
    unawaited(_searchPartners(''));
  }

  void _createControllers(ScoreResultConfig c) {
    final j = c.judgements;
    _achCtrl = TextEditingController(text: c.achievement.toStringAsFixed(4));
    _prevBestCtrl = TextEditingController(
      text: c.previousBest?.toStringAsFixed(4) ?? '',
    );
    _dxCtrl = TextEditingController(text: '${c.dxScore}');
    _maxDxCtrl = TextEditingController(text: '${c.maxDxScore}');
    _dxDeltaCtrl = TextEditingController(text: c.dxScoreDelta?.toString() ?? '');
    _ratingCtrl = TextEditingController(text: '${c.playerRating}');
    _ratingDeltaCtrl =
        TextEditingController(text: c.ratingDelta?.toString() ?? '');
    _versionCtrl = TextEditingController(text: c.versionText);
    _critCtrl = TextEditingController(text: j.critical?.toString() ?? '');
    _perfCtrl = TextEditingController(text: j.perfect?.toString() ?? '');
    _greatCtrl = TextEditingController(text: j.great?.toString() ?? '');
    _goodCtrl = TextEditingController(text: j.good?.toString() ?? '');
    _missCtrl = TextEditingController(text: j.miss?.toString() ?? '');
    _fastCtrl = TextEditingController(text: j.fast?.toString() ?? '');
    _lateCtrl = TextEditingController(text: j.late?.toString() ?? '');
    _maxComboCtrl = TextEditingController(text: j.maxCombo?.toString() ?? '');
    _totalComboCtrl = TextEditingController(text: j.totalCombo?.toString() ?? '');
    _maxSyncCtrl = TextEditingController(text: j.maxSync?.toString() ?? '');
    _totalSyncCtrl = TextEditingController(text: j.totalSync?.toString() ?? '');
  }

  void _syncScoreControllers(ScoreResultConfig c) {
    _achCtrl?.text = c.achievement.toStringAsFixed(4);
    _prevBestCtrl?.text = c.previousBest?.toStringAsFixed(4) ?? '';
    _dxCtrl?.text = '${c.dxScore}';
    _maxDxCtrl?.text = '${c.maxDxScore}';
    _dxDeltaCtrl?.text = c.dxScoreDelta?.toString() ?? '';
    _ratingCtrl?.text = '${c.playerRating}';
  }

  void _update(ScoreResultConfig next) {
    setState(() => _config = next);
    _saveDebounce?.cancel();
    _saveDebounce = Timer(const Duration(milliseconds: 450), () {
      unawaited(ScoreResultPresetStore.instance.saveDraft(_config));
    });
  }

  Future<void> _searchSongs(String query) async {
    final gen = ++_songGen;
    setState(() => _loadingSongs = true);
    try {
      final list = await SongSearchService.searchSongs(query);
      if (!mounted || gen != _songGen) return;
      setState(() {
        _songResults = list.take(20).toList(growable: false);
        _loadingSongs = false;
      });
    } catch (_) {
      if (mounted && gen == _songGen) setState(() => _loadingSongs = false);
    }
  }

  Future<void> _searchPartners(String query) async {
    final gen = ++_partnerGen;
    setState(() => _loadingPartners = true);
    try {
      final list = await CollectionSearchService()
          .searchCollections(query, 'partners');
      if (!mounted || gen != _partnerGen) return;
      setState(() {
        _partnerResults = list.take(24).toList(growable: false);
        _loadingPartners = false;
      });
    } catch (_) {
      if (mounted && gen == _partnerGen) {
        setState(() => _loadingPartners = false);
      }
    }
  }

  Future<void> _selectSong(Song song) async {
    final selected = PreviewChart(song, _config.difficulty);
    final record = await selected.lookup();
    if (!mounted) return;
    final next = _config.applySongAndRecord(selected, record);
    _syncScoreControllers(next);
    _update(next);
  }

  Future<void> _loadBestScore() async {
    final sid = _config.songId;
    if (sid == null || sid.isEmpty) return;
    final song = await PreviewChart.findSong(sid);
    if (song == null || !mounted) return;
    final selected = PreviewChart(
      song,
      _config.difficulty,
      utageIndex: _config.utageIndex,
    );
    final record = await selected.lookup();
    if (!mounted) return;
    final next = _config.applySongAndRecord(selected, record);
    _syncScoreControllers(next);
    _update(next);
  }

  Future<void> _loadLastPlay() async {
    final sid = int.tryParse(_config.songId ?? '') ?? 0;
    if (sid <= 0) return;
    String? lxnsCode;
    if (CurrentDataSourceNotifier.instance.value == RefreshDataSource.luoxue) {
      lxnsCode = await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue);
    }
    final entries = await ChartLastPlayService.instance.loadForChart(
      songId: sid,
      levelIndex: _config.difficulty.levelIndex,
      lxnsFriendCode: lxnsCode,
      limit: 1,
    );
    if (!mounted) return;
    if (entries.isEmpty) {
      AppToast.show(context.l10n.scoreResultNoLastPlay,
          tone: AppToastTone.warning);
      return;
    }
    final next = _config.applyLastPlay(entries.first);
    _syncScoreControllers(next);
    _update(next);
  }

  Future<void> _editSubMonitor() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SubMonitorPreviewPage()),
    );
    final refreshed = await SubMonitorPresetStore.instance.loadDraft();
    if (!mounted) return;
    setState(() => _subConfig = refreshed);
  }

  Future<void> _openFullscreen() async {
    final fontSvc = SubMonitorFontService.instance;
    await Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (ctx) => Scaffold(
          backgroundColor: const Color(0xFF0A0A10),
          body: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  maxScale: 4,
                  child: ScoreResultPreviewCanvas(
                    config: _config,
                    subMonitorConfig: _subConfig,
                    fontFamily: fontSvc.effectiveFontFamily,
                    maruFontFamily: fontSvc.effectiveMaruFontFamily,
                  ),
                ),
              ),
              Positioned(
                top: MediaQuery.paddingOf(ctx).top + 10,
                right: 12,
                child: IconButton.filledTonal(
                  onPressed: () => Navigator.of(ctx).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportImage() async {
    final configSnapshot = _config;
    final subSnapshot = _subConfig;
    final fontFamily = SubMonitorFontService.instance.effectiveFontFamily;
    final maruFontFamily =
        SubMonitorFontService.instance.effectiveMaruFontFamily;
    final isDual = configSnapshot.layoutMode == ScoreResultLayoutMode.dualCabinet;
    final width = isDual
        ? ScoreResultPreviewCanvas.dualWidth
        : ScoreResultPreviewCanvas.mainSize;
    final height = isDual
        ? ScoreResultPreviewCanvas.dualHeight
        : ScoreResultPreviewCanvas.mainSize;
    final label = context.l10n.scoreResultPreviewTitle;

    final quality = await ExportQualitySelector.show(
      context,
      estimatedPngSize: isDual ? 1800000 : 1200000,
      exportingLabel: label,
      previewBuilder: (_, __) => ScoreResultPreviewCanvas(
        config: configSnapshot,
        subMonitorConfig: subSnapshot,
        fontFamily: fontFamily,
        maruFontFamily: maruFontFamily,
      ),
    );
    if (quality == null || !mounted) return;
    BackgroundExport.run(
      label: label,
      task: (exportCtx) => PosterExportUtil.captureAndSave(
        exportCtx,
        width: width,
        filePrefix: 'chiffonmai_result_${configSnapshot.songId ?? 'chart'}',
        subDir: '结算预览',
        songIds: {
          if (configSnapshot.songId != null &&
              configSnapshot.songId!.isNotEmpty)
            configSnapshot.songId!,
        },
        jpegQuality: quality.jpegQuality,
        logTag: 'ScoreResultExport',
        builder: (_) => SizedBox(
          width: width,
          height: height,
          child: ScoreResultPreviewCanvas(
            config: configSnapshot,
            subMonitorConfig: subSnapshot,
            fontFamily: fontFamily,
            maruFontFamily: maruFontFamily,
            exportMode: true,
          ),
        ),
      ),
    );
  }

  void _updateJudgements(ScoreResultJudgements next) {
    _update(_config.copyWith(judgements: next));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fontSvc = SubMonitorFontService.instance;
    final bottomPadding = 24 + MediaQuery.paddingOf(context).bottom;

    return BackgroundPageScaffold(
      title: l10n.scoreResultPreviewTitle,
      resizeToAvoidBottomInset: false,
      actions: [
        IconButton(
          tooltip: l10n.scoreResultFullscreen,
          onPressed: _loading ? null : _openFullscreen,
          icon: const Icon(Icons.open_in_full_rounded, size: 20),
        ),
        IconButton(
          tooltip: l10n.scoreResultExport,
          onPressed: _loading ? null : _exportImage,
          icon: const Icon(Icons.ios_share_rounded, size: 20),
        ),
      ],
      child: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // 顶部固定实时预览画布
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    4,
                    AppDesignTokens.gutter,
                    10,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * 0.36,
                    ),
                    child: GestureDetector(
                      onTap: _openFullscreen,
                      child: Center(
                        child: ScoreResultPreviewCanvas(
                          config: _config,
                          subMonitorConfig: _subConfig,
                          fontFamily: fontSvc.effectiveFontFamily,
                          maruFontFamily: fontSvc.effectiveMaruFontFamily,
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesignTokens.gutter,
                  ),
                  child: SegmentedTabs(
                    height: 38,
                    items: [
                      SegmentedTabItem(l10n.scoreResultTabScore),
                      SegmentedTabItem(l10n.scoreResultTabStyle),
                      SegmentedTabItem(l10n.scoreResultTabDetails),
                    ],
                    selectedIndex: _tabIndex,
                    onChanged: (i) {
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => _tabIndex = i);
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                      AppDesignTokens.gutter,
                      0,
                      AppDesignTokens.gutter,
                      bottomPadding,
                    ),
                    child: switch (_tabIndex) {
                      0 => _buildScoreTab(context),
                      1 => _buildStyleTab(context),
                      _ => _buildDetailsTab(context),
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildScoreTab(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: _loadBestScore,
                      icon: const Icon(Icons.emoji_events_outlined, size: 17),
                      label: Text(l10n.scoreResultLoadBest),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _loadLastPlay,
                      icon: const Icon(Icons.history_rounded, size: 17),
                      label: Text(l10n.scoreResultLoadLastPlay),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _songSearchCtrl,
                onChanged: (val) {
                  _songTimer?.cancel();
                  _songTimer = Timer(
                    const Duration(milliseconds: 280),
                    () => _searchSongs(val),
                  );
                },
                decoration: const InputDecoration().insetLabel(context).copyWith(
                      labelText: l10n.featureSearch,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    ),
              ),
              if (_loadingSongs)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (_songResults.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _songResults.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, i) {
                      final song = _songResults[i];
                      final typeLabel = StringUtil.formatSongType(song.type);
                      final selected = song.id == _config.songId;
                      return FilterPill(
                        label: '${song.title} ($typeLabel)',
                        selected: selected,
                        onTap: () => _selectSong(song),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final diff in SubMonitorChartDifficulty.values)
                    FilterPill(
                      label: diff.name.toUpperCase(),
                      selected: _config.difficulty == diff,
                      onTap: () async {
                        final next = _config.copyWith(difficulty: diff);
                        _update(next);
                        await _loadBestScore();
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _achCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (v) {
                        final parsed = double.tryParse(v);
                        if (parsed != null && parsed >= 0 && parsed <= 202) {
                          _update(_config.copyWith(achievement: parsed));
                        }
                      },
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: l10n.flowAchievement2,
                              ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _prevBestCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (v) {
                        if (v.trim().isEmpty) {
                          _update(_config.copyWith(clearPreviousBest: true));
                          return;
                        }
                        final parsed = double.tryParse(v);
                        if (parsed != null && parsed >= 0 && parsed <= 202) {
                          _update(_config.copyWith(previousBest: parsed));
                        }
                      },
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: l10n.scoreResultPreviousBest,
                              ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _dxCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => _update(
                        _config.copyWith(dxScore: int.tryParse(v) ?? 0),
                      ),
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: 'DX 分数',
                              ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _maxDxCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => _update(
                        _config.copyWith(maxDxScore: int.tryParse(v) ?? 0),
                      ),
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: '满分 DX',
                              ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _dxDeltaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      onChanged: (v) {
                        if (v.trim().isEmpty) {
                          _update(_config.copyWith(clearDxScoreDelta: true));
                        } else {
                          _update(_config.copyWith(
                              dxScoreDelta: int.tryParse(v.trim())));
                        }
                      },
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: l10n.scoreResultDxDelta,
                              ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _ratingCtrl,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      onChanged: (v) => _update(
                        _config.copyWith(playerRating: int.tryParse(v) ?? 0),
                      ),
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: 'Rating',
                              ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _ratingDeltaCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        signed: true,
                      ),
                      onChanged: (v) {
                        if (v.trim().isEmpty) {
                          _update(_config.copyWith(clearRatingDelta: true));
                        } else {
                          _update(_config.copyWith(
                              ratingDelta: int.tryParse(v.trim())));
                        }
                      },
                      decoration:
                          const InputDecoration().insetLabel(context).copyWith(
                                labelText: l10n.scoreResultRatingDelta,
                              ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'FC / AP',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final b in TrackStartClearBadge.values)
                    FilterPill(
                      label: b.label,
                      selected: _config.clearBadge == b,
                      onTap: () => _update(_config.copyWith(clearBadge: b)),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'SYNC / FS',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final b in TrackStartSyncBadge.values)
                    FilterPill(
                      label: b.label,
                      selected: _config.syncBadge == b,
                      onTap: () => _update(_config.copyWith(syncBadge: b)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(l10n.scoreResultNewRecord)),
                  AppSwitch(
                    value: _config.showNewRecord,
                    onChanged: (v) =>
                        _update(_config.copyWith(showNewRecord: v)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStyleTab(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final mode in ScoreResultLayoutMode.values)
                    FilterPill(
                      label: switch (mode) {
                        ScoreResultLayoutMode.dualCabinet =>
                          l10n.scoreResultLayoutDualCabinet,
                        ScoreResultLayoutMode.squareMain =>
                          l10n.scoreResultLayoutSquare,
                        ScoreResultLayoutMode.circleMain =>
                          l10n.scoreResultLayoutCircle,
                      },
                      selected: _config.layoutMode == mode,
                      onTap: () => _update(_config.copyWith(layoutMode: mode)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton.tonalIcon(
                onPressed: _editSubMonitor,
                icon: const Icon(Icons.desktop_windows_outlined, size: 18),
                label: Text(l10n.scoreResultEditSubMonitor),
              ),
              const SizedBox(height: 12),
              Text(
                '主题背景',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final theme in TrackStartTheme.values)
                    FilterPill(
                      label: theme.label,
                      selected: _config.theme == theme,
                      onTap: () => _update(_config.copyWith(theme: theme)),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.scoreResultPartnerPicker,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final m in TrackStartMascot.values)
                    FilterPill(
                      label: m.label,
                      selected: _config.partnerId == null &&
                          _config.mascotFallback == m,
                      onTap: () => _update(
                        _config.copyWith(
                          clearPartnerId: true,
                          mascotFallback: m,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _partnerSearchCtrl,
                onChanged: (val) {
                  _partnerTimer?.cancel();
                  _partnerTimer = Timer(
                    const Duration(milliseconds: 280),
                    () => _searchPartners(val),
                  );
                },
                decoration: const InputDecoration().insetLabel(context).copyWith(
                      labelText: l10n.scoreResultPartnerSearchHint,
                      prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    ),
              ),
              if (_loadingPartners)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              if (_partnerResults.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final p in _partnerResults)
                      FilterPill(
                        label: '${p.name} (#${p.id})',
                        selected: _config.partnerId == p.id,
                        onTap: () => _update(_config.copyWith(partnerId: p.id)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetailsTab(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final j = _config.judgements;

    Widget numBox(
      String label,
      TextEditingController? ctrl,
      void Function(int?) onChanged,
    ) =>
        Expanded(
          child: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (v) => onChanged(v.trim().isEmpty ? null : int.tryParse(v)),
            decoration: const InputDecoration().insetLabel(context).copyWith(
                  labelText: label,
                ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Text(
                    '曲目编号',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  for (var i = 1; i <= 4; i++) ...[
                    const SizedBox(width: 6),
                    FilterPill(
                      label: '0$i',
                      selected: _config.trackNumber == i,
                      onTap: () => _update(_config.copyWith(trackNumber: i)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Text(
                    l10n.scoreResultBottomAction,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  for (final act in ScoreResultBottomAction.values) ...[
                    const SizedBox(width: 6),
                    FilterPill(
                      label: act.label,
                      selected: _config.bottomAction == act,
                      onTap: () => _update(_config.copyWith(bottomAction: act)),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _versionCtrl,
                onChanged: (v) => _update(_config.copyWith(versionText: v)),
                decoration: const InputDecoration().insetLabel(context).copyWith(
                      labelText: l10n.scoreResultVersionText,
                    ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(child: Text(l10n.scoreResultTopTableToggle)),
                  AppSwitch(
                    value: _config.showTopSubMonitorTable,
                    onChanged: (v) =>
                        _update(_config.copyWith(showTopSubMonitorTable: v)),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.scoreResultDetailsToggle,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  AppSwitch(
                    value: j.showDetails,
                    onChanged: (v) => _updateJudgements(
                      j.copyWith(showDetails: v),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                l10n.scoreResultDetailsNotice,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (j.showDetails) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    numBox('CRIT', _critCtrl,
                        (v) => _updateJudgements(j.copyWith(critical: v))),
                    const SizedBox(width: 6),
                    numBox('PERF', _perfCtrl,
                        (v) => _updateJudgements(j.copyWith(perfect: v))),
                    const SizedBox(width: 6),
                    numBox('GREAT', _greatCtrl,
                        (v) => _updateJudgements(j.copyWith(great: v))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    numBox('GOOD', _goodCtrl,
                        (v) => _updateJudgements(j.copyWith(good: v))),
                    const SizedBox(width: 6),
                    numBox('MISS', _missCtrl,
                        (v) => _updateJudgements(j.copyWith(miss: v))),
                    const SizedBox(width: 6),
                    numBox('快', _fastCtrl,
                        (v) => _updateJudgements(j.copyWith(fast: v))),
                    const SizedBox(width: 6),
                    numBox('慢', _lateCtrl,
                        (v) => _updateJudgements(j.copyWith(late: v))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    numBox('最大连击', _maxComboCtrl,
                        (v) => _updateJudgements(j.copyWith(maxCombo: v))),
                    const SizedBox(width: 6),
                    numBox('总物量', _totalComboCtrl,
                        (v) => _updateJudgements(j.copyWith(totalCombo: v))),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    numBox('最大同步', _maxSyncCtrl,
                        (v) => _updateJudgements(j.copyWith(maxSync: v))),
                    const SizedBox(width: 6),
                    numBox('总同步', _totalSyncCtrl,
                        (v) => _updateJudgements(j.copyWith(totalSync: v))),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
