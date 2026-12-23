import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';

/// 列表行左右滑动快捷操作定义。
class SwipeRowAction {
  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color activeBackground;
  final Color activeForeground;
  final VoidCallback onTrigger;

  const SwipeRowAction({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.activeBackground,
    required this.activeForeground,
    required this.onTrigger,
  });

  /// 按语义配色键构造滑动操作，复用 [AppColors.songSearchSwipeStyle]。
  factory SwipeRowAction.styled(
    BuildContext context, {
    required String styleKey,
    required IconData icon,
    required String label,
    required VoidCallback onTrigger,
  }) {
    final theme = Theme.of(context);
    final style = AppColors.songSearchSwipeStyle(
      styleKey,
      theme.brightness,
      theme.colorScheme,
    );
    return SwipeRowAction(
      icon: icon,
      label: label,
      background: style.background,
      foreground: style.foreground,
      activeBackground: style.activeBackground,
      activeForeground: style.activeForeground,
      onTrigger: onTrigger,
    );
  }
}

/// 通用列表行左右滑动快捷操作容器：触发后平滑复位不删行，关闭时不包裹 Dismissible。
class SwipeActionRow extends StatefulWidget {
  final Key dismissKey;
  final bool enabled;
  final BorderRadius borderRadius;
  final Color cardColor;
  final SwipeRowAction? leftAction;
  final SwipeRowAction? rightAction;
  final double threshold;
  final Widget child;

  const SwipeActionRow({
    super.key,
    required this.dismissKey,
    required this.enabled,
    required this.borderRadius,
    required this.cardColor,
    this.leftAction,
    this.rightAction,
    this.threshold = 0.25,
    required this.child,
  });

  @override
  State<SwipeActionRow> createState() => _SwipeActionRowState();
}

class _SwipeActionRowState extends State<SwipeActionRow> {
  bool _reached = false;
  DismissDirection? _activeDirection;

  Widget _buildBackground(
    BuildContext context,
    SwipeRowAction action, {
    required bool isLeftSwipe,
  }) {
    final active = _reached &&
        _activeDirection ==
            (isLeftSwipe
                ? DismissDirection.endToStart
                : DismissDirection.startToEnd);
    final bg = active ? action.activeBackground : action.background;
    final fg = active ? action.activeForeground : action.foreground;
    final motion = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);

    return AnimatedContainer(
      duration: motion,
      curve: Curves.easeOut,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: isLeftSwipe
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: AnimatedScale(
        duration: motion,
        scale: active ? 1.08 : 0.96,
        curve: Curves.easeOut,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: isLeftSwipe
              ? [
                  Text(
                    action.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(action.icon, color: fg, size: 22),
                ]
              : [
                  Icon(action.icon, color: fg, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    action.label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rightAction = widget.rightAction;
    final leftAction = widget.leftAction;
    final hasRight = rightAction != null;
    final hasLeft = leftAction != null;

    // 开关关闭或双向均无操作时不包 Dismissible，避免干扰列表原有手势。
    if (!widget.enabled || (!hasRight && !hasLeft)) {
      return widget.child;
    }

    final direction = hasRight && hasLeft
        ? DismissDirection.horizontal
        : (hasRight
            ? DismissDirection.startToEnd
            : DismissDirection.endToStart);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Dismissible(
        key: widget.dismissKey,
        direction: direction,
        dismissThresholds: {
          DismissDirection.startToEnd: widget.threshold,
          DismissDirection.endToStart: widget.threshold,
        },
        background: hasRight
            ? _buildBackground(context, rightAction, isLeftSwipe: false)
            : const SizedBox.shrink(),
        secondaryBackground: hasLeft
            ? _buildBackground(context, leftAction, isLeftSwipe: true)
            : const SizedBox.shrink(),
        onUpdate: (details) {
          final nextReached = details.reached;
          final nextDir = details.progress <= 0.01 ? null : details.direction;
          if (nextReached && !_reached) {
            HapticFeedback.selectionClick();
          }
          if (nextReached != _reached || nextDir != _activeDirection) {
            setState(() {
              _reached = nextReached;
              _activeDirection = nextDir;
            });
          }
        },
        confirmDismiss: (dir) async {
          final action =
              dir == DismissDirection.startToEnd ? rightAction : leftAction;
          if (mounted) {
            setState(() {
              _reached = false;
              _activeDirection = null;
            });
          }
          if (action != null) {
            // 延后到微任务执行弹窗/移除/跳转，让条目先平滑复位。
            scheduleMicrotask(action.onTrigger);
          }
          return false;
        },
        child: Material(
          color: widget.cardColor,
          child: widget.child,
        ),
      ),
    );
  }
}
