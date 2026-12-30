import 'package:flutter/cupertino.dart' as ios;
import '../../l10n/FeatureLocalizations.dart';
import '../../l10n/LocalizationsExtension.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../entity/Home/FeatureModels.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppModePreferences.dart';
import '../../utils/NavigationPreferences.dart';
import '../../utils/SideColumnInsets.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart' show PressScale;
import '../../widgets/LiquidGlassNavigationBar.dart';
import '../../widgets/ExpandingPillNavigationBar.dart';
import '../../widgets/MainNavigationViewport.dart';
import '../../widgets/MainNavigationInsets.dart';
import '../../widgets/ThemeAwareBackground.dart';
import '../Home/HomePage.dart';
import '../Hub/ScoreHubPage.dart';
import '../Hub/LibraryHubPage.dart';
import '../Hub/PlayZoneHubPage.dart';
import '../Hub/SystemHubPage.dart';
import '../Portable/PortablePlayerPage.dart';

class AppShell extends StatefulWidget {
  final VoidCallback? onFirstFrameRendered;

  const AppShell({super.key, this.onFirstFrameRendered});

  /// 打开随身听曲库页（悬浮球的「播放列表」按钮用）。
  ///
  /// 只做一件事：push 曲库页。**没有**用来控制悬浮球显隐 ——
  /// 球本体挂在 `main.dart` 的 `MaterialApp.builder` 上（在所有路由之上；
  /// 放 AppShell 的 body 里会被 push 出来的功能页整个盖住，表现就是
  /// 「进了功能页只听到声音、看不到球」），显隐由 `PortablePlayerScope`
  /// 加上球自己判断。
  static Future<void> openPortablePlayerPage(BuildContext context) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PortablePlayerPage()),
    );
  }

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;
  late final List<Widget> _pages;
  final _activeFeatureTask = ValueNotifier<FeatureTask?>(null);
  final GlobalKey<HomePageState> _homePageKey = GlobalKey<HomePageState>();
  final GlobalKey<SystemHubPageState> _systemPageKey =
      GlobalKey<SystemHubPageState>();
  final GlobalKey<PlayZoneHubPageState> _playZoneKey =
      GlobalKey<PlayZoneHubPageState>();
  final GlobalKey<MainNavigationViewportState> _viewportKey =
      GlobalKey<MainNavigationViewportState>();
  bool _firstFrameNotified = false;
  bool _lastAppleBar = false;
  double _horizontalDragDistance = 0;
  Timer? _unmountedSwitchTimer;
  int? _pendingUnmountedIndex;
  final ValueNotifier<int> _visualNavIndex = ValueNotifier<int>(0);
  int? _pendingPlayZoneSection;
  DateTime? _lastBackAt;
  late final Listenable _navBarListenable = Listenable.merge([
    NavigationPreferences.instance.barStyleListenable,
    NavigationPreferences.instance.transitionEnabledListenable,
    _visualNavIndex,
  ]);

  // 仅对尚未完成首次挂载的页面保留极短合并窗口，避免极速连点扫过中间页时白白初始化磁盘/状态。
  static const Duration _unmountedCoalesceDuration = Duration(milliseconds: 48);

  // ===== 5 个主分类标签（2026-11：出勤 + 休闲 合并为「游玩」） =====
  // 下标顺序即页面顺序：首页 0 / 曲库 1 / 成绩 2 / 游玩 3 / 我的 4。
  static const int _playZoneIndex = 3;

  static const List<_NavTab> _tabs = [
    _NavTab(
      label: '首页',
      icon: Icons.home_outlined,
      activeIcon: Icons.home_rounded,
    ),
    _NavTab(
      label: '曲库',
      icon: Icons.library_music_outlined,
      activeIcon: Icons.library_music_rounded,
    ),
    _NavTab(
      label: '成绩',
      icon: Icons.analytics_outlined,
      activeIcon: Icons.analytics_rounded,
    ),
    _NavTab(
      label: '游玩',
      icon: Icons.sports_esports_outlined,
      activeIcon: Icons.sports_esports_rounded,
    ),
    _NavTab(
      label: '我的',
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
    ),
  ];

  // ===== 底部导航尺寸 =====
  // 药丸 indicator 与图标槽共用 pillH/iconTop，图标天生在药丸内垂直居中，
  // 不再依赖 Column 在整栏里的居中位置（那样药丸和图标会有几像素错位）。
  static const double barH = 72; // 导航栏总高
  static const double pillW = 56; // 药丸宽
  static const double pillH = 30; // 药丸高（也是图标槽高）
  static const double iconTop = 11; // 药丸/图标槽的顶部偏移
  static const double labelGap = 4; // 图标与文字间距
  static const double navigationBottomGap = 14;
  static const double contentBottomGap = 8;

  @override
  void initState() {
    super.initState();
    final nav = NavigationPreferences.instance;
    nav.swipeEnabledListenable.addListener(_onNavigationPreferencesChanged);
    nav.transitionEnabledListenable.addListener(_onNavigationPreferencesChanged);
    nav.barStyleListenable.addListener(_onBarStyleChanged);
    AppModePreferences.instance.addListener(_onAppModeChanged);
    unawaited(nav.load());
    unawaited(AppModePreferences.instance.load());
    _pages = [
      HomePage(
        key: _homePageKey,
        activeTask: _activeFeatureTask,
        onEntertainmentTap: () {
          if (_playZoneKey.currentState != null) {
            _pendingPlayZoneSection = null;
            _selectIndex(_playZoneIndex);
            _playZoneKey.currentState?.showSection(1);
          } else {
            _pendingPlayZoneSection = 1;
            _selectIndex(_playZoneIndex);
          }
        },
        onSystemFeatureTap: (item) async {
          if (_systemPageKey.currentState == null) {
            final mountedCompleter = Completer<void>();
            _viewportKey.currentState?.ensureMounted(4);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mountedCompleter.isCompleted) {
                mountedCompleter.complete();
              }
            });
            await mountedCompleter.future;
          }
          if (!mounted) return;
          await _systemPageKey.currentState?.openFeature(item);
        },
      ),
      const LibraryHubPage(),
      const ScoreHubPage(),
      PlayZoneHubPage(key: _playZoneKey),
      SystemHubPage(
        key: _systemPageKey,
        activeTask: _activeFeatureTask,
      ),
    ];
    // 仅在首帧渲染完成后触发一次回调，避免每次 build 都重新调度
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _firstFrameNotified) return;
      _firstFrameNotified = true;
      widget.onFirstFrameRendered?.call();
    });
  }

  @override
  void dispose() {
    _unmountedSwitchTimer?.cancel();
    _visualNavIndex.dispose();
    _activeFeatureTask.dispose();
    final nav = NavigationPreferences.instance;
    nav.swipeEnabledListenable.removeListener(_onNavigationPreferencesChanged);
    nav.transitionEnabledListenable
        .removeListener(_onNavigationPreferencesChanged);
    nav.barStyleListenable.removeListener(_onBarStyleChanged);
    AppModePreferences.instance.removeListener(_onAppModeChanged);
    SideColumnFrame.rail.value = null;
    super.dispose();
  }

  void _onNavigationPreferencesChanged() {
    if (mounted) setState(() {});
  }

  void _onBarStyleChanged() {
    if (!mounted || Theme.of(context).platform != TargetPlatform.iOS) return;
    final nextAppleBar =
        NavigationPreferences.instance.barStyle == NavigationBarStyle.standard;
    if (nextAppleBar != _lastAppleBar) {
      setState(() {});
    }
  }

  void _onAppModeChanged() {
    if (mounted) setState(() {});
  }

  void _selectIndex(int index) {
    _lastBackAt = null;
    // 离开当前 Hub 时清理输入框焦点，避免返回首页后输入法重新拉起。
    FocusManager.instance.primaryFocus?.unfocus();
    final next = index.clamp(0, _tabs.length - 1);
    // 第 0 帧立即更新导航栏选中态（仅重建导航栏自身，不触发整棵 AppShell 重建）。
    _visualNavIndex.value = next;
    _unmountedSwitchTimer?.cancel();

    if (next == _index) {
      _pendingUnmountedIndex = null;
      return;
    }

    final alreadyMounted = _viewportKey.currentState?.isMounted(next) ?? false;
    if (alreadyMounted) {
      _commitIndex(next);
      return;
    }

    _pendingUnmountedIndex = next;
    _unmountedSwitchTimer = Timer(_unmountedCoalesceDuration, () {
      if (!mounted || _pendingUnmountedIndex == null) return;
      _commitIndex(_pendingUnmountedIndex!);
    });
  }

  void _commitIndex(int target) {
    _unmountedSwitchTimer?.cancel();
    _pendingUnmountedIndex = null;
    if (target != _index) {
      setState(() => _index = target);
    }
    _visualNavIndex.value = _index;
    final pendingSection = _pendingPlayZoneSection;
    if (target == _playZoneIndex && pendingSection != null) {
      _pendingPlayZoneSection = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _playZoneKey.currentState?.showSection(pendingSection);
      });
    }
  }

  void _onHorizontalDragStart(DragStartDetails _) {
    _horizontalDragDistance = 0;
  }

  void _onHorizontalDragUpdate(DragUpdateDetails details) {
    _horizontalDragDistance += details.primaryDelta ?? details.delta.dx;
  }

  void _onHorizontalDragEnd(DragEndDetails details) {
    if (NavigationPreferences.instance.swipeEnabled &&
        _horizontalDragDistance.abs() >= 48) {
      final nextIndex = (_index + (_horizontalDragDistance < 0 ? 1 : -1))
          .clamp(0, _tabs.length - 1);
      _selectIndex(nextIndex);
    }
    _horizontalDragDistance = 0;
  }

  void _handleRootBack(bool didPop, Object? _) {
    if (didPop) return;
    final now = DateTime.now();
    if (_lastBackAt != null &&
        now.difference(_lastBackAt!) < const Duration(seconds: 2)) {
      _lastBackAt = null;
      AppToast.hide();
      SystemNavigator.pop();
      return;
    }
    _lastBackAt = now;
    AppToast.show(
      context.l10n.flowPressBackAgainToExitApp,
      tone: AppToastTone.info,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSimple = AppModePreferences.instance.isSimple;
    // viewPadding 是窗口当前真实的系统底部 inset：系统导航栏隐藏时为 0，
    // 手势条/三键导航栏出现时则自动变成对应设备的实际高度。
    // 不使用 padding，避免 SafeArea 或键盘状态改变后把系统栏高度算错。
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final systemBottomInset = viewPadding.bottom;
    // 侧边竖栏（iPhone Duo）由 SideColumnFrame 统一让出，这里只决定导航放哪。
    final sideColumn = SideColumnFrame.activeOf(context);
    // Hub 列表的尾部留白由布局参数和系统 inset 共同计算，而不是写死某个
    // 设备的导航栏高度。这样有无系统栏时，最后一个功能按钮到悬浮栏的视觉距离相同。
    // iOS 图标仅用于侧栏，底部三种样式均使用浮层。
    final appleBar = Theme.of(context).platform == TargetPlatform.iOS &&
        NavigationPreferences.instance.barStyle == NavigationBarStyle.standard;
    _lastAppleBar = appleBar;
    final navigationReserve = systemBottomInset +
        contentBottomGap +
        (sideColumn ? 0.0 : barH + navigationBottomGap);
    // 竖排标签栏挂在 SideColumnFrame 的竖栏里（在 Navigator 之外），
    // 进入功能页后仍然保留，点一下就回到对应标签。
    if (sideColumn || SideColumnFrame.rail.value != null) {
      _publishSideRail(sideColumn ? appleBar : null);
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: _handleRootBack,
      child: Scaffold(
        extendBody: true,
      resizeToAvoidBottomInset: false,
      // 随身听悬浮球**不在这里** —— 它挂在 main.dart 的 MaterialApp.builder 上，
      // 这样才盖得住 push 出来的各个功能页（详见那边的注释）。
      body: Stack(
        children: [
          // Stack 的普通子节点会收到宽松约束。自由窗口切换时，
          // 这可能让背景和 Hub 内容拿不到有效尺寸，而下面的悬浮导航因为
          // 是 Positioned 仍然正常显示，最终表现为「只剩导航栏、页面全黑」。
          // 用 Positioned.fill 固定内容层跟随当前窗口尺寸。
          Positioned.fill(
            child: ColoredBox(
              // 先铺主题底色，避免窗口调整或背景图异步加载时露出系统黑底。
              color: scheme.surface,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onHorizontalDragStart:
                    NavigationPreferences.instance.swipeEnabled
                        ? _onHorizontalDragStart
                        : null,
                onHorizontalDragUpdate:
                    NavigationPreferences.instance.swipeEnabled
                        ? _onHorizontalDragUpdate
                        : null,
                onHorizontalDragEnd: NavigationPreferences.instance.swipeEnabled
                    ? _onHorizontalDragEnd
                    : null,
                child: DeferredAppModeScope(
                  child: ThemeAwareBackground(
                    showDecorativeImage: _index == 0,
                    child: MainNavigationInsets(
                      bottom: navigationReserve,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: viewPadding.left,
                          right: viewPadding.right,
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                                maxWidth: AppDesignTokens.maxContentWidth),
                            child: MainNavigationViewport(
                              key: _viewportKey,
                              pages: _pages,
                              index: _index,
                              transitionEnabled: NavigationPreferences
                                      .instance.transitionEnabled &&
                                  !isSimple,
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
          // 导航栏属于页面内容层：它只占自己的圆角浮层，不再挂在
          // Scaffold.bottomNavigationBar，也不会铺满设备底部。
          // 单侧竖栏（iPhone Duo）时改由竖栏里的竖排标签栏导航。
          if (!sideColumn)
            Positioned(
              left: 12 + viewPadding.left,
              right: 12 + viewPadding.right,
              bottom: systemBottomInset + navigationBottomGap,
              // iPad 上导航栏限宽居中，不拉满整屏；安卓保持原样。
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: Theme.of(context).platform == TargetPlatform.iOS
                        ? tabletNavigationWidth
                        : double.infinity,
                  ),
                  child: ListenableBuilder(
                    listenable: _navBarListenable,
                    builder: (context, _) => _buildFloatingNavigation(scheme),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
    );
  }

  /// 下一帧把竖排标签栏交给 SideColumnFrame；[appleBar] 为 null 表示隐藏。
  void _publishSideRail(bool? appleBar) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      SideColumnFrame.rail.value = appleBar == null
          ? null
          : (compact) => _buildSideRail(
                Theme.of(context).colorScheme,
                appleBar: appleBar,
                compact: compact,
              );
    });
  }

  /// iOS 侧边竖栏的 SF 风格图标，与 [_tabs] 一一对应。
  static const List<IconData> _cupertinoTabIcons = [
    ios.CupertinoIcons.house,
    ios.CupertinoIcons.music_note_list,
    ios.CupertinoIcons.chart_bar,
    ios.CupertinoIcons.game_controller,
    ios.CupertinoIcons.person_crop_circle,
  ];
  static const List<IconData> _cupertinoTabActiveIcons = [
    ios.CupertinoIcons.house_fill,
    ios.CupertinoIcons.music_note_list,
    ios.CupertinoIcons.chart_bar_fill,
    ios.CupertinoIcons.game_controller_solid,
    ios.CupertinoIcons.person_crop_circle_fill,
  ];

  // 侧边竖栏胶囊的尺寸。
  static const double tabletNavigationWidth = 520; // iPad 底部导航的最大宽度
  static const double railItemH = 58; // 单个标签高度
  static const double railCompactItemH = 44; // 只显示图标时的高度
  static const double railPadding = 6; // 胶囊内边距
  static const double railIndicatorInset = 4; // 选中底块与胶囊边缘的距离

  /// iPhone Duo 侧边竖栏里的竖排导航。
  ///
  /// 观感与底部悬浮栏一致：白色胶囊 + 柔和投影，选中项由一块圆角底块滑动指示。
  /// 竖栏顶部是相机和状态栏，胶囊放在竖栏中下部，既避开状态栏又在拇指可及范围。
  Widget _buildSideRail(ColorScheme scheme, {required bool appleBar, required bool compact}) {
    final animate = NavigationPreferences.instance.transitionEnabled &&
        !MediaQuery.disableAnimationsOf(context);
    final slideDuration =
        animate ? const Duration(milliseconds: 360) : Duration.zero;
    return ValueListenableBuilder<int>(
      valueListenable: _visualNavIndex,
      builder: (context, visualIndex, _) => TweenAnimationBuilder<double>(
        tween: Tween<double>(end: compact ? 0 : 1),
        duration: slideDuration,
        curve: Curves.easeOutCubic,
        // expanded：1 是图标加文字，0 是纯图标。
        builder: (context, expanded, _) => LayoutBuilder(
          builder: (context, constraints) {
            final railW = constraints.maxWidth;
            final itemH =
                railCompactItemH + (railItemH - railCompactItemH) * expanded;
            final capsuleH = itemH * _tabs.length + railPadding * 2;
            return RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(railW / 2),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.10),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Material(
                  color: AppSurfaces.card(context).withValues(alpha: 0.97),
                  borderRadius: BorderRadius.circular(railW / 2),
                  clipBehavior: Clip.antiAlias,
                  child: SizedBox(
                    width: railW,
                    height: capsuleH,
                    child: Stack(
                      children: [
                        // 滑动的选中底块：只做平移，不触发布局。
                        Positioned(
                          left: railIndicatorInset,
                          right: railIndicatorInset,
                          top: railPadding,
                          height: itemH,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: visualIndex.toDouble()),
                            duration: slideDuration,
                            curve: Curves.easeOutCubic,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(
                                    (railW - railIndicatorInset * 2) / 2),
                              ),
                            ),
                            builder: (context, pos, child) =>
                                Transform.translate(
                              offset: Offset(0, pos * itemH),
                              child: child,
                            ),
                          ),
                        ),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(vertical: railPadding),
                          child: Column(
                            children: [
                              for (int i = 0; i < _tabs.length; i++)
                                _buildSideRailItem(
                                  scheme,
                                  i,
                                  selectedIndex: visualIndex,
                                  appleBar: appleBar,
                                  animate: animate,
                                  itemH: itemH,
                                  expanded: expanded,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildSideRailItem(
    ColorScheme scheme,
    int i, {
    required int selectedIndex,
    required bool appleBar,
    required bool animate,
    required double itemH,
    required double expanded,
  }) {
    final selected = i == selectedIndex;
    final label = context.featureText(_tabs[i].label);
    final icon = appleBar
        ? (selected ? _cupertinoTabActiveIcons[i] : _cupertinoTabIcons[i])
        : (selected ? _tabs[i].activeIcon : _tabs[i].icon);
    final color =
        selected ? scheme.onSecondaryContainer : scheme.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          SideColumnFrame.returnToRoot();
          _selectIndex(i);
        },
        child: PressScale(
          scale: 0.9,
          child: SizedBox(
            height: itemH,
            width: double.infinity,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedSwitcher(
                  duration: animate
                      ? const Duration(milliseconds: 180)
                      : Duration.zero,
                  transitionBuilder: (child, animation) =>
                      FadeTransition(opacity: animation, child: child),
                  child: Icon(
                    icon,
                    key: ValueKey(selected),
                    size: 22,
                    color: color,
                  ),
                ),
                ClipRect(
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: expanded,
                    child: Opacity(
                      opacity: expanded,
                      child: ExcludeSemantics(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(6, 3, 6, 0),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          letterSpacing: 0,
                          color: selected ? scheme.onSurface : color,
                        ),
                      ),
                    ),
                  ),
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
  }

  Widget _buildFloatingNavigation(ColorScheme scheme) {
    final navigation = NavigationPreferences.instance;
    final visualIndex = _visualNavIndex.value;
    final destinations = [
      for (final tab in _tabs)
        LiquidGlassDestination(
          label: context.featureText(tab.label),
          icon: tab.icon,
          selectedIcon: tab.activeIcon,
        ),
    ];
    if (navigation.barStyle == NavigationBarStyle.expandingPill) {
      return ExpandingPillNavigationBar(
        height: barH,
        selectedIndex: visualIndex,
        onSelected: _selectIndex,
        animationEnabled: navigation.transitionEnabled,
        destinations: destinations,
      );
    }
    if (NavigationPreferences.instance.liquidGlassEnabled) {
      return LiquidGlassNavigationBar(
        height: barH,
        selectedIndex: visualIndex,
        onSelected: _selectIndex,
        animationEnabled: NavigationPreferences.instance.transitionEnabled,
        destinations: destinations,
      );
    }
    // 「经典悬浮」样式（B 方案）：白色浮条 + 柔和投影 + 常驻文字标签。
    final pillDuration = navigation.transitionEnabled &&
            !MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 360)
        : Duration.zero;
    return RepaintBoundary(
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withValues(alpha: 0.10),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: AppSurfaces.card(context).withValues(alpha: 0.97),
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            height: barH,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double tabW = constraints.maxWidth / _tabs.length;
                return RepaintBoundary(
                  child: Stack(
                    children: [
                      // 滑动的药丸 indicator：只走 GPU 平移合成层，避免每帧触发 Stack 布局。
                      Positioned(
                        left: (tabW - pillW) / 2,
                        top: iconTop,
                        width: pillW,
                        height: pillH,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: visualIndex.toDouble()),
                          duration: pillDuration,
                          curve: Curves.easeOutCubic,
                          child: RepaintBoundary(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.secondaryContainer,
                                borderRadius:
                                    BorderRadius.circular(pillH / 2),
                              ),
                            ),
                          ),
                          builder: (context, pos, child) => Transform.translate(
                            offset: Offset(pos * tabW, 0),
                            child: child,
                          ),
                        ),
                      ),
                      // 标签行：图标 + 文字，点击切换 _index
                      Row(
                        children: [
                          for (int i = 0; i < _tabs.length; i++)
                            Expanded(
                              child: Builder(
                                builder: (context) {
                                  final selected = i == visualIndex;
                                  final label =
                                      context.featureText(_tabs[i].label);
                                  return Semantics(
                                    button: true,
                                    selected: selected,
                                    label: label,
                                    child: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () => _selectIndex(i),
                                      child: ExcludeSemantics(
                                        child: Padding(
                                          // 图标槽与药丸同高同顶，保证图标在药丸内垂直居中
                                          padding: const EdgeInsets.only(
                                              top: iconTop),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              SizedBox(
                                                height: pillH,
                                                child: Center(
                                                  child: AnimatedSwitcher(
                                                    duration: navigation
                                                            .transitionEnabled
                                                        ? const Duration(
                                                            milliseconds: 180)
                                                        : Duration.zero,
                                                    switchInCurve:
                                                        Curves.easeOut,
                                                    switchOutCurve:
                                                        Curves.easeIn,
                                                    transitionBuilder:
                                                        (child, animation) =>
                                                            FadeTransition(
                                                      opacity: animation,
                                                      child: child,
                                                    ),
                                                    child: Icon(
                                                      selected
                                                          ? _tabs[i].activeIcon
                                                          : _tabs[i].icon,
                                                      key: ValueKey(selected),
                                                      size: 22,
                                                      color: selected
                                                          ? scheme
                                                              .onSecondaryContainer
                                                          : scheme
                                                              .onSurfaceVariant,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(height: labelGap),
                                              SizedBox(
                                                width: tabW,
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child: Text(
                                                    label,
                                                    maxLines: 1,
                                                    softWrap: false,
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: selected
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      letterSpacing: 0,
                                                      color: selected
                                                          ? scheme.onSurface
                                                          : scheme
                                                              .onSurfaceVariant,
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
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab {
  final String label;
  final IconData icon;
  final IconData activeIcon;

  const _NavTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });
}
