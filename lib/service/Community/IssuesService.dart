import '../RankingList/RankingUploadGuard.dart';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../entity/Community/AppIssue.dart';
import '../../l10n/AppMessages.dart';
import '../../utils/ApiClient.dart';
import '../../utils/AppError.dart';
import '../../utils/SecureCredentialStore.dart';
import '../../utils/UserProfileNotifier.dart';
import '../SongInfo/SongInfoService.dart';
import 'CommunityAvatarStore.dart';
import 'CommunityProfileAuthorization.dart';

class IssueReporterIdentity {
  final String? playerId;
  final String? nickname;
  final int? avatarId;

  const IssueReporterIdentity({
    this.playerId,
    this.nickname,
    this.avatarId,
  });
}

class IssueEnvironmentInfo {
  final String appVersion;
  final String platform;

  const IssueEnvironmentInfo({
    required this.appVersion,
    required this.platform,
  });

  String get displayText => '$appVersion · $platform';
}

/// 问题反馈与功能许愿中心服务：封装匿名设备令牌、开发者密钥及后端 CRUD。
class IssuesService {
  IssuesService._();

  static final IssuesService instance = IssuesService._();
  static const Uuid _uuid = Uuid();
  static const MethodChannel _deviceInfoChannel =
      MethodChannel('com.example.app/device_info');
  static const int maxImageBytes = 4 * 1024 * 1024;
  static const int maxImagesPerItem = 3;

  Future<String> uploadIssueImage(Uint8List bytes) async {
    if (bytes.isEmpty) {
      throw StateError('图片内容为空');
    }
    if (bytes.length > maxImageBytes) {
      throw StateError('单张图片不能超过 4 MB');
    }
    final headers = await _buildHeaders(includeJsonContentType: true);
    final response = await ApiClient.post(
      Uri.parse('${ApiUrls.IssuesBaseUrl}/images'),
      headers: headers,
      body: jsonEncode({'dataBase64': base64Encode(bytes)}),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '上传图片',
        stage: 'upload_issue_image',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final url = decoded['url']?.toString().trim() ?? '';
    if (url.isEmpty) {
      throw StateError('服务端未返回有效的图片地址');
    }
    return url;
  }

  Future<String> getOrCreateClientToken() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(CacheKeyConstant.issueClientToken)?.trim();
    if (existing != null && existing.length >= 16) {
      return existing;
    }
    final generated = _uuid.v4().replaceAll('-', '');
    await prefs.setString(CacheKeyConstant.issueClientToken, generated);
    return generated;
  }

  Future<IssueReporterIdentity> resolveReporterIdentity() async {
    final commentIdentity = await SongInfoService.getCommentIdentity();
    final profile = UserProfileNotifier.instance.value;
    final avatarState = CommunityAvatarStore.instance.value;
    final playerId = commentIdentity != null
        ? '${commentIdentity.dataSource}:${commentIdentity.originalId}'
        : avatarState.playerId;
    final rawNick = profile.nickname.trim().isNotEmpty
        ? profile.nickname.trim()
        : (commentIdentity?.nickname?.trim() ?? '');
    final avatarId = avatarState.avatarId > 0 ? avatarState.avatarId : null;
    return IssueReporterIdentity(
      playerId: playerId,
      nickname: rawNick.isEmpty ? null : rawNick,
      avatarId: avatarId,
    );
  }

  String _sanitizePlatformText(String raw) {
    final cleaned = raw
        .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length <= 64) return cleaned;
    return cleaned.substring(0, 64).trim();
  }

  Future<IssueEnvironmentInfo> collectEnvironmentInfo() async {
    String version = 'unknown';
    try {
      final info = await PackageInfo.fromPlatform();
      version = info.buildNumber.isEmpty
          ? 'v${info.version}'
          : 'v${info.version}+${info.buildNumber}';
    } catch (_) {}
    final basePlatform = switch (Platform.operatingSystem) {
      'android' => 'Android',
      'ios' => 'iOS',
      'windows' => 'Windows',
      'macos' => 'macOS',
      'linux' => 'Linux',
      _ => Platform.operatingSystem,
    };
    String platform = basePlatform;
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final raw = await _deviceInfoChannel
            .invokeMethod<Map<Object?, Object?>>('getDeviceInfo');
        if (raw != null) {
          final osVersion = '${raw['osVersion'] ?? ''}'.trim();
          final brand = '${raw['brand'] ?? ''}'.trim();
          final model = '${raw['model'] ?? ''}'.trim();
          final osPart =
              osVersion.isEmpty ? basePlatform : '$basePlatform $osVersion';
          String devicePart = '';
          if (Platform.isIOS) {
            devicePart = model;
          } else if (model.isNotEmpty) {
            final lowerBrand = brand.toLowerCase();
            final lowerModel = model.toLowerCase();
            devicePart = brand.isNotEmpty && !lowerModel.startsWith(lowerBrand)
                ? '$brand $model'
                : model;
          } else if (brand.isNotEmpty) {
            devicePart = brand;
          }
          final combined = devicePart.isEmpty ? osPart : '$osPart · $devicePart';
          final sanitized = _sanitizePlatformText(combined);
          if (sanitized.isNotEmpty) platform = sanitized;
        }
      } catch (_) {
        // 原生通道不可用时回退基础平台名，不阻塞提交反馈。
      }
    }
    return IssueEnvironmentInfo(appVersion: version, platform: platform);
  }

  Future<String?> loadAdminKey() async {
    try {
      final key = await SecureCredentialStore.read(CacheKeyConstant.issueAdminKey);
      final trimmed = key?.trim() ?? '';
      return trimmed.isEmpty ? null : trimmed;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAdminKey() async {
    await SecureCredentialStore.delete(CacheKeyConstant.issueAdminKey);
  }

  Future<void> verifyAndSaveAdminKey(String rawKey) async {
    final key = rawKey.trim();
    if (key.isEmpty) {
      throw StateError('管理密钥不能为空');
    }
    final response = await ApiClient.get(
      Uri.parse('${ApiUrls.AdminIssuesBaseUrl}/verify'),
      headers: {'X-Admin-Key': key},
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '验证开发者密钥',
        stage: 'verify_admin_key',
        source: 'chiffonmai',
      );
    }
    await SecureCredentialStore.write(CacheKeyConstant.issueAdminKey, key);
  }

  Future<Map<String, String>> _buildHeaders({
    bool includeJsonContentType = false,
    bool includeAdmin = true,
  }) async {
    final token = await getOrCreateClientToken();
    final adminKey = includeAdmin ? await loadAdminKey() : null;
    return {
      'X-Issues-Capabilities': 'v2',
      if (includeJsonContentType) 'Content-Type': 'application/json',
      'X-Issue-Client-Token': token,
      if (adminKey != null) 'X-Admin-Key': adminKey,
    };
  }

  Future<IssuePageResult> fetchIssues({
    String status = 'all',
    IssueVerificationStatus? verification,
    String type = 'all',
    String? label,
    String query = '',
    IssueSort sort = IssueSort.updated,
    bool mineOnly = false,
    bool includeHidden = false,
    int offset = 0,
    int limit = 20,
  }) async {
    final identity = await resolveReporterIdentity();
    final headers = await _buildHeaders();
    final params = <String, String>{
      'status': status,
      if (verification != null) 'verification': verification.apiValue,
      'type': type,
      'sort': sort.apiValue,
      'offset': '$offset',
      'limit': '$limit',
      if (label != null && label.isNotEmpty) 'label': label,
      if (query.trim().isNotEmpty) 'q': query.trim(),
      if (mineOnly) 'mine': '1',
      if (includeHidden) 'includeHidden': '1',
      if (identity.playerId != null) 'playerId': identity.playerId!,
    };
    final uri = Uri.parse(ApiUrls.IssuesBaseUrl).replace(queryParameters: params);
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载反馈列表',
        stage: 'fetch_issues',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawItems = decoded['items'] as List? ?? const [];
    return IssuePageResult(
      stats: IssueStats.fromJson(
        decoded['stats'] is Map
            ? Map<String, dynamic>.from(decoded['stats'] as Map)
            : null,
      ),
      items: rawItems
          .whereType<Map>()
          .map((e) => AppIssueSummary.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      total: (decoded['total'] as num?)?.toInt() ?? 0,
      nextOffset: (decoded['nextOffset'] as num?)?.toInt(),
    );
  }

  Future<AppIssueDetail> fetchIssueDetail(int issueId) async {
    final identity = await resolveReporterIdentity();
    final headers = await _buildHeaders();
    final uri = Uri.parse('${ApiUrls.IssuesBaseUrl}/$issueId').replace(
      queryParameters: {
        if (identity.playerId != null) 'playerId': identity.playerId!,
      },
    );
    final response = await ApiClient.get(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '加载反馈详情',
        stage: 'fetch_issue_detail',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueDetail.fromJson(decoded);
  }

  Future<AppIssueDetail> createIssue({
    required IssueType type,
    required String title,
    required String body,
    List<String> labels = const [],
    List<String> images = const [],
    String? nickname,
    String? contact,
    bool includeEnvironment = true,
    bool includeDiagnostics = false,
    String? diagnosticLog,
    int? templateVersion,
    Map<String, String>? templateFields,
    bool accountReview = false,
  }) async {
    final identity = accountReview
        ? const IssueReporterIdentity()
        : await resolveReporterIdentity();
    final env = includeEnvironment ? await collectEnvironmentInfo() : null;
    final headers = await _buildHeaders(includeJsonContentType: true);
    if (type == IssueType.feature) {
      headers.addAll(await RankingUploadGuard.participationHeaders(identity.playerId));
    }
    final effectiveNick = (nickname?.trim().isNotEmpty ?? false)
        ? nickname!.trim()
        : identity.nickname;
    // 仅在问题上报且用户明确勾选时附带私密日志，关闭时绝对不传这两个字段。
    final attachDiagnostics = type == IssueType.bug &&
        includeDiagnostics &&
        diagnosticLog != null &&
        diagnosticLog.trim().isNotEmpty;

    final response = await ApiClient.post(
      Uri.parse(ApiUrls.IssuesBaseUrl),
      headers: headers,
      body: jsonEncode({
        'type': type.apiValue,
        'title': title.trim(),
        'body': body.trim(),
        'labels': labels,
        if (images.isNotEmpty) 'images': images,
        if (identity.playerId != null) 'playerId': identity.playerId,
        if (effectiveNick != null) 'nickname': effectiveNick,
        if (identity.avatarId != null) 'avatarId': identity.avatarId,
        if (contact != null && contact.trim().isNotEmpty)
          'contact': contact.trim(),
        if (env != null) 'appVersion': env.appVersion,
        if (env != null) 'platform': env.platform,
        if (attachDiagnostics) 'includeDiagnostics': true,
        if (templateVersion != null) 'templateVersion': templateVersion,
        if (templateFields != null) 'templateFields': templateFields,
        if (attachDiagnostics) 'diagnosticLog': diagnosticLog,
      }),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '提交反馈',
        stage: 'create_issue',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueDetail.fromJson(decoded);
  }

  Future<AppIssueComment> postComment(
    int issueId,
    String body, {
    List<String> images = const [],
    bool ownIssue = false,
    bool anonymousAuthor = false,
    int? replyToCommentId,
  }) async {
    final identity = anonymousAuthor
        ? const IssueReporterIdentity()
        : await resolveReporterIdentity();
    final headers = await _buildHeaders(includeJsonContentType: true);
    if (!ownIssue) {
      headers.addAll(await RankingUploadGuard.participationHeaders(identity.playerId));
    } else if (identity.playerId != null) {
      headers.addAll(await CommunityProfileAuthorization.ownerHeaders(identity.playerId!));
    }
    final response = await ApiClient.post(
      Uri.parse('${ApiUrls.IssuesBaseUrl}/$issueId/comments'),
      headers: headers,
      body: jsonEncode({
        'body': body.trim(),
        if (images.isNotEmpty) 'images': images,
        if (replyToCommentId != null) 'replyToCommentId': replyToCommentId,
        if (identity.playerId != null) 'playerId': identity.playerId,
        if (identity.nickname != null) 'nickname': identity.nickname,
        if (identity.avatarId != null) 'avatarId': identity.avatarId,
      }),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '发表回复',
        stage: 'post_issue_comment',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueComment.fromJson(
      Map<String, dynamic>.from(decoded['comment'] as Map),
    );
  }

  Future<({bool hasUpvoted, int upvoteCount})> toggleUpvote(int issueId) async {
    final identity = await resolveReporterIdentity();
    final headers = await _buildHeaders(includeJsonContentType: true);
    headers.addAll(await RankingUploadGuard.participationHeaders(identity.playerId));
    final response = await ApiClient.post(
      Uri.parse('${ApiUrls.IssuesBaseUrl}/$issueId/upvote'),
      headers: headers,
      body: jsonEncode({
        if (identity.playerId != null) 'playerId': identity.playerId,
      }),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '同求投票',
        stage: 'upvote_issue',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return (
      hasUpvoted: decoded['hasUpvoted'] == true,
      upvoteCount: (decoded['upvoteCount'] as num?)?.toInt() ?? 0,
    );
  }

  Future<AppIssueDetail> updateAuthorState(int issueId, IssueStatus status) async {
    final headers = await _buildHeaders(includeJsonContentType: true);
    final response = await ApiClient.patch(
      Uri.parse('${ApiUrls.IssuesBaseUrl}/$issueId/state'),
      headers: headers,
      body: jsonEncode({'status': status.apiValue}),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '更新反馈状态',
        stage: 'update_author_state',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueDetail.fromJson(decoded);
  }

  /// 作者本人修改反馈（类型、标题、正文、标签与附图）。
  Future<AppIssueDetail> updateMyIssue(
    int issueId, {
    required IssueType type,
    required String title,
    required String body,
    List<String> labels = const [],
    List<String> images = const [],
    IssueType? previousType,
    bool anonymousAuthor = false,
  }) async {
    final identity = anonymousAuthor
        ? const IssueReporterIdentity()
        : await resolveReporterIdentity();
    final headers = await _buildHeaders(includeJsonContentType: true);
    if (identity.playerId != null) {
      headers.addAll(
        await CommunityProfileAuthorization.ownerHeaders(identity.playerId!),
      );
    }
    if (type == IssueType.feature && previousType != IssueType.feature) {
      headers.addAll(
        await RankingUploadGuard.participationHeaders(identity.playerId),
      );
    }
    final response = await ApiClient.patch(
      Uri.parse('${ApiUrls.IssuesBaseUrl}/$issueId'),
      headers: headers,
      body: jsonEncode({
        'type': type.apiValue,
        'title': title.trim(),
        'body': body.trim(),
        'labels': labels,
        'images': images,
        if (identity.playerId != null) 'playerId': identity.playerId,
      }),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '编辑反馈',
        stage: 'author_update_issue',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueDetail.fromJson(decoded);
  }

  /// 作者本人删除已提交反馈。
  Future<void> deleteMyIssue(
    int issueId, {
    bool anonymousAuthor = false,
  }) async {
    final identity = anonymousAuthor
        ? const IssueReporterIdentity()
        : await resolveReporterIdentity();
    final headers = await _buildHeaders();
    if (identity.playerId != null) {
      headers.addAll(
        await CommunityProfileAuthorization.ownerHeaders(identity.playerId!),
      );
    }
    final uri = Uri.parse('${ApiUrls.IssuesBaseUrl}/$issueId').replace(
      queryParameters: {
        if (identity.playerId != null) 'playerId': identity.playerId!,
      },
    );
    final response = await ApiClient.delete(uri, headers: headers);
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '删除反馈',
        stage: 'author_delete_issue',
        source: 'chiffonmai',
      );
    }
  }

  /// 删除本人评论，返回删除后包含最新回复引用和计数的反馈详情。
  Future<AppIssueDetail> deleteMyComment(
    int issueId,
    int commentId, {
    bool anonymousAuthor = false,
  }) async {
    const stage = 'author_delete_issue_comment';
    final title = appL10n.flowCouldNotDeleteComment;
    try {
      final playerId = anonymousAuthor
          ? null
          : (await resolveReporterIdentity()).playerId;
      final headers = await _buildHeaders();
      if (playerId != null) {
        headers.addAll(await CommunityProfileAuthorization.ownerHeaders(playerId));
      }
      final uri = Uri.parse(
        '${ApiUrls.IssuesBaseUrl}/$issueId/comments/$commentId',
      ).replace(queryParameters: {if (playerId != null) 'playerId': playerId});
      final response = await ApiClient.delete(uri, headers: headers);
      if (response.statusCode != 200) {
        throw ApiClient.parseError(
          response,
          title: title,
          stage: stage,
          source: 'chiffonmai',
        );
      }
      try {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is! Map<String, dynamic> || data['success'] != true) {
          throw ApiClient.parseError(
            response,
            title: title,
            stage: stage,
            source: 'chiffonmai',
            fallbackCode: 'SRV-COMMENT-DELETE',
          );
        }
        final detail = AppIssueDetail.fromJson(data);
        if (data['deletedCommentId'] != commentId ||
            detail.issue.id != issueId ||
            data['comments'] is! List ||
            detail.comments.any((comment) => comment.id == commentId)) {
          throw const FormatException();
        }
        return detail;
      } on AppError {
        rethrow;
      } catch (_) {
        // 服务端可能已完成删除，先引导刷新核对，避免重复操作。
        throw AppError(
          code: 'SRV-COMMENT-DELETE',
          userMessage: appL10n.helpDeleted,
          retryable: false,
        );
      }
    } catch (error, stack) {
      throw AppErrorMapper.from(
        error,
        stack: stack,
        title: title,
        stage: stage,
        source: 'chiffonmai',
      );
    }
  }

  Future<AppIssueDetail> adminUpdateIssue(
    int issueId, {
    IssueStatus? status,
    IssueVerificationStatus? verificationStatus,
    IssueType? type,
    List<String>? labels,
    String? targetVersion,
    bool? isPinned,
    bool? isHidden,
    String? note,
  }) async {
    final headers = await _buildHeaders(includeJsonContentType: true);
    final payload = <String, dynamic>{
      if (status != null) 'status': status.apiValue,
      if (verificationStatus != null)
        'verificationStatus': verificationStatus.apiValue,
      if (type != null) 'type': type.apiValue,
      if (labels != null) 'labels': labels,
      if (targetVersion != null) 'targetVersion': targetVersion,
      if (isPinned != null) 'isPinned': isPinned,
      if (isHidden != null) 'isHidden': isHidden,
      if (note != null && note.trim().isNotEmpty) 'note': note.trim(),
    };
    final response = await ApiClient.patch(
      Uri.parse('${ApiUrls.AdminIssuesBaseUrl}/$issueId'),
      headers: headers,
      body: jsonEncode(payload),
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '开发者更新反馈',
        stage: 'admin_update_issue',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueDetail.fromJson(decoded);
  }

  Future<AppIssueDetail> adminPostComment(
    int issueId, {
    required String body,
    List<String> images = const [],
    IssueStatus? status,
    IssueVerificationStatus? verificationStatus,
    String? targetVersion,
    int? replyToCommentId,
  }) async {
    final headers = await _buildHeaders(includeJsonContentType: true);
    final response = await ApiClient.post(
      Uri.parse('${ApiUrls.AdminIssuesBaseUrl}/$issueId/comments'),
      headers: headers,
      body: jsonEncode({
        'body': body.trim(),
        if (images.isNotEmpty) 'images': images,
        if (replyToCommentId != null) 'replyToCommentId': replyToCommentId,
        if (status != null) 'status': status.apiValue,
        if (verificationStatus != null)
          'verificationStatus': verificationStatus.apiValue,
        if (targetVersion != null) 'targetVersion': targetVersion,
      }),
    );
    if (response.statusCode != 201 && response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '发送官方回复',
        stage: 'admin_post_comment',
        source: 'chiffonmai',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return AppIssueDetail.fromJson(decoded);
  }

  Future<void> adminDeleteIssue(int issueId) async {
    final headers = await _buildHeaders();
    final response = await ApiClient.delete(
      Uri.parse('${ApiUrls.AdminIssuesBaseUrl}/$issueId'),
      headers: headers,
    );
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '删除反馈',
        stage: 'admin_delete_issue',
        source: 'chiffonmai',
      );
    }
  }
}
