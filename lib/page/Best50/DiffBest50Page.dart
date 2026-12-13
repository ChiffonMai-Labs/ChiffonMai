import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../utils/ChartDifficulty.dart';
// ignore: file_names
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import '../../service/Best50/DiffBest50Service.dart';
import '../../service/Best50/DiffBest50ConvertToImgService.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../song_info/SongInfoPage.dart';
import '../../utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ExportQualitySelector.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/AppUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/Best50Ui.dart';
import '../../widgets/AppDialogs.dart';
import 'package:my_first_flutter_app/service/System/BackgroundExportService.dart';
import 'package:my_first_flutter_app/widgets/AppToast.dart';
import '../../service/Account/AccountStore.dart';
import '../../utils/Best50Tie.dart';
import '../../utils/MusicDataIndex.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class DiffBest50Page extends StatefulWidget {
  const DiffBest50Page({super.key});

  @override
  _DiffBest50PageState createState() => _DiffBest50PageState();
}

class _DiffBest50PageState extends State<DiffBest50Page> {
  int _segment = 0; // 模式 B / C 下：0 = B35，1 = B15
  Map<String, dynamic>? _diffBest50Data;
  List<dynamic>? _maimaiMusicData;
  List<Map<String, dynamic>> _diffSongs = [];
  List<Map<String, dynamic>> _diffSdSongs = []; // Best35 - 非当前版本
  List<Map<String, dynamic>> _diffDxSongs = []; // Best15 - 当前版本
  bool _isLoading = true; // 只表示首次进入，之后切换时旧内容留在屏幕上
  int _loadGeneration = 0;
  int _resultVersion = 0; // 每换一批结果加一，新结果重新入场

  // 拟合Best50模式：0为模式A，1为模式B，2为模式C
  int _currentMode = 0;
  int _resultMode = 0; // 屏幕上这批结果所属的模式
  String _accountKey = '';
  Best50TiePool<Map<String, dynamic>>? _modeATiePool;
  Best50TiePool<Map<String, dynamic>>? _modeCSdTiePool;
  Best50TiePool<Map<String, dynamic>>? _modeCDxTiePool;

  // 尺寸相关变量
  late double screenWidth;
  late double screenHeight;
  late double cardPadding;
  late double fontSizeBase;

  @override
  void initState() {
    super.initState();
    _loadDiffBest50Data();
  }

  Future<void> _loadDiffBest50Data() async {
    final generation = ++_loadGeneration;
    final mode = _currentMode;
    try {
      // 加载maimai音乐数据
      // 直接使用缓存的API数据
      if (_maimaiMusicData == null &&
          await MaimaiMusicDataManager().hasCachedData()) {
        final songs = await MaimaiMusicDataManager().getCachedSongs();
        if (songs != null && mounted) {
          setState(() {
            _maimaiMusicData = songs
                .map((song) => {
                      'id': song.id,
                      'title': song.title,
                      'type': song.type,
                      'ds': song.ds,
                      'level': song.level,
                      'cids': song.cids,
                      'is_extra': song.isExtra,
                      'charts': song.charts
                          .map((chart) =>
                              {'notes': chart.notes, 'charter': chart.charter})
                          .toList(),
                      'basic_info': {
                        'title': song.basicInfo.title,
                        'artist': song.basicInfo.artist,
                        'genre': song.basicInfo.genre,
                        'bpm': song.basicInfo.bpm,
                        'release_date': song.basicInfo.releaseDate,
                        'from': song.basicInfo.from,
                        'is_new': song.basicInfo.isNew
                      }
                    })
                .toList();
          });
        }
      }

      // 根据模式计算DiffBest50数据
      final diffBest50Service = DiffBest50Service();
      late final diffBest50Data;
      switch (mode) {
        case 0:
          diffBest50Data = await diffBest50Service
              .calculateDiffBest50(); // 模式A：按拟合Rating重新排序
          break;
        case 1:
          diffBest50Data =
              await diffBest50Service.calculateDiffBest50ModeB(); // 模式B：保持原有排名
          break;
        case 2:
          diffBest50Data = await diffBest50Service
              .calculateDiffBest50ModeC(); // 模式C：分别在SD/DX中取前50
          break;
        default:
          diffBest50Data = await diffBest50Service.calculateDiffBest50();
      }

      if (!mounted || generation != _loadGeneration) return;
      final accountKey = _accountKey.isNotEmpty
          ? _accountKey
          : await AccountStore.accountKey();
      final dataMap = Map<String, dynamic>.from(diffBest50Data as Map);
      var diffSongs = [
        for (final s in (dataMap['diffBest50'] as List?) ?? const [])
          Map<String, dynamic>.from(s as Map),
      ];
      var diffSdSongs = [
        for (final s in (dataMap['diffSdSongs'] as List?) ?? const [])
          Map<String, dynamic>.from(s as Map),
      ];
      var diffDxSongs = [
        for (final s in (dataMap['diffDxSongs'] as List?) ?? const [])
          Map<String, dynamic>.from(s as Map),
      ];
      Best50TiePool<Map<String, dynamic>>? modeAPool;
      Best50TiePool<Map<String, dynamic>>? modeCSdPool;
      Best50TiePool<Map<String, dynamic>>? modeCDxPool;

      if (mode == 0) {
        final saved = await Best50TieSelectionStore.load(accountKey, 'diff_a');
        modeAPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
          defaultShown: diffSongs,
          defaultRemaining: [
            for (final s in (dataMap['remaining'] as List?) ?? const [])
              Map<String, dynamic>.from(s as Map),
          ],
          tieValueOf: (item) => (item['diffRating'] as num?)?.toInt() ?? 0,
          keyOf: best50MapChartKey,
          savedKeys: saved,
        );
        diffSongs = modeAPool.shown;
        dataMap['diffBest50'] = diffSongs;
      } else if (mode == 2) {
        final sdSaved =
            await Best50TieSelectionStore.load(accountKey, 'diff_c_sd');
        final dxSaved =
            await Best50TieSelectionStore.load(accountKey, 'diff_c_dx');
        modeCSdPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
          defaultShown: diffSdSongs,
          defaultRemaining: [
            for (final s in (dataMap['sdRemaining'] as List?) ?? const [])
              Map<String, dynamic>.from(s as Map),
          ],
          tieValueOf: (item) => (item['diffRating'] as num?)?.toInt() ?? 0,
          keyOf: best50MapChartKey,
          savedKeys: sdSaved,
        );
        modeCDxPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
          defaultShown: diffDxSongs,
          defaultRemaining: [
            for (final s in (dataMap['dxRemaining'] as List?) ?? const [])
              Map<String, dynamic>.from(s as Map),
          ],
          tieValueOf: (item) => (item['diffRating'] as num?)?.toInt() ?? 0,
          keyOf: best50MapChartKey,
          savedKeys: dxSaved,
        );
        diffSdSongs = modeCSdPool.shown;
        diffDxSongs = modeCDxPool.shown;
        diffSongs = [...diffSdSongs, ...diffDxSongs];
        dataMap['diffSdSongs'] = diffSdSongs;
        dataMap['diffDxSongs'] = diffDxSongs;
        dataMap['diffBest50'] = diffSongs;
      }

      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _accountKey = accountKey;
        _resultMode = mode;
        _resultVersion++;
        _diffBest50Data = dataMap;
        _diffSongs = diffSongs;
        _diffSdSongs = diffSdSongs;
        _diffDxSongs = diffDxSongs;
        _modeATiePool = modeAPool;
        _modeCSdTiePool = modeCSdPool;
        _modeCDxTiePool = modeCDxPool;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading data: $e');
      if (mounted && generation == _loadGeneration) {
        setState(() {
          _diffBest50Data = null;
          _diffSongs = [];
          _diffSdSongs = [];
          _diffDxSongs = [];
          _isLoading = false;
        });
      }
    }
  }

  // 切换拟合模式
  void _toggleMode() {
    setState(() {
      _currentMode = (_currentMode + 1) % 3;
    });
    _loadDiffBest50Data();
  }

  Best50TiePool<Map<String, dynamic>>? _poolForCurrentSegment() {
    if (_resultMode == 0) return _modeATiePool;
    if (_resultMode == 2) {
      return _segment == 0 ? _modeCSdTiePool : _modeCDxTiePool;
    }
    return null;
  }

  Future<void> _pickTiesForTarget({
    required Best50TiePool<Map<String, dynamic>>? pool,
    required String scopeKey,
    String? segmentTitle,
    required void Function(Best50TiePool<Map<String, dynamic>> updated)
        applyPool,
  }) async {
    if (pool == null || !pool.hasTies || pool.shown.isEmpty) return;
    final label = 'RA ${_toInt(pool.shown.last['diffRating'])}';
    final chosen = await showBest50TieSelectionDialog(
      context,
      candidates: [for (final c in pool.candidates) _cardData(c)],
      candidateKeys: [for (final c in pool.candidates) best50MapChartKey(c)],
      initialSelectedKeys: pool.selectedKeys,
      defaultKeys: pool.defaultKeys,
      slotCount: pool.slotCount,
      label: label,
      segmentTitle: segmentTitle,
    );
    if (chosen == null || !mounted) return;
    final updated = pool.withSelection(chosen);
    final accountKey =
        _accountKey.isNotEmpty ? _accountKey : await AccountStore.accountKey();
    await Best50TieSelectionStore.saveOrClear(accountKey, scopeKey, updated);
    if (!mounted) return;
    setState(() {
      _accountKey = accountKey;
      applyPool(updated);
      _resultVersion++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    // 初始化尺寸相关变量
    screenWidth = MediaQuery.of(context).size.width;
    screenHeight = MediaQuery.of(context).size.height;
    cardPadding = screenWidth * 0.02;
    fontSizeBase = screenWidth * 0.035;

    return BackgroundPageScaffold(
      title: context.l10n.featureFittedBest50,
      resizeToAvoidBottomInset: false,
      actionsEndInset: 4,
      actions: [
        Best50IconAction(
          tooltip: context.l10n.flowExportAsImage,
          icon: Icons.image_outlined,
          onPressed: () async {
            debugPrint('=== DIFF EXPORT BUTTON CLICKED ===');
            try {
              await _exportToImage();
            } catch (e) {
              debugPrint('Error in diff export: $e');
            }
          },
        ),
      ],
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 加载中状态（覆盖层）
          if (_isLoading)
            Container(
              color:
                  Theme.of(context).colorScheme.surface.withValues(alpha: 0.9),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ExpressiveLoadingIndicator.contained(size: 48, color: Theme.of(context).colorScheme.onSurface),
                    SizedBox(height: 16),
                    Text(
                      context.l10n.flowCalculatingFittedBest50,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurface,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // 内容
          if (!_isLoading) _buildContent(brightness),
        ],
      ),
    );
  }

  // 构建内容区域
  Widget _buildContent(Brightness brightness) {
    // 如果没有数据，显示空状态
    if (_diffBest50Data == null || _diffSongs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.refresh,
              size: 64,
              color: AppColors.greyHint(brightness),
            ),
            SizedBox(height: 16),
            Text(
              context.l10n.flowNoFittedBest50DataYet,
              style: TextStyle(
                fontSize: 18,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            SizedBox(height: 8),
            Text(
              context.l10n.flowReturnHomeAndTapRefreshData,
              style: TextStyle(
                fontSize: 14,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // 模式 A 不分 B35 / B15，模式 B / C 才有分段。
    final List<dynamic> songs = _resultMode == 0
        ? _diffSongs
        : (_segment == 0 ? _diffSdSongs : _diffDxSongs);
    final activePool = _poolForCurrentSegment();
    final remainingRaw = activePool != null && activePool.hasTies
        ? activePool.remaining
        : ((_diffBest50Data?[_resultMode == 0
                ? 'remaining'
                : (_segment == 0 ? 'sdRemaining' : 'dxRemaining')] as List?) ??
            const []);
    return ValueListenableBuilder<Best50DisplayMode>(
      valueListenable: Best50DisplayPreference.instance,
      builder: (context, mode, _) => CustomScrollView(
        cacheExtent: 600,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              4,
              AppDesignTokens.gutter,
              MediaQuery.paddingOf(context).bottom + 20,
            ),
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildRatingSection(),
                      const SizedBox(height: AppDesignTokens.cardGap),
                    ],
                  ),
                ),
                ...Best50Grid.buildSlivers(
                  context: context,
                  mode: mode,
                  contentKey: '$_resultVersion-$_segment',
                  items: [
                    for (final s in songs)
                      _cardData(Map<String, dynamic>.from(s))
                  ],
                  remaining: [
                    for (final s in remainingRaw)
                      _cardData(Map<String, dynamic>.from(s as Map))
                  ],
                  remainingLabel: songs.isEmpty
                      ? null
                      : 'RA ${_toInt(songs.last['diffRating'])}',
                  onSelectTies: activePool != null && activePool.hasTies
                      ? () {
                          if (_resultMode == 0) {
                            _pickTiesForTarget(
                              pool: _modeATiePool,
                              scopeKey: 'diff_a',
                              applyPool: (updated) {
                                _modeATiePool = updated;
                                _diffSongs = updated.shown;
                                _diffBest50Data?['diffBest50'] = _diffSongs;
                              },
                            );
                          } else if (_resultMode == 2) {
                            final seg = _segment;
                            _pickTiesForTarget(
                              pool:
                                  seg == 0 ? _modeCSdTiePool : _modeCDxTiePool,
                              scopeKey: seg == 0 ? 'diff_c_sd' : 'diff_c_dx',
                              segmentTitle: seg == 0 ? 'B35' : 'B15',
                              applyPool: (updated) {
                                if (seg == 0) {
                                  _modeCSdTiePool = updated;
                                  _diffSdSongs = updated.shown;
                                  _diffBest50Data?['diffSdSongs'] =
                                      _diffSdSongs;
                                } else {
                                  _modeCDxTiePool = updated;
                                  _diffDxSongs = updated.shown;
                                  _diffBest50Data?['diffDxSongs'] =
                                      _diffDxSongs;
                                }
                                _diffSongs = [
                                  ..._diffSdSongs,
                                  ..._diffDxSongs
                                ];
                                _diffBest50Data?['diffBest50'] = _diffSongs;
                              },
                            );
                          }
                        }
                      : null,
                  tieSelectedCount: activePool?.slotCount,
                  tieTotalCount: activePool?.candidates.length,
                  tieCustomized: activePool?.isCustomized ?? false,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 构建评分区域
  Widget _buildRatingSection() {
    // 计算各项指标
    int diffRatingSum = _toInt(_diffBest50Data?['diffRatingSum']);
    int best50Diff = _toInt(_diffBest50Data?['best50Diff']);
    double diffRatingAverage =
        _diffSongs.isNotEmpty ? diffRatingSum / _diffSongs.length : 0.0;

    // 计算平均达成率
    double achievementsSum = _diffSongs.fold(
        0.0, (sum, song) => sum + _toDouble(song['achievements']));
    double diffBest50AchievementAverage =
        _diffSongs.isNotEmpty ? achievementsSum / _diffSongs.length : 0.0;

    // 计算平均scoreRate
    double scoreRateSum = _diffSongs.fold(0.0, (sum, song) {
      int songId = _toInt(song['song_id']);
      int levelIndex = _toInt(song['level_index']);
      int score = _toInt(song['dxScore']);
      return sum + _calculateScoreRate(songId, levelIndex, score);
    });

    double diffBest50ScoreRateAverage =
        _diffSongs.isNotEmpty ? scoreRateSum / _diffSongs.length : 0.0;

    // 计算暂无拟合定数的歌曲数量（使用官方定数的歌曲）
    int noFitDiffCount = _diffSongs.where((song) {
      return song['use_official_diff'] ?? false;
    }).length;

    final ratingBrightness = Theme.of(context).brightness;
    final modeNotes = [
      context.l10n.flowModeATakeTheTop50Charts,
      context.l10n.flowModeBReplaceConstantsInYourOfficial,
      context.l10n.flowModeCTakeTheTop35Older,
    ];
    int sumOf(List<dynamic> list) =>
        list.fold<int>(0, (sum, s) => sum + _toInt(s['diffRating']));
    final b35 = sumOf(_diffSdSongs);
    final b15 = sumOf(_diffDxSongs);
    final split = _resultMode != 0;
    final segmentSongs = _segment == 0 ? _diffSdSongs : _diffDxSongs;
    final segmentName = _segment == 0
        ? (_resultMode == 1
            ? context.l10n.flowBestScoresFromOlderVersions
            : context.l10n.flowTop35FromOlderVersions)
        : (_resultMode == 1
            ? context.l10n.flowBestScoresFromThisVersion
            : context.l10n.flowTop15FromThisVersion);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Best50Hero(
          total: diffRatingSum,
          label: context.l10n.flowFittedTotalRatingDifferenceFromBest50Average(
              (diffRatingAverage.toStringAsFixed(1)).toString()),
          delta: best50Diff,
          best35Sum: split ? b35 : null,
          best15Sum: split ? b15 : null,
          trailing: Best50ActionPill(
            icon: Icons.tune_rounded,
            label: context.l10n
                .flowModeP0((['A', 'B', 'C'][_currentMode]).toString()),
            onTap: _toggleMode,
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        if (split) ...[
          SegmentedTabs(
            inlineCaption: true,
            items: [
              SegmentedTabItem('B35', caption: '$b35'),
              SegmentedTabItem('B15', caption: '$b15'),
            ],
            selectedIndex: _segment,
            onChanged: (i) => setState(() => _segment = i),
          ),
          const SizedBox(height: 8),
          Best50MetaLine(best50MetaText(
              segmentName, segmentSongs.map((s) => _toInt(s['diffRating'])))),
          const SizedBox(height: 4),
        ],
        Best50MetaLine(modeNotes[_resultMode]),
        if (noFitDiffCount > 0) ...[
          const SizedBox(height: 4),
          Best50MetaLine(
              context.l10n.flowP0ChartsHaveNoFittedConstantOfficial(
                  (noFitDiffCount).toString()),
              color: AppColors.warningOrange(ratingBrightness)),
        ],
        const SizedBox(height: AppDesignTokens.cardGap),
        Best50AveragesCard(
          rows: [
            Best50AverageRow('B50', diffBest50AchievementAverage,
                diffBest50ScoreRateAverage),
          ],
        ),
      ],
    );
  }

  // 构建区域标题

  // 构建游戏卡片（委托至通用 widget B50GameCardWidget，
  // 字号按卡片**实际**宽度自适应（`scale: autoScale`）。
  // 注：原 useOfficialDiff（黄星标记）已废弃，统一不在卡片中显示。

  // 构建小数文本，整数部分字号大，小数部分和百分号字号小且底部对齐

  // 构建双小数文本，如 "100.1234/97.54"

  // 构建数据驱动的卡片网格

  // 根据数据构建游戏卡片

  // 根据level_index获取卡片颜色

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  double _toDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }

  // 计算scoreRate
  double _calculateScoreRate(int songId, int levelIndex, int score) {
    if (_maimaiMusicData == null) return 0.0;

    // 查找对应的歌曲
    int songIndex = MusicDataIndex.indexOf(_maimaiMusicData!, songId);

    if (songIndex == -1) return 0.0;
    dynamic songData = _maimaiMusicData![songIndex];

    if (songData['charts'] == null) return 0.0;

    // 查找对应的charts
    List<dynamic> charts = songData['charts'];
    if (levelIndex < 0 || levelIndex >= charts.length) return 0.0;

    dynamic chart = charts[levelIndex];
    if (chart['notes'] == null) return 0.0;

    // 计算maxScore
    List<dynamic> notes = chart['notes'];
    int notesSum = notes.fold(0, (sum, note) => sum + _toInt(note));
    int maxScore = notesSum * 3;

    // 计算scoreRate
    return maxScore > 0 ? score / maxScore : 0.0;
  }

  // 计算指定歌曲/难度的满分（notes * 3），供通用卡片展示 分数/满分
  int _calculateMaxScore(int songId, int levelIndex) {
    if (_maimaiMusicData == null) return 0;
    final songIndex = MusicDataIndex.indexOf(_maimaiMusicData!, songId);
    if (songIndex == -1) return 0;
    final songData = _maimaiMusicData![songIndex];
    if (songData['charts'] == null) return 0;
    final List<dynamic> charts = songData['charts'];
    if (levelIndex < 0 || levelIndex >= charts.length) return 0;
    final chart = charts[levelIndex];
    if (chart['notes'] == null) return 0;
    final List<dynamic> notes = chart['notes'];
    final notesSum = notes.fold<int>(0, (sum, note) => sum + _toInt(note));
    return notesSum * 3;
  }

  // 构建导出按钮

  Best50CardData _cardData(Map<String, dynamic> songData) {
    final score = _toInt(songData['dxScore']);
    final levelIndex = _toInt(songData['level_index']);
    final songId = _toInt(songData['song_id']);
    return Best50CardData(
      songId: songId,
      title: songData['title']?.toString() ?? context.l10n.flowUnknownSong,
      levelIndex: levelIndex,
      type: songData['type']?.toString() ?? '',
      rating: _toInt(songData['diffRating']),
      ds: _toDouble(songData['fit_diff']),
      isFitDiff: true,
      achievement: _toDouble(songData['achievements']),
      fc: songData['fc']?.toString() ?? '',
      fs: songData['fs']?.toString() ?? '',
      stars: StringUtil.formatStars(
          _calculateScoreRate(songId, levelIndex, score)),
      dxScore: score,
      maxDxScore: _calculateMaxScore(songId, levelIndex),
      onOpenSong: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SongInfoPage(
            songId: songId.toString(),
            initialLevelIndex:
                ChartDifficulty.parseStandardIndex(songData['level_index']),
          ),
        ),
      ),
    );
  }

  // 请求存储权限
  Future<bool> _requestStoragePermission() async {
    if (Platform.isIOS) return true; // 写入相册时由 PhotoKit 请求权限。

    debugPrint('Page: _requestStoragePermission called');
    debugPrint('Page: Platform.isAndroid = ${Platform.isAndroid}');

    if (Platform.isAndroid) {
      debugPrint('Page: Running on Android');

      // 策略：同时请求 storage、photos 和 videos 权限，确保覆盖所有 Android 版本
      // Android 13+ 需要 photos/videos 权限
      // Android 12 及以下需要 storage 权限

      // 先检查已有权限状态
      debugPrint('Page: Checking existing permissions...');
      PermissionStatus storageStatus = await Permission.storage.status;
      PermissionStatus photosStatus = await Permission.photos.status;
      PermissionStatus videosStatus = await Permission.videos.status;

      debugPrint('Page: Storage status = $storageStatus');
      debugPrint('Page: Photos status = $photosStatus');
      debugPrint('Page: Videos status = $videosStatus');

      // 如果任何一个权限已授予，直接返回成功
      if (storageStatus.isGranted ||
          photosStatus.isGranted ||
          videosStatus.isGranted) {
        debugPrint('Page: At least one permission already granted');
        return true;
      }

      // 请求权限：同时请求 storage、photos 和 videos
      debugPrint('Page: Requesting storage, photos and videos permissions...');
      Map<Permission, PermissionStatus> statuses = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
      ].request();

      bool storageGranted = statuses[Permission.storage]?.isGranted ?? false;
      bool photosGranted = statuses[Permission.photos]?.isGranted ?? false;
      bool videosGranted = statuses[Permission.videos]?.isGranted ?? false;

      debugPrint('Page: Storage granted = $storageGranted');
      debugPrint('Page: Photos granted = $photosGranted');
      debugPrint('Page: Videos granted = $videosGranted');

      return storageGranted || photosGranted || videosGranted;
    } else {
      // 非 Android 平台
      debugPrint('Page: Non-Android platform');
      PermissionStatus status = await Permission.storage.request();
      return status.isGranted;
    }
  }

  // 导出为图片
  Future<void> _exportToImage() async {
    try {
      // 先请求存储权限
      bool hasPermission = await _requestStoragePermission();
      if (!mounted) return;
      if (!hasPermission) {
        showAppNoticeDialog(context,
            title: context.l10n.flowPermissionRequired,
            message: context.l10n.flowStoragePermissionIsRequiredToExportImages,
            tone: AppDialogTone.warning);
        return;
      }

      // 显示质量选择器
      final quality = await ExportQualitySelector.show(
        context,
        estimatedPngSize: ImageEncodeUtil.estimatePngSize(songCount: 50),
        exportingLabel: context.l10n.featureFittedBest50,
        enableThunderMode: true,
        enableBest50Background: true,
        extraSectionBuilder: (sheetContext, setSheetState) {
          final items = <Best50ExportTieItem>[
            if (_resultMode == 0 &&
                _modeATiePool != null &&
                _modeATiePool!.hasTies &&
                _modeATiePool!.shown.isNotEmpty)
              Best50ExportTieItem(
                segment: 'B50',
                label: 'RA ${_toInt(_modeATiePool!.shown.last['diffRating'])}',
                selectedCount: _modeATiePool!.slotCount,
                totalCount: _modeATiePool!.candidates.length,
                customized: _modeATiePool!.isCustomized,
                onTap: () => _pickTiesForTarget(
                  pool: _modeATiePool,
                  scopeKey: 'diff_a',
                  applyPool: (updated) {
                    _modeATiePool = updated;
                    _diffSongs = updated.shown;
                    _diffBest50Data?['diffBest50'] = _diffSongs;
                  },
                ),
              ),
            if (_resultMode == 2 &&
                _modeCSdTiePool != null &&
                _modeCSdTiePool!.hasTies &&
                _modeCSdTiePool!.shown.isNotEmpty)
              Best50ExportTieItem(
                segment: 'B35',
                label:
                    'RA ${_toInt(_modeCSdTiePool!.shown.last['diffRating'])}',
                selectedCount: _modeCSdTiePool!.slotCount,
                totalCount: _modeCSdTiePool!.candidates.length,
                customized: _modeCSdTiePool!.isCustomized,
                onTap: () => _pickTiesForTarget(
                  pool: _modeCSdTiePool,
                  scopeKey: 'diff_c_sd',
                  segmentTitle: 'B35',
                  applyPool: (updated) {
                    _modeCSdTiePool = updated;
                    _diffSdSongs = updated.shown;
                    _diffBest50Data?['diffSdSongs'] = _diffSdSongs;
                    _diffSongs = [..._diffSdSongs, ..._diffDxSongs];
                    _diffBest50Data?['diffBest50'] = _diffSongs;
                  },
                ),
              ),
            if (_resultMode == 2 &&
                _modeCDxTiePool != null &&
                _modeCDxTiePool!.hasTies &&
                _modeCDxTiePool!.shown.isNotEmpty)
              Best50ExportTieItem(
                segment: 'B15',
                label:
                    'RA ${_toInt(_modeCDxTiePool!.shown.last['diffRating'])}',
                selectedCount: _modeCDxTiePool!.slotCount,
                totalCount: _modeCDxTiePool!.candidates.length,
                customized: _modeCDxTiePool!.isCustomized,
                onTap: () => _pickTiesForTarget(
                  pool: _modeCDxTiePool,
                  scopeKey: 'diff_c_dx',
                  segmentTitle: 'B15',
                  applyPool: (updated) {
                    _modeCDxTiePool = updated;
                    _diffDxSongs = updated.shown;
                    _diffBest50Data?['diffDxSongs'] = _diffDxSongs;
                    _diffSongs = [..._diffSdSongs, ..._diffDxSongs];
                    _diffBest50Data?['diffBest50'] = _diffSongs;
                  },
                ),
              ),
          ];
          return Best50ExportTieSection(
            items: items,
            onUpdated: () => setSheetState(() {}),
          );
        },
        previewBuilder: (previewContext, previewQuality) =>
            DiffBest50ConvertToImg.buildPreviewWidget(
          previewContext,
          _diffBest50Data,
          _diffSongs,
          _maimaiMusicData,
          currentMode: _resultMode,
          thunderMode: previewQuality.thunderMode,
          thunderVertical: previewQuality.thunderVertical,
          theme: previewQuality.theme,
          background: previewQuality.background,
        ),
      );
      if (quality == null) return;

      // 调用导出方法
      BackgroundExport.run(
        label: context.l10n.featureFittedBest50,
        task: (exportContext) => DiffBest50ConvertToImg.convertToImage(
          exportContext,
          _diffBest50Data,
          _diffSongs,
          _maimaiMusicData,
          currentMode: _resultMode,
          jpegQuality: quality.jpegQuality,
          theme: quality.theme,
          background: quality.background,
          thunderMode: quality.thunderMode,
          thunderVertical: quality.thunderVertical,
        ),
      );
    } catch (e) {
      AppToast.show(context.l10n.flowExportFailedP02((e).toString()),
          tone: AppToastTone.error);
    }
  }
}
