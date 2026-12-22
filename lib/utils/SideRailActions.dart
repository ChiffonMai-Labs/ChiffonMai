import 'package:flutter/widgets.dart';

/// 右侧竖栏里的一个页面操作。
@immutable
class SideRailAction {
  const SideRailAction({
    required this.icon,
    required this.onTap,
    this.label,
    this.semanticLabel,
    this.color,
    this.background,
  });

  final Widget icon;

  /// 图标下方的短文字；为空时只显示图标。
  final String? label;

  /// 只显示图标时给读屏用的说明。
  final String? semanticLabel;

  /// 为空表示不可用，图标变淡。
  final VoidCallback? onTap;

  final Color? color;

  /// 主操作的底色；为空时没有底块。
  final Color? background;
}

/// 各页面登记到右侧竖栏的操作。竖栏在 Navigator 之外，靠它按路由取当前页的操作。
class SideRailActionRegistry extends ChangeNotifier {
  SideRailActionRegistry._();

  static final SideRailActionRegistry instance = SideRailActionRegistry._();

  final Map<Object, (Route<dynamic>, List<SideRailAction>)> _entries = {};

  List<SideRailAction> of(Route<dynamic>? route) => [
        if (route != null)
          for (final (owner, actions) in _entries.values)
            if (identical(owner, route)) ...actions,
      ];

  void _set(Object key, Route<dynamic>? route, List<SideRailAction> actions) {
    if (route == null || actions.isEmpty) {
      _remove(key);
      return;
    }
    _entries[key] = (route, actions);
    notifyListeners();
  }

  void _remove(Object key) {
    if (_entries.remove(key) != null) notifyListeners();
  }
}

/// 把 [actions] 显示到右侧竖栏，随页面进出自动登记和移除；[child] 原样显示。
class SideRailActions extends StatefulWidget {
  const SideRailActions({
    super.key,
    required this.actions,
    required this.child,
  });

  final List<SideRailAction> actions;
  final Widget child;

  @override
  State<SideRailActions> createState() => _SideRailActionsState();
}

class _SideRailActionsState extends State<SideRailActions> {
  Route<dynamic>? _route;
  bool _scheduled = false;

  // 竖栏不在本页面的子树里，构建期间不能直接通知它，推迟到帧末。
  void _publish() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      SideRailActionRegistry.instance._set(this, _route, widget.actions);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    _publish();
  }

  @override
  void didUpdateWidget(SideRailActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.actions.isNotEmpty || oldWidget.actions.isNotEmpty) _publish();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => SideRailActionRegistry.instance._remove(this));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
