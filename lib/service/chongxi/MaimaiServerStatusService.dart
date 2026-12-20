import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:my_first_flutter_app/entity/chongxi/MaimaiServerStatusModel.dart';
import 'package:my_first_flutter_app/entity/chongxi/MaimaiServerStatusTitleModel.dart';
import '../../constant/CacheTimestampConstant.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';

// 服务器状态服务
class MaimaiServerStatusService {
  // 缓存相关
  static MaimaiServerStatusEntity? _cachedStatus;
  static String? _lastTimestamp;
  static String? get lastTimestamp => _lastTimestamp;
  static Future<MaimaiServerStatusEntity?>? _pending;

  // 以监控采样时间为准，重复取到代理缓存不能延长有效期。
  static Duration remaining(MaimaiServerStatusEntity status) {
    final time = DateTime.tryParse(status.timestamp);
    if (time == null) return Duration.zero;
    final age = DateTime.now().difference(time);
    final ttl = CacheTimestampConstant.maimaiServerStatusDuration;
    return age.isNegative || age >= ttl ? Duration.zero : ttl - age;
  }

  // 服务器标题缓存
  static MaimaiServerStatusTitleEntity? _cachedTitleStatus;
  static DateTime? _lastTitleFetchTime;

  // 从API获取服务器状态数据
  static Future<MaimaiServerStatusEntity?> getServerStatus({bool refresh = false}) {
    if (_pending != null) return _pending!;
    final cached = _cachedStatus;
    if (!refresh && cached != null && remaining(cached) > const Duration(minutes: 1)) {
      return Future.value(cached);
    }
    _cachedStatus = null;
    return _pending = _fetchStatus().whenComplete(() => _pending = null);
  }

  static Future<MaimaiServerStatusEntity?> _fetchStatus() async {
    try {
      final response = await ApiClient.get(Uri.parse(ApiUrls.ServerStatusApi));
      if (response.statusCode != 200) return null;
      final json = jsonDecode(response.body);
      final status = MaimaiServerStatusEntity.fromJson(json);
      if (status.services.isEmpty || status.status.trim().isEmpty ||
          status.status == 'unknown' || remaining(status) == Duration.zero) {
        return null;
      }
      _lastTimestamp = status.timestamp;
      _cachedStatus = status;
      return status;
    } catch (e) {
      debugPrint('获取服务器状态异常: $e');
      return null;
    }
  }

  // 获取服务器状态标题数据
  static Future<MaimaiServerStatusTitleEntity?> getServerStatusTitle() async {
    try {
      // 检查缓存是否有效
      if (_cachedTitleStatus != null && _lastTitleFetchTime != null) {
        final timeSinceLastFetch =
            DateTime.now().difference(_lastTitleFetchTime!);
        if (timeSinceLastFetch <
            CacheTimestampConstant.maimaiServerTitleDuration) {
          return _cachedTitleStatus;
        }
      }

      // 从API获取数据
      final response =
          await ApiClient.get(Uri.parse(ApiUrls.ServerStatusTitleApi));

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final titleStatus = MaimaiServerStatusTitleEntity.fromJson(json);

        // 更新缓存
        _cachedTitleStatus = titleStatus;
        _lastTitleFetchTime = DateTime.now();

        return titleStatus;
      } else {
        debugPrint('获取服务器状态标题失败: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('获取服务器状态标题异常: $e');
      return null;
    }
  }

  // 获取服务器ID到名称的映射
  static Future<Map<String, String>> getServerIdToNameMap() async {
    try {
      final status = await getServerStatus();
      if (status == null) {
        return {};
      }
      return {
        for (final service in status.services) service.key: service.name,
      };
    } catch (e) {
      debugPrint('获取服务器ID到名称映射失败: $e');
      return {};
    }
  }

  // 获取服务器名称
  static Future<String> getServerName(String serverId) async {
    try {
      final map = await getServerIdToNameMap();
      return map[serverId] ?? '服务器 $serverId';
    } catch (e) {
      debugPrint('获取服务器名称失败: $e');
      return '服务器 $serverId';
    }
  }

  // 检查指定服务器是否在线
  static Future<bool> isServerOnline(String serverId) async {
    try {
      final status = await getServerStatus();
      if (status == null) {
        return false;
      }

      return status.services
          .where((service) => service.key == serverId)
          .any((service) => service.isHealthy);
    } catch (e) {
      debugPrint('检查服务器状态异常: $e');
      return false;
    }
  }

  // 获取所有服务器ID
  static Future<List<String>> getServerIds() async {
    try {
      final status = await getServerStatus();
      if (status == null) {
        return [];
      }
      return status.services.map((service) => service.key).toList();
    } catch (e) {
      debugPrint('获取服务器ID列表失败: $e');
      return [];
    }
  }

  // 清除缓存
  static void clearCache() {
    _cachedStatus = null;
    _lastTimestamp = null;
    _cachedTitleStatus = null;
    _lastTitleFetchTime = null;
  }
}
