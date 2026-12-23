import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/GuessCoverImage.dart';
import '../../widgets/GuessGameStatusPanel.dart';
import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/utils/CommonWidgetUtil.dart';
import 'package:my_first_flutter_app/entity/GuessChartGame/GuessSong.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/service/Library/SongSearchService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartByBlurredCoverService.dart';
import 'package:my_first_flutter_app/service/GuessChartGame/GuessChartCommonSettingsService.dart';
import 'package:my_first_flutter_app/utils/CommonCacheUtil.dart';
import 'package:my_first_flutter_app/utils/SongFilterUtil.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import '../../utils/ExternalLaunchUtil.dart';
import 'package:my_first_flutter_app/page/GuessChartGame/GuessChartLoadingView.dart';
import 'package:my_first_flutter_app/widgets/TileRevealImage.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/GuessUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/GuessSettingsUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

/// 曲绘拼图猜歌：曲绘被切成若干小块（可设置，默认 1000 块），
/// 每隔一段时间随机揭示一批新的小块并累计显示进度，直到猜中 / 次数用完 / 超时。
/// 其余交互与模糊曲绘猜歌一致。
class GuessChartByTileRevealPage extends StatefulWidget {
  const GuessChartByTileRevealPage({super.key});

  @override
  State<GuessChartByTileRevealPage> createState() =>
      _GuessChartByTileRevealPageState();
}

class _GuessChartByTileRevealPageState
    extends State<GuessChartByTileRevealPage> {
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

  // 倒计时相关
  int _remainingTime = 0;
  Timer? _countdownTimer;

  // 拼图渐显相关
  int _tileCount = 1000; // 切块总数（从设置中加载）
  int _tileRevealIntervalMs = 1500; // 每批揭示间隔（从设置中加载）
  int _revealedTileCount = 0; // 已揭示的小块数
  int _revealBatchSize = 5; // 每批揭示的小块数（按切块数推算）
  int _revealElapsedMs = 0; // 距下一批揭示已累计的毫秒数（暂停时冻结）
  bool _isRevealPaused = false; // 是否已暂停揭示
  List<int> _revealOrder = []; // 小块的揭示顺序（洗牌后的索引序列）
  Timer? _revealTimer;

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
  bool _isAscending = true; // true: 顺序, false: 逆序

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

  // 展示区边长（与其它曲绘模式一致）
  static const double _coverSize = 200.0;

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
    await _cacheUtil.initCache('8');
    await _loadStats();
  }

  // 加载统计数据
  Future<void> _loadStats() async {
    final generation = ++_statsGeneration;
    final stats = await _cacheUtil.getStats('8');
    if (!mounted || generation != _statsGeneration) return;
    setState(() => _stats = Map.from(stats));
  }

  // 重置并刷新统计数据
  Future<void> _resetAndRefreshStats() async {
    final generation = ++_statsGeneration;
    await _cacheUtil.resetStats('8', onUpdated: (stats) {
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
      _tileCount = settings['tileCount'] ?? 1000;
      _tileRevealIntervalMs = settings['tileRevealIntervalMs'] ?? 1500;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    _countdownTimer?.cancel();
    _revealTimer?.cancel();
    super.dispose();
  }

  // 初始化游戏
  Future<void> _initGame() async {
    await _songAliasManager.init();
    await _startNewGame();
  }

  // 开始新游戏
  Future<void> _startNewGame() async {
    _searchTimer?.cancel();
    _searchGeneration++;
    _countdownTimer?.cancel();
    _revealTimer?.cancel();

    // 加载最新的设置
    await _loadSettings();
    if (!mounted) return;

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
      _revealedTileCount = 0;
      _revealOrder = [];
    });

    // 随机选择目标歌曲（使用设置的筛选条件）
    _targetSong = await GuessChartByBlurredCoverService.randomSelectSong(
      selectedVersions: _selectedVersions,
      masterMinDx: _masterMinDx,
      masterMaxDx: _masterMaxDx,
      selectedGenres: _selectedGenres,
    );
    if (_targetSong != null) {
      setState(() {
        _isGameStarted = true;
        _loadFailureMessage = '';
      });

      // 启动小块渐显
      _startTileReveal();
      // 启动倒计时
      _startCountdown();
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

  // 生成小块揭示顺序并启动定时揭示
  //
  // 用 100ms 心跳 + 已累计毫秒数实现倒计时，而不是 Timer.periodic(interval)：
  // 暂停时只需冻结累计值，恢复时从断点继续；同时也顺便得到
  // 「距下一批揭示还剩 N 秒」的读秒，无需第二个定时器。
  void _startTileReveal() {
    _revealTimer?.cancel();

    // 洗牌得到固定揭示顺序：每批按顺序取下一段，
    // 保证「已揭示的块」是随机分布、且不会重复
    _revealOrder = List<int>.generate(_tileCount, (i) => i)..shuffle(Random());

    // 首批立即揭示一部分，之后每 tick 揭示一批
    const int firstBatch = 20;
    _revealBatchSize = _tileCount > 200 ? (_tileCount / 40).round() : 5;
    _revealedTileCount = firstBatch.clamp(0, _tileCount);
    _revealElapsedMs = 0;
    _isRevealPaused = false;

    _revealTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _isGameOver) {
        timer.cancel();
        return;
      }
      // 暂停中：只刷新读秒显示不需要，直接跳过累计
      if (_isRevealPaused) return;
      if (_revealedTileCount >= _tileCount) {
        // 全部揭示完，继续定时没有意义
        timer.cancel();
        return;
      }

      _revealElapsedMs += 100;
      if (_revealElapsedMs >= _tileRevealIntervalMs) {
        _revealElapsedMs = 0;
        setState(() {
          _revealedTileCount =
              (_revealedTileCount + _revealBatchSize).clamp(0, _tileCount);
        });
      } else {
        // 读秒显示精度为 0.1 秒，每次心跳都要刷新读秒胶囊
        setState(() {});
      }
    });
  }

  // 暂停 / 继续揭示
  void _toggleRevealPause() {
    if (_isGameOver || _revealedTileCount >= _tileCount) return;
    setState(() {
      _isRevealPaused = !_isRevealPaused;
    });
  }

  // 距下一批揭示的剩余秒数（0.1 秒精度；暂停时读秒也冻结）
  double get _secondsToNextReveal {
    if (_revealedTileCount >= _tileCount) return 0.0;
    final int remainingMs = _tileRevealIntervalMs - _revealElapsedMs;
    return remainingMs / 1000.0;
  }

  // 当前已揭示小块的索引集合
  Set<int> get _revealedTiles => _revealOrder.take(_revealedTileCount).toSet();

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
      '8',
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
        await GuessChartByBlurredCoverService.buildGuessSongEntity(guessedSong);
    // 计算猜测结果
    guessSong = await GuessChartByBlurredCoverService.calculateGuessResult(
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
      _revealTimer?.cancel();
      setState(() {
        _isGameOver = true;
        _isWon = true;
      });
      await _recordGameResult(true);
    } else if (_maxGuesses > 0 && _guessCount >= _maxGuesses) {
      // 猜测次数用完，游戏结束
      _countdownTimer?.cancel();
      _revealTimer?.cancel();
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
                 Text(context.l10n.flowTheCoverIsSplitIntoTilesAt),
                const SizedBox(height: 8),
                 Text(context.l10n.flowEarlierGuessesImproveYourScoreAverageTime),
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
      final testSong = await GuessChartByBlurredCoverService.randomSelectSong(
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
          final allSongs =
              await GuessChartByBlurredCoverService.loadAllSongs();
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
            extra: [_tileCount, _tileRevealIntervalMs],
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
                icon: Icons.grid_on_rounded,
                children: [
                  GuessSliderTile(
                    label: l10n.flowTileCount,
                    valueText: l10n.flowP0Tiles(data.extra[0].toString()),
                    value: data.extra[0].toDouble(),
                    min: 100,
                    max: 10000,
                    divisions: 99,
                    onChanged: (value) {
                      data.extra[0] = value.toInt();
                      refresh();
                    },
                  ),
                  GuessSliderTile(
                    label: l10n.flowRevealInterval,
                    valueText: l10n.flowP0Seconds2(
                        (data.extra[1] / 1000).toStringAsFixed(1)),
                    value: data.extra[1].toDouble(),
                    min: 100,
                    max: 10000,
                    divisions: 99,
                    onChanged: (value) {
                      data.extra[1] = value.toInt();
                      refresh();
                    },
                  ),
                ],
              ),
              GuessSettingsResetButton(
                onPressed: () {
                  final defaults = _settingsService.defaultSettings();
                  data.applyCommonDefaults(defaults);
                  data.extra[0] = defaults['tileCount'] as int;
                  data.extra[1] = defaults['tileRevealIntervalMs'] as int;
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
            tileCount: data.extra[0],
            tileRevealIntervalMs: data.extra[1],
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
      title: context.l10n.featureCoverPuzzleQuiz,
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

                                  // 拼图曲绘舞台（结算原地揭晓完整曲绘）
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
                                          : l10n.guessStageTile,
                                      subtitle: _isGameOver
                                          ? l10n.guessStageRevealed
                                          : null,
                                      trailing: Text(
                                        '${_isGameOver ? _tileCount : _revealedTileCount} / $_tileCount',
                                        style: AppTheme.number(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: scheme.primary,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Center(
                                            child: !_isGameOver
                                                ? _buildTileRevealCover(
                                                    _targetSong!.id)
                                                : Container(
                                                    width: _coverSize,
                                                    height: _coverSize,
                                                    decoration: BoxDecoration(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              AppDesignTokens
                                                                  .radiusMedium),
                                                      border: Border.all(
                                                        color: scheme
                                                            .outlineVariant
                                                            .withValues(
                                                                alpha: 0.55),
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
                                                        size: _coverSize,
                                                      ),
                                                    ),
                                                  ),
                                          ),
                                          if (!_isGameOver &&
                                              _revealedTileCount <
                                                  _tileCount) ...[
                                            const SizedBox(height: 12),
                                            _buildTileRevealControls(),
                                          ],
                                        ],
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
                                          onToggleSort: () => setState(() =>
                                              _isAscending = !_isAscending),
                                        ),
                                        const SizedBox(height: 12),
                                        Column(
                                          children: (_isAscending
                                                  ? _guessHistory
                                                  : _guessHistory.reversed
                                                      .toList())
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
                                            }).toList(),
                                        ),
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
                                                  // 投降时取消倒计时和渐显
                                                  _countdownTimer?.cancel();
                                                  _revealTimer?.cancel();
                                                  setState(() {
                                                    _isGameOver = true;
                                                    _isWon = false;
                                                  });
                                                  await _recordGameResult(
                                                      false);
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

  /// 拼图控制行：进度 + 读秒 + 暂停/继续按钮。
  ///
  /// 读秒显示「N 秒后揭示下一批」，暂停时冻结并显示「已暂停」；
  /// 全部揭示完或游戏结束后按钮隐藏，只保留进度文字。
  Widget _buildTileRevealControls() {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final pct = (_revealedTileCount / _tileCount).clamp(0.0, 1.0);

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      _isRevealPaused
                          ? l10n.flowRevealPaused
                          : l10n.flowNextRevealInP0S(
                              _secondsToNextReveal.toStringAsFixed(1),
                            ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(pct * 100).round()}%',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SmoothLinearProgressIndicator(
                value: pct,
                minHeight: 6,
                color: scheme.primary,
                backgroundColor: AppSurfaces.track(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        PressScale(
          scale: 0.96,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _toggleRevealPause,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isRevealPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded,
                    size: 16,
                    color: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _isRevealPaused
                        ? l10n.flowResumeReveal
                        : l10n.flowPauseReveal,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 构建分块渐显的曲绘。
  ///
  /// 用 [CustomPaint] 按小块网格逐块裁剪绘制：已揭示的块画曲绘对应区域，
  /// 未揭示的块画灰色底。切块数较大（如 1000）时每个小块约 6px，
  /// 视觉上就是「曲绘从随机散布的碎块中逐渐拼合出来」。
  Widget _buildTileRevealCover(String songId) {
    return Container(
      width: _coverSize,
      height: _coverSize,
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        child: TileRevealImage(
          songId: songId,
          size: _coverSize,
          tileCount: _tileCount,
          revealedTiles: _revealedTiles,
          emptyColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}
