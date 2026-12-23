import 'dart:async';
import 'PlayerExperienceService.dart';
import 'dart:convert';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../entity/Community/AppSurvey.dart';
import '../../utils/ApiClient.dart';
import '../../utils/SecureCredentialStore.dart';
import 'IssuesService.dart';

/// 自建问卷调查服务：复用 Issues 的匿名设备令牌、社区身份与开发者管理密钥。
class SurveysService {
  SurveysService._();

  static final SurveysService instance = SurveysService._();

  Future<Map<String, String>> _buildHeaders({
    bool includeJsonContentType = false,
    bool includeAdmin = true,
  }) async {
    final token = await IssuesService.instance.getOrCreateClientToken();
    final adminKey =
        includeAdmin ? await IssuesService.instance.loadAdminKey() : null;
    return {
      if (includeJsonContentType) 'Content-Type': 'application/json',
      'X-Survey-Client-Token': token,
      if (adminKey != null) 'X-Admin-Key': adminKey,
    };
  }

  Future<void> verifyAndSaveAdminKey(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      throw StateError('管理密钥不能为空');
    }
    final response = await ApiClient.get(
      Uri.parse('${ApiUrls.AdminSurveysBaseUrl}/verify'),
      headers: {'X-Admin-Key': key},
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '验证开发者密钥',
        stage: 'verify_survey_admin_key',
        source: 'chiffonmai',
      );
    }
    await SecureCredentialStore.write(CacheKeyConstant.issueAdminKey, key);
  }

  Future<SurveyListResult> fetchSurveys({
    String status = 'all',
    bool mineOnly = false,
    bool includeDrafts = false,
  }) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _buildHeaders();
    final params = <String, String>{
      'status': status,
      if (mineOnly) 'mine': '1',
      if (includeDrafts) 'includeDrafts': '1',
      if (identity.playerId != null) 'playerId': identity.playerId!,
    };
    final uri =
        Uri.parse(ApiUrls.SurveysBaseUrl).replace(queryParameters: params);
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载问卷列表',
        stage: 'fetch_surveys',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawItems = decoded['items'] as List? ?? const [];
    return SurveyListResult(
      stats: SurveyHubStats.fromJson(
        decoded['stats'] is Map
            ? Map<String, dynamic>.from(decoded['stats'] as Map)
            : null,
      ),
      items: rawItems
          .whereType<Map>()
          .map((e) => AppSurveySummary.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
    );
  }

  Future<AppSurveyDetail> fetchSurveyDetail(String idOrSlug) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _buildHeaders();
    final uri = Uri.parse(
      '${ApiUrls.SurveysBaseUrl}/${Uri.encodeComponent(idOrSlug)}',
    ).replace(
      queryParameters: {
        if (identity.playerId != null) 'playerId': identity.playerId!,
      },
    );
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载问卷详情',
        stage: 'fetch_survey_detail',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppSurveyDetail.fromJson(decoded);
  }

  Future<AppSurveyDetail> submitResponse(
    String idOrSlug, {
    required Map<String, dynamic> answers,
    String? nickname,
    bool includeEnvironment = true,
  }) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final env = includeEnvironment
        ? await IssuesService.instance.collectEnvironmentInfo()
        : null;
    final headers = await _buildHeaders(includeJsonContentType: true);
    final effectiveNick = (nickname?.trim().isNotEmpty ?? false)
        ? nickname!.trim()
        : identity.nickname;

    final response = await ApiClient.post(
      Uri.parse(
        '${ApiUrls.SurveysBaseUrl}/${Uri.encodeComponent(idOrSlug)}/responses',
      ),
      headers: headers,
      body: jsonEncode({
        'answers': answers,
        if (identity.playerId != null) 'playerId': identity.playerId,
        if (effectiveNick != null) 'nickname': effectiveNick,
        if (identity.avatarId != null) 'avatarId': identity.avatarId,
        if (env != null) 'appVersion': env.appVersion,
        if (env != null) 'platform': env.platform,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw ApiClient.parseError(
        response,
        title: '提交问卷',
        stage: 'submit_survey_response',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final player=identity.playerId;
    if(player!=null) unawaited(PlayerExperienceService.instance.survey(player).catchError((Object _) {}));
    return AppSurveyDetail.fromJson(decoded);
  }

  Future<SurveyStatsResult> fetchSurveyStats(String idOrSlug) async {
    final identity = await IssuesService.instance.resolveReporterIdentity();
    final headers = await _buildHeaders();
    final uri = Uri.parse(
      '${ApiUrls.SurveysBaseUrl}/${Uri.encodeComponent(idOrSlug)}/stats',
    ).replace(
      queryParameters: {
        if (identity.playerId != null) 'playerId': identity.playerId!,
      },
    );
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载问卷统计',
        stage: 'fetch_survey_stats',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return SurveyStatsResult.fromJson(
      Map<String, dynamic>.from(decoded['stats'] as Map),
    );
  }

  Future<AppSurveySummary> adminUpdateSurvey(
    String idOrSlug, {
    SurveyStatus? status,
    bool? isPinned,
    bool? allowEdit,
    bool? showResults,
  }) async {
    final headers = await _buildHeaders(includeJsonContentType: true);
    final payload = <String, dynamic>{
      if (status != null) 'status': status.apiValue,
      if (isPinned != null) 'isPinned': isPinned,
      if (allowEdit != null) 'allowEdit': allowEdit,
      if (showResults != null) 'showResults': showResults,
    };
    final response = await ApiClient.patch(
      Uri.parse(
        '${ApiUrls.AdminSurveysBaseUrl}/${Uri.encodeComponent(idOrSlug)}',
      ),
      headers: headers,
      body: jsonEncode(payload),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '更新问卷配置',
        stage: 'admin_update_survey',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppSurveySummary.fromJson(
      Map<String, dynamic>.from(decoded['survey'] as Map),
    );
  }

  Future<SurveyAdminResponsesPage> adminFetchResponses(
    String idOrSlug, {
    int offset = 0,
    int limit = 50,
  }) async {
    final headers = await _buildHeaders();
    final uri = Uri.parse(
      '${ApiUrls.AdminSurveysBaseUrl}/${Uri.encodeComponent(idOrSlug)}/responses',
    ).replace(
      queryParameters: {
        'offset': '$offset',
        'limit': '$limit',
      },
    );
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载原始答卷',
        stage: 'admin_fetch_survey_responses',
        source: 'chiffonmai',
      );
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawItems = decoded['items'] as List? ?? const [];
    return SurveyAdminResponsesPage(
      total: (decoded['total'] as num?)?.toInt() ?? 0,
      nextOffset: (decoded['nextOffset'] as num?)?.toInt(),
      items: rawItems
          .whereType<Map>()
          .map(
            (e) => SurveyResponseRecord.fromJson(Map<String, dynamic>.from(e)),
          )
          .toList(growable: false),
    );
  }

  Future<void> adminDeleteSurvey(String idOrSlug) async {
    final headers = await _buildHeaders();
    final response = await ApiClient.delete(
      Uri.parse(
        '${ApiUrls.AdminSurveysBaseUrl}/${Uri.encodeComponent(idOrSlug)}',
      ),
      headers: headers,
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '删除问卷',
        stage: 'admin_delete_survey',
        source: 'chiffonmai',
      );
    }
  }
}
