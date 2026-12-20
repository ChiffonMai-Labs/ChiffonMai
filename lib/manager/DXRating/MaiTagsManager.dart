import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:my_first_flutter_app/entity/DXRating/MaiTagsModel.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constant/CacheKeyConstant.dart';

/// DXRating 谱面标签管理器（读取生产环境定时拉取的公共快照，仅管理纯 DXRating 标签，不混入用户自定义标签）。
class MaiTagsManager {
  static final MaiTagsManager _instance = MaiTagsManager._internal();
  factory MaiTagsManager() => _instance;
  MaiTagsManager._internal();

  // 内存缓存，避免每次调用都从 SharedPreferences 解析 JSON。
  MaiTagsEntity? _cachedTags;
  Map<String, List<int>>? _cachedSongIdToTagIdsMap;

  /// 单飞控制：避免并发重复请求生产快照。
  Future<bool>? _inflight;

  static const String _tagsApiUrl = ApiUrls.TagDataApi;
  static const Duration _syncInterval = Duration(hours: 6);

  bool _isFresh(int? timestampMs, int nowMs) =>
      timestampMs != null && nowMs - timestampMs < _syncInterval.inMilliseconds;

  /// 从生产环境公共快照接口拉取 DXRating 标签（支持 ETag / 304）。
  Future<bool> _fetchFromProduction({bool useEtag = true}) {
    return _inflight ??= _doFetchFromProduction(useEtag: useEtag).whenComplete(
      () => _inflight = null,
    );
  }

  Future<bool> _doFetchFromProduction({required bool useEtag}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final existingCache = prefs.getString(CacheKeyConstant.maiTagsCache);
      final hasCache = existingCache != null && existingCache.isNotEmpty;
      final savedEtag = prefs.getString(CacheKeyConstant.maiTagsCacheEtag);
      final headers = <String, String>{
        if (useEtag && hasCache && savedEtag != null && savedEtag.isNotEmpty)
          'If-None-Match': savedEtag,
      };

      final response = await ApiClient.get(
        Uri.parse(_tagsApiUrl),
        headers: headers.isEmpty ? null : headers,
        timeout: const Duration(seconds: 20),
      );
      final nowMs = DateTime.now().millisecondsSinceEpoch;

      if (response.statusCode == 304 && hasCache) {
        await prefs.setInt(CacheKeyConstant.maiTagsCacheTimestamp, nowMs);
        debugPrint('DXRating 标签生产快照未变化（304），沿用本地缓存');
        return true;
      }

      if (response.statusCode != 200) {
        debugPrint('获取 DXRating 标签生产快照失败，状态码: ${response.statusCode}');
        return false;
      }

      // 强制使用 UTF-8 解码，避免日文与中文标签乱码。
      final mainTagString = utf8.decode(response.bodyBytes);
      final decoded = json.decode(mainTagString);
      if (decoded is! Map<String, dynamic>) {
        debugPrint('DXRating 标签生产快照格式无效，保留原缓存');
        return false;
      }
      final entity = MaiTagsEntity.fromJson(decoded);
      if (entity.tags.isEmpty) {
        debugPrint('DXRating 标签生产快照为空，保留原缓存');
        return false;
      }

      await prefs.setString(CacheKeyConstant.maiTagsCache, mainTagString);
      await prefs.setInt(CacheKeyConstant.maiTagsCacheTimestamp, nowMs);
      final nextEtag = response.headers['etag'];
      if (nextEtag != null && nextEtag.isNotEmpty) {
        await prefs.setString(CacheKeyConstant.maiTagsCacheEtag, nextEtag);
      } else {
        await prefs.remove(CacheKeyConstant.maiTagsCacheEtag);
      }

      _cachedTags = entity;
      _cachedSongIdToTagIdsMap = null;
      debugPrint('刷新 DXRating 标签生产快照成功（${entity.tags.length} 个标签）');
      return true;
    } catch (e) {
      debugPrint('获取 DXRating 标签生产快照错误: $e');
      return false;
    }
  }

  /// 初始化标签缓存；本地缓存未满 6 小时直接复用，否则通过生产快照（含 ETag 304）同步。
  Future<bool> initializeTags() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(CacheKeyConstant.maiTagsCache);
      final hasCache = cachedData != null && cachedData.isNotEmpty;
      final savedAt = prefs.getInt(CacheKeyConstant.maiTagsCacheTimestamp);
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      if (hasCache && _isFresh(savedAt, nowMs)) {
        debugPrint('DXRating 标签本地缓存仍在有效期内，无需同步');
        return true;
      }
      return await _fetchFromProduction(useEtag: hasCache);
    } catch (e) {
      debugPrint('DXRating 标签数据初始化错误: $e');
      return false;
    }
  }

  /// 获取纯 DXRating 服务端标签数据（不含用户自定义标签）。
  Future<MaiTagsEntity?> getServerTags() async {
    try {
      if (_cachedTags != null) {
        return _cachedTags;
      }

      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(CacheKeyConstant.maiTagsCache);
      if (cachedData != null && cachedData.isNotEmpty) {
        final mainTagJson = json.decode(cachedData) as Map<String, dynamic>;
        _cachedTags = MaiTagsEntity.fromJson(mainTagJson);
        final savedAt = prefs.getInt(CacheKeyConstant.maiTagsCacheTimestamp);
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        if (!_isFresh(savedAt, nowMs)) {
          // 旧缓存先返回保证秒开，后台静默校验生产快照是否有更新。
          unawaited(initializeTags());
        }
        return _cachedTags;
      }

      // 没有本地缓存时从生产快照接口拉取。
      await initializeTags();
      if (_cachedTags != null) {
        return _cachedTags;
      }
      final updatedData = prefs.getString(CacheKeyConstant.maiTagsCache);
      if (updatedData != null && updatedData.isNotEmpty) {
        final mainTagJson = json.decode(updatedData) as Map<String, dynamic>;
        _cachedTags = MaiTagsEntity.fromJson(mainTagJson);
        return _cachedTags;
      }

      return null;
    } catch (e) {
      debugPrint('获取 DXRating 标签数据错误: $e');
      return null;
    }
  }

  /// 构建 `曲名#sheetType#sheetDifficulty` → DXRating 标签 ID 列表映射。
  Future<Map<String, List<int>>> getSongIdToTagIdsMap() async {
    final entity = await getServerTags();
    if (_cachedSongIdToTagIdsMap != null) {
      return _cachedSongIdToTagIdsMap!;
    }
    if (entity == null) {
      return const {};
    }
    _cachedSongIdToTagIdsMap = buildSongIdToTagIdsMap(entity);
    return _cachedSongIdToTagIdsMap!;
  }

  /// 检查本地是否存在 DXRating 标签缓存。
  Future<bool> hasCachedData() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedData = prefs.getString(CacheKeyConstant.maiTagsCache);
    return cachedData != null && cachedData.isNotEmpty;
  }

  /// 手动刷新 DXRating 标签缓存（带 ETag 校验，生产快照未变时回 304）。
  Future<bool> refreshCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedData = prefs.getString(CacheKeyConstant.maiTagsCache);
      final hasCache = cachedData != null && cachedData.isNotEmpty;
      return await _fetchFromProduction(useEtag: hasCache);
    } catch (e) {
      debugPrint('手动刷新 DXRating 标签缓存错误: $e');
      return false;
    }
  }

  /// 根据实体构建 `曲名#sheetType#sheetDifficulty` → 标签 ID 列表映射。
  Map<String, List<int>> buildSongIdToTagIdsMap(MaiTagsEntity maiTagsEntity) {
    final songIdToTagIdsMap = <String, List<int>>{};
    for (final tagSong in maiTagsEntity.tagSongs) {
      final songKey =
          '${tagSong.songId}#${tagSong.sheetType}#${tagSong.sheetDifficulty}';
      (songIdToTagIdsMap[songKey] ??= []).add(tagSong.tagId);
    }
    return songIdToTagIdsMap;
  }
}
