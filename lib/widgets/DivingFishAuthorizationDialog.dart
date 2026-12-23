import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';

import '../api/ApiUrls.dart';
import '../constant/CacheKeyConstant.dart';
import '../l10n/AppMessages.dart';
import '../l10n/LocalizationsExtension.dart';
import '../l10n/app_localizations.dart';
import '../manager/DivingFish/DivingFishOAuthManager.dart';
import '../manager/DivingFish/DivingFishProbeManager.dart' show SafeMapAccess;
import '../service/Account/AccountCredentialVault.dart';
import '../service/Account/AccountStore.dart';
import '../service/Account/AccountSwitchService.dart';
import '../utils/ApiClient.dart';
import '../utils/AppTheme.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import '../utils/ExternalLaunchUtil.dart';
import '../utils/SecureCredentialStore.dart';
import '../utils/UserProfileNotifier.dart';
import 'AppDialogs.dart';
import 'AppToast.dart';
import 'AppUi.dart' show FadeSwitcher;
import 'OAuthCrossAccountGuard.dart';
import 'RefreshDataDialog.dart' show launchUrlFallback;

/// 读取水鱼账号资料；优先使用 Web OAuth 会话，未登录水鱼时返回 null。
Future<Map<String, dynamic>?> fetchDivingFishProfile() async {
  if (await DivingFishOAuthManager.hasValidOAuthSession()) {
    return DivingFishOAuthManager().fetchOAuthProfile();
  }
  final jwt =
      await SecureCredentialStore.read(CacheKeyConstant.probeDivingFishToken);
  if (jwt == null || jwt.isEmpty) return null;
  final response = await ApiClient.get(
    Uri.parse(ApiUrls.DivingFishProfileApi),
    headers: {
      'Content-Type': 'application/json',
      'Cookie': 'jwt_token=$jwt',
    },
  );
  if (response.statusCode == 200) {
    return json.decode(response.body) as Map<String, dynamic>;
  }
  throw Exception(appL10n
      .flowCouldNotLoadAccountDetailsP0((response.statusCode).toString()));
}

/// 水鱼 OAuth 登录与授权对话框。
/// 返回本次对话框开启期间是否完成了一次新的水鱼授权或由未授权转为已授权。
Future<bool> showDivingFishAuthorizationDialog(
  BuildContext context, {
  bool autoCloseOnAuthorized = false,
  bool addingNewAccount = false,
}) async {
  FocusManager.instance.primaryFocus?.unfocus();
  var sawNotAuthorized = addingNewAccount ||
      DivingFishOAuthManager().authorizationState.value != true;
  var completedNewAuthorization = false;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DivingFishAuthorizationDialog(
      autoCloseOnAuthorized: autoCloseOnAuthorized || addingNewAccount,
      addingNewAccount: addingNewAccount,
      onObservedNotAuthorized: () => sawNotAuthorized = true,
      onCompletedAuthorization: () => completedNewAuthorization = true,
    ),
  );
  return completedNewAuthorization ||
      (sawNotAuthorized &&
          DivingFishOAuthManager().authorizationState.value == true);
}

class _DivingFishAuthorizationDialog extends StatefulWidget {
  final bool autoCloseOnAuthorized;
  final bool addingNewAccount;
  final VoidCallback? onObservedNotAuthorized;
  final VoidCallback? onCompletedAuthorization;

  const _DivingFishAuthorizationDialog({
    this.autoCloseOnAuthorized = false,
    this.addingNewAccount = false,
    this.onObservedNotAuthorized,
    this.onCompletedAuthorization,
  });

  @override
  State<_DivingFishAuthorizationDialog> createState() =>
      _DivingFishAuthorizationDialogState();
}

class _DivingFishAuthorizationDialogState
    extends State<_DivingFishAuthorizationDialog> with WidgetsBindingObserver {
  late bool _loading = !widget.addingNewAccount;
  String? _error;
  Map<String, dynamic>? _profile;
  bool _checking = false;

  DivingFishOAuthSession? _oauthSession;
  bool _oauthStarting = false;
  bool _oauthPolling = false;
  bool _savingSession = false;
  String? _oauthError;
  String? _oauthErrorCode;
  Timer? _oauthTimer;
  int _oauthGeneration = 0;

  String get _qq => _profile?.tryGet<String>('bind_qq') ?? '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.addingNewAccount) {
      _load();
    }
  }

  @override
  void dispose() {
    _stopOAuth();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _oauthSession != null &&
        !_savingSession) {
      unawaited(_pollOAuthOnce());
    }
  }

  void _stopOAuth({bool clearError = false}) {
    _oauthGeneration++;
    _oauthTimer?.cancel();
    _oauthTimer = null;
    _oauthPolling = false;
    _oauthSession = null;
    if (clearError) {
      _oauthError = null;
      _oauthErrorCode = null;
    }
  }

  Future<void> _load() async {
    try {
      final profile = await fetchDivingFishProfile();
      if (!mounted) return;
      setState(() {
        _profile = profile;
        _error = null;
        _loading = false;
      });
      if (profile != null) {
        await _check();
      } else {
        widget.onObservedNotAuthorized?.call();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = context.l10n.helpLoad;
        _loading = false;
      });
    }
  }

  Future<void> _check() async {
    final qq = _qq;
    if (qq.isEmpty) return;
    setState(() => _checking = true);
    // 结果写进共享通知器，绑定与授权管理的状态标签同步更新。
    final authorized = await DivingFishOAuthManager().checkAuthorization(qq);
    if (authorized != true) {
      widget.onObservedNotAuthorized?.call();
    }
    if (mounted) setState(() => _checking = false);
  }

  Future<void> _startOAuth() async {
    if (_oauthStarting || _savingSession) return;
    final l10n = context.l10n;
    setState(() {
      _stopOAuth(clearError: true);
      _oauthStarting = true;
    });
    final gen = _oauthGeneration;
    final res = await DivingFishOAuthManager().startOAuthSession();
    if (!mounted || gen != _oauthGeneration) return;
    if (res.session == null) {
      setState(() {
        _oauthStarting = false;
        _oauthError = ErrorRecovery.authorization(res.error, l10n);
      });
      AppToast.show(_oauthError!, tone: AppToastTone.error);
      return;
    }
    final session = res.session!;
    setState(() {
      _oauthStarting = false;
      _oauthSession = session;
      _oauthError = null;
      _oauthErrorCode = null;
    });
    _oauthTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_pollOAuthOnce()),
    );
    await _openOAuthUrl(session.authorizeUrl);
  }

  Future<void> _openOAuthUrl(String url) async {
    try {
      if (await ExternalLaunchUtil.openString(url)) {
        if (mounted) {
          AppToast.show(
            context.l10n.flowAuthorizationOpenedCompleteItInYourBrowser,
            tone: AppToastTone.success,
          );
        }
        return;
      }
    } catch (e) {
      debugPrint('打开水鱼 OAuth 授权链接失败: $e');
    }
    if (!mounted) return;
    launchUrlFallback(url, context);
  }

  Future<void> _pollOAuthOnce() async {
    final session = _oauthSession;
    if (session == null || _oauthPolling || _savingSession) return;
    final gen = _oauthGeneration;
    _oauthPolling = true;
    try {
      final result =
          await DivingFishOAuthManager().pollOAuthStatus(session.sessionId);
      if (!mounted || gen != _oauthGeneration) return;
      switch (result.status) {
        case DivingFishOAuthPollStatus.pending:
          return;
        case DivingFishOAuthPollStatus.completed:
          _stopOAuth(clearError: true);
          setState(() => _savingSession = true);
          try {
            final alreadyExisted =
                await AccountStore.hasAccount(
                        RefreshDataSource.shuiyu, result.qq) ||
                    await AccountCredentialVault.hasAccount(
                        RefreshDataSource.shuiyu, result.qq);
            final displayName = result.nickname.isNotEmpty
                ? result.nickname
                : result.username;
            await DivingFishOAuthManager.saveAuthorizedSession(
              qq: result.qq,
              authToken: result.authToken,
              username: displayName,
              writeAuthorized: result.writeAuthorized,
            );
            await AccountSwitchService.onAccountAuthorized(
              source: RefreshDataSource.shuiyu,
              accountId: result.qq,
              nickname: displayName,
              rating: result.additionalRating,
            );
            if (!mounted) return;
            widget.onCompletedAuthorization?.call();
            if (widget.addingNewAccount && alreadyExisted) {
              setState(() => _savingSession = false);
              final retry = await showCrossAccountDetectedDialog(
                context,
                source: RefreshDataSource.shuiyu,
                accountId: result.qq,
                displayName: displayName,
              );
              if (!mounted) return;
              if (retry) {
                unawaited(_startOAuth());
                return;
              }
              Navigator.of(context).pop();
              return;
            }
            AppToast.show(
              displayName.isNotEmpty
                  ? '已完成水鱼授权：$displayName（QQ ${result.qq}）'
                  : '已完成水鱼授权（QQ ${result.qq}）',
              tone: AppToastTone.success,
            );
            if (widget.autoCloseOnAuthorized) {
              Navigator.of(context).pop();
              return;
            }
            setState(() {
              _savingSession = false;
              _loading = true;
            });
            await _load();
          } catch (_) {
            if (!mounted) return;
            setState(() {
              _savingSession = false;
              _oauthError = context.l10n.helpSaveAccount;
            });
          }
          return;
        case DivingFishOAuthPollStatus.failed:
        case DivingFishOAuthPollStatus.expired:
          setState(() {
            _stopOAuth();
            _oauthErrorCode = result.errorCode ??
                (result.status == DivingFishOAuthPollStatus.expired
                    ? 'FISH_OAUTH_EXPIRED'
                    : null);
            _oauthError = ErrorRecovery.authorization(result.error, context.l10n, code: result.errorCode);
          });
          AppToast.show(_oauthError!, tone: AppToastTone.error);
          return;
      }
    } finally {
      _oauthPolling = false;
    }
  }

  Future<void> _openProberHome() async {
    const url = ApiUrls.DivingFishProberHomeUrl;
    try {
      if (await ExternalLaunchUtil.openString(url)) return;
    } catch (_) {}
    if (!mounted) return;
    launchUrlFallback(url, context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final profile = _profile;
    final Widget body;
    if (_loading || _savingSession) {
      body = const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: ExpressiveLoadingIndicator.contained(size: 48),
        ),
      );
    } else if (_error != null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_error!, style: TextStyle(color: AppColors.errorRed(brightness))),
          const SizedBox(height: 12),
          _oauthFeedbackBanner(brightness),
          FilledButton.icon(
            onPressed: _oauthStarting ? null : _startOAuth,
            icon: _oauthStarting
                ? const ExpressiveLoadingIndicator(size: 16, color: Colors.white)
                : const Icon(Icons.verified_user_outlined, size: 18),
            label: Text(_oauthSession != null
                ? '重新打开水鱼授权页'
                : '通过水鱼 OAuth 授权登录'),
          ),
        ],
      );
    } else if (profile == null) {
      body = _loggedOutBody(l10n, brightness);
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          ..._profileRows(l10n, profile, brightness),
          const Divider(height: 24),
          ListenableBuilder(
            listenable: Listenable.merge([
              DivingFishOAuthManager().authorizationState,
              DivingFishOAuthManager().writeAuthorizationState,
            ]),
            builder: (context, _) => _statusSection(
              l10n,
              brightness,
              DivingFishOAuthManager().authorizationState.value,
              DivingFishOAuthManager().writeAuthorizationState.value,
            ),
          ),
        ],
      );
    }

    return PopScope(
      canPop: !_savingSession,
      child: AppAlertDialog(
        animateHeight: true,
        title: Text(widget.addingNewAccount
            ? '添加水鱼账号'
            : l10n.flowDivingFishAuthorization),
        content: SingleChildScrollView(
          child: FadeSwitcher(
            value: (_loading, _savingSession, _error != null, profile != null),
            sizeFollowsCurrent: true,
            alignment: Alignment.topCenter,
            child: body,
          ),
        ),
        actions: [
          TextButton(
            onPressed: _savingSession ? null : () => Navigator.of(context).pop(),
            child: Text(l10n.featureClose),
          ),
        ],
      ),
    );
  }

  void _copyOAuthUrl() {
    final url = _oauthSession?.authorizeUrl;
    if (url == null || url.isEmpty) return;
    Clipboard.setData(ClipboardData(text: url));
    AppToast.show('已复制水鱼授权链接，可粘贴到无痕窗口打开', tone: AppToastTone.success);
  }

  Future<void> _logoutCurrentAccount() async {
    if (_savingSession || _oauthStarting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(context.l10n.flowSignOutOfDivingFish),
        content: Text(context.l10n.flowSigningOutClearsSavedLoginDetailsAnd),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(context.l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(context.l10n.flowSignOut),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _savingSession = true);
    try {
      await UserProfileNotifier.clearShuiyuAccountCache();
      if (!mounted) return;
      AppToast.show(context.l10n.flowSignedOutOfDivingFish,
          tone: AppToastTone.success);
      setState(() {
        _savingSession = false;
        _profile = null;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _savingSession = false;
        _oauthError = context.l10n.helpSignOut;
      });
    }
  }

  Widget _loggedOutBody(AppLocalizations l10n, Brightness brightness) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '点击下方按钮前往水鱼账号中心（auth.diving-fish.com）登录并授权，无需在 App 内输入水鱼密码。',
          style: TextStyle(fontSize: 13, color: AppColors.greyHint(brightness)),
        ),
        const SizedBox(height: 10),
        buildOAuthCrossAccountTip(
          context,
          source: RefreshDataSource.shuiyu,
          addingNewAccount: widget.addingNewAccount,
        ),
        const SizedBox(height: 12),
        _oauthFeedbackBanner(brightness),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: _oauthStarting ? null : _startOAuth,
              icon: _oauthStarting
                  ? const ExpressiveLoadingIndicator(
                      size: 16, color: Colors.white)
                  : const Icon(Icons.login_rounded, size: 18),
              label: Text(
                _oauthSession != null
                    ? '重新发起授权'
                    : (widget.addingNewAccount
                        ? '前往水鱼授权新账号'
                        : '通过水鱼 OAuth 授权登录'),
                style: const TextStyle(fontSize: 13),
              ),
            ),
            if (_oauthSession != null) ...[
              OutlinedButton.icon(
                onPressed: _copyOAuthUrl,
                icon: const Icon(Icons.copy, size: 15),
                label: const Text('复制链接', style: TextStyle(fontSize: 13)),
              ),
              OutlinedButton(
                onPressed: _oauthPolling ? null : _pollOAuthOnce,
                child: Text(l10n.flowAuthorizedCheckAgain,
                    style: const TextStyle(fontSize: 13)),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _oauthFeedbackBanner(Brightness brightness) {
    final scheme = Theme.of(context).colorScheme;
    if (_oauthSession != null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            const ExpressiveLoadingIndicator(size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '请在浏览器中核对当前水鱼账号并同意授权，完成后返回 App 将自动保存登录状态。',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }
    if (_oauthError != null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.errorRed(brightness).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: AppColors.errorRed(brightness).withValues(alpha: 0.35),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _oauthError!,
              style: TextStyle(
                fontSize: 12,
                color: AppColors.errorRed(brightness),
              ),
            ),
            if (_oauthErrorCode == 'FISH_OAUTH_NO_BIND_QQ') ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _openProberHome,
                icon: const Icon(Icons.open_in_new, size: 15),
                label: Text(
                  context.l10n.flowLinkQQOnDivingFish,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  List<Widget> _profileRows(
      AppLocalizations l10n, Map<String, dynamic> p, Brightness brightness) {
    String text(String key, String fallback) {
      final value = p.tryGet<String>(key) ?? '';
      return value.isEmpty ? fallback : value;
    }

    final channelUid = p.tryGet<String>('qq_channel_uid') ?? '';
    return [
      _infoRow(l10n.flowUsername, text('username', l10n.flowNone2), brightness),
      _infoRow(l10n.flowNickname, text('nickname', l10n.flowNone2), brightness),
      _infoRow(
          l10n.flowVersionTitle, text('plate', l10n.flowNone2), brightness),
      _infoRow(l10n.flowRatingRank,
          _ratingName(l10n, p.tryGet<int>('additional_rating') ?? 0), brightness),
      _infoRow(
          l10n.flowLinkedQQ, text('bind_qq', l10n.flowNotLinked), brightness),
      if (channelUid.isNotEmpty)
        _infoRow(l10n.flowChannelID, channelUid, brightness),
    ];
  }

  Widget _statusSection(AppLocalizations l10n, Brightness brightness,
      bool? authorized, bool? writeAuthorized) {
    final known = _qq.isNotEmpty && !_checking;
    final color = !known || authorized == null
        ? AppColors.greyHint(brightness)
        : authorized
            ? AppColors.successGreen(brightness)
            : AppColors.warningOrange(brightness);
    final icon = !known || authorized == null
        ? Icons.verified_user_outlined
        : authorized
            ? Icons.check_circle
            : Icons.warning_amber;
    final Widget status;
    if (_checking) {
      status = const ExpressiveLoadingIndicator(size: 16);
    } else if (_qq.isEmpty) {
      status = Text(l10n.flowNoQQIDFoundRefreshDataOr,
          style: TextStyle(color: color, fontSize: 13));
    } else if (authorized == false) {
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.flowNotAuthorized,
              style: TextStyle(color: color, fontSize: 13)),
          const SizedBox(height: 6),
          Text(l10n.flowReadingDivingFishScoresRequiresBrowserAuthorization,
              style: TextStyle(
                  fontSize: 12, color: AppColors.greyHint(brightness))),
        ],
      );
    } else {
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
              authorized == true
                  ? l10n.flowAuthorized
                  : l10n.featureStatusUnknown,
              style: TextStyle(color: color, fontSize: 13)),
          if (authorized == true && writeAuthorized == false) ...[
            const SizedBox(height: 6),
            Text(
              l10n.flowDivingFishReadAuthorizedNeedWriteReauth,
              style: TextStyle(
                  fontSize: 12, color: AppColors.warningOrange(brightness)),
            ),
          ],
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(width: 8),
          Text(l10n.accountBindingDivingFishAuth,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(context).colorScheme.onSurface,
              )),
        ]),
        const SizedBox(height: 8),
        status,
        const SizedBox(height: 10),
        if (!widget.addingNewAccount) ...[
          buildOAuthCrossAccountTip(
            context,
            source: RefreshDataSource.shuiyu,
            addingNewAccount: false,
          ),
          const SizedBox(height: 10),
        ],
        _oauthFeedbackBanner(brightness),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton(
            onPressed: _oauthStarting || _checking ? null : _startOAuth,
            child: Text(
              authorized == true ? '重新授权 / 切换账号' : l10n.flowOpenAuthorizationLink,
              style: const TextStyle(fontSize: 13),
            ),
          ),
          if (_oauthSession != null) ...[
            OutlinedButton.icon(
              onPressed: _copyOAuthUrl,
              icon: const Icon(Icons.copy, size: 15),
              label: const Text('复制链接', style: TextStyle(fontSize: 13)),
            ),
            OutlinedButton(
              onPressed: _oauthPolling ? null : _pollOAuthOnce,
              child: Text(l10n.flowAuthorizedCheckAgain,
                  style: const TextStyle(fontSize: 13)),
            ),
          ] else ...[
            OutlinedButton(
              onPressed: _checking || _qq.isEmpty ? null : _check,
              child: Text(l10n.accountBindingRecheck,
                  style: const TextStyle(fontSize: 13)),
            ),
            if (!widget.addingNewAccount)
              OutlinedButton(
                onPressed: _oauthStarting ? null : _logoutCurrentAccount,
                child: Text(l10n.flowSignOut,
                    style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.error)),
              ),
          ],
        ]),
      ],
    );
  }

  Widget _infoRow(String label, String value, Brightness brightness) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(label,
                style: TextStyle(
                    color: AppColors.greyHint(brightness), fontSize: 13)),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  String _ratingName(AppLocalizations l10n, int rating) {
    final names = [
      l10n.flowBeginner,
      l10n.flow1stDan,
      l10n.flow2ndDan,
      l10n.flow3rdDan,
      l10n.flow4thDan,
      l10n.flow5thDan,
      l10n.flow6thDan,
      l10n.flow7thDan,
      l10n.flow8thDan,
      l10n.flow9thDan,
      l10n.flow10thDan,
      l10n.flowShin1stDan,
      l10n.flowShin2ndDan,
      l10n.flowShin3rdDan,
      l10n.flowShin4thDan,
      l10n.flowShin5thDan,
      l10n.flowShin6thDan,
      l10n.flowShin7thDan,
      l10n.flowShin8thDan,
      l10n.flowShin9thDan,
      l10n.flowShin10thDan,
      l10n.flowShinKaiden,
      l10n.flowUraKaiden,
    ];
    if (rating < 0 || rating >= names.length) return '$rating';
    return '${names[rating]} ($rating)';
  }
}
