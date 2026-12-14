import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// 屏幕刷新率控制。
///
/// 背景：**Flutter 引擎从不调用 Android 的 `Surface.setFrameRate()`**
/// （见 [flutter/flutter#160952](https://github.com/flutter/flutter/issues/160952)），
/// 系统因此默认按 60Hz 合成，只在触摸后短暂升到 120Hz 再衰减回去。
/// 表现就是「进播放页先跑几秒 120，然后稳定在 60，一交互又回 120」。
///
/// 这个工具让播放页能主动向系统投票要高刷，退出时再还回去，
/// 不至于让整个 App 一直顶着高刷耗电。
class RefreshRateUtil {
  RefreshRateUtil._();

  static const MethodChannel _channel = MethodChannel('com.example.app/display');

  static bool _active = false;

  /// 当前是否已经请求了高刷。
  static bool get isActive => _active;

  /// 仅谱面页查询，原生端在工作线程读取系统版本，无法识别时沿用常规请求。
  static Future<bool> supportsHighRefreshCompatibility() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isOriginOs7') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// 请求按指定或屏幕支持的最高刷新率渲染。
  ///
  /// 传入 [targetRate]（如 `90` / `120` / `144`）时优先匹配最接近的同分辨率档位；
  /// 为空时自动请求最高刷新率。
  /// 返回平台的诊断信息（支持的刷新率列表、实际应用的刷新率等）；
  /// 非 Android 平台或调用失败时返回 null。重复调用是安全的。
  static Future<Map<String, dynamic>?> requestMax({
    double? targetRate,
    bool chartPlayer = false,
    String compatibility = 'off',
  }) async {
    if (!Platform.isAndroid) return null;
    try {
      final info = await _channel.invokeMapMethod<String, dynamic>(
        'setHighRefreshRate',
        {
          if (targetRate != null && targetRate > 0) 'targetRate': targetRate,
          'chartPlayer': chartPlayer,
          if (chartPlayer) 'compatibility': compatibility,
        },
      );
      _active = info?['ok'] == true;
      debugPrint('[RefreshRate] 请求刷新率(target=$targetRate)结果: $info');
      return info;
    } on MissingPluginException {
      debugPrint('[RefreshRate] 平台通道不存在，忽略');
    } catch (e) {
      debugPrint('[RefreshRate] 请求刷新率失败: $e');
    }
    return null;
  }

  /// 从原生返回信息中解析同分辨率下可用的刷新率档位（去重、升序整数 Hz）。
  static List<int> parseSupportedRates(Map<String, dynamic>? info) {
    final raw = info?['supportedRates'];
    if (raw is! List) return const <int>[];
    final rates = <int>{};
    for (final item in raw) {
      if (item is num && item.isFinite) {
        final hz = item.round();
        if (hz >= 30 && hz <= 480) {
          rates.add(hz);
        }
      }
    }
    final sorted = rates.toList()..sort();
    return sorted;
  }

  /// 从原生返回信息中解析当前实际屏幕刷新率（四舍五入为整数 Hz，不合法返回 null）。
  static int? parseCurrentRate(Map<String, dynamic>? info) {
    final raw = info?['currentRate'];
    if (raw is num && raw.isFinite) {
      final hz = raw.round();
      if (hz >= 30 && hz <= 480) {
        return hz;
      }
    }
    return null;
  }

  /// 仅播放期间启用需要持续绘制的机型兼容逻辑。
  static Future<void> setChartPlaying(bool playing) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('setChartPlaying', playing);
    } on MissingPluginException {
      // 热重载时旧版原生端可能还没有该方法。
    } on PlatformException catch (e) {
      debugPrint('[RefreshRate] 同步播放状态失败: $e');
    }
  }

  /// 把刷新率交还给系统（退出播放页时调用）。重复调用是安全的。
  static Future<void> restore() async {
    if (!Platform.isAndroid || !_active) return;
    try {
      await _channel.invokeMethod<void>('restoreRefreshRate');
      debugPrint('[RefreshRate] 已恢复系统默认刷新率');
    } catch (e) {
      debugPrint('[RefreshRate] 恢复刷新率失败: $e');
    } finally {
      _active = false;
    }
  }

  /// 查询屏幕支持 / 当前的刷新率，用于诊断与日志。
  static Future<Map<String, dynamic>?> query() async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel
          .invokeMapMethod<String, dynamic>('queryRefreshRate');
    } catch (e) {
      debugPrint('[RefreshRate] 查询刷新率失败: $e');
      return null;
    }
  }

  /// 开启或关闭横屏游玩时的左右边缘系统返回手势保护（仅 Android 生效）。
  ///
  /// 开启后会在左右边缘中段设置系统手势排除区域，降低滑星贴边误触侧滑返回
  /// 触发取消事件的概率；退出游玩时务必传 `false` 清空。
  static Future<void> setGameplayEdgeProtection(bool enabled) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>(
        'setGameplayEdgeProtection',
        {'enabled': enabled},
      );
    } on MissingPluginException {
      debugPrint('[RefreshRate] 边沿手势保护通道不存在，忽略');
    } catch (e) {
      debugPrint('[RefreshRate] 设置边沿手势保护($enabled)失败: $e');
    }
  }

  /// 开启或关闭屏幕常亮（防止谱面播放/练习期间自动息屏）。
  static Future<void> setKeepScreenOn(bool enabled) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _channel.invokeMethod<void>(
        'setKeepScreenOn',
        {'enabled': enabled},
      );
    } on MissingPluginException {
      debugPrint('[RefreshRate] 防息屏通道不存在，忽略');
    } catch (e) {
      debugPrint('[RefreshRate] 设置屏幕常亮($enabled)失败: $e');
    }
  }
}
