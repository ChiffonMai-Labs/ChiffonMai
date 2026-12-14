import 'package:flutter/foundation.dart' show visibleForTesting;
import 'dart:convert';
import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../constant/CacheTimestampConstant.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:my_first_flutter_app/utils/CurrentDataSourceNotifier.dart';
import '../../utils/CommunityProfileUtil.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/LargeCacheStore.dart';

class RatingRankListService {
  static int _cacheGeneration = 0;
  // 放开 100/500 名数量限制，全量获取榜单；版本号避免继续读旧截断缓存。
  static const _cacheVersion = 'v3';
  // 缓存有效期：从常量文件读取（分钟转秒）
  static int get _cacheExpirySeconds =>
      CacheTimestampConstant.rankingsCacheMinutes * 60;

  /// 测试专用：把排行榜请求打桩掉。
  ///
  /// 这几个接口都是**不读缓存**的（`rankingsCacheMinutes = -1`，见那个常量的注释），
  /// 所以 widget 测试里如果不打桩，页面永远停在"暂无排行数据"，
  /// 首行间距这类**几何**问题就完全量不出来（踩过一次）。
  /// 真机（debug/release）永远是 null。
  @visibleForTesting
  static Future<List<RankItem>> Function()? debugRankingsLoader;

  /// 未打桩时走真实网络。
  static Future<List<RankItem>> _fetch(String url) async {
    final stub = debugRankingsLoader;
    if (stub != null) return stub();
    final response = await ApiClient.get(
      Uri.parse(url),
      headers: {'Content-Type': 'application/json'},
      timeout: const Duration(seconds: 20),
    );
    if (response.statusCode == 200) {
      final result = await decodeJsonInBackground(response.body);
      if (result['success'] == true) {
        return _parseRankItems(result['data']);
      }
    }
    return <RankItem>[];
  }

  static String _totalCacheKey(bool excludeAnonymous) =>
      '${CacheKeyConstant.totalRankingsCache}_$_cacheVersion${excludeAnonymous ? '_nonanon' : ''}';

  static String _totalTimestampKey(bool excludeAnonymous) =>
      '${CacheKeyConstant.totalRankingsCacheTimestamp}_$_cacheVersion${excludeAnonymous ? '_nonanon' : ''}';

  // 获取总排行榜
  static Future<List<RankItem>> getTotalRankings({
    int? limit,
    bool excludeAnonymous = false,
  }) async {
    final cacheKey = _totalCacheKey(excludeAnonymous);
    final timestampKey = _totalTimestampKey(excludeAnonymous);
    // 先检查缓存
    final cachedData = await _getCachedRankings(cacheKey, timestampKey);
    if (cachedData != null) {
      return cachedData;
    }

    try {
      final params = <String, String>{
        if (limit != null) 'limit': '$limit',
        if (excludeAnonymous) 'excludeAnonymous': 'true',
      };
      final base = Uri.parse('${ApiUrls.RankingsBaseUrl}/total');
      final uri = params.isEmpty ? base : base.replace(queryParameters: params);
      final generation = _cacheGeneration;
      final items = await _fetch(uri.toString());
      if (items.isNotEmpty && generation == _cacheGeneration) {
        // 保存到缓存
        await _cacheRankings(items, cacheKey, timestampKey);
      }
      return items;
    } catch (e) {
      print('获取总排行榜失败: $e');
    }
    return [];
  }

  // 获取指定数据源的排行榜（水鱼 / 落雪 / AWMC NET）
  //
  // 原来 `getShuiyuRankings` 与 `getLuoxueRankings` 是两段**只差一个字面量与
  // 两个缓存键**的复制粘贴，加第三个源时必然漏改一处（AWMC 差点就漏了）。
  // 现在按 [source] 参数化，后端对应 `GET /api/rankings/<source.key>`。
  //
  // 注意：**不要**把 `total` 传进来 —— 总榜是跨源的，走 [getTotalRankings]。
  static Future<List<RankItem>> getSourceRankings(
    RefreshDataSource source, {
    int? limit,
    bool excludeAnonymous = false,
  }) async {
    final cacheKey = _cacheKeyOf(source, excludeAnonymous: excludeAnonymous);
    final cacheTimestampKey =
        _cacheTimestampKeyOf(source, excludeAnonymous: excludeAnonymous);

    // 先检查缓存
    final cachedData = await _getCachedRankings(cacheKey, cacheTimestampKey);
    if (cachedData != null) {
      return cachedData;
    }

    try {
      final params = <String, String>{
        if (limit != null) 'limit': '$limit',
        if (excludeAnonymous) 'excludeAnonymous': 'true',
      };
      final base = Uri.parse('${ApiUrls.RankingsBaseUrl}/${source.key}');
      final uri = params.isEmpty ? base : base.replace(queryParameters: params);
      final generation = _cacheGeneration;
      final items = await _fetch(uri.toString());
      if (items.isNotEmpty && generation == _cacheGeneration) {
        // 保存到缓存
        await _cacheRankings(items, cacheKey, cacheTimestampKey);
      }
      return items;
    } catch (e) {
      print('获取${source.displayName}排行榜失败: $e');
    }
    return [];
  }

  /// 数据源 → 排行榜缓存的键。三个源各一份，不能共用（否则切 Tab 会读到别的榜）。
  static String _cacheKeyOf(
    RefreshDataSource source, {
    bool excludeAnonymous = false,
  }) {
    final suffix = excludeAnonymous ? '_nonanon' : '';
    switch (source) {
      case RefreshDataSource.shuiyu:
        return '${CacheKeyConstant.shuiyuRankingsCache}_$_cacheVersion$suffix';
      case RefreshDataSource.luoxue:
        return '${CacheKeyConstant.luoxueRankingsCache}_$_cacheVersion$suffix';
      case RefreshDataSource.awmc:
        return '${CacheKeyConstant.awmcRankingsCache}_$_cacheVersion$suffix';
    }
  }

  static String _cacheTimestampKeyOf(
    RefreshDataSource source, {
    bool excludeAnonymous = false,
  }) {
    final suffix = excludeAnonymous ? '_nonanon' : '';
    switch (source) {
      case RefreshDataSource.shuiyu:
        return '${CacheKeyConstant.shuiyuRankingsCacheTimestamp}_$_cacheVersion$suffix';
      case RefreshDataSource.luoxue:
        return '${CacheKeyConstant.luoxueRankingsCacheTimestamp}_$_cacheVersion$suffix';
      case RefreshDataSource.awmc:
        return '${CacheKeyConstant.awmcRankingsCacheTimestamp}_$_cacheVersion$suffix';
    }
  }

  // 获取指定用户排名
  static Future<int?> getUserRank(
    String userId, {
    RefreshDataSource? source,
    bool excludeAnonymous = false,
  }) async {
    try {
      final params = <String, String>{
        if (source != null) 'source': source.key,
        if (excludeAnonymous) 'excludeAnonymous': 'true',
      };
      final base = Uri.parse(
          '${ApiUrls.RankingsBaseUrl}/user/${Uri.encodeComponent(userId)}');
      final uri = params.isEmpty ? base : base.replace(queryParameters: params);
      final response = await ApiClient.get(
        uri,
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          return result['rank'];
        }
      }
    } catch (e) {
      print('获取用户排名失败: $e');
    }
    return null;
  }

  // 获取指定用户详情
  static Future<RankItem?> getUserDetail(String userId) async {
    try {
      final response = await ApiClient.get(
        Uri.parse(
            '${ApiUrls.RankingsBaseUrl}/user/detail/${Uri.encodeComponent(userId)}'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final result = json.decode(response.body);
        if (result['success'] == true) {
          return RankItem.fromJson(result['data']);
        }
      }
    } catch (e) {
      print('获取用户详情失败: $e');
    }
    return null;
  }

  // 解析排行榜数据
  static List<RankItem> _parseRankItems(List<dynamic> data) {
    return data.map((item) => RankItem.fromJson(item)).toList();
  }

  // 计算并列排名
  static List<RankItem> calculateRankedPositions(List<RankItem> items) {
    if (items.isEmpty) return items;

    // 按总Rating降序排序（确保排序正确）
    List<RankItem> sortedItems = List.from(items)
      ..sort((a, b) => b.totalRating.compareTo(a.totalRating));

    // 计算并列排名
    for (int i = 0; i < sortedItems.length; i++) {
      if (i == 0) {
        sortedItems[i].rank = 1;
      } else {
        // 如果当前用户的Rating和上一个相同，则排名相同
        if (sortedItems[i].totalRating == sortedItems[i - 1].totalRating) {
          sortedItems[i].rank = sortedItems[i - 1].rank;
        } else {
          // 否则排名为当前位置+1（因为索引从0开始）
          sortedItems[i].rank = i + 1;
        }
      }
    }

    return sortedItems;
  }

  // 从缓存获取排行榜数据
  static Future<List<RankItem>?> _getCachedRankings(
      String cacheKey, String timestampKey) async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(timestampKey);

    // 检查缓存是否存在且未过期
    if (timestamp != null) {
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      if (now - timestamp < _cacheExpirySeconds) {
        final cachedJson = await LargeCacheStore.readString(cacheKey);
        if (cachedJson != null) {
          try {
            final List<dynamic> data = await decodeJsonInBackground(cachedJson);
            return data.map((item) => RankItem.fromJson(item)).toList();
          } catch (e) {
            print('解析缓存的排行榜数据失败: $e');
          }
        }
      }
    }
    return null;
  }

  // 保存排行榜数据到缓存
  static Future<void> _cacheRankings(
      List<RankItem> items, String cacheKey, String timestampKey) async {
    final generation = _cacheGeneration;
    final prefs = await SharedPreferences.getInstance();
    if (generation != _cacheGeneration) return;
    try {
      final jsonString = await encodeJsonInBackground(
          items.map((item) => item.toJson()).toList());
      await LargeCacheStore.writeString(cacheKey, jsonString);
      await prefs.setInt(
          timestampKey, DateTime.now().millisecondsSinceEpoch ~/ 1000);
    } catch (e) {
      print('保存排行榜缓存失败: $e');
    }
  }

  // 清除排行榜缓存（用于强制刷新）
  //
  // 按 [RefreshDataSource.values] 枚举清，不要再逐个手写 ——
  // 原来只清了 水鱼 / 落雪，加第三个源时必然漏（这次就是靠枚举兜住的）。
  static Future<void> clearRankingsCache() async {
    // 清理前发出的响应不能重新写回旧头像与资料。
    _cacheGeneration++;
    final prefs = await SharedPreferences.getInstance();
    await LargeCacheStore.remove(CacheKeyConstant.totalRankingsCache);
    await prefs.remove(CacheKeyConstant.totalRankingsCacheTimestamp);
    await LargeCacheStore.remove(_totalCacheKey(false));
    await prefs.remove(_totalTimestampKey(false));
    await LargeCacheStore.remove(_totalCacheKey(true));
    await prefs.remove(_totalTimestampKey(true));
    for (final source in RefreshDataSource.values) {
      await LargeCacheStore.remove(_cacheKeyOf(source));
      await prefs.remove(_cacheTimestampKeyOf(source));
      await LargeCacheStore.remove(_cacheKeyOf(source, excludeAnonymous: true));
      await prefs.remove(_cacheTimestampKeyOf(source, excludeAnonymous: true));
    }
  }
}

class RankItem {
  int rank;
  final String userId;
  final String dataSource;
  final String originalId;
  final String? nickname;
  final int totalRating;
  final int best35Rating;
  final int best15Rating;
  final String? updatedAt;
  final int avatarId;

  RankItem({
    this.rank = 0,
    required this.userId,
    required this.dataSource,
    required this.originalId,
    this.nickname,
    required this.totalRating,
    required this.best35Rating,
    required this.best15Rating,
    this.updatedAt,
    this.avatarId = CommunityProfileUtil.defaultAvatarId,
  });

  factory RankItem.fromJson(Map<String, dynamic> json) {
    return RankItem(
      rank: json['rank'] ?? 0,
      userId: json['userId'] ?? json['user_id'] ?? '',
      dataSource: json['dataSource'] ?? json['data_source'] ?? '',
      originalId: json['originalId'] ?? json['original_id'] ?? '',
      nickname: json['nickname'],
      totalRating: json['totalRating'] ?? json['total_rating'] ?? 0,
      best35Rating: json['best35Rating'] ?? json['best35_rating'] ?? 0,
      best15Rating: json['best15Rating'] ?? json['best15_rating'] ?? 0,
      updatedAt: json['updatedAt'] ?? json['updated_at'],
      avatarId: CommunityProfileUtil.avatarIdFromJson(json),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'rank': rank,
      'userId': userId,
      'dataSource': dataSource,
      'originalId': originalId,
      'nickname': nickname,
      'totalRating': totalRating,
      'best35Rating': best35Rating,
      'best15Rating': best15Rating,
      'updatedAt': updatedAt,
      'avatarId': avatarId,
    };
  }
}
