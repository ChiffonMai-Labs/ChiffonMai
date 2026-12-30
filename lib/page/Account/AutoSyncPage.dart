import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/FeatureLocalizations.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/AnimatedStatMetric.dart';
import 'dart:async';

import 'package:flutter/material.dart';

import '../../service/Sync/AutoSyncService.dart';
import '../../service/Account/AccountStore.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../utils/SecureCredentialStore.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../service/AWMC/AwmcQrSyncService.dart';
import '../../service/AWMC/AwmcQuickSyncService.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/Sync/SyncStatsService.dart';
import '../../utils/AppTheme.dart';
import '../../utils/AutoSyncDisplay.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/DivingFishAuthorizationDialog.dart';
import '../../widgets/ErrorMessageDialog.dart';
import '../../widgets/FishIcon.dart';
import '../../widgets/GuideLinkText.dart';
import '../../widgets/SettingsGroupUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/AppToast.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/QrQuickFillButtons.dart';

class AutoSyncPage extends StatefulWidget {
  const AutoSyncPage({super.key});
  @override
  State<AutoSyncPage> createState() => _AutoSyncPageState();
}

class _SourceState {
  final AutoSyncTask? task;
  final AutoSyncRegistration? registration;
  final bool ready;
  final String reason;
  final String? error;
  final String? accountId;
  final bool missingKey;
  final bool hasPersonalKey;
  final bool fishWriteMissing;
  final String? fishQq;
  const _SourceState({
    this.task,
    this.registration,
    this.ready = false,
    this.reason = '',
    this.error,
    this.accountId,
    this.missingKey = false,
    this.hasPersonalKey = false,
    this.fishWriteMissing = false,
    this.fishQq,
  });
  bool get enabled => task?.enabled ?? registration?.lastKnownEnabled ?? false;
}

class _AutoSyncPageState extends State<AutoSyncPage>
    with WidgetsBindingObserver {
  final _service = AutoSyncService.instance;
  final Map<SyncPlatform, _SourceState> _sources = {};
  bool _loading = true;
  SyncPlatform? _saving;
  int _request = 0;
  bool _refreshing = false;
  Timer? _pollTimer;
  int _queueRevision = 0;
  AutoSyncQueue? _queue;
  AutoSyncBatchResults? _previousQueue;
  bool _queueLoading = true;
  bool _queueRefreshing = false;
  bool _queueError = false;

  /// 还没绑定机台身份。三个数据源共用一份，统一收在「前置凭据与身份」分组里。
  bool _identityMissing = false;
  bool _bindFormExpanded = false;

  /// 各数据源行是否展开了上轮明细与保活续期区。
  final Set<SyncPlatform> _expandedSources = {};

  /// 页面级缓存水鱼 OAuth 写入权限结果，避免 3 秒定时轮询重复探测；手动刷新与回到前台时清空重检。
  final Map<String, bool?> _fishWriteCache = {};
  bool _openingFishAuth = false;
  bool _editingLxKey = false;
  bool _clearingLxKey = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
    _startPolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _pollTimer?.cancel();
    if (state == AppLifecycleState.resumed) {
      _fishWriteCache.clear();
      unawaited(_loadQueue());
      if (!_loading && _saving == null && !_refreshing) _load(silent: true);
      _startPolling();
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted) return;
      unawaited(_loadQueue());
      if (_loading || _saving != null || _refreshing) return;
      _load(silent: true);
    });
  }

  Future<bool?> _checkFishWrite(String qq) async {
    if (_fishWriteCache.containsKey(qq)) return _fishWriteCache[qq];
    final result = await AwmcQrSyncService.checkFishWriteAuthorized(qq);
    _fishWriteCache[qq] = result;
    return result;
  }

  Future<_SourceState> _loadSource(SyncPlatform platform) async {
    AutoSyncRegistration? registration;
    final source = AwmcQuickSyncService.sourceOf(platform);
    AccountMeta? account;
    String? accountId;
    String? fishQq;
    var missingKey = false;
    var hasPersonalKey = false;
    var fishWriteMissing = false;
    var ready = false;
    var reason = '';
    try {
      account = (await AccountStore.loadAll())[source.key];
      accountId = account?.id;
      if (platform == SyncPlatform.luoXue) {
        final key =
            await SecureCredentialStore.read(CacheKeyConstant.probeLxnsImportToken);
        hasPersonalKey = key != null && key.trim().isNotEmpty;
        missingKey = !hasPersonalKey;
        if (missingKey) {
          reason = appL10n.flowEnterYourPersonalKeyAboveToEnable;
        } else if (account == null || account.id.isEmpty) {
          reason = appL10n
              .flowNoP0AccountYetSignInThrough(appLocalizeLabel(platform.label));
        } else {
          await AwmcQuickSyncService.accountFor(
            platform,
            requireData: false,
            forAutoSync: true,
          );
          ready = await AwmcQuickIdentityStore.read() != null;
          reason = ready
              ? appL10n.flowSyncCredentialsReady
              : appL10n.flowLinkTheCabinetIdentityAboveToEnable;
        }
      } else if (platform == SyncPlatform.divingFish) {
        fishQq = AwmcQrSyncService.normalizeDivingFishQq(account?.id) ??
            await AwmcQrSyncService.resolveDivingFishQq();
        accountId ??= fishQq;
        if (fishQq == null) {
          reason = appL10n
              .flowNoP0AccountYetSignInThrough(appLocalizeLabel(platform.label));
        } else {
          final writeAuth = await _checkFishWrite(fishQq);
          if (writeAuth == false) {
            fishWriteMissing = true;
            reason = appL10n.flowDivingFishWriteConsentRequiredMessage;
          } else {
            await AwmcQuickSyncService.accountFor(
              platform,
              requireData: false,
              forAutoSync: true,
            );
            ready = await AwmcQuickIdentityStore.read() != null;
            reason = ready
                ? appL10n.flowSyncCredentialsReady
                : appL10n.flowLinkTheCabinetIdentityAboveToEnable;
          }
        }
      } else {
        final awmcQq = (account?.id != null &&
                AwmcQrSyncService.qqPattern.hasMatch(account!.id.trim()))
            ? account.id.trim()
            : await AwmcQrSyncService.resolveAwmcNetQq();
        accountId ??= awmcQq;
        if (awmcQq == null || !AwmcQrSyncService.qqPattern.hasMatch(awmcQq)) {
          reason = appL10n
              .flowNoP0AccountYetSignInThrough(appLocalizeLabel(platform.label));
        } else {
          await AwmcQuickSyncService.accountFor(
            platform,
            requireData: false,
            forAutoSync: true,
          );
          ready = await AwmcQuickIdentityStore.read() != null;
          reason = ready
              ? appL10n.flowSyncCredentialsReady
              : appL10n.flowLinkTheCabinetIdentityAboveToEnable;
        }
      }
    } on StateError catch (error) {
      reason = error.message;
    } catch (error) {
      // 部分机型安全存储读取会抛平台异常，记下类型便于从用户日志定位
      debugPrint(
          '[AutoSync] 读取 ${platform.name} 同步凭据失败: ${error.runtimeType}');
      reason = appL10n.flowCouldNotReadSyncCredentialsTryAgain;
    }
    try {
      registration = await _service.registration(platform);
      final task = await _service.status(platform);
      return _SourceState(
          task: task,
          registration: registration,
          ready: ready,
          reason: reason,
          accountId: accountId,
          missingKey: missingKey,
          hasPersonalKey: hasPersonalKey,
          fishWriteMissing: fishWriteMissing,
          fishQq: fishQq);
    } catch (error) {
      return _SourceState(
          registration: registration,
          ready: ready,
          reason: reason,
          accountId: accountId,
          missingKey: missingKey,
          hasPersonalKey: hasPersonalKey,
          fishWriteMissing: fishWriteMissing,
          fishQq: fishQq,
          error: error is AutoSyncException
              ? error.message
              : appL10n.flowCouldNotReadAutoSyncStatusTry);
    }
  }

  Future<void> _load({bool silent = false}) async {
    unawaited(_loadQueue());
    final request = ++_request;
    _refreshing = true;
    if (!silent) {
      _fishWriteCache.clear();
      setState(() => _loading = true);
    }
    final states = await Future.wait(SyncPlatform.values.map(_loadSource));
    bool identityMissing = _identityMissing;
    try {
      identityMissing = await AwmcQuickIdentityStore.read() == null;
    } catch (error) {
      // 安全存储读取失败时保持上一次的判断
      debugPrint('[AutoSync] 读取机台身份失败: ${error.runtimeType}');
    }
    if (!mounted || request != _request) return;
    setState(() {
      _identityMissing = identityMissing;
      _sources.addAll(Map.fromIterables(SyncPlatform.values, states));
      _loading = false;
      _refreshing = false;
    });
  }

  Future<void> _loadQueue() async {
    if (_queueRefreshing) return;
    _queueRefreshing = true;
    try {
      final queue = await _service.queueOverview();
      if (!mounted) return;
      setState(() {
        _queue = queue;
        final previous = queue.previousQueue;
        final previousAt = previous?.scheduledAt;
        final shownAt = _previousQueue?.scheduledAt;
        if (previousAt != null &&
            (shownAt == null || previousAt.isAfter(shownAt))) {
          _previousQueue = previous;
        }
        _queueLoading = false;
        _queueError = false;
        _queueRevision++;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _queueLoading = false;
        _queueError = true;
        _queueRevision++;
      });
    } finally {
      _queueRefreshing = false;
    }
  }

  Future<void> _keepalive(SyncPlatform platform) async {
    if (_loading || _saving != null) return;
    ++_request;
    setState(() => _saving = platform);
    try {
      await _service.keepalive(platform);
      if (!mounted) return;
      AppToast.show(context.l10n.autoSyncKeepaliveSuccess,
          tone: AppToastTone.success);
    } catch (error) {
      if (!mounted) return;
      AppToast.showError(error, stage: '配置自动同步', source: platform.name);
    } finally {
      if (mounted) {
        await _load(silent: true);
        if (mounted) setState(() => _saving = null);
      }
    }
  }

  Future<void> _setEnabled(SyncPlatform platform, bool enabled) async {
    if (_loading || _saving != null) return;
    ++_request;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = platform);
    try {
      if (enabled) {
        final account = await AwmcQuickSyncService.accountFor(
          platform,
          requireData: false,
          forAutoSync: true,
        );
        final userId = await AwmcQuickIdentityStore.read();
        if (userId == null) {
          throw AutoSyncException(appL10n.flowLinkCabinetIdentityAboveFirst);
        }
        await _service.enable(
            platform: platform,
            source: account.source.key,
            accountId: account.id,
            credential: account.credential,
            userId: userId);
      } else {
        await _service.disable(platform);
      }
      if (!mounted) return;
      AppToast.show(
          enabled
              ? context.l10n.flowP0AutoSyncEnabledScheduledDailyBetween(
                  appLocalizeLabel(platform.label))
              : context.l10n.flowP0AutoSyncDisabledHostedCredentialsDeleted(
                  appLocalizeLabel(platform.label)),
          tone: AppToastTone.success);
    } catch (error, stack) {
      if (error is! AutoSyncException) {
        debugPrint(
            '[AutoSync] 设置 ${platform.name} 自动同步失败: ${error.runtimeType}');
      }
      if (!mounted) return;
      if (error is AutoSyncException &&
          (error.code == 'quota_wait' ||
              error.code == 'rate_limited' ||
              error.code == 'quota_unavailable' || error.httpStatus == 429)) {
        await showErrorMessageDialog(
          context,
          title: context.l10n.flowAutoSyncTemporarilyLimited,
          error: error,
          stage: '配置自动同步',
          source: platform.name,
        );
        return;
      }
      AppToast.showError(
        error is AutoSyncException
            ? error
            : context.l10n.flowCouldNotConfigureAutoSyncCheckYour,
        stack: stack,
        title: context.l10n.featureAutoSync,
        stage: '配置自动同步',
        source: platform.name,
      );
    } finally {
      if (mounted) {
        await _load();
        if (mounted) setState(() => _saving = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundPageScaffold(
      title: context.l10n.featureAutoSync,
      actions: [
        IconButton(
            tooltip: context.l10n.flowRefreshStatus,
            onPressed: _loading || _saving != null ? null : _load,
            icon: const Icon(Icons.refresh))
      ],
      // 不用 ListView：滚出屏幕的个人 key 输入框不能被回收，否则没保存的内容会丢。
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            4,
            AppDesignTokens.gutter,
            28 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EntranceAnimation(index: 0, child: _overviewCard()),
            const SizedBox(height: AppDesignTokens.sectionGap),
            EntranceAnimation(index: 1, child: _credentialsGroup()),
            const SizedBox(height: AppDesignTokens.sectionGap),
            EntranceAnimation(index: 2, child: _sourcesGroup()),
            const SizedBox(height: AppDesignTokens.sectionGap),
            EntranceAnimation(index: 3, child: _queueAndRulesSection()),
          ],
        ),
      ),
    );
  }

  /// 顶部紧凑概览：一眼看到开了几个、排队窗口与三端状态圆点。
  Widget _overviewCard() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = _sources.values.where((s) => s.enabled).length;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              _loading && _sources.isEmpty ? '–' : '$enabled',
              style: AppTheme.number(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                height: 1,
                color: enabled > 0 ? scheme.primary : scheme.onSurface,
              ),
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                '/ ${SyncPlatform.values.length}',
                style: AppTheme.number(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _loading
                      ? context.l10n.flowLoading
                      : context.l10n.flowSourcesEnabled,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wb_sunny_outlined,
                    size: 14,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '08:00–24:00',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (_saving != null) ...[
          const SizedBox(height: 10),
          const SmoothLinearProgressIndicator(allowWavy: true),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 10,
                runSpacing: 6,
                children: [
                  for (final platform in SyncPlatform.values)
                    _sourceDotLabel(platform),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: scheme.onSurfaceVariant,
            ),
          ],
        ),
      ]),
    );
  }

  /// 概览里每个数据源的简洁圆点标识：开启绿、同步中主题色、等待上游橙、未开启灰。
  Widget _sourceDotLabel(SyncPlatform platform) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = _sources[platform] ?? const _SourceState();
    final task = state.task;
    final color = state.error != null
        ? scheme.error
        : !state.enabled
            ? scheme.outline
            : task?.status == 'running'
                ? (task!.waiting
                    ? AppColors.warningOrange(theme.brightness)
                    : scheme.primary)
                : AppColors.successForeground(theme.brightness);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          context.featureText(platform.label),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: state.enabled ? scheme.onSurface : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _platformIconTile(SyncPlatform platform, {Color? color}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final accent = color ?? scheme.primary;
    final bgAlpha = theme.brightness == Brightness.dark ? 0.16 : 0.11;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: bgAlpha),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: switch (platform) {
        SyncPlatform.divingFish => FishIcon(size: 17, color: accent),
        SyncPlatform.luoXue =>
          Icon(Icons.ac_unit_rounded, size: 17, color: accent),
        SyncPlatform.awmc =>
          Icon(Icons.cloud_outlined, size: 17, color: accent),
      },
    );
  }

  /// 分组 1：前置凭据与身份（机台身份 + 水鱼授权 + 落雪个人密钥）。
  Widget _credentialsGroup() {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final okColor = AppColors.successForeground(brightness);
    final warnColor = AppColors.warningOrange(brightness);
    final fishState = _sources[SyncPlatform.divingFish] ?? const _SourceState();
    final lxState = _sources[SyncPlatform.luoXue] ?? const _SourceState();
    final showBindForm = _identityMissing || _bindFormExpanded;
    final showLxForm = !_loading && (lxState.missingKey || _editingLxKey);

    return SettingsGroup(
      title: l10n.autoSyncCredentialsGroup,
      children: [
        // 1. 机台身份（未绑定时自动展开，绑定后默认收起，点击可切换或重新绑定）
        SettingsActionRow(
          icon: Icons.qr_code_2_rounded,
          iconColor: _identityMissing ? warnColor : okColor,
          title: l10n.accountBindingCabinet,
          subtitle: _identityMissing
              ? l10n.flowLinkTheCabinetIdentityAboveToEnable
              : l10n.autoSyncCabinetSharedHint,
          showChevron: false,
          onTap: () => setState(() => _bindFormExpanded = !_bindFormExpanded),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppBadge(
                text: _identityMissing
                    ? l10n.autoSyncCabinetPending
                    : l10n.autoSyncCabinetReady,
                background: (_identityMissing ? warnColor : okColor)
                    .withValues(alpha: 0.13),
                foreground: _identityMissing ? warnColor : okColor,
                numeric: false,
                fontSize: 11.5,
              ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: showBindForm ? 0.5 : 0.0,
                duration: AppDesignTokens.motion(
                  context,
                  const Duration(milliseconds: 220),
                ),
                curve: AppDesignTokens.emphasizedCurve,
                child: Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          footer: showBindForm
              ? _insetPanel(
                  _IdentityBindCard(
                    onBound: () async {
                      if (mounted) setState(() => _bindFormExpanded = false);
                      await _load(silent: true);
                    },
                  ),
                )
              : null,
        ),

        // 2. 水鱼写入授权
        SettingsActionRow(
          leading: _platformIconTile(
            SyncPlatform.divingFish,
            color: fishState.fishWriteMissing ? warnColor : scheme.primary,
          ),
          title: l10n.flowDivingFishAuthorization,
          subtitle: _loading
              ? l10n.flowLoadingSyncStatus
              : fishState.fishWriteMissing
                  ? l10n.flowDivingFishWriteConsentRequiredMessage
                  : (fishState.fishQq != null
                      ? l10n.autoSyncFishAuthReady
                      : l10n.flowNoP0AccountYetSignInThrough(
                          appLocalizeLabel(SyncPlatform.divingFish.label),
                        )),
          showChevron: false,
          trailing: fishState.fishQq == null
              ? null
              : SettingsInlinePillButton(
                  label: fishState.fishWriteMissing
                      ? l10n.flowGoAuthorizeDivingFishWrite
                      : l10n.flowRecheckAuthorizationStatus,
                  emphasized: fishState.fishWriteMissing,
                  loading: _openingFishAuth || _loading,
                  onTap: _saving != null || _openingFishAuth || _loading
                      ? null
                      : fishState.fishWriteMissing
                          ? () => _openFishOAuth(fishState.fishQq!)
                          : () {
                              _fishWriteCache.remove(fishState.fishQq);
                              _load();
                            },
                ),
        ),

        // 3. 落雪个人密钥
        SettingsActionRow(
          icon: Icons.key_rounded,
          iconColor: lxState.missingKey && !_loading
              ? warnColor
              : scheme.primary,
          title:
              '${context.featureText(SyncPlatform.luoXue.label)} · ${l10n.flowPersonalKey}',
          subtitle: _loading
              ? l10n.flowLoadingSyncStatus
              : lxState.hasPersonalKey
                  ? l10n.autoSyncLxKeySet
                  : l10n.autoSyncLxKeyMissing,
          showChevron: false,
          trailing: _loading
              ? null
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (lxState.hasPersonalKey && !_editingLxKey) ...[
                      IconButton(
                        tooltip: l10n.flowClearPersonalApiKey,
                        visualDensity: VisualDensity.compact,
                        onPressed: _saving != null || _clearingLxKey
                            ? null
                            : _clearLxPersonalKey,
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 19,
                          color: scheme.error,
                        ),
                      ),
                      const SizedBox(width: 2),
                    ],
                    SettingsInlinePillButton(
                      label: showLxForm
                          ? (_editingLxKey
                              ? l10n.featureCancel
                              : l10n.autoSyncEnterKey)
                          : l10n.settingsChangeAction,
                      emphasized: lxState.missingKey && !_editingLxKey,
                      onTap: _saving != null || _clearingLxKey
                          ? null
                          : _editingLxKey
                              ? () => setState(() => _editingLxKey = false)
                              : lxState.hasPersonalKey
                                  ? () => setState(() => _editingLxKey = true)
                                  : null,
                    ),
                  ],
                ),
          footer: showLxForm
              ? _insetPanel(
                  _PersonalKeyForm(
                    key: ValueKey(
                      '${SyncPlatform.luoXue.key}:${lxState.accountId}',
                    ),
                    platform: SyncPlatform.luoXue,
                    accountId: lxState.accountId ?? '',
                    onSaved: () async {
                      if (mounted) setState(() => _editingLxKey = false);
                      await _load(silent: true);
                    },
                  ),
                )
              : null,
        ),
      ],
    );
  }

  /// 分组 2：三端自动同步开关列表（一行摘要，点击行展开明细与保活操作）。
  Widget _sourcesGroup() {
    return SettingsGroup(
      title: context.l10n.flowSyncSources,
      children: [
        for (final platform in SyncPlatform.values) _sourceRow(platform),
      ],
    );
  }

  /// 队列看板与同步说明（均默认折叠，保持首屏清爽）。
  Widget _queueAndRulesSection() {
    final l10n = context.l10n;
    final queue = _queue;
    final queueSubtitle = queue?.maintenance == true
        ? (queue!.queueWarning ?? '舞萌 DX 2027 更新维护中，自动同步已暂停。')
        : _queueLoading
            ? l10n.flowLoadingStatistics
            : _queueError && queue == null
                ? l10n.flowStatisticsUnavailableRetryingAutomatically
                : '${l10n.flowQueuedUsers} ${queue?.waitingUsers ?? '–'} · '
                    '${l10n.flowPendingTasks} ${queue?.waitingTasks ?? '–'} · '
                    '${l10n.flowProcessing2} ${queue?.runningTasks ?? '–'}';

    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      height: 1.65,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsCollapsibleGroup(
          groupTitle: l10n.autoSyncQueueAndRulesGroup,
          icon: Icons.monitor_heart_outlined,
          iconColor: queue?.maintenance == true
              ? AppColors.warningOrange(theme.brightness)
              : null,
          title: l10n.flowQueueStatus,
          subtitle: queueSubtitle,
          initiallyExpanded: false,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: _queueOverviewContent(),
            ),
          ],
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        SettingsCollapsibleGroup(
          icon: Icons.info_outline_rounded,
          title: l10n.flowAboutSync,
          subtitle: l10n.autoSyncRulesSubtitle,
          initiallyExpanded: false,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.flowUsersAreProcessedInDailyBatchesNew, style: style),
                  const SizedBox(height: 8),
                  Text(
                    _roundTimeoutMinutes == null
                        ? l10n.flowEachUserBatchHasAProcessingLimit
                        : l10n.flowAfterReadingCabinetScoresEachUserHas(
                            (_roundTimeoutMinutes).toString(),
                          ),
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.flowLinkYourCabinetIdentityUsingAQR, style: style),
                  const SizedBox(height: 8),
                  Text(
                    '${l10n.flowChinaTimeUTC8OnceDailyQuick}\n${l10n.fullSyncApHint}',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.flowCredentialsAreEncryptedAndHostedWhileEnabled,
                      style: style),
                  if (_sources.values
                      .any((s) => s.task?.keepaliveExpiresAt != null)) ...[
                    const SizedBox(height: 8),
                    Text(l10n.autoSyncKeepalivePolicy, style: style),
                  ],
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// 卡片里的凹槽分区。
  Widget _insetPanel(Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        ),
        child: child,
      );

  /// 单个数据源统一行：图标 + 名称/尾号与摘要 + 开关，按需展开明细与保活续期。
  Widget _sourceRow(SyncPlatform platform) {
    final l10n = context.l10n;
    final state = _sources[platform] ?? const _SourceState();
    final task = state.task;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final registration = state.registration;
    final id = state.accountId ?? registration?.accountId;
    final accountLabel = id == null
        ? (state.ready
            ? l10n.flowSyncCredentialsReady
            : l10n.flowSyncSetupIncomplete)
        : l10n.flowAccountEndingInP0(
            (id.length <= 4 ? id : id.substring(id.length - 4)).toString(),
          );
    final disabled =
        _loading || _saving != null || (!state.enabled && !state.ready);

    final String shortState;
    if (_saving == platform) {
      shortState = l10n.flowSaving;
    } else if (_loading) {
      shortState = l10n.flowLoadingSyncStatus;
    } else if (state.error != null) {
      shortState = l10n.flowStatusNotConfirmedYet;
    } else if (task != null && task.enabled) {
      if (task.queue?.maintenance == true) {
        shortState = '维护暂停';
      } else if (task.status == 'running') {
        shortState = task.waiting
            ? AutoSyncDisplay.waitReason(task.timing?.waitReason)
            : l10n.flowSyncing2;
      } else if ((task.queue?.userPosition ?? task.queue?.position) != null) {
        shortState = l10n.flowP0QueueUserPositionP1(
          (task.queue!.upcoming ? l10n.flowNextRound : l10n.flowThisRound)
              .toString(),
          (task.queue?.userPosition ?? task.queue?.position).toString(),
        );
      } else {
        shortState = l10n.flowEnabledWaitingForSchedule;
      }
    } else if (task?.error == 'keepalive_expired') {
      shortState = l10n.autoSyncKeepaliveExpired;
    } else if (state.ready) {
      shortState = l10n.flowOffEnableAnytime;
    } else {
      shortState = state.reason;
    }

    final expiresAt = task?.keepaliveExpiresAt;
    final expiringSoon = expiresAt != null &&
        expiresAt.difference(DateTime.now()) < const Duration(days: 3);
    final expanded = _expandedSources.contains(platform);
    final hasDetail = task?.lastResult != null ||
        (state.enabled && state.error == null) ||
        expiresAt != null;
    final iconAccent = state.error != null
        ? scheme.error
        : state.enabled
            ? (task?.status == 'running' && task!.waiting
                ? AppColors.warningOrange(theme.brightness)
                : task?.status == 'running'
                    ? scheme.primary
                    : AppColors.successForeground(theme.brightness))
            : scheme.primary;

    final footerChildren = <Widget>[
      if (state.error != null) ...[
        _insetPanel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _statusLabel(Icons.cloud_off_outlined,
                  l10n.flowStatusNotConfirmedYet, scheme.error),
              const SizedBox(height: 4),
              Text(
                state.error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ] else if (task?.queue?.maintenance == true) ...[
        _insetPanel(
          Text(
            task!.queue!.queueWarning ?? '舞萌 DX 2027 更新维护中，自动同步已暂停。',
            style: theme.textTheme.bodySmall,
          ),
        ),
      ] else if (task != null && task.enabled && task.status == 'running') ...[
        _insetPanel(_runningStatus(task, platform)),
      ],
      if ((expanded || expiringSoon) &&
          (task?.lastResult != null || (state.enabled && state.error == null)))
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _previousResult(
            task?.lastResult,
            nextRunAt: task != null &&
                    task.status != 'running' &&
                    task.queue?.upcoming != false &&
                    task.nextRunAt != null &&
                    task.nextRunAt!.isAfter(DateTime.now())
                ? task.nextRunAt
                : null,
          ),
        ),
      if ((expanded || expiringSoon) && expiresAt != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${l10n.autoSyncKeepaliveDeadline} ${_beijingTime(expiresAt)}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: expiringSoon
                        ? AppColors.warningOrange(theme.brightness)
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SettingsInlinePillButton(
                label: l10n.autoSyncKeepaliveAction,
                emphasized: expiringSoon,
                onTap: _saving == null && !_loading
                    ? () => _keepalive(platform)
                    : null,
              ),
            ],
          ),
        ),
      if (_service.refreshError(platform) case final String error)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            ErrorRecovery.syncFailure(
              l10n.flowSyncSucceededButLocalRefreshWasIncomplete(
                ErrorRecovery.summary(error, l10n.helpReadError),
              ),
              l10n,
              submitted: true,
            ),
            style: theme.textTheme.bodySmall?.copyWith(color: scheme.error),
          ),
        ),
      if (task?.queue?.longQueue == true && task?.queue?.maintenance != true)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                size: 16,
                color: AppColors.warningOrange(theme.brightness),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  task!.queue!.queueWarning ?? l10n.flowTheQueueIsBusyYourRunMay,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.warningOrange(theme.brightness),
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
    ];

    final subtitleText = hasDetail && !expanded
        ? '$accountLabel · $shortState · ${l10n.autoSyncTapDetails}'
        : '$accountLabel · $shortState';

    return SettingsSwitchRow(
      icon: Icons.cloud_outlined,
      leading: _platformIconTile(platform, color: iconAccent),
      title: context.featureText(platform.label),
      subtitle: subtitleText,
      value: state.enabled,
      onChanged: disabled ? null : (value) => _setEnabled(platform, value),
      onRowTap: hasDetail
          ? () => setState(() {
                if (!_expandedSources.remove(platform)) {
                  _expandedSources.add(platform);
                }
              })
          : null,
      footer: footerChildren.isEmpty
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: footerChildren,
            ),
    );
  }

  /// 执行中/等待上游时的详细状态：阶段、等待原因、预计重试、已用时长与采集时间。
  Widget _runningStatus(AutoSyncTask task, SyncPlatform platform) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final waitingColor = AppColors.warningOrange(theme.brightness);
    final waiting = task.waiting;
    final accent = waiting ? waitingColor : scheme.primary;
    final progress = task.progress;
    final waitLine = AutoSyncDisplay.waitLine(task.timing);
    final meta = AutoSyncDisplay.runningMeta(task);
    final progressLine = AutoSyncDisplay.progressLine(task, platform.label);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
            child: _statusLabel(
                waiting ? Icons.hourglass_top_rounded : Icons.sync_rounded,
                waiting
                    ? AutoSyncDisplay.waitReason(task.timing?.waitReason)
                    : context.l10n.flowSyncing2,
                accent)),
        if (progress?.value != null)
          Text('${(progress!.value! * 100).round()}%',
              style: theme.textTheme.titleSmall?.copyWith(color: accent)),
      ]),
      const SizedBox(height: 10),
      SmoothLinearProgressIndicator(
          allowWavy: true, value: progress?.value, minHeight: 5),
      const SizedBox(height: 7),
      Text(
          waiting
              ? context.l10n.flowLastProgressP0((progressLine).toString())
              : progressLine,
          style: theme.textTheme.bodySmall
              ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5)),
      if (waitLine != null) ...[
        const SizedBox(height: 4),
        Text(
            context.l10n
                .flowP0NoExecutionSlotIsUsedWhile((waitLine).toString()),
            style: theme.textTheme.bodySmall
                ?.copyWith(color: waitingColor, height: 1.5)),
      ],
      if (meta != null) ...[
        const SizedBox(height: 4),
        Text(meta,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5)),
      ],
    ]);
  }

  Widget _statusLabel(IconData icon, String label, Color color) => Text.rich(
        TextSpan(children: [
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.only(right: 7),
              child: Icon(icon, size: 16, color: color),
            ),
          ),
          TextSpan(text: label),
        ]),
        style: Theme.of(context)
            .textTheme
            .bodySmall
            ?.copyWith(color: color, fontWeight: FontWeight.w500),
      );

  Widget _previousResult(AutoSyncRunResult? result, {DateTime? nextRunAt}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final failed = result?.status == 'failed';
    final succeeded = result?.status == 'success';
    final color = failed
        ? scheme.error
        : succeeded
            ? AppColors.successForeground(theme.brightness)
            : scheme.onSurfaceVariant;
    final title = result == null
        ? context.l10n.flowPreviousRoundNoRunYet
        : succeeded
            ? (result.submitted == 0 && result.unchanged > 0
                ? context.l10n.flowPreviousRoundUpToDateNoUpload
                : context.l10n.flowPreviousRoundCompleteSubmittedP0(
                    (result.submitted).toString()))
            : failed
                ? context.l10n.flowPreviousRoundIncompleteP0(
                    (result.submitted > 0
                            ? context.l10n
                                .flowSubmittedP0((result.submitted).toString())
                            : '')
                        .toString())
                : context.l10n
                    .flowPreviousRoundP0((_resultLabel(result)).toString());
    final stats = result == null ? null : AutoSyncDisplay.resultStats(result);
    final limitMinutes = AutoSyncDisplay.roundTimeoutMinutes(null, result);
    return _insetPanel(
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _statusLabel(
            failed
                ? Icons.error_outline_rounded
                : succeeded
                    ? Icons.check_circle_outline_rounded
                    : Icons.history_rounded,
            title,
            color),
        if (result != null) ...[
          const SizedBox(height: 4),
          Text(
              context.l10n.flowRunTimeP0(
                  (AutoSyncDisplay.resultTimeLine(result)).toString()),
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant)),
          if (result.collectedAt != null) ...[
            const SizedBox(height: 2),
            Text(
                context.l10n.flowCabinetDataCollectedP0(
                    (AutoSyncDisplay.dateTime(result.collectedAt)).toString()),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          if (stats != null) ...[
            const SizedBox(height: 4),
            Text(stats,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
          if (failed) ...[
            const SizedBox(height: 8),
            Text(_resultLabel(result),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant, height: 1.6)),
            if (result.error == 'run_timeout') ...[
              const SizedBox(height: 4),
              Text(
                  limitMinutes == null
                      ? context.l10n.flowTheRoundExceededItsTimeLimitAnd
                      : context.l10n.flowTheRoundExceededItsP0MinuteLimit(
                          (limitMinutes).toString()),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.6)),
            ],
          ],
          if (nextRunAt != null) ...[
            const SizedBox(height: 4),
            Text(
                '${failed ? context.l10n.flowNextAutomaticRetry : context.l10n.flowNextRun}：${AutoSyncDisplay.dateTime(nextRunAt)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
          ],
        ],
      ]),
    );
  }

  Widget _queueOverviewContent() {
    final tasks = _sources.values
        .map((s) => s.task)
        .whereType<AutoSyncTask>()
        .where((task) => task.enabled && task.queue != null)
        .toList();
    final queue = _queue;
    if (queue?.maintenance == true) {
      return Text(queue!.queueWarning ?? '舞萌 DX 2027 更新维护中，自动同步已暂停。');
    }
    final current = queue?.currentQueue;
    // 同一个已结算批次只替换一次。
    final previous = _previousQueue;
    // 有成功快照时保留已有数字；首次失败显示占位，不把读取失败当作零任务。
    final empty = queue == null ? null : 0;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    AutoSyncTask? waitingTask;
    for (final task in tasks) {
      if (task.waiting) {
        waitingTask = task;
        break;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
            Row(children: [
              Expanded(
                  child: Text(
                      context.l10n.flowP0Queue((queue?.upcoming == true
                              ? context.l10n.flowNextRound
                              : context.l10n.flowThisRound)
                          .toString()),
                      style: theme.textTheme.titleSmall)),
              _statusDot(
                  _queueError,
                  _queueLoading
                      ? context.l10n.flowLoadingStatistics
                      : _queueError
                          ? context.l10n.flowUpdateFailed
                          : context.l10n.flowUpdatesEvery3Seconds),
            ]),
            const SizedBox(height: 4),
            Text(
                '${queue?.scheduledAt == null ? context.l10n.flowChinaTimeUTC8 : _beijingTime(queue!.scheduledAt)}'
                '${_roundTimeoutMinutes == null ? '' : context.l10n.flowLimitP0MinutesPerRound((_roundTimeoutMinutes).toString())}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            Row(children: [
              _queueMetric(queue?.waitingUsers, context.l10n.flowQueuedUsers),
              _queueMetric(queue?.waitingTasks, context.l10n.flowPendingTasks),
              _queueMetric(queue?.runningTasks, context.l10n.flowProcessing2,
                  active: true),
            ]),
            if (waitingTask != null) ...[
              const SizedBox(height: 12),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.hourglass_top_rounded,
                    size: 16, color: AppColors.warningOrange(theme.brightness)),
                const SizedBox(width: 7),
                Expanded(
                    child: Text(
                        AutoSyncDisplay.waitLine(waitingTask.timing) ??
                            context.l10n.flowWaitingForUpstreamRecovery,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.warningOrange(theme.brightness),
                            height: 1.5))),
              ])
            ],
            if (current != null) ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 14),
              Text(context.l10n.autoSyncCurrentBatchResults,
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              _batchMetrics(current),
            ],
            ...[
              const SizedBox(height: 14),
              Divider(height: 1, color: scheme.outlineVariant),
              const SizedBox(height: 14),
              Text(context.l10n.flowPreviousRoundQueue,
                  style: theme.textTheme.titleSmall),
              const SizedBox(height: 10),
              _batchMetrics(previous, historical: true, empty: empty),
              const SizedBox(height: 7),
              Text(
                  previous == null
                      ? (_queueLoading
                          ? context.l10n.flowLoadingPreviousRoundStatistics
                          : _queueError && queue == null
                              ? context.l10n
                                  .flowStatisticsUnavailableRetryingAutomatically
                              : context.l10n.flowNoPreviousRound)
                      : context.l10n.flowSubmittedP0SkippedP1P2(
                          (previous.submitted).toString(),
                          (previous.skipped).toString(),
                          (_beijingTime(previous.scheduledAt)).toString()),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant)),
            ],
          ],
        );
  }

  Widget _statusDot(bool failed, String label) {
    final scheme = Theme.of(context).colorScheme;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
              color: failed ? scheme.error : scheme.primary,
              shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label,
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: scheme.onSurfaceVariant)),
    ]);
  }

  Widget _batchMetrics(AutoSyncBatchResults? batch,
      {bool historical = false, int? empty}) {
    final l10n = context.l10n;
    Widget metric(int? value, String label) => _queueMetric(value ?? empty, label,
        historical: historical, scheduledAt: batch?.scheduledAt);
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      metric(batch?.processedUsers, l10n.flowProcessedUsers),
      metric(batch?.completeSuccessUsers, l10n.autoSyncCompleteSuccess),
      metric(batch?.partialSuccessUsers, l10n.autoSyncPartialSuccess),
      metric(batch?.completeFailureUsers, l10n.autoSyncCompleteFailure),
    ]);
  }

  Widget _queueMetric(int? value, String label,
      {bool active = false, bool historical = false, DateTime? scheduledAt}) {
    return Expanded(
      child: AnimatedStatMetric(
        key: ValueKey((label, scheduledAt)),
        value: value,
        label: label,
        active: active,
        revision: historical ? 0 : _queueRevision,
        loading: _queueLoading,
      ),
    );
  }

  String _resultLabel(AutoSyncRunResult task) => switch (task.status) {
        'success' => context.l10n.flowSubmittedP0P1(
            (task.submitted).toString(),
            (task.skipped > 0
                    ? context.l10n.flowSkippedP0UnsupportedCharts(
                        (task.skipped).toString())
                    : '')
                .toString()),
        'running' => context.l10n.featureSyncing,
        'failed' =>
          '${AutoSyncService.errorMessage(task.error)}${task.submitted > 0 ? context.l10n.flowConfirmedP0Submitted((task.submitted).toString()) : ''}',
        _ => context.l10n.flowWaitingForScheduledRun,
      };

  /// 服务端当前整轮处理上限（分钟）；旧版本接口没有该字段时为 null，文案走通用说法。
  int? get _roundTimeoutMinutes {
    for (final state in _sources.values) {
      final minutes = AutoSyncDisplay.roundTimeoutMinutes(
          state.task?.timing, state.task?.lastResult);
      if (minutes != null) return minutes;
    }
    return null;
  }

  Future<void> _openFishOAuth(String qq) async {
    if (_openingFishAuth) return;
    setState(() => _openingFishAuth = true);
    try {
      final authorized = await showDivingFishAuthorizationDialog(
        context,
        autoCloseOnAuthorized: true,
      );
      if (!mounted) return;
      if (authorized) {
        _fishWriteCache.remove(qq);
        await _load();
      }
    } finally {
      if (mounted) setState(() => _openingFishAuth = false);
    }
  }

  Future<void> _clearLxPersonalKey() async {
    if (_clearingLxKey || _saving != null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(ctx.l10n.flowClearPersonalApiKey),
        content: Text(ctx.l10n.flowClearPersonalApiKeyConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(ctx.l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(ctx.l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _clearingLxKey = true);
    try {
      final msg = await AutoSyncService.instance
          .clearPersonalCredential(SyncPlatform.luoXue);
      if (!mounted) return;
      AppToast.show(msg, tone: AppToastTone.success);
      await _load();
    } catch (error) {
      if (!mounted) return;
      AppToast.show(
        error is AutoSyncException
            ? error.message
            : context.l10n.flowCouldNotDisableAutoSyncYourKey,
        tone: AppToastTone.error,
      );
    } finally {
      if (mounted) setState(() => _clearingLxKey = false);
    }
  }

  String _beijingTime(DateTime? value) {
    if (value == null) return context.l10n.flowWaitingToBeScheduled;
    final date = value.toUtc().add(const Duration(hours: 8));
    String two(int n) => n.toString().padLeft(2, '0');
    return '${date.year}-${two(date.month)}-${two(date.day)} ${two(date.hour)}:${two(date.minute)}';
  }
}

/// 绑定机台身份：只用二维码换 userId，二维码本身不保存。
class _IdentityBindCard extends StatefulWidget {
  final Future<void> Function() onBound;

  const _IdentityBindCard({required this.onBound});

  @override
  State<_IdentityBindCard> createState() => _IdentityBindCardState();
}

class _IdentityBindCardState extends State<_IdentityBindCard> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _bind() async {
    if (_saving) return;
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = context.l10n.flowEnterACabinetLoginQRCodeFirst);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final bindRes = await AwmcQuickSyncService.bindIdentityWithQrDetailed(value);
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      _controller.clear();
      AppToast.show(
        bindRes.changedAccount
            ? '已切换机台身份，旧机台账号的自动同步任务已停用，请按需重新开启'
            : context.l10n.flowCabinetIdentityLinked,
        tone: AppToastTone.success,
      );
      await widget.onBound();
    } on FormatException {
      if (mounted) setState(() => _error = context.l10n.helpBind);
    } catch (_) {
      if (mounted) {
        setState(() => _error = context.l10n.flowLinkFailedCheckTheQRHasNot);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.l10n.flowRequestAndOpenALoginQRCode2,
          style: TextStyle(
              fontSize: 12, height: 1.45, color: scheme.onSurfaceVariant),
        ),
        const SizedBox(height: 10),
        QrQuickFillButtons(controller: _controller, enabled: !_saving),
        const SizedBox(height: 10),
        TextField(
          controller: _controller,
          enabled: !_saving,
          autocorrect: false,
          enableSuggestions: false,
          style: const TextStyle(fontSize: 13),
          decoration: InputDecoration(
            labelText: context.l10n.flowCabinetLoginQRCode,
            hintText: 'SGWCMAID...',
            isDense: true,
            filled: true,
            fillColor: AppSurfaces.card(context),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            errorText: _error,
            errorMaxLines: 6,
          ).insetLabel(context),
          onSubmitted: (_) => _bind(),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _saving ? null : _bind,
          child: Text(_saving
              ? context.l10n.flowLinking2
              : context.l10n.flowLinkCabinetIdentity),
        ),
      ],
    );
  }
}

/// 控制器跟随输入区域自身的生命周期，轮询不会清空尚未保存的输入。
class _PersonalKeyForm extends StatefulWidget {
  final SyncPlatform platform;
  final String accountId;
  final Future<void> Function() onSaved;
  const _PersonalKeyForm(
      {super.key,
      required this.platform,
      required this.accountId,
      required this.onSaved});

  @override
  State<_PersonalKeyForm> createState() => _PersonalKeyFormState();
}

class _PersonalKeyFormState extends State<_PersonalKeyForm> {
  final _controller = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = context.l10n.flowEnterYourPersonalKeyFirst);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final source = AwmcQuickSyncService.sourceOf(widget.platform);
      final account = (await AccountStore.loadAll())[source.key];
      if (!mounted) return;
      if (widget.accountId.isNotEmpty && account?.id != widget.accountId) {
        throw AutoSyncException(
            context.l10n.flowAccountChangedRefreshThisPageAndEnter);
      }
      final message = await AutoSyncService.instance
          .savePersonalCredential(widget.platform, value);
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      _controller.clear();
      AppToast.show(message, tone: AppToastTone.success);
      await widget.onSaved();
    } catch (error) {
      if (mounted) {
        setState(() => _error = error is AutoSyncException
            ? error.message
            : context.l10n.flowCouldNotSaveYourPersonalKeyTry);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final url = switch (widget.platform) {
      SyncPlatform.divingFish => 'https://www.diving-fish.com/maimaidx/prober/',
      SyncPlatform.luoXue =>
        'https://maimai.lxns.net/user/profile?tab=thirdparty',
      SyncPlatform.awmc => 'https://net.wmc.pub/settings/',
    };
    final guide = switch (widget.platform) {
      SyncPlatform.divingFish => context.l10n.flow1SignInThroughMeSignIn,
      SyncPlatform.luoXue => context.l10n.flowAndScrollToTheBottomToGet,
      SyncPlatform.awmc => context.l10n.flowToGenerateOrRotateYourTokenAt,
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(
          context.l10n.flowEnterYourP0PersonalKeyToo(
              (widget.platform.label).toString()),
          style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 6),
      if (widget.platform == SyncPlatform.divingFish)
        Text(guide,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13))
      else
        GuideLinkText(
          before: context.l10n.flowVisit2,
          label: url,
          url: url,
          after: guide,
          style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: () => ExternalLaunchUtil.open(Uri.parse(url)),
          icon: const Icon(Icons.open_in_new, size: 16),
          label: Text(widget.platform == SyncPlatform.divingFish
              ? context.l10n.flowOpenDivingFish
              : context.l10n.flowOpenKeyPage),
        ),
      ),
      TextField(
        controller: _controller,
        enabled: !_saving,
        obscureText: true,
        autocorrect: false,
        enableSuggestions: false,
        style: const TextStyle(fontSize: 13),
        decoration: InputDecoration(
          labelText: context.l10n.flowPersonalKey,
          hintText: switch (widget.platform) {
            SyncPlatform.divingFish => context.l10n.flowPasteImportToken,
            SyncPlatform.luoXue => context.l10n.flowPasteYourLXNSPersonalAPIKey,
            SyncPlatform.awmc =>
              context.l10n.flowPasteYourAWMCNETScoreImportToken,
          },
          isDense: true,
          filled: true,
          fillColor: AppSurfaces.card(context),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          errorText: _error,
          errorMaxLines: 6,
        ).insetLabel(context),
        onSubmitted: (_) => _save(),
      ),
      const SizedBox(height: 8),
      FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving
              ? context.l10n.flowSaving
              : context.l10n.flowSavePersonalKey)),
    ]);
  }
}

/// 只有新快照中的数值变化才显示趋势；重复快照会停止箭头动画。
