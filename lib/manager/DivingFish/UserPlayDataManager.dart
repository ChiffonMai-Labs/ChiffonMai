import 'dart:async';
import '../../service/Community/PlayerExperienceService.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import '../../service/History/ChartHistoryStore.dart';
import '../../service/History/ScoreImprovementCore.dart';
import '../../service/History/ScoreChangeSummary.dart';
import '../../utils/DivingFishMaskStatus.dart';
import 'ProberException.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/QuotaRetryHint.dart';
import '../../service/Account/AccountSwitchService.dart';
import 'MaimaiMusicDataManager.dart';
import 'UserBest50Manager.dart';
import 'DivingFishOAuthManager.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/LargeCacheStore.dart';

class UserPlayDataManager {
  // 单例模式
  static final UserPlayDataManager _instance = UserPlayDataManager._internal();
  factory UserPlayDataManager() => _instance;
  UserPlayDataManager._internal();

  // 缓存时间戳键
  static const String _lastUpdateKey = 'user_play_data_last_update';

  // API 地址
  static const String _apiUrl = ApiUrls.UserPlayDataApi;

  Map<String, dynamic>? _cachedData;
  int _generation = 0;
  int? _loadRevision;
  int _cachedRevision = -1;
  Future<Map<String, dynamic>?>? _loadFuture;
  Map<String, Map<String, dynamic>>? _recordIndex;

  /// 只读内存快照引用（仅在确定调用方不修改内容时用于身份比对）。
  Map<String, dynamic>? get cachedData {
    if (_cachedData == null ||
        _cachedRevision !=
            LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData)) {
      return null;
    }
    return _cachedData;
  }

  /// 丢弃内存里的游玩数据缓存与单曲索引。
  void invalidateCache() {
    _generation++;
    _loadFuture = null;
    _loadRevision = null;
    _cachedData = null;
    _cachedRevision = -1;
    _recordIndex = null;
  }

  void _setCachedData(Map<String, dynamic>? data, int revision) {
    _cachedData = data;
    _cachedRevision = data == null ? -1 : revision;
    _recordIndex = null;
  }

  Map<String, Map<String, dynamic>> _ensureRecordIndex() {
    final existing = _recordIndex;
    if (existing != null) return existing;
    final index = <String, Map<String, dynamic>>{};
    final records = _cachedData?['records'];
    if (records is List) {
      for (final item in records) {
        if (item is Map<String, dynamic>) {
          final key = '${item['song_id']}_${item['level_index']}';
          index.putIfAbsent(key, () => item);
        } else if (item is Map) {
          final map = Map<String, dynamic>.from(item);
          final key = '${map['song_id']}_${map['level_index']}';
          index.putIfAbsent(key, () => map);
        }
      }
    }
    return _recordIndex = index;
  }

  /// O(1) 查询当前内存缓存中指定曲目与难度的首条游玩记录。
  Map<String, dynamic>? findRecordSync(String songId, int levelIndex) {
    if (cachedData == null) return null;
    return _ensureRecordIndex()['${songId}_$levelIndex'];
  }

  /// 更新已缓存游玩数据中的昵称与总 Rating 字段，避免同步 decode + encode。
  /// 返回更新后的记录总数，供调用方记录历史点。
  Future<int> updateCachedProfileFields({
    required int rating,
    required String nickname,
  }) async {
    final existing = await getCachedUserPlayData();
    if (existing == null) return 0;
    final updated = Map<String, dynamic>.from(existing)
      ..['rating'] = rating
      ..['nickname'] = nickname;
    final encoded = await encodeJsonInBackground(updated);
    await LargeCacheStore.writeString(CacheKeyConstant.userPlayData, encoded);
    _setCachedData(
      updated,
      LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData),
    );
    return (updated['records'] as List?)?.length ?? 0;
  }

  // 从 API 获取用户游玩数据（经后端 OAuth 代理，后端自动换票并代理水鱼 /player/records）
  Future<Map<String, dynamic>?> fetchUserPlayData(
    String qq,
  ) async {
    try {
      // 构建 API URL
      final url = Uri.parse('$_apiUrl?qq=$qq');
      final headers = await DivingFishOAuthManager.authHeaders(expectedQq: qq);

      // 发送 GET 请求（ApiClient 会自动附加 x-prober-key 头）
      final response = await ApiClient.get(
        url,
        headers: headers.isEmpty ? null : headers,
      );

      if (response.statusCode == 200) {
        // 水鱼 /player/records 的返回结构不固定：可能是直接数组，也可能是
        // 代理包装的 { records, additional_rating } 或 { success, data: ... }。
        // 统一归一化为 { records: [...], additional_rating }，避免下游读到空 records。
        final dynamic decoded = await decodeJsonInBackground(response.body);
        final data = _normalizeRecords(decoded);
        if (data == null) {
          if (decoded is Map<String, dynamic>) {
            debugPrint(
                '水鱼成绩接口返回未知结构: ${decoded['message'] ?? decoded['error'] ?? decoded['code'] ?? decoded}');
          } else {
            debugPrint('水鱼成绩接口返回未知结构: ${decoded.runtimeType}');
          }
          return null;
        }

        debugPrint('成功从 API 获取用户游玩数据');
        return data;
      } else {
        _throwOnProberError(response);
        debugPrint('API 请求失败，状态码: ${response.statusCode}');
        return null;
      }
    } on ProberException {
      rethrow;
    } catch (e) {
      debugPrint('获取用户游玩数据时出错: $e');
      return null;
    }
  }

  // 归一化水鱼 /player/records 返回结构，统一为 { records: [...], additional_rating }。
  // 支持的直接形态：
  //   List                          -> { records: list }
  //   { records: [...] }            -> 原样返回
  //   { additional_rating, records }-> 原样返回
  // 后端 chiffonmai.cloud 代理包装形态：
  //   { success, data: [...] }                     -> 解包 data 为 records
  //   { success, data: { records: [...], ... } }   -> 解包 data.records
  Map<String, dynamic>? _normalizeRecords(dynamic decoded) {
    if (decoded is List) {
      return {'records': decoded, 'additional_rating': 0};
    }
    if (decoded is Map<String, dynamic>) {
      // 已是 { records } 形态
      final records = decoded['records'];
      if (records is List) {
        final normalized = Map<String, dynamic>.from(decoded);
        normalized['records'] = records;
        return normalized;
      }
      // 代理包装 { success, data: ... }
      final data = decoded['data'];
      if (data is List) {
        return {
          'records': data,
          'additional_rating': decoded['additional_rating'] ?? 0,
        };
      }
      if (data is Map<String, dynamic>) {
        final innerRecords = data['records'];
        if (innerRecords is List) {
          final normalized = Map<String, dynamic>.from(data);
          if (decoded['additional_rating'] != null) {
            normalized['additional_rating'] = decoded['additional_rating'];
          }
          return normalized;
        }
      }
    }
    return null;
  }

  // 将后端 OAuth 代理的错误码转为可区分的异常
  void _throwOnProberError(http.Response response) {
    Map<String, dynamic> body = {};
    try {
      body = json.decode(response.body) as Map<String, dynamic>;
    } catch (_) {}

    final code = (body['code'] ?? '').toString();
    switch (response.statusCode) {
      case 401:
        if (code == 'CONSENT_REQUIRED') throw ProberException.consentRequired();
        throw ProberException.unauthorized();
      case 403:
        throw ProberException.forbidden();
      case 429:
        throw ProberException.quotaExceeded(
            retryHint: quotaRetryHint(response.body));
    }
  }

  // 从缓存获取用户游玩数据
  Future<Map<String, dynamic>?> getCachedUserPlayData() async {
    final currentRevision =
        LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData);
    if (_cachedData != null && _cachedRevision == currentRevision) {
      return _cachedData;
    }
    final inFlight = _loadFuture;
    if (inFlight != null && _loadRevision == currentRevision) return inFlight;

    _loadRevision = currentRevision;
    final future = _loadCachedUserPlayData(currentRevision, _generation);
    _loadFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_loadFuture, future)) {
        _loadFuture = null;
      }
    }
  }

  Future<Map<String, dynamic>?> _loadCachedUserPlayData(
      int expectedRevision, int generation) async {
    try {
      final jsonString =
          await LargeCacheStore.readString(CacheKeyConstant.userPlayData);

      if (jsonString != null && jsonString.isNotEmpty) {
        final decoded = await decodeJsonInBackground(jsonString);
        if (decoded is Map &&
            generation == _generation &&
            expectedRevision ==
                LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData)) {
          final data = decoded is Map<String, dynamic>
              ? decoded
              : Map<String, dynamic>.from(decoded);
          _setCachedData(data, expectedRevision);
          return data;
        }
      }
      return null;
    } catch (e) {
      debugPrint('从缓存获取用户游玩数据时出错: $e');
      return null;
    }
  }

  /// 查询本身只返回数据；只有持有刷新事务的调用方才能提交自己的成绩。
  Future<void> storeFetchedData(
    Map<String, dynamic> data, {
    required RefreshDataSource source,
    required String accountId,
  }) async {
    AccountSwitchService.requireRefresh(source);
    final prefs = await SharedPreferences.getInstance();
    // 换账号时活动槽已清理；只有身份标记吻合才将旧缓存用作升级后的首次基线。
    Map<String, dynamic>? previousData;
    if (prefs.getString(source.userIdCacheKey) == '${source.key}:$accountId') {
      previousData = await getCachedUserPlayData();
    }
    var maxScores = <String, int>{};
    try {
      final songs = await MaimaiMusicDataManager().getCachedSongs();
      maxScores = maxDxScoresFromSongs(songs ?? const []);
    } catch (error) {
      debugPrint('[History] 物量暂不可用，星数保留未知：$error');
    }
    final encoded = await encodeJsonInBackground(data);
    await LargeCacheStore.writeString(CacheKeyConstant.userPlayData, encoded);
    _setCachedData(
      data,
      LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData),
    );
    final updateKey = source == RefreshDataSource.awmc
        ? 'awmc_net_user_play_data_last_update'
        : _lastUpdateKey;
    await prefs.setInt(updateKey, DateTime.now().millisecondsSinceEpoch);
    await LargeCacheStore.remove(CacheKeyConstant.recommendationResults);
    if (source == RefreshDataSource.shuiyu) {
      await DivingFishMaskStatus.instance.load();
    }
    final diff = await ChartHistoryStore.instance.recordChartSnapshot(data,
        sourceKey: source.key,
        accountId: accountId,
        reason: 'refresh',
        previousUserData: previousData,
        maxScores: maxScores,
        masked: source == RefreshDataSource.shuiyu &&
            DivingFishMaskStatus.instance.value);
    // 只交出原始数据，Best50 对比等刷新结束后再算，不拖慢刷新。
    PendingScoreChange.latest = diff == null
        ? null
        : PendingScoreChange(
            accountKey: await ChartHistoryStore.storageKey(
                sourceKey: source.key, accountId: accountId),
            diff: diff,
            previousData: previousData,
            data: data,
          );
    UserBest50Manager.dataRevision.value++;
    unawaited(PlayerExperienceService.instance.refreshed(
      '${source.key}:$accountId'));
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
}
