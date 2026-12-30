import '../RankingList/RankingUploadGuard.dart';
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
    if (player != await _currentPlayer() || generation != _cacheGeneration) {
      return;
    }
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
    final running = _inFlight[player];
    if (running != null) return running;
    late final Future<void> task;
    task = _performCheckIn(player).whenComplete(() {
      if (identical(_inFlight[player], task)) _inFlight.remove(player);
    });
    _inFlight[player] = task;
    return task;
  }

  // 同一账号串行结算，防止并行响应把累计经验写回旧值。
  Future<void> _activity(String player, Map<String, dynamic> activity) {
    final previous = _inFlight[player] ?? Future<void>.value();
    late final Future<void> task;
    late final Future<void> safe;
    task = previous
        .then((_) => _performCheckIn(player, activity))
        .whenComplete(() {
      if (identical(_inFlight[player], safe)) _inFlight.remove(player);
    });
    safe = task.catchError((Object _) {});
    _inFlight[player] = safe;
    return task;
  }

  Future<void> loadCenter(String player) =>
      _activity(player, {'kind': 'center'});

  Future<void> survey(String player) =>
      _activity(player, {'kind': 'community'});

  Future<void> refreshed(String player) => _activity(player, {'kind': 'sync'});

  Future<void> _performCheckIn(String player,
      [Map<String, dynamic>? activity]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('player_experience_v1:$player');
      try {
        final cached = raw == null ? null : jsonDecode(raw);
        // 只依据服务端上次确认的日期跳过，当天失败不会阻止登录后重试。
        if (activity == null &&
            cached is Map &&
            cached['playerId'] == player &&
            cached['date'] == _today()) {
          return;
        }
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
      await RankingUploadGuard.check(player, experience: true);
      final request = activity ?? {'kind': 'daily'};
      final clientToken = prefs.getString(CacheKeyConstant.issueClientToken);
      final response = await ApiClient.post(
          Uri.parse('${ApiUrls.BackendBaseUrl}/api/me/experience/checkin'),
          headers: await ownerHeaders(player),
          body: jsonEncode({
            'playerId': player,
            'activity': {
              ...request,
              'rewardRules': 2,
              if (clientToken != null &&
                  const ['daily', 'center', 'community']
                      .contains(request['kind']))
                'clientToken': clientToken
            }
          }),
          timeout: const Duration(seconds: 20));
      final body = jsonDecode(response.body) as Map;
      if (response.statusCode != 200 || body['success'] != true) {
        throw ApiClient.parseError(response, stage: '社区签到');
      }
      final data = Map<String, dynamic>.from(body['data'] as Map);
      if (data['playerId'] != player) {
        throw AppError(
            code: 'AUTH-ACCOUNT-MISMATCH',
            userMessage: appL10n.helpCheckInAccount);
      }
      // 后台结算不覆盖已加载的经验明细。
      final previous = value;
      if (previous?['playerId'] == player &&
          previous?['date'] == data['date'] &&
          !data.containsKey('history') &&
          previous?['history'] != null) {
        data['history'] = previous?['history'];
      }
      final cachedData = Map.of(data)..remove('history');
      await prefs.setString(
          'player_experience_v1:$player', jsonEncode(cachedData));
      _lastFailedDay = null;
      _lastFailedAt = null;
      if (player != await _currentPlayer()) return;
      ++_cacheGeneration;
      message = (data['awarded'] as num) > 0
          ? appL10n.svcCheckedInTodayP0EXP((data['awarded']).toString())
          : appL10n.svcCheckedInToday;
      if ((data['extra'] as num? ?? 0) > 0) {
        message = appL10n.xpReceived(data['extra'].toString());
      }
      value = data;
    } catch (e) {
      if (e is AppError && e.code.startsWith('ACCOUNT-')) {
        if (player == await _currentPlayer()) {
          message = e.userMessage;
          notifyListeners();
        }
        if (activity?['kind'] == 'center') rethrow;
        return;
      }
      if (activity != null) {
        if (player == await _currentPlayer()) {
          message = appL10n.xpFailed;
          notifyListeners();
        }
        if (activity['kind'] == 'center') {
          rethrow;
        }
        return;
      }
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
