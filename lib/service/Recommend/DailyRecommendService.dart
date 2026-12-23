import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../entity/DivingFish/Song.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserBest50Manager.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../utils/ChartDifficulty.dart';
import '../Account/AccountStore.dart';
import '../Account/AccountSwitchService.dart';

/// 单条每日推荐结果，包含曲目本体及推荐的具体难度索引。
class DailyRecommendPick {
  final Song song;
  final int recommendedLevelIndex;
  final bool isUnplayed;

  const DailyRecommendPick({
    required this.song,
    required this.recommendedLevelIndex,
    required this.isUnplayed,
  });

  /// 安全读取推荐难度对应的定数，索引越界或定数无效时返回 null。
  double? get recommendedDs {
    if (recommendedLevelIndex < 0 || recommendedLevelIndex >= song.ds.length) {
      return null;
    }
    final value = song.ds[recommendedLevelIndex];
    return value > 0 ? value : null;
  }

  Map<String, dynamic> toJson() => {
        'song': song.toJson(),
        'levelIndex': recommendedLevelIndex,
        'isUnplayed': isUnplayed,
      };

  factory DailyRecommendPick.fromJson(Map<String, dynamic> json) {
    final song = Song.fromJson(json['song'] as Map<String, dynamic>);
    final rawIndex = (json['levelIndex'] as num?)?.toInt() ?? 0;
    final maxIndex = song.ds.isEmpty ? 0 : song.ds.length - 1;
    final levelIndex = rawIndex.clamp(0, maxIndex).toInt();
    return DailyRecommendPick(
      song: song,
      recommendedLevelIndex: levelIndex,
      isUnplayed: json['isUnplayed'] as bool? ?? false,
    );
  }
}

/// 每日推荐批次结果，携带是否基于用户总 Rating 匹配的定数区间元数据。
class DailyRecommendResult {
  final List<DailyRecommendPick> picks;
  final int? usedRating;
  final double? minDs;
  final double? maxDs;

  const DailyRecommendResult({
    required this.picks,
    this.usedRating,
    this.minDs,
    this.maxDs,
  });

  bool get isRatingMatched =>
      usedRating != null && minDs != null && maxDs != null;

  bool get isEmpty => picks.isEmpty;

  Map<String, dynamic> toJson() => {
        'version': DailyRecommendService.cacheVersion,
        'usedRating': usedRating,
        'minDs': minDs,
        'maxDs': maxDs,
        'picks': [for (final pick in picks) pick.toJson()],
      };

  static DailyRecommendResult? tryFromJson(Map<String, dynamic> json) {
    if ((json['version'] as num?)?.toInt() !=
        DailyRecommendService.cacheVersion) {
      return null;
    }
    final rawPicks = json['picks'];
    if (rawPicks is! List) return null;
    final picks = <DailyRecommendPick>[];
    for (final item in rawPicks) {
      if (item is Map<String, dynamic>) {
        picks.add(DailyRecommendPick.fromJson(item));
      } else if (item is Map) {
        picks.add(
          DailyRecommendPick.fromJson(Map<String, dynamic>.from(item)),
        );
      }
    }
    return DailyRecommendResult(
      picks: picks,
      usedRating: (json['usedRating'] as num?)?.toInt(),
      minDs: (json['minDs'] as num?)?.toDouble(),
      maxDs: (json['maxDs'] as num?)?.toDouble(),
    );
  }
}

/// 当日谱面推荐服务。
/// 每天推荐 4 首谱面：有缓存总 Rating 时匹配粗略定数范围，无用户数据时全随机。
class DailyRecommendService {
  static final DailyRecommendService _instance =
      DailyRecommendService._internal();
  factory DailyRecommendService() => _instance;
  DailyRecommendService._internal();

  static const int cacheVersion = 2;
  static const int defaultRecommendCount = 4;
  static const double _ratingDivisor = 22.4 * 50;
  static const String _cacheKey = 'daily_recommend_cache';
  static const String _cacheDateKey = 'daily_recommend_date';

  /// 根据总 Rating 推算粗略定数范围；无有效 Rating 时返回 null 以触发全随机。
  static ({double minDs, double maxDs})? calculateDsRangeForRating(
    int? rating,
  ) {
    if (rating == null || rating <= 0) return null;
    final baseDs = ((rating / _ratingDivisor) * 10).roundToDouble() / 10;
    final minDs = (((baseDs - 0.8) * 10).roundToDouble() / 10)
        .clamp(1.0, 14.0)
        .toDouble();
    final maxDs = (((baseDs + 0.7) * 10).roundToDouble() / 10)
        .clamp(2.5, 15.0)
        .toDouble();
    return (minDs: minDs, maxDs: maxDs);
  }

  /// 纯筛选核心：根据是否有有效 Rating 执行定数范围优先或全随机抽取。
  static DailyRecommendResult selectRecommendations({
    required List<Song> allSongs,
    required Set<String> playedKeys,
    required int? userRating,
    required Random random,
    Set<String> excludeSongIds = const {},
    int count = defaultRecommendCount,
  }) {
    if (count <= 0 || allSongs.isEmpty) {
      return const DailyRecommendResult(picks: []);
    }

    final dsRange = calculateDsRangeForRating(userRating);
    final baseCandidates = allSongs.where((song) {
      if (_isMaidataSong(song)) return false;
      return song.ds.any((value) => value > 0);
    }).toList();

    if (baseCandidates.isEmpty) {
      return const DailyRecommendResult(picks: []);
    }

    if (dsRange == null) {
      // 无缓存用户数据或总 Rating 无效时：歌曲与有效难度全部随机（若有已玩记录仍优先未玩难度）。
      final randomPool = <DailyRecommendPick>[];
      for (final song in baseCandidates) {
        final validLevels = <int>[
          for (var i = 0; i < song.ds.length; i++)
            if (song.ds[i] > 0) i,
        ];
        if (validLevels.isEmpty) continue;
        final unplayedLevels = [
          for (final i in validLevels)
            if (!playedKeys.contains('${song.id}_$i')) i,
        ];
        final pool = unplayedLevels.isNotEmpty ? unplayedLevels : validLevels;
        final chosen = pool[random.nextInt(pool.length)];
        randomPool.add(DailyRecommendPick(
          song: song,
          recommendedLevelIndex: chosen,
          isUnplayed: unplayedLevels.isNotEmpty,
        ));
      }
      final picks = <DailyRecommendPick>[];
      final usedIds = <String>{};
      _pickFromPool(
        candidates: randomPool,
        needed: count,
        random: random,
        excludeSongIds: excludeSongIds,
        usedIds: usedIds,
        output: picks,
      );
      return DailyRecommendResult(picks: picks);
    }

    // 有 Rating 匹配时排除 6 位 ID 与宴会场谱面，避免异常定数干扰范围推荐。
    final matchedSongs = baseCandidates.where((song) {
      return song.id.length < 6 && song.type != ChartDifficulty.utageLabel;
    }).toList();
    if (matchedSongs.isEmpty) {
      return DailyRecommendResult(
        picks: const [],
        usedRating: userRating,
        minDs: dsRange.minDs,
        maxDs: dsRange.maxDs,
      );
    }

    final tier1Unplayed = <DailyRecommendPick>[];
    final tier2Played = <DailyRecommendPick>[];
    final tier3Closest = <({DailyRecommendPick pick, double distance})>[];
    const eps = 1e-6;

    for (final song in matchedSongs) {
      final inRangeUnplayed = <int>[];
      final inRangePlayed = <int>[];
      int? closestLevel;
      var closestDistance = double.infinity;
      var closestUnplayed = false;

      for (var i = 0; i < song.ds.length; i++) {
        final ds = song.ds[i];
        if (ds <= 0) continue;
        final unplayed = !playedKeys.contains('${song.id}_$i');
        if (ds >= dsRange.minDs - eps && ds <= dsRange.maxDs + eps) {
          if (unplayed) {
            inRangeUnplayed.add(i);
          } else {
            inRangePlayed.add(i);
          }
        }
        final distance = ds < dsRange.minDs
            ? dsRange.minDs - ds
            : ds > dsRange.maxDs
                ? ds - dsRange.maxDs
                : 0.0;
        final isBetterDistance = distance < closestDistance - eps;
        final isTiePreferUnplayed =
            (distance - closestDistance).abs() <= eps &&
                unplayed &&
                !closestUnplayed;
        if (isBetterDistance || isTiePreferUnplayed) {
          closestDistance = distance;
          closestLevel = i;
          closestUnplayed = unplayed;
        }
      }

      if (inRangeUnplayed.isNotEmpty) {
        final chosen = inRangeUnplayed[random.nextInt(inRangeUnplayed.length)];
        tier1Unplayed.add(DailyRecommendPick(
          song: song,
          recommendedLevelIndex: chosen,
          isUnplayed: true,
        ));
      } else if (inRangePlayed.isNotEmpty) {
        final chosen = inRangePlayed[random.nextInt(inRangePlayed.length)];
        tier2Played.add(DailyRecommendPick(
          song: song,
          recommendedLevelIndex: chosen,
          isUnplayed: false,
        ));
      }

      if (closestLevel != null) {
        tier3Closest.add((
          pick: DailyRecommendPick(
            song: song,
            recommendedLevelIndex: closestLevel,
            isUnplayed: closestUnplayed,
          ),
          distance: closestDistance,
        ));
      }
    }

    final picks = <DailyRecommendPick>[];
    final usedIds = <String>{};

    // Tier 1：定数区间内的未玩过难度。
    _pickFromPool(
      candidates: tier1Unplayed,
      needed: count,
      random: random,
      excludeSongIds: excludeSongIds,
      usedIds: usedIds,
      output: picks,
    );

    // Tier 2：不足时从定数区间内已玩过难度补充。
    if (picks.length < count) {
      _pickFromPool(
        candidates: tier2Played,
        needed: count,
        random: random,
        excludeSongIds: excludeSongIds,
        usedIds: usedIds,
        output: picks,
      );
    }

    // Tier 3：曲库过小时按距离区间由近到远兜底，同距离内随机打散。
    if (picks.length < count && tier3Closest.isNotEmpty) {
      tier3Closest.shuffle(random);
      tier3Closest.sort((a, b) => a.distance.compareTo(b.distance));
      final sortedFallback = [for (final item in tier3Closest) item.pick];
      _pickOrderedFallback(
        candidates: sortedFallback,
        needed: count,
        excludeSongIds: excludeSongIds,
        usedIds: usedIds,
        output: picks,
      );
    }

    return DailyRecommendResult(
      picks: picks,
      usedRating: userRating,
      minDs: dsRange.minDs,
      maxDs: dsRange.maxDs,
    );
  }

  static void _pickFromPool({
    required List<DailyRecommendPick> candidates,
    required int needed,
    required Random random,
    required Set<String> excludeSongIds,
    required Set<String> usedIds,
    required List<DailyRecommendPick> output,
  }) {
    if (output.length >= needed || candidates.isEmpty) return;
    final fresh = <DailyRecommendPick>[];
    final repeated = <DailyRecommendPick>[];
    for (final candidate in candidates) {
      if (usedIds.contains(candidate.song.id)) continue;
      if (excludeSongIds.contains(candidate.song.id)) {
        repeated.add(candidate);
      } else {
        fresh.add(candidate);
      }
    }
    fresh.shuffle(random);
    repeated.shuffle(random);
    for (final candidate in [...fresh, ...repeated]) {
      if (output.length >= needed) break;
      if (usedIds.add(candidate.song.id)) {
        output.add(candidate);
      }
    }
  }

  static void _pickOrderedFallback({
    required List<DailyRecommendPick> candidates,
    required int needed,
    required Set<String> excludeSongIds,
    required Set<String> usedIds,
    required List<DailyRecommendPick> output,
  }) {
    if (output.length >= needed || candidates.isEmpty) return;
    final repeated = <DailyRecommendPick>[];
    for (final candidate in candidates) {
      if (output.length >= needed) break;
      if (usedIds.contains(candidate.song.id)) continue;
      if (excludeSongIds.contains(candidate.song.id)) {
        repeated.add(candidate);
      } else if (usedIds.add(candidate.song.id)) {
        output.add(candidate);
      }
    }
    for (final candidate in repeated) {
      if (output.length >= needed) break;
      if (usedIds.add(candidate.song.id)) {
        output.add(candidate);
      }
    }
  }

  /// 获取带定数范围与推荐难度的完整每日推荐结果。
  Future<DailyRecommendResult> getDailyRecommendResult({
    bool forceRefresh = false,
    Set<String> excludeSongIds = const {},
  }) async {
    final revision = AccountSwitchService.revision;
    if (AccountSwitchService.isBusy) {
      return const DailyRecommendResult(picks: []);
    }
    final accountKey = await AccountStore.accountKey();
    final todayStr = _getTodayDateString();
    final userContext = await _resolveCachedUserContext();

    // 非强制刷新时校验缓存版本及当前用户 Rating 是否变化（同步数据后立即重建）。
    if (!forceRefresh) {
      final cached = await _getCachedResult(todayStr, accountKey);
      if (cached != null &&
          !cached.isEmpty &&
          cached.usedRating == userContext.rating) {
        debugPrint('DailyRecommend: 使用 v2 缓存 ($todayStr)');
        return cached;
      }
    }

    debugPrint(
      'DailyRecommend: 生成推荐 ($todayStr, rating=${userContext.rating}, forceRefresh=$forceRefresh)',
    );

    final allSongs = await MaimaiMusicDataManager().getCachedSongs() ?? [];
    if (allSongs.isEmpty) {
      debugPrint('DailyRecommend: 曲库为空');
      return const DailyRecommendResult(picks: []);
    }

    final qq = await _getUserQQ();
    // 首次每日生成保持稳定种子；用户点击「换一批」时使用真随机避免返回同一批。
    final random = forceRefresh
        ? Random()
        : Random(todayStr.hashCode ^ qq.hashCode ^ (userContext.rating ?? 0));

    final result = selectRecommendations(
      allSongs: allSongs,
      playedKeys: _buildPlayedKeys(userContext.records),
      userRating: userContext.rating,
      random: random,
      excludeSongIds: forceRefresh ? excludeSongIds : const {},
      count: defaultRecommendCount,
    );

    if (revision != AccountSwitchService.revision ||
        accountKey != await AccountStore.accountKey()) {
      return getDailyRecommendResult(
        forceRefresh: forceRefresh,
        excludeSongIds: excludeSongIds,
      );
    }
    await _cacheResult(todayStr, result, accountKey);
    return result;
  }

  /// 向后兼容接口：返回今日推荐曲目列表。
  Future<List<Song>> getDailyRecommendations({
    bool forceRefresh = false,
  }) async {
    final result = await getDailyRecommendResult(forceRefresh: forceRefresh);
    return [for (final pick in result.picks) pick.song];
  }

  /// 读取已缓存的游玩记录与总 Rating（兼容水鱼 Best50 缓存与落雪实时计算口径）。
  Future<({Object? records, int? rating})>
      _resolveCachedUserContext() async {
    Object? records;
    var rating = 0;

    try {
      final userData = await UserPlayDataManager().getCachedUserPlayData();
      if (userData != null) {
        rating = (userData['rating'] as num?)?.toInt() ?? 0;
        records = userData['records'];
      }
    } catch (e) {
      debugPrint('DailyRecommend: 获取用户游玩缓存失败，按空记录处理: $e');
    }

    if (rating <= 0) {
      try {
        final best50 = await UserBest50Manager().getBest50ForDisplay();
        rating = (best50?['rating'] as num?)?.toInt() ?? 0;
      } catch (e) {
        debugPrint('DailyRecommend: 获取 Best50 总 Rating 失败: $e');
      }
    }

    return (records: records, rating: rating > 0 ? rating : null);
  }

  // 只有需要重新生成推荐时才遍历成绩，缓存命中时跳过。
  static Set<String> _buildPlayedKeys(Object? records) {
    if (records is! List) return const {};
    final playedKeys = <String>{};
    for (final record in records) {
      if (record is! Map) continue;
      final songId = record['song_id']?.toString() ?? '';
      final levelIndex = record['level_index']?.toString() ?? '';
      if (songId.isNotEmpty) playedKeys.add('${songId}_$levelIndex');
    }
    return playedKeys;
  }

  /// 是否为 maidata 导入曲目或额外扩展曲目。
  static bool _isMaidataSong(Song song) {
    try {
      final cids = song.cids;
      if (cids.isNotEmpty && cids.every((cid) => cid == 0)) return true;
      if (song.isExtra) return true;
      return false;
    } catch (_) {
      return false;
    }
  }

  /// 获取今日日期字符串。
  String _getTodayDateString() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  /// 读取 v2 缓存；旧版 List 格式自动返回 null 触发重建。
  Future<DailyRecommendResult?> _getCachedResult(
    String dateStr,
    String accountKey,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedDate = prefs.getString('${_cacheDateKey}_$accountKey');
      if (cachedDate != dateStr) return null;

      final jsonStr = prefs.getString('${_cacheKey}_$accountKey');
      if (jsonStr == null || jsonStr.isEmpty) return null;

      final decoded = json.decode(jsonStr);
      if (decoded is! Map) return null;
      return DailyRecommendResult.tryFromJson(
        Map<String, dynamic>.from(decoded),
      );
    } catch (e) {
      debugPrint('DailyRecommend: 读取缓存失败: $e');
      return null;
    }
  }

  /// 写入 v2 推荐缓存。
  Future<void> _cacheResult(
    String dateStr,
    DailyRecommendResult result,
    String accountKey,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '${_cacheKey}_$accountKey',
        json.encode(result.toJson()),
      );
      await prefs.setString('${_cacheDateKey}_$accountKey', dateStr);
    } catch (e) {
      debugPrint('DailyRecommend: 缓存失败: $e');
    }
  }

  /// 获取用户 QQ 用于稳定种子。
  Future<String> _getUserQQ() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('cachedQQ') ?? '';
    } catch (_) {
      return '';
    }
  }
}
