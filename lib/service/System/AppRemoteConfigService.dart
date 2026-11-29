import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../utils/ApiClient.dart';

/// 全局远程配置服务（独立于平台更新检查，Android 与 iOS 均会静默拉取）。
class AppRemoteConfigService {
  AppRemoteConfigService._();

  static final AppRemoteConfigService instance = AppRemoteConfigService._();

  /// DX 2027 新规则：AP / AP+ 成绩单曲 Rating 额外 +1 开关。
  final ValueNotifier<bool> dx2027ApRatingBonus = ValueNotifier<bool>(false);

  bool get apRatingBonusEnabled => dx2027ApRatingBonus.value;

  Future<void>? _inFlight;
  DateTime? _lastSuccessAt;

  /// 从本地缓存恢复上次同步的远程配置，确保离线或首帧即用。
  Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(CacheKeyConstant.appRemoteConfigCache);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        dx2027ApRatingBonus.value = decoded['dx2027ApRatingBonus'] == true;
      }
    } catch (e) {
      debugPrint('[AppRemoteConfig] 读取本地配置缓存失败（忽略）: $e');
    }
  }

  /// 从服务端刷新远程配置；默认 60 秒内节流，失败时静默保留现有缓存值。
  Future<void> refresh({bool force = false}) {
    if (!force &&
        _lastSuccessAt != null &&
        DateTime.now().difference(_lastSuccessAt!) <
            const Duration(seconds: 60)) {
      return Future.value();
    }
    return _inFlight ??= _fetchAndSave().whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _fetchAndSave() async {
    try {
      final response = await ApiClient.get(
        Uri.parse(ApiUrls.AppConfigUrl),
        timeout: const Duration(seconds: 8),
      );
      if (response.statusCode != 200) return;
      final decoded = jsonDecode(response.body);
      if (decoded is! Map || decoded['success'] != true) return;
      final config = decoded['config'];
      if (config is! Map) return;
      final enabled = config['dx2027ApRatingBonus'] == true;
      dx2027ApRatingBonus.value = enabled;
      _lastSuccessAt = DateTime.now();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        CacheKeyConstant.appRemoteConfigCache,
        jsonEncode({'dx2027ApRatingBonus': enabled}),
      );
    } catch (e) {
      debugPrint('[AppRemoteConfig] 拉取远程配置失败（保留缓存）: $e');
    }
  }
}
