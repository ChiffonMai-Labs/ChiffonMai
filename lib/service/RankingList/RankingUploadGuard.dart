import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../entity/DivingFish/Song.dart';
import '../../l10n/AppMessages.dart';
import '../../manager/AWMC/AwmcForumOAuthManager.dart';
import '../../utils/ApiClient.dart';
import '../../utils/AppError.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../Community/CommunityProfileAuthorization.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/SongFilterUtil.dart';

/// 排行榜上传资格状态。
enum RankingGuardState { normal, frozen, blacklisted }

/// 排行榜上传没有完成的原因类别，决定独立对话框的语气。
enum RankingUploadIssue {
  awmcAuthorization,
  rejected,
  frozen,
  blacklisted,
  upgradeRequired,
  maintenance,
  failed,
}

/// 排行榜上传没有全部完成。成绩本身已经刷新并保存，
/// 所以由独立的「排行榜上传未完成」对话框展示，不当作刷新失败。
class RankingUploadException implements Exception {
  /// 已本地化的具体原因。
  final String message;
  final RankingUploadIssue issue;
  final bool isRemoval;

  final String? awmcQq;

  const RankingUploadException(this.message, this.issue,
      {this.isRemoval = false, this.awmcQq});

  static RankingUploadIssue issueOf(String? code) => switch (code) {
        'AWMC_OAUTH_REQUIRED' => RankingUploadIssue.awmcAuthorization,
        'UPLOAD_REJECTED' => RankingUploadIssue.rejected,
        'RANKING_FROZEN' => RankingUploadIssue.frozen,
        'RANKING_BLACKLISTED' => RankingUploadIssue.blacklisted,
        'CLIENT_UPGRADE_REQUIRED' || 'RANKING_SEASON_MISMATCH' =>
          RankingUploadIssue.upgradeRequired,
        'DX_MAINTENANCE' => RankingUploadIssue.maintenance,
        _ => RankingUploadIssue.failed,
      };

  @override
  String toString() => message;
}

/// 一次预检的结果。[ok] 为 true 时 [ticket] 可能为空（服务端尚未部署守卫或暂不可用）。
class RankingPrecheckResult {
  final bool ok;
  final String? ticket;

  /// 不通过时给用户看的完整说明（已本地化）。
  final String? message;
  final String? code;

  const RankingPrecheckResult.passed(this.ticket)
      : ok = true,
        message = null,
        code = null;

  const RankingPrecheckResult.blocked(this.code, this.message)
      : ok = false,
        ticket = null;
}

/// 排行榜上传守卫的客户端部分（服务端见 server/upload-guard.js）。
///
/// 上传前先把本次的 Rating 与全部成绩交给服务端一次性校验，通过后拿到
/// 10 分钟有效的凭证，Rating 榜与单曲榜上传都带上它：任何一处不合法就整次都不写入。
///
/// 冻结 / 黑名单状态按完整账号记在本地，「参与排行榜」勾选框据此禁用并说明原因。
class RankingUploadGuard {
  RankingUploadGuard._();

  // 用本次计算使用的曲库识别赛季，旧缓存不能仅凭客户端版本进入新榜。
  static Map<String, String> seasonHeaders(Iterable<dynamic>? songs) {
    return {
      if (songs != null && SongFilterUtil.hasDx2027Catalog(songs.whereType<Song>()))
        'X-Ranking-Season': '2027',
    };
  }

  static const String ticketHeader = 'X-Upload-Ticket';
  static const String _stateKeyPrefix = 'ranking_guard_state_';

  /// 各数据源（shuiyu / luoxue / awmc）当前的上传资格状态。
  static final ValueNotifier<Map<String, RankingGuardState>> states =
      ValueNotifier(const {});

  static final _queries = <String, Future<RankingGuardState?>>{};
  static final _since = <String, DateTime?>{};
  static DateTime? since(String player) => _since[player];
  static String? _appVersion;

  /// 最近一次被守卫拒绝的原因代码（本轮预检开始时清空），用来区分拒绝 / 冻结 / 拉黑。
  static String? lastBlockedCode;

  static Future<String?> currentPlayer([String? key]) async {
    final source = key == null
        ? CurrentDataSourceNotifier.instance.value
        : RefreshDataSource.tryFromKey(key);
    if (source == null) return null;
    final marker = (await SharedPreferences.getInstance()).getString(source.userIdCacheKey);
    return marker != null && marker.startsWith('${source.key}:') &&
        RefreshDataSource.parseUserIdMarker(marker) != null ? marker : null;
  }

  static Future<void> load() async {
    for (final source in RefreshDataSource.values) {
      final player = await currentPlayer(source.key);
      _publish(source.key, player == null ? RankingGuardState.normal : await _cached(player));
    }
  }

  static Future<RankingGuardState> _cached(String player) async {
    final prefs = await SharedPreferences.getInstance();
    return _parseState(prefs.getString('$_stateKeyPrefix$player'));
  }

  static void _publish(String source, RankingGuardState state) {
    if ((states.value[source] ?? RankingGuardState.normal) == state) return;
    states.value = {...states.value, source: state}
      ..removeWhere((_, value) => value == RankingGuardState.normal);
  }

  static Future<void> _setState(String player, RankingGuardState state) async {
    final source = player.split(':').first;
    final prefs = await SharedPreferences.getInstance();
    final key = '$_stateKeyPrefix$player';
    if (state == RankingGuardState.normal) {
      if (prefs.containsKey(key)) await prefs.remove(key);
    } else if (prefs.getString(key) != state.name) {
      await prefs.setString(key, state.name);
    }
    if (await currentPlayer(source) == player) _publish(source, state);
  }

  static Future<void> refreshSource(String? source) async {
    if (source == null) return;
    final id = await currentPlayer(source);
    if (id == null) {
      _publish(source, RankingGuardState.normal);
      return;
    }
    final cached = await _cached(id);
    if (await currentPlayer(source) != id) return;
    _publish(source, cached);
    await refreshStatus(id);
  }

  static Future<Map<String, String>> _headers() async {
    try {
      _appVersion ??= (await PackageInfo.fromPlatform()).version;
    } catch (_) {}
    return {
      'Content-Type': 'application/json',
      if (_appVersion != null) 'X-App-Version': _appVersion!,
    };
  }

  // 同一账号并发检查共享请求，失败时仅使用该账号的本地状态。服务端仍逐笔核对。
  static Future<RankingGuardState?> refreshStatus(String playerId) =>
      _queries.putIfAbsent(playerId, () => _fetch(playerId).whenComplete(() {
        _queries.remove(playerId);
      }));

  static Future<RankingGuardState?> _fetch(String playerId) async {
    try {
      final response = await ApiClient.get(
        Uri.parse('${ApiUrls.UploadGuardStatusUrl}/${Uri.encodeComponent(playerId)}'),
        headers: await _headers(), timeout: const Duration(seconds: 5));
      if (response.statusCode != 200) return null;
      final body = json.decode(response.body);
      if (body is! Map || body['success'] != true ||
          !RankingGuardState.values.any((s) => s.name == body['status'])) {
        return null;
      }
      final state = _parseState(body['status']);
      final date = body[state == RankingGuardState.blacklisted ? 'blacklistedAt' : 'frozenAt'];
      _since[playerId] = DateTime.tryParse('$date')?.toLocal();
      await _setState(playerId, state);
      return state;
    } catch (e) {
      debugPrint('[RankingGuard] 查询资格失败: $e');
      return null;
    }
  }

  static Future<void> check(String? player, {bool experience = false}) async {
    if (player == null || player.isEmpty) throw loginError();
    final status = await refreshStatus(player) ?? await _cached(player);
    if (status == RankingGuardState.blacklisted ||
        (experience && status == RankingGuardState.frozen)) {
      final frozen = status == RankingGuardState.frozen;
      throw AppError(code: frozen ? 'ACCOUNT-FROZEN' : 'ACCOUNT-BLACKLISTED',
        userMessage: frozen ? appL10n.participationFrozen : appL10n.participationDenied,
        retryable: false);
    }
  }

  static AppError loginError() => AppError(code: 'ACCOUNT-REQUIRED',
      userMessage: appL10n.participationLogin, retryable: false);

  static Future<Map<String,String>> participationHeaders(String? player) async {
    if (player == null) throw loginError();
    await check(player);
    final headers = await CommunityProfileAuthorization.ownerHeaders(player);
    if (!headers.containsKey('Authorization') && !headers.containsKey('X-Auto-Sync-Token')) {
      throw loginError();
    }
    return headers;
  }

  static RankingGuardState _parseState(Object? raw) =>
      RankingGuardState.values.where((v) => v.name == raw).firstOrNull ??
      RankingGuardState.normal;

  /// 上传前预检。[records] 为本次要参与单曲榜的成绩（已在本地剔除不合法的记录），
  /// [titles] 用来把违规项换成曲名展示。
  ///
  /// 网络失败、服务端还没有这个接口（404）或校验服务暂不可用时放行，
  /// 由各上传接口自己的校验兜底，不因为守卫本身的故障阻断正常玩家。
  static Future<RankingPrecheckResult> precheck({
    required String playerId,
    required int totalRating,
    required int best35Rating,
    required int best15Rating,
    required List<Map<String, dynamic>> records,
    List<Song>? songs,
    Map<String, String> titles = const {},
  }) async {
    lastBlockedCode = null;
    try {
      final awmc = playerId.startsWith('awmc:');
      final auth = awmc
          ? await AwmcForumOAuthManager.authHeaders(playerId.substring(5))
          : const <String, String>{};
      if (awmc && auth.isEmpty) {
        return RankingPrecheckResult.blocked(
            'AWMC_OAUTH_REQUIRED', appL10n.helpAwmcAuthTitle);
      }
      final response = await ApiClient.postGzip(
        Uri.parse(ApiUrls.UploadGuardCheckUrl),
        headers: {
          ...await _headers(),
          ...seasonHeaders(songs),
          ...auth,
        },
        body: {
          'playerId': playerId,
          'rating': {
            'total': totalRating,
            'best35': best35Rating,
            'best15': best15Rating,
          },
          'records': records,
        },
        timeout: const Duration(seconds: 60),
      );
      final body = _decode(response.body);
      if (response.statusCode == 200 && body?['success'] == true) {
        await _setState(playerId, RankingGuardState.normal);
        return RankingPrecheckResult.passed(body?['ticket'] as String?);
      }
      final blocked = blockedFromResponse(
          playerId, response.statusCode, body,
          titles: titles);
      return blocked ?? const RankingPrecheckResult.passed(null);
    } catch (e) {
      debugPrint('[RankingGuard] 预检失败，交由上传接口兜底: $e');
      return const RankingPrecheckResult.passed(null);
    }
  }

  static Map<String, dynamic>? _decode(String text) {
    try {
      final value = json.decode(text);
      return value is Map<String, dynamic> ? value : null;
    } catch (_) {
      return null;
    }
  }

  /// 把守卫的拒绝响应转成提示；不是守卫的响应时返回 null。
  /// 上传接口（Rating 榜、单曲榜）收到非 200 时也用它解析。
  static RankingPrecheckResult? blockedFromResponse(
    String playerId,
    int statusCode,
    Map<String, dynamic>? body, {
    Map<String, String> titles = const {},
  }) {
    final code = body?['code']?.toString();
    // 预检和两种榜单写入共用，普通网络错误或其他来源的 401 不触发授权。
    if (playerId.startsWith('awmc:') &&
        (code == 'AWMC_OAUTH_REQUIRED' ||
            body?['errorCode'] == 'AUTH-AWMC-OAUTH-REQUIRED' ||
            (statusCode == 403 &&
                (code == 'OWNER_MISMATCH' ||
                    body?['errorCode'] == 'AUTH-OWNER-MISMATCH')))) {
      lastBlockedCode = 'AWMC_OAUTH_REQUIRED';
      return RankingPrecheckResult.blocked(
          lastBlockedCode, appL10n.helpAwmcAuthTitle);
    }
    if (const {
      'RANKING_FROZEN',
      'RANKING_BLACKLISTED',
      'CLIENT_UPGRADE_REQUIRED',
      'UPLOAD_REJECTED',
    }.contains(code)) {
      lastBlockedCode = code;
    }
    switch (code) {
      case 'DX_MAINTENANCE':
      case 'RANKING_SEASON_MISMATCH':
        lastBlockedCode = code;
        return RankingPrecheckResult.blocked(
            code, body?['userMessage']?.toString() ?? '排行榜暂未开放上传，请关注 App 公告。');
      case 'RANKING_FROZEN':
        _setState(playerId, RankingGuardState.frozen);
        return RankingPrecheckResult.blocked(
            code, appL10n.rankingGuardFrozen);
      case 'RANKING_BLACKLISTED':
        _setState(playerId, RankingGuardState.blacklisted);
        return RankingPrecheckResult.blocked(
            code, appL10n.rankingGuardBlacklisted);
      case 'CLIENT_UPGRADE_REQUIRED':
        return RankingPrecheckResult.blocked(
            code, appL10n.rankingGuardUpgradeRequired);
      case 'UPLOAD_REJECTED':
        final violations = (body?['violations'] as List?) ?? const [];
        final reasons = <String>{
          for (final item in violations.whereType<Map>())
            _describe(item, titles),
        }.take(3).join('；');
        final left = (body?['strikesLeft'] as num?)?.toInt() ?? 0;
        return RankingPrecheckResult.blocked(
          code,
          appL10n.rankingGuardRejected(
              reasons.isEmpty ? appL10n.rankingGuardReasonInvalid : reasons,
              left.toString()),
        );
      default:
        return null;
    }
  }

  static String _describe(Map item, Map<String, String> titles) {
    final songId = item['songId']?.toString();
    final level = (item['levelIndex'] as num?)?.toInt();
    String chart() {
      final title = songId == null ? '' : (titles[songId] ?? songId);
      final label = level == null
          ? ''
          : ChartDifficulty.labelOf(level,
              isUtage: (songId?.length ?? 0) >= 6);
      return '$title $label'.trim();
    }

    switch (item['code']) {
      case 'RATING_OVER_LIMIT':
        return appL10n.rankingGuardReasonRating;
      case 'UNKNOWN_SONG':
        return appL10n.rankingGuardReasonUnknownSong(chart());
      case 'UNRELEASED_SONG':
        return appL10n.rankingGuardReasonUnreleased(chart());
      case 'LEVEL_OUT_OF_RANGE':
        return appL10n.rankingGuardReasonLevel(chart());
      case 'ACHIEVEMENT_OVER_LIMIT':
        return appL10n.rankingGuardReasonAchievement(chart());
      case 'DX_OVER_LIMIT':
        return appL10n.rankingGuardReasonDx(chart());
      default:
        return appL10n.rankingGuardReasonInvalid;
    }
  }
}
