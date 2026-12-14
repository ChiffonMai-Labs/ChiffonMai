import 'dart:async';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant/CacheKeyConstant.dart';
import '../manager/AWMC/AwmcForumOAuthManager.dart';
import '../manager/DivingFish/DivingFishOAuthManager.dart';
import '../service/AWMC/AwmcPlayerConnection.dart';
import '../service/Account/AccountCredentialVault.dart';
import '../service/Account/AccountStore.dart';
import '../service/Account/AccountSwitchService.dart';
import '../utils/AppError.dart';
import '../utils/AppTheme.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import '../utils/LargeCacheStore.dart';
import '../utils/SecureCredentialStore.dart';
import 'AccountAuthorizationDialog.dart';
import 'DivingFishAuthorizationDialog.dart';
import 'FishIcon.dart';
import 'MarqueeText.dart';
import '../widgets/AppDialogs.dart';
import '../widgets/AppToast.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';

class _SwitchAccountEntry {
  final RefreshDataSource source;
  final String id;
  final String nickname;
  final int best50TotalRA;
  final int best35TotalRA;
  final int best15TotalRA;
  final bool hasData;
  final bool hasCredential;
  final bool isCurrent;
  final bool isSourceActive;
  final int updatedAt;

  const _SwitchAccountEntry({
    required this.source,
    required this.id,
    required this.nickname,
    required this.best50TotalRA,
    required this.best35TotalRA,
    required this.best15TotalRA,
    required this.hasData,
    required this.hasCredential,
    required this.isCurrent,
    required this.isSourceActive,
    required this.updatedAt,
  });

  String get key => '${source.key}:$id';
  String get idLabel => id.isEmpty ? '' : '${source.idIsQQ ? 'QQ' : 'ID'} $id';
}

Future<Map<RefreshDataSource, List<_SwitchAccountEntry>>>
    _loadGroupedSwitchEntries() async {
  await AccountSwitchService.ensureMigrated();
  final prefs = await SharedPreferences.getInstance();
  final currentSource = CurrentDataSourceNotifier.instance.value;
  final currentSlotId = AccountStore.resolveActiveIdFor(prefs, currentSource);
  final allMetas = await AccountStore.loadAllAccounts();
  final vaultAll = await AccountCredentialVault.listAll();
  final grouped = <RefreshDataSource, Map<String, _SwitchAccountEntry>>{
    for (final s in RefreshDataSource.values) s: {},
  };

  final activeBySource = <RefreshDataSource, String>{
    for (final s in RefreshDataSource.values)
      s: await AccountStore.activeAccountIdOf(s),
  };

  for (final meta in allMetas) {
    final source = RefreshDataSource.tryFromKey(meta.source);
    final id = meta.id.trim();
    if (source == null || id.isEmpty) continue;
    final hasCache = await AccountStore.hasCache(source.key, accountId: id);
    final vaultEntry = await AccountCredentialVault.read(source, id);
    final hasCredential = vaultEntry?.hasAnyCredential ?? false;
    final isCurrent = source == currentSource &&
        (currentSlotId == id ||
            (currentSlotId.isEmpty && activeBySource[source] == id));
    grouped[source]![id] = _SwitchAccountEntry(
      source: source,
      id: id,
      nickname: meta.nickname.trim().isNotEmpty
          ? meta.nickname.trim()
          : (vaultEntry?.username.trim() ?? ''),
      best50TotalRA: meta.best50TotalRA,
      best35TotalRA: meta.best35TotalRA,
      best15TotalRA: meta.best15TotalRA,
      hasData: meta.hasData || hasCache,
      hasCredential: hasCredential,
      isCurrent: isCurrent,
      isSourceActive: activeBySource[source] == id,
      updatedAt: meta.updatedAt,
    );
  }

  for (final vaultEntry in vaultAll.values) {
    final source = RefreshDataSource.tryFromKey(vaultEntry.source);
    final id = vaultEntry.id.trim();
    if (source == null || id.isEmpty || !vaultEntry.hasAnyCredential) continue;
    if (grouped[source]!.containsKey(id)) continue;
    final hasCache = await AccountStore.hasCache(source.key, accountId: id);
    final isCurrent = source == currentSource &&
        (currentSlotId == id ||
            (currentSlotId.isEmpty && activeBySource[source] == id));
    grouped[source]![id] = _SwitchAccountEntry(
      source: source,
      id: id,
      nickname: vaultEntry.username.trim(),
      best50TotalRA: 0,
      best35TotalRA: 0,
      best15TotalRA: 0,
      hasData: hasCache,
      hasCredential: true,
      isCurrent: isCurrent,
      isSourceActive: activeBySource[source] == id,
      updatedAt: vaultEntry.updatedAt,
    );
  }

  final result = <RefreshDataSource, List<_SwitchAccountEntry>>{};
  for (final source in RefreshDataSource.values) {
    final list = grouped[source]!.values.toList()
      ..sort((a, b) {
        if (a.isCurrent != b.isCurrent) return a.isCurrent ? -1 : 1;
        if (a.isSourceActive != b.isSourceActive) {
          return a.isSourceActive ? -1 : 1;
        }
        return b.updatedAt.compareTo(a.updatedAt);
      });
    result[source] = list;
  }
  return result;
}

bool _accountSwitchOpen = false;

/// 弹出「切换账号」底部面板。
///
/// 按数据源分组展示多个账号（支持单数据源添加/切换/清理多账号）；点击即用**缓存**
/// 切换数据源与玩家信息，不联网。目标账号没有缓存时提示并回调 [onNeedRefresh] 引导去刷新。
Future<void> showAccountSwitchSheet(
  BuildContext context, {
  required Future<void> Function(RefreshDataSource source) onNeedRefresh,
}) async {
  if (_accountSwitchOpen) return;
  _accountSwitchOpen = true;
  try {
    final navigator = Navigator.of(context);
    final localizations = MaterialLocalizations.of(context);
    // 拖拽锁定会更换 Material 面板的包裹层，保留正在处理的表单状态。
    final sheetKey = GlobalKey<_AccountSwitchSheetState>();
    late final _AccountSwitchSheetRoute route;
    route = _AccountSwitchSheetRoute(
      capturedThemes:
          InheritedTheme.capture(from: context, to: navigator.context),
      barrierLabel: localizations.scrimLabel,
      barrierOnTapHint:
          localizations.scrimOnTapHint(localizations.bottomSheetLabel),
      modalBarrierColor: Theme.of(context).bottomSheetTheme.modalBarrierColor,
      isScrollControlled: true,
      constraints:
          BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .85),
      builder: (_) => _AccountSwitchSheet(
        key: sheetKey,
        onNeedRefresh: onNeedRefresh,
        onBusyChanged: route.setBusy,
      ),
    );
    await navigator.push(route);
  } finally {
    _accountSwitchOpen = false;
  }
}

/// 处理账号时锁定遮罩、拖拽和系统返回。
class _AccountSwitchSheetRoute extends ModalBottomSheetRoute<void> {
  _AccountSwitchSheetRoute({
    required super.builder,
    required super.isScrollControlled,
    super.capturedThemes,
    super.barrierLabel,
    super.barrierOnTapHint,
    super.modalBarrierColor,
    super.constraints,
  });

  bool _busy = false;

  @override
  bool get barrierDismissible => !_busy;

  @override
  bool get enableDrag => !_busy;

  @override
  bool get showDragHandle => false;

  @override
  RoutePopDisposition get popDisposition =>
      _busy ? RoutePopDisposition.doNotPop : super.popDisposition;

  void setBusy(bool busy) {
    if (_busy == busy) return;
    _busy = busy;
    // 必须同时通知内部和外部状态，否则 ModalBarrier 的点击关闭与拖拽手势不会刷新。
    changedInternalState();
    changedExternalState();
  }
}

/// 对话框模式下的切换保护路由：处理中锁定点击遮罩与系统返回。
class _AccountSwitchDialogRoute extends DialogRoute<void> {
  _AccountSwitchDialogRoute({
    required super.context,
    required super.builder,
    super.themes,
    super.barrierLabel,
  });

  bool _busy = false;

  @override
  bool get barrierDismissible => !_busy;

  @override
  RoutePopDisposition get popDisposition =>
      _busy ? RoutePopDisposition.doNotPop : super.popDisposition;

  void setBusy(bool busy) {
    if (_busy == busy) return;
    _busy = busy;
    changedInternalState();
    changedExternalState();
  }
}

/// 我的页使用对话框，账号操作仍与首页底部面板共用。
Future<void> showAccountSwitchDialog(
  BuildContext context, {
  required Future<void> Function(RefreshDataSource source) onNeedRefresh,
}) async {
  if (_accountSwitchOpen) return;
  _accountSwitchOpen = true;
  final navigator = Navigator.of(context, rootNavigator: true);
  final sheetKey = GlobalKey<_AccountSwitchSheetState>();
  final busyNotifier = ValueNotifier<bool>(false);
  late final _AccountSwitchDialogRoute route;
  route = _AccountSwitchDialogRoute(
    context: context,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    builder: (dialogCtx) => ValueListenableBuilder<bool>(
      valueListenable: busyNotifier,
      builder: (_, busy, __) => PopScope(
        canPop: !busy,
        child: AppAlertDialog(
          title: Text(dialogCtx.l10n.flowSwitchAccount),
          content: SizedBox(
            width: 520,
            child: _AccountSwitchSheet(
              key: sheetKey,
              onNeedRefresh: onNeedRefresh,
              dialog: true,
              onBusyChanged: (isBusy) {
                route.setBusy(isBusy);
                busyNotifier.value = isBusy;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.of(dialogCtx).pop(),
              child: Text(dialogCtx.l10n.featureCancel),
            ),
          ],
        ),
      ),
    ),
  );
  try {
    await navigator.push(route);
  } finally {
    _accountSwitchOpen = false;
    busyNotifier.dispose();
  }
}

class _AccountSwitchSheet extends StatefulWidget {
  final bool dialog;
  final Map<RefreshDataSource, List<_SwitchAccountEntry>>? initialEntries;
  final Future<void> Function(RefreshDataSource source) onNeedRefresh;
  final ValueChanged<bool>? onBusyChanged;

  const _AccountSwitchSheet({
    super.key,
    this.dialog = false,
    this.initialEntries,
    required this.onNeedRefresh,
    this.onBusyChanged,
  });

  @override
  State<_AccountSwitchSheet> createState() => _AccountSwitchSheetState();
}

class _AccountSwitchSheetState extends State<_AccountSwitchSheet> {
  late Map<RefreshDataSource, List<_SwitchAccountEntry>> _entries =
      widget.initialEntries ?? const {};
  late bool _loading = widget.initialEntries == null;
  bool _busy = false;

  /// 正在处理的账号 key（`<source>:<id>`）与动作类型
  String? _switchingKey;
  RefreshDataSource? _switchingSource;
  String? _clearingKey;

  @override
  void initState() {
    super.initState();
    if (_loading) {
      unawaited(_reloadEntries());
    }
  }

  Future<void> _reloadEntries() async {
    try {
      final loaded = await _loadGroupedSwitchEntries();
      if (!mounted) return;
      setState(() {
        _entries = loaded;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _extraClearCredentialsFor(RefreshDataSource source) async {
    final prefs = await SharedPreferences.getInstance();
    switch (source) {
      case RefreshDataSource.shuiyu:
        await DivingFishOAuthManager.clearAuthorizedSession(notifyServer: true);
        await SecureCredentialStore.delete(
            CacheKeyConstant.probeDivingFishToken);
        await SecureCredentialStore.delete(
            CacheKeyConstant.probeDivingFishImportToken);
        for (final key in [
          CacheKeyConstant.probeDivingFishBindQQ,
          CacheKeyConstant.shuiyuRankingsCacheTimestamp,
          CacheKeyConstant.totalRankingsCacheTimestamp,
        ]) {
          await prefs.remove(key);
        }
        await LargeCacheStore.remove(CacheKeyConstant.shuiyuRankingsCache);
        await LargeCacheStore.remove(CacheKeyConstant.totalRankingsCache);
        break;
      case RefreshDataSource.luoxue:
        await SecureCredentialStore.delete(CacheKeyConstant.luoxueAccessToken);
        await SecureCredentialStore.delete(CacheKeyConstant.luoxueRefreshToken);
        await SecureCredentialStore.delete(
            CacheKeyConstant.probeLxnsImportToken);
        await prefs.remove(CacheKeyConstant.luoxueUserId);
        break;
      case RefreshDataSource.awmc:
        await AwmcPlayerConnection.disconnect();
        await AwmcForumOAuthManager.clearAuthorizedSession();
        await SecureCredentialStore.delete(CacheKeyConstant.awmcToken);
        await SecureCredentialStore.delete(
            CacheKeyConstant.awmcNetImportToken);
        await prefs.remove(CacheKeyConstant.awmcUserId);
        await prefs.remove(CacheKeyConstant.awmcLookupQQ);
        await prefs.remove(CacheKeyConstant.awmcNetSyncQQ);
        break;
    }
  }

  /// 清理或移除单个账号（支持「仅清成绩缓存」与「移除账号及授权」）。
  Future<void> _onClearOrRemoveAccount(_SwitchAccountEntry entry) async {
    if (_busy) return;
    final displayTitle =
        entry.nickname.isNotEmpty ? '${entry.nickname}（${entry.idLabel}）' : entry.idLabel;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AppAlertDialog(
        title: Text('管理 ${entry.source.displayName} 账号'),
        content: Text(
          '目标账号：$displayTitle\n\n'
          '• 仅清缓存：删除该账号的本地成绩与 Best50 缓存，保留授权状态；\n'
          '• 移除账号：连同本机授权凭据一并删除，并停止该账号的自动同步任务（同数据源其他账号不受影响）。',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(context.l10n.featureCancel),
          ),
          if (entry.hasData && entry.hasCredential)
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop('cache'),
              child: const Text('仅清缓存'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop('remove'),
            child: Text(
              '移除账号',
              style: TextStyle(color: Theme.of(dialogCtx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (action == null || !mounted || _busy) return;
    final removeCredentials = action == 'remove';

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _clearingKey = entry.key;
    });
    widget.onBusyChanged?.call(true);
    try {
      await AccountSwitchService.clearSpecificAccount(
        entry.source,
        entry.id,
        removeCredentials: removeCredentials,
        extraClearCredentials: removeCredentials
            ? () => _extraClearCredentialsFor(entry.source)
            : null,
      );
      await _reloadEntries();
      if (!mounted) return;
      AppToast.show(
        removeCredentials
            ? '已移除账号 $displayTitle'
            : context.l10n.flowClearedP0AccountData(
                appLocalizeLabel(entry.source.displayName)),
        tone: AppToastTone.success,
      );
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(e, stack: stack, stage: '清除账号数据');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _clearingKey = null;
        });
        widget.onBusyChanged?.call(false);
      }
    }
  }

  Future<void> _onAddAccount(RefreshDataSource source) async {
    if (_busy) return;
    var added = false;
    switch (source) {
      case RefreshDataSource.shuiyu:
        added = await showDivingFishAuthorizationDialog(
          context,
          addingNewAccount: true,
        );
        break;
      case RefreshDataSource.luoxue:
        final res = await showAccountAuthorizationDialog(
          context,
          luoxue: true,
          addingNewAccount: true,
        );
        added = res.saved;
        break;
      case RefreshDataSource.awmc:
        final res = await showAccountAuthorizationDialog(
          context,
          luoxue: false,
          addingNewAccount: true,
        );
        added = res.saved;
        break;
    }
    if (!mounted) return;
    await _reloadEntries();
    if (!added || !mounted) return;
    final activeId = await AccountStore.activeAccountIdOf(source);
    final hasCache = activeId.isNotEmpty &&
        await AccountStore.hasCache(source.key, accountId: activeId);
    if (!hasCache && mounted && ModalRoute.of(context)?.isCurrent == true) {
      final refreshNow = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AppAlertDialog(
          title: Text('已添加 ${source.displayName} 账号'),
          content: const Text('该账号还没有本地成绩缓存，是否立即刷新并拉取该账号的成绩？'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(context.l10n.featureCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: Text(context.l10n.flowRefreshNow),
            ),
          ],
        ),
      );
      if (refreshNow == true &&
          mounted &&
          ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop();
        await widget.onNeedRefresh(source);
      }
    }
  }

  Future<void> _onTapEntry(_SwitchAccountEntry entry) async {
    if (_busy) return;
    if (entry.isCurrent) {
      if (mounted) Navigator.of(context).pop();
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _busy = true;
      _switchingKey = entry.key;
      _switchingSource = entry.source;
    });
    widget.onBusyChanged?.call(true);
    var outcome = SwitchOutcome.failed;
    try {
      outcome = await AccountSwitchService.switchToAccount(
        entry.source,
        entry.id,
      );
      if (outcome == SwitchOutcome.noCache) {
        await AccountSwitchService.selectAccountForSource(
          entry.source,
          entry.id,
        );
      }
    } catch (error) {
      debugPrint('切换账号失败：$error');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _switchingKey = null;
          _switchingSource = null;
        });
        widget.onBusyChanged?.call(false);
      }
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;

    switch (outcome) {
      case SwitchOutcome.switched:
        Navigator.of(context).pop();
        final label = entry.nickname.isNotEmpty
            ? '${entry.source.displayName} · ${entry.nickname}'
            : '${entry.source.displayName} · ${entry.idLabel}';
        AppToast.show('已切换到账号：$label', tone: AppToastTone.success);
        break;
      case SwitchOutcome.sameSource:
        Navigator.of(context).pop();
        break;
      case SwitchOutcome.failed:
        AppToast.showError(
          AppError(
            code: 'DATA-ACCOUNT-SWITCH',
            userMessage: context.l10n.flowAccountSwitchFailedAttemptedToRestoreThe,
            stage: '切换账号',
            source: entry.source.key,
          ),
          stage: '切换账号',
        );
        break;
      case SwitchOutcome.busy:
        AppToast.show(context.l10n.flowSwitchingPleaseWait,
            tone: AppToastTone.warning);
        break;
      case SwitchOutcome.noCache:
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogCtx) => AppAlertDialog(
            title: Text(context.l10n.flowNoCachedDataForThisAccount),
            content: Text(
              '已为你选中 ${entry.source.displayName} 账号（${entry.idLabel}），但该账号暂无本地成绩缓存，是否立即刷新？',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(false),
                child: Text(context.l10n.featureCancel),
              ),
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(true),
                child: Text(context.l10n.flowRefreshNow),
              ),
            ],
          ),
        );
        if (confirmed == true) {
          if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
          Navigator.of(context).pop();
          await widget.onNeedRefresh(entry.source);
        } else {
          await _reloadEntries();
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_busy,
      child: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: widget.dialog
                ? EdgeInsets.zero
                : const EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!widget.dialog) ...[
                  // 拖拽手柄始终占满 48dp，避免切换期间路由移除原生手柄引发面板高度塌陷。
                  SizedBox(
                    height: kMinInteractiveDimension,
                    child: Center(
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: _busy ? 0.0 : 1.0,
                        child: Container(
                          width: 32,
                          height: 4,
                          decoration: BoxDecoration(
                            color:
                                scheme.onSurfaceVariant.withValues(alpha: 0.4),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(context.l10n.flowSwitchAccount,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface)),
                ],
                const SizedBox(height: 4),
                // 切换中：固定最小高度避免状态文案 1~2 行切换引起高度跳动
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 34),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: (_switchingSource != null || _clearingKey != null)
                        ? Row(children: [
                            ExpressiveLoadingIndicator(
                                size: 14, color: scheme.primary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Semantics(
                                liveRegion: true,
                                child: Text(
                                  _clearingKey != null
                                      ? context.l10n.accountSwitchSheetBusy
                                      : (widget.dialog
                                          ? context.l10n.flowSwitchingToP0(
                                              appLocalizeLabel(
                                                  _switchingSource!
                                                      .displayName))
                                          : context.l10n.accountSwitchSheetBusy),
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.primary),
                                ),
                              ),
                            ),
                          ])
                        : Text(context.l10n.flowTapAnAccountToSwitchSourceAnd,
                            style: TextStyle(
                                fontSize: 12, color: scheme.onSurfaceVariant)),
                  ),
                ),
                const SizedBox(height: 10),
                if (_loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ExpressiveLoadingIndicator.contained(size: 40),
                          const SizedBox(height: 12),
                          Text(
                            context.l10n.flowReadingAccountState,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  for (final source in RefreshDataSource.values) ...[
                    _buildSourceSection(source),
                    const SizedBox(height: 12),
                  ],
                  Text(context.l10n.flowRefreshToUpdateTheActiveAccountDiving,
                      style: TextStyle(
                          fontSize: 11, color: scheme.onSurfaceVariant)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSourceSection(RefreshDataSource source) {
    final scheme = Theme.of(context).colorScheme;
    final list = _entries[source] ?? const <_SwitchAccountEntry>[];
    final hasCurrent = list.any((e) => e.isCurrent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _sourceIcon(
              source,
              hasCurrent ? scheme.primary : scheme.onSurfaceVariant,
              size: 18,
            ),
            const SizedBox(width: 6),
            Text(
              source.displayName,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: hasCurrent ? scheme.primary : scheme.onSurface,
              ),
            ),
            if (list.isNotEmpty) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${list.length}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            const Spacer(),
            TextButton.icon(
              onPressed: _busy ? null : () => _onAddAccount(source),
              icon: const Icon(Icons.person_add_alt_1_outlined, size: 15),
              label: const Text('添加账号', style: TextStyle(fontSize: 12)),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (list.isEmpty)
          InkWell(
            borderRadius: BorderRadius.circular(12),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: _busy ? null : () => _onAddAccount(source),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(Icons.add_circle_outline,
                      size: 18, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '暂无已添加的 ${source.displayName} 账号，点击授权添加',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          for (var i = 0; i < list.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            _buildAccountTile(list[i]),
          ],
      ],
    );
  }

  /// 各数据源的图标：水鱼用自绘的 FishIcon，落雪雪花，AWMC NET 用云（它是 web 查分站）。
  Widget _sourceIcon(RefreshDataSource source, Color color,
      {double size = 24}) {
    switch (source) {
      case RefreshDataSource.shuiyu:
        return FishIcon(size: size, color: color);
      case RefreshDataSource.luoxue:
        return Icon(Icons.ac_unit_outlined, size: size, color: color);
      case RefreshDataSource.awmc:
        return Icon(Icons.cloud_outlined, size: size, color: color);
    }
  }

  Widget _buildAccountTile(_SwitchAccountEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isCurrent = entry.isCurrent;
    final hasData = entry.hasData;
    final nickname = entry.nickname.isNotEmpty
        ? entry.nickname
        : context.l10n.flowP0Account(appLocalizeLabel(entry.source.displayName));
    final idLine =
        entry.idLineOrFallback(context.l10n.flowNotLinked);
    final totalRa = entry.best50TotalRA;
    final b35Ra = entry.best35TotalRA;
    final b15Ra = entry.best15TotalRA;
    final isSwitching = _switchingKey == entry.key;
    final isClearing = _clearingKey == entry.key;

    final tile = InkWell(
      borderRadius: BorderRadius.circular(12),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      onTap: _busy ? null : () => _onTapEntry(entry),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: widget.dialog ? 12 : 14,
          vertical: widget.dialog ? 10 : 11,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCurrent
                ? scheme.primary.withValues(alpha: 0.45)
                : scheme.outlineVariant,
          ),
          color: isCurrent
              ? scheme.primary.withValues(alpha: 0.06)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [
                    if (isCurrent) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(context.l10n.flowCurrent,
                            style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: scheme.primary)),
                      ),
                      const SizedBox(width: 6),
                    ] else if (entry.isSourceActive) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text('源内默认',
                            style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurfaceVariant)),
                      ),
                      const SizedBox(width: 6),
                    ],
                    Expanded(
                        child: MarqueeText(
                            text: nickname,
                            style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface))),
                  ]),
                  const SizedBox(height: 2),
                  Text(idLine,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 3),
                  if (hasData)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'RA $totalRa',
                              maxLines: 1,
                              softWrap: false,
                              style: AppTheme.number(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Text(
                                '·',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.outline,
                                ),
                              ),
                            ),
                            Text(
                              'B35 $b35Ra',
                              maxLines: 1,
                              softWrap: false,
                              style: AppTheme.number(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              child: Text(
                                '·',
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.outline,
                                ),
                              ),
                            ),
                            Text(
                              'B15 $b15Ra',
                              maxLines: 1,
                              softWrap: false,
                              style: AppTheme.number(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Text(
                      entry.hasCredential ? '已授权 · 待刷新成绩' : '暂无成绩缓存',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: entry.hasCredential
                            ? AppColors.successForeground(brightness)
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(width: widget.dialog ? 6 : 8),
            if (isSwitching || isClearing)
              ExpressiveLoadingIndicator(size: 18, color: scheme.primary)
            else ...[
              if (!isCurrent && !hasData)
                Text(context.l10n.flowNoCache,
                    style:
                        TextStyle(fontSize: 11, color: scheme.onSurfaceVariant))
              else if (!isCurrent)
                Icon(Icons.chevron_right, color: scheme.onSurfaceVariant),
              IconButton(
                onPressed: _busy ? null : () => _onClearOrRemoveAccount(entry),
                tooltip: '清理或移除该账号',
                visualDensity: VisualDensity.compact,
                iconSize: 18,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    // 切换/清除中把其他行压暗，突出正在处理的那一行
    if (_busy && !isSwitching && !isClearing) {
      return Opacity(opacity: 0.45, child: tile);
    }
    return tile;
  }
}

extension on _SwitchAccountEntry {
  String idLineOrFallback(String fallback) =>
      idLabel.isNotEmpty ? idLabel : fallback;
}
