import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'AppDesignTokens.dart';
import 'AppTheme.dart';
import 'SideRailActions.dart';
import '../widgets/AppUi.dart' show PressScale;

/// 侧边状态栏竖栏（iPhone Duo）的安全区判断。
///
/// Duo 的外屏和内屏都把状态栏图标放在一侧竖栏的顶部，竖栏下方是空的，
/// 此时左右安全区只有一侧不为 0。主导航据此把底部标签栏改为竖排放进这条竖栏。
///
/// iPhone 横屏的刘海安全区左右对称，安卓不走这里，两者都保持底部导航栏。
class SideColumnInsets {
  const SideColumnInsets._();

  /// 当前安全区是否是单侧竖栏。
  static bool isSideColumn(EdgeInsets padding) =>
      defaultTargetPlatform == TargetPlatform.iOS &&
      ((padding.left > 0) != (padding.right > 0));
}

/// 包在 Navigator 外层：单侧竖栏时把所有页面（包括 push 出来的功能页）
/// 整体让出竖栏，竖栏下方留给主导航的竖排标签栏（由 [rail] 提供）。
///
/// 结构在竖栏出现 / 消失（合上 / 展开）时保持不变，避免 Navigator 被重新挂载。
class SideColumnFrame extends StatelessWidget {
  const SideColumnFrame({super.key, required this.child});

  final Widget child;

  /// 竖栏里的主导航，没有时为 null。compact 为 true 时缩成纯图标，
  /// 给当前功能页的操作（[SideRailActions]）腾位置。
  static final ValueNotifier<Widget Function(bool compact)?> rail =
      ValueNotifier<Widget Function(bool compact)?>(null);

  /// 回到主导航所在的页面。遇到需要二次确认的页面就停下，交给它自己处理。
  static void returnToRoot() {
    final navigator = observer.navigator;
    if (navigator == null || observer._pageDepth <= 1) return;
    Route<dynamic>? stopped;
    navigator.popUntil((route) {
      if (route.isFirst) return true;
      if (route.popDisposition == RoutePopDisposition.doNotPop) {
        stopped = route;
        return true;
      }
      return false;
    });
    if (stopped != null) navigator.maybePop();
  }

  /// 需要挂到 MaterialApp.navigatorObservers 上：竖栏在 Navigator 之外，
  /// 靠它得知功能页的进出和弹窗遮罩。
  static final SideColumnObserver observer = SideColumnObserver._();

  /// 当前是否使用侧边竖栏（iPhone Duo）。页面拿到的 MediaQuery 已扣掉
  /// 竖栏，不能再用安全区判断，需要从这里读。
  static bool activeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SideColumnScope>()?.active ??
      false;

  /// 状态栏挪到侧边后顶部安全区为 0，标题栏会贴着圆角屏幕顶边。
  /// 给页面补一段顶部留白，让顶部栏和首屏内容有呼吸空间。
  static const double _topGap = 16;

  static MediaQueryData _contentData(
      MediaQueryData data, bool active, double inset) {
    if (!active) return data;
    var result = data.removePadding(removeLeft: true, removeRight: true);
    // 尺寸也换成让出竖栏后的，按屏宽计算的页面才不会算宽。
    result = result.copyWith(
      size: Size(
        (data.size.width - inset).clamp(0.0, double.infinity),
        data.size.height,
      ),
    );
    if (result.padding.top < _topGap) {
      result = result.copyWith(
        padding: result.padding.copyWith(top: _topGap),
        viewPadding: result.viewPadding.copyWith(
          top: result.viewPadding.top < _topGap
              ? _topGap
              : result.viewPadding.top,
        ),
      );
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    // 只为 iOS 设计；其它平台原样返回，不改变任何布局。
    if (defaultTargetPlatform != TargetPlatform.iOS) return child;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final active = SideColumnInsets.isSideColumn(viewPadding);
    // 对齐到物理像素，否则遮罩与页面的接缝处会露出一条细线。
    final ratio = MediaQuery.devicePixelRatioOf(context);
    double snap(double value) => (value * ratio).roundToDouble() / ratio;
    final left = active ? snap(viewPadding.left) : 0.0;
    final right = active ? snap(viewPadding.right) : 0.0;
    final surface = Theme.of(context).colorScheme.surface;
    return Stack(
      children: [
        // 竖栏底下铺主题底色，避免露出系统黑底。
        Positioned.fill(child: ColoredBox(color: surface)),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(left: left, right: right),
            // 左右安全区已由 Padding 让出，从 MediaQuery 中扣掉，
            // 否则页面里的 SafeArea 会再让一次。
            child: MediaQuery(
              data: _contentData(
                  MediaQuery.of(context), active, left + right),
              child: _SideColumnScope(
                active: active,
                // 转场时滑动的页面和它的阴影不能画到竖栏上。
                child: ClipRect(child: child),
              ),
            ),
          ),
        ),
        // 状态栏图标落在底色上，不能跟随页面头图变成白色。
        // 引擎按屏幕顶部最上层的标注取样式，所以盖在页面之上。
        if (active)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: _topGap,
            child: IgnorePointer(
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: AppTheme.systemUiOverlayStyle(
                  Theme.of(context).brightness,
                  navigationBarColor: surface,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        if (active)
          Positioned(
            top: 0,
            bottom: 0,
            left: left > 0 ? 0 : null,
            right: right > 0 ? 0 : null,
            width: left + right,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Padding(
                  padding: EdgeInsets.only(bottom: viewPadding.bottom),
                  child: _SideRail(
                    topInset: MediaQuery.sizeOf(context).shortestSide < 600
                        ? _outerStatusHeight
                        : _statusHeight,
                  ),
                ),
                _buildBarrier(),
              ],
            ),
          ),
      ],
    );
  }

  /// 竖栏顶部状态栏图标占的高度；外屏上面还有摄像头，要多让一段。
  static const double _statusHeight = 108;
  static const double _outerStatusHeight = 148;

  // 弹窗、底部面板的遮罩在 Navigator 里，盖不到竖栏，这里按同一条动画补上。
  Widget _buildBarrier() => ListenableBuilder(
        listenable: observer,
        builder: (context, _) {
          final route = observer._topBarrierRoute;
          if (route == null) return const SizedBox.shrink();
          return _SideColumnBarrier(route: route);
        },
      );
}

/// 竖栏内容：上面是当前功能页的操作，下面是主导航。
class _SideRail extends StatelessWidget {
  const _SideRail({required this.topInset});

  final double topInset;

  @override
  Widget build(BuildContext context) {
    final registry = SideRailActionRegistry.instance;
    return ListenableBuilder(
      listenable: Listenable.merge(
          [SideColumnFrame.rail, SideColumnFrame.observer, registry]),
      builder: (context, _) {
        final page = SideColumnFrame.observer._topPage;
        final actions = registry.of(page);
        final nav = SideColumnFrame.rail.value;
        final duration =
            AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
        return LayoutBuilder(builder: (context, constraints) {
          final width = (constraints.maxWidth - 16).clamp(48.0, 68.0);
          return Padding(
            padding: EdgeInsets.only(top: topInset, bottom: 8),
            child: Align(
              alignment: const Alignment(0, 0.4),
              // 操作很多、屏幕又矮时整体等比缩小，不溢出。
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: SizedBox(
                    width: width,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedSize(
                          duration: duration,
                          curve: AppDesignTokens.emphasizedCurve,
                          clipBehavior: Clip.none,
                          child: AnimatedSwitcher(
                            duration: duration,
                            child: actions.isEmpty
                                ? SizedBox(width: width)
                                : Padding(
                                    key: ObjectKey(page),
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _SideRailActionPill(
                                      actions: actions,
                                      page: page,
                                      width: width,
                                    ),
                                  ),
                          ),
                        ),
                        if (nav != null) nav(actions.isNotEmpty),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        });
      },
    );
  }
}

class _SideRailActionPill extends StatelessWidget {
  const _SideRailActionPill({
    required this.actions,
    required this.page,
    required this.width,
  });

  final List<SideRailAction> actions;
  final Route<dynamic>? page;
  final double width;

  void _tap(VoidCallback onTap) {
    // 页面上还开着菜单等浮层时，先收起浮层。
    if (page?.isCurrent != true) {
      page?.navigator?.maybePop();
      return;
    }
    onTap();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(width / 2),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.10),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final action in actions) _buildItem(scheme, action),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(ColorScheme scheme, SideRailAction action) {
    final onTap = action.onTap;
    final color = action.color ?? scheme.onSurface;
    final label = action.label;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: label ?? action.semanticLabel,
      excludeSemantics: true,
      onTap: onTap == null ? null : () => _tap(onTap),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null ? null : () => _tap(onTap),
        child: PressScale(
          scale: 0.9,
          child: Opacity(
            opacity: onTap == null ? 0.4 : 1,
            child: Container(
              height: label == null ? 46 : 52,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: action.background,
                borderRadius: BorderRadius.circular((width - 8) / 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconTheme.merge(
                    data: IconThemeData(size: 22, color: color),
                    child: action.icon,
                  ),
                  if (label != null) ...[
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0,
                          color: color,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SideColumnScope extends InheritedWidget {
  const _SideColumnScope({required this.active, required super.child});

  final bool active;

  @override
  bool updateShouldNotify(_SideColumnScope oldWidget) =>
      active != oldWidget.active;
}

/// 记录导航栈里的功能页数量和带遮罩的弹出层，供 [SideColumnFrame] 使用。
class SideColumnObserver extends NavigatorObserver with ChangeNotifier {
  SideColumnObserver._();

  final List<PageRoute<dynamic>> _pages = [];

  int get _pageDepth => _pages.length;

  Route<dynamic>? get _topPage => _pages.isEmpty ? null : _pages.last;

  final List<ModalRoute<dynamic>> _barrierRoutes = [];

  ModalRoute<dynamic>? get _topBarrierRoute =>
      _barrierRoutes.isEmpty ? null : _barrierRoutes.last;

  static bool _hasBarrier(Route<dynamic> route) =>
      route is ModalRoute &&
      route is! PageRoute &&
      (route.barrierColor?.a ?? 0) > 0;

  void _added(Route<dynamic>? route) {
    if (route == null) return;
    if (route is PageRoute) _pages.add(route);
    if (_hasBarrier(route)) {
      final modal = route as ModalRoute<dynamic>;
      _barrierRoutes.add(modal);
      // 退场动画播完再移除，遮罩随弹窗一起淡出。
      void onStatus(AnimationStatus status) {
        if (status == AnimationStatus.dismissed) {
          modal.animation?.removeStatusListener(onStatus);
          _barrierRoutes.remove(modal);
          notifyListeners();
        }
      }

      modal.animation?.addStatusListener(onStatus);
    }
    notifyListeners();
  }

  void _removed(Route<dynamic>? route, {required bool animated}) {
    if (route == null) return;
    if (route is PageRoute) _pages.remove(route);
    if (!animated) _barrierRoutes.remove(route);
    notifyListeners();
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _added(route);

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _removed(route, animated: true);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _removed(route, animated: false);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _removed(oldRoute, animated: false);
    _added(newRoute);
  }
}

/// 竖栏上的弹窗遮罩：颜色和透明度跟随弹出层自己的进出动画，点按与点遮罩等效。
class _SideColumnBarrier extends StatelessWidget {
  const _SideColumnBarrier({required this.route});

  final ModalRoute<dynamic> route;

  @override
  Widget build(BuildContext context) {
    final color = route.barrierColor ?? Colors.transparent;
    final animation = route.animation ?? kAlwaysCompleteAnimation;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (route.barrierDismissible && route.isCurrent) {
          route.navigator?.maybePop();
        }
      },
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) => ColoredBox(
          color: color.withValues(
            alpha: color.a * animation.value.clamp(0.0, 1.0),
          ),
        ),
      ),
    );
  }
}
