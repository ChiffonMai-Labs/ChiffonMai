import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import '../../utils/UserProfileNotifier.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../utils/ApiClient.dart';
import '../../utils/AppError.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import 'CommunityProfileAuthorization.dart';

class PlayerExperienceService extends ValueNotifier<Map<String, dynamic>?> {
  PlayerExperienceService._() : super(null);
  static final instance = PlayerExperienceService._();
  final Map<String, Future<void>> _inFlight = {};
  int _cacheGeneration = 0;
  String message = '';
  bool _started = false;
  String? _lastFailedDay;
  DateTime? _lastFailedAt;

  /// AWMC 按 QQ 匹配账号，水鱼和落雪沿用各自的登录或管理凭据。
  static Future<Map<String, String>> ownerHeaders(String playerId) =>
      CommunityProfileAuthorization.ownerHeaders(playerId);

  Future<void> start() async {
    if (_started) return;
    _started = true;
    CurrentDataSourceNotifier.instance.addListener(_sourceChanged);
    UserProfileNotifier.instance.addListener(_sourceChanged);
    try {
      await _loadCurrentCache();
      final player = await _currentPlayer();
      if (player != null) await _checkIn(player);
    } catch (_) {
      message = appL10n.svcCheckInIsUnavailableRightNowIt;
      notifyListeners();
    }
  }

  void _sourceChanged() {
    message = '';
    value = null;
    // 普通切换只读取缓存；登录或验证成功通过明确的入口补签。
    unawaited(_loadCurrentCache().catchError((Object _) {
      message = appL10n.svcCouldNotReadGrowthRecordsItWill;
      notifyListeners();
    }));
  }

  Future<String?> _currentPlayer() async {
    final prefs = await SharedPreferences.getInstance();
    final source = RefreshDataSource.fromKey(
        prefs.getString(CacheKeyConstant.lastDataSource));
    final marker = prefs.getString(source.userIdCacheKey);
    return marker?.startsWith('${source.key}:') == true ? marker : null;
  }

  Future<void> _loadCurrentCache() async {
    final generation = ++_cacheGeneration;
    final player = await _currentPlayer();
    final prefs = await SharedPreferences.getInstance();
    final raw =
        player == null ? null : prefs.getString('player_experience_v1:$player');
    if (player != await _currentPlayer() || generation != _cacheGeneration)
      return;
    Map<String, dynamic>? cached;
    try {
      final decoded = raw == null ? null : jsonDecode(raw);
      if (decoded is Map) cached = Map<String, dynamic>.from(decoded);
    } on FormatException {
      // 本地缓存损坏不能阻止本次服务端签到。
    }
    // 没有成长记录时也要说明原因，否则卡片上只剩规则键。
    message = cached != null
        ? (cached['date'] == _today() ? appL10n.svcCheckedInToday : '')
        : player == null
            ? appL10n.svcSignInToCheckInAndEarn
            : appL10n.svcNoGrowthRecordsYetYouWillBe;
    value = cached;
    notifyListeners();
  }

  /// App 从后台回到前台时调用：若已跨北京时间自然日（或当天此前未签成功），自动补签。
  Future<void> onAppResumed() async {
    if (!_started) return;
    final today = _today();
    if (_lastFailedDay == today &&
        _lastFailedAt != null &&
        DateTime.now().difference(_lastFailedAt!) <
            const Duration(seconds: 30)) {
      return;
    }
    try {
      final player = await _currentPlayer();
      if (player == null) return;
      await _checkIn(player);
    } catch (_) {
      // 失败状态已由 _performCheckIn 处理。
    }
  }

  /// 本机登录或身份验证成功后调用，不依赖目标账号是否正在前台显示。
  Future<void> onAccountAuthenticated(String player) async {
    if (!RegExp(r'^(shuiyu|luoxue|awmc):[1-9]\d*$').hasMatch(player)) return;
    // 启动时的旧凭据请求可能仍在进行，等它结束后再用新凭据检查。
    final running = _inFlight[player];
    if (running != null) await running;
    await _checkIn(player);
  }

  static String _today() => DateTime.now()
      .toUtc()
      .add(const Duration(hours: 8))
      .toIso8601String()
      .substring(0, 10);

  Future<void> _checkIn(String player) {
    return _inFlight[player] ??= _performCheckIn(player).whenComplete(() {
      _inFlight.remove(player);
    });
  }

  Future<void> _performCheckIn(String player) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('player_experience_v1:$player');
      try {
        final cached = raw == null ? null : jsonDecode(raw);
        // 只依据服务端上次确认的日期跳过，当天失败不会阻止登录后重试。
        if (cached is Map &&
            cached['playerId'] == player &&
            cached['date'] == _today()) return;
      } on FormatException {
        // 损坏的缓存不妨碍服务端签到。
      }
      final isCurrent = player == await _currentPlayer();
      if (isCurrent) {
        if (value == null) {
          message = appL10n.svcCheckingIn;
          notifyListeners();
        } else if (value!['date'] != _today()) {
          // 后台保留进程跨自然日返回时，先清掉昨日过时的提示。
          message = '';
          notifyListeners();
        }
      }
      final response = await ApiClient.post(
          Uri.parse('${ApiUrls.BackendBaseUrl}/api/me/experience/checkin'),
          headers: await ownerHeaders(player),
          body: jsonEncode({'playerId': player}),
          timeout: const Duration(seconds: 20));
      final body = jsonDecode(response.body) as Map;
      if (response.statusCode != 200 || body['success'] != true) {
        throw ApiClient.parseError(response, stage: '社区签到');
      }
      final data = Map<String, dynamic>.from(body['data'] as Map);
      if (data['playerId'] != player) throw AppError(code: 'AUTH-ACCOUNT-MISMATCH', userMessage: appL10n.helpCheckInAccount);
      await prefs.setString('player_experience_v1:$player', jsonEncode(data));
      _lastFailedDay = null;
      _lastFailedAt = null;
      if (player != await _currentPlayer()) return;
      ++_cacheGeneration;
      message = (data['awarded'] as num) > 0
          ? appL10n.svcCheckedInTodayP0EXP((data['awarded']).toString())
          : appL10n.svcCheckedInToday;
      value = data;
    } catch (e) {
      _lastFailedDay = _today();
      _lastFailedAt = DateTime.now();
      if (player != await _currentPlayer()) return;
      message = e is AppError && e.code == 'AUTH-ACCOUNT-MISMATCH'
          ? appL10n.helpCheckInAccount
          : appL10n.svcCheckInIsUnavailableRightNowIt;
      notifyListeners();
    }
  }
}
