import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../service/Account/AccountCredentialVault.dart';
import '../../service/Account/AccountStore.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/SecureCredentialStore.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';

void _oauthLog(String message) {
  if (kDebugMode) debugPrint(message);
}

/// 落雪OAuth鉴权管理器
/// 实现OAuth 2.0授权码流程（authorization_code + oob模式）
class LuoXueOAuthManager {
  static final LuoXueOAuthManager _instance = LuoXueOAuthManager._internal();

  factory LuoXueOAuthManager() => _instance;

  LuoXueOAuthManager._internal();

  // 刷新令牌会轮换，多个并发请求若同时刷新会让其中一个拿到失效的旧令牌。
  // 用单飞任务把同一时刻的刷新合并成一次。
  Future<OAuthTokenResponse?>? _refreshInFlight;
  final ValueNotifier<bool> _authorizationState = ValueNotifier(false);
  ValueListenable<bool> get authorizationState => _authorizationState;
  int _credentialRevision = 0;

  // OAuth配置常量
  static const String _clientId = '56a76019-2e7b-4650-abeb-082b8d5dede6';
  static const String _redirectUri = 'urn:ietf:wg:oauth:2.0:oob';
  static const String _scope = 'read_user_profile write_player read_player';

  // 缓存键（使用常量类统一管理）
  static const String _accessTokenKey = CacheKeyConstant.luoxueAccessToken;
  static const String _refreshTokenKey = CacheKeyConstant.luoxueRefreshToken;
  static const String _expiresAtKey = CacheKeyConstant.luoxueExpiresAt;
  static const String _tokenTypeKey = CacheKeyConstant.luoxueTokenType;

  /// 获取授权URL
  /// 用户访问此URL进行授权，授权后会获得授权码（显示在页面上）
  String getAuthorizationUrl() {
    final params = {
      'response_type': 'code',
      'client_id': _clientId,
      'redirect_uri': Uri.encodeComponent(_redirectUri),
      'scope': Uri.encodeComponent(_scope),
    };
    final queryString =
        params.entries.map((e) => '${e.key}=${e.value}').join('&');
    return '${ApiUrls.LuoXueOAuthAuthorizeUrl}?$queryString';
  }

  /// 使用授权码获取令牌
  /// 授权码由用户在浏览器中完成授权后获得（显示在页面上）
  Future<OAuthTokenResponse?> exchangeCodeForToken(String code) async {
    try {
      _oauthLog('=== 开始获取令牌 ===');
      _oauthLog('授权码长度: ${code.length}');
      _oauthLog('client_id: ${_clientId.substring(0, 10)}...');
      _oauthLog('redirect_uri: $_redirectUri');
      _oauthLog('请求 URL: ${ApiUrls.LuoXueOAuthProxyTokenUrl}');

      final response = await ApiClient.post(
        Uri.parse(ApiUrls.LuoXueOAuthProxyTokenUrl),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'grant_type': 'authorization_code',
          'code': code,
          'client_id': _clientId,
          'redirect_uri': _redirectUri,
        },
      );

      _oauthLog('HTTP状态码: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        final tokenData = data['data'] ?? data;

        final tokenResponse = OAuthTokenResponse.fromJson(tokenData);
        _oauthLog('令牌响应解析成功，expiresIn=${tokenResponse.expiresIn}');

        if (tokenResponse.accessToken.isEmpty) {
          _oauthLog('❌ 获取令牌失败: accessToken 为空');
          return null;
        }
        if (tokenResponse.expiresIn <= 0) {
          _oauthLog('❌ 获取令牌失败: expiresIn 无效 (${tokenResponse.expiresIn})');
          return null;
        }

        await _saveToken(tokenResponse, syncActiveAccountVault: false);
        _oauthLog('✅ 令牌获取成功，已保存到缓存');
        return tokenResponse;
      } else {
        String errorMsg = appL10n.featureUnknownError;
        try {
          final errorData = json.decode(response.body);
          errorMsg = errorData['message'] as String? ?? errorMsg;
        } catch (_) {}

        _oauthLog('❌ 获取令牌失败: HTTP ${response.statusCode} - $errorMsg');
        return null;
      }
    } catch (e) {
      _oauthLog('❌ 获取令牌异常: $e');
      _oauthLog('异常类型: ${e.runtimeType}');
      return null;
    }
  }

  /// 使用刷新令牌获取新令牌
  Future<OAuthTokenResponse?> refreshToken() async {
    final running = _refreshInFlight;
    if (running != null) return running;
    final future = _refreshTokenOnce();
    _refreshInFlight = future;
    try {
      return await future;
    } finally {
      if (identical(_refreshInFlight, future)) _refreshInFlight = null;
    }
  }

  Future<OAuthTokenResponse?> _refreshTokenOnce() async {
    final refreshToken = await _getRefreshToken();
    if (refreshToken == null) {
      return null;
    }

    try {
      final response = await ApiClient.post(
        Uri.parse(ApiUrls.LuoXueOAuthProxyTokenUrl),
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
          'client_id': _clientId,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final tokenData = data['data'] ?? data;
        final tokenResponse = OAuthTokenResponse.fromJson(tokenData);
        if (tokenResponse.accessToken.isEmpty || tokenResponse.expiresIn <= 0) {
          _oauthLog('刷新令牌响应无效，保留现有登录状态');
          return null;
        }
        await _saveToken(tokenResponse);
        return tokenResponse;
      } else {
        _oauthLog('刷新令牌失败: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      _oauthLog('刷新令牌异常: $e');
      return null;
    }
  }

  /// 获取当前访问令牌
  Future<String?> getAccessToken() async {
    final revision = _credentialRevision;
    final token = await _getAccessToken();
    final expiresAt = await _getExpiresAt();
    if (token == null ||
        (expiresAt != null &&
            DateTime.now().millisecondsSinceEpoch + 60000 >= expiresAt)) {
      final refreshed = await refreshToken();
      final resolved = refreshed?.accessToken ??
          (token != null &&
                  expiresAt != null &&
                  DateTime.now().millisecondsSinceEpoch < expiresAt
              ? token
              : null);
      if (revision == _credentialRevision) {
        _authorizationState.value = resolved != null;
      }
      return resolved;
    }

    if (revision == _credentialRevision) _authorizationState.value = true;
    return token;
  }

  /// 检查是否已登录
  Future<bool> isLoggedIn() async {
    final token = await getAccessToken();
    return token != null;
  }

  /// 登出
  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await SecureCredentialStore.delete(_accessTokenKey);
    await SecureCredentialStore.delete(_refreshTokenKey);
    await prefs.remove(_expiresAtKey);
    await prefs.remove(_tokenTypeKey);
    _credentialRevision++;
    _authorizationState.value = false;
  }

  /// 获取带Bearer授权头的请求头
  Future<Map<String, String>> getAuthHeaders() async {
    final token = await getAccessToken();

    if (token != null) {
      final tokenType = await _getTokenType() ?? 'Bearer';
      return {
        'Authorization': '$tokenType $token',
        'Content-Type': 'application/json',
      };
    }

    return {'Content-Type': 'application/json'};
  }

  Future<void> _saveToken(
    OAuthTokenResponse token, {
    bool syncActiveAccountVault = true,
    String? friendCode,
    String? nickname,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await SecureCredentialStore.write(_accessTokenKey, token.accessToken);
    if (token.refreshToken != null) {
      await SecureCredentialStore.write(_refreshTokenKey, token.refreshToken!);
    }
    final expiresAt =
        DateTime.now().millisecondsSinceEpoch + (token.expiresIn * 1000);
    await prefs.setInt(_expiresAtKey, expiresAt);
    await prefs.setString(_tokenTypeKey, token.tokenType);
    _credentialRevision++;
    _authorizationState.value = true;
    if (syncActiveAccountVault) {
      var id = friendCode?.trim() ?? '';
      if (id.isEmpty) {
        id = await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue);
      }
      if (id.isEmpty) {
        id = RefreshDataSource.parseUserIdMarker(
                prefs.getString(CacheKeyConstant.luoxueUserId)) ??
            '';
      }
      if (id.isNotEmpty) {
        await AccountCredentialVault.saveLuoXue(
          friendCode: id,
          nickname: nickname ?? '',
          accessToken: token.accessToken,
          refreshToken: token.refreshToken,
          expiresAt: expiresAt,
          tokenType: token.tokenType,
        );
      }
    }
  }

  /// 新授权完成并拿到玩家信息后，将当前活动槽的落雪令牌归档到对应好友码名下。
  Future<void> bindActiveTokenToAccount({
    required String friendCode,
    String nickname = '',
  }) async {
    final normalizedId = friendCode.trim();
    if (normalizedId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final accessToken = (await _getAccessToken())?.trim() ?? '';
    final refreshToken = (await _getRefreshToken())?.trim();
    final expiresAt = prefs.getInt(_expiresAtKey);
    final tokenType = prefs.getString(_tokenTypeKey)?.trim();
    final personalKey =
        (await SecureCredentialStore.read(CacheKeyConstant.probeLxnsImportToken))
            ?.trim();
    if (accessToken.isEmpty &&
        (refreshToken == null || refreshToken.isEmpty) &&
        (personalKey == null || personalKey.isEmpty)) {
      return;
    }
    await AccountCredentialVault.saveLuoXue(
      friendCode: normalizedId,
      nickname: nickname,
      accessToken: accessToken.isNotEmpty ? accessToken : null,
      refreshToken: refreshToken?.isNotEmpty == true ? refreshToken : null,
      expiresAt: expiresAt,
      tokenType: tokenType?.isNotEmpty == true ? tokenType : null,
      personalApiKey: personalKey?.isNotEmpty == true ? personalKey : null,
    );
  }

  /// 切换账号后从本地存储同步落雪授权状态通知器（不触发网络刷新）。
  Future<void> syncStateFromStorage() async {
    final token = (await _getAccessToken())?.trim() ?? '';
    final refresh = (await _getRefreshToken())?.trim() ?? '';
    _credentialRevision++;
    _authorizationState.value = token.isNotEmpty || refresh.isNotEmpty;
  }

  Future<String?> _getAccessToken() async {
    return SecureCredentialStore.read(_accessTokenKey);
  }

  Future<String?> _getRefreshToken() async {
    return SecureCredentialStore.read(_refreshTokenKey);
  }

  Future<int?> _getExpiresAt() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_expiresAtKey);
  }

  Future<String?> _getTokenType() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenTypeKey);
  }

  /// 发起落雪带回调一键 OAuth 事务（PKCE + state 由服务端生成托管）。
  Future<({LuoXueOAuthSession? session, String? error})>
      startOAuthSession() async {
    try {
      final response = await ApiClient.post(
        Uri.parse(ApiUrls.LuoXueOAuthStartUrl),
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
            session: LuoXueOAuthSession(
              sessionId: sessionId,
              authorizeUrl: authorizeUrl,
              expiresInSeconds: expires,
            ),
            error: null,
          );
        }
      }
      final msg = _extractErrorMessage(data) ??
          '发起落雪 OAuth 授权失败（HTTP ${response.statusCode}）';
      return (session: null, error: msg);
    } catch (e) {
      _oauthLog('发起落雪一键 OAuth 异常: $e');
      return (session: null, error: '网络请求失败，无法连接授权服务，请稍后重试');
    }
  }

  /// 轮询落雪一键 OAuth 回调结果；completed 时自动将令牌写入安全存储。
  Future<LuoXueOAuthPollResult> pollOAuthStatus(String sessionId) async {
    try {
      final response = await ApiClient.get(
        Uri.parse(ApiUrls.LuoXueOAuthStatusUrl),
        headers: {'X-LuoXue-OAuth-Session': sessionId},
        timeout: const Duration(seconds: 10),
      );
      final data = _tryDecodeMap(response.body);
      if (response.statusCode == 404 || data?['status'] == 'expired') {
        return LuoXueOAuthPollResult(
          status: LuoXueOAuthPollStatus.expired,
          error: _extractErrorMessage(data) ?? '授权会话已过期，请重新发起授权',
        );
      }
      if (response.statusCode == 200 && data != null) {
        final status = (data['status'] as String?) ?? '';
        if (status == 'completed') {
          final rawToken = data['token'];
          if (rawToken is Map<String, dynamic>) {
            final tokenResponse = OAuthTokenResponse.fromJson(rawToken);
            if (tokenResponse.accessToken.isNotEmpty &&
                tokenResponse.expiresIn > 0) {
              await _saveToken(tokenResponse, syncActiveAccountVault: false);
              return LuoXueOAuthPollResult(
                status: LuoXueOAuthPollStatus.completed,
                token: tokenResponse,
              );
            }
          }
          return const LuoXueOAuthPollResult(
            status: LuoXueOAuthPollStatus.failed,
            error: '授权响应未包含有效的落雪令牌，请重试',
          );
        }
        if (status == 'failed') {
          return LuoXueOAuthPollResult(
            status: LuoXueOAuthPollStatus.failed,
            errorCode: (data['errorCode'] as String?)?.trim() ?? '',
            error: _extractErrorMessage(data) ?? '落雪授权失败，请重试',
          );
        }
        return const LuoXueOAuthPollResult(
          status: LuoXueOAuthPollStatus.pending,
        );
      }
      // 临时网络抖动或 5xx 时保持 pending，避免切回应用瞬间误中断等待。
      return const LuoXueOAuthPollResult(
        status: LuoXueOAuthPollStatus.pending,
      );
    } catch (e) {
      _oauthLog('轮询落雪 OAuth 状态异常: $e');
      return const LuoXueOAuthPollResult(
        status: LuoXueOAuthPollStatus.pending,
      );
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

class LuoXueOAuthSession {
  final String sessionId;
  final String authorizeUrl;
  final int expiresInSeconds;

  const LuoXueOAuthSession({
    required this.sessionId,
    required this.authorizeUrl,
    required this.expiresInSeconds,
  });
}

enum LuoXueOAuthPollStatus {
  pending,
  completed,
  failed,
  expired,
}

class LuoXueOAuthPollResult {
  final LuoXueOAuthPollStatus status;
  final OAuthTokenResponse? token;
  final String errorCode;
  final String? error;

  const LuoXueOAuthPollResult({
    required this.status,
    this.token,
    this.errorCode = '',
    this.error,
  });
}

/// OAuth令牌响应
class OAuthTokenResponse {
  final String accessToken;
  final String tokenType;
  final int expiresIn;
  final String? refreshToken;
  final String? scope;

  OAuthTokenResponse({
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
    this.refreshToken,
    this.scope,
  });

  factory OAuthTokenResponse.fromJson(Map<String, dynamic> json) {
    return OAuthTokenResponse(
      accessToken: json['access_token'] as String? ?? '',
      tokenType: json['token_type'] as String? ?? 'Bearer',
      expiresIn: json['expires_in'] as int? ?? 0,
      refreshToken: json['refresh_token'] as String?,
      scope: json['scope'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      'token_type': tokenType,
      'expires_in': expiresIn,
      'refresh_token': refreshToken,
      'scope': scope,
    };
  }

  @override
  String toString() {
    return 'OAuthTokenResponse{accessToken: ${accessToken.substring(0, 10)}..., tokenType: $tokenType, expiresIn: $expiresIn}';
  }
}
