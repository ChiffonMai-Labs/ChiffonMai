import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'dart:convert';
import '../../l10n/AppMessages.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/CommunityProfileUtil.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/SongFilterUtil.dart';
import '../Community/PlayerExperienceService.dart';
import 'RankingUploadGuard.dart';

enum RankingType {
  achievementRate,
  dxScore,
}

class RankingEntry {
  final int rank;
  final String playerId;
  final String playerName;
  final double achievementRate;
  final int dxScore;
  final String? fc;
  final String dataSource;
  final int updateTime;
  final int avatarId;

  RankingEntry({
    required this.rank,
    required this.playerId,
    required this.playerName,
    required this.achievementRate,
    required this.dxScore,
    this.fc,
    required this.dataSource,
    required this.updateTime,
    this.avatarId = CommunityProfileUtil.defaultAvatarId,
  });

  factory RankingEntry.fromJson(Map<String, dynamic> json) {
    final playerName = json['playerName'] as String? ?? '';
    return RankingEntry(
      rank: json['rank'] ?? 0,
      playerId: json['playerId'] ?? '',
      playerName: playerName,
      achievementRate: (json['achievementRate'] ?? 0).toDouble(),
      dxScore: (json['dxScore'] ?? 0).toInt(),
      fc: json['fc'],
      dataSource: json['dataSource'] ?? parseDataSource(json['playerId'] ?? ''),
      updateTime: json['updateTime'] ?? 0,
      // 兼容旧服务端与旧缓存，匿名记录始终显示默认头像。
      avatarId: playerName.trim() == '匿名用户'
          ? CommunityProfileUtil.defaultAvatarId
          : CommunityProfileUtil.avatarIdFromJson(json),
    );
  }
}

/// 从 `'<source>:<id>'` 形式的 playerId 里取出数据源 key。
///
/// 三个源都要认（水鱼 / 落雪 / AWMC NET）。原来只判断 shuiyu / luoxue，
/// 于是 `awmc:` 开头的 id 会被**误判成落雪**，排行榜里挂错标签。
/// 兜底仍保留 `'luoxue'`，与原行为一致（历史数据里存在不带前缀的 id）。
String parseDataSource(String playerId) {
  final index = playerId.indexOf(':');
  if (index > 0) {
    final prefix = playerId.substring(0, index);
    for (final source in RefreshDataSource.values) {
      if (source.key == prefix) return source.key;
    }
  }
  return RefreshDataSource.luoxue.key;
}

class SongRankingService {
  static final SongRankingService _instance = SongRankingService._internal();

  factory SongRankingService() {
    return _instance;
  }

  SongRankingService._internal();

  Future<List<RankingEntry>> getSongRanking(
    String songId,
    int difficultyIndex,
    RankingType type, {
    int? limit,
    bool excludeAnonymous = false,
  }) async {
    try {
      final typeStr =
          type == RankingType.achievementRate ? 'achievement_rate' : 'dx_score';
      final params = <String, String>{
        if (limit != null) 'limit': limit.toString(),
        if (excludeAnonymous) 'excludeAnonymous': 'true',
      };
      final base = Uri.parse(
          '${ApiUrls.SongRankingsBaseUrl}/$songId/$difficultyIndex/$typeStr');
      final url = params.isEmpty ? base : base.replace(queryParameters: params);

      final response = await ApiClient.get(
        url,
        timeout: const Duration(seconds: 20),
      );
      if (response.statusCode == 200) {
        final body = await decodeJsonInBackground(response.body);
        if (body['success'] == true) {
          final List<dynamic> data = body['data'] ?? [];
          return data.map((e) => RankingEntry.fromJson(e)).toList();
        }
      }
      debugPrint(
          '[SongRankingService] HTTP ${response.statusCode}: ${response.body}');
    } catch (e) {
      debugPrint('[SongRankingService] Error fetching ranking: $e');
    }

    return [];
  }

  Future<RankingEntry?> getUserRanking(
    String songId,
    int difficultyIndex,
    RankingType type,
    String playerId, {
    bool excludeAnonymous = false,
  }) async {
    try {
      final typeStr =
          type == RankingType.achievementRate ? 'achievement_rate' : 'dx_score';
      final base = Uri.parse(
        '${ApiUrls.SongRankingsBaseUrl}/$songId/$difficultyIndex/$typeStr/user/$playerId',
      );
      final url = excludeAnonymous
          ? base.replace(queryParameters: {'excludeAnonymous': 'true'})
          : base;

      final response = await ApiClient.get(url);
      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        if (body['success'] == true && body['found'] == true) {
          return RankingEntry.fromJson(body['data']);
        }
      }
    } catch (e) {
      debugPrint('[SongRankingService] Error fetching user ranking: $e');
    }

    return null;
  }

  /// 当前玩家的排行榜 id（`'<source>:<id>'`）。
  ///
  /// 优先取**当前活动数据源**的标记键，拿不到再按 enum 顺序兜底。
  ///
  /// 原来是无条件「落雪优先」，于是同时缓存过两个账号时，当前是水鱼也会把
  /// 落雪的 id 认成自己；加了第三个源之后更没有理由固定顺序。
  Future<String> getCurrentPlayerId() async {
    final prefs = await SharedPreferences.getInstance();
    final current = CurrentDataSourceNotifier.instance.value;
    final ordered = <RefreshDataSource>[
      current,
      ...RefreshDataSource.values.where((s) => s != current),
    ];
    for (final source in ordered) {
      final value = prefs.getString(source.userIdCacheKey);
      if (value != null && value.isNotEmpty) return value;
    }
    // 默认返回空字符串
    return '';
  }

  bool _isUtageSong(String songId, dynamic song) =>
      ChartDifficulty.isUtageSong(songId, type: song?.type?.toString());

  bool _isBuddyUtage(
    String songId,
    dynamic song, {
    Set<String> buddyIds = const {},
  }) {
    if (!_isUtageSong(songId, song)) return false;
    if (buddyIds.contains(songId)) return true;
    if (song == null) return false;
    return song.charts.length >= 2 ||
        song.ds.length >= 2 ||
        song.level.length >= 2;
  }

  Future<bool> _validateRecord(String songId, int difficultyIndex,
      double achievementRate, int dxScore) async {
    try {
      final songs = await MaimaiMusicDataManager().getCachedSongs();
      if (songs == null) return true;

      final songIndex = songs.indexWhere((s) => s.id == songId);
      final song = songIndex == -1 ? null : songs[songIndex];
      final isUtage = _isUtageSong(songId, song);
      final buddyIds = isUtage
          ? await LuoXueSongsManager().getCachedBuddyUtageSongIds()
          : const <String>{};

      final maxAchievementRate =
          _isBuddyUtage(songId, song, buddyIds: buddyIds) ? 202.0 : 101.0;

      if (achievementRate > maxAchievementRate || achievementRate < 0) {
        debugPrint(
            '[SongRankingService] Invalid achievement rate: $achievementRate for song $songId');
        return false;
      }

      if (song != null &&
          !isUtage &&
          difficultyIndex >= 0 &&
          difficultyIndex < song.charts.length) {
        var noteTotal = 0;
        for (final note in song.charts[difficultyIndex].notes) {
          noteTotal += note;
        }
        final maxDxScore = noteTotal * 3;

        if (dxScore > maxDxScore || dxScore < 0) {
          debugPrint(
              '[SongRankingService] Invalid DX score: $dxScore for song $songId');
          return false;
        }
      }

      return true;
    } catch (e) {
      debugPrint('[SongRankingService] Error validating record: $e');
      return true;
    }
  }

  Future<bool> validateUserRecord(String songId, int difficultyIndex,
      double achievementRate, int dxScore) async {
    return await _validateRecord(
        songId, difficultyIndex, achievementRate, dxScore);
  }

  /// 最近一次单曲榜上传被排行榜守卫拒绝时的说明（已本地化），供调用方展示。
  String? lastGuardMessage;

  /// 本次参与单曲榜的成绩（已剔除本地校验不通过的记录），交给排行榜守卫预检。
  /// 字段与上传接口一致。
  Future<List<Map<String, dynamic>>> prepareUploadRecords(
    List<Map<String, dynamic>> records, {
    List<dynamic>? songs,
  }) async {
    final resolvedSongs =
        songs ?? await MaimaiMusicDataManager().getCachedSongs();
    final buddyIds =
        await LuoXueSongsManager().getCachedBuddyUtageSongIds();
    final songById = <String, dynamic>{
      for (final song in resolvedSongs ?? const <dynamic>[]) song.id: song,
    };
    final result = <Map<String, dynamic>>[];
    for (final record in records) {
      try {
        final songId = record['song_id'].toString();
        final difficultyIndex =
            int.tryParse(record['level_index'].toString()) ?? 0;
        final achievementRate =
            (record['achievements'] as num?)?.toDouble() ?? 0.0;
        final dxScore = int.tryParse(record['dxScore'].toString()) ?? 0;
        if (!_validateRecordSync(
            songById, songId, difficultyIndex, achievementRate, dxScore,
            buddyIds: buddyIds)) {
          continue;
        }
        result.add({
          'songId': songId,
          'difficultyIndex': difficultyIndex,
          'achievementRate': achievementRate,
          'dxScore': dxScore,
        });
      } catch (_) {}
    }
    return result;
  }

  Future<bool> updateSongRankings(
    String playerId,
    String playerName,
    List<Map<String, dynamic>> records, {
    List<dynamic>? songs,
    void Function(int sentBatches, int totalBatches)? onBatchProgress,
    String? uploadTicket,
  }) async {
    lastGuardMessage = null;
    try {
      // 歌曲按 id 建索引，避免逐记录 indexWhere 全表扫描（O(记录数×歌曲数)），
      // 直接把校验从平方级降到线性。
      final resolvedSongs =
          songs ?? await MaimaiMusicDataManager().getCachedSongs();
      final songById = <String, dynamic>{};
      for (final song in resolvedSongs ?? const <dynamic>[]) {
        songById[song.id] = song;
      }
      final hasUtageRecord = records.any((record) {
        final id = record['song_id']?.toString() ?? '';
        return _isUtageSong(id, songById[id]);
      });
      final buddyIds = hasUtageRecord
          ? await LuoXueSongsManager().getCachedBuddyUtageSongIds()
          : const <String>{};

      final validRecords = <Map<String, dynamic>>[];
      for (final record in records) {
        try {
          final songId = record['song_id'].toString();
          final difficultyIndex =
              int.tryParse(record['level_index'].toString()) ?? 0;
          final achievementRate =
              (record['achievements'] as num?)?.toDouble() ?? 0.0;
          final dxScore = int.tryParse(record['dxScore'].toString()) ?? 0;
          if (_validateRecordSync(
              songById, songId, difficultyIndex, achievementRate, dxScore,
              buddyIds: buddyIds)) {
            validRecords.add(record);
          }
        } catch (e) {
          debugPrint('[SongRankingService] Failed to validate record: $e');
        }
      }

      // 每张谱面只取其最佳：成就率最高、DX 分最高（可能来自不同一局）。
      final clientBest = _groupClientBest(validRecords);

      // 用服务端快照做增量比较，并让服务端在写入前确认快照仍然有效。
      final snapshot = await _fetchPlayerStoredScores(playerId);
      if (snapshot == null) return false;
      final syncChanges = snapshot.syncChanges;
      if (!syncChanges) {
        debugPrint('[SongRankingService] Using legacy best-score sync');
      }

      final payloadRecords = <Map<String, dynamic>>[];
      for (final best in clientBest.values) {
        final server =
            snapshot.scores['${best.songId}|${best.difficultyIndex}'];
        final achievementRate =
            double.parse(best.achievementRate.toStringAsFixed(4));
        final computedMaxDx =
            _maxDxScoreOf(songById, best.songId, best.difficultyIndex);
        if (_isMaskedAchievement(playerId, achievementRate, best.dxScore)) {
          continue;
        }
        if (!syncChanges) {
          // 旧接口只补新增、提升的成绩和缺失的 DX 满分。
          final missingMaxDx = server != null &&
              server.maxDxScore <= 0 &&
              computedMaxDx > 0 &&
              server.dxScore > 0;
          if (server != null &&
              achievementRate <= server.achievementRate &&
              best.dxScore <= server.dxScore &&
              _gradePriorityOf(best.fc) <= _gradePriorityOf(server.fc) &&
              !missingMaxDx) {
            continue;
          }
        }
        final achievementChanged = achievementRate > 0 &&
            (achievementRate != server?.achievementRate ||
                best.fc != (server?.fc ?? ''));
        final dxChanged = best.dxScore > 0 && best.dxScore != server?.dxScore;
        final effectiveDx =
            best.dxScore > 0 ? best.dxScore : server?.dxScore ?? 0;
        final maxDxChanged = effectiveDx > 0 &&
            computedMaxDx >= effectiveDx &&
            computedMaxDx != server?.maxDxScore;
        if (syncChanges && !achievementChanged && !dxChanged && !maxDxChanged) {
          continue;
        }

        payloadRecords.add({
          'songId': best.songId,
          'difficultyIndex': best.difficultyIndex,
          'achievementRate': !syncChanges &&
                  server != null &&
                  server.achievementRate > achievementRate
              ? server.achievementRate
              : achievementRate,
          'dxScore':
              !syncChanges && server != null && server.dxScore > best.dxScore
                  ? server.dxScore
                  : best.dxScore,
          'fc': !syncChanges &&
                  server != null &&
                  _gradePriorityOf(server.fc) >= _gradePriorityOf(best.fc)
              ? server.fc
              : best.fc,
          'maxDxScore': computedMaxDx,
          if (syncChanges)
            'expected': server == null
                ? null
                : {
                    'achievementRate': server.achievementRate,
                    'dxScore': server.dxScore,
                    'fc': server.fc,
                    'maxDxScore': server.maxDxScore,
                    'updateTime': server.updateTime,
                  },
        });
      }

      if (payloadRecords.isEmpty) {
        debugPrint(
            '[SongRankingService] No changed records to update for player $playerId');
        onBatchProgress?.call(1, 1);
        return true;
      }

      final headers = syncChanges || playerId.startsWith('awmc:')
          ? await PlayerExperienceService.ownerHeaders(playerId)
          : <String, String>{};
      headers.addAll(RankingUploadGuard.seasonHeaders(resolvedSongs));
      if (uploadTicket != null) {
        headers[RankingUploadGuard.ticketHeader] = uploadTicket;
      }

      // 单个 bulk-update 请求会受服务器请求体大小限制（HTTP 413），
      // 因此把记录拆成多个批次顺序上传，并逐批回调进度。
      const batchSize = 300;
      final totalBatches = (payloadRecords.length + batchSize - 1) ~/ batchSize;
      debugPrint(
          '[SongRankingService] Sending ${payloadRecords.length} records in $totalBatches batch(es) for $playerId');
      for (var i = 0; i < totalBatches; i++) {
        final start = i * batchSize;
        final end = (start + batchSize) < payloadRecords.length
            ? start + batchSize
            : payloadRecords.length;
        final batch = payloadRecords.sublist(start, end);
        final response = await ApiClient.postGzip(
          Uri.parse(ApiUrls.SongRankingsBulkUpdateUrl),
          headers: headers,
          body: {
            'playerId': playerId,
            'playerName': playerName,
            if (syncChanges) 'syncChanges': true,
            'records': batch,
          },
          // 服务端每个批次要写入约 300 条记录，15s 默认超时容易触发
          // TimeoutException，这里给足写入时间。
          timeout: const Duration(seconds: 60),
        );
        if (response.statusCode != 200) {
          debugPrint(
              '[SongRankingService] bulk update HTTP ${response.statusCode}: ${response.body}');
          // 被排行榜守卫拒绝时记下原因（非法成绩 / 冻结 / 黑名单 / 需要更新）
          Map<String, dynamic>? errorBody;
          try {
            final decoded = json.decode(response.body);
            if (decoded is Map<String, dynamic>) errorBody = decoded;
          } catch (_) {}
          lastGuardMessage = RankingUploadGuard.blockedFromResponse(
                  playerId, response.statusCode, errorBody)
              ?.message;
          if (response.statusCode == 409 ||
              errorBody?['code'] == 'SONG_RANKING_AUTH_REQUIRED') {
            lastGuardMessage = ErrorRecovery.summary(ApiClient.parseError(response).userMessage,
                appL10n.helpAccountCheck);
          }
          return false;
        }
        final body = json.decode(response.body);
        if (body is! Map ||
            body['success'] != true ||
            (syncChanges && body['syncChanges'] != true)) {
          debugPrint(
              '[SongRankingService] Bulk sync not confirmed (syncChanges=$syncChanges)');
          return false;
        }
        debugPrint(
            '[SongRankingService] bulk update batch ${i + 1}/$totalBatches done: updated=${body['updatedCount']}, skipped=${body['skippedCount']}');
        onBatchProgress?.call(i + 1, totalBatches);
      }
      debugPrint(
          '[SongRankingService] bulk update done: ${payloadRecords.length} records across $totalBatches batch(es) for $playerId');
      return true;
    } catch (e) {
      debugPrint('[SongRankingService] Error updating rankings: $e');
      return false;
    }
  }

  bool _validateRecordSync(
    Map<String, dynamic>? songById,
    String songId,
    int difficultyIndex,
    double achievementRate,
    int dxScore, {
    Set<String> buddyIds = const {},
  }) {
    try {
      final song = songById?[songId];
      if (SongFilterUtil.isArchivedRankingSong(int.tryParse(songId) ?? 0,
          hasDirectSong: song != null)) return false;
      if (song == null && !_isUtageSong(songId, null)) return true;

      final isUtage = _isUtageSong(songId, song);
      final maxAchievementRate =
          _isBuddyUtage(songId, song, buddyIds: buddyIds) ? 202.0 : 101.0;
      if (achievementRate > maxAchievementRate || achievementRate < 0) {
        return false;
      }

      if (song != null &&
          !isUtage &&
          difficultyIndex >= 0 &&
          difficultyIndex < song.charts.length) {
        var noteTotal = 0;
        for (final note in song.charts[difficultyIndex].notes) {
          noteTotal += (note as num).toInt();
        }
        final maxDxScore = noteTotal * 3;
        if (dxScore > maxDxScore || dxScore < 0) return false;
      }
      return true;
    } catch (e) {
      debugPrint('[SongRankingService] Error validating record: $e');
      return true;
    }
  }

  // 计算某张谱面的 DX 满分（note 总数 × 3）。UTAGE 双谱面时为两张谱面之和。
  // 用于换算「DX 得分达成率 = dxScore / maxDxScore」，返回 0 表示无法计算。
  int _maxDxScoreOf(
    Map<String, dynamic>? songById,
    String songId,
    int difficultyIndex,
  ) {
    try {
      final song = songById?[songId];
      if (song == null) return 0;
      int maxDxScore = 0;
      if (_isBuddyUtage(songId, song)) {
        for (final chart in song.charts) {
          var noteTotal = 0;
          for (final note in chart.notes) {
            noteTotal += (note as num).toInt();
          }
          maxDxScore += noteTotal * 3;
        }
      } else {
        if (difficultyIndex < 0 || difficultyIndex >= song.charts.length) {
          return 0;
        }
        var noteTotal = 0;
        for (final note in song.charts[difficultyIndex].notes) {
          noteTotal += (note as num).toInt();
        }
        maxDxScore = noteTotal * 3;
      }
      return maxDxScore;
    } catch (e) {
      debugPrint('[SongRankingService] Error computing max DX score: $e');
      return 0;
    }
  }

  // 快照失败时返回 null，避免拿未知的旧状态覆盖其他设备刚同步的成绩。
  Future<
      ({
        bool syncChanges,
        Map<
            String,
            ({
              double achievementRate,
              int dxScore,
              String fc,
              num maxDxScore,
              int updateTime,
            })> scores
      })?> _fetchPlayerStoredScores(String playerId) async {
    final url = Uri.parse('${ApiUrls.SongRankingsPlayerUrl}/$playerId');
    try {
      final response = await ApiClient.get(url);
      if (response.statusCode != 200) {
        debugPrint(
            '[SongRankingService] fetch stored scores HTTP ${response.statusCode}');
        return null;
      }
      final body = json.decode(response.body);
      if (body is! Map || body['success'] != true || body['data'] is! List) {
        debugPrint('[SongRankingService] Invalid stored-score response');
        return null;
      }
      final syncChanges = body['syncChanges'] == true;
      return (
        syncChanges: syncChanges,
        scores: {
          for (final item in body['data'] as List)
            '${item['songId']}|${item['difficultyIndex']}': (
              achievementRate: (item['achievementRate'] as num).toDouble(),
              dxScore: (item['dxScore'] as num).toInt(),
              fc: item['fc'] as String,
              maxDxScore: item['maxDxScore'] as num,
              updateTime:
                  syncChanges ? int.parse(item['updateTime'].toString()) : 0,
            ),
        }
      );
    } catch (e) {
      debugPrint('[SongRankingService] Error fetching stored scores: $e');
      return null;
    }
  }

  bool _isMaskedAchievement(
      String playerId, double achievementRate, int dxScore) {
    if (!playerId.startsWith('shuiyu:') ||
        !achievementRate.isFinite ||
        achievementRate <= 0 ||
        achievementRate > 101.0 ||
        dxScore > 0) {
      return false;
    }
    final scaled = achievementRate * (achievementRate >= 100.5 ? 10 : 1000);
    return (scaled - scaled.round()).abs() < 1e-6;
  }

  // 按 (song_id, level_index) 分组，每张谱面独立保留最优指标：
  // 成就率最高、DX 分最高、连击（fc）等级最高。
  Map<
      String,
      ({
        String songId,
        int difficultyIndex,
        double achievementRate,
        int dxScore,
        String fc,
      })> _groupClientBest(List<Map<String, dynamic>> records) {
    final map = <String,
        ({
      String songId,
      int difficultyIndex,
      double achievementRate,
      int dxScore,
      String fc,
    })>{};
    for (final record in records) {
      final songId = record['song_id'].toString();
      final difficultyIndex =
          int.tryParse(record['level_index'].toString()) ?? 0;
      final key = '$songId|$difficultyIndex';

      final achievementValue = record['achievements'];
      final achievementRate = achievementValue is num
          ? achievementValue.toDouble()
          : double.tryParse(achievementValue?.toString() ?? '') ?? 0.0;
      final dxScore = int.tryParse(record['dxScore'].toString()) ?? 0;
      final fc = record['fc']?.toString() ?? '';

      final cur = map[key];
      if (cur == null) {
        map[key] = (
          songId: songId,
          difficultyIndex: difficultyIndex,
          achievementRate: achievementRate,
          dxScore: dxScore,
          fc: fc,
        );
      } else {
        map[key] = (
          songId: songId,
          difficultyIndex: difficultyIndex,
          achievementRate: achievementRate > cur.achievementRate
              ? achievementRate
              : cur.achievementRate,
          dxScore: dxScore > cur.dxScore ? dxScore : cur.dxScore,
          fc: _gradePriorityOf(fc) > _gradePriorityOf(cur.fc) ? fc : cur.fc,
        );
      }
    }
    return map;
  }

  // 连击（fc）相对等级，沿用 App 内的既有层级：fc < fcp < ap < app。
  int _gradePriorityOf(String value) {
    switch (value.toLowerCase()) {
      case 'app':
        return 4;
      case 'ap':
        return 3;
      case 'fcp':
        return 2;
      case 'fc':
      case 'sync':
        return 1;
      default:
        return 0;
    }
  }

  Future<bool> deleteSongRankings(String playerId) async {
    try {
      final headers = await PlayerExperienceService.ownerHeaders(playerId);
      final response = await ApiClient.delete(
        Uri.parse('${ApiUrls.SongRankingsBaseUrl}/player/$playerId'),
        headers: headers,
      );

      if (response.statusCode == 200) {
        debugPrint(
            '[SongRankingService] Deleted rankings for player $playerId');
        return true;
      }
      debugPrint(
          '[SongRankingService] Delete failed HTTP ${response.statusCode}');
      return false;
    } catch (e) {
      debugPrint('[SongRankingService] Error deleting rankings: $e');
      return false;
    }
  }
}
