import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../l10n/AppMessages.dart';
import '../../utils/ApiClient.dart';
import '../Community/CommunityProfileAuthorization.dart';
import 'RankingUploadGuard.dart';

/// 在 bindIdentity 之后读取目标账号的偏好。两个榜分别确认，部分失败只重试未完成项。
abstract final class RankingRemoval {
  static const _rating = CacheKeyConstant.pendingRatingRemoval;
  static const _songs = CacheKeyConstant.pendingSongRemoval;

  static Future<void> savePreferences(
    SharedPreferences prefs,
    String playerId, {
    required bool? participate,
    required bool showNickname,
    required bool? showBriefProfile,
  }) async {
    // 授权后的自动刷新没有新的隐私选择。
    if (participate == null) return;
    final wasParticipating =
        prefs.getBool(CacheKeyConstant.participateRankings);
    for (final key in [_rating, _songs]) {
      if (participate && prefs.containsKey(key)) {
        await prefs.remove(key);
      } else if (!participate && wasParticipating == true) {
        await prefs.setString(key, playerId);
      }
    }
    await prefs.setBool(CacheKeyConstant.participateRankings, participate);
    await prefs.setBool(CacheKeyConstant.showNickname, showNickname);
    await prefs.setBool(
      CacheKeyConstant.showBriefProfile,
      participate &&
          showNickname &&
          (showBriefProfile ??
              prefs.getBool(CacheKeyConstant.showBriefProfile) ??
              false),
    );
  }

  static Future<void> flush(
    SharedPreferences prefs,
    String playerId, {
    Future<Map<String, String>> Function(String) ownerHeaders =
        CommunityProfileAuthorization.ownerHeaders,
  }) async {
    final pending = [
      for (final key in [_rating, _songs])
        if (prefs.getString(key) == playerId) key,
    ];
    if (pending.isEmpty) return;
    final awmc = playerId.startsWith('awmc:');
    var needsAuth = false;
    try {
      final headers = await ownerHeaders(playerId);
      // AWMC 必须有本人论坛授权。水鱼和落雪还允许使用该账号的自动同步管理凭据。
      needsAuth = (headers['Authorization'] ?? '').isEmpty &&
          (awmc || (headers['X-Auto-Sync-Token'] ?? '').isEmpty);
      if (!needsAuth) {
        final outcomes = await Future.wait(pending.map((key) async {
          final base = key == _rating
              ? '${ApiUrls.RankingsBaseUrl}/user'
              : '${ApiUrls.SongRankingsBaseUrl}/player';
          final response = await ApiClient.delete(
            Uri.parse('$base/${Uri.encodeComponent(playerId)}'),
            headers: headers,
          );
          if (response.statusCode == 401 || response.statusCode == 403) {
            needsAuth = true;
            return false;
          }
          if (response.statusCode != 200) return false;
          final body = jsonDecode(response.body);
          if (body is! Map || body['success'] != true) return false;
          await prefs.remove(key);
          return true;
        }));
        if (outcomes.every((ok) => ok)) return;
      }
    } catch (_) {
      // 保留没有收到成功确认的操作，下一次刷新同一账号时再试。
    }
    throw RankingUploadException(
      !needsAuth
          ? appL10n.errSuggestionRetryLater
          : awmc
              ? appL10n.svcAddYourAWMCNETQQNumberIn
              : appL10n.errSuggestionReauth,
      RankingUploadIssue.failed,
      isRemoval: true,
    );
  }
}
