import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../l10n/AppMessages.dart';
import 'SyncStatsService.dart';

/// 多端同步的 iOS 实时活动（锁屏横幅和灵动岛），其它平台是空操作。
///
/// App 退到后台被系统挂起后进度会停住，原生侧到时间会改成「打开 App 查看」。
class SyncLiveActivity {
  SyncLiveActivity(Iterable<SyncPlatform> platforms)
      : _states = {for (final platform in platforms) platform: 'waiting'} {
    _send('start');
  }

  static const MethodChannel _channel =
      MethodChannel('com.example.app/home_widget');

  final Map<SyncPlatform, String> _states;

  void running(SyncPlatform platform) => _set(platform, 'running');

  void settled(SyncPlatform platform, {required bool ok}) =>
      _set(platform, ok ? 'done' : 'failed');

  void finish({required bool cancelled}) =>
      _send(cancelled ? 'cancel' : 'finish');

  void _set(SyncPlatform platform, String state) {
    _states[platform] = state;
    _send('update');
  }

  void _send(String phase) {
    if (kIsWeb || !Platform.isIOS) return;
    unawaited(_channel.invokeMethod<void>('syncActivity', {
      'phase': phase,
      'targets': [
        for (final entry in _states.entries)
          {'name': appLocalizeLabel(entry.key.label), 'state': entry.value},
      ],
    }).catchError((Object e) {
      // 实时活动只是附加展示，失败不能影响同步
      debugPrint('更新同步实时活动失败: $e');
    }));
  }
}
