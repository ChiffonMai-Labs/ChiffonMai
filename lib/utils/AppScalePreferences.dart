import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant/CacheKeyConstant.dart';
import 'WindowDiagnostics.dart';

/// 手机端统一界面缩放偏好与比例计算。
///
/// 以 iQOO 12 实测逻辑宽度（360.0dp）为基准，在手机竖屏状态下按屏幕宽度等比缩放，
/// 使高密度或大屏手机上的卡片、文字与触控元素保持一致的视觉占比；关闭后回落到系统原生尺寸。
class AppScalePreferences extends ChangeNotifier {
  AppScalePreferences._();
  static final AppScalePreferences instance = AppScalePreferences._();

  /// 设计基准逻辑宽度（对齐 iQOO 12 的 360.0dp）。
  static const double designWidth = 360.0;

  /// 允许的最小/最大缩放比例，防止极端屏幕过小或过大。
  static const double minScale = 0.85;
  static const double maxScale = 1.30;

  /// 平板、折叠屏展开态与桌面端的豁免阈值。
  static const double tabletShortestSide = 600.0;

  bool _enabled = true;
  bool _loaded = false;
  Future<void>? _loading;
  Future<void> _writes = Future<void>.value();

  bool get enabled => _enabled;
  bool get loaded => _loaded;

  Future<void> load() =>
      _loaded ? Future<void>.value() : (_loading ??= _load());

  Future<void> reload() async {
    await _loading;
    await _writes;
    _loaded = false;
    _loading = null;
    _enabled = true;
    await load();
  }

  Future<void> flush() => _writes;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(CacheKeyConstant.appUnifiedDisplayScale) ?? true;
    } catch (error) {
      debugPrint('读取界面缩放偏好失败: $error');
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setEnabled(bool enabled) async {
    await load();
    if (_enabled == enabled) return;
    _enabled = enabled;
    notifyListeners();
    // 内存立即更新，写盘串行执行，避免快速切换时状态乱序。
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(CacheKeyConstant.appUnifiedDisplayScale, enabled);
    }).catchError((Object error) {
      debugPrint('保存界面缩放偏好失败: $error');
    });
    await _writes;
  }

  /// 计算当前窗口尺寸下应采用的等比缩放倍率。
  ///
  /// 关闭开关、尺寸异常、平板/折叠屏展开（shortestSide >= 600）或横屏时一律返回 1.0。
  ///
  /// [horizontalInset] 是左右安全区之和。倍率按扣除安全区后的可用宽度计算：
  /// iPhone Duo 合上时外屏侧边有约 84pt 的状态栏区，按整屏宽度放大会让可用宽度
  /// 缩到设计宽度以下而溢出。安卓竖屏左右安全区为 0，结果不变。
  double resolveScale(
    Size logicalSize, {
    bool? enabled,
    double horizontalInset = 0,
  }) {
    if (!(enabled ?? _enabled)) return 1.0;
    if (logicalSize.width <= 0 || logicalSize.height <= 0) return 1.0;
    if (logicalSize.shortestSide >= tabletShortestSide) return 1.0;
    if (logicalSize.height < logicalSize.width) return 1.0;

    final usableWidth = logicalSize.width - horizontalInset;
    if (usableWidth <= 0) return 1.0;
    final raw =
        (usableWidth / designWidth).clamp(minScale, maxScale).toDouble();
    return (raw - 1.0).abs() < 0.005 ? 1.0 : raw;
  }
}

/// 顶层视口缩放器：放在 `MaterialApp.builder` 内，按 [AppScalePreferences] 对手机竖屏等比缩放。
///
/// 始终保持固定的组件树结构，确保在设置页实时切换开关时不会重置导航栈或列表状态。
class AppViewportScaler extends StatelessWidget {
  const AppViewportScaler({super.key, required this.child});

  final Widget child;

  EdgeInsets _scaleInsets(EdgeInsets insets, double scale) {
    if (scale == 1.0) return insets;
    return EdgeInsets.fromLTRB(
      insets.left / scale,
      insets.top / scale,
      insets.right / scale,
      insets.bottom / scale,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AppScalePreferences.instance,
      child: child,
      builder: (context, child) {
        final sanitized =
            WindowDiagnostics.sanitizePadding(MediaQuery.of(context));
        return LayoutBuilder(
          builder: (context, constraints) {
            final hasBoundedBox = constraints.hasBoundedWidth &&
                constraints.hasBoundedHeight &&
                constraints.maxWidth > 0 &&
                constraints.maxHeight > 0;
            final boxSize = hasBoundedBox ? constraints.biggest : sanitized.size;

            if (boxSize.width <= 0 || boxSize.height <= 0) {
              return MediaQuery(
                data: sanitized.copyWith(textScaler: TextScaler.noScaling),
                child: child!,
              );
            }

            final scale = AppScalePreferences.instance.resolveScale(
              boxSize,
              // 仅 iOS 扣除左右安全区（iPhone Duo 外屏侧边竖栏），安卓保持原算法。
              horizontalInset: defaultTargetPlatform == TargetPlatform.iOS
                  ? sanitized.padding.left + sanitized.padding.right
                  : 0,
            );
            final virtualWidth = boxSize.width / scale;
            final virtualHeight = boxSize.height / scale;

            final effectiveData = scale == 1.0
                ? sanitized.copyWith(textScaler: TextScaler.noScaling)
                : sanitized.copyWith(
                    size: Size(virtualWidth, virtualHeight),
                    devicePixelRatio: sanitized.devicePixelRatio * scale,
                    padding: _scaleInsets(sanitized.padding, scale),
                    viewPadding: _scaleInsets(sanitized.viewPadding, scale),
                    viewInsets: _scaleInsets(sanitized.viewInsets, scale),
                    systemGestureInsets:
                        _scaleInsets(sanitized.systemGestureInsets, scale),
                    textScaler: TextScaler.noScaling,
                  );

            return SizedBox(
              width: boxSize.width,
              height: boxSize.height,
              child: FittedBox(
                fit: BoxFit.fill,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: virtualWidth,
                  height: virtualHeight,
                  child: MediaQuery(
                    data: effectiveData,
                    child: child!,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
