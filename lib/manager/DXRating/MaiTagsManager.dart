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

  // 内存缓存及对应时间戳、已建索引绑定的实体引用。
  MaiTagsEntity? _cachedTags;
  int? _cachedAtMs;
  MaiTagsEntity? _indexedEntity;
  Map<String, List<int>>? _cachedSongIdToTagIdsMap;
  Map<int, TagItem>? _cachedTagById;

  /// 快照实体更新（HTTP 200）时递增，便于详情页等订阅方刷新展示。
  final ValueNotifier<int> revision = ValueNotifier<int>(0);

  /// 单飞控制：避免并发重复请求生产快照或重复从磁盘解析。
  Future<bool>? _inflight;
  Future<MaiTagsEntity?>? _diskLoadInflight;

  static const String _tagsApiUrl = ApiUrls.TagDataApi;
  static const Duration _syncInterval = Duration(hours: 6);
  static const int _backgroundParseThreshold = 64 * 1024;

  /// 当前内存中的 DXRating 标签实体（若已加载）。
  MaiTagsEntity? get cachedTags => _cachedTags;

  @visibleForTesting
  int parseCountForTest = 0;
  @visibleForTesting
  Future<bool> Function({required bool useEtag})? fetcherForTest;
  @visibleForTesting
  int Function()? nowMsProviderForTest;

  int _nowMs() =>
      nowMsProviderForTest?.call() ?? DateTime.now().millisecondsSinceEpoch;

  @visibleForTesting
  void resetForTesting() {
    _cachedTags = null;
    _cachedAtMs = null;
    _indexedEntity = null;
    _cachedSongIdToTagIdsMap = null;
    _cachedTagById = null;
    _inflight = null;
    _diskLoadInflight = null;
    parseCountForTest = 0;
    fetcherForTest = null;
    nowMsProviderForTest = null;
  }

  @visibleForTesting
  void seedMemoryCacheForTest(
    MaiTagsEntity entity, {
    required int cachedAtMs,
  }) {
    _cachedTags = entity;
    _cachedAtMs = cachedAtMs;
    _indexedEntity = null;
    _cachedSongIdToTagIdsMap = null;
    _cachedTagById = null;
  }

  bool _isFresh(int? timestampMs, int nowMs) =>
      timestampMs != null && nowMs - timestampMs < _syncInterval.inMilliseconds;

  /// 顶层可传递给 isolate 的 JSON 解码与实体构建函数。
  static MaiTagsEntity? _parseEntityJson(String raw) {
    final decoded = json.decode(raw);
    if (decoded is! Map<String, dynamic>) return null;
    final entity = MaiTagsEntity.fromJson(decoded);
    return entity.tags.isEmpty ? null : entity;
  }

  Future<MaiTagsEntity?> _parseEntityInBackground(String raw) async {
    parseCountForTest++;
    if (raw.length < _backgroundParseThreshold) {
      return _parseEntityJson(raw);
    }
    return compute(_parseEntityJson, raw);
  }

  void _ensureIndexes(MaiTagsEntity entity) {
    if (identical(_indexedEntity, entity) &&
        _cachedSongIdToTagIdsMap != null &&
        _cachedTagById != null) {
      return;
    }
    _cachedSongIdToTagIdsMap = buildSongIdToTagIdsMap(entity);
    _cachedTagById = {for (final tag in entity.tags) tag.id: tag};
    _indexedEntity = entity;
  }

  /// 从生产环境公共快照接口拉取 DXRating 标签（支持 ETag / 304）。
  Future<bool> _fetchFromProduction({bool useEtag = true}) {
    return _inflight ??= (fetcherForTest != null
            ? fetcherForTest!(useEtag: useEtag)
            : _doFetchFromProduction(useEtag: useEtag))
        .whenComplete(() => _inflight = null);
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
      final nowMs = _nowMs();

      if (response.statusCode == 304 && hasCache) {
        await prefs.setInt(CacheKeyConstant.maiTagsCacheTimestamp, nowMs);
        _cachedAtMs = nowMs;
        debugPrint('DXRating 标签生产快照未变化（304），沿用本地缓存');
        return true;
      }

      if (response.statusCode != 200) {
        debugPrint('获取 DXRating 标签生产快照失败，状态码: ${response.statusCode}');
        return false;
      }

      // 强制使用 UTF-8 解码并移交后台 isolate 解析大 JSON，避免阻塞 UI 帧。
      final mainTagString = utf8.decode(response.bodyBytes);
      final entity = await _parseEntityInBackground(mainTagString);
      if (entity == null || entity.tags.isEmpty) {
        debugPrint('DXRating 标签生产快照格式无效或为空，保留原缓存');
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
      _cachedAtMs = nowMs;
      _indexedEntity = null;
      _cachedSongIdToTagIdsMap = null;
      _cachedTagById = null;
      revision.value++;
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
      final nowMs = _nowMs();
      if (hasCache && _isFresh(savedAt, nowMs)) {
        _cachedAtMs ??= savedAt;
        debugPrint('DXRating 标签本地缓存仍在有效期内，无需同步');
        return true;
      }
      return await _fetchFromProduction(useEtag: hasCache);
    } catch (e) {
      debugPrint('DXRating 标签数据初始化错误: $e');
      return false;
    }
  }

  Future<MaiTagsEntity?> _loadFromDiskOnce() {
    return _diskLoadInflight ??= () async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final cachedData = prefs.getString(CacheKeyConstant.maiTagsCache);
        if (cachedData == null || cachedData.isEmpty) return null;
        final savedAt = prefs.getInt(CacheKeyConstant.maiTagsCacheTimestamp);
        final entity = await _parseEntityInBackground(cachedData);
        if (entity != null && _cachedTags == null) {
          _cachedTags = entity;
          _cachedAtMs = savedAt;
          _indexedEntity = null;
          _cachedSongIdToTagIdsMap = null;
          _cachedTagById = null;
        }
        return _cachedTags ?? entity;
      } finally {
        _diskLoadInflight = null;
      }
    }();
  }

  /// 获取纯 DXRating 服务端标签数据（不含用户自定义标签）。
  ///
  /// 内存命中时同样校验 6 小时有效期；过期时先返回旧实体保证秒开，并在后台触发单飞校验。
  Future<MaiTagsEntity?> getServerTags() async {
    try {
      final memEntity = _cachedTags;
      if (memEntity != null) {
        final nowMs = _nowMs();
        if (!_isFresh(_cachedAtMs, nowMs)) {
          if (fetcherForTest != null) {
            unawaited(_fetchFromProduction(useEtag: true));
          } else {
            unawaited(initializeTags());
          }
        }
        return memEntity;
      }

      final diskEntity = await _loadFromDiskOnce();
      if (diskEntity != null) {
        if (!_isFresh(_cachedAtMs, _nowMs())) {
          if (fetcherForTest != null) {
            unawaited(_fetchFromProduction(useEtag: true));
          } else {
            unawaited(initializeTags());
          }
        }
        return diskEntity;
      }

      // 没有本地缓存时从生产快照接口拉取。
      await initializeTags();
      if (_cachedTags != null) {
        return _cachedTags;
      }
      return await _loadFromDiskOnce();
    } catch (e) {
      debugPrint('获取 DXRating 标签数据错误: $e');
      return _cachedTags;
    }
  }

  /// 复用已建索引按 `(songTitle, sheetType, sheetDifficulty)` O(1) 获取去重且保持原序的标签列表。
  List<TagItem> getTagsForChart(
    MaiTagsEntity entity, {
    required String songTitle,
    required String sheetType,
    required String sheetDifficulty,
  }) {
    _ensureIndexes(entity);
    final ids =
        _cachedSongIdToTagIdsMap?['$songTitle#$sheetType#$sheetDifficulty'];
    if (ids == null || ids.isEmpty) return const [];
    final tagById = _cachedTagById!;
    final seen = <int>{};
    final result = <TagItem>[];
    for (final tagId in ids) {
      if (!seen.add(tagId)) continue;
      final tag = tagById[tagId];
      if (tag != null) result.add(tag);
    }
    return result;
  }

  /// 构建 `曲名#sheetType#sheetDifficulty` → DXRating 标签 ID 列表映射。
  Future<Map<String, List<int>>> getSongIdToTagIdsMap() async {
    final entity = await getServerTags();
    if (entity == null) {
      return const {};
    }
    _ensureIndexes(entity);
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
