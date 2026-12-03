import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// 侧边状态栏竖栏（iPhone Duo 外屏）的安全区判断。
///
/// Duo 合上时，相机和状态栏图标挤在外屏一侧竖栏的顶部，竖栏下方是空的，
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

  /// 竖栏里显示的内容（主导航的竖排标签栏），没有时为 null。
  /// 只在导航栈里没有功能页盖在主导航上时显示。
  static final ValueNotifier<Widget?> rail = ValueNotifier<Widget?>(null);

  /// 需要挂到 MaterialApp.navigatorObservers 上：竖栏在 Navigator 之外，
  /// 靠它得知功能页的进出和弹窗遮罩。
  static final SideColumnObserver observer = SideColumnObserver._();

  /// 当前是否处于单侧竖栏布局。页面拿到的 MediaQuery 已扣掉竖栏，
  /// 不能再用安全区判断，需要从这里读。
  static bool activeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SideColumnScope>()?.active ??
      false;

  /// 状态栏挪到侧边后顶部安全区为 0，标题栏会贴着圆角屏幕顶边。
  /// 给页面补一段顶部留白，让顶部栏和首屏内容有呼吸空间。
  static const double _topGap = 16;

  static MediaQueryData _contentData(MediaQueryData data, bool active) {
    if (!active) return data;
    var result = data.removePadding(removeLeft: true, removeRight: true);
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
    final left = active ? viewPadding.left : 0.0;
    final right = active ? viewPadding.right : 0.0;
    return Stack(
      children: [
        // 竖栏底下铺主题底色，避免露出系统黑底。
        Positioned.fill(
          child: ColoredBox(color: Theme.of(context).colorScheme.surface),
        ),
        Positioned.fill(
          child: Padding(
            padding: EdgeInsets.only(left: left, right: right),
            // 左右安全区已由 Padding 让出，从 MediaQuery 中扣掉，
            // 否则页面里的 SafeArea 会再让一次。
            child: MediaQuery(
              data: _contentData(MediaQuery.of(context), active),
              child: _SideColumnScope(active: active, child: child),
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
                ListenableBuilder(
                  listenable: Listenable.merge([rail, observer]),
                  builder: (context, _) {
                    final railChild =
                        observer._pageDepth <= 1 ? rail.value : null;
                    return Padding(
                      padding: EdgeInsets.only(bottom: viewPadding.bottom),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: railChild ?? const SizedBox.shrink(),
                      ),
                    );
                  },
                ),
                // 弹窗、底部面板的遮罩在 Navigator 里，盖不到竖栏，这里按同一条动画补上。
                ListenableBuilder(
                  listenable: observer,
                  builder: (context, _) {
                    final route = observer._topBarrierRoute;
                    if (route == null) return const SizedBox.shrink();
                    return _SideColumnBarrier(route: route);
                  },
                ),
              ],
            ),
          ),
      ],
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

  int _pageDepth = 0;
  final List<ModalRoute<dynamic>> _barrierRoutes = [];

  ModalRoute<dynamic>? get _topBarrierRoute =>
      _barrierRoutes.isEmpty ? null : _barrierRoutes.last;

  static bool _hasBarrier(Route<dynamic> route) =>
      route is ModalRoute &&
      route is! PageRoute &&
      (route.barrierColor?.a ?? 0) > 0;

  void _added(Route<dynamic>? route) {
    if (route == null) return;
    if (route is PageRoute) _pageDepth++;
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
    if (route is PageRoute) _pageDepth = (_pageDepth - 1).clamp(0, 1 << 30);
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
