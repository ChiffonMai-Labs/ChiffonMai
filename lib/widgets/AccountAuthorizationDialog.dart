import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constant/CacheKeyConstant.dart';
import '../l10n/LocalizationsExtension.dart';
import '../utils/AppError.dart';
import '../manager/AWMC/AwmcForumOAuthManager.dart';
import '../manager/LuoXue/LuoXueOAuthManager.dart';
import '../manager/LuoXue/LuoXueUserPlayDataManager.dart';
import '../service/AWMC/AwmcQrSyncService.dart';
import '../service/Account/AccountAuthorizationStore.dart';
import '../service/Account/AccountCredentialVault.dart';
import '../service/Account/AccountStore.dart';
import '../service/Account/AccountSwitchService.dart';
import '../utils/AppTaskActivity.dart';
import '../utils/AppTheme.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import '../utils/ExternalLaunchUtil.dart';
import 'AppDialogs.dart';
import 'AppToast.dart';
import 'AppUi.dart';
import 'OAuthCrossAccountGuard.dart';
import 'RefreshDataDialog.dart' show launchUrlFallback;

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
/// 账号授权/绑定对话框的操作结果。
class AccountAuthorizationResult {
  /// 本次是否在对话框内新保存了有效的授权或绑定信息。
  final bool saved;

  /// 打开前处于无或未成功状态，且本次新保存变为成功状态时为 true。
  final bool becameSuccessful;

  /// AWMC NET 绑定的 QQ 号（落雪场景为空）。
  final String awmcQQ;

  /// 本次授权确认的账号 ID（水鱼/AWMC 为 QQ，落雪为 friendCode；未取到则为空）。
  final String accountId;

  const AccountAuthorizationResult({
    required this.saved,
    required this.becameSuccessful,
    required this.awmcQQ,
    this.accountId = '',
  });
}

bool _accountAuthDialogOpen = false;

/// 账号配置只保存授权或查询账号，刷新由独立入口执行。
Future<AccountAuthorizationResult> showAccountAuthorizationDialog(
  BuildContext context, {
  required bool luoxue,
  bool addingNewAccount = false,
  String? rankingQq,
}) async {
  if (_accountAuthDialogOpen) {
    return const AccountAuthorizationResult(
      saved: false,
      becameSuccessful: false,
      awmcQQ: '',
    );
  }
  _accountAuthDialogOpen = true;
  try {
    return await AppTaskActivity.run<AccountAuthorizationResult>(() async {
      var initialAwmcQq = '';
      var hadBefore = false;
      final result = await showDialog<String?>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _AccountAuthorizationDialog(
          luoxue: luoxue,
          addingNewAccount: addingNewAccount,
          rankingQq: rankingQq,
          onInitialStateResolved: ({
            required bool hadBeforeResolved,
            required String resolvedAwmcQq,
          }) {
            hadBefore = hadBeforeResolved;
            initialAwmcQq = resolvedAwmcQq;
          },
        ),
      );
      final saved = result != null && result.isNotEmpty;
      final becameSuccessful = saved && !hadBefore;
      final savedAwmcQQ = !luoxue && saved ? result : initialAwmcQq;
      final accountId = saved && result != 'ok' ? result : '';
      if (luoxue && becameSuccessful && context.mounted) {
        await maybeOfferReverseMigrationToLuoXue(context);
      }
      return AccountAuthorizationResult(
        saved: saved,
        becameSuccessful: becameSuccessful,
        awmcQQ: savedAwmcQQ,
        accountId: accountId,
      );
    });
  } finally {
    _accountAuthDialogOpen = false;
  }
}

/// 若用户已绑定 AWMC NET，首次完成落雪授权后可选一次性将 AWMC NET 成绩迁入落雪。
Future<void> maybeOfferReverseMigrationToLuoXue(BuildContext context) async {
  try {
    final awmcQq = await AwmcQrSyncService.resolveAwmcNetQq();
    if (awmcQq == null || !AwmcQrSyncService.qqPattern.hasMatch(awmcQq)) return;
    final prefs = await SharedPreferences.getInstance();
    final prompted =
        prefs.getStringList(CacheKeyConstant.proberReverseMigrationPrompted) ??
            const <String>[];
    final key = 'lx:$awmcQq';
    if (prompted.contains(key)) return;
    await prefs.setStringList(
      CacheKeyConstant.proberReverseMigrationPrompted,
      [...prompted, key],
    );
    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: const Text('同步已有成绩到落雪？'),
        content: const Text(
          '检测到你已绑定 AWMC NET，是否将 AWMC NET 上已有的成绩一次性迁移至刚授权的落雪账号？（不会消耗机台二维码）',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('暂不'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('立即迁移'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    AppToast.show('正在从 AWMC NET 迁移成绩至落雪…', tone: AppToastTone.info);
    final res = await AwmcQrSyncService.migrateAwmcToLuoXue(awmcQq: awmcQq);
    if (!context.mounted) return;
    if (res.ok) {
      AppToast.show(
        '已迁移 ${res.totalRecords} 条成绩到落雪'
        '${res.skipped > 0 ? '（跳过 ${res.skipped} 条）' : ''}',
        tone: AppToastTone.success,
      );
    } else {
      AppToast.showError(AppError(
          code: res.code ?? 'SYNC-MIGRATE',
          userMessage: res.message ?? context.l10n.helpSaveError,
          stage: '迁移成绩',
        ));
    }
  } catch (_) {}
}

/// 若用户已绑定 AWMC NET，首次完成水鱼写入授权后可选一次性将 AWMC NET 成绩迁入水鱼。
Future<void> maybeOfferReverseMigrationToFish(
  BuildContext context, {
  required String fishQq,
}) async {
  try {
    final awmcQq = await AwmcQrSyncService.resolveAwmcNetQq();
    if (awmcQq == null || !AwmcQrSyncService.qqPattern.hasMatch(awmcQq)) return;
    final prefs = await SharedPreferences.getInstance();
    final prompted =
        prefs.getStringList(CacheKeyConstant.proberReverseMigrationPrompted) ??
            const <String>[];
    final key = 'fish:$fishQq';
    if (prompted.contains(key)) return;
    await prefs.setStringList(
      CacheKeyConstant.proberReverseMigrationPrompted,
      [...prompted, key],
    );
    if (!context.mounted) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: const Text('同步已有成绩到水鱼？'),
        content: const Text(
          '检测到你已绑定 AWMC NET，是否将 AWMC NET 上已有的成绩一次性迁移至刚授权的水鱼账号？（不会消耗机台二维码）',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('暂不'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('立即迁移'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    AppToast.show('正在从 AWMC NET 迁移成绩至水鱼…', tone: AppToastTone.info);
    final res = await AwmcQrSyncService.migrateAwmcToFish(
      awmcQq: awmcQq,
      fishQq: fishQq,
    );
    if (!context.mounted) return;
    if (res.ok) {
      AppToast.show(
        '已迁移 ${res.totalRecords} 条成绩到水鱼'
        '${res.skipped > 0 ? '（跳过 ${res.skipped} 条）' : ''}',
        tone: AppToastTone.success,
      );
    } else {
      AppToast.showError(AppError(
          code: res.code ?? 'SYNC-MIGRATE',
          userMessage: res.message ?? context.l10n.helpSaveError,
          stage: '迁移成绩',
        ));
    }
  } catch (_) {}
}

class _AccountAuthorizationDialog extends StatefulWidget {
  const _AccountAuthorizationDialog({
    required this.luoxue,
    this.addingNewAccount = false,
    this.rankingQq,
    this.onInitialStateResolved,
  });
  final bool luoxue;
  final bool addingNewAccount;
  final String? rankingQq;
  final void Function({
    required bool hadBeforeResolved,
    required String resolvedAwmcQq,
  })? onInitialStateResolved;
  @override
  State<_AccountAuthorizationDialog> createState() =>
      _AccountAuthorizationDialogState();
}

class _AccountAuthorizationDialogState
    extends State<_AccountAuthorizationDialog> with WidgetsBindingObserver {
  final authCodeController = TextEditingController();
  String _boundAwmcQq = '';
  bool _hasAwmcOAuthToken = false;
  bool _saving = false;
  bool _loadingInitial = false;
  bool _initializingProfile = false;
  String? _boundFishQq;
  bool _hasLxAuth = false;
  AwmcForumOAuthSession? _awmcOAuthSession;
  bool _awmcOAuthStarting = false;
  bool _awmcOAuthPolling = false;
  String? _awmcOAuthError;
  Timer? _awmcOAuthTimer;
  int _awmcOAuthGeneration = 0;
  LuoXueOAuthSession? _lxOAuthSession;
  bool _lxOAuthStarting = false;
  bool _lxOAuthPolling = false;
  String? _lxOAuthError;
  Timer? _lxOAuthTimer;
  int _lxOAuthGeneration = 0;
  bool _showManualLxCode = false;
  bool _hasSavedLuoXueToken = false;

  bool get _hasBoundAwmcQq => RegExp(r'^\d{5,12}$').hasMatch(_boundAwmcQq);
  final _initialRevision = AccountSwitchService.revision;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.rankingQq != null) {
      _loadingInitial = false;
      return;
    }
    _loadingInitial = !widget.addingNewAccount;
    if (widget.addingNewAccount) {
      widget.onInitialStateResolved?.call(
        hadBeforeResolved: false,
        resolvedAwmcQq: '',
      );
      if (!widget.luoxue) {
        _loadExternalSources();
      }
    } else {
      unawaited(_loadInitialState());
    }
  }

  /// 先弹出对话框，再在内部异步读取既有授权状态与绑定 QQ，避免阻塞首帧弹出。
  Future<void> _loadInitialState() async {
    try {
      if (widget.luoxue) {
        final authorized = await LuoXueOAuthManager().isLoggedIn();
        widget.onInitialStateResolved?.call(
          hadBeforeResolved: authorized,
          resolvedAwmcQq: '',
        );
        if (!mounted) return;
        setState(() {
          _hasSavedLuoXueToken = authorized;
          _loadingInitial = false;
        });
      } else {
        final qq = (await AccountAuthorizationStore.awmcQQ()).trim();
        final hasQqBefore = RegExp(r'^\d{5,12}$').hasMatch(qq);
        widget.onInitialStateResolved?.call(
          hadBeforeResolved: hasQqBefore,
          resolvedAwmcQq: qq,
        );
        if (!mounted) return;
        setState(() {
          _boundAwmcQq = qq;
          _loadingInitial = false;
        });
        unawaited(_loadExternalSources());
        unawaited(_loadAwmcOAuthState());
      }
    } catch (_) {
      widget.onInitialStateResolved?.call(
        hadBeforeResolved: false,
        resolvedAwmcQq: '',
      );
      if (!mounted) return;
      setState(() => _loadingInitial = false);
    }
  }

  Future<void> _loadAwmcOAuthState() async {
    final qq = _boundAwmcQq.trim();
    if (!RegExp(r'^\d{5,12}$').hasMatch(qq)) return;
    final hasToken =
        await AwmcForumOAuthManager.hasValidOAuthSession(expectedQq: qq);
    if (!mounted) return;
    setState(() => _hasAwmcOAuthToken = hasToken);
  }

  Future<void> _persistAwmcQq(
    String qq, {
    String authToken = '',
    String username = '',
  }) async {
    await AwmcForumOAuthManager.saveAuthorizedSession(
      qq: qq,
      authToken: authToken,
      username: username,
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed || _saving) return;
    if (_awmcOAuthSession != null) {
      unawaited(_pollAwmcOAuthOnce());
    }
    if (_lxOAuthSession != null) {
      unawaited(_pollLxOAuthOnce());
    }
  }

  void _stopAwmcOAuth({bool clearError = false}) {
    _awmcOAuthGeneration++;
    _awmcOAuthTimer?.cancel();
    _awmcOAuthTimer = null;
    _awmcOAuthPolling = false;
    _awmcOAuthSession = null;
    if (clearError) _awmcOAuthError = null;
  }

  void _stopLxOAuth({bool clearError = false}) {
    _lxOAuthGeneration++;
    _lxOAuthTimer?.cancel();
    _lxOAuthTimer = null;
    _lxOAuthPolling = false;
    _lxOAuthSession = null;
    if (clearError) _lxOAuthError = null;
  }

  Future<void> _snapshotActiveLuoXueIfNeeded() async {
    final activeId =
        await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue);
    if (activeId.isNotEmpty) {
      await AccountCredentialVault.snapshotActiveSlotToVault(
        RefreshDataSource.luoxue,
        activeId,
      );
    }
  }

  Future<void> _finalizeLuoXueAuthorization() async {
    setState(() => _saving = true);
    try {
      final player = await LuoXueUserPlayDataManager().getPlayerInfo();
      if (!mounted) return;
      if (player != null) {
        final friendCode = player.friendCode.toString();
        final alreadyExisted =
            await AccountStore.hasAccount(
                    RefreshDataSource.luoxue, friendCode) ||
                await AccountCredentialVault.hasAccount(
                    RefreshDataSource.luoxue, friendCode);
        await LuoXueOAuthManager().bindActiveTokenToAccount(
          friendCode: friendCode,
          nickname: player.name,
        );
        await AccountSwitchService.onAccountAuthorized(
          source: RefreshDataSource.luoxue,
          accountId: friendCode,
          nickname: player.name,
        );
        if (!mounted) return;
        if (widget.addingNewAccount && alreadyExisted) {
          setState(() => _saving = false);
          final retry = await showCrossAccountDetectedDialog(
            context,
            source: RefreshDataSource.luoxue,
            accountId: friendCode,
            displayName: player.name,
          );
          if (!mounted) return;
          if (retry) {
            unawaited(_startLxOAuth());
            return;
          }
          Navigator.of(context).pop<String?>(friendCode);
          return;
        }
        AppToast.show(
          player.name.isNotEmpty
              ? '已完成落雪授权：${player.name}（ID $friendCode）'
              : '已完成落雪授权（ID $friendCode）',
          tone: AppToastTone.success,
        );
        Navigator.of(context).pop<String?>(friendCode);
        return;
      }
      AppToast.show(context.l10n.accountConfigurationSaved,
          tone: AppToastTone.success);
      Navigator.of(context).pop<String?>('ok');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _startLxOAuth() async {
    if (_saving || _lxOAuthStarting) return;
    setState(() {
      _stopLxOAuth(clearError: true);
      _lxOAuthStarting = true;
    });
    await _snapshotActiveLuoXueIfNeeded();
    final gen = _lxOAuthGeneration;
    final res = await LuoXueOAuthManager().startOAuthSession();
    if (!mounted || gen != _lxOAuthGeneration) return;
    if (res.session == null) {
      setState(() {
        _lxOAuthStarting = false;
        _lxOAuthError = ErrorRecovery.authorization(res.error, context.l10n);
      });
      AppToast.show(_lxOAuthError!, tone: AppToastTone.error);
      return;
    }
    final session = res.session!;
    setState(() {
      _lxOAuthStarting = false;
      _lxOAuthSession = session;
      _lxOAuthError = null;
    });
    _lxOAuthTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_pollLxOAuthOnce()),
    );
    await _openOAuthUrl(session.authorizeUrl, label: '落雪授权');
  }

  Future<void> _openOAuthUrl(String url, {required String label}) async {
    try {
      if (await ExternalLaunchUtil.openString(url)) {
        return;
      }
    } catch (e) {
      debugPrint('打开$label链接失败: $e');
    }
    if (!mounted) return;
    launchUrlFallback(url, context);
  }

  Future<void> _pollLxOAuthOnce() async {
    final session = _lxOAuthSession;
    if (session == null || _lxOAuthPolling || _saving) return;
    final gen = _lxOAuthGeneration;
    _lxOAuthPolling = true;
    try {
      final result =
          await LuoXueOAuthManager().pollOAuthStatus(session.sessionId);
      if (!mounted || gen != _lxOAuthGeneration) return;
      switch (result.status) {
        case LuoXueOAuthPollStatus.pending:
          return;
        case LuoXueOAuthPollStatus.completed:
          _stopLxOAuth(clearError: true);
          await _finalizeLuoXueAuthorization();
          return;
        case LuoXueOAuthPollStatus.failed:
        case LuoXueOAuthPollStatus.expired:
          final msg = ErrorRecovery.authorization(result.error, context.l10n, code: result.errorCode);
          setState(() {
            _stopLxOAuth();
            _lxOAuthError = msg;
          });
          AppToast.show(msg, tone: AppToastTone.error);
          return;
      }
    } finally {
      _lxOAuthPolling = false;
    }
  }

  Future<void> _startAwmcOAuth() async {
    if (_saving || _awmcOAuthStarting) return;
    setState(() {
      _stopAwmcOAuth(clearError: true);
      _awmcOAuthStarting = true;
    });
    final gen = _awmcOAuthGeneration;
    final res = await AwmcForumOAuthManager.instance.startSession();
    if (!mounted || gen != _awmcOAuthGeneration) return;
    if (res.session == null) {
      setState(() {
        _awmcOAuthStarting = false;
        _awmcOAuthError = ErrorRecovery.authorization(
            widget.rankingQq == null ? res.error : null, context.l10n);
      });
      AppToast.show(_awmcOAuthError!, tone: AppToastTone.error);
      return;
    }
    final session = res.session!;
    setState(() {
      _awmcOAuthStarting = false;
      _awmcOAuthSession = session;
      _awmcOAuthError = null;
    });
    _awmcOAuthTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => unawaited(_pollAwmcOAuthOnce()),
    );
    await _openAwmcOAuthUrl(session.authorizeUrl);
  }

  Future<void> _openAwmcOAuthUrl(String url) async {
    try {
      if (await ExternalLaunchUtil.openString(url)) {
        return;
      }
    } catch (e) {
      debugPrint('打开 AWMC 论坛授权链接失败: $e');
    }
    if (!mounted) return;
    launchUrlFallback(url, context);
  }

  Future<void> _pollAwmcOAuthOnce() async {
    final session = _awmcOAuthSession;
    if (session == null || _awmcOAuthPolling || _saving) return;
    final gen = _awmcOAuthGeneration;
    _awmcOAuthPolling = true;
    try {
      final result =
          await AwmcForumOAuthManager.instance.pollStatus(session.sessionId);
      if (!mounted || gen != _awmcOAuthGeneration) return;
      switch (result.status) {
        case AwmcForumOAuthPollStatus.pending:
          return;
        case AwmcForumOAuthPollStatus.completed:
          _stopAwmcOAuth(clearError: true);
          // 从排行榜恢复时只允许续期原账号，避免浏览器的其他登录覆盖当前绑定。
          final expected = widget.rankingQq;
          if (expected != null && result.qq != expected) {
            setState(() => _awmcOAuthError = context.l10n.rankingAwmcMismatch);
            return;
          }
          setState(() {
            _boundAwmcQq = result.qq;
            _hasAwmcOAuthToken = result.authToken.isNotEmpty;
            _saving = true;
          });
          try {
            final alreadyExisted = widget.addingNewAccount &&
                (await AccountStore.hasAccount(
                        RefreshDataSource.awmc, result.qq) ||
                    await AccountCredentialVault.hasAccount(
                        RefreshDataSource.awmc, result.qq));
            if (!mounted) return;
            if (expected != null &&
                (AccountSwitchService.revision != _initialRevision ||
                    AccountSwitchService.isBusy)) {
              setState(() {
                _saving = false;
                _awmcOAuthError = context.l10n.helpAccountCheck;
              });
              return;
            }
            await _persistAwmcQq(
              result.qq,
              authToken: result.authToken,
              username: result.username,
            );
            await AccountSwitchService.onAccountAuthorized(
              source: RefreshDataSource.awmc,
              accountId: result.qq,
              nickname: result.username,
            );
            if (!mounted) return;
            if (widget.addingNewAccount && alreadyExisted) {
              setState(() => _saving = false);
              final retry = await showCrossAccountDetectedDialog(
                context,
                source: RefreshDataSource.awmc,
                accountId: result.qq,
                displayName: result.username,
              );
              if (!mounted) return;
              if (retry) {
                unawaited(_startAwmcOAuth());
                return;
              }
              Navigator.of(context).pop<String?>(result.qq);
              return;
            }
            final label = result.username.isNotEmpty
                ? '${result.username}（QQ ${result.qq}）'
                : 'QQ ${result.qq}';
            AppToast.show(expected == null
                ? '已通过 AWMC 论坛授权绑定 $label'
                : context.l10n.flowAuthorizedYouCanNowRefreshData,
                tone: AppToastTone.success);
            Navigator.of(context).pop<String?>(result.qq);
          } catch (_) {
            if (!mounted) return;
            setState(() {
              _saving = false;
              _awmcOAuthError = context.l10n.helpSaveAccount;
            });
          }
          return;
        case AwmcForumOAuthPollStatus.failed:
        case AwmcForumOAuthPollStatus.expired:
          final msg = widget.rankingQq == null
              ? ErrorRecovery.authorization(result.error, context.l10n)
              : result.status == AwmcForumOAuthPollStatus.expired
                  ? context.l10n.qqPlayerExpired
                  : ErrorRecovery.authorization(null, context.l10n);
          setState(() {
            _stopAwmcOAuth();
            _awmcOAuthError = msg;
          });
          AppToast.show(msg, tone: AppToastTone.error);
          return;
      }
    } finally {
      _awmcOAuthPolling = false;
    }
  }

  Future<void> _loadExternalSources() async {
    try {
      final fishQq = await AwmcQrSyncService.resolveDivingFishQq();
      final lxAuth = await AwmcQrSyncService.hasLuoXueSyncAuth();
      if (!mounted) return;
      setState(() {
        _boundFishQq = fishQq;
        _hasLxAuth = lxAuth;
      });
    } catch (_) {}
  }

  Future<void> _initAwmcFromExternal({required bool fromFish}) async {
    if (_saving || _initializingProfile) return;
    final qq = _boundAwmcQq.trim();
    if (!RegExp(r'^\d{5,12}$').hasMatch(qq)) {
      AppToast.show('请先通过 AWMC 论坛授权绑定 QQ', tone: AppToastTone.warning);
      return;
    }
    setState(() {
      _saving = true;
      _initializingProfile = true;
    });
    try {
      await AccountAuthorizationStore.saveAwmcQQ(qq);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(CacheKeyConstant.awmcNetSyncQQ, qq);
      final res = fromFish
          ? await AwmcQrSyncService.initAwmcProfileFromFish(
              awmcQq: qq,
              fishQq: _boundFishQq!,
            )
          : await AwmcQrSyncService.initAwmcProfileFromLuoXue(awmcQq: qq);
      if (!mounted) return;
      if (res.ok) {
        AppToast.show(
          '已用${fromFish ? '水鱼' : '落雪'}成绩初始化 AWMC NET 档案（${res.totalRecords} 条）',
          tone: AppToastTone.success,
        );
        Navigator.of(context).pop<String?>(qq);
      } else {
        AppToast.showError(AppError(
          code: res.code ?? 'SYNC-MIGRATE',
          userMessage: res.message ?? context.l10n.helpSaveError,
          stage: '迁移成绩',
        ));
      }
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _initializingProfile = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _stopAwmcOAuth();
    _stopLxOAuth();
    WidgetsBinding.instance.removeObserver(this);
    authCodeController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !widget.luoxue) return;
    final value = authCodeController.text.trim();
    if (value.isEmpty) {
      if (_hasSavedLuoXueToken) {
        Navigator.of(context).pop<String?>('');
      } else {
        AppToast.show(
          context.l10n.flowEnterYourLXNSAuthorizationCodeFirst,
          tone: AppToastTone.warning,
        );
      }
      return;
    }
    final failureMessage = context.l10n.accountAuthorizationFailed;
    setState(() => _saving = true);
    try {
      await _snapshotActiveLuoXueIfNeeded();
      final token = await LuoXueOAuthManager().exchangeCodeForToken(value);
      if (token == null) throw StateError(failureMessage);
      if (!mounted) return;
      await _finalizeLuoXueAuthorization();
    } catch (_) {
      if (mounted) {
        AppToast.show(context.l10n.accountAuthorizationFailed,
            tone: AppToastTone.error);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final qq = widget.rankingQq;
    if (qq != null) {
      final session = _awmcOAuthSession;
      return PopScope(
        canPop: !_saving,
        child: AppAlertDialog(
          title: Text(l10n.rankingUploadIncompleteTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.rankingUploadIncompleteLead),
                const SizedBox(height: 12),
                Text(l10n.rankingAwmcReauthorize(qq)),
                if (session != null) ...[
                  const SizedBox(height: 12),
                  Text(l10n.qqPlayerOAuthWaiting),
                ],
                if (_awmcOAuthError != null) ...[
                  const SizedBox(height: 12),
                  Text(_awmcOAuthError!, style: TextStyle(color: scheme.error)),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(),
              child: Text(session == null
                  ? l10n.featureClose
                  : l10n.qqPlayerOAuthCancel),
            ),
            FilledButton(
              onPressed: _saving || _awmcOAuthStarting
                  ? null
                  : session == null
                      ? _startAwmcOAuth
                      : () => _openAwmcOAuthUrl(session.authorizeUrl),
              child: Text(_saving || _awmcOAuthStarting
                  ? l10n.flowLoading2
                  : session == null
                      ? l10n.flowAuthorizeAgain
                      : l10n.qqPlayerOAuthReopen),
            ),
          ],
        ),
      );
    }
    return PopScope(
      canPop: !_saving,
      child: AppAlertDialog(
        title: Text(widget.addingNewAccount
            ? (widget.luoxue ? '添加落雪账号' : '添加 AWMC NET 账号')
            : (widget.luoxue
                ? l10n.accountAuthorizeLXNS
                : l10n.accountLinkAWMC)),
        content: SizedBox(
          width: 520,
          child: _loadingInitial
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const ExpressiveLoadingIndicator.contained(size: 40),
                      const SizedBox(height: 12),
                      Text(
                        widget.luoxue
                            ? l10n.flowCheckingAuthorization
                            : l10n.flowReadingAccountState,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: AbsorbPointer(
                    absorbing: _saving,
                    child: widget.luoxue
                        ? _buildLuoXuePanel(Theme.of(context).brightness)
                        : _buildAwmcPanel(Theme.of(context).brightness),
                  ),
                ),
        ),
        actions: !_loadingInitial && widget.luoxue && _showManualLxCode
            ? [
                TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: Text(l10n.featureCancel)),
                FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(_saving ? l10n.flowLoading2 : l10n.save)),
              ]
            : [
                TextButton(
                    onPressed:
                        _saving ? null : () => Navigator.of(context).pop(),
                    child: Text(_loadingInitial
                        ? l10n.featureCancel
                        : l10n.featureClose)),
              ],
      ),
    );
  }

  Widget _buildLuoXuePanel(Brightness brightness) {
    final scheme = Theme.of(context).colorScheme;
    final activeSession = _lxOAuthSession;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_hasSavedLuoXueToken) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.successSurface(brightness),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: AppColors.successForeground(brightness)
                    .withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: AppColors.successForeground(brightness),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.l10n.flowLXNSAuthorizationSavedItRenewsAutomaticallyNo,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.successForeground(brightness),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_hasSavedLuoXueToken || widget.addingNewAccount) ...[
          buildOAuthCrossAccountTip(
            context,
            source: RefreshDataSource.luoxue,
            addingNewAccount: widget.addingNewAccount,
          ),
          const SizedBox(height: 10),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 16, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    '落雪查分器一键授权',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '点击下方按钮在浏览器中同意落雪查分器（maimai.lxns.net）授权，完成后切回本应用即可自动保存，无需复制粘贴授权码。',
                style: TextStyle(
                    fontSize: 12, color: AppColors.greyHint(brightness)),
              ),
              const SizedBox(height: 10),
              if (activeSession == null)
                FilledButton.icon(
                  icon: _lxOAuthStarting
                      ? ExpressiveLoadingIndicator(
                          size: 14, color: scheme.onPrimary)
                      : const Icon(Icons.login_rounded, size: 16),
                  label: Text(
                    _lxOAuthStarting
                        ? '正在发起授权…'
                        : (_hasSavedLuoXueToken
                            ? '重新授权落雪账号'
                            : '前往落雪一键授权'),
                  ),
                  onPressed:
                      (_saving || _lxOAuthStarting) ? null : _startLxOAuth,
                )
              else ...[
                Row(
                  children: [
                    const ExpressiveLoadingIndicator(size: 14),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '等待在浏览器中完成落雪授权，完成后切回本应用即可自动保存…',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 15),
                      label: const Text('重新打开',
                          style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () => _openOAuthUrl(
                        activeSession.authorizeUrl,
                        label: '落雪授权',
                      ),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy, size: 15),
                      label: const Text('复制链接',
                          style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: activeSession.authorizeUrl));
                        AppToast.show(
                          '已复制落雪授权链接，请粘贴到浏览器打开',
                          tone: AppToastTone.success,
                        );
                      },
                    ),
                    TextButton(
                      onPressed: () => setState(() => _stopLxOAuth()),
                      child: const Text('取消等待',
                          style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ],
              if (_lxOAuthError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _lxOAuthError!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          icon: Icon(
            _showManualLxCode
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            size: 18,
          ),
          label: Text(
            _showManualLxCode ? '收起手动授权码' : '无法自动跳转？改用手动授权码',
            style: const TextStyle(fontSize: 12.5),
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          ),
          onPressed: _saving
              ? null
              : () => setState(() => _showManualLxCode = !_showManualLxCode),
        ),
        if (_showManualLxCode) ...[
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.warningOrange(brightness).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                  color: AppColors.warningOrange(brightness)
                      .withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.info_outline,
                        size: 16, color: AppColors.warningOrange(brightness)),
                    const SizedBox(width: 6),
                    Text(context.l10n.flowAuthorizationButtonNotWorking,
                        style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.warningOrange(brightness))),
                  ],
                ),
                const SizedBox(height: 6),
                Text(context.l10n.flowCopyThisLinkAndOpenItManually,
                    style: TextStyle(
                        fontSize: 12, color: AppColors.greyHint(brightness))),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: Text(context.l10n.flowAuthorize2,
                          style: const TextStyle(fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onPressed: () {
                        final url =
                            LuoXueUserPlayDataManager().getAuthorizationUrl();
                        unawaited(_openOAuthUrl(url, label: '落雪手动授权'));
                      },
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy, size: 16),
                      label: Text(context.l10n.flowCopyAuthorizationLink,
                          style: const TextStyle(fontSize: 13)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                      onPressed: () {
                        final url =
                            LuoXueUserPlayDataManager().getAuthorizationUrl();
                        Clipboard.setData(ClipboardData(text: url));
                        AppToast.show(
                            context.l10n.flowAuthorizationLinkCopiedPasteItIntoYour,
                            tone: AppToastTone.warning);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(context.l10n.flowAfterAuthorizingCopyTheCodeShownOn,
              style: TextStyle(
                  fontSize: 12, color: AppColors.greyHint(brightness))),
          const SizedBox(height: 8),
          TextField(
            controller: authCodeController,
            decoration: InputDecoration(
              labelText: context.l10n.flowEnterAuthorizationCode,
              hintText: context.l10n.flowPasteAuthorizationCode,
            ).insetLabel(context),
          ),
        ],
      ],
    );
  }

  Widget _buildAwmcPanel(Brightness brightness) {
    final scheme = Theme.of(context).colorScheme;
    final activeSession = _awmcOAuthSession;
    final hasBoundQq = _hasBoundAwmcQq;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasBoundQq && !widget.addingNewAccount) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _hasAwmcOAuthToken
                  ? AppColors.successSurface(brightness)
                  : AppColors.warningOrange(brightness).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: (_hasAwmcOAuthToken
                        ? AppColors.successForeground(brightness)
                        : AppColors.warningOrange(brightness))
                    .withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _hasAwmcOAuthToken
                      ? Icons.check_circle_rounded
                      : Icons.warning_amber_rounded,
                  size: 16,
                  color: _hasAwmcOAuthToken
                      ? AppColors.successForeground(brightness)
                      : AppColors.warningOrange(brightness),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _hasAwmcOAuthToken
                            ? '已通过 AWMC 论坛授权绑定 QQ：$_boundAwmcQq'
                            : '当前绑定 QQ：$_boundAwmcQq（旧版方式，待完成论坛 OAuth 授权）',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: _hasAwmcOAuthToken
                              ? AppColors.successForeground(brightness)
                              : AppColors.warningOrange(brightness),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _hasAwmcOAuthToken
                            ? '原有绑定会继续保留；如需换绑，请通过下方 AWMC 论坛重新授权。'
                            : '为全面弃用 QQ 号直输，请点击下方按钮通过 AWMC 论坛完成一次 OAuth 授权升级。',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.greyHint(brightness),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (hasBoundQq || widget.addingNewAccount) ...[
          buildOAuthCrossAccountTip(
            context,
            source: RefreshDataSource.awmc,
            addingNewAccount: widget.addingNewAccount,
          ),
          const SizedBox(height: 10),
        ],
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.primaryContainer.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: scheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.verified_user_outlined,
                      size: 16, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'AWMC 论坛 OAuth 授权绑定',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '请登录 AWMC 论坛（bbs.wmc.pub）完成授权，系统将自动识别已验证的 QQ 邮箱并提取查分 QQ，不再支持手动输入 QQ 号。',
                style: TextStyle(
                    fontSize: 12, color: AppColors.greyHint(brightness)),
              ),
              const SizedBox(height: 10),
              if (activeSession == null)
                FilledButton.icon(
                  icon: _awmcOAuthStarting
                      ? ExpressiveLoadingIndicator(size: 14, color: scheme.onPrimary)
                      : const Icon(Icons.login_rounded, size: 16),
                  label: Text(
                    _awmcOAuthStarting
                        ? '正在发起授权…'
                        : (hasBoundQq
                            ? '通过 AWMC 论坛重新授权 / 换绑'
                            : '通过 AWMC 论坛授权绑定'),
                  ),
                  onPressed: (_saving || _awmcOAuthStarting)
                      ? null
                      : _startAwmcOAuth,
                )
              else ...[
                Row(
                  children: [
                    const ExpressiveLoadingIndicator(size: 14),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '等待在浏览器中完成 AWMC 论坛授权，完成后切回本应用即可自动识别…',
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new, size: 15),
                      label: const Text('重新打开',
                          style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () =>
                          _openAwmcOAuthUrl(activeSession.authorizeUrl),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.copy, size: 15),
                      label: const Text('复制链接',
                          style: TextStyle(fontSize: 12.5)),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                      ),
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: activeSession.authorizeUrl));
                        AppToast.show(
                          '已复制 AWMC 论坛授权链接，请粘贴到浏览器打开',
                          tone: AppToastTone.success,
                        );
                      },
                    ),
                    TextButton(
                      onPressed: () => setState(() => _stopAwmcOAuth()),
                      child: const Text('取消等待',
                          style: TextStyle(fontSize: 12.5)),
                    ),
                  ],
                ),
              ],
              if (_awmcOAuthError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _awmcOAuthError!,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.error,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.linkBlue(brightness).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
                color: AppColors.linkBlue(brightness).withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 16, color: AppColors.linkBlue(brightness)),
                  const SizedBox(width: 6),
                  Text('AWMC NET 档案与初始化说明',
                      style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppColors.linkBlue(brightness))),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                context.l10n.flowAWMCNETIsAThirdPartyScore,
                style: TextStyle(
                    fontSize: 12, color: AppColors.greyHint(brightness)),
              ),
              if ((_boundFishQq != null || _hasLxAuth) && hasBoundQq) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (_boundFishQq != null)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.sync_alt, size: 16),
                        label: Text(
                          _initializingProfile ? '正在初始化…' : '用水鱼成绩初始化档案',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                        ),
                        onPressed: _saving
                            ? null
                            : () => _initAwmcFromExternal(fromFish: true),
                      ),
                    if (_hasLxAuth)
                      OutlinedButton.icon(
                        icon: const Icon(Icons.sync_alt, size: 16),
                        label: Text(
                          _initializingProfile ? '正在初始化…' : '用落雪成绩初始化档案',
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 6),
                        ),
                        onPressed: _saving
                            ? null
                            : () => _initAwmcFromExternal(fromFish: false),
                      ),
                  ],
                ),
              ] else if (_boundFishQq != null || _hasLxAuth) ...[
                const SizedBox(height: 6),
                Text(
                  '完成上方论坛授权后，可在此一键使用已绑定的水鱼/落雪成绩初始化 AWMC NET 档案。',
                  style: TextStyle(
                      fontSize: 11.5, color: AppColors.greyHint(brightness)),
                ),
              ],
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(context.l10n.flowLinkQQUploadScoresOnAWMCNET,
                    style: const TextStyle(fontSize: 13)),
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
                onPressed: () async {
                  const url = 'https://net.wmc.pub/';
                  try {
                    if (await ExternalLaunchUtil.openString(url)) {
                      return;
                    }
                  } catch (e) {
                    debugPrint('打开 AWMC NET 失败: $e');
                  }
                  if (!mounted) return;
                  launchUrlFallback(url, context);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
