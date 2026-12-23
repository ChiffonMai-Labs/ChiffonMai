import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/GuessCoverImage.dart';
import '../../widgets/GuessGameStatusPanel.dart';
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/utils/CommonWidgetUtil.dart';
import 'package:flutter/services.dart';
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
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/GuessUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/GuessSettingsUi.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CoverUtil.dart';

/// 高斯模糊和像素马赛克共用答题流程，各自保留独立统计。
class GuessChartByBlurredCoverPage extends StatefulWidget {
  const GuessChartByBlurredCoverPage({super.key, this.pixelated = false});
  final bool pixelated;

  @override
  State<GuessChartByBlurredCoverPage> createState() =>
      _GuessChartByBlurredCoverPageState();
}

class _GuessChartByBlurredCoverPageState
    extends State<GuessChartByBlurredCoverPage> {
  String get _gameId => widget.pixelated ? 'pixelated_cover' : '3';
  int _roundGeneration = 0;
  bool _guessPending = false;
  ImageProvider? _pixelatedProvider;
  // 游戏状态
  bool _isGameStarted = false;
  Song? _targetSong;
  List<GuessSong> _guessHistory = [];
  int _guessCount = 0;
  int _maxGuesses = 10; // 从设置中加载
  int _timeLimit = 0; // 从设置中加载，0表示无限制
  bool _isGameOver = false;
  bool _isWon = false;
  String _loadFailureMessage = ''; // 开局取曲失败时的提示（空 = 加载中/没失败）

  // 倒计时相关
  int _remainingTime = 0;
  Timer? _countdownTimer;

  // 模糊程度（0-100，默认50）
  int _blurLevel = 50;
  int _currentBlurLevel = 50;
  int _pixelationLevel = GuessChartCommonSettingsService.defaultPixelationLevel;
  int _currentPixelationLevel = GuessChartCommonSettingsService.defaultPixelationLevel;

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
  // ignore: unused_field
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

  @override
  void initState() {
    super.initState();
    _songAliasManager = SongAliasManager.instance;
    _settingsService = GuessChartCommonSettingsService();
    _initCache();
    _initGame();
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

  @override
  void dispose() {
    _searchController.dispose();
    _searchTimer?.cancel();
    _countdownTimer?.cancel();
    super.dispose();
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
      _blurLevel = settings['blurLevel'] ?? 50;
      _pixelationLevel = settings['pixelationLevel'] ?? GuessChartCommonSettingsService.defaultPixelationLevel;
    });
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
      _gameStartTime = null; // 线索就绪后再计时。
      _targetSong = null;
      _pixelatedProvider = null;
      _guessPending = false;
      // 应用新的模糊程度设置
      _currentBlurLevel = _blurLevel;
      _currentPixelationLevel = _pixelationLevel;
    });

    // 随机选择目标歌曲（使用设置的筛选条件）
    final targetSong = await GuessChartByBlurredCoverService.randomSelectSong(
      selectedVersions: _selectedVersions,
      masterMinDx: _masterMinDx,
      masterMaxDx: _masterMaxDx,
      selectedGenres: _selectedGenres,
    );
    if (!mounted || generation != _roundGeneration) return;
    if (targetSong != null) {
      ImageProvider? pixelated;
      if (widget.pixelated) {
        try {
          final original = await CoverUtil.resolveCoverProvider(targetSong.id);
          if (!mounted || generation != _roundGeneration) return;
          pixelated = GuessPixelatedCover.provider(original,
              destructionLevel: _currentPixelationLevel);
          Object? error;
          await precacheImage(pixelated, context,
              onError: (e, _) => error = e).timeout(const Duration(seconds: 15));
          if (!mounted || generation != _roundGeneration) return;
          if (error != null) throw error!;
        } catch (e) {
          if (!mounted || generation != _roundGeneration) return;
          setState(() {
            _isGameStarted = true;
            _loadFailureMessage = context.l10n.flowCouldNotLoadTheMosaicCoverTry;
          });
          return;
        }
      }
      setState(() {
        _targetSong = targetSong;
        _pixelatedProvider = pixelated;
        _gameStartTime = DateTime.now();
        _isGameStarted = true;
        _loadFailureMessage = '';
      });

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

  // 启动倒计时
  void _startCountdown() {
    if (_timeLimit <= 0) return; // 无时间限制

    // 先取消之前可能存在的倒计时
    _countdownTimer?.cancel();

    _countdownTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      setState(() {
        if (_isGameOver) {
          // 游戏已结束，取消倒计时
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
    if (_isGameOver || _targetSong == null || _guessPending) return;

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

    final generation = _roundGeneration;
    final target = _targetSong!;
    _guessPending = true;
    try {
    // 构建猜测实体
    var guessSong =
        await GuessChartByBlurredCoverService.buildGuessSongEntity(guessedSong);
    if (!mounted || generation != _roundGeneration || _isGameOver) return;
    // 计算猜测结果
    guessSong = await GuessChartByBlurredCoverService.calculateGuessResult(
        guessSong, target, Theme.of(context).brightness);
    if (!mounted || generation != _roundGeneration || _isGameOver) return;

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
      // 记录成功
      await _recordGameResult(true);
    } else if (_maxGuesses > 0 && _guessCount >= _maxGuesses) {
      // 猜测次数用完，游戏结束
      _countdownTimer?.cancel();
      setState(() {
        _isGameOver = true;
        _isWon = false;
      });
      // 记录失败
      await _recordGameResult(false);
    }
    } finally {
      if (generation == _roundGeneration) _guessPending = false;
    }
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
    // 先取消之前可能存在的倒计时
    // use_build_context_synchronously
    // 等退出动画和保存提示完成后，再在后台校验整份曲库。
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
      builder: (_) => GuessGameSettingsDialog<
          GuessGameSettingsData<List<int>>>(
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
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
            extra: [_blurLevel, _pixelationLevel],
          );
        },
        contentBuilder: (dialogContext, data, refresh) {
          final l10n = dialogContext.l10n;
          final level = widget.pixelated ? data.extra[1] : data.extra[0];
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
                icon: widget.pixelated
                    ? Icons.grid_view_rounded
                    : Icons.blur_on_rounded,
                children: [
                  GuessSliderTile(
                    label: widget.pixelated
                        ? l10n.flowDestruction
                        : l10n.flowBlur,
                    valueText: '$level%',
                    value: level.toDouble(),
                    min: 0,
                    max: 100,
                    divisions: 100,
                    onChanged: (value) {
                      if (widget.pixelated) {
                        data.extra[1] = value.toInt();
                      } else {
                        data.extra[0] = value.toInt();
                      }
                      refresh();
                    },
                    hint: widget.pixelated
                        ? l10n.flow0ShowsTheOriginalHigherValuesCreate3
                        : null,
                  ),
                ],
              ),
              GuessSettingsResetButton(
                onPressed: () {
                  final defaults = _settingsService.defaultSettings();
                  data.applyCommonDefaults(defaults);
                  data.extra[0] = defaults['blurLevel'] as int;
                  data.extra[1] = defaults['pixelationLevel'] as int;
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
            blurLevel: widget.pixelated ? null : data.extra[0],
            pixelationLevel: widget.pixelated ? data.extra[1] : null,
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
                if (widget.pixelated) ...[
                   Text(context.l10n.flowCoverArtIsTurnedIntoAPixel),
                  const SizedBox(height: 8),
                   Text(context.l10n.flowTheOriginalCoverAppearsAfterACorrect),
                  const SizedBox(height: 16),
                ],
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

  // 获取排序后的猜测历史
  List<GuessSong> _getSortedGuessHistory() {
    List<GuessSong> sortedHistory = List.from(_guessHistory);
    if (!_isAscending) {
      sortedHistory = sortedHistory.reversed.toList();
    }
    return sortedHistory;
  }

  // 显示模糊曲绘
  Widget _buildBlurredCover(String songId) {
    if (widget.pixelated && !_isGameOver) {
      final provider = _pixelatedProvider;
      return provider == null ? const SizedBox.square(dimension: 200)
          : Column(mainAxisSize: MainAxisSize.min, children: [
              ClipRRect(borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
                  child: GuessPixelatedCover(image: provider)),
              const SizedBox(height: 10),
              Text(context.l10n.flowDestructionP0((_currentPixelationLevel).toString()),
                  style: TextStyle(fontSize: 13,
                      color: Theme.of(context).colorScheme.onSurfaceVariant)),
            ]);
    }
    return Container(
      width: 200,
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: !_isGameOver
            ? ImageFiltered(
                imageFilter: ImageFilter.blur(
                    sigmaX: _currentBlurLevel / 3,
                    sigmaY: _currentBlurLevel / 3),
                child: GuessCoverImage(songId: songId, size: 200),
              )
            : GuessCoverImage(songId: songId, size: 200),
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
      title: widget.pixelated ? context.l10n.featurePixelCoverQuiz : context.l10n.featureBlurredCoverQuiz,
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

                                  // 题面舞台（结算原地平滑切换为清晰原图）
                                  if (_targetSong == null)
                                    GuessChartNoSongNotice(
                                      message: _loadFailureMessage,
                                      height: 200,
                                      onOpenSettings: _openSettingsAndRestart,
                                    )
                                  else
                                    GuessPromptStageCard(
                                      badge: widget.pixelated
                                          ? l10n.featurePixelCoverQuiz
                                          : l10n.featureBlurredCoverQuiz,
                                      subtitle: _isGameOver
                                          ? l10n.guessStageRevealed
                                          : null,
                                      trailing: _isGameOver
                                          ? null
                                          : Text(
                                              widget.pixelated
                                                  ? '${_currentPixelationLevel}%'
                                                  : '${_currentBlurLevel}%',
                                              style: AppTheme.number(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: scheme.onSurfaceVariant,
                                              ),
                                            ),
                                      child: Center(
                                        child: AnimatedSwitcher(
                                          duration: AppDesignTokens.motion(
                                            context,
                                            AppDesignTokens.mediumMotion,
                                          ),
                                          child: !_isGameOver
                                              ? KeyedSubtree(
                                                  key: const ValueKey(
                                                      'obscured'),
                                                  child: _buildBlurredCover(
                                                      _targetSong!.id),
                                                )
                                              : Container(
                                                  key: const ValueKey(
                                                      'revealed'),
                                                  width: 200,
                                                  height: 200,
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
                                                      size: 200,
                                                    ),
                                                  ),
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
                                          onToggleSort: () => setState(() =>
                                              _isAscending = !_isAscending),
                                        ),
                                        const SizedBox(height: 12),
                                        Column(
                                          children: _getSortedGuessHistory()
                                              .asMap()
                                              .entries
                                              .map((entry) {
                                            // 获取原始索引（保持序号不变）
                                            final originalIndex = _guessHistory
                                                .indexOf(entry.value);
                                            return _buildGuessHistoryItem(
                                                entry.value,
                                                originalIndex,
                                                null);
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
                                              // 投降时取消倒计时
                                              _countdownTimer?.cancel();
                                              setState(() {
                                                _isGameOver = true;
                                                _isWon = false;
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
