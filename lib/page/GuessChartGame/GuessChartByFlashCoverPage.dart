import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/GuessCoverImage.dart';
import '../../widgets/GuessGameStatusPanel.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/utils/CommonWidgetUtil.dart';
import 'package:my_first_flutter_app/entity/GuessChartGame/GuessSong.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/service/Library/SongSearchService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartByInfoService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartCommonSettingsService.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/CommonCacheUtil.dart';
import 'package:my_first_flutter_app/utils/SongFilterUtil.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import '../../utils/ExternalLaunchUtil.dart';
import 'package:my_first_flutter_app/page/GuessChartGame/GuessChartLoadingView.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/GuessUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/GuessSettingsUi.dart';

/// 曲绘快闪猜歌：曲绘只在开局瞬间显示一小段时间（可设置，默认 0.3s），
/// 之后消失，凭记忆在和无提示猜歌相同的交互页面中猜歌。
class GuessChartByFlashCoverPage extends StatefulWidget {
  const GuessChartByFlashCoverPage({super.key});

  @override
  State<GuessChartByFlashCoverPage> createState() =>
      _GuessChartByFlashCoverPageState();
}

class _GuessChartByFlashCoverPageState
    extends State<GuessChartByFlashCoverPage> {
  // 游戏状态
  bool _isGameStarted = false;
  Song? _targetSong;
  List<GuessSong> _guessHistory = [];
  int _guessCount = 0;
  int _maxGuesses = 10; // 从设置中加载
  int _timeLimit = 0; // 从设置中加载，0表示无限制
  bool _isGameOver = false;
  bool _isWon = false;
  String _loadFailureMessage = ''; // 开局取曲失败时的提示（空 = 没失败）

  // 游戏时间记录
  DateTime? _gameStartTime;
  bool _resultRecorded = false;
  int _statsGeneration = 0;

  // 统计数据
  Map<String, dynamic> _stats = {
    'correct': 0,
    'wrong': 0,
    'accuracy': 0.0,
    'avgTime': 0.0,
  };

  // 缓存工具
  final _cacheUtil = CommonCacheUtil();

  // 倒计时相关
  int _remainingTime = 0;
  Timer? _countdownTimer;

  // 设置相关
  List<String> _selectedVersions = [];
  double _masterMinDx = 1.0;
  double _masterMaxDx = 15.0;
  List<String> _selectedGenres = [];
  int _flashDurationMs = 300; // 曲绘快闪时长
  late GuessChartCommonSettingsService _settingsService;

  // 快闪相关
  bool _showFlashCover = false;
  ImageProvider? _flashCoverProvider;
  int _roundGeneration = 0;
  Timer? _flashTimer;

  // 搜索状态
  TextEditingController _searchController = TextEditingController();
  List<Song> _searchResults = [];
  bool _isSearching = false;
  Timer? _searchTimer;
  int _searchGeneration = 0;
  static const Duration _searchDelay = Duration(milliseconds: 800);
  bool _showSearchResults = false;

  // 排序状态
  bool _isAscending = true; // true: 顺序, false: 逆序

  // 歌曲别名管理器
  late SongAliasManager _songAliasManager;

  @override
  void initState() {
    super.initState();
    _songAliasManager = SongAliasManager.instance;
    _settingsService = GuessChartCommonSettingsService();
    _loadSettings();
    _initCache();
    _initGame();
  }

  // 初始化缓存
  Future<void> _initCache() async {
    await _cacheUtil.initCache('7');
    await _loadStats();
  }

  // 加载统计数据
  Future<void> _loadStats() async {
    final generation = ++_statsGeneration;
    final stats = await _cacheUtil.getStats('7');
    if (!mounted || generation != _statsGeneration) return;
    setState(() => _stats = Map.from(stats));
  }

  // 重置并刷新统计数据
  Future<void> _resetAndRefreshStats() async {
    final generation = ++_statsGeneration;
    await _cacheUtil.resetStats('7', onUpdated: (stats) {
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
      _flashDurationMs = settings['flashDurationMs'] ?? 300;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    _countdownTimer?.cancel();
    _flashTimer?.cancel();
    ++_roundGeneration;
    super.dispose();
  }

  // 初始化游戏
  Future<void> _initGame() async {
    await _songAliasManager.init();
    await _startNewGame();
  }

  // 开始新游戏
  Future<void> _startNewGame() async {
    final generation = ++_roundGeneration;
    _searchTimer?.cancel();
    _searchGeneration++;
    // 取消之前的倒计时
    _countdownTimer?.cancel();
    _flashTimer?.cancel();

    // 加载最新的设置
    await _loadSettings();
    if (!mounted || generation != _roundGeneration) return;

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
      _remainingTime = _timeLimit; // 重置倒计时
      _resultRecorded = false;
      _gameStartTime = DateTime.now(); // 记录游戏开始时间
      _showFlashCover = false;
      _flashCoverProvider = null;
    });

    // 随机选择目标歌曲（使用设置的筛选条件）
    final targetSong = await GuessChartByInfoService.randomSelectSong(
      selectedVersions: _selectedVersions,
      masterMinDx: _masterMinDx,
      masterMaxDx: _masterMaxDx,
      selectedGenres: _selectedGenres,
    );
    if (!mounted || generation != _roundGeneration) return;
    _targetSong = targetSong;
    if (targetSong != null) {
      // 快闪计时从实际图片完成解码后开始，冷缓存也能看到完整的闪现时长。
      final provider = await CoverUtil.resolveCoverProvider(targetSong.id);
      if (!mounted || generation != _roundGeneration) return;
      await precacheImage(provider, context);
      if (!mounted || generation != _roundGeneration) return;
      setState(() {
        _flashCoverProvider = provider;
        _isGameStarted = true;
        _loadFailureMessage = '';
        _gameStartTime = DateTime.now();
      });

      // 快闪曲绘
      _startFlashCover();
      // 启动倒计时
      _startCountdown();
      return;
    }

    // 抽曲失败：**绝不能**就此留在加载态（详见 GuessChartLoadingView 注释）。
    // 原先这里没有 else 分支，曲库缓存为空时页面会永久转圈。
    final libraryEmpty = await GuessChartLoadingView.isSongLibraryEmpty();
    if (!mounted || generation != _roundGeneration) return;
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

  // 快闪展示曲绘：显示 flashDurationMs 后自动隐藏
  void _startFlashCover() {
    _flashTimer?.cancel();
    setState(() {
      _showFlashCover = true;
    });
    _flashTimer = Timer(Duration(milliseconds: _flashDurationMs), () {
      if (!mounted) return;
      setState(() {
        _showFlashCover = false;
      });
    });
  }

  // 启动倒计时
  void _startCountdown() {
    if (_timeLimit <= 0) return; // 无时间限制
    _countdownTimer?.cancel();

    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      setState(() {
        if (_isGameOver) {
          _countdownTimer?.cancel();
        } else if (_remainingTime > 0) {
          _remainingTime--;
        } else {
          // 时间到，游戏结束
          _countdownTimer?.cancel();
          _isGameOver = true;
          _isWon = false;
          // 记录失败
          _recordGameResult(false);
        }
      });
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
      '7',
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
    // 抽不到曲时整页仍然可用（题面区显示原因），但猜是空操作
    if (_isGameOver || _targetSong == null) return;

    // 检查是否已经猜过这首歌
    bool hasGuessed =
        _guessHistory.any((guess) => guess.songId == int.parse(guessedSong.id));
    if (hasGuessed) {
      AppToast.show(context.l10n.flowYouAlreadyGuessedThisSong, duration: Duration(seconds: 2), tone: AppToastTone.success);
      _searchController.clear();
      _searchResults = [];
      _showSearchResults = false;
      _isSearching = false;
      return;
    }

    // 构建猜测实体
    var guessSong =
        await GuessChartByInfoService.buildGuessSongEntity(guessedSong);
    // 计算猜测结果
    guessSong = await GuessChartByInfoService.calculateGuessResult(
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
    if (guessedSong.basicInfo.title == _targetSong!.basicInfo.title) {
      // 猜对了，游戏结束
      _countdownTimer?.cancel();
      setState(() {
        _isGameOver = true;
        _isWon = true;
      });
      await _recordGameResult(true);
    } else if (_maxGuesses > 0 && _guessCount >= _maxGuesses) {
      // 猜测次数用完，游戏结束
      _countdownTimer?.cancel();
      setState(() {
        _isGameOver = true;
        _isWon = false;
      });
      await _recordGameResult(false);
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
                 Text(context.l10n.flowTheCoverFlashesBrieflyAtTheStart),
                const SizedBox(height: 8),
                 Text(context.l10n.flowRememberTheCoverThenSearchBelowAnd),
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
                 Text(context.l10n.flowDesignInspiration2),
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
  }) async {
    // Let the dialog pop animation and the save confirmation render before
    // the full-library validation starts on the UI isolate.
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (!mounted) return;
    try {
      final testSong = await GuessChartByInfoService.randomSelectSong(
        selectedVersions: selectedVersions,
        masterMinDx: masterMinDx,
        masterMaxDx: masterMaxDx,
        selectedGenres: selectedGenres,
      );
      if (testSong != null || !mounted) return;
      AppToast.show(context.l10n.flowNoSongsMatchTheseFiltersBroadenYour, duration: Duration(seconds: 4), tone: AppToastTone.warning);
    } catch (e) {
      debugPrint('校验筛选条件失败: $e');
    }
  }

  // 显示设置对话框：先立即弹出，再在对话框内异步加载设置与筛选选项。
  Future<void> _showSettingsDialog() {
    return showDialog<void>(
      context: context,
      builder: (_) => GuessGameSettingsDialog<GuessGameSettingsData<List<int>>>(
        load: () async {
          await _loadSettings();
          final allSongs = await GuessChartByInfoService.loadAllSongs();
          final filterOptions =
              SongFilterUtil.selectableFilters(allSongs ?? const <Song>[]);
          return GuessGameSettingsData<List<int>>(
            allVersions: filterOptions.versions,
            allGenres: filterOptions.genres,
            selectedVersions: List.from(_selectedVersions),
            masterMinDx: _masterMinDx,
            masterMaxDx: _masterMaxDx,
            selectedGenres: List.from(_selectedGenres),
            maxGuesses: _maxGuesses,
            timeLimit: _timeLimit,
            extra: [_flashDurationMs],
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
                icon: Icons.flash_on_rounded,
                children: [
                  GuessSliderTile(
                    label: l10n.flowFlashDuration,
                    valueText: l10n.flowP0Seconds2(
                        (data.extra[0] / 1000).toStringAsFixed(1)),
                    value: data.extra[0].toDouble(),
                    min: 100,
                    max: 3000,
                    divisions: 58,
                    onChanged: (value) {
                      data.extra[0] = value.toInt();
                      refresh();
                    },
                  ),
                ],
              ),
              GuessSettingsResetButton(
                onPressed: () {
                  final defaults = _settingsService.defaultSettings();
                  data.applyCommonDefaults(defaults);
                  data.extra[0] = defaults['flashDurationMs'] as int;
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
            flashDurationMs: data.extra[0],
          );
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
      title: context.l10n.featureFlashCoverQuiz,
      resizeToAvoidBottomInset: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final l10n = context.l10n;
          final scheme = Theme.of(context).colorScheme;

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
                                const SizedBox(height: AppDesignTokens.cardGap),

                                // 快闪曲绘舞台
                                if (_targetSong == null)
                                  GuessChartNoSongNotice(
                                    message: _loadFailureMessage,
                                    height: 200,
                                    onOpenSettings: _openSettingsAndRestart,
                                  )
                                else
                                  GuessPromptStageCard(
                                    badge: _isGameOver
                                        ? l10n.guessStageFullCover
                                        : l10n.guessStageFlash,
                                    subtitle: _isGameOver
                                        ? l10n.guessStageRevealed
                                        : null,
                                    child: Center(
                                      child: (_isGameOver || _showFlashCover)
                                          ? Container(
                                              width: 200,
                                              height: 200,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppDesignTokens
                                                            .radiusMedium),
                                                border: Border.all(
                                                  color: scheme.outlineVariant
                                                      .withValues(alpha: 0.55),
                                                ),
                                              ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppDesignTokens
                                                                .radiusMedium -
                                                            1),
                                                child: GuessCoverImage(
                                                  songId: _targetSong!.id,
                                                  size: 200,
                                                  provider: _flashCoverProvider,
                                                ),
                                              ),
                                            )
                                          : Container(
                                              width: 200,
                                              height: 120,
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 14),
                                              decoration: BoxDecoration(
                                                color:
                                                    AppSurfaces.inset(context),
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppDesignTokens
                                                            .radiusMedium),
                                                border: Border.all(
                                                  color: scheme.outlineVariant
                                                      .withValues(alpha: 0.55),
                                                ),
                                              ),
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .visibility_off_outlined,
                                                    size: 24,
                                                    color:
                                                        scheme.onSurfaceVariant,
                                                  ),
                                                  const SizedBox(height: 8),
                                                  Text(
                                                    l10n.guessCoverHiddenTitle,
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: scheme.onSurface,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    l10n.guessCoverHiddenBody,
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      color: scheme
                                                          .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                    ),
                                  ),

                                // 游戏结果显示（隐藏缩略图避免双图重复）
                                if (_isGameOver && _targetSong != null) ...[
                                  const SizedBox(
                                      height: AppDesignTokens.cardGap),
                                  GuessAnswerCard(
                                    song: _targetSong!,
                                    isWon: _isWon,
                                    hideCover: true,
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
                          : GuessChartLoadingView(
                              message: _loadFailureMessage,
                              onOpenSettings: _openSettingsAndRestart,
                              // 只有「曲库真的没数据」才给重拉按钮：
                              // 筛选太严时该做的是去设置里放宽条件。
                              onRetry: _loadFailureMessage ==
                                      GuessChartLoadingView.emptyLibraryMessage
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
                                                _countdownTimer?.cancel();
                                                _flashTimer?.cancel();
                                                setState(() {
                                                  _isGameOver = true;
                                                  _isWon = false;
                                                });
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
    );
  }
}
