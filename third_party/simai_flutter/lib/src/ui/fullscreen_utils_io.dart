import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

Future<void> enterFullScreenImpl({required bool requestLandscape}) async {
  // Android 的沉浸模式会把屏幕边缘手势用于唤出系统栏，改为保留系统导航。
  await Future.wait([
    SystemChrome.setEnabledSystemUIMode(
      defaultTargetPlatform == TargetPlatform.android
          ? SystemUiMode.edgeToEdge
          : SystemUiMode.immersiveSticky,
    ),
    if (requestLandscape)
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]),
  ]);
}

Future<void> exitFullScreenImpl() async {
  // 退出全屏后先保持竖屏请求，避免系统应用方向前被立即恢复横屏抵消。
  await Future.wait([
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge),
  ]);
}
