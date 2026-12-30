import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../widgets/AccountAuthorizationStatus.dart';
import '../Community/SurveysHubPage.dart';
import '../Library/CustomTagsPage.dart';
import '../../l10n/FeatureLocalizations.dart';
import '../../service/GuessChartGame/GuessAudioService.dart';
import '../GuessChartGame/GuessGameSettingsPage.dart';
import 'dart:async';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import '../ChartPlay/SlideRiskPage.dart';
import '../../widgets/MainNavigationInsets.dart';
import '../../utils/SearchInteractionPreferences.dart';
import '../../utils/CoverUtil.dart';
import '../../entity/DivingFish/Song.dart';
import '../../service/Library/SongSearchService.dart';
import '../song_info/SongInfoPage.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/page/RankingList/AvgScoreRankingListPage.dart';
import 'package:my_first_flutter_app/page/RankingList/FittedRatingRankingListPage.dart';
import 'package:my_first_flutter_app/page/RankingList/RatingRankListPage.dart';
import 'package:my_first_flutter_app/page/RankingList/SpecialRankingListPage.dart';
import 'package:my_first_flutter_app/service/RankingList/AvgRankingListService.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../constant/AppLinks.dart';
import '../../service/Home/HomeService.dart';
import '../../manager/AppUpdate/LZYCheckUpdateManager.dart';
import '../../widgets/ThemePreferenceControls.dart';
import '../../widgets/AccountRegistrationGuideDialog.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../utils/AppTheme.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppModePreferences.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppUi.dart';
import '../../utils/AppConstants.dart';
import '../../utils/SecureCredentialStore.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../Library/DifficultyDistributionPage.dart';
import '../System/SettingsPage.dart';
import '../../manager/DivingFish/DivingFishOAuthManager.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/Song/MaidataManager.dart';
import '../../manager/Song/SongAliasManager.dart';
import '../../entity/Home/FeatureModels.dart';
import '../Hub/HubComponents.dart';
import 'FavoriteManagerPage.dart';
import 'FeatureCategoryPage.dart';
import '../../utils/FeatureRegistry.dart';
import '../Calculator/AchievementFullReverseCalculatorPage.dart';
import '../Calculator/AchievementRateCalculatorPage.dart';
import '../../widgets/SyncScoreDialogs.dart';
import '../Library/VersionViewPage.dart';
import '../Best50/Best50Page.dart';
import '../Best50/DiffBest50Page.dart';
import '../Best50/PersonalizedBest50Page.dart';
import '../Best50/PersonalizedDiffBest50Page.dart';
import '../Best50/CustomBest50Page.dart';
import '../Best50/IdealBest50Page.dart';
import '../History/RatingHistoryPage.dart';
import '../History/RecentPlayPage.dart';
import '../History/ScoreImprovementHistoryPage.dart';
import '../Attendance/GlobalArcadeMapPage.dart';
import '../Collection/CollectionProgressPage.dart';
import '../Collection/CollectionSearchPage.dart';
import '../Collection/SubMonitorPreviewPage.dart';
import '../Collection/TrackStartPreviewPage.dart';
import '../GuessChartGame/GuessChartByAliaPage.dart';
import '../GuessChartGame/GuessChartByBlurredCoverPage.dart';
import '../GuessChartGame/GuessChartByCoverPage.dart';
import '../GuessChartGame/GuessChartByInfoPage.dart';
import '../GuessChartGame/GuessChartBySongExcerptPage.dart';
import '../GuessChartGame/GuessSongByOpenLettersPage.dart';
import '../GuessChartGame/GuessChartByFlashCoverPage.dart';
import '../GuessChartGame/GuessChartByTileRevealPage.dart';
import '../GuessChartGame/GuessChartByChartPeekPage.dart';
import '../KaleidXScope/KaleidXScopeSelectPage.dart';
import '../Attendance/FavoriteFolderPage.dart';
import '../System/MaimaiServerStatusPage.dart';
import '../Multiplayer/MultiplayerLobbyPage.dart';
import '../Score/PaiziProgressPage.dart';
import '../ChartPlay/PersonalizedChartPlayConfigure.dart';
import '../Portable/PortablePlayerPage.dart';
import '../Attendance/NextPlayQueuePage.dart';
import '../System/LoadingTipsPage.dart';
import '../Score/PersonalizedScorePage.dart';
import '../RankTable/RankTablePage.dart';
import '../Recommend/RandomChartPage.dart';
import '../Attendance/AttendanceWheelPage.dart';
import '../Community/SongBottlePage.dart';
import '../Recommend/RatingRecommendPage.dart';
import '../Recommend/GainRecommendPage.dart';
import '../Recommend/DsRangeRecommendPage.dart';
import '../Recommend/RecommendByTagsPage.dart';
import '../Calculator/SingleRatingCalculatorPage.dart';
import '../Library/SongSearchPage.dart';
import '../Library/UnionUpdateComparePage.dart';
import '../Library/UpdateCalendarPage.dart';
import '../Score/UserScoreSearchPage.dart';
import '../About/AboutAppPage.dart';
import '../About/AnnouncementsPage.dart';
import '../Community/IssuesBoardPage.dart';
import '../../service/Community/IssueUnreadService.dart';
import '../../service/About/AnnouncementService.dart';
import '../About/SupportDeveloperPage.dart';
import '../About/FriendLinksPage.dart';
import '../Recognition/CoverRecognitionPage.dart';
import '../Recognition/ScoreOcrPage.dart';
import '../System/DataBackupPage.dart';
import '../Recommend/DailyRecommendPage.dart';
import '../Awmc/AwmcCabinetPage.dart';
import '../Awmc/AwmcCommunityPage.dart';
import '../Awmc/AwmcOfficialPage.dart';
import '../GuessChartGame/LocalSongQuizPage.dart';
import '../Score/ScoreInsightsPage.dart';
import '../../widgets/RefreshDataDialog.dart'
    show
        showRefreshDataDialog,
        executeRefreshData,
        RefreshDataRequest,
        CurrentDataSourceNotifier,
        RefreshDataSource,
        refreshBest50DataWithProgress,
        launchUrlFallback;
import '../Score/FriendComparePage.dart';
import '../Community/RecentCommentsPage.dart';
import '../Community/RecentRatingsPage.dart';
import 'package:my_first_flutter_app/utils/FavoriteFeaturesNotifier.dart';
import 'package:my_first_flutter_app/utils/LoginStateNotifier.dart';
import 'package:my_first_flutter_app/utils/UserProfileNotifier.dart';
import '../../widgets/AccountSwitchSheet.dart';
import '../../utils/SyncRouteNotifier.dart';
import '../../utils/HomeRefreshNotifier.dart';
import '../../utils/RefreshErrorPresenter.dart';
import '../../widgets/ErrorMessageDialog.dart';
import '../../utils/UpdateNotifier.dart';
import '../../widgets/ConfettiEffect.dart';
import '../../utils/NavigationPreferences.dart';
import '../../widgets/QuickSearchBar.dart';
import '../../widgets/FeatureSearchOverlay.dart';
import '../../widgets/MarqueeText.dart';
import '../../service/Community/CommunityAvatarStore.dart';
import '../../widgets/CommunityAvatar.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/HomeStatusWidgets.dart';
import '../../service/Home/HomeWidgetService.dart';
import 'package:my_first_flutter_app/widgets/FavoriteEditGrid.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
// ds值与歌曲对应关系数据类已随 _calculateRatingLimits 一起抽离到
// lib/widgets/RefreshDataDialog.dart，不再需要此处的定义。

// 首页初始化时间间隔常量
class _InitInterval {
  static const Duration initializationCooldown = Duration(days: 7);
}

/// 首页功能搜索结果，保留分类信息以便展示功能路径。
class _HomeFeatureSearchEntry {
  final ButtonCategory category;
  final ButtonItem item;

  const _HomeFeatureSearchEntry(this.category, this.item);
}

// 应用常量类：集中管理所有硬编码的配置值

// ButtonItem / ButtonCategory 已移至 ../../entity/Home/FeatureModels.dart

/// 首页页头的问候语：`欢迎回来，<昵称>`，**永远单行、整行同字号**。
///
/// ── 为什么需要它 ──
/// 360dp 屏上页头可用宽度只有约 272px（左右各 20px 页边距 + 右侧主题按钮 48px）。
/// 「欢迎回来，」在 24px 下要占 120px，留给昵称的只剩约 150px ——
/// **6 个汉字就开始换行**，而机台昵称最长 8 个字，几乎人人都会撞上（实测 8 字
/// 昵称确实会排成两行）。页头一旦变两行，下面的仪表盘就整体往下跳。
///
/// ── 做法 ──
/// **不做大小混排**：问候语和昵称用同一个字号。放不下时按 `可用宽度 / 实际宽度`
/// 把**整行等比缩小**（最短缩到 [minFontSize]），再放不下才用省略号收尾。
/// 也就是说：昵称不长时和以前**一模一样**（原字号、原位置），只有长昵称才会
/// 整行小一点点 —— 换来的是不换行、也不截掉名字。
///
/// 行高按原字号固定预留，所以不管昵称多长，页头高度都不变。
///
/// 回归测试：`test/home_greeting_test.dart`。
class HomeGreetingText extends StatelessWidget {
  /// 用户昵称；空串表示还没登录（这时显示登录引导）。
  final String nickname;

  /// 允许缩到的最小字号。再小就不好看了，改用省略号。
  static const double minFontSize = 16;

  /// 基准字号；不传时用主题的 headlineSmall。
  final double? fontSize;

  const HomeGreetingText({super.key, required this.nickname, this.fontSize});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final base =
        theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800);
    final baseSize = fontSize ?? base?.fontSize ?? 24;
    final isHint = nickname.trim().isEmpty;
    final text = isHint
        ? (theme.platform == TargetPlatform.iOS
            ? context.l10n.flowWelcomeToChiffonMai
            : context.featureText('前往「我的」同步数据'))
        : context.l10n.homeWelcome(nickname);

    return LayoutBuilder(
      builder: (context, constraints) {
        // ⚠️ 量宽度必须用**真正渲染时的样式**（合并环境 DefaultTextStyle，
        // 并带上 textScaler），否则字距和系统字体缩放都会漏算 —— 详见 AGENTS.md §8
        final style = DefaultTextStyle.of(context).style.merge(base);
        final scaler = MediaQuery.textScalerOf(context);

        TextPainter layoutAt(double size) => TextPainter(
              text: TextSpan(text: text, style: style.copyWith(fontSize: size)),
              textDirection: Directionality.of(context),
              textScaler: scaler,
              maxLines: 1,
            )..layout();

        final basePainter = layoutAt(baseSize);
        final available = constraints.maxWidth;
        // 行高按**原字号**预留：昵称长短不影响页头高度
        final lineHeight = basePainter.size.height;

        var size = baseSize;
        if (basePainter.size.width > available) {
          size = (baseSize * available / basePainter.size.width)
              // 引导语是固定文案，不能被省略号截断，放不下时继续缩小。
              .clamp(isHint ? 11.0 : minFontSize, baseSize);
        }

        return SizedBox(
          height: lineHeight,
          child: Align(
            alignment: Alignment.centerLeft,
            // 整行同字号：一个 Text 就够，不用 Text.rich 分段
            child: Text(
              text,
              style: style.copyWith(fontSize: size),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      },
    );
  }
}

/// 首页组件：有状态组件，包含所有页面元素和业务数据
class HomePage extends StatefulWidget {
  final VoidCallback? onFirstFrameRendered;
  final VoidCallback? onEntertainmentTap;
  final Future<void> Function(ButtonItem)? onSystemFeatureTap;
  final ValueListenable<FeatureTask?> activeTask;

  const HomePage(
      {super.key,
      required this.activeTask,
      this.onFirstFrameRendered,
      this.onEntertainmentTap,
      this.onSystemFeatureTap});

  @override
  State<HomePage> createState() => HomePageState();
}

/// 首页状态类：处理页面状态、存储数据、实现布局构建
class HomePageState extends State<HomePage> {
  // 后台初始化状态：独立 ValueNotifier，避免进度文字变化触发整页重建
  final ValueNotifier<({bool initializing, bool completed, String progress})>
      _initStatusNotifier =
      ValueNotifier((initializing: false, completed: false, progress: ''));
  String _hubSearchQuery = '';
  final _featureSearchFieldKey = GlobalKey();
  bool _featureSearchOpen = false;
  bool _sortingFavorites = false;

  /// 「搜索」按钮在非弹层模式下展开的内联搜索框。

  // 用户数据（昵称 / Rating）：实际数据来自 UserProfileNotifier，字段保留便于本地访问
  String _userNickname = "";
  // 0 表示尚未从水鱼/落雪拉取真实数据；UI 层用 _displayBest* 回落为 "-"
  int _best50TotalRA = 0;
  int _best35TotalRA = 0;
  int _best15TotalRA = 0;

  // 缓存的QQ号（实际数据来自 UserProfileNotifier，字段保留便于本地访问）

  FeatureTask? get _activeTask => _isRefreshing
      ? (title: '拉取成绩并更新数据', progress: _refreshProgress)
      : widget.activeTask.value;

  bool get anyBusy => _activeTask != null;

  // 初始化方法，用于从本地存储加载数据
  @override
  void initState() {
    super.initState();
    // 监听用户档案共享状态（昵称 / Rating / QQ 跨页面同步）
    SearchInteractionPreferences.instance
        .addListener(_onSearchInteractionChanged);
    SearchInteractionPreferences.instance.load();
    UserProfileNotifier.instance.addListener(_onUserProfileChanged);
    _onUserProfileChanged();
    _loadUserData();
    _checkDivingFishLoginStatus();
    // 注意：收藏列表的实时同步不再走 addListener，
    // 而是直接在 build 顶层用 ValueListenableBuilder<FavoritesPayload>
    // 包整个 Scaffold，确保 IndexedStack 内任意子页面点星标时首页都能立即重建。
    // 无论冷却状态如何，都先加载别名缓存到内存
    // 防止冷却期间别名丢失（详见：冷却逻辑在_initializeDataInBackground内）
    SongAliasManager.instance.init(refreshFromNetwork: false);
    _initializeDataInBackground();
    // 同步入口的线路 + 统计（与「系统」hub 页共享同一份状态；重复调用幂等）
    SyncRouteNotifier.instance.addListener(_onSyncRouteChanged);
    widget.activeTask.addListener(_onSyncRouteChanged);
    NavigationPreferences.instance.busyHintListenable
        .addListener(_onSyncRouteChanged);
    unawaited(AppModePreferences.instance.load());
    SyncRouteNotifier.instance.ensureLoaded();
    CommunityAvatarStore.instance.addListener(_pushDesktopProfile);
    unawaited(CommunityAvatarStore.instance.activate());
    unawaited(AnnouncementService().refreshUnreadCount());
    unawaited(IssueUnreadService.instance.refresh());

    // 在第一帧渲染完成后触发字体加载
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      widget.onFirstFrameRendered?.call();
      // 桌面小组件上点的功能，从这里打开
      unawaited(HomeWidgetService.listen((action) {
        if (mounted) _openFeatureByTitle(action);
      }));
    });
  }

  /// 桌面小组件上的头像和昵称。
  void _pushDesktopProfile() {
    unawaited(HomeWidgetService.pushProfile(
      nickname: _userNickname.isEmpty ? kUnsetNicknameLabel : _userNickname,
      avatarId: CommunityAvatarStore.instance.value.avatarId,
    ));
  }

  // 从本地存储加载用户数据
  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _userNickname = prefs.getString('userNickname') ?? '';
      // 0 表示尚未拉到真实数据，UI 显示为 "-"
      _best50TotalRA = prefs.getInt('best50TotalRA') ?? 0;
      _best35TotalRA = prefs.getInt('best35TotalRA') ?? 0;
      _best15TotalRA = prefs.getInt('best15TotalRA') ?? 0;
    });
    unawaited(HomeWidgetService.pushRating(
      total: _best50TotalRA,
      b35: _best35TotalRA,
      b15: _best15TotalRA,
    ));
    _pushDesktopProfile();
  }

  // 更新初始化进度
  void _updateProgress(String message) {
    if (!mounted) return;
    final current = _initStatusNotifier.value;
    if (current.progress == message) return;
    _initStatusNotifier.value = (
      initializing: current.initializing,
      completed: current.completed,
      progress: message,
    );
  }

  // 后台初始化数据 - 使用 HomeService
  Future<void> _initializeDataInBackground() async {
    // 曲库缓存是否可用：用于「冷却期内但缓存缺失」的抢占式兜底。
    //
    // 背景（真实故障）：冷却期只看 `lastInitializationTimestamp`，一旦上次
    // 初始化**失败/被跳过**（离线、接口 502、恢复备份后 prefs 被清空……）
    // 而这个时间戳照样被写下，就会连续 7 天跳过自动初始化。结果是
    // `cachedSongs` 长期为空，所有单人猜歌页抽不到曲 → 永久转圈。
    // 所以缓存缺失时必须无视冷却期，立刻补一次拉取。
    final hasSongCache = await MaimaiMusicDataManager().hasValidMusicCache(
      maxAge: const Duration(days: 30),
    );

    if (hasSongCache) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final lastInitMillis =
            prefs.getInt(CacheKeyConstant.lastInitializationTimestamp);
        if (lastInitMillis != null) {
          final lastInit = DateTime.fromMillisecondsSinceEpoch(lastInitMillis);
          final diff = DateTime.now().difference(lastInit);
          if (diff < _InitInterval.initializationCooldown) {
            debugPrint(
                '距上次初始化仅 ${diff.inHours} 小时，跳过自动初始化（冷却时间：${_InitInterval.initializationCooldown.inHours} 小时）');
            // 别名有独立的缓存时效，升级后的首次刷新也不受曲库冷却期限制。
            unawaited(SongAliasManager.instance.init());
            return;
          }
        }
      } catch (e) {
        debugPrint('检查上次初始化时间失败: $e，继续执行初始化');
      }
    } else {
      debugPrint('曲库缓存缺失，无视 7 天冷却期，立即执行数据初始化');
    }

    if (mounted) {
      _initStatusNotifier.value = (
        initializing: true,
        completed: false,
        progress: context.l10n.homeInitWorking,
      );
    }

    final result = await HomeService().initializeDataInBackground(
      onProgress: _updateProgress,
    );

    if (mounted) {
      _initStatusNotifier.value = (
        initializing: false,
        completed: result.success,
        progress: result.success
            ? context.l10n.homeInitFinished(result.durationStr)
            : context.l10n.homeInitFailed(ErrorRecovery.summary(
                result.errorMessage?.toString(), context.l10n.helpReadError)),
      );

      // 冷却时间戳只在「曲库真的拿到了」时才写。
      //
      // 原先无论成功与否都写，于是「首次启动时没网」会让 App 认下这次初始化，
      // 接下来 7 天都不再自动补拉，`cachedSongs` 一直是空的 ——
      // 这正是「所有单人猜歌卡加载页」的成因之一。
      final libraryReady = await MaimaiMusicDataManager().hasValidMusicCache(
        maxAge: const Duration(days: 30),
      );
      if (result.success && libraryReady) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setInt(
            CacheKeyConstant.lastInitializationTimestamp,
            DateTime.now().millisecondsSinceEpoch,
          );
        } catch (e) {
          debugPrint('保存初始化时间戳失败: $e');
        }
      } else if (result.success) {
        debugPrint('曲库仍为空，不记录初始化时间戳（下次进首页会重试）');
      }

      if (!mounted) return;
      // 4秒后隐藏完成提示
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) {
          _initStatusNotifier.value = (
            initializing: false,
            completed: false,
            progress: '',
          );
        }
      });
    }
  }

  // 保存QQ号到本地存储
  Future<void> _saveQQ(String qq) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(CacheKeyConstant.probeDivingFishBindQQ, qq);
  }

  // 使用 ValueNotifier 以便 FeatureCategoryPage 等子页面也能响应登录状态变化
  final ValueNotifier<bool> _loginStateNotifier = ValueNotifier<bool>(false);
  bool get _isDivingFishLoggedIn => _loginStateNotifier.value;

  @override
  void dispose() {
    CommunityAvatarStore.instance.removeListener(_pushDesktopProfile);
    UserProfileNotifier.instance.removeListener(_onUserProfileChanged);
    SearchInteractionPreferences.instance
        .removeListener(_onSearchInteractionChanged);
    SyncRouteNotifier.instance.removeListener(_onSyncRouteChanged);
    widget.activeTask.removeListener(_onSyncRouteChanged);
    NavigationPreferences.instance.busyHintListenable
        .removeListener(_onSyncRouteChanged);
    _initStatusNotifier.dispose();
    _loginStateNotifier.dispose();
    super.dispose();
  }

  /// 线路 / 统计变化时重建首页（收藏区那一行要立刻反映）。
  void _onSyncRouteChanged() {
    if (mounted) setState(() {});
  }

  /// 渲染用的 Rating：值为 0 时回落为 "-"，避免暴露 15049/10670/4379 这类硬编码占位。
  String _displayBest50RA() => _best50TotalRA == 0 ? '-' : '$_best50TotalRA';
  String _displayBest35RA() => _best35TotalRA == 0 ? '-' : '$_best35TotalRA';
  String _displayBest15RA() => _best15TotalRA == 0 ? '-' : '$_best15TotalRA';

  /// 共享用户档案变更回调：把 notifier 中的值同步到本地字段，
  /// 触发 setState 后首页"欢迎回来，xxx" / 仪表盘 Rating 等区域立刻更新。
  void _onUserProfileChanged() {
    if (!mounted) return;
    final p = UserProfileNotifier.instance.value;
    setState(() {
      _userNickname = p.nickname;
      _best50TotalRA = p.best50TotalRA;
      _best35TotalRA = p.best35TotalRA;
      _best15TotalRA = p.best15TotalRA;
    });
    unawaited(HomeWidgetService.pushRating(
      total: _best50TotalRA,
      b35: _best35TotalRA,
      b15: _best15TotalRA,
    ));
    _pushDesktopProfile();
  }

  Future<void> _checkDivingFishLoginStatus() async {
    final hasOAuth = await DivingFishOAuthManager.hasValidOAuthSession();
    final jwt = await SecureCredentialStore.read(
            CacheKeyConstant.probeDivingFishToken) ??
        '';
    // 只更新 ValueNotifier；登录态变化本身就是触发重建的信号，不需要再 setState
    final loggedIn = hasOAuth || jwt.isNotEmpty;
    _loginStateNotifier.value = loggedIn;
    // 同步共享 LoginStateNotifier，让"我的"页等监听者也能感知登录态变化
    LoginStateNotifier.setLoggedIn(loggedIn);
  }

  Future<void> _logoutDivingFish() async {
    // 集中清理：清掉水鱼账号相关的所有成绩 / 缓存（保留歌曲 / 收藏品等静态数据）
    if (!mounted) return;
    // 立即给出视觉反馈：清缓存是逐键移除，可能耗时较久，先弹一个加载框
    // 避免出现"点了半天没反应"的空白等待。
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AppAlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExpressiveLoadingIndicator.contained(size: 48),
            SizedBox(height: 16),
            Text(context.l10n.flowSigningOutOfDivingFish),
          ],
        ),
      ),
    );
    try {
      await UserProfileNotifier.clearShuiyuAccountCache();
    } catch (e, stack) {
      debugPrint('登出水鱼账号失败：$e');
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        await showErrorMessageDialog(
          context,
          title: context.l10n.flowSigningOutOfDivingFish,
          error: e,
          stack: stack,
          stage: '登出水鱼账号',
          source: 'shuiyu',
        );
      }
      return;
    }
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop();
    LoginStateNotifier.setLoggedIn(false);
    _loginStateNotifier.value = false;
    AppToast.show(context.l10n.flowSignedOutOfDivingFish,
        tone: AppToastTone.success);
  }

  List<ButtonCategory> get _buttonCategories =>
      FeatureRegistry.allCategories(_isDivingFishLoggedIn);

  /// 不参与首页搜索和收藏的分类名集合
  static const Set<String> _excludedFromSearch = <String>{};

  /// 参与首页搜索和收藏的分类（已过滤掉 _excludedFromSearch 中的项）
  List<ButtonCategory> get _searchableCategories => _buttonCategories
      .where((c) => !_excludedFromSearch.contains(c.name))
      .toList();

  @override
  Widget build(BuildContext context) {
    // 顶层直接监听共享收藏列表：
    //   IndexedStack 子页面点星标 / 收藏管理页删除收藏 / 其他 Hub 页切换收藏时，
    //   整页 Scaffold 必定重建，"收藏的功能"区域即时刷新。
    //   不依赖 addListener 隐式 setState（IndexedStack 中非可见子页在某些情况下
    //   不会触发自身的 markNeedsBuild 链路）。
    return ValueListenableBuilder<FavoritesPayload>(
      valueListenable: FavoriteFeaturesNotifier.instance,
      builder: (context, payload, _) {
        // 收藏数据完全由 notifier 提供，首页不再自行读一遍 prefs
        return _buildScaffold(context, payload.titles);
      },
    );
  }

  Widget _buildScaffold(BuildContext context, Set<String> favoriteTitles) {
    final brightness = Theme.of(context).brightness;
    final isSimple = AppModeScope.isSimpleOf(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter + 4,
            10,
            AppDesignTokens.gutter + 4,
            24 + MainNavigationInsets.bottomOf(context),
          ),
          children: [
            _buildHomeHeader(context),
            const SizedBox(height: 20),
            // 输入时收起概览和状态小组件，让搜索框升到结果上方、不被键盘挡住。
            // 这里只换这一格的内容：搜索框在列表里的位置不变，否则输入框会被
            // 重建，焦点一丢键盘就收回去了（§22.12）。
            AnimatedSize(
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
              curve: AppDesignTokens.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: _hubSearchQuery.trim().isNotEmpty
                  ? const SizedBox(width: double.infinity)
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildDashboardSummary(context, brightness),
                        if (_refreshText.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          _buildRefreshProgress(context),
                        ],
                        SizedBox(height: isSimple ? 14 : 20),
                        EntranceAnimation(
                          duration: const Duration(milliseconds: 500),
                          baseDelay: const Duration(milliseconds: 120),
                          offset: const Offset(0, 12),
                          child: _buildStatusWidgets(),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: 12),
            // 选了浮层搜索时，输入框只是入口，点开后从这里展开浮层。
            // 右侧范围胶囊常驻可见并支持一键循环切换，且不重建左侧输入框（§22.13）。
            Opacity(
              opacity: _featureSearchOpen ? 0 : 1,
              child: Row(
                children: [
                  Expanded(
                    key: _featureSearchFieldKey,
                    child: QuickSearchBar(
                      padding: EdgeInsets.zero,
                      query: _hubSearchQuery,
                      hintText: context.featureText(
                          SearchInteractionPreferences
                              .instance.homeSearchScope.hint),
                      onTap: SearchInteractionPreferences.instance.usesOverlay
                          ? _openHomeFeatureSearch
                          : null,
                      onChanged: (query) {
                        if (mounted) {
                          setState(() => _hubSearchQuery = query.trim());
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  _buildHomeSearchScopeButton(context),
                ],
              ),
            ),
            if (_hubSearchQuery.trim().isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildHomeFeatureSearchResults(
                  context, _hubSearchQuery, _handleFeatureTap),
            ] else ...[
              const SizedBox(height: 20),
              // 顶层监听保证收藏区跨页面实时刷新。
              _buildFavoriteFeaturesSection(context, favoriteTitles),
              ValueListenableBuilder<
                  ({bool initializing, bool completed, String progress})>(
                valueListenable: _initStatusNotifier,
                builder: (context, status, _) {
                  if (!status.initializing && !status.completed) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: _buildInitializationStatus(context, status),
                  );
                },
              ),
            ],
            _HomeSearchKeyboardSpacer(
                coveredBottom: MainNavigationInsets.bottomOf(context)),
          ],
        ),
      ),
    );
  }

  /// 顶部一行：头像（环色 = Rating 段位）、问候 + 数据源、搜索、主题。
  Widget _buildHomeHeader(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tier = AppColors.ratingTier(_best50TotalRA);
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          padding: const EdgeInsets.all(2.5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            gradient: _best50TotalRA > 0
                ? SweepGradient(colors: [...tier.colors, tier.colors.first])
                : null,
            color: _best50TotalRA > 0 ? null : scheme.outlineVariant,
          ),
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(7),
              color: scheme.surface,
            ),
            // 社区头像：与「我的」页、排行榜里的是同一个
            child: ValueListenableBuilder<AvatarSyncState>(
              valueListenable: CommunityAvatarStore.instance,
              builder: (context, appearance, _) => CommunityAvatar(
                avatarId: appearance.avatarId,
                size: 39,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              HomeGreetingText(nickname: _userNickname, fontSize: 17),
              const SizedBox(height: 3),
              _buildDataSourceChip(context),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _buildAnnouncementHeaderButton(context),
        const SizedBox(width: 8),
        _headerIconButton(
          context,
          tooltip: context.featureText('主题设置'),
          icon: Theme.of(context).brightness == Brightness.dark
              ? Icons.dark_mode_outlined
              : Icons.light_mode_outlined,
          onPressed: _showThemeDialog,
        ),
      ],
    );
  }

  Widget _buildAnnouncementHeaderButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<int>(
      valueListenable: AnnouncementService.unreadCount,
      builder: (context, count, _) => Stack(
        clipBehavior: Clip.none,
        children: [
          _headerIconButton(
            context,
            tooltip: context.l10n.announcementTitle,
            icon: Icons.campaign_outlined,
            onPressed: () {
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.of(context)
                  .push<void>(
                    MaterialPageRoute(
                      builder: (_) => const AnnouncementsPage(),
                    ),
                  )
                  .then((_) {
                if (mounted) {
                  unawaited(AnnouncementService().refreshUnreadCount());
    unawaited(IssueUnreadService.instance.refresh());
                }
              });
            },
          ),
          if (count > 0)
            Positioned(
              top: -4,
              right: -4,
              child: IgnorePointer(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 5, vertical: 1.5),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  decoration: BoxDecoration(
                    color: scheme.error,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    count > 99 ? '99+' : '$count',
                    style: AppTheme.number(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onError,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _headerIconButton(
    BuildContext context, {
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: AppSurfaces.card(context),
        foregroundColor: scheme.onSurface,
        fixedSize: const Size(44, 44),
      ),
      icon: Icon(icon, size: 20),
    );
  }

  /// 点「数据源」即可切换 水鱼 / 落雪 / AWMC NET 账号（使用缓存，不联网）。
  /// 用**短名**：`AWMC NET` 在窄屏上放不下，与排行榜 Tab 的叫法一致。
  Widget _buildDataSourceChip(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ValueListenableBuilder<RefreshDataSource>(
      valueListenable: CurrentDataSourceNotifier.instance,
      builder: (context, source, _) => Semantics(
        button: true,
        label: context.l10n
            .homeSwitchSource(context.featureText(source.shortDisplayName)),
        excludeSemantics: true,
        child: Material(
          color: AppSurfaces.track(context),
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: _showAccountSwitchSheet,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    context.featureText(source.shortDisplayName),
                    style:
                        TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.swap_horiz_rounded,
                      size: 13, color: scheme.onSurfaceVariant),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _openFeatureByTitle(String title) {
    for (final item in _searchableCategories.expand((c) => c.items)) {
      if (item.title == title) {
        _handleFeatureTap(item);
        return;
      }
    }
  }

  String _syncFeatureTitleFor(RefreshDataSource source) => switch (source) {
        RefreshDataSource.shuiyu => '同步成绩到水鱼',
        RefreshDataSource.luoxue => '同步成绩到落雪',
        RefreshDataSource.awmc => '同步成绩到 AWMC NET',
      };

  String _syncActionLabelFor(RefreshDataSource source) => switch (source) {
        RefreshDataSource.shuiyu => context.featureText('同步到水鱼'),
        RefreshDataSource.luoxue => context.featureText('同步到落雪'),
        RefreshDataSource.awmc => context.featureText('同步到 AWMC'),
      };

  Widget _buildStatusWidgets() {
    final busy = anyBusy;
    return ValueListenableBuilder<RefreshDataSource>(
      valueListenable: CurrentDataSourceNotifier.instance,
      builder: (context, source, _) => IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: HomeAutoSyncWidget(
                primaryLabel: _syncActionLabelFor(source),
                busy: busy,
                onPrimaryTap: busy
                    ? null
                    : () => _openFeatureByTitle(_syncFeatureTitleFor(source)),
                onSecondaryTap: () => _openFeatureByTitle('自动同步'),
              ),
            ),
            const SizedBox(width: AppDesignTokens.cardGap),
            Expanded(
              child: HomeServerStatusWidget(
                busy: busy,
                onPrimaryTap: busy ? null : _openRefreshData,
                onSecondaryTap: () => _openFeatureByTitle('服务器状态'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onSearchInteractionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _openHomeFeatureSearch() async {
    if (_featureSearchOpen) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final field = _featureSearchFieldKey.currentContext?.findRenderObject();
    final overlay = navigator.overlay?.context.findRenderObject();
    if (field is! RenderBox || overlay is! RenderBox) return;
    final sourceRect =
        field.localToGlobal(Offset.zero, ancestor: overlay) & field.size;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _featureSearchOpen = true);
    final route = FeatureSearchOverlay.route(
      sourceRect: sourceRect,
      initialQuery: _hubSearchQuery,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      hintText: context.featureText(
          SearchInteractionPreferences.instance.homeSearchScope.hint),
      queryResultsBuilder: (context, query, close) =>
          _buildHomeFeatureSearchResults(context, query, _handleFeatureTap,
              closeOverlay: close),
    );
    String? query;
    try {
      query = await navigator.push(route);
      await route.completed;
    } finally {
      if (mounted) setState(() => _featureSearchOpen = false);
    }
    if (!mounted || query == null) return;
    final keyword = query.trim();
    // 收起时把关键词带回首页显示结果；只存历史的话看起来就是直接退回首页。
    setState(() => _hubSearchQuery = keyword);
    if (keyword.isEmpty) return;
    try {
      await FeatureSearchOverlay.historyStore.remember(keyword);
    } catch (error) {
      debugPrint('保存功能搜索历史失败: $error');
    }
  }

  Widget _buildRefreshProgress(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MarqueeText(
            text: _refreshText,
            style: TextStyle(
              fontSize: 12,
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          SmoothLinearProgressIndicator(
            allowWavy: true,
            value: _refreshProgress,
            minHeight: 5,
            color: scheme.primary,
          ),
        ],
      ),
    );
  }

  /// 主页搜索支持标题/副标题的连续字符匹配：输入完整词组时走普通包含，
  /// 只输入几个关键字时也能按顺序匹配到对应功能。
  bool _matchesHomeFeature(String value, String query) {
    final text = value.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    final keyword = query.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (text.contains(keyword)) return true;

    var cursor = 0;
    for (final rune in keyword.runes) {
      final index = text.indexOf(String.fromCharCode(rune), cursor);
      if (index < 0) return false;
      cursor = index + 1;
    }
    return keyword.isNotEmpty;
  }

  List<_HomeFeatureSearchEntry> _homeFeatureSearchResults(String query) {
    final preferAwmc = query.toLowerCase().contains('awmc');
    final awmcResults = <_HomeFeatureSearchEntry>[];
    final results = <_HomeFeatureSearchEntry>[];
    for (final category in _searchableCategories) {
      for (final item in category.items) {
        if (_matchesHomeFeature(item.title, query) ||
            _matchesHomeFeature(item.subtitle, query) ||
            _matchesHomeFeature(context.featureText(item.title), query) ||
            _matchesHomeFeature(context.featureText(item.subtitle), query)) {
          final matchesAwmcTitle =
              preferAwmc && item.title.toLowerCase().contains('awmc');
          (matchesAwmcTitle ? awmcResults : results)
              .add(_HomeFeatureSearchEntry(category, item));
        }
      }
    }
    return [...awmcResults, ...results];
  }

  String _homeSearchScopeLabel(BuildContext context, HomeSearchScope scope) =>
      switch (scope) {
        HomeSearchScope.feature => context.l10n.searchFeatures,
        HomeSearchScope.song => context.l10n.searchSongs,
        HomeSearchScope.both => context.l10n.searchBoth,
      };

  /// 首页搜索栏右侧范围胶囊：透出当前搜索范围，点击按「功能 → 歌曲 → 功能+歌曲」循环切换。
  Widget _buildHomeSearchScopeButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preferences = SearchInteractionPreferences.instance;
    final scope = preferences.homeSearchScope;
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final height = isIos ? 36.0 : 48.0;
    final icon = switch (scope) {
      HomeSearchScope.feature => Icons.apps_rounded,
      HomeSearchScope.song => Icons.music_note_rounded,
      HomeSearchScope.both => Icons.manage_search_rounded,
    };
    final label = _homeSearchScopeLabel(context, scope);
    final nextScope = HomeSearchScope
        .values[(scope.index + 1) % HomeSearchScope.values.length];
    final radius = BorderRadius.circular(
      isIos ? 9 : AppDesignTokens.radiusMedium,
    );
    final motionDuration = AppDesignTokens.motion(
      context,
      const Duration(milliseconds: 220),
    );
    final reduceMotion = motionDuration == Duration.zero;
    return Tooltip(
      message: context.l10n.homeSearchScope,
      child: PressScale(
        scale: 0.95,
        child: Material(
          color: AppSurfaces.card(context),
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: radius,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: () {
              preferences.setHomeSearchScope(nextScope);
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: height,
                maxHeight: height,
                maxWidth: 112,
              ),
              child: AnimatedSize(
                duration: motionDuration,
                curve: AppDesignTokens.emphasizedCurve,
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: ClipRect(
                      child: AnimatedSwitcher(
                        duration: AppDesignTokens.motion(
                          context,
                          const Duration(milliseconds: 200),
                        ),
                        switchInCurve: Curves.easeOutCubic,
                        switchOutCurve: Curves.easeInCubic,
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                          alignment: Alignment.center,
                          children: [
                            ...previousChildren,
                            if (currentChild != null) currentChild,
                          ],
                        ),
                        transitionBuilder: (child, animation) {
                          if (reduceMotion) return child;
                          final isIncoming =
                              child.key == ValueKey<HomeSearchScope>(scope);
                          final slideTween = Tween<Offset>(
                            begin: isIncoming
                                ? const Offset(0, 0.35)
                                : const Offset(0, -0.35),
                            end: Offset.zero,
                          );
                          return FadeTransition(
                            opacity: animation,
                            child: SlideTransition(
                              position: slideTween.animate(animation),
                              child: child,
                            ),
                          );
                        },
                        child: Row(
                          key: ValueKey<HomeSearchScope>(scope),
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 16, color: scheme.primary),
                            const SizedBox(width: 4),
                            Text(
                              label,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHomeFeatureSearchResults(
      BuildContext context, String query, ValueChanged<ButtonItem> onSelected,
      {VoidCallback? closeOverlay}) {
    return ListenableBuilder(
      listenable: SearchInteractionPreferences.instance,
      builder: (context, _) {
        final scheme = Theme.of(context).colorScheme;
        final scope = SearchInteractionPreferences.instance.homeSearchScope;
        final showFeatures = scope != HomeSearchScope.song;
        final showSongs = scope != HomeSearchScope.feature;
        final results = showFeatures
            ? _homeFeatureSearchResults(query)
            : <_HomeFeatureSearchEntry>[];
        final resultBody = results.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    context.featureText('没有找到匹配的功能'),
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                ),
              )
            : Column(
                children: [
                  for (final entry in results)
                    Builder(
                      builder: (context) {
                        final path =
                            FeatureRegistry.pathFor(entry.category, entry.item)
                                .map(context.featureText)
                                .join(' > ');
                        return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: FeatureRegistry.taskRestrictedFeatures
                                        .contains(entry.item.title) &&
                                    anyBusy
                                ? null
                                : () {
                                    FocusScope.of(context).unfocus();
                                    // 必须先关搜索层再跳转：搜索层是 push 在同一个
                                    // Navigator 上的透明路由，closeOverlay 内部就是
                                    // Navigator.pop，弹的永远是「栈顶」而不是搜索层。
                                    // 若先跳转后关闭，pop 会命中刚 push 的功能页——
                                    // 功能页被弹掉、搜索层却留在栈顶进入 closing 态
                                    // （IgnorePointer 且不再响应点击），表现就是点了
                                    // 结果卡死，只能手势返回才恢复到首页。
                                    closeOverlay?.call();
                                    onSelected(entry.item);
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 11),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: scheme.primary
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(entry.item.icon,
                                        size: 20, color: scheme.primary),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        MarqueeText(
                                          text: context
                                              .featureText(entry.item.title),
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 2),
                                        MarqueeText(
                                          text: context
                                              .featureText(entry.item.subtitle),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                        Text(
                                          path,
                                          softWrap: true,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: scheme.primary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.chevron_right,
                                      color: scheme.onSurfaceVariant),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                ],
              );

        return SingleChildScrollView(
          // 有歌曲结果时不按关键词换 key：歌曲要等搜索返回，输入时保留上一次的结果。
          key: showSongs ? null : ValueKey(query),
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 浮层模式下提供一键切换条，发现搜错范围时不用退回首页重来。
              if (closeOverlay != null) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: AnimatedChoiceBar<HomeSearchScope>(
                    compact: true,
                    values: HomeSearchScope.values,
                    value: scope,
                    label: (item) => _homeSearchScopeLabel(context, item),
                    onChanged: (next) {
                      SearchInteractionPreferences.instance
                          .setHomeSearchScope(next);
                    },
                  ),
                ),
              ],
              if (showFeatures) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                  child: Text(
                    showSongs
                        ? context.l10n.homeFeatureCount(results.length)
                        : query.isEmpty
                            ? context.l10n.homeAllFeatureCount(results.length)
                            : context.l10n.homeResultCount(results.length),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                ),
                resultBody,
              ],
              if (showFeatures && showSongs) const SizedBox(height: 16),
              if (showSongs)
                _HomeSongSearchResults(
                  query: query,
                  onOpen: (songId) {
                    // 和功能结果一样：先关搜索层再跳转。
                    FocusScope.of(context).unfocus();
                    closeOverlay?.call();
                    Navigator.push(
                      this.context,
                      MaterialPageRoute(
                          builder: (_) => SongInfoPage(songId: songId)),
                    );
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  /// 首页 Rating 总览（2026-11 B 方案）。
  ///
  /// 白卡片 + 大号等宽数字 + Rating 段位小标识 + B35/B15 占比条。
  /// 交互与旧版一致：点上半部分（标签 + 总 Rating）打开「拉取成绩并更新数据」，
  /// 点右下角数据源胶囊切换 水鱼 / 落雪 / AWMC NET 账号（使用缓存，不联网）。
  Widget _buildDashboardSummary(BuildContext context, Brightness brightness) {
    final scheme = Theme.of(context).colorScheme;
    final isSimple = AppModeScope.isSimpleOf(context);
    final total = _best50TotalRA;
    final tier = AppColors.ratingTier(total);
    final fraction = total > 0 ? _best35TotalRA / total : 0.7;
    final secondary = scheme.primary.withValues(alpha: 0.5);
    // 字体样式只随页面状态生成，避免动画每一帧重复查询主字体与回落字体。
    final ratingStyle = AppTheme.number(
      fontSize: 68,
      fontWeight: FontWeight.w700,
      height: 0.95,
      letterSpacing: -2,
      color: scheme.onSurface,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 大数字 → 「拉取成绩并更新数据」
          Semantics(
            button: true,
            label: context.l10n.homeTotalRatingAction(_displayBest50RA()),
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: anyBusy ? null : _openRefreshData,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: RepaintBoundary(
                        child: Stack(
                          children: [
                            // 用最终数字占位，计数位数变化时不再牵动整行和首页布局。
                            Opacity(
                              opacity: 0,
                              child: Text(_displayBest50RA(),
                                  maxLines: 1, style: ratingStyle),
                            ),
                            Positioned.fill(
                              child: TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: total.toDouble()),
                                duration: isSimple
                                    ? Duration.zero
                                    : AppDesignTokens.motion(context,
                                        const Duration(milliseconds: 1100)),
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) => FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    total == 0 ? '-' : '${value.round()}',
                                    maxLines: 1,
                                    style: ratingStyle,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (total > 0) ...[
                          _buildRatingTierChip(tier),
                          const SizedBox(height: 4),
                        ],
                        Text('Rating',
                            style: TextStyle(
                                fontSize: 12, color: scheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SplitBar(
            fraction: fraction,
            primary: scheme.primary,
            secondary: secondary,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _summaryMetric(context, 'B35', _displayBest35RA()),
              _summaryMetric(context, 'B15', _displayBest15RA()),
            ],
          ),
        ],
      ),
    );
  }

  /// Rating 段位小标识（彩 / 白金 / 金 …），颜色对应游戏里的 Rating 框。
  Widget _buildRatingTierChip(
      ({String label, List<Color> colors, Color foreground}) tier) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: tier.colors),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        context.featureText(tier.label),
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: tier.foreground,
        ),
      ),
    );
  }

  // 顶部头像 / 姓名框入口已迁移到 MeHubPage；选择结果仍存于 SharedPreferences，
  // 供 Best50 / 拟合等图片导出时由 ExportUserInfoWidget 读取。

  Widget _summaryMetric(BuildContext context, String label, String value) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(label,
            style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
        const SizedBox(width: 4),
        Text(value,
            style: AppTheme.number(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface)),
      ],
    );
  }

  // ignore: unused_element
  Widget _buildAllFeaturesList(BuildContext context) {
    final categories = _searchableCategories;
    return Column(
      children: [
        for (final category in categories)
          _buildCategoryCard(category, context),
      ],
    );
  }

  Widget _buildInitializationStatus(
    BuildContext context,
    ({bool initializing, bool completed, String progress}) status,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final completed = status.completed;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
          color: completed
              ? scheme.secondaryContainer
              : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        if (!completed)
          const ExpressiveLoadingIndicator(size: 18)
        else
          Icon(Icons.check_circle_outline, color: scheme.onSecondaryContainer),
        const SizedBox(width: 10),
        Expanded(
            child: Text(status.progress,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: completed
                        ? scheme.onSecondaryContainer
                        : scheme.onSurfaceVariant,
                    fontSize: 12))),
      ]),
    );
  }

  // 收藏品选择 tab 按钮已迁移到独立的 CollectionPickerSheet StatefulWidget
  //（避免 showModalBottomSheet.builder 多次调用时局部变量 activeTab 被重置的 bug）

  SyncCallbacks get syncCallbacks => SyncCallbacks(
        onSaveQQ: _saveQQ,
        onRefreshAfterSync: ({
          required String qq,
          required void Function(double progress, String text) onProgress,
          required bool participateRankings,
          required bool showNickname,
        }) async {
          await refreshBest50DataWithProgress(
            qq,
            (p, t) {
              debugPrint('[HomePage] 后台刷新 $p%: $t');
              onProgress(0.70 + (p / 100) * 0.30, t);
            },
            participateRankings: participateRankings,
            showNickname: showNickname,
          );
        },
        onLoginStateChanged: () async {
          await _loadUserData();
          await _checkDivingFishLoginStatus();
        },
      );

  // 首页右上角快捷外观弹窗；完整导航与纸屑特效配置留在「系统设置」页。
  void _showThemeDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(context.featureText('主题设置')),
        subtitle: context.l10n.homeThemeDialogSubtitle,
        content: const SingleChildScrollView(child: ThemePreferenceControls()),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SettingsPage()));
            },
            child: Text(context.featureText('更多设置')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(context.featureText('完成')),
          ),
        ],
      ),
    );
  }

  /// 打开「切换账号」底部面板；目标无缓存时引导去刷新对应数据源。
  Future<void> _showAccountSwitchSheet() async {
    if (anyBusy) return;
    await showAccountSwitchSheet(
      context,
      onNeedRefresh: (source) => _openRefreshData(initialSource: source),
    );
  }

  /// 首页刷新：进度条显示在 PLAYER OVERVIEW 摘要下方，避免反复弹出底部提示。
  Future<void> _openRefreshData({RefreshDataSource? initialSource}) async {
    if (anyBusy) return;
    final request = await showRefreshDataDialog(
      context,
      initialSource: initialSource,
    );
    if (request == null || !mounted) return;
    await _runHomeRefresh(request);
  }

  Future<void> _withHomeLoadingDialog(
    String message,
    Future<void> Function() task,
  ) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AppAlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ExpressiveLoadingIndicator.contained(size: 48),
            const SizedBox(height: 16),
            Text(message),
          ],
        ),
      ),
    );
    unawaited(navigator.push(route));
    try {
      await task();
    } finally {
      // 加载框可能已被返回手势关闭，或被更新结果覆盖；只移除自己创建的路由。
      if (route.isActive) navigator.removeRoute(route);
    }
  }

  bool _isRefreshing = false;
  String _refreshText = '';
  double _refreshProgress = 0;

  Future<void> _runHomeRefresh(RefreshDataRequest request) async {
    if (anyBusy) return;
    setState(() {
      _isRefreshing = true;
      _refreshText = context.l10n.flowRefreshingData;
      _refreshProgress = 0;
    });
    HomeRefreshNotifier.setBusy(true);
    try {
      void updateProgress(int p, String t) {
        if (!mounted) return;
        setState(() {
          _refreshText = '$t ($p%)';
          _refreshProgress = (p / 100).clamp(0.0, 1.0);
        });
      }

      await executeRefreshData(
        request,
        onProgress: updateProgress,
        onRankingWarning: (warning) async {
          if (mounted) await presentRefreshError(context, warning);
        },
      );
      if (mounted) {
        ConfettiEffect.show(context);
        AppToast.show(context.l10n.flowDataRefreshed,
            tone: AppToastTone.success);
      }
    } catch (e) {
      if (mounted) await presentRefreshError(context, e, qq: request.qq);
    } finally {
      HomeRefreshNotifier.setBusy(false);
      if (mounted) {
        setState(() {
          _isRefreshing = false;
          _refreshText = '';
          _refreshProgress = 0;
        });
      }
    }
  }

  // 功能按钮点击分发（提取为独立方法，作为回调传给 FeatureCategoryPage）
  Future<void> _handleFeatureTap(ButtonItem item) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (anyBusy &&
        FeatureRegistry.taskRestrictedFeatures.contains(item.title)) {
      return;
    }
    debugPrint("点击了：${item.title}");
    if (item.title == '账号注册引导') {
      await showAccountRegistrationGuide(context);
      return;
    }
    if (item.title == '切换账号') {
      await _showAccountSwitchSheet();
      return;
    }
    if (const {
      '绑定与授权管理',
      '登录 maimai Score Hub',
      '落雪账号授权',
      '绑定 AWMC NET 账号',
      '绑定机台身份',
      '自动同步',
      '打印日志',
      '缓存管理',
      '刷新机台游玩次数',
      FeatureRegistry.cabinetAppearanceTitle,
      '同步成绩到水鱼',
      '同步成绩到落雪',
      '同步成绩到 AWMC NET',
      '同步成绩到多端',
    }.contains(item.title)) {
      await widget.onSystemFeatureTap?.call(item);
      return;
    }
    final extraPage = switch (item.title) {
      '自定义标签' => const CustomTagsPage(),
      '自定义 Best50' => const CustomBest50Page(),
      '理想 Best50' => const IdealBest50Page(),
      '曲绘快闪猜歌' => const GuessChartByFlashCoverPage(),
      '曲绘拼图猜歌' => const GuessChartByTileRevealPage(),
      '像素曲绘猜歌' => const GuessChartByBlurredCoverPage(pixelated: true),
      '谱面片段猜歌' => const GuessChartByChartPeekPage(),
      '吃分推荐' => const GainRecommendPage(),
      '官方赛事与活动' => const AwmcOfficialPage(),
      '跨分类资源搜索' => const AwmcOfficialPage.search(),
      'AWMC 网关状态' => const AwmcStatusPage(),
      '社团与 Festa' => const AwmcCommunityPage(),
      '机台足迹与道具' || 'AWMC 机台查询' => const AwmcCabinetPage(),
      '离线挑战' => const LocalSongQuizPage(),
      '成绩分析' => const ScoreInsightsPage(),
      '收藏品进度' => const CollectionProgressPage(),
      _ => null,
    };
    if (extraPage != null) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => extraPage));
      return;
    }
    // 版本对照按钮点击事件
    if (item.title == '版本对照') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => VersionView()),
      );
    }
    if (item.title == '达成率计算') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => AchievementRateCalculator()),
      );
    }
    if (item.title == '达成率反推') {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => AchievementFullReverseCalculator()),
      );
    }
    if (item.title == 'Best50') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => B50Page()),
      );
    }
    if (item.title == '单曲 Rating 计算') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => SingleRatingCalculator()),
      );
    }
    if (item.title == '基于标签推荐') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => RecommendByTags()),
      );
    }
    if (item.title == '基于目标 Rating 推荐') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => RatingRecommendPage()),
      );
    }
    if (item.title == '基于定数区间推荐') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => DsRangeRecommendPage()),
      );
    }
    if (item.title == '乐曲查询' || item.title == '非国服乐曲查询') {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) =>
                SongSearchPage(extraOnly: item.title == '非国服乐曲查询')),
      );
    }
    if (item.title == '国服更新对照') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const UnionUpdateComparePage()),
      );
    }
    if (item.title == '更新日历') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const UpdateCalendarPage()),
      );
    }
    if (item.title == '拉取成绩并更新数据') {
      await _openRefreshData();
    }
    if (item.title == '刷新 maidata') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppAlertDialog(
          title: Text(context.l10n.flowConfirmRefresh),
          content:
              Text(context.l10n.flowThisClearsAllMaidataCachesAndDownloads),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(context.l10n.featureCancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(context.l10n.flowConfirmRefresh),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) {
        final refreshing = context.l10n.flowRefreshingMaidata;
        try {
          await _withHomeLoadingDialog(refreshing, () async {
            // 清除旧 maidata 缓存并刷新轻量谱面目录（单曲正文改为使用时按需下载）
            await MaidataManager().clearCache();
            await MaimaiMusicDataManager().clearAddedSongsCache();
            await MaidataManager().getCatalog(forceRefresh: true);
          });
          if (!mounted) return;
          AppToast.show(context.l10n.flowMaidataRefreshed,
              tone: AppToastTone.success);
          ConfettiEffect.show(context);
        } catch (e, stack) {
          debugPrint('[HomePage] 刷新 maidata 失败: $e');
          if (!mounted) return;
          await showErrorMessageDialog(
            context,
            title: context.l10n.flowCouldNotRefreshData,
            error: e,
            stack: stack,
            stage: '重新拉取全量谱面',
          );
        }
      }
    }
    if (item.title == '成绩查询') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => UserScoreSearchPage()),
      );
    }
    if (item.title == '成绩提升历史') {
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => const ScoreImprovementHistoryPage()));
      return;
    }
    if (item.title == '最近游玩') {
      Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecentPlayPage()));
      return;
    }
    if (item.title == '拟合 Best50') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => DiffBest50Page()),
      );
    }
    if (item.title == '出勤转盘') {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const AttendanceWheelPage()));
      return;
    }
    if (item.title == '乐曲漂流瓶') {
      Navigator.push(
          context, MaterialPageRoute(builder: (_) => const SongBottlePage()));
      return;
    }
    if (item.title == '随机乐曲') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => RandomChartPage()),
      );
    }
    if (item.title == '无提示猜歌') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GuessChartByInfoPage()),
      );
    }
    if (item.title == '根据部分曲绘猜歌') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GuessChartByCoverPage()),
      );
    }
    if (item.title == '收藏品查询') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => CollectionSearchPage()),
      );
    }
    if (item.title == '副屏搭配预览') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SubMonitorPreviewPage()),
      );
    }
    if (item.title == '主屏开场预览') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const TrackStartPreviewPage()),
      );
    }
    if (item.title == '根据模糊曲绘猜歌') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GuessChartByBlurredCoverPage()),
      );
    }
    if (item.title == '单人猜歌游戏设置') {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => const GuessGameSettingsPage()));
      return;
    }
    if (item.title == '倒放音频猜歌' || item.title == '变速变调猜歌') {
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => GuessChartBySongExcerptPage(
                  mode: item.title == '倒放音频猜歌'
                      ? GuessAudioMode.reverseAudio
                      : GuessAudioMode.pitchAudio)));
      return;
    }
    if (item.title == '根据歌曲片段猜歌') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GuessChartBySongExcerptPage()),
      );
    }
    if (item.title == '根据别名猜歌') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GuessChartByAliaPage()),
      );
    }
    if (item.title == '舞萌开字母') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GuessSongByOpenLettersPage()),
      );
    }
    if (item.title == '多人猜歌游戏') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => MultiplayerLobbyPage()),
      );
    }
    if (item.title == '服务器状态') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => MaimaiServerStatusPage()),
      );
    }
    if (item.title == '个性化 Best50') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PersonalizedBest50Page()),
      );
    }
    if (item.title == 'Rating 历史') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const RatingHistoryPage()),
      );
    }
    if (item.title == '个性化拟合 Best50') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PersonalizedDiffBest50Page()),
      );
    }
    if (item.title == 'KALEIDXSCOPE') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => KaleidXScopeSelectPage()),
      );
    }
    if (item.title == '曲绘识别') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const CoverRecognitionPage()),
      );
    }
    if (item.title == '结算画面识别') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const ScoreOcrPage()),
      );
    }
    if (item.title == '牌子进度') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PaiziProgressPage()),
      );
    }
    if (item.title == '个性化成绩查询') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => PersonalizedScorePage()),
      );
    }
    if (item.title == '随身听') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const PortablePlayerPage()),
      );
    }
    if (item.title == '下次想玩') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const NextPlayQueuePage()),
      );
    }
    if (item.title == '加载语录管理') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const LoadingTipsPage()),
      );
    }
    if (item.title == '谱面风险分析') {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const SlideRiskLibrary()));
      return;
    }
    if (item.title == '自定义谱面播放') {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => PersonalizedChartPlayConfigure()),
      );
    }
    if (item.title == '公告中心') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AnnouncementsPage()),
      );
    }
    if (item.title == '关于 APP') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const AboutAppPage()),
      );
    }
    if (item.title == '支持开发者') {
      if (!FeatureRegistry.allowsExternalSupport) return;
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const SupportDeveloperPage()),
      );
    }
    if (item.title == '问题反馈') {
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const IssuesBoardPage()),
      ).then((_) {
        if (mounted) unawaited(IssueUnreadService.instance.refresh(force: true));
      });
      return;
    }
    if (item.title == '问卷调查') {
      FocusManager.instance.primaryFocus?.unfocus();
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const SurveysHubPage()),
      );
      return;
    }
    if (item.title == '访问官方网站') {
      final uri = Uri.parse(AppLinks.officialSite);
      try {
        if (await ExternalLaunchUtil.open(uri)) {
          return;
        } else {
          launchUrlFallback(
            uri.toString(),
            context,
            message: context.l10n.flowCouldNotOpenABrowserWebsiteLink(
                (AppLinks.officialSite).toString()),
          );
        }
      } catch (e) {
        debugPrint('打开官网失败: $e');
        launchUrlFallback(
          uri.toString(),
          context,
          message: context.l10n.flowCouldNotOpenABrowserWebsiteLink(
              (AppLinks.officialSite).toString()),
        );
      }
    }
    if (item.title == '加入 QQ 群') {
      final uri = Uri.parse(AppLinks.qqGroupJoinUrl);
      // 跳不动时复制的是**群号**：加群链接在浏览器里只是个空壳中转页
      final failMessage = context.l10n
          .flowCouldNotOpenQQGroupIDP0((AppLinks.qqGroupNumber).toString());
      try {
        if (await ExternalLaunchUtil.open(uri)) {
          return;
        } else {
          launchUrlFallback(
            uri.toString(),
            context,
            copyText: AppLinks.qqGroupNumber,
            message: failMessage,
          );
        }
      } catch (e) {
        debugPrint('跳转 QQ 群失败: $e');
        launchUrlFallback(
          uri.toString(),
          context,
          copyText: AppLinks.qqGroupNumber,
          message: failMessage,
        );
      }
    }
    if (item.title == '登录水鱼') {
      await SyncScoreDialogs.showDivingFishLoginDialog(context, syncCallbacks);
    }
    if (item.title == '登出水鱼账号') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppAlertDialog(
          title: Text(context.l10n.flowConfirmSignOut),
          content: Text(context.l10n.flowSigningOutClearsSavedLoginDetailsAnd),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(context.l10n.featureCancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                  backgroundColor:
                      AppColors.errorRed(Theme.of(context).brightness)),
              child: Text(context.l10n.flowSignOut,
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      );
      if (ok == true) {
        await _logoutDivingFish();
      }
    }
    if (item.title == '段位表') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => RankListPage()),
      );
    }
    if (item.title == 'Rating 排行榜') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => RatingRankListPage()),
      );
    }
    if (item.title == '拟合总Rating排行榜') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const FittedRatingRankingListPage(),
        ),
      );
    }
    if (item.title == '特殊排行榜') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => SpecialRankingListPage()),
      );
    }
    if (item.title == '平均达成率排行榜') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => const AvgScoreRankingListPage(
              initialMetric: AvgMetric.achievement),
        ),
      );
    }
    if (item.title == '平均DX分数达成率排行榜') {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) =>
              const AvgScoreRankingListPage(initialMetric: AvgMetric.dx),
        ),
      );
    }
    if (item.title == '检查更新') {
      final updateManager = LZYCheckUpdateManager();
      if (LZYCheckUpdateManager.usesAppStore) {
        await updateManager.showUpdateDialog(context, force: true);
        return;
      }
      try {
        await updateManager.showUpdateDialog(context, force: true);
      } catch (e, stack) {
        if (!mounted) return;
        await showErrorMessageDialog(
          context,
          title: context.featureText('检查更新失败'),
          error: e,
          stack: stack,
          stage: '检查应用更新',
        );
      }
    }
    if (item.title == '定数分布') {
      Navigator.push(
        context,
        MaterialPageRoute(
            builder: (context) => const DifficultyDistributionPage()),
      );
    }
    if (item.title == '系统设置') {
      _showThemeDialog();
    }
    if (item.title == '收藏夹') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const FavoriteFolderPage()),
      );
    }
    if (item.title == '每日推荐') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const DailyRecommendPage()),
      );
    }
    if (item.title == '好友对比') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const FriendComparePage()),
      );
    }
    if (item.title == '全国音游地图') {
      final uri = Uri.parse('https://map.bemanicn.com/');
      try {
        if (await ExternalLaunchUtil.open(uri)) {
          return;
        } else {
          launchUrlFallback(uri.toString(), context);
        }
      } catch (e) {
        debugPrint('打开全国音游地图失败: $e');
        launchUrlFallback(uri.toString(), context);
      }
    }
    if (item.title == '全球音游街机地图') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => GlobalArcadeMapPage()),
      );
    }
    if (item.title == '最近评论') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const RecentCommentsPage()),
      );
    }
    if (item.title == '最近评分') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const RecentRatingsPage()),
      );
    }
    if (item.title == '数据备份') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const DataBackupPage()),
      );
    }
    if (item.title == '查看友情链接') {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const FriendLinksPage()),
      );
    }
  }

  // 构建收藏的功能区域（首页直接显示已收藏功能的入口按钮）
  // [titles] 来自 FavoriteFeaturesNotifier 的实时值，
  // 这样其他页面切换星标后，本区域无需依赖本地缓存即可立即刷新。
  Widget _buildFavoriteFeaturesSection(
      BuildContext context, Set<String> titles) {
    final available = {
      for (final item in _searchableCategories.expand((c) => c.items))
        item.title: item,
    };
    final items = [
      for (final title in titles)
        if (available.containsKey(title)) available[title]!,
    ];

    final scheme = Theme.of(context).colorScheme;
    final task = _activeTask;
    final busyReason = task != null &&
            NavigationPreferences.instance.busyHintEnabled &&
            items.any((item) =>
                item.title != task.title &&
                FeatureRegistry.taskRestrictedFeatures.contains(item.title))
        ? context.l10n.hubBusyTask(context.featureText(task.title))
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(context.featureText('常用'),
                      style:
                          TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                ),
              ),
              if (items.isEmpty)
                TextButton(
                  onPressed: _openFavoriteManager,
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(44, 40),
                  ),
                  child: Text(context.l10n.customTagManage,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                )
              else ...[
                if (_sortingFavorites)
                  TextButton(
                    onPressed: _openFavoriteManager,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      minimumSize: const Size(44, 40),
                    ),
                    child: Text(context.l10n.customTagManage,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                _buildFavoriteSortButton(context),
              ],
            ],
          ),
        ),
        AnimatedReveal(
          visible: _sortingFavorites,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Text(context.featureText('拖动图标调整顺序；点叉号或拖到删除区域可移除收藏'),
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
          ),
        ),
        AnimatedReveal(
          visible: !_sortingFavorites && busyReason != null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
            child: Semantics(
              liveRegion: true,
              child: Text(busyReason ?? '',
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant)),
            ),
          ),
        ),
        if (items.isEmpty)
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            onTap: _openFavoriteManager,
            child: Text(
              context.l10n.favoriteManagerEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          )
        else
          // 正常态和编辑态共用一棵树：切换时图标不重新入场。
          ValueListenableBuilder<UpdateAvailability?>(
            valueListenable: UpdateNotifier.available,
            builder: (context, update, _) =>
                ValueListenableBuilder<IssueUnreadSnapshot>(
              valueListenable: IssueUnreadService.instance.notifier,
              builder: (context, unreadSnapshot, _) => ListenableBuilder(
                listenable: AccountAuthorizationStatus.changes,
                builder: (context, _) => FavoriteEditGrid(
                  editing: _sortingFavorites,
                  items: [
                    for (final item in items)
                      () {
                        final isUpdate =
                            UpdateNotifier.isUpdateEntry(item.title);
                        final effective =
                            isUpdate && update != null ? update : null;
                        final presentation =
                            AccountAuthorizationStatus.present(context, item);
                        final loading = task?.title == item.title;
                        final blocked = task != null &&
                            !loading &&
                            FeatureRegistry.taskRestrictedFeatures
                                .contains(item.title);
                        final badgeCount = item.title == '问题反馈'
                            ? unreadSnapshot.unreadCount
                            : 0;
                        return FavoriteEditItem(
                          title: item.title,
                          displayTitle: isUpdate
                              ? UpdateNotifier.titleFor(effective)
                              : presentation.title,
                          icon: isUpdate
                              ? Icons.arrow_upward_rounded
                              : presentation.icon,
                          titleColor: effective == null
                              ? null
                              : UpdateAvailableIcon.green,
                          loading: loading,
                          progress: loading ? task?.progress : null,
                          blocked: blocked,
                          blockedReason: blocked ? busyReason : null,
                          badgeCount: badgeCount,
                          onTap: loading || blocked
                              ? null
                              : () => _handleFeatureTap(item),
                        );
                      }(),
                  ],
                  onReorder: FavoriteFeaturesNotifier.reorder,
                  onRemove: FavoriteFeaturesNotifier.remove,
                ),
              ),
            ),
          ),
      ],
    );
  }

  void _openFavoriteManager() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const FavoriteManagerPage(),
      ),
    );
  }

  Widget _buildFavoriteSortButton(BuildContext context) {
    return Semantics(
      button: true,
      selected: _sortingFavorites,
      label: _sortingFavorites
          ? context.featureText('完成收藏功能编辑')
          : context.featureText('编辑收藏功能'),
      excludeSemantics: true,
      child: TextButton(
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(() => _sortingFavorites = !_sortingFavorites);
        },
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(44, 40),
        ),
        child: Text(
            _sortingFavorites
                ? context.featureText('完成')
                : context.featureText('编辑'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ),
    );
  }

  // 构建大类导航卡片按钮
  Widget _buildCategoryCard(
    ButtonCategory category,
    BuildContext context, {
    int? overrideCount,
    VoidCallback? onTap,
  }) {
    final screenWidth = phoneLayoutWidth(context);
    final screenHeight = MediaQuery.of(context).size.height;
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(bottom: screenHeight * 0.012),
      child: SizedBox(
        height: screenHeight * 0.09,
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: scheme.surface.withValues(alpha: 0.85),
            side: BorderSide(
              color: scheme.outlineVariant,
              width: AppConstants.borderWidth,
            ),
            padding: EdgeInsets.symmetric(
              horizontal: screenWidth * 0.04,
              vertical: screenHeight * 0.01,
            ),
            shape: RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.circular(AppConstants.borderRadiusLarge),
            ),
            elevation: 0,
          ),
          onPressed: onTap ??
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (ctx) => FeatureCategoryPage(
                      category: category,
                      onFeatureTap: _handleFeatureTap,
                      loginStateNotifier: _loginStateNotifier,
                    ),
                  ),
                ).then((_) {
                  _checkDivingFishLoginStatus();
                });
              },
          child: Row(
            children: [
              // 左侧：分类图标（主题色圆形背景）
              Container(
                width: screenWidth * 0.11,
                height: screenWidth * 0.11,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  category.icon ??
                      (category.items.isNotEmpty
                          ? category.items.first.icon
                          : Icons.folder),
                  color: scheme.primary,
                  size: screenWidth * 0.06,
                ),
              ),
              SizedBox(width: screenWidth * 0.04),
              // 中间：分类名称 + 功能数量
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.featureText(category.name),
                      style: TextStyle(
                        color: scheme.onSurface,
                        fontSize: screenWidth * 0.042,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      context.l10n.hubFeaturesCount(
                          overrideCount ?? category.items.length),
                      style: TextStyle(
                        color: scheme.onSurface.withValues(alpha: 0.6),
                        fontSize: screenWidth * 0.03,
                      ),
                    ),
                  ],
                ),
              ),
              // 右侧：箭头
              Icon(
                Icons.chevron_right,
                color: scheme.onSurface.withValues(alpha: 0.5),
                size: screenWidth * 0.06,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 首页搜索的歌曲结果：输入停顿后才搜索，旧请求不会覆盖新结果。
class _HomeSongSearchResults extends StatefulWidget {
  final String query;
  final ValueChanged<String> onOpen;

  const _HomeSongSearchResults({required this.query, required this.onOpen});

  @override
  State<_HomeSongSearchResults> createState() => _HomeSongSearchResultsState();
}

class _HomeSongSearchResultsState extends State<_HomeSongSearchResults> {
  /// 结果最多显示这么多首，完整结果和筛选在「乐曲查询」。
  static const int _maxShown = 50;

  Timer? _debounce;
  int _generation = 0;
  List<Song>? _songs;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(_HomeSongSearchResults oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.query != widget.query) _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), _search);
  }

  Future<void> _search() async {
    final generation = ++_generation;
    final query = widget.query.trim();
    if (query.isEmpty) {
      setState(() {
        _songs = const [];
        _failed = false;
      });
      return;
    }
    try {
      final songs = await SongSearchService.searchSongs(query);
      if (!mounted || generation != _generation) return;
      setState(() {
        _songs = songs;
        _failed = false;
      });
    } catch (error) {
      debugPrint('首页歌曲搜索失败: $error');
      if (!mounted || generation != _generation) return;
      setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final songs = _songs;
    Widget message(String text) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Text(text, style: TextStyle(color: scheme.onSurfaceVariant)),
          ),
        );
    final Widget body;
    if (_failed) {
      body = message(context.l10n.flowSongSearchFailedTheLibraryMayNot);
    } else if (songs == null) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: ExpressiveLoadingIndicator.contained(size: 48)),
      );
    } else if (songs.isEmpty) {
      body = message(widget.query.trim().isEmpty
          ? context.featureText('输入关键词搜索歌曲')
          : context.featureText('没有找到匹配的歌曲'));
    } else {
      final shown = songs.take(_maxShown).toList();
      body = AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < shown.length; i++)
              InkWell(
                onTap: () => widget.onOpen(shown[i].id),
                child: Container(
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : Border(
                            top: BorderSide(
                                color: AppSurfaces.hairline(context))),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                        child: SizedBox(
                          width: 40,
                          height: 40,
                          child: CoverUtil.buildCoverWidgetWithContext(
                              context, shown[i].id, 40),
                        ),
                      ),
                      const SizedBox(width: 12),
                      SongTypeBadge(songId: shown[i].id, type: shown[i].type),
                      const SizedBox(width: 6),
                      Expanded(
                        child: MarqueeText(
                          text: shown[i].basicInfo.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
          child: Text(
            songs == null
                ? context.featureText('歌曲')
                : songs.length > _maxShown
                    ? context.l10n.homeSongCountLimited(songs.length, _maxShown)
                    : context.l10n.homeSongCount(songs.length),
            style: Theme.of(context)
                .textTheme
                .labelLarge
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ),
        body,
      ],
    );
  }
}

/// 列表末尾的留白：开启避让后把可滚动范围抬到输入法上方，背景和列表位置都不变。
///
/// 单独成组件，键盘动画的每一帧只重建这一格，不重建整个首页。
class _HomeSearchKeyboardSpacer extends StatelessWidget {
  /// 列表底部内边距里已经留出的高度。
  final double coveredBottom;

  const _HomeSearchKeyboardSpacer({required this.coveredBottom});

  @override
  Widget build(BuildContext context) {
    if (!SearchInteractionPreferences.instance.avoidKeyboard) {
      return const SizedBox.shrink();
    }
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return SizedBox(height: inset > coveredBottom ? inset - coveredBottom : 0);
  }
}
