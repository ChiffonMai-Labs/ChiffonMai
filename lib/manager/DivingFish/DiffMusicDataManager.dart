import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_first_flutter_app/entity/DivingFish/DiffSong.dart';
import '../../constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import '../../utils/LargeCacheStore.dart';

class DiffMusicDataManager {
  // 单例模式
  static final DiffMusicDataManager _instance =
      DiffMusicDataManager._internal();
  factory DiffMusicDataManager() => _instance;
  DiffMusicDataManager._internal();

  // API 地址
  static const String _apiUrl = ApiUrls.DiffMusicDataApi;

  // 缓存时间戳键
  static const String _lastUpdateKey = CacheKeyConstant.diffMusicDataTimestamp;

  DiffSong? _cachedDiff;
  int _cachedRevision = -1;
  Future<DiffSong?>? _loadFuture;

  static DiffSong _decodeDiffSong(String jsonStr) {
    final Map<String, dynamic> jsonData =
        json.decode(jsonStr) as Map<String, dynamic>;
    return DiffSong.fromJson(jsonData);
  }

  static ({String jsonStr, DiffSong diff}) _normalizeAndParseDiff(
      String body) {
    final data = json.decode(body) as Map<String, dynamic>;
    final diff = DiffSong.fromJson(data);
    return (jsonStr: json.encode(diff.toJson()), diff: diff);
  }

  /// 丢弃内存里的拟合难度数据缓存。
  void invalidateCache() {
    _cachedDiff = null;
    _cachedRevision = -1;
  }

  Future<bool> isCacheValid({
    Duration maxAge = const Duration(days: 1),
  }) async {
    if (!await hasCachedData()) return false;
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_lastUpdateKey);
    if (timestamp == null) return false;
    return DateTime.now().millisecondsSinceEpoch - timestamp <=
        maxAge.inMilliseconds;
  }

  // 从 API 获取音乐难度数据并更新缓存
  Future<bool> fetchAndUpdateDiffData({bool forceNetwork = false}) async {
    if (!forceNetwork && await isCacheValid()) {
      debugPrint('难度数据缓存有效，跳过网络刷新');
      return true;
    }

    try {
      // 发送 GET 请求
      final response = await ApiClient.get(Uri.parse(_apiUrl));

      if (response.statusCode == 200) {
        // 大 JSON 的解析和规范化放到 isolate，避免刷新时阻塞 UI。
        final parsed = await compute(_normalizeAndParseDiff, response.body);

        final prefs = await SharedPreferences.getInstance();
        await LargeCacheStore.writeString(
            CacheKeyConstant.diffMusicData, parsed.jsonStr);
        await prefs.setInt(
            _lastUpdateKey, DateTime.now().millisecondsSinceEpoch);
        _cachedDiff = parsed.diff;
        _cachedRevision =
            LargeCacheStore.revisionOf(CacheKeyConstant.diffMusicData);

        debugPrint('成功从 API 获取并更新音乐难度数据');
        return true;
      } else {
        debugPrint('API 请求失败，状态码: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      debugPrint('获取音乐难度数据时出错: $e');
      return false;
    }
  }

  // 检查是否有缓存数据
  Future<bool> hasCachedData() async {
    final rev = LargeCacheStore.revisionOf(CacheKeyConstant.diffMusicData);
    if (_cachedDiff != null && _cachedRevision == rev) return true;
    return LargeCacheStore.hasNonEmpty(CacheKeyConstant.diffMusicData);
  }

  // 获取缓存的难度数据
  Future<DiffSong?> getCachedDiffData() async {
    final rev = LargeCacheStore.revisionOf(CacheKeyConstant.diffMusicData);
    if (_cachedDiff != null && _cachedRevision == rev) {
      return _cachedDiff;
    }
    final inFlight = _loadFuture;
    if (inFlight != null) return inFlight;

    final future = _loadCachedDiffData();
    _loadFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    }
  }

  Future<DiffSong?> _loadCachedDiffData() async {
    final diff = await _readCachedDiffFromStore();
    if (diff != null) return diff;

    // 如果没有缓存，尝试从 API 获取
    await fetchAndUpdateDiffData();
    if (_cachedDiff != null &&
        _cachedRevision ==
            LargeCacheStore.revisionOf(CacheKeyConstant.diffMusicData)) {
      return _cachedDiff;
    }

    return _readCachedDiffFromStore();
  }

  Future<DiffSong?> _readCachedDiffFromStore() async {
    try {
      final expectedRev =
          LargeCacheStore.revisionOf(CacheKeyConstant.diffMusicData);
      final diffJson =
          await LargeCacheStore.readString(CacheKeyConstant.diffMusicData);
      if (diffJson != null && diffJson.isNotEmpty) {
        final diffSong = await compute(_decodeDiffSong, diffJson);
        final latestRev =
            LargeCacheStore.revisionOf(CacheKeyConstant.diffMusicData);
        if (latestRev == expectedRev) {
          _cachedDiff = diffSong;
          _cachedRevision = latestRev;
        }
        return diffSong;
      }
    } catch (e) {
      debugPrint('读取本地缓存时出错: $e');
    }
    return null;
  }

  // 手动刷新缓存
  Future<void> refreshCache() async {
    await fetchAndUpdateDiffData(forceNetwork: true);
  }

  // 获取最后更新时间
  Future<int?> getLastUpdateTime() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_lastUpdateKey);
    } catch (e) {
      debugPrint('获取最后更新时间时出错: $e');
      return null;
    }
  }

  // 清除缓存
  Future<void> clearCache() async {
    invalidateCache();
    try {
      final prefs = await SharedPreferences.getInstance();
      await LargeCacheStore.remove(CacheKeyConstant.diffMusicData);
      await prefs.remove(_lastUpdateKey);
    } catch (e) {
      debugPrint('清除缓存时出错: $e');
    }
  }
}
