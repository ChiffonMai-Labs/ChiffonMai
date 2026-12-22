import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../utils/AppDesignTokens.dart';
import 'ThemeAwareBackground.dart';
import 'AppHeader.dart';

/// 直接铺在主题背景上的页面壳。
///
/// 页面级内容不再被一块大面积 surface 面板包住；需要分组时由页面内部使用
/// Card、Container 或 PageSection 等局部组件完成。底色先于异步背景图绘制，
/// 避免首帧出现黑色闪烁。
class BackgroundPageScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final List<Widget> actions;
  final double actionsEndInset;
  final VoidCallback? onBack;
  final bool showBack;
  final bool resizeToAvoidBottomInset;
  final bool showDecorativeImage;
  final EdgeInsetsGeometry contentPadding;

  /// 仅供收藏夹批量操作等特殊工具栏替换标准标题栏。
  final Widget? headerOverride;

  /// 来源说明等随标题栏显示的附加区域。
  final PreferredSizeWidget? bottom;
  final bool animateTitle;

  /// 正文铺满屏宽，不在 iPad 上限宽居中；有全出血头图的页面使用。
  final bool fullBleed;

  const BackgroundPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions = const <Widget>[],
    this.actionsEndInset = 0,
    this.onBack,
    this.showBack = true,
    this.resizeToAvoidBottomInset = false,
    this.showDecorativeImage = true,
    this.contentPadding = EdgeInsets.zero,
    this.headerOverride,
    this.bottom,
    this.animateTitle = false,
    this.fullBleed = false,
  });

  /// 仅 iOS 限宽居中（针对 iPad）；安卓保持原布局。
  Widget _limitWidth(Widget child) =>
      defaultTargetPlatform == TargetPlatform.iOS && !fullBleed
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                    maxWidth: AppDesignTokens.maxPageWidth),
                child: SizedBox.expand(child: child),
              ),
            )
          : child;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;

    return Scaffold(
      backgroundColor: Colors.transparent,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(child: ColoredBox(color: surface)),
          ThemeAwareBackground(showDecorativeImage: showDecorativeImage),
          Column(
            children: [
              headerOverride ??
                  AppHeader(
                    title: title,
                    actions: actions,
                    actionsEndInset: actionsEndInset,
                    onBack: onBack,
                    showBack: showBack,
                    bottom: bottom,
                    animateTitle: animateTitle,
                  ),
              Expanded(
                child: _limitWidth(
                  Padding(
                    padding: contentPadding,
                    child: child,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
