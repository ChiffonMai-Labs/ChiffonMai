import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/GuessGameStatusPanel.dart';
import '../../service/GuessChartGame/GuessAudioService.dart';
import '../../widgets/GuessAudioRateSlider.dart';
import '../../widgets/GuessOriginalAudioCard.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/utils/CommonWidgetUtil.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/entity/GuessChartGame/GuessSong.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/service/Library/SongSearchService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartBySongExcerptService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartCommonSettingsService.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:my_first_flutter_app/utils/LuoXueSongUtil.dart';
import 'package:my_first_flutter_app/utils/CommonCacheUtil.dart';
import 'package:my_first_flutter_app/utils/SongFilterUtil.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../constant/LoadingTipsConstant.dart';
import 'GuessChartLoadingView.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/GuessUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/GuessSettingsUi.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class GuessChartBySongExcerptPage extends StatefulWidget {
  final GuessAudioMode mode;
  const GuessChartBySongExcerptPage(
      {super.key, this.mode = GuessAudioMode.normal});

  /// 片段起始秒的**纯函数**核心（便于单测，不需要真机音频）。
  ///
  /// 规则：在 `[0, 总时长 - 播放时长)` 里随机取一个整数秒，保证
  /// 「起始 + 播放时长」不会超出歌曲末尾（否则片段会在中途被截断，听起来
  /// 就像只截了前几秒）；留不出余量时退回 0。
  ///
  /// [random] 允许注入，方便单测断言边界而不是靠运气。
  static int pickAudioStartTime({
    required int totalSeconds,
    required int playDuration,
    Random? random,
  }) {
    final maxStartTime = totalSeconds - playDuration;
    if (maxStartTime <= 0) return 0;
    return (random ?? Random()).nextInt(maxStartTime);
  }

  @override
  State<GuessChartBySongExcerptPage> createState() =>
      _GuessChartBySongExcerptPageState();
}

class _GuessChartBySongExcerptPageState
    extends State<GuessChartBySongExcerptPage> {
  String get _gameId => switch (widget.mode) {
        GuessAudioMode.normal => '5',
        GuessAudioMode.reverseAudio => '10',
        GuessAudioMode.pitchAudio => '11'
      };
  int _audioGeneration = 0;
  String _audioSeed = '';
  bool _audioLoading = false;
  double _audioRate = 1.25;
  double _currentAudioRate = 1.25;
  int get _playbackOffset =>
      widget.mode == GuessAudioMode.normal ? (_audioStartTime ?? 0) : 0;

  // 游戏状态
  bool _isGameStarted = false;
  String _currentLoadingTip = '';

  // 加载提示的流订阅（必须存下来，dispose 时 cancel）
  StreamSubscription<String>? _tipSubscription;
  Song? _targetSong;
  int? _luoXueSongId;
  List<GuessSong> _guessHistory = [];
  int _guessCount = 0;
  int _maxGuesses = 10; // 从设置中加载
  int _timeLimit = 0; // 从设置中加载，0表示无限制
  bool _isGameOver = false;
  bool _isWon = false;
  String _loadFailureMessage = ''; // 开局取曲失败时的提示（空 = 加载中/没失败）

  // 播放时长设置（默认5秒，最长30秒）
  int _playDuration = 5;
  int _currentPlayDuration = 5; // 当前游戏使用的播放时长
  bool _hasPlayed = false;
  int? _audioStartTime; // 存储音频片段的开始时间，每轮游戏只生成一次

  // 倒计时相关
  int _remainingTime = 0;
  Timer? _countdownTimer;

  // 设置相关
  List<String> _selectedVersions = [];
  double _masterMinDx = 1.0;
  double _masterMaxDx = 15.0;
  List<String> _selectedGenres = [];
  late GuessChartCommonSettingsService _settingsService;

  // 音频播放控制
  bool _isPlaying = false;

  /// 中途暂停：播放器和进度都留着，再点播放从这里继续。
  bool _isPaused = false;
  double _currentPosition = 0.0;
  double _totalDuration = 0.0;
  Timer? _playbackTimer;
  DateTime? _playbackDeadline;
  AudioPlayer? _audioPlayer;
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<void>? _completionSubscription;

  // 排序状态
  bool _isAscending = true;

  // 搜索状态
  TextEditingController _searchController = TextEditingController();
  List<Song> _searchResults = [];
  bool _isSearching = false;
  Timer? _searchTimer;
  int _searchGeneration = 0;
  static const Duration _searchDelay = Duration(milliseconds: 800);
  bool _showSearchResults = false;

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
  bool _showOriginalAudioTab = false;

  @override
  void initState() {
    super.initState();
    _songAliasManager = SongAliasManager.instance;
    _settingsService = GuessChartCommonSettingsService();
    _initializeLoadingTip();
    _initCache();
    _initGame();
  }

  void _initializeLoadingTip() {
    // 立即设置第一条提示，避免初始空白
    setState(() {
      _currentLoadingTip = LoadingTipsConstant.getRandomLoadingTip();
    });
    LoadingTipsConstant.startAutoSwitch();
    // 订阅必须存下来、在 dispose 里 cancel，否则页面关掉后流仍在推送
    _tipSubscription = LoadingTipsConstant.tipStream.listen((newTip) {
      if (mounted) {
        setState(() {
          _currentLoadingTip = newTip;
        });
      }
    });
  }

  // 初始化缓存
  Future<void> _initCache() async {
    await _cacheUtil.initCache(_gameId);
    await _loadStats();
  }

  // 加载统计数据
  Future<void> _loadStats() async {
    final generation = ++_statsGeneration;
    final stats = await _cacheUtil.getStats(_gameId);
    if (!mounted || generation != _statsGeneration) return;
    setState(() => _stats = Map.from(stats));
  }

  // 重置并刷新统计数据
  Future<void> _resetAndRefreshStats() async {
    final generation = ++_statsGeneration;
    await _cacheUtil.resetStats(_gameId, onUpdated: (stats) {
      if (!mounted || generation != _statsGeneration) return;
      setState(() => _stats = Map.from(stats));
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
      _gameId,
      isWon: isWon,
      timeUsedInSeconds: gameTime,
      onUpdated: (stats) {
        if (!mounted || generation != _statsGeneration) return;
        setState(() => _stats = Map.from(stats));
      },
    );
  }

  // 加载设置
  Future<void> _loadSettings() async {
    final settings = await _settingsService.loadSettings();
    if (!mounted) return;
    setState(() {
      _audioRate = (settings['audioRate'] as num?)?.toDouble() ?? 1.25;
      _selectedVersions = settings['selectedVersions'] ?? [];
      _masterMinDx = settings['masterMinDx'] ?? 1.0;
      _masterMaxDx = settings['masterMaxDx'] ?? 15.0;
      _selectedGenres = settings['selectedGenres'] ?? [];
      _maxGuesses = settings['maxGuesses'] ?? 10;
      _timeLimit = settings['timeLimit'] ?? 0;
      _playDuration = settings['playDurationSeconds'] ?? 5;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    _playbackTimer?.cancel();
    _positionSubscription?.cancel();
    _completionSubscription?.cancel();
    _audioPlayer?.dispose();
    _countdownTimer?.cancel();
    // 加载提示是**全局静态**的定时器 + 广播流：
    // 这里不 stop/cancel 的话，页面关掉之后 3 秒周期定时器仍在跑、
    // 订阅也仍挂在流上（回调里虽有 mounted 判断不会崩，但定时器与订阅
    // 会一直存活到进程结束）。其它用它的页面（PaiziProgressPage、
    // UpdateLuoXueScorePage 等）都是在 dispose 里收尾的，这里对齐。
    _tipSubscription?.cancel();
    LoadingTipsConstant.stopAutoSwitch();
    super.dispose();
  }

  // 初始化游戏
  Future<void> _initGame() async {
    final watch = Stopwatch()..start();
    debugPrint(
        '[GuessAudio][单人 ${widget.mode.name}] 进入游戏，开始读取别名，流程版本 single-range-v2');
    await _songAliasManager.init();
    debugPrint(
        '[GuessAudio][单人 ${widget.mode.name}] 别名就绪 ${watch.elapsedMilliseconds}ms');
    await _startNewGame();
  }

  // 开始新游戏
  Future<void> _startNewGame() async {
    _searchTimer?.cancel();
    _searchGeneration++;
    final generation = ++_audioGeneration;
    final started = Stopwatch()..start();
    debugPrint(
        '[GuessAudio][单人 ${widget.mode.name}][$generation] 开始新局，流程版本 single-range-v2');
    _audioSeed =
        '${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';
    _audioLoading = false;
    // 取消播放定时器并停止播放器
    _playbackTimer?.cancel();
    _positionSubscription?.cancel();
    _completionSubscription?.cancel();
    await _audioPlayer?.stop();
    await _audioPlayer?.dispose();
    _audioPlayer = null;

    // 取消之前的倒计时
    _countdownTimer?.cancel();

    // 加载最新的设置
    await _loadSettings();
    if (!mounted || generation != _audioGeneration) return;
    _currentAudioRate = _audioRate;
    setState(() {
      _isGameStarted = false;
      _isGameOver = false;
      _isWon = false;
      _loadFailureMessage = '';
      _guessHistory = [];
      _guessCount = 0;
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
      _hasPlayed = false;
      _isPlaying = false;
      _isPaused = false;
      _currentPosition = 0.0;
      _totalDuration = 0.0;
      _audioStartTime = null; // 重置音频开始时间
      _currentPlayDuration = _playDuration; // 应用新的播放时长设置
      _remainingTime = _timeLimit; // 重置倒计时
      _resultRecorded = false;
      _showOriginalAudioTab = false;
      _gameStartTime = DateTime.now(); // 记录游戏开始时间
    });

    // 随机选择目标歌曲（使用设置的筛选条件）
    final result = await GuessChartBySongExcerptService().randomSelectSong(
      selectedVersions: _selectedVersions,
      masterMinDx: _masterMinDx,
      masterMaxDx: _masterMaxDx,
      selectedGenres: _selectedGenres,
    );
    if (!mounted || generation != _audioGeneration) return;
    if (result != null && result.isNotEmpty) {
      final entry = result.entries.first;
      setState(() {
        _targetSong = entry.key;
        _luoXueSongId = entry.value['luoXueId'];
        _isGameStarted = true;
        _loadFailureMessage = '';
      });
      debugPrint(
          '[GuessAudio][单人 ${widget.mode.name}][$generation] 抽曲完成 music=$_luoXueSongId ${started.elapsedMilliseconds}ms');

      // 启动倒计时
      _startCountdown();
      if (widget.mode != GuessAudioMode.normal && _luoXueSongId != null) {
        GuessAudioService.prefetch(
          musicId: _luoXueSongId.toString(),
          mode: widget.mode,
          duration: _currentPlayDuration,
          rate: _currentAudioRate,
          seed: _audioSeed,
          singlePlayer: true,
        );
      }
      return;
    }

    // 抽曲失败：**绝不能**就此留在加载态（详见 GuessChartLoadingView 注释）。
    // 原先这里没有 else 分支，曲库缓存为空时页面会永久转圈。
    final libraryEmpty = await GuessChartLoadingView.isSongLibraryEmpty();
    if (!mounted) return;
    setState(() {
      // 与谱面片段猜歌同一思路：照常进入游戏界面，只把题面区换成原因说明。
      // 停在 _isGameStarted == false 的话设置齿轮就点不到，用户只能退出去重进。
      _isGameStarted = true;
      _loadFailureMessage = libraryEmpty
          ? GuessChartLoadingView.emptyLibraryMessage
          : GuessChartLoadingView.filterTooStrictMessage;
    });
  }

  /// 失败态下的「重新拉取曲库」：先把曲库缓存拉回来，再重开一局。
  /// 返回 true 表示这局已经成功进入游戏。
  Future<bool> _retryStartGame() async {
    await GuessChartLoadingView.refreshSongLibrary();
    if (!mounted) return false;
    await _startNewGame();
    return mounted && _targetSong != null;
  }

  /// 失败态下的「打开设置」：弹设置对话框，用户关掉后立刻重开一局。
  ///
  /// 为什么要有它：设置入口（齿轮）长在游戏内容里，抽不到曲时页面停在失败态，
  /// 那句「请在设置中放宽条件」指向的按钮根本点不到，用户只能退出去重进。
  /// 返回 true 表示这局已经成功进入游戏（失败视图会因此被替换掉）。
  Future<bool> _openSettingsAndRestart() async {
    await _showSettingsDialog();
    if (!mounted) return false;
    await _startNewGame();
    return mounted && _targetSong != null;
  }

  // 启动倒计时
  void _startCountdown() {
    if (_timeLimit <= 0) return; // 无时间限制

    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_isGameOver) {
        _countdownTimer?.cancel();
        return;
      }

      setState(() {
        if (_remainingTime > 0) {
          _remainingTime--;
        } else {
          // 时间到，游戏结束
          _isGameOver = true;
          _stopQuestionAudio();
          _isWon = false;
          // 停止计时器
          _countdownTimer?.cancel();
          // 记录失败
          _recordGameResult(false);
        }
      });
    });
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
    // 抽不到曲时整页仍然可用（题面区显示原因），但猜是空操作
    if (_isGameOver || _targetSong == null) return;

    // 检查是否已经猜过这首歌
    bool hasGuessed =
        _guessHistory.any((guess) => guess.songId == int.parse(guessedSong.id));
    if (hasGuessed) {
      // 显示提示
      AppToast.show(context.l10n.flowYouAlreadyGuessedThisSong, duration: Duration(seconds: 2), tone: AppToastTone.success);
      // 清空输入框
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
      return;
    }

    // 构建猜测实体
    var guessSong =
        await GuessChartBySongExcerptService.buildGuessSongEntity(guessedSong);
    // 计算猜测结果
    guessSong = await GuessChartBySongExcerptService.calculateGuessResult(
        guessSong, _targetSong!, Theme.of(context).brightness);

    // 更新猜测历史
    setState(() {
      _guessHistory.add(guessSong);
      _guessCount++;
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
    });

    // 检查游戏是否结束
    final isWon = guessedSong.basicInfo.title == _targetSong!.basicInfo.title;
    if (isWon || (_maxGuesses > 0 && _guessCount >= _maxGuesses)) {
      _playbackTimer?.cancel();
      _positionSubscription?.cancel();
      _completionSubscription?.cancel();
      // 只清理本局播放器；用户立即开新局时不能销毁新建的播放器。
      final player = _audioPlayer;
      _audioPlayer = null;
      _countdownTimer?.cancel();
      setState(() {
        _isGameOver = true;
        _isWon = isWon;
        _isPlaying = false;
      });
      await Future.wait([
        _recordGameResult(isWon),
        () async {
          try {
            await player?.stop();
          } finally {
            await player?.dispose();
          }
        }(),
      ]);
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
  Widget _buildGuessHistoryItem(
      GuessSong guessSong, int index, Song? guessedSong) {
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
  }) async {
    // Let the dialog pop animation and the save confirmation render before
    // the full-library validation starts on the UI isolate.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      final testResult =
          await GuessChartBySongExcerptService().randomSelectSong(
        selectedVersions: selectedVersions,
        masterMinDx: masterMinDx,
        masterMaxDx: masterMaxDx,
        selectedGenres: selectedGenres,
      );
      if ((testResult != null && testResult.isNotEmpty) || !mounted) return;
      AppToast.show(context.l10n.flowNoSongsMatchTheseFiltersBroadenYour, duration: Duration(seconds: 4), tone: AppToastTone.warning);
    } catch (e) {
      debugPrint('校验筛选条件失败: $e');
    }
  }

  // 显示设置对话框：先立即弹出，再在对话框内异步加载设置与曲库版本流派。
  Future<void> _showSettingsDialog() {
    return showDialog<void>(
      context: context,
      builder: (_) => GuessGameSettingsDialog<
          GuessGameSettingsData<({int playDuration, double audioRate})>>(
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        load: () async {
          await _loadSettings();
          final allSongs =
              await GuessChartBySongExcerptService().loadAllSongs();
          final filterOptions = SongFilterUtil.selectableFilters(
              allSongs?.keys ?? const <Song>[]);
          return GuessGameSettingsData<({int playDuration, double audioRate})>(
            allVersions: filterOptions.versions,
            allGenres: filterOptions.genres,
            selectedVersions: List.from(_selectedVersions),
            masterMinDx: _masterMinDx,
            masterMaxDx: _masterMaxDx,
            selectedGenres: List.from(_selectedGenres),
            maxGuesses: _maxGuesses,
            timeLimit: _timeLimit,
            extra: (playDuration: _playDuration, audioRate: _audioRate),
          );
        },
        contentBuilder: (dialogContext, data, refresh) {
          final l10n = dialogContext.l10n;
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
              ),
              GuessSettingSection(
                title: l10n.flowModeSettings,
                icon: Icons.graphic_eq_rounded,
                children: [
                  GuessSliderTile(
                    label: l10n.flowPlaybackLength,
                    valueText:
                        l10n.flowP0Seconds2(data.extra.playDuration.toString()),
                    value: data.extra.playDuration.toDouble(),
                    min: 1,
                    max: 30,
                    divisions: 29,
                    onChanged: (value) {
                      data.extra = (
                        playDuration: value.toInt(),
                        audioRate: data.extra.audioRate,
                      );
                      refresh();
                    },
                  ),
                  if (widget.mode == GuessAudioMode.pitchAudio)
                    GuessAudioRateSlider(
                      value: data.extra.audioRate,
                      onChanged: (value) {
                        data.extra = (
                          playDuration: data.extra.playDuration,
                          audioRate: value,
                        );
                        refresh();
                      },
                    ),
                ],
              ),
              GuessSettingsResetButton(
                onPressed: () {
                  final defaults = _settingsService.defaultSettings();
                  data.applyCommonDefaults(defaults);
                  data.extra = (
                    playDuration: defaults['playDurationSeconds'] as int,
                    audioRate: (defaults['audioRate'] as num).toDouble(),
                  );
                  refresh();
                },
              ),
            ],
          );
        },
        onSave: (dialogContext, data) async {
          final savedMsg =
              dialogContext.l10n.flowSettingsSavedTheyApplyFromTheNext;
          await _settingsService.saveSettings(
            selectedVersions: data.selectedVersions,
            masterMinDx: data.masterMinDx,
            masterMaxDx: data.masterMaxDx,
            selectedGenres: data.selectedGenres,
            maxGuesses: data.maxGuesses,
            timeLimit: data.timeLimit,
            playDurationSeconds: data.extra.playDuration,
            audioRate: widget.mode == GuessAudioMode.pitchAudio
                ? data.extra.audioRate
                : null,
          );
          if (mounted) {
            setState(() {
              _playDuration = data.extra.playDuration;
              if (widget.mode == GuessAudioMode.pitchAudio) {
                _audioRate = data.extra.audioRate;
              }
            });
          }
          AppToast.show(savedMsg, tone: AppToastTone.success);
          _warnIfNoSongMatches(
            selectedVersions: data.selectedVersions,
            masterMinDx: data.masterMinDx,
            masterMaxDx: data.masterMaxDx,
            selectedGenres: data.selectedGenres,
          );
        },
      ),
    );
  }

  // 先得到完整可播放的题面，再启动片段进度；每局的起点和处理参数保持固定。
  Future<void> _playSongExcerpt() async {
    if (_luoXueSongId == null || _audioLoading || _isGameOver) return;
    if (_isPaused && _audioPlayer != null) {
      await _resumePausedPlayback();
      return;
    }
    _isPaused = false;
    final generation = _audioGeneration;
    final watch = Stopwatch()..start();
    void log(String message) => debugPrint(
        '[GuessAudio][单人 ${widget.mode.name}][$generation] $message ${watch.elapsedMilliseconds}ms');
    bool current() => mounted && generation == _audioGeneration && !_isGameOver;
    AudioPlayer? player;
    setState(() => _audioLoading = true);
    log('点击播放，开始准备');
    try {
      _playbackTimer?.cancel();
      _positionSubscription?.cancel();
      _completionSubscription?.cancel();
      final old = _audioPlayer;
      _audioPlayer = null;
      await old?.dispose();
      log('旧播放器释放完成');
      if (!current()) return;
      player = AudioPlayer();
      _audioPlayer = player;
      double actualDuration;
      if (widget.mode == GuessAudioMode.normal) {
        final original =
            await LuoXueSongUtil().getMusicFile(_luoXueSongId.toString());
        if (!current()) return;
        if (original == null) {
          throw AppError(
            code: 'NET-AUDIO-UNAVAILABLE',
            userMessage: context.l10n.flowAudioIsTemporarilyUnavailable,
            stage: '获取猜歌音频',
          ).asStateError();
        }
        log('普通模式原音源文件就绪');
        final durationEvent = player.onDurationChanged.first
            .timeout(const Duration(seconds: 3))
            .then<Duration?>((value) => value, onError: (_) => null);
        await player.setSource(DeviceFileSource(original.path));
        if (!current()) return;
        final duration = await player.getDuration() ?? await durationEvent;
        if (!current()) return;
        if (duration == null || duration <= Duration.zero) {
          throw AppError(
            code: 'DATA-AUDIO-DURATION',
            userMessage: context.l10n.flowCouldNotReadAudioDuration,
            stage: '读取音频时长',
          ).asStateError();
        }
        _audioStartTime ??= GuessChartBySongExcerptPage.pickAudioStartTime(
            totalSeconds: duration.inSeconds,
            playDuration: _currentPlayDuration);
        actualDuration = min(
            _currentPlayDuration.toDouble(),
            duration.inMicroseconds / Duration.microsecondsPerSecond -
                _playbackOffset);
      } else {
        final processed = await GuessAudioService.excerpt(
            musicId: _luoXueSongId.toString(),
            mode: widget.mode,
            start: 0,
            duration: _currentPlayDuration,
            rate: _currentAudioRate,
            seed: _audioSeed,
            singlePlayer: true);
        if (!current()) return;
        log('处理片段文件就绪，开始装载播放器');
        final duration = await GuessAudioService.readExcerptDuration(processed);
        if (!current()) return;
        actualDuration = min(_currentPlayDuration.toDouble(),
            duration.inMicroseconds / Duration.microsecondsPerSecond);
        _audioStartTime = 0;
        await player.setSource(DeviceFileSource(processed.path));
        if (!current()) return;
        log('播放器音源装载完成');
      }
      if (actualDuration <= 0) {
        throw AppError(
          code: 'DATA-AUDIO-EMPTY',
          userMessage: context.l10n.flowAudioExcerptIsEmpty,
          stage: '校验音频片段',
        ).asStateError();
      }
      await player.seek(Duration(seconds: _playbackOffset));
      log('播放器定位完成');
      if (!current()) return;
      setState(() {
        _isPlaying = true;
        _totalDuration = actualDuration;
        _currentPosition = 0;
      });
      _listenToPlayback(player, current);
      await player.resume();
      if (!current()) return;
      log('开始播放，本轮实际时长 ${actualDuration.toStringAsFixed(3)}s');
      _startPlaybackWatch(current);
    } catch (error, stack) {
      log('播放准备失败：$error');
      if (current()) {
        setState(() => _isPlaying = false);
        AppToast.showError(error, stack: stack, stage: '播放猜歌音频');
      }
    } finally {
      if (!current() && player != null && identical(player, _audioPlayer)) {
        _audioPlayer = null;
        await player.dispose();
      }
      if (mounted && generation == _audioGeneration)
        setState(() => _audioLoading = false);
    }
  }

  void _listenToPlayback(AudioPlayer player, bool Function() current) {
    _completionSubscription = player.onPlayerComplete.listen((_) {
      if (current() && _isPlaying) _handlePlaybackComplete();
    });
    _positionSubscription = player.onPositionChanged.listen((position) {
      if (!current() || !_isPlaying) return;
      final relative = (position.inMilliseconds / 1000 - _playbackOffset)
          .clamp(0.0, _totalDuration);
      setState(() {
        _currentPosition = relative;
      });
      if (relative >= _totalDuration) _handlePlaybackComplete();
    });
  }

  void _startPlaybackWatch(bool Function() current) {
    _updatePlaybackDeadline();
    _playbackTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!current() || !_isPlaying) {
        timer.cancel();
        return;
      }
      if (_playbackDeadline != null &&
          !DateTime.now().isBefore(_playbackDeadline!)) {
        _handlePlaybackComplete();
      }
    });
  }

  /// 从暂停的位置继续，不重新装载音源。
  Future<void> _resumePausedPlayback() async {
    final player = _audioPlayer!;
    final generation = _audioGeneration;
    bool current() => mounted && generation == _audioGeneration && !_isGameOver;
    setState(() {
      _isPaused = false;
      _isPlaying = true;
    });
    _listenToPlayback(player, current);
    try {
      await player.resume();
      if (current()) _startPlaybackWatch(current);
    } catch (error, stack) {
      if (current()) {
        setState(() => _isPlaying = false);
        AppToast.showError(error, stack: stack, stage: '恢复猜歌音频');
      }
    }
  }

  // 处理播放完成
  void _handlePlaybackComplete() {
    // 取消定时器和订阅
    _playbackTimer?.cancel();
    _positionSubscription?.cancel();
    _completionSubscription?.cancel();

    // 停止播放器
    if (_audioPlayer != null) {
      _audioPlayer!.stop();
    }

    // 更新状态
    setState(() {
      _isPlaying = false;
      _isPaused = false;
      _hasPlayed = true;
      _currentPosition = _totalDuration;
    });
  }

  // 暂停播放
  void _pausePlayback() {
    _playbackTimer?.cancel();
    _positionSubscription?.cancel();
    _completionSubscription?.cancel();
    _audioPlayer?.pause();
    setState(() {
      _isPlaying = false;
      _isPaused = true;
    });
  }

  void _stopQuestionAudio() {
    _playbackTimer?.cancel();
    _positionSubscription?.cancel();
    _completionSubscription?.cancel();
    final player = _audioPlayer;
    _audioPlayer = null;
    unawaited(player?.dispose());
    _isPlaying = false;
    _isPaused = false;
  }

  // 拖动进度条
  void _onSeek(double value) {
    setState(() {
      _currentPosition = value;
    });
    // 如果播放器存在，更新播放位置
    // _audioStartTime 只在真正播过一次之后才有值；还没播就拖进度条时它是 null，
    // 直接 `!` 会抛 Null check operator used on a null value。
    if (_audioPlayer != null && _audioStartTime != null) {
      _audioPlayer!.seek(Duration(
          microseconds:
              ((_playbackOffset + value) * Duration.microsecondsPerSecond)
                  .round()));
      if (_isPlaying) _updatePlaybackDeadline();
    }
  }

  void _updatePlaybackDeadline() {
    _playbackDeadline = DateTime.now().add(Duration(
        microseconds: ((_totalDuration - _currentPosition + .5) *
                Duration.microsecondsPerSecond)
            .round()));
  }

  // 构建音乐播放器组件
  Widget _buildMusicPlayer() {
    // 抽不到曲：题面区换成原因说明（整页仍照常可用，搜索框与 5 个按钮都在）
    if (_targetSong == null) {
      return GuessChartNoSongNotice(
        message: _loadFailureMessage,
        height: 140,
      );
    }
    final scheme = Theme.of(context).colorScheme;
    final total =
        _totalDuration > 0 ? _totalDuration : _currentPlayDuration.toDouble();
    final label = _audioLoading
        ? context.l10n.flowPreparingAudio2
        : _isPlaying
            ? context.l10n.flowPause
            : _isPaused
                ? context.l10n.flowKeepPlaying
                : (_hasPlayed ? context.l10n.flowReplay : context.l10n.flowPlaySongExcerpt);
    final timeStyle =
        AppTheme.number(fontSize: 11.5, color: scheme.onSurfaceVariant);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Row(
        children: [
          // 左侧黑胶圆盘视觉
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [
                  Color(0xFF3B4248),
                  Color(0xFF1C2024),
                  Color(0xFF101214),
                ],
                stops: [0.0, 0.4, 1.0],
              ),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.6),
                width: 1.5,
              ),
            ),
            child: Center(
              child: Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: scheme.primary,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: const Center(
                  child: CircleAvatar(
                    radius: 3.5,
                    backgroundColor: Color(0xFF101214),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // 中间标题 + 倍速标签 + 进度条 + 起止时间
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (widget.mode == GuessAudioMode.pitchAudio) ...[
                      const SizedBox(width: 6),
                      AppBadge(
                        text: guessAudioRateLabel(_currentAudioRate),
                        background: scheme.primaryContainer,
                        foreground: scheme.onPrimaryContainer,
                      ),
                    ],
                  ],
                ),
                SizedBox(
                  height: 30,
                  child: SliderTheme(
                    data: AppTheme.compactExpressiveSliderTheme(
                      context,
                      inactiveColor: AppSurfaces.track(context),
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                    ),
                    child: Slider(
                      value: _currentPosition.clamp(0.0, total),
                      max: total,
                      onChanged: _onSeek,
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      context.l10n
                          .flowP0Seconds2(_currentPosition.toStringAsFixed(1)),
                      style: timeStyle,
                    ),
                    Text(
                      context.l10n.flowP0Seconds2(total.toStringAsFixed(1)),
                      style: timeStyle,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // 右侧圆形主播放键
          PressScale(
            child: Semantics(
              button: true,
              label: label,
              child: Tooltip(
                message: label,
                child: GestureDetector(
                  onTap: _audioLoading
                      ? null
                      : _isPlaying
                          ? _pausePlayback
                          : _playSongExcerpt,
                  child: AnimatedContainer(
                    duration: AppDesignTokens.motion(
                        context, const Duration(milliseconds: 180)),
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: _audioLoading
                          ? AppSurfaces.track(context)
                          : scheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: _audioLoading
                        ? Padding(
                            padding: const EdgeInsets.all(13),
                            child: ExpressiveLoadingIndicator(
                                size: 20, color: scheme.primary),
                          )
                        : AnimatedSwitcher(
                            duration: AppDesignTokens.motion(
                                context, const Duration(milliseconds: 180)),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(scale: animation, child: child),
                            child: Icon(
                              _isPlaying
                                  ? Icons.pause_rounded
                                  : _hasPlayed && !_isPaused
                                      ? Icons.replay_rounded
                                      : Icons.play_arrow_rounded,
                              key: ValueKey(label),
                              size: 28,
                              color: scheme.onPrimary,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
      title: widget.mode.title,
      resizeToAvoidBottomInset: false,
      child: GestureDetector(
        onTap: () {
          setState(() {
            _showSearchResults = false;
          });
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final l10n = context.l10n;
            final scheme = Theme.of(context).colorScheme;
            final hasOriginalAudio = _isGameOver &&
                _targetSong != null &&
                _luoXueSongId != null &&
                widget.mode != GuessAudioMode.normal;

            return Column(
              children: [
                // 主要内容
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
                                  const SizedBox(
                                      height: AppDesignTokens.cardGap),

                                  // 音频题面舞台（结算后原地切换「题目 | 原声」）
                                  if (_targetSong == null)
                                    GuessChartNoSongNotice(
                                      message: _loadFailureMessage,
                                      height: 140,
                                      onOpenSettings: _openSettingsAndRestart,
                                    )
                                  else
                                    GuessPromptStageCard(
                                      badge: (hasOriginalAudio &&
                                              _showOriginalAudioTab)
                                          ? l10n.guessAudioOriginalTab
                                          : widget.mode.title,
                                      trailing: hasOriginalAudio
                                          ? Container(
                                              padding: const EdgeInsets.all(2),
                                              decoration: BoxDecoration(
                                                color:
                                                    AppSurfaces.track(context),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppDesignTokens
                                                            .radiusPill),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  PressScale(
                                                    scale: 0.96,
                                                    child: GestureDetector(
                                                      onTap: () => setState(() =>
                                                          _showOriginalAudioTab =
                                                              false),
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 10,
                                                          vertical: 3,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              !_showOriginalAudioTab
                                                                  ? AppSurfaces
                                                                      .card(
                                                                          context)
                                                                  : Colors
                                                                      .transparent,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                            AppDesignTokens
                                                                .radiusPill,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          l10n.guessAudioClipTab,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: !_showOriginalAudioTab
                                                                ? scheme
                                                                    .onSurface
                                                                : scheme
                                                                    .onSurfaceVariant,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                  PressScale(
                                                    scale: 0.96,
                                                    child: GestureDetector(
                                                      onTap: () {
                                                        if (_isPlaying) {
                                                          _pausePlayback();
                                                        }
                                                        setState(() =>
                                                            _showOriginalAudioTab =
                                                                true);
                                                      },
                                                      child: Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 10,
                                                          vertical: 3,
                                                        ),
                                                        decoration:
                                                            BoxDecoration(
                                                          color:
                                                              _showOriginalAudioTab
                                                                  ? AppSurfaces
                                                                      .card(
                                                                          context)
                                                                  : Colors
                                                                      .transparent,
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(
                                                            AppDesignTokens
                                                                .radiusPill,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          l10n.guessAudioOriginalTab,
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: _showOriginalAudioTab
                                                                ? scheme
                                                                    .onSurface
                                                                : scheme
                                                                    .onSurfaceVariant,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            )
                                          : Text(
                                              '${_currentPlayDuration}s',
                                              style: AppTheme.number(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                      child: (hasOriginalAudio &&
                                              _showOriginalAudioTab)
                                          ? GuessOriginalAudioCard(
                                              key: ValueKey(_audioSeed),
                                              musicId: _luoXueSongId.toString(),
                                              mode: widget.mode,
                                              duration: _currentPlayDuration,
                                              rate: _currentAudioRate,
                                              seed: _audioSeed,
                                              singlePlayer: true,
                                            )
                                          : _buildMusicPlayer(),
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
                                          CrossAxisAlignment.stretch,
                                      children: [
                                        GuessHistoryHeader(
                                          ascending: _isAscending,
                                          onToggleSort: () => setState(() =>
                                              _isAscending = !_isAscending),
                                        ),
                                        const SizedBox(height: 12),
                                        Column(
                                          children: (_isAscending
                                                  ? _guessHistory
                                                  : [..._guessHistory]
                                                      .reversed
                                                      .toList())
                                              .asMap()
                                              .entries
                                              .map((entry) =>
                                                  _buildGuessHistoryItem(
                                                      entry.value,
                                                      _guessHistory
                                                          .indexOf(entry.value),
                                                      null))
                                              .toList(),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              )
                            : GuessChartLoadingView(
                                message: _loadFailureMessage,
                                onOpenSettings: _openSettingsAndRestart,
                                loadingTip: _currentLoadingTip,
                                // 只有「曲库真的没数据」才给重拉按钮：
                                // 筛选太严时该做的是去设置里放宽条件。
                                onRetry: _loadFailureMessage ==
                                        GuessChartLoadingView
                                            .emptyLibraryMessage
                                    ? _retryStartGame
                                    : null,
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
                                                setState(() {
                                                  _isGameOver = true;
                                                  _isWon = false;
                                                  _stopQuestionAudio();
                                                });
                                                // 记录失败
                                                await _recordGameResult(false);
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
      ),
    );
  }
}
