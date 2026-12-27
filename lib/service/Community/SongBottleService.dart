import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../entity/Community/SongBottle.dart';
import '../../utils/ApiClient.dart';
import '../../l10n/AppMessages.dart';
import '../RankingList/RankingUploadGuard.dart';
import 'CommentBlockStore.dart';
import 'CommunityProfileAuthorization.dart';
import 'IssuesService.dart';

/// 漂流瓶内容过滤条件：沿用评论区实名屏蔽列表 + 匿名条目本机隐藏。
class SongBottleContentFilter {
  final Set<String> blockedAuthors;
  final Set<String> hiddenContent;

  const SongBottleContentFilter({
    this.blockedAuthors = const {},
    this.hiddenContent = const {},
  });

  bool hidesBottle(SongBottle bottle) =>
      !bottle.isMine &&
      ((!bottle.isAnonymous &&
              bottle.authorPlayerId != null &&
              blockedAuthors.contains(bottle.authorPlayerId)) ||
          hiddenContent
              .contains(SongBottleModerationStore.bottleKey(bottle.id)));

  bool hidesReply(SongBottleReply reply) =>
      !reply.isMine &&
      ((!reply.isAnonymous &&
              reply.authorPlayerId != null &&
              blockedAuthors.contains(reply.authorPlayerId)) ||
          hiddenContent.contains(SongBottleModerationStore.replyKey(reply.id)));
}

class SongBottleModerationStore {
  SongBottleModerationStore._();

  static String bottleKey(int id) => 'bottle:$id';
  static String replyKey(int id) => 'bottle_reply:$id';

  static Future<SongBottleContentFilter> load() async {
    final blocked = await CommentBlockStore.load();
    final prefs = await SharedPreferences.getInstance();
    return SongBottleContentFilter(
      blockedAuthors: blocked.map((e) => e.key).toSet(),
      hiddenContent: (prefs.getStringList(
                CacheKeyConstant.songBottleHiddenContent,
              ) ??
              const [])
          .toSet(),
    );
  }

  static Future<void> hide(String contentKey) async {
    final prefs = await SharedPreferences.getInstance();
    final all = (prefs.getStringList(
              CacheKeyConstant.songBottleHiddenContent,
            ) ??
            const [])
        .toSet()
      ..add(contentKey);
    await prefs.setStringList(
      CacheKeyConstant.songBottleHiddenContent,
      all.toList(),
    );
  }
}

/// 乐曲漂流瓶服务：封装后端 CRUD、设备会话令牌与手边留存持久化。
class SongBottleService {
  SongBottleService._();

  static final SongBottleService instance = SongBottleService._();
  static const Uuid _uuid = Uuid();

  // 首次同时加载统计和记录时，共用同一次设备凭证初始化。
  Future<String>? _initializingToken;
  Future<String> getOrCreateClientToken() => _initializingToken ??=
      _loadToken().whenComplete(() => _initializingToken = null);

  Future<String> _loadToken() async {
    final prefs = await SharedPreferences.getInstance();
    final existing =
        prefs.getString(CacheKeyConstant.songBottleClientToken)?.trim();
    if (existing != null &&
        RegExp(r'^[A-Za-z0-9_-]{16,128}$').hasMatch(existing)) return existing;
    final generated = _uuid.v4().replaceAll('-', '');
    await prefs.setString(CacheKeyConstant.songBottleClientToken, generated);
    return generated;
  }

  Future<int?> loadHeldBottleId() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(CacheKeyConstant.songBottleHeldId);
    return value != null && value > 0 ? value : null;
  }

  Future<void> saveHeldBottleId(int id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(CacheKeyConstant.songBottleHeldId, id);
  }

  Future<void> clearHeldBottleId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(CacheKeyConstant.songBottleHeldId);
  }

  Future<Map<String, String>> _buildHeaders({
    bool includeJsonContentType = false,
  }) async {
    final token = await getOrCreateClientToken();
    return {
      if (includeJsonContentType) 'Content-Type': 'application/json',
      'X-Bottle-Client-Token': token,
    };
  }

  Future<Map<String, String>> _ownerHeaders(String? playerId) async {
    final headers = await _buildHeaders();
    if (playerId != null) {
      headers
          .addAll(await CommunityProfileAuthorization.ownerHeaders(playerId));
    }
    return headers;
  }

  Future<SongBottleStats> fetchStats() async {
    final response = await ApiClient.get(
      Uri.parse('${ApiUrls.SongBottlesBaseUrl}/stats'),
      headers: await _buildHeaders(),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载公海统计',
        stage: 'bottle_stats',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return SongBottleStats.fromJson(decoded);
  }

  Future<SongBottleDrawResult> drawBottle({
    required List<String> levels,
    required List<int> excludeIds,
    int? skipBottleId,
  }) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _ownerHeaders(identity.playerId);
    headers['Content-Type'] = 'application/json';
    final response = await ApiClient.post(
      Uri.parse('${ApiUrls.SongBottlesBaseUrl}/draw'),
      headers: headers,
      body: jsonEncode({
        'levels': levels,
        'excludeIds': excludeIds,
        if (skipBottleId != null) 'skipBottleId': skipBottleId,
        if (identity.playerId != null) 'playerId': identity.playerId,
      }),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '打捞漂流瓶',
        stage: 'draw_bottle',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawBottle = decoded['bottle'];
    return SongBottleDrawResult(
      bottle: rawBottle is Map
          ? SongBottle.fromJson(Map<String, dynamic>.from(rawBottle))
          : null,
      poolCount: (decoded['poolCount'] as num?)?.toInt() ?? 0,
    );
  }

  Future<SongBottle> fetchBottle(int bottleId) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _ownerHeaders(identity.playerId);
    final uri = Uri.parse('${ApiUrls.SongBottlesBaseUrl}/$bottleId').replace(
      queryParameters: {
        if (identity.playerId != null) 'playerId': identity.playerId!,
      },
    );
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载漂流瓶',
        stage: 'get_bottle',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return SongBottle.fromJson(
      Map<String, dynamic>.from(decoded['bottle'] as Map),
    );
  }

  Future<SongBottle> createBottle({
    required String songId,
    required String songType,
    required String songTitle,
    required String songArtist,
    required int levelIndex,
    required String levelLabel,
    required double ds,
    required String message,
    required bool isAnonymous,
  }) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _buildHeaders(includeJsonContentType: true);
    headers.addAll(
      await RankingUploadGuard.participationHeaders(identity.playerId),
    );
    final response = await ApiClient.post(
      Uri.parse(ApiUrls.SongBottlesBaseUrl),
      headers: headers,
      body: jsonEncode({
        'songId': songId,
        'songType': songType,
        'songTitle': songTitle,
        'songArtist': songArtist,
        'levelIndex': levelIndex,
        'levelLabel': levelLabel,
        'ds': ds,
        'message': message.trim(),
        'isAnonymous': isAnonymous,
        if (identity.playerId != null) 'playerId': identity.playerId,
        if (identity.nickname != null) 'nickname': identity.nickname,
        if (identity.avatarId != null) 'avatarId': identity.avatarId,
      }),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '投递漂流瓶',
        stage: 'create_bottle',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return SongBottle.fromJson(
      Map<String, dynamic>.from(decoded['bottle'] as Map),
    );
  }

  Future<({SongBottle bottle, bool archived})> releaseBottle(
    int bottleId, {
    String message = '',
    bool isAnonymous = false,
  }) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _buildHeaders(includeJsonContentType: true);
    final trimmed = message.trim();
    if (trimmed.isNotEmpty) {
      headers.addAll(
        await RankingUploadGuard.participationHeaders(identity.playerId),
      );
    }
    final response = await ApiClient.post(
      Uri.parse('${ApiUrls.SongBottlesBaseUrl}/$bottleId/release'),
      headers: headers,
      body: jsonEncode({
        if (trimmed.isNotEmpty) 'message': trimmed,
        'isAnonymous': isAnonymous,
        if (identity.playerId != null) 'playerId': identity.playerId,
        if (identity.nickname != null) 'nickname': identity.nickname,
        if (identity.avatarId != null) 'avatarId': identity.avatarId,
      }),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '放回漂流瓶',
        stage: 'release_bottle',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (
      bottle: SongBottle.fromJson(
        Map<String, dynamic>.from(decoded['bottle'] as Map),
      ),
      archived: decoded['archived'] == true,
    );
  }

  Future<SongBottleMineResult> fetchMine() async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _ownerHeaders(identity.playerId);
    final uri = Uri.parse('${ApiUrls.SongBottlesBaseUrl}/mine').replace(
      queryParameters: {
        if (identity.playerId != null) 'playerId': identity.playerId!,
      },
    );
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载我的漂流记录',
        stage: 'bottle_mine',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawSent = decoded['sent'] as List? ?? const [];
    final rawReplied = decoded['replied'] as List? ?? const [];
    return SongBottleMineResult(
      sent: rawSent
          .whereType<Map>()
          .map((e) => SongBottle.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      replied: rawReplied
          .whereType<Map>()
          .map((e) =>
              SongBottleRepliedRecord.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  Uri _target(int id, int? replyId, [String suffix = '']) {
    final reply = replyId == null ? '' : '/replies/$replyId';
    return Uri.parse('${ApiUrls.SongBottlesBaseUrl}/$id$reply$suffix');
  }

  Map<String, dynamic> _result(
      http.Response response, String title, String stage) {
    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is Map<String, dynamic> && data['success'] == true) return data;
    }
    final error = ApiClient.parseError(response,
        title: title, stage: stage, source: 'chiffonmai');
    // 旧服务可能将 blocks 当成漂流瓶编号，或对新增路径返回通用 404。
    if ((stage == 'bottle_blocks' && error.code == 'SRV-BOTTLES-INVALID-ID') ||
        (response.statusCode == 404 &&
            !error.code.startsWith('SRV-BOTTLES-'))) {
      throw error.copyWith(
          userMessage: appL10n.bottleModerationUnavailable,
          suggestion: '',
          code: 'BOTTLE-MODERATION-UNAVAILABLE');
    }
    throw error;
  }

  Future<void> report(int id, int? replyId, String reason) async {
    final response = await ApiClient.post(_target(id, replyId, '/report'),
        headers: await _buildHeaders(includeJsonContentType: true),
        body: jsonEncode({'reason': reason.trim()}));
    final result =
        _result(response, appL10n.bottleReportTitle, 'report_bottle');
    if (result['received'] != true) {
      throw ApiClient.parseError(response,
          title: appL10n.bottleReportTitle,
          stage: 'report_bottle',
          source: 'chiffonmai');
    }
  }

  Future<int> block(int id, int? replyId) async {
    final response = await ApiClient.post(_target(id, replyId, '/block'),
        headers: await _buildHeaders(includeJsonContentType: true), body: '{}');
    return (_result(
                response, appL10n.bottleBlockAuthor, 'block_bottle')['blockId']
            as num)
        .toInt();
  }

  Future<List<SongBottleBlock>> fetchBlocks() async {
    final response = await ApiClient.get(
        Uri.parse('${ApiUrls.SongBottlesBaseUrl}/blocks'),
        headers: await _buildHeaders());
    final data = _result(response, appL10n.blockedUsersTitle, 'bottle_blocks');
    return (data['blocks'] as List)
        .cast<Map<String, dynamic>>()
        .map(SongBottleBlock.fromJson)
        .toList();
  }

  Future<void> unblock(int blockId) async {
    final response = await ApiClient.delete(
        Uri.parse('${ApiUrls.SongBottlesBaseUrl}/blocks/$blockId'),
        headers: await _buildHeaders());
    _result(response, appL10n.commentUnblock, 'unblock_bottle');
  }

  Future<void> deleteBottle(int bottleId, {int? replyId}) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final uri = _target(bottleId, replyId).replace(queryParameters: {
      if (identity.playerId != null) 'playerId': identity.playerId!,
    });
    final response = await ApiClient.delete(uri,
        headers: await _ownerHeaders(identity.playerId));
    _result(
        response,
        replyId == null ? appL10n.bottleRecallButton : appL10n.flowDelete,
        'delete_bottle');
  }
}
