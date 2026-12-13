import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:my_first_flutter_app/constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/manager/DivingFish/DivingFishProbeManager.dart';
import 'package:my_first_flutter_app/service/Account/AccountCredentialVault.dart';
import 'package:my_first_flutter_app/service/Community/PlayerExperienceService.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:my_first_flutter_app/utils/CurrentDataSourceNotifier.dart';
import 'package:my_first_flutter_app/utils/DivingFishMaskStatus.dart';
import 'package:my_first_flutter_app/utils/ExternalLaunchUtil.dart';
import 'package:my_first_flutter_app/utils/LoginStateNotifier.dart';
import 'package:my_first_flutter_app/utils/SecureCredentialStore.dart';

/// 一次水鱼 Web OAuth 登录事务（由服务端签发 state 与 PKCE）。
class DivingFishOAuthSession {
  final String sessionId;
  final String authorizeUrl;
  final int expiresInSeconds;

  const DivingFishOAuthSession({
    required this.sessionId,
    required this.authorizeUrl,
    required this.expiresInSeconds,
  });
}

enum DivingFishOAuthPollStatus {
  pending,
  completed,
  failed,
  expired,
}

class DivingFishOAuthPollResult {
  final DivingFishOAuthPollStatus status;
  final String qq;
  final String sub;
  final String username;
  final String nickname;
  final String plate;
  final int additionalRating;
  final bool privacy;
  final bool writeAuthorized;
  final String authToken;
  final int? tokenExpiresAt;
  final String? errorCode;
  final String? error;

  const DivingFishOAuthPollResult({
    required this.status,
    this.qq = '',
    this.sub = '',
    this.username = '',
    this.nickname = '',
    this.plate = '',
    this.additionalRating = 0,
    this.privacy = false,
    this.writeAuthorized = false,
    this.authToken = '',
    this.tokenExpiresAt,
    this.errorCode,
    this.error,
  });
}

/// 水鱼账号 OAuth 绑定与会话管理封装。
/// 后端持有 client_secret 与 refresh_token；App 持有服务端签发的 `fish_v1` 会话令牌，
/// 好友对比等旧场景仍兼容使用设备码绑定流程。
class DivingFishOAuthManager {
  static final DivingFishOAuthManager _instance =
      DivingFishOAuthManager._internal();
  static final RegExp _qqRe = RegExp(r'^[1-9]\d{4,11}$');

  /// 最近一次查询到的授权状态：true=已授权，false=未授权，null=未查询或查询失败。
  /// 绑定与授权管理的状态标签与水鱼授权对话框共用这一份。
  final ValueNotifier<bool?> authorizationState = ValueNotifier(null);

  /// 最近一次查询到的写入授权状态（`prober.records.write`）：
  /// true=支持免导入 Token 写入，false=旧授权仅含读取或未授权，null=未查询或查询失败。
  final ValueNotifier<bool?> writeAuthorizationState = ValueNotifier(null);

  factory DivingFishOAuthManager() => _instance;
  DivingFishOAuthManager._internal() {
    // 资料刷新早于登录态写入，那次查询会落空，所以登录态一变就重新查询。
    LoginStateNotifier.instance.addListener(_onLoginStateChanged);
  }

  void _onLoginStateChanged() {
    refreshAuthorization().catchError((Object error) {
      debugPrint('刷新水鱼授权状态失败：$error');
    });
  }

  // ===========================================================================
  // 本地 Web OAuth 会话令牌（fish_v1）
  // ===========================================================================

  static bool _isCurrentToken(String token) {
    final parts = token.split('.');
    if (parts.length != 3 || parts[0] != 'fish_v1') return false;
    try {
      final payload = jsonDecode(utf8.decode(base64Url.decode(
        base64Url.normalize(parts[1]),
      )));
      final exp = payload is Map ? payload['exp'] : null;
      return exp is int && exp * 1000 > DateTime.now().millisecondsSinceEpoch;
    } on FormatException {
      return false;
    }
  }

  static Future<String?> readAuthToken({String? expectedQq}) async {
    try {
      final token =
          (await SecureCredentialStore.read(CacheKeyConstant.fishOAuthToken))
                  ?.trim() ??
              '';
      if (!_isCurrentToken(token)) return null;
      final verifiedQq = (await SecureCredentialStore.read(
                  CacheKeyConstant.fishOAuthVerifiedQq))
              ?.trim() ??
          '';
      if (!_qqRe.hasMatch(verifiedQq)) return null;
      final expected = expectedQq?.trim() ?? '';
      if (expected.isNotEmpty && verifiedQq != expected) {
        return null;
      }
      return token;
    } catch (_) {
      return null;
    }
  }

  static Future<String?> readVerifiedQq() async {
    if (await readAuthToken() == null) return null;
    try {
      final qq = (await SecureCredentialStore.read(
                  CacheKeyConstant.fishOAuthVerifiedQq))
              ?.trim() ??
          '';
      return _qqRe.hasMatch(qq) ? qq : null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> hasValidOAuthSession({String? expectedQq}) async =>
      (await readAuthToken(expectedQq: expectedQq)) != null;

  static Future<Map<String, String>> authHeaders({String? expectedQq}) async {
    final token = await readAuthToken(expectedQq: expectedQq);
    return token == null ? const {} : {'X-Fish-OAuth-Token': token};
  }

  /// 保存水鱼 OAuth 登录授权得到的 QQ 与服务端会话令牌，并写入分账号凭据库。
  static Future<void> saveAuthorizedSession({
    required String qq,
    required String authToken,
    String username = '',
    bool? writeAuthorized,
  }) async {
    final normalizedQq = qq.trim();
    final normalizedToken = authToken.trim();
    if (!_qqRe.hasMatch(normalizedQq) || !_isCurrentToken(normalizedToken)) {
      throw const FormatException('水鱼 OAuth 授权结果无效');
    }
    final prefs = await SharedPreferences.getInstance();
    final prevVerifiedQq =
        (await SecureCredentialStore.read(CacheKeyConstant.fishOAuthVerifiedQq))
                ?.trim() ??
            '';
    final prevBindQq =
        prefs.getString(CacheKeyConstant.probeDivingFishBindQQ)?.trim() ?? '';
    final prevQq = prevVerifiedQq.isNotEmpty ? prevVerifiedQq : prevBindQq;
    if (prevQq.isNotEmpty && prevQq != normalizedQq) {
      await AccountCredentialVault.snapshotActiveSlotToVault(
          RefreshDataSource.shuiyu, prevQq);
      // 不同水鱼账号之间不继承手动保存的成绩导入 Token。
      await SecureCredentialStore.delete(
          CacheKeyConstant.probeDivingFishImportToken);
    }

    await SecureCredentialStore.write(
        CacheKeyConstant.fishOAuthToken, normalizedToken);
    await SecureCredentialStore.write(
        CacheKeyConstant.fishOAuthVerifiedQq, normalizedQq);
    await prefs.setString(
        CacheKeyConstant.probeDivingFishBindQQ, normalizedQq);

    // 清除旧账密 JWT，避免混用旧通道鉴权。
    await SecureCredentialStore.delete(CacheKeyConstant.probeDivingFishToken);
    await DivingFishMaskStatus.instance.clear();
    await AccountCredentialVault.saveShuiyu(
      qq: normalizedQq,
      username: username,
      authToken: normalizedToken,
      legacyJwt: '',
      mask: false,
    );

    _instance.authorizationState.value = true;
    _instance.writeAuthorizationState.value = writeAuthorized;
    LoginStateNotifier.setLoggedIn(true);
    unawaited(PlayerExperienceService.instance
        .onAccountAuthenticated('shuiyu:$normalizedQq'));
  }

  /// 切换账号后非阻塞地同步内存中的授权状态通知器，再后台核验详情。
  Future<void> syncStateFromStorage() async {
    final qq = await readVerifiedQq();
    if (qq == null) {
      authorizationState.value = null;
      writeAuthorizationState.value = null;
      return;
    }
    authorizationState.value = true;
    unawaited(checkAuthorization(qq));
  }

  /// 清除本机水鱼 OAuth 会话，并尽力通知服务端撤销上游 refresh_token。
  static Future<void> clearAuthorizedSession({bool notifyServer = true}) async {
    String? token;
    try {
      token =
          (await SecureCredentialStore.read(CacheKeyConstant.fishOAuthToken))
              ?.trim();
    } catch (_) {}
    if (notifyServer && token != null && token.isNotEmpty) {
      try {
        await ApiClient.post(
          Uri.parse(ApiUrls.ProberOAuthLogoutUrl),
          headers: {
            'Content-Type': 'application/json',
            'X-Fish-OAuth-Token': token,
          },
          body: '{}',
          timeout: const Duration(seconds: 5),
        );
      } catch (_) {}
    }
    try {
      await SecureCredentialStore.delete(CacheKeyConstant.fishOAuthToken);
      await SecureCredentialStore.delete(CacheKeyConstant.fishOAuthVerifiedQq);
    } catch (_) {}
    _instance.authorizationState.value = null;
    _instance.writeAuthorizationState.value = null;
  }

  // ===========================================================================
  // Web OAuth（Authorization Code + PKCE）客户端流程
  // ===========================================================================

  Future<({DivingFishOAuthSession? session, String? error})>
      startOAuthSession() async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiUrls.ProberOAuthStartUrl),
        headers: {'Content-Type': 'application/json'},
        body: '{}',
        timeout: const Duration(seconds: 15),
      );
      final data = _tryDecodeMap(response.body);
      if (response.statusCode == 200 && data != null) {
        final sessionId = (data['sessionId'] as String?)?.trim() ?? '';
        final authorizeUrl = (data['authorizeUrl'] as String?)?.trim() ?? '';
        final expires = (data['expiresInSeconds'] as num?)?.toInt() ?? 600;
        if (sessionId.isNotEmpty && authorizeUrl.isNotEmpty) {
          return (
            session: DivingFishOAuthSession(
              sessionId: sessionId,
              authorizeUrl: authorizeUrl,
              expiresInSeconds: expires,
            ),
            error: null,
          );
        }
      }
      final msg = _extractErrorMessage(data) ??
          '发起水鱼 OAuth 授权失败（HTTP ${response.statusCode}）';
      return (session: null, error: msg);
    } catch (e) {
      debugPrint('发起水鱼 OAuth 异常: $e');
      return (session: null, error: '网络请求失败，无法连接授权服务，请稍后重试');
    }
  }

  Future<DivingFishOAuthPollResult> pollOAuthStatus(String sessionId) async {
    try {
      final response = await ApiClient.get(
        Uri.parse(ApiUrls.ProberOAuthStatusUrl),
        headers: {'X-Fish-OAuth-Session': sessionId},
        timeout: const Duration(seconds: 10),
      );
      final data = _tryDecodeMap(response.body);
      if (response.statusCode == 404 || data?['status'] == 'expired') {
        return DivingFishOAuthPollResult(
          status: DivingFishOAuthPollStatus.expired,
          error: _extractErrorMessage(data) ?? '授权会话已过期，请重新发起授权',
        );
      }
      if (response.statusCode == 200 && data != null) {
        final status = (data['status'] as String?) ?? '';
        if (status == 'completed') {
          final qq = (data['qq'] as String?)?.trim() ?? '';
          final sub = (data['sub'] as String?)?.trim() ?? '';
          final username = (data['username'] as String?)?.trim() ?? '';
          final nickname = (data['nickname'] as String?)?.trim() ?? '';
          final plate = (data['plate'] as String?)?.trim() ?? '';
          final additionalRating =
              (data['additionalRating'] as num?)?.toInt() ?? 0;
          final privacy = data['privacy'] == true;
          final writeAuthorized = data['writeAuthorized'] == true;
          final authToken = (data['authToken'] as String?)?.trim() ?? '';
          final tokenExpiresAt = (data['tokenExpiresAt'] as num?)?.toInt();
          if (_qqRe.hasMatch(qq) && _isCurrentToken(authToken)) {
            return DivingFishOAuthPollResult(
              status: DivingFishOAuthPollStatus.completed,
              qq: qq,
              sub: sub,
              username: username,
              nickname: nickname,
              plate: plate,
              additionalRating: additionalRating,
              privacy: privacy,
              writeAuthorized: writeAuthorized,
              authToken: authToken,
              tokenExpiresAt: tokenExpiresAt,
            );
          }
          return const DivingFishOAuthPollResult(
            status: DivingFishOAuthPollStatus.failed,
            error: '授权响应未包含有效的账号会话，请重新授权',
          );
        }
        if (status == 'failed') {
          return DivingFishOAuthPollResult(
            status: DivingFishOAuthPollStatus.failed,
            errorCode: (data['errorCode'] as String?)?.trim(),
            error: _extractErrorMessage(data) ?? '水鱼授权失败，请重试',
          );
        }
        return const DivingFishOAuthPollResult(
          status: DivingFishOAuthPollStatus.pending,
        );
      }
      return const DivingFishOAuthPollResult(
        status: DivingFishOAuthPollStatus.pending,
      );
    } catch (e) {
      debugPrint('轮询水鱼 OAuth 状态异常: $e');
      return const DivingFishOAuthPollResult(
        status: DivingFishOAuthPollStatus.pending,
      );
    }
  }

  /// 通过服务端实时拉取当前已授权水鱼账号的资料（替代旧 /player/profile + jwt_token）。
  Future<Map<String, dynamic>?> fetchOAuthProfile() async {
    final token = await readAuthToken();
    if (token == null) return null;
    final response = await ApiClient.get(
      Uri.parse(ApiUrls.ProberOAuthProfileUrl),
      headers: {
        'Content-Type': 'application/json',
        'X-Fish-OAuth-Token': token,
      },
      timeout: const Duration(seconds: 12),
    );
    if (response.statusCode == 200) {
      final data = _tryDecodeMap(response.body);
      if (data == null) return null;
      final bindQQ = (data['bind_qq'] as String?)?.trim() ?? '';
      if (_qqRe.hasMatch(bindQQ)) {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(CacheKeyConstant.probeDivingFishBindQQ, bindQQ);
      }
      final writeAuth = data['writeAuthorized'];
      authorizationState.value = true;
      if (writeAuth is bool) {
        writeAuthorizationState.value = writeAuth;
      }
      return data;
    }
    if (response.statusCode == 401) {
      authorizationState.value = false;
      writeAuthorizationState.value = false;
      return null;
    }
    final data = _tryDecodeMap(response.body);
    throw Exception(_extractErrorMessage(data) ??
        '读取水鱼账号资料失败（HTTP ${response.statusCode}）');
  }

  // ===========================================================================
  // 授权状态查询与设备码绑定（兼容好友对比等按 QQ 授权场景）
  // ===========================================================================

  /// 按当前水鱼账号重新查询授权状态；未登录或没有绑定 QQ 时置空。
  Future<void> refreshAuthorization() async {
    if (!LoginStateNotifier.instance.value) {
      authorizationState.value = null;
      writeAuthorizationState.value = null;
      return;
    }
    final qq = (await readVerifiedQq()) ??
        (await DivingFishProbeManager().fetchBindQQ())?.trim() ??
        '';
    if (qq.isEmpty) {
      authorizationState.value = null;
      writeAuthorizationState.value = null;
      return;
    }
    await checkAuthorization(qq);
  }

  /// 发起一次设备码绑定，返回授权链接（verification_uri_complete）。
  Future<String> startBinding(String qq) async {
    try {
      final response = await ApiClient.post(
        Uri.parse('${ApiUrls.ProberBaseUrl}/bind'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'qq': qq}),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        return (data['verificationUriComplete'] as String?) ?? '';
      }
      debugPrint('发起绑定失败，状态码: ${response.statusCode}');
      return '';
    } catch (e) {
      debugPrint('发起绑定异常: $e');
      return '';
    }
  }

  /// 打开绑定链接让用户完成授权。
  Future<bool> openBindingLink(String qq) async {
    final url = await startBinding(qq);
    if (url.isEmpty) return false;
    final uri = Uri.parse(url);
    return ExternalLaunchUtil.open(uri);
  }

  /// 查询该 QQ 是否已授权本应用（优先使用 Web OAuth 会话，否则后端换票探测）。
  /// 返回 true=已授权，false=未授权，null=查询失败/未知。
  Future<bool?> checkAuthorization(String qq) async {
    final status = await _queryAuthorizationStatus(qq);
    return status?.authorized;
  }

  /// 查询该 QQ 是否已授予水鱼写入权限（`prober.records.write`）。
  /// 返回 true=已授权写入，false=尚未授权写入或未授权，null=查询失败/未知。
  Future<bool?> checkWriteAuthorization(String qq) async {
    final status = await _queryAuthorizationStatus(qq);
    return status?.writeAuthorized;
  }

  Future<({bool? authorized, bool? writeAuthorized})?>
      _queryAuthorizationStatus(String qq) async {
    try {
      final headers = await authHeaders(expectedQq: qq);
      final response = await ApiClient.get(
        Uri.parse('${ApiUrls.ProberBaseUrl}/authorization-status?qq=$qq'),
        headers: headers.isEmpty ? null : headers,
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final authorized = data['authorized'] as bool?;
        final writeAuthorized = data['writeAuthorized'] as bool?;
        // 查询失败不覆盖已知状态，避免临时断网把「已授权」刷成未知。
        if (authorized != null) authorizationState.value = authorized;
        if (writeAuthorized != null) {
          writeAuthorizationState.value = writeAuthorized;
        } else if (authorized == false) {
          writeAuthorizationState.value = false;
        }
        return (authorized: authorized, writeAuthorized: writeAuthorized);
      }
      debugPrint('查询授权状态失败，状态码: ${response.statusCode}');
      return null;
    } catch (e) {
      debugPrint('查询授权状态异常: $e');
      return null;
    }
  }

  static Map<String, dynamic>? _tryDecodeMap(String body) {
    if (body.isEmpty) return null;
    try {
      final decoded = json.decode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static String? _extractErrorMessage(Map<String, dynamic>? data) {
    if (data == null) return null;
    for (final key in const ['userMessage', 'message', 'error']) {
      final value = data[key];
      if (value is String && value.trim().isNotEmpty) return value.trim();
    }
    return null;
  }
}
