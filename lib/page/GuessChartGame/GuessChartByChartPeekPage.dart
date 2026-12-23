import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/GuessGameStatusPanel.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:simai_flutter/simai_flutter.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/entity/GuessChartGame/GuessSong.dart';
import 'package:my_first_flutter_app/manager/Song/MaidataManager.dart';
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/service/Library/SongSearchService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartByInfoService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartCommonSettingsService.dart';
import 'package:my_first_flutter_app/utils/CommonWidgetUtil.dart';
import 'package:my_first_flutter_app/utils/CommonCacheUtil.dart';
import 'package:my_first_flutter_app/utils/SongFilterUtil.dart';
import '../../utils/ExternalLaunchUtil.dart';
import 'package:my_first_flutter_app/utils/LuoXueSongUtil.dart';
import 'package:my_first_flutter_app/utils/RefreshRateUtil.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/GuessUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ChartPeekPlaybackUi.dart';
import '../../widgets/GuessSettingsUi.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
/// 谱面片段猜歌（看谱猜歌）：从已缓存 maidata 的曲库中随机选一首，
/// 随机截取一段 N 秒的谱面片段，**无声**播放谱面动画，凭「看谱」猜出歌名。
///
/// 防剧透设计：不使用 SimaiPlayerPage（带标题栏 / 进度条 / 设置抽屉，
/// 标题会直接把答案写在脸上），而是用裸的 [SimaiPlayer]（谱面渲染层）+
/// 自制的播放/暂停/复播控件。整个片段窗口内无法拖动进度。
class GuessChartByChartPeekPage extends StatefulWidget {
  const GuessChartByChartPeekPage({super.key});

  /// 定数范围筛选的**纯函数**核心（不依赖 maidata 缓存，便于单测）。
  ///
  /// 本模式按「难度随机池」抽谱，定数范围作用于**池内各难度自己的定数**，
  /// 而不是 MASTER 的定数 —— 池子可能只选了 EXPERT，拿 MASTER 定数筛
  /// 会与实际抽谱行为对不上。
  ///
  /// 定数下标：`ds[inote - 2]`。ds 数组 0..4 依次是 BASIC..Re:MASTER，
  /// 也就是 inote 2..6 各减 2（`ds[3]` = MASTER，已由
  /// GuessChartByInfoService 的 `ds.length > 3 ? ds[3] : ''` 用法证实）。
  ///
  /// [hasInote] 判断该难度是否真的有谱面；传回调而非缓存，方便单测构造场景。
  static List<String> eligibleInotesFor({
    required Song song,
    required List<String> pool,
    required double masterMinDx,
    required double masterMaxDx,
    required bool Function(String inote) hasInote,
  }) {
    final result = <String>[];
    for (final inote in pool) {
      // 该难度必须真的有谱面，否则选了也播不出来
      if (!hasInote(inote)) continue;
      final inoteNum = int.tryParse(inote);
      if (inoteNum == null) continue;
      final dsIndex = inoteNum - 2;
      if (dsIndex < 0 || dsIndex >= song.ds.length) continue;
      final dx = song.ds[dsIndex];
      if (dx >= masterMinDx && dx <= masterMaxDx) result.add(inote);
    }
    return result;
  }

  /// 建一个「只有谱面」的播放器控制器。
  ///
  /// 本页是猜歌题面，除了谱面之外的一切叠加信息都属于**剧透**，必须关掉：
  /// - `showCornerInfo`（四角）：BPM / 时间 / COMBO / BREAK 等状态文字。
  ///   其中 BPM、BREAK 数量、总物量都能反推曲目，留在题面上等于送答案。
  /// - `showAchievementRate`（中间）：达成率大数字（`centerDisplayMode`
  ///   默认是 achievement）。关掉后中间整块不再渲染。
  ///
  /// 顺带对齐官方做法：包的 gameplay 模式同样是
  /// `showAchievementRate: false, showCornerInfo: false`（见其 gameplay_pages）。
  ///
  /// 注意这两个是**控制器 setter**，不是构造参数，所以必须建完再赋值；
  /// 而对局中与答案模式会各建一次控制器，因此收敛到这个工厂，
  /// 避免只改一处、另一处又漏出叠加信息。
  static SimaiPlayerController buildChartOnlyController({
    required MaiChart chart,
    required double initialChartTime,
    String? audioFilePath,
    double flowSpeed = GuessChartCommonSettingsService.defaultPeekFlowSpeed,
    double touchSpeed = GuessChartCommonSettingsService.defaultPeekTouchSpeed,
    double slideDisplayTiming =
        GuessChartCommonSettingsService.defaultPeekSlideDisplayTiming,
    double playbackRate =
        GuessChartCommonSettingsService.defaultPeekPlaybackRate,
    SimaiMirrorMode mirrorMode = SimaiMirrorMode.none,
    SimaiNoteStyle noteStyle = SimaiNoteStyle.simple,
    SimaiNoteStyle holdStyle = SimaiNoteStyle.simple,
    SimaiNoteStyle slideStyle = SimaiNoteStyle.simple,
    SimaiBackgroundMode backgroundMode = SimaiBackgroundMode.judgeLine,
  }) {
    final controller = SimaiPlayerController(
      chart: chart,
      audioFilePath: audioFilePath,
      initialChartTime: initialChartTime,
    );
    controller.showCornerInfo = false;
    controller.showAchievementRate = false;
    controller.speed = flowSpeed;
    controller.touchSpeed = touchSpeed;
    controller.slideDisplayTiming = slideDisplayTiming;
    controller.playbackRate = playbackRate;
    controller.mirrorMode = mirrorMode;
    controller.noteStyle = noteStyle;
    controller.holdStyle = SimaiNoteStyle.normalizeForHold(holdStyle);
    controller.slideStyle = SimaiNoteStyle.normalizeForSlide(slideStyle);
    controller.backgroundMode = backgroundMode;
    // 谱面片段始终开启“高亮保护套”，不受谱面播放页的持久化设置影响。
    controller.highlightExNotes = true;
    return controller;
  }

  /// inote 编号 → 难度名（多人「谱面片段猜歌」直接复用这一份，别再抄一遍）
  static const Map<String, String> difficultyNames =
      ChartDifficulty.standardMaidataLabels;

  /// 难度标签底色（与 SongMaidataPageService.inoteColorMap 同一套值）
  static const Map<String, Color> difficultyColors = {
    '2': Color(0xFF4CAF50), // BASIC - 绿色
    '3': Color(0xFFFF9800), // ADVANCED - 橙色
    '4': Color(0xFFF44336), // EXPERT - 红色
    '5': Color(0xFF9C27B0), // MASTER - 紫色
    '6': Color(0xFFCE93D8), // Re:MASTER - 淡紫色
  };

  @override
  State<GuessChartByChartPeekPage> createState() =>
      _GuessChartByChartPeekPageState();
}

class _GuessChartByChartPeekPageState extends State<GuessChartByChartPeekPage> {
  // 游戏状态
  bool _isGameStarted = false;
  Song? _targetSong;
  List<GuessSong> _guessHistory = [];
  int _guessCount = 0;
  int _maxGuesses = 10;
  int _timeLimit = 0; // 0 表示无限制
  bool _isGameOver = false;
  bool _isWon = false;

  // 倒计时相关
  int _remainingTime = 0;
  Timer? _countdownTimer;

  // 谱面片段相关
  int _peekDurationSeconds = 8; // 片段时长（从设置中加载）
  List<String> _peekDifficulties = ['4']; // 难度随机池（inote 编号，从设置中加载）
  double _peekFlowSpeed = GuessChartCommonSettingsService.defaultPeekFlowSpeed;
  double _peekTouchSpeed =
      GuessChartCommonSettingsService.defaultPeekTouchSpeed;
  double _peekSlideDisplayTiming =
      GuessChartCommonSettingsService.defaultPeekSlideDisplayTiming;
  double _peekPlaybackRate =
      GuessChartCommonSettingsService.defaultPeekPlaybackRate;
  SimaiMirrorMode _peekMirror = SimaiMirrorMode.none;
  SimaiNoteStyle _peekNoteStyle = SimaiNoteStyle.simple;
  SimaiNoteStyle _peekHoldStyle = SimaiNoteStyle.simple;
  SimaiBackgroundMode _peekBackgroundMode = SimaiBackgroundMode.judgeLine;
  String? _resolvedDifficulty; // 本局实际播放的难度（inote 编号）
  String _unavailableReason = ''; // 谱面区不可用时的提示文案
  static const int _maxReplays = 3; // 复播次数上限
  int _replaysLeft = _maxReplays;
  bool _clipFinished = false; // 片段是否已播放完毕
  bool _clipStarted = false; // 片段是否已开始过（首次显示「播放」）
  double _clipStart = 0.0; // 片段起点（谱面时间，秒）
  double _clipEnd = 0.0; // 片段终点
  String _maidataContent = '';
  SimaiPlayerController? _playerController;
  // 游戏结束后把播放器换成带音频的实例（复用同一份谱面），
  // 复播时可以听着音乐对答案；音频尚未就绪前保持无声
  MaiChart? _answerChart;
  bool _answerAudioLoading = false;
  bool _answerAudioReady = false;
  bool _answerAudioFailed = false;
  String? _answerAudioPath;

  // 设置相关
  List<String> _selectedVersions = [];
  double _masterMinDx = 1.0;
  double _masterMaxDx = 15.0;
  List<String> _selectedGenres = [];
  late GuessChartCommonSettingsService _settingsService;

  // 搜索状态
  TextEditingController _searchController = TextEditingController();
  List<Song> _searchResults = [];
  bool _isSearching = false;
  Timer? _searchTimer;
  int _searchGeneration = 0;
  static const Duration _searchDelay = Duration(milliseconds: 800);
  bool _showSearchResults = false;

  // 排序状态
  bool _isAscending = true;

  // 歌曲别名管理器
  late SongAliasManager _songAliasManager;

  // 统计数据
  Map<String, dynamic> _stats = {
    'correct': 0,
    'wrong': 0,
    'accuracy': 0.0,
    'avgTime': 0.0,
  };

  // 缓存工具
  final _cacheUtil = CommonCacheUtil();

  // 游戏时间记录
  DateTime? _gameStartTime;
  bool _resultRecorded = false;
  int _statsGeneration = 0;
  int _roundGeneration = 0;

  @override
  void initState() {
    super.initState();
    _songAliasManager = SongAliasManager.instance;
    _settingsService = GuessChartCommonSettingsService();
    // 谱面滚动对帧率敏感
    RefreshRateUtil.requestMax();
    _loadSettings();
    _initCache();
    _initGame();
  }

  // 初始化缓存
  Future<void> _initCache() async {
    await _cacheUtil.initCache('9');
    await _loadStats();
  }

  // 加载统计数据
  Future<void> _loadStats() async {
    final generation = ++_statsGeneration;
    final stats = await _cacheUtil.getStats('9');
    if (!mounted || generation != _statsGeneration) return;
    setState(() => _stats = Map.from(stats));
  }

  // 重置并刷新统计数据
  Future<void> _resetAndRefreshStats() async {
    final generation = ++_statsGeneration;
    await _cacheUtil.resetStats('9', onUpdated: (stats) {
      if (!mounted || generation != _statsGeneration) return;
      setState(() => _stats = Map.from(stats));
    });
  }

  // 加载设置
  Future<void> _loadSettings() async {
    final settings = await _settingsService.loadSettings();
    if (!mounted) return;
    setState(() {
      _selectedVersions = settings['selectedVersions'] ?? [];
      _masterMinDx = settings['masterMinDx'] ?? 1.0;
      _masterMaxDx = settings['masterMaxDx'] ?? 15.0;
      _selectedGenres = settings['selectedGenres'] ?? [];
      _maxGuesses = settings['maxGuesses'] ?? 10;
      _timeLimit = settings['timeLimit'] ?? 0;
      _peekDurationSeconds = settings['peekDurationSeconds'] ?? 8;
      final loadedDifficulties =
          (settings['peekDifficulties'] as List?)?.cast<String>() ?? ['4'];
      // 过滤非法值，且池子为空时退回默认，保证每局都能抽到难度
      _peekDifficulties = loadedDifficulties
          .where(
              (d) => GuessChartByChartPeekPage.difficultyNames.containsKey(d))
          .toList();
      if (_peekDifficulties.isEmpty) _peekDifficulties = ['4'];
      _peekFlowSpeed = ChartPeekPlayback.normalizeSpeed(
        settings['peekFlowSpeed'] as num?,
        fallback: GuessChartCommonSettingsService.defaultPeekFlowSpeed,
      );
      _peekTouchSpeed = ChartPeekPlayback.normalizeSpeed(
        settings['peekTouchSpeed'] as num?,
        fallback: GuessChartCommonSettingsService.defaultPeekTouchSpeed,
      );
      _peekSlideDisplayTiming = ChartPeekPlayback.normalizeSlideTiming(
        settings['peekSlideDisplayTiming'] as num?,
      );
      _peekPlaybackRate = ChartPeekPlayback.normalizePlaybackRate(
        settings['peekPlaybackRate'] as num?,
      );
      _peekMirror = ChartPeekPlayback.mirrorOf(settings['peekMirror'] as String?);
      _peekNoteStyle =
          ChartPeekPlayback.noteStyleOf(settings['peekNoteStyle'] as String?);
      _peekHoldStyle =
          ChartPeekPlayback.holdStyleOf(settings['peekHoldStyle'] as String?);
      _peekBackgroundMode = ChartPeekPlayback.backgroundModeOf(
          settings['peekBackgroundMode'] as String?);
    });
  }

  @override
  void dispose() {
    RefreshRateUtil.restore();
    _searchController.dispose();
    _searchTimer?.cancel();
    _countdownTimer?.cancel();
    _playerController?.removeListener(_onChartTimeChanged);
    _playerController?.removeListener(_scheduleNothing);
    _playerController?.dispose();
    super.dispose();
  }

  // 控制器监听占位：SimaiPlayerController 是 ChangeNotifier，
  // 我们不基于 setter 的 notifyListeners 做任何事（片段边界用 timeNotifier），
  // 这里仅声明一个可移除的监听引用；真正生效的是 _onChartTimeChanged。
  void _scheduleNothing() {}

  // 初始化游戏
  Future<void> _initGame() async {
    await _songAliasManager.init();
    await MaidataManager().initialize();
    await _startNewGame();
  }

  // 开始新游戏：从轻量谱面目录筛选候选曲，再按需下载抽中的单曲 maidata
  Future<void> _startNewGame() async {
    final generation = ++_roundGeneration;
    _searchTimer?.cancel();
    _searchGeneration++;
    _countdownTimer?.cancel();

    await _loadSettings();
    if (!mounted || generation != _roundGeneration) return;

    setState(() {
      _isGameStarted = false;
      _isGameOver = false;
      _isWon = false;
      _guessHistory = [];
      _guessCount = 0;
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
      _remainingTime = _timeLimit;
      _resultRecorded = false;
      _gameStartTime = DateTime.now();
      _clipFinished = false;
      _clipStarted = false;
      _replaysLeft = _maxReplays;
      _resolvedDifficulty = null;
      _unavailableReason = '';
      _answerChart = null;
      _answerAudioLoading = false;
      _answerAudioReady = false;
      _answerAudioFailed = false;
      _answerAudioPath = null;
      _maidataContent = '';
      _eligibleInotesForRound = [];
    });

    _teardownPlayer();

    final maidataManager = MaidataManager();
    final candidates = (await _collectCandidates(
      selectedVersions: _selectedVersions,
      selectedGenres: _selectedGenres,
      pool: _peekDifficulties,
      masterMinDx: _masterMinDx,
      masterMaxDx: _masterMaxDx,
    ))
      ..shuffle(Random());
    if (!mounted || generation != _roundGeneration) return;

    if (candidates.isEmpty) {
      setState(() {
        _isGameStarted = true;
        _unavailableReason = maidataManager.isCacheReady
            ? context.l10n.flowNoCachedSongsMatchTheDifficultyPool
            : context.l10n.flowNoCachedChartsCacheMaidataInThe;
      });
      return;
    }

    // 抽中曲目后再按需拉取单曲 maidata；如遇个别缺失，顺延尝试最多 3 首候选。
    Song? pickedSong;
    String pickedContent = '';
    List<String> pickedInotes = const [];
    final maxAttempts = min(3, candidates.length);
    for (var i = 0; i < maxAttempts; i++) {
      final candidate = candidates[i];
      final content = await maidataManager.fetchMaidata(candidate.id);
      if (!mounted || generation != _roundGeneration) return;
      if (content == null || content.isEmpty) continue;
      final inotes = GuessChartByChartPeekPage.eligibleInotesFor(
        song: candidate,
        pool: _peekDifficulties,
        masterMinDx: _masterMinDx,
        masterMaxDx: _masterMaxDx,
        hasInote: (inote) => content.contains('&inote_$inote'),
      );
      if (inotes.isEmpty) continue;
      pickedSong = candidate;
      pickedContent = content;
      pickedInotes = inotes;
      break;
    }

    if (pickedSong == null || pickedContent.isEmpty) {
      setState(() {
        _targetSong = null;
        _isGameStarted = true;
        _unavailableReason = context.l10n.flowCouldNotReadThisSongSChart;
      });
      return;
    }

    _targetSong = pickedSong;
    _eligibleInotesForRound = pickedInotes;
    _maidataContent = pickedContent;

    if (!mounted || generation != _roundGeneration) return;
    await _buildClip();
  }

  /// 取一首歌「难度池内、有谱面、且定数落在设置范围内」的 inote 列表。
  ///
  /// 参数显式传入，好让「抽歌」与「设置校验」用同一套判定，
  /// 避免出现「校验说能抽到、开局却抽不到」。
  static List<String> _eligibleInotesFromCatalog({
    required Song song,
    required Iterable<String> availableInotes,
    required List<String> pool,
    required double masterMinDx,
    required double masterMaxDx,
  }) {
    final availableSet =
        availableInotes is Set<String> ? availableInotes : availableInotes.toSet();
    if (availableSet.isEmpty) return const [];
    return GuessChartByChartPeekPage.eligibleInotesFor(
      song: song,
      pool: pool,
      masterMinDx: masterMinDx,
      masterMaxDx: masterMaxDx,
      hasInote: availableSet.contains,
    );
  }

  /// 按给定条件算一次曲池：全曲库（非宴会场、非 extra）∩ 版本 ∩ 流派
  /// ∩ 轻量目录中有谱面且定数在范围内。抽歌与设置校验共用。
  static Future<List<Song>> _collectCandidates({
    required List<String> selectedVersions,
    required List<String> selectedGenres,
    required List<String> pool,
    required double masterMinDx,
    required double masterMaxDx,
  }) async {
    final maidataManager = MaidataManager();
    final songs = await GuessChartByInfoService.loadAllSongs();
    if (songs == null || songs.isEmpty) {
      return const [];
    }
    var catalog = await maidataManager.getCatalog();
    if (catalog.isEmpty && maidataManager.cachedCount > 0) {
      // 离线且尚无轻量目录缓存时，退回本地已缓存单曲池，保证已缓存曲目仍可游玩。
      catalog = await maidataManager.buildOfflineCachedInotes();
    }
    if (catalog.isEmpty) {
      return const [];
    }
    return songs
        .where((song) =>
            song.id.length != 6 &&
            !song.isExtra &&
            song.basicInfo.title.isNotEmpty &&
            catalog.containsKey(song.id) &&
            (selectedVersions.isEmpty ||
                selectedVersions.contains(song.basicInfo.from)) &&
            (selectedGenres.isEmpty ||
                selectedGenres.contains(song.basicInfo.genre)) &&
            _eligibleInotesFromCatalog(
              song: song,
              availableInotes: catalog[song.id]!,
              pool: pool,
              masterMinDx: masterMinDx,
              masterMaxDx: masterMaxDx,
            ).isNotEmpty)
        .toList();
  }

  /// 本局可用的 inote（选定曲目后算出），`_buildClip` 从中随机挑一个难度。
  List<String> _eligibleInotesForRound = [];

  // 解析谱面、随机截取片段并创建播放器
  Future<void> _buildClip() async {
    try {
      final simaiFile = SimaiFile(_maidataContent);

      // 从「难度池 ∩ 定数范围内」随机挑一个难度。
      // 抽歌环节已保证该集合非空（_eligibleInotes），
      // 这里**不做**池外/范围外回退——回退会静默播放用户没选的难度。
      final pool = List<String>.from(_eligibleInotesForRound)
        ..shuffle(Random());
      String? chartText;
      String? resolvedInote;
      for (final inoteNum in pool) {
        chartText = simaiFile.getValue('inote_$inoteNum');
        if (chartText != null) {
          resolvedInote = inoteNum;
          break;
        }
      }
      if (chartText == null) {
        debugPrint('[ChartPeek] 歌曲没有难度池内的谱面（应为不可能路径）');
        if (mounted) {
          setState(() {
            _isGameStarted = true;
            _unavailableReason = context.l10n.flowThisSongHasNoChartsInThe;
          });
        }
        return;
      }
      debugPrint('[ChartPeek] 使用难度 inote_$resolvedInote 播放片段');

      final chart = SimaiConvert.deserialize(chartText);
      // 留一份谱面引用，游戏结束后重建带音频的播放器用
      _answerChart = chart;

      // 谱面内容结束时间（与 SimaiPlayerController 内部同口径）
      double totalDuration = chart.finishTiming ?? 0.0;
      for (final collection in chart.noteCollections) {
        if (collection.time.isFinite) {
          totalDuration = max(totalDuration, collection.time);
        }
        for (final note in collection) {
          final holdEnd = collection.time + (note.length ?? 0.0);
          if (holdEnd.isFinite) totalDuration = max(totalDuration, holdEnd);
          for (final slide in note.slidePaths) {
            final slideEnd = collection.time + slide.delay + slide.duration;
            if (slideEnd.isFinite) totalDuration = max(totalDuration, slideEnd);
          }
        }
      }

      if (totalDuration <= 1.0) {
        debugPrint('[ChartPeek] 谱面过短，无法截取片段');
        if (mounted) {
          setState(() {
            _isGameStarted = true;
            _unavailableReason = context.l10n.flowTheChartIsTooShortToExtract;
          });
        }
        return;
      }

      // 随机截取片段窗口；片段长度不超过谱面长度
      final double clipLength =
          min(_peekDurationSeconds.toDouble(), max(totalDuration - 1.0, 0.5));
      final double latestStart = max(totalDuration - clipLength, 0.0);
      _clipStart = latestStart <= 0 ? 0.0 : Random().nextDouble() * latestStart;
      _clipEnd = min(_clipStart + clipLength, totalDuration);

      // 无音频：走帧时钟，天然无声；且只保留谱面（关掉四角与中间信息）
      final controller = GuessChartByChartPeekPage.buildChartOnlyController(
        flowSpeed: _peekFlowSpeed,
        touchSpeed: _peekTouchSpeed,
        slideDisplayTiming: _peekSlideDisplayTiming,
        playbackRate: _peekPlaybackRate,
        mirrorMode: _peekMirror,
        noteStyle: _peekNoteStyle,
        holdStyle: _peekHoldStyle,
        backgroundMode: _peekBackgroundMode,
        chart: chart,
        initialChartTime: _clipStart,
      );

      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _playerController = controller;
        _resolvedDifficulty = resolvedInote;
        _isGameStarted = true;
      });

      // 监听谱面时间：到达片段终点自动暂停（不依赖音频时钟）
      controller.timeNotifier.addListener(_onChartTimeChanged);

      // 游戏正式开始，启动倒计时
      _startCountdown();
    } catch (e) {
      debugPrint('[ChartPeek] 构建片段失败: $e');
      if (mounted) {
        setState(() {
          _isGameStarted = true;
          _unavailableReason = context.l10n.flowCouldNotParseChart;
        });
      }
    }
  }

  // 片段时间监听：无论对局中还是游戏结束后，越过片段终点都暂停并标记结束
  // （答案模式的复播也只播本局截取的片段，不播到谱面结尾）
  void _onChartTimeChanged() {
    final time = _playerController?.timeNotifier.value ?? 0.0;
    if (_clipFinished) return;
    if (time >= _clipEnd) {
      _clipFinished = true;
      _playerController?.pause();
      if (mounted) setState(() {});
    }
  }

  // 播放 / 暂停片段。
  // 对局中：复播最多 _maxReplays 次（回卷到片段起点，无声）。
  // 游戏结束后：无限次复播，同样只播本局截取的片段；音频就绪时先重建带音频的播放器再播放。
  Future<void> _togglePlayPause() async {
    final controller = _playerController;
    if (controller == null) return;

    // 答案模式的按钮语义是“复播”：无论投降时停在片段的哪个位置，
    // 都从片段起点重新开始。音频就绪时必须先换成带音频的播放器，
    // 不能落入下面的普通 play()，否则会沿用投降前的无声播放进度。
    if (_isGameOver) {
      _clipFinished = false;
      if (_answerAudioReady && _answerAudioPath != null) {
        await _rebuildPlayerWithAudio();
      } else {
        await controller.seek(_clipStart);
      }
      _clipStarted = true;
      await _playerController?.play();
      if (mounted) setState(() {});
      return;
    }

    if (controller.isPlaying) {
      await controller.pause();
      if (mounted) setState(() {});
      return;
    }

    // 片段播完后的重播：回卷到片段起点
    if (_clipFinished || controller.chartTime >= _clipEnd) {
      if (_replaysLeft <= 0) return;
      _replaysLeft--;
      _clipFinished = false;
      await controller.seek(_clipStart);
    }

    _clipStarted = true;
    await _playerController?.play();
    if (mounted) setState(() {});
  }

  // 复播剩余次数的显示文案
  String get _replayLabel =>
      _replaysLeft > 0 ? context.l10n.flowP0ReplaysLeft((_replaysLeft).toString()) : context.l10n.flowNoReplaysLeft2;

  // 音频就绪后重建播放器：停在片段开头等待用户播放。
  // SimaiPlayer 检测到新 controller 实例会重建内部 game，
  // 新实例以 audioFilePath 初始化，播放即带音频。
  //
  // 对齐原理：包内音频时钟满足 chartTime = audioPosition + offset，
  // 其中 offset = initialChartTime + musicOffsetMs/1000。
  // 答案播放器把 initialChartTime 设为 0（offset = 0），随后
  // seek(_clipStart) 会同时把谱面时间与音频位置都放到 _clipStart——
  // 音频正好从片段对应的原曲位置开始播。
  // 若沿用 initialChartTime = _clipStart，音频 position 0 就对应
  // chartTime = _clipStart，播出来的是整首歌的开头而不是片段。
  Future<void> _rebuildPlayerWithAudio() async {
    final chart = _answerChart;
    final path = _answerAudioPath;
    if (chart == null || path == null || !mounted) return;

    _playerController?.removeListener(_onChartTimeChanged);
    _playerController?.removeListener(_scheduleNothing);
    _playerController?.dispose();

    // 答案模式同样只保留谱面（关掉四角与中间信息）
    final controller = GuessChartByChartPeekPage.buildChartOnlyController(
      flowSpeed: _peekFlowSpeed,
      touchSpeed: _peekTouchSpeed,
      slideDisplayTiming: _peekSlideDisplayTiming,
      playbackRate: _peekPlaybackRate,
      mirrorMode: _peekMirror,
      noteStyle: _peekNoteStyle,
      holdStyle: _peekHoldStyle,
      backgroundMode: _peekBackgroundMode,
      chart: chart,
      audioFilePath: path,
      initialChartTime: 0,
    );
    setState(() {
      _playerController = controller;
      _clipFinished = false;
      _clipStarted = false;
    });
    controller.timeNotifier.addListener(_onChartTimeChanged);

    // 把谱面时间与音频位置一起定位到片段起点。
    // 音频文件刚交给 game 还在异步加载，so 先等 game 就绪再 seek，
    // 否则 seek 的同步音频分支会因 _hasAudio 时 handle 未建而丢位置。
    await Future<void>.delayed(const Duration(milliseconds: 200));
    if (!mounted || !identical(_playerController, controller)) return;
    await controller.seek(_clipStart);
  }

  // 启动倒计时
  void _startCountdown() {
    if (_timeLimit <= 0) return;

    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_isGameOver) {
        timer.cancel();
        return;
      }
      if (_remainingTime > 0) {
        setState(() {
          _remainingTime--;
        });
        return;
      }
      // 超时：同样要走 _endRound（原先这里只置 _isGameOver，
      // 漏了 _enterAnswerMode → 答案模式复播没声音）
      timer.cancel();
      unawaited(_endRound(isWon: false));
    });
  }

  // 记录游戏结果
  Future<void> _recordGameResult(bool isWon) async {
    if (_gameStartTime == null || _resultRecorded) return;
    // 先锁定结算状态，倒计时与提交答案同时完成时也只记一局。
    _resultRecorded = true;
    final gameTime = DateTime.now().difference(_gameStartTime!).inSeconds;
    final generation = ++_statsGeneration;
    await _cacheUtil.recordGameResult(
      '9',
      isWon: isWon,
      timeUsedInSeconds: gameTime,
      onUpdated: (stats) {
        if (!mounted || generation != _statsGeneration) return;
        setState(() => _stats = Map.from(stats));
      },
    );
  }

  // 处理搜索输入
  void _handleSearchInput(String value) {
    _searchTimer?.cancel();
    final generation = ++_searchGeneration;
    final query = value.trim();
    setState(() {
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = query.isNotEmpty;
    });
    if (query.isEmpty) return;

    _searchTimer = Timer(_searchDelay, () async {
      if (!_isCurrentSearch(generation, query)) return;
      try {
        // 与乐曲查询的常规搜索共用匹配规则，保留全部结果。
        final results =
            await SongSearchService.searchSongs(query, titleOnly: false);
        if (!_isCurrentSearch(generation, query)) return;
        setState(() {
          _searchResults =
              results.where((song) => !_isMaidataSong(song)).toList();
          _showSearchResults = !_isGameOver && _searchResults.isNotEmpty;
          _isSearching = false;
        });
      } catch (e) {
        if (!_isCurrentSearch(generation, query)) return;
        setState(() {
          _isSearching = false;
        });
        debugPrint('单人猜歌搜索失败: $e');
      }
    });
  }

  // 输入变更、清空、新开一局或离页后，不再回填旧搜索结果。
  bool _isCurrentSearch(int generation, String query) =>
      mounted &&
      generation == _searchGeneration &&
      _searchController.text.trim() == query;

  // 判断是否是从maidata追加的歌曲（cids全为0表示从maidata解析），或union独有的歌曲
  bool _isMaidataSong(Song song) {
    if (song.isExtra) return true;
    if (song.cids.isEmpty) return false;
    return song.cids.every((cid) => cid == 0);
  }

  // 处理猜测
  Future<void> _handleGuess(Song guessedSong) async {
    if (_isGameOver || _targetSong == null) return;

    final int? guessedId = int.tryParse(guessedSong.id);
    bool hasGuessed = guessedId != null &&
        _guessHistory.any((guess) => guess.songId == guessedId);
    if (hasGuessed) {
      AppToast.show(context.l10n.flowYouAlreadyGuessedThisSong, duration: Duration(seconds: 2), tone: AppToastTone.success);
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
      return;
    }

    var guessSong =
        await GuessChartByInfoService.buildGuessSongEntity(guessedSong);
    guessSong = await GuessChartByInfoService.calculateGuessResult(
        guessSong, _targetSong!, Theme.of(context).brightness);

    setState(() {
      _guessHistory.add(guessSong);
      _guessCount++;
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
    });

    if (guessedSong.basicInfo.title == _targetSong!.basicInfo.title) {
      await _endRound(isWon: true);
    } else if (_maxGuesses > 0 && _guessCount >= _maxGuesses) {
      await _endRound(isWon: false);
    }
  }

  // 游戏结束后的「答案模式」：复播不再限次，时间监听不再自动暂停——
  // 可以完整播放到谱面结尾。音频通过落雪音源准备（LuoXueSongUtil 自带
  // 磁盘缓存）：准备期间先暂停谱面并禁用复播按钮，准备完成后再允许复播。
  // 下载失败则保持无声。
  Future<void> _enterAnswerMode() async {
    final controller = _playerController;
    await controller?.pause();
    final song = _targetSong;
    if (song == null || _answerChart == null) {
      if (mounted && _isGameOver) {
        setState(() {
          _answerAudioLoading = false;
          _answerAudioFailed = true;
        });
      }
      return;
    }

    // 结束时先完成音频准备；准备期间按钮保持不可点击，避免用户听到无声片段。
    await _prepareAnswerAudio(song);
  }

  /// 统一的「结束本局」入口：置结束标记 + 进入答案模式（准备音频）+ 记成绩。
  ///
  /// 为什么要有这个函数：结束对局的路径原本分散在多处，各自只写了
  /// `_isGameOver = true` + 记成绩，**只有「猜对 / 用完次数」那条调了
  /// `_enterAnswerMode()`**，于是
  /// - 点「投降」结束
  /// - 倒计时归零超时结束
  /// 都不会去准备音频，答案模式的复播自然就只有谱面、没有声音。
  /// 收敛到这里之后，任何新增的结束路径都不容易再漏。
  ///
  /// [isWon] 仅用于记成绩（猜对为 true）。
  Future<void> _endRound({required bool isWon}) async {
    _countdownTimer?.cancel();
    if (!mounted) return;
    // 先置结束标记再准备音频：_prepareAnswerAudio 里有 `!_isGameOver 就放弃`
    // 的守卫（用于中途重开时丢弃过期结果），置位顺序反了会因竞态丢音频。
    setState(() {
      _isGameOver = true;
      _isWon = isWon;
      _answerAudioLoading = true;
      _answerAudioReady = false;
      _answerAudioFailed = false;
      _answerAudioPath = null;
    });
    // 结算与音频准备并行，音源下载不能推迟统计或被计入本局用时。
    await Future.wait([
      _recordGameResult(isWon),
      _enterAnswerMode(),
    ]);
  }

  Future<void> _prepareAnswerAudio(Song song) async {
    try {
      final int musicId = LuoXueSongUtil.toLxnsMusicId(song.id);
      if (musicId <= 0) {
        debugPrint('[ChartPeek] 歌曲 id 异常，答案模式保持无声: ${song.id}');
        if (mounted && _isGameOver) {
          setState(() {
            _answerAudioLoading = false;
            _answerAudioFailed = true;
          });
        }
        return;
      }
      final file = await LuoXueSongUtil().getMusicFile(musicId.toString());
      if (!mounted || !_isGameOver) return;
      if (file == null) {
        setState(() {
          _answerAudioLoading = false;
          _answerAudioFailed = true;
        });
        return;
      }
      _answerAudioPath = file.path;
      setState(() {
        _answerAudioLoading = false;
        _answerAudioReady = true;
      });
    } catch (e) {
      debugPrint('[ChartPeek] 答案模式音频获取失败: $e');
      if (mounted && _isGameOver) {
        setState(() {
          _answerAudioLoading = false;
          _answerAudioFailed = true;
        });
      }
    }
  }

  // 构建搜索结果项
  Widget _buildSearchResultItem(Song song, {bool showDivider = true}) {
    final aliases = _songAliasManager.aliases[song.title] ?? const [];
    return GuessSearchResultTile(
      song: song,
      aliases: aliases,
      showDivider: showDivider,
      onTap: () => _handleGuess(song),
    );
  }

  // 构建猜测历史项
  Widget _buildGuessHistoryItem(GuessSong guessSong, int index) {
    return GuessHistoryCard(
      key: ValueKey('${guessSong.songId}-$index'),
      guessSong: guessSong,
      index: index,
      targetSongId: _targetSong?.id,
      showBpmHistory: true,
    );
  }

  // 构建信息项


  // 显示规则说明对话框
  void _showRulesDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AppAlertDialog(
          title:  Text(context.l10n.flowHowToPlay),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                 Text(context.l10n.flowARandomSongIsChosenFromYour),
                const SizedBox(height: 8),
                 Text(context.l10n.flowWatchNoteDensityPatternsAndReachTo),
                 Text(context.l10n.flowYouMayReplayTheExcerptUpTo((_maxReplays).toString())),
                const SizedBox(height: 16),
                 Text(context.l10n.flowGreenTheAttributeMatchesTheTargetExactly),
                const SizedBox(height: 8),
                 Text(context.l10n.flowOrangeTheAttributeIsCloseToThe),
                const SizedBox(height: 4),
                 Text(context.l10n.flowBPMDiffersByNoMoreThan20),
                 Text(context.l10n.flowMASTEROrReMASTERDifficultyDiffersBy),
                 Text(context.l10n.flowVersionsAreOneGenerationApartEG),
                const SizedBox(height: 8),
                 Text(context.l10n.flowGrayTheAttributeIsFarFromThe),
                const SizedBox(height: 16),
                 Text(context.l10n.flowArrows),
                const SizedBox(height: 4),
                 Text(context.l10n.flowTargetValueIsHigherThanYourGuess),
                 Text(context.l10n.flowTargetValueIsLowerThanYourGuess),
                const SizedBox(height: 16),
                 Text(context.l10n.flowTags2),
                const SizedBox(height: 4),
                 Text(context.l10n.flowShowsPatternDifficultyAndEvaluationTagsFor),
                 Text(context.l10n.flowATagTurnsGreenWhenItMatches),
                 Text(context.l10n.flowSomeSongsMayNotHaveTags),
                const SizedBox(height: 16),
                 Text(context.l10n.flowDesignInspiration2),
                GestureDetector(
                  onTap: () async {
                    final url = Uri.parse('https://maimai.yukineko2233.top/');

                    if (!await ExternalLaunchUtil.open(url) &&
                        context.mounted) {
                      await ExternalLaunchUtil.copyFallback(
                        context,
                        url.toString(),
                        message: context.l10n.flowCouldNotOpenThisLinkLinkCopied,
                      );
                    }
                  },
                  child: Text(
                    'https://maimai.yukineko2233.top/',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child:  Text(context.l10n.featureOK),
            ),
          ],
        );
      },
    );
  }

  /// 后台校验「当前筛选条件是否还能抽到曲」，抽不到就用轻提示提醒。
  ///
  /// 放在保存**之后**异步执行：设置已经落盘、用户也已看到「已保存」，
  /// 这里慢一点不会让人干等。校验意义在于尽早发现「条件过严导致开局空转」，
  /// 而不是阻止保存。
  Future<void> _warnIfNoSongMatches({
    required List<String> selectedVersions,
    required double masterMinDx,
    required double masterMaxDx,
    required List<String> selectedGenres,
    required List<String> pool,
  }) async {
    // Let the dialog pop animation and the save confirmation render before
    // the full-library validation starts on the UI isolate.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      // 必须用本页自己的曲池判定（版本 ∩ 流派 ∩ 难度池 ∩ 定数范围）。
      // 原先这里借用了 GuessChartByInfoService.randomSelectSong —— 那是
      // **按 MASTER 定数**筛选的另一个口径，与本页「按难度池抽谱」不是一回事，
      // 会出现「校验通过但开局抽不到」或反过来的误导。
      final candidates = await _collectCandidates(
        selectedVersions: selectedVersions,
        selectedGenres: selectedGenres,
        pool: pool,
        masterMinDx: masterMinDx,
        masterMaxDx: masterMaxDx,
      );
      if (candidates.isNotEmpty || !mounted) return;
      AppToast.show(context.l10n.flowNoSongsMatchBroadenTheDifficultyPool, duration: Duration(seconds: 4), tone: AppToastTone.warning);
    } catch (e) {
      debugPrint('校验筛选条件失败: $e');
    }
  }

  // 显示设置对话框：先立即弹出，再在对话框内异步加载设置与筛选选项。
  Future<void> _showSettingsDialog() {
    return showDialog<void>(
      context: context,
      builder: (_) => GuessGameSettingsDialog<
          GuessGameSettingsData<Map<String, dynamic>>>(
        load: () async {
          await _loadSettings();
          final allSongs = await GuessChartByInfoService.loadAllSongs();
          final filterOptions =
              SongFilterUtil.selectableFilters(allSongs ?? const <Song>[]);
          return GuessGameSettingsData<Map<String, dynamic>>(
            allVersions: filterOptions.versions,
            allGenres: filterOptions.genres,
            selectedVersions: List.from(_selectedVersions),
            masterMinDx: _masterMinDx,
            masterMaxDx: _masterMaxDx,
            selectedGenres: List.from(_selectedGenres),
            maxGuesses: _maxGuesses,
            timeLimit: _timeLimit,
            extra: <String, dynamic>{
              'peekDurationSeconds': _peekDurationSeconds,
              'peekDifficulties': List<String>.from(_peekDifficulties),
              'peekFlowSpeed': _peekFlowSpeed,
              'peekTouchSpeed': _peekTouchSpeed,
              'peekSlideDisplayTiming': _peekSlideDisplayTiming,
              'peekPlaybackRate': _peekPlaybackRate,
              'peekMirror': _peekMirror,
              'peekNoteStyle': _peekNoteStyle,
              'peekHoldStyle': _peekHoldStyle,
              'peekBackgroundMode': _peekBackgroundMode,
            },
          );
        },
        contentBuilder: (dialogContext, data, refresh) {
          final l10n = dialogContext.l10n;
          final extra = data.extra;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CommonWidgetUtil.buildGuessChartSettingsWidget(
                dialogContext,
                data.allVersions,
                data.allGenres,
                data.selectedVersions,
                data.masterMinDx,
                data.masterMaxDx,
                data.selectedGenres,
                data.maxGuesses,
                data.timeLimit,
                (versions) {
                  data.selectedVersions = versions;
                  refresh();
                },
                (min, max) {
                  data.masterMinDx = min;
                  data.masterMaxDx = max;
                  refresh();
                },
                (genres) {
                  data.selectedGenres = genres;
                  refresh();
                },
                (guesses) {
                  data.maxGuesses = guesses;
                  refresh();
                },
                (time) {
                  data.timeLimit = time;
                  refresh();
                },
                dxRangeTitle: l10n.flowConstantRange,
                dxRangeHint: l10n.flowFiltersUseEachSelectedDifficultySOwn,
              ),
              GuessSettingSection(
                title: l10n.flowModeSettings,
                icon: Icons.music_note_rounded,
                children: [
                  GuessSliderTile(
                    label: l10n.flowExcerptLength,
                    valueText: l10n.flowP0Seconds2(
                        (extra['peekDurationSeconds'] as int).toString()),
                    value: (extra['peekDurationSeconds'] as int).toDouble(),
                    min: 3,
                    max: 60,
                    divisions: 57,
                    onChanged: (value) {
                      extra['peekDurationSeconds'] = value.toInt();
                      refresh();
                    },
                  ),
                  ChartPeekPlaybackSettings(
                    speed: extra['peekFlowSpeed'] as double,
                    touchSpeed: extra['peekTouchSpeed'] as double,
                    slideDisplayTiming:
                        extra['peekSlideDisplayTiming'] as double,
                    playbackRate: extra['peekPlaybackRate'] as double,
                    mirror: extra['peekMirror'] as SimaiMirrorMode,
                    noteStyle: extra['peekNoteStyle'] as SimaiNoteStyle,
                    holdStyle: extra['peekHoldStyle'] as SimaiNoteStyle,
                    backgroundMode:
                        extra['peekBackgroundMode'] as SimaiBackgroundMode,
                    onSpeedChanged: (value) {
                      extra['peekFlowSpeed'] = value;
                      refresh();
                    },
                    onTouchSpeedChanged: (value) {
                      extra['peekTouchSpeed'] = value;
                      refresh();
                    },
                    onSlideDisplayTimingChanged: (value) {
                      extra['peekSlideDisplayTiming'] = value;
                      refresh();
                    },
                    onPlaybackRateChanged: (value) {
                      extra['peekPlaybackRate'] = value;
                      refresh();
                    },
                    onMirrorChanged: (value) {
                      extra['peekMirror'] = value;
                      refresh();
                    },
                    onNoteStyleChanged: (value) {
                      extra['peekNoteStyle'] = value;
                      refresh();
                    },
                    onHoldStyleChanged: (value) {
                      extra['peekHoldStyle'] = value;
                      refresh();
                    },
                    onBackgroundModeChanged: (value) {
                      extra['peekBackgroundMode'] = value;
                      refresh();
                    },
                  ),
                  ChartPeekDifficultyPool(
                    selected: extra['peekDifficulties'] as List<String>,
                    onChanged: (pool) {
                      extra['peekDifficulties'] = pool;
                      refresh();
                    },
                  ),
                ],
              ),
              GuessSettingsResetButton(
                onPressed: () {
                  final defaults = _settingsService.defaultSettings();
                  data.applyCommonDefaults(defaults);
                  extra['peekDurationSeconds'] =
                      defaults['peekDurationSeconds'] as int;
                  extra['peekDifficulties'] =
                      List<String>.from(defaults['peekDifficulties'] as List);
                  extra['peekFlowSpeed'] = ChartPeekPlayback.normalizeSpeed(
                      defaults['peekFlowSpeed'] as num?);
                  extra['peekTouchSpeed'] = ChartPeekPlayback.normalizeSpeed(
                      defaults['peekTouchSpeed'] as num?);
                  extra['peekSlideDisplayTiming'] =
                      ChartPeekPlayback.normalizeSlideTiming(
                          defaults['peekSlideDisplayTiming'] as num?);
                  extra['peekPlaybackRate'] =
                      ChartPeekPlayback.normalizePlaybackRate(
                          defaults['peekPlaybackRate'] as num?);
                  extra['peekMirror'] = ChartPeekPlayback.mirrorOf(
                      defaults['peekMirror'] as String?);
                  extra['peekNoteStyle'] = ChartPeekPlayback.noteStyleOf(
                      defaults['peekNoteStyle'] as String?);
                  extra['peekHoldStyle'] = ChartPeekPlayback.holdStyleOf(
                      defaults['peekHoldStyle'] as String?);
                  extra['peekBackgroundMode'] =
                      ChartPeekPlayback.backgroundModeOf(
                          defaults['peekBackgroundMode'] as String?);
                  refresh();
                },
              ),
            ],
          );
        },
        onSave: (dialogContext, data) async {
          final savedMsg =
              dialogContext.l10n.flowSettingsSavedTheyApplyFromTheNext;
          final extra = data.extra;
          final pool = extra['peekDifficulties'] as List<String>;
          await _settingsService.saveSettings(
            selectedVersions: data.selectedVersions,
            masterMinDx: data.masterMinDx,
            masterMaxDx: data.masterMaxDx,
            selectedGenres: data.selectedGenres,
            maxGuesses: data.maxGuesses,
            timeLimit: data.timeLimit,
            peekDurationSeconds: extra['peekDurationSeconds'] as int,
            peekDifficulties: pool,
            peekFlowSpeed: extra['peekFlowSpeed'] as double,
            peekTouchSpeed: extra['peekTouchSpeed'] as double,
            peekSlideDisplayTiming: extra['peekSlideDisplayTiming'] as double,
            peekPlaybackRate: extra['peekPlaybackRate'] as double,
            peekMirror: (extra['peekMirror'] as SimaiMirrorMode).name,
            peekNoteStyle: (extra['peekNoteStyle'] as SimaiNoteStyle).name,
            peekHoldStyle: (extra['peekHoldStyle'] as SimaiNoteStyle).name,
            peekBackgroundMode:
                (extra['peekBackgroundMode'] as SimaiBackgroundMode).name,
          );
          AppToast.show(savedMsg, tone: AppToastTone.success);
          _warnIfNoSongMatches(
            selectedVersions: data.selectedVersions,
            masterMinDx: data.masterMinDx,
            masterMaxDx: data.masterMaxDx,
            selectedGenres: data.selectedGenres,
            pool: pool,
          );
        },
      ),
    );
  }

  // 释放播放器
  void _teardownPlayer() {
    _playerController?.removeListener(_onChartTimeChanged);
    _playerController?.removeListener(_scheduleNothing);
    _playerController?.dispose();
    _playerController = null;
  }

  // 构建谱面片段区（裸 SimaiPlayer，无标题/进度条/设置）
  Widget _buildChartClipArea() {
    final controller = _playerController;
    if (controller == null) {
      return Container(
        height: 220,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          _unavailableReason.isNotEmpty
              ? _unavailableReason
              : context.l10n.flowNoChartsAvailableCacheMaidataInThe,
          style: const TextStyle(color: Colors.white70, fontSize: 13),
          textAlign: TextAlign.center,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 220,
        child: Stack(
          fit: StackFit.expand,
          children: [
            SimaiPlayer(controller: controller),
            Positioned(
              top: 8,
              left: 8,
              child: ChartPeekCountdownTag(
                  time: controller.timeNotifier,
                  clipStart: _clipStart,
                  clipEnd: _clipEnd),
            ),
            Positioned(
              top: 8,
              right: 8,
              child: ChartPeekPlaybackTag(
                speed: controller.speed,
                mirror: controller.mirrorMode,
                playbackRate: controller.playbackRate,
              ),
            ),
            // 片段结束后的半透明遮罩提示；答案模式下不遮挡（可点击复播按钮）
            if (_clipFinished && !_isGameOver)
              IgnorePointer(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.45),
                  alignment: Alignment.center,
                  child:  Text(
                    context.l10n.flowExcerptFinished,
                    style: TextStyle(color: Colors.white, fontSize: 15),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;

    return BackgroundPageScaffold(
      actions: [
        IconButton(
          tooltip: context.l10n.flowRules,
          icon: const Icon(Icons.info_outline_rounded, size: 20),
          onPressed: _showRulesDialog,
        ),
        IconButton(
          tooltip: context.l10n.flowSettings,
          icon: const Icon(Icons.settings_outlined, size: 20),
          onPressed: _showSettingsDialog,
        ),
        IconButton(
          tooltip: context.l10n.flowNewQuestion,
          icon: const Icon(Icons.refresh_rounded, size: 20),
          onPressed: _startNewGame,
        ),
      ],
      title: context.l10n.featureChartClipQuiz,
      resizeToAvoidBottomInset: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final l10n = context.l10n;
          final scheme = Theme.of(context).colorScheme;

          return Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    4,
                    AppDesignTokens.gutter,
                    AppDesignTokens.gutter,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _isGameStarted
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                // 本局状态与每日统计（单行紧凑 HUD + 可展开战绩）
                                GuessGameStatusPanel(
                                  roundLabel: l10n.flowGuessesLeft,
                                  roundValue: _maxGuesses > 0
                                      ? (_maxGuesses - _guessCount)
                                          .clamp(0, _maxGuesses)
                                          .toString()
                                      : '∞',
                                  roundTotal:
                                      _maxGuesses > 0 ? '$_maxGuesses' : '∞',
                                  answer: _targetSong?.basicInfo.title,
                                  stats: _stats,
                                  onResetStats: _resetAndRefreshStats,
                                  timeLimit: _timeLimit,
                                  remainingTime: _remainingTime,
                                  isGameOver: _isGameOver,
                                  isWon: _isWon,
                                  filterSummary: formatGuessFilterSummary(
                                    context,
                                    selectedVersions: _selectedVersions,
                                    masterMinDx: _masterMinDx,
                                    masterMaxDx: _masterMaxDx,
                                    selectedGenres: _selectedGenres,
                                  ),
                                  onEditSettings: _showSettingsDialog,
                                ),
                                const SizedBox(height: AppDesignTokens.cardGap),

                                // 谱面片段舞台（裸谱面保留原逻辑，结算后可带原声无限复播）
                                GuessPromptStageCard(
                                  badge: l10n.guessStageChartPeek,
                                  trailing: (_resolvedDifficulty != null &&
                                          GuessChartByChartPeekPage
                                              .difficultyNames
                                              .containsKey(_resolvedDifficulty))
                                      ? Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: GuessChartByChartPeekPage
                                                        .difficultyColors[
                                                    _resolvedDifficulty] ??
                                                Colors.grey,
                                            borderRadius: BorderRadius.circular(
                                                AppDesignTokens.radiusPill),
                                          ),
                                          child: Text(
                                            GuessChartByChartPeekPage
                                                        .difficultyNames[
                                                    _resolvedDifficulty!] ??
                                                '',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        )
                                      : null,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _buildChartClipArea(),
                                      const SizedBox(height: 12),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _isGameOver
                                                  ? (_answerAudioLoading
                                                      ? l10n.flowLoadingAudio2
                                                      : (_answerAudioFailed
                                                          ? l10n.flowReplayExcerptAudioUnavailable
                                                          : (_answerAudioReady
                                                              ? l10n.flowReplayExcerptWithAudio
                                                              : l10n.flowReplayExcerpt)))
                                                  : _replayLabel,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          FilledButton.icon(
                                            onPressed: (_answerAudioLoading ||
                                                    (!_isGameOver &&
                                                        _clipFinished &&
                                                        _replaysLeft <= 0))
                                                ? null
                                                : _togglePlayPause,
                                            icon: Icon(
                                              (_clipFinished ||
                                                      (_isGameOver &&
                                                          !_answerAudioFailed))
                                                  ? Icons.replay_rounded
                                                  : Icons.play_arrow_rounded,
                                              size: 18,
                                            ),
                                            label: Text(
                                              _isGameOver
                                                  ? (_answerAudioLoading
                                                      ? l10n.flowLoadingAudio2
                                                      : (_answerAudioFailed
                                                          ? l10n.flowReplayExcerptAudioUnavailable
                                                          : (_answerAudioReady
                                                              ? l10n.flowReplayExcerptWithAudio
                                                              : l10n.flowReplayExcerpt)))
                                                  : (!_clipStarted
                                                      ? l10n.flowPlayExcerpt
                                                      : (_clipFinished
                                                          ? l10n.flowReplayP0(
                                                              _replayLabel
                                                                  .toString())
                                                          : l10n.flowPause)),
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            style: FilledButton.styleFrom(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 8),
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppDesignTokens
                                                            .radiusSmall),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                // 游戏结果显示
                                if (_isGameOver && _targetSong != null) ...[
                                  const SizedBox(
                                      height: AppDesignTokens.cardGap),
                                  GuessAnswerCard(
                                    song: _targetSong!,
                                    isWon: _isWon,
                                    guessCount: _guessCount,
                                    margin: EdgeInsets.zero,
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => SongInfoPage(
                                            songId: _targetSong!.id,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],

                                // 猜测历史（线索聚合条 + 原版猜测卡片）
                                if (_guessHistory.isNotEmpty) ...[
                                  const SizedBox(
                                      height: AppDesignTokens.cardGap),
                                  GuessLockedCluesBar(history: _guessHistory),
                                  const SizedBox(
                                      height: AppDesignTokens.cardGap),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      GuessHistoryHeader(
                                        ascending: _isAscending,
                                        onToggleSort: () => setState(
                                            () => _isAscending = !_isAscending),
                                      ),
                                      const SizedBox(height: 12),
                                      ...(_isAscending
                                              ? _guessHistory
                                              : _guessHistory.reversed.toList())
                                          .asMap()
                                          .entries
                                          .map((entry) {
                                        int displayIndex = _isAscending
                                            ? entry.key
                                            : _guessHistory.length -
                                                1 -
                                                entry.key;
                                        return _buildGuessHistoryItem(
                                            entry.value, displayIndex);
                                      }),
                                    ],
                                  ),
                                ],
                              ],
                            )
                          : Center(
                              child: Padding(
                                padding: EdgeInsets.all(screenHeight * 0.1),
                                child: ExpressiveLoadingIndicator.contained(size: 48),
                              ),
                            ),
                    ],
                  ),
                ),
              ),
                if (_isGameStarted)
                  GuessInputBar(
                    controller: _searchController,
                    onChanged: _handleSearchInput,
                    hintText: context.l10n.flowSearchTitleAliasIDAndMore,
                    isGameOver: _isGameOver,
                    onSurrender: () async {
                                                _playerController?.pause();
                                                // 走统一入口：置结束标记
                                                // + 准备答案音频（否则复播无声）
                                                await _endRound(isWon: false);
                                              },
                    onNewGame: _startNewGame,
                    showResults: _showSearchResults,
                    searching: _isSearching,
                    resultCount: _searchResults.length,
                    resultBuilder: (context, index) => _buildSearchResultItem(
                        _searchResults[index],
                        showDivider: index < _searchResults.length - 1),
                  ),
            ],
          );
        },
      ),
    );
  }
}
