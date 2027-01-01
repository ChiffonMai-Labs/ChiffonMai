import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../service/Account/AccountCredentialVault.dart';
import '../service/Account/AccountStore.dart';
import '../service/Attendance/NextPlayQueueStore.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import 'AppDialogs.dart';
import 'AppToast.dart';
import 'ExpressiveLoadingIndicator.dart';
import 'MarqueeText.dart';

/// 弹出「队列归属与账号隔离」底部面板。
Future<void> showNextPlayScopeSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppSurfaces.card(context),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppDesignTokens.radiusLarge),
      ),
    ),
    builder: (_) => const NextPlayScopeSheet(),
  );
}

class NextPlayScopeSheet extends StatefulWidget {
  const NextPlayScopeSheet({super.key});

  @override
  State<NextPlayScopeSheet> createState() => _NextPlayScopeSheetState();
}

class _NextPlayScopeSheetState extends State<NextPlayScopeSheet> {
  final _store = NextPlayQueueStore.instance;

  bool _loading = true;
  bool _mutating = false;
  String _currentAccountKey = '';
  NextPlayQueueMode _currentMode = NextPlayQueueMode.shared;
  String _currentBucketId = NextPlayQueueStore.sharedBucketId;
  int _sharedEntryCount = 0;
  int _currentEntryCount = 0;
  List<String> _sharedMemberKeys = const [];
  List<NextPlayBucketSummary> _nonSharedBuckets = const [];
  Map<String, String> _labelsByKey = const {};

  @override
  void initState() {
    super.initState();
    unawaited(_loadData());
  }

  Future<void> _loadData() async {
    try {
      await _store.ensureLoaded();
      final currentKey = await AccountStore.accountKey();
      final accounts = await AccountStore.loadAllAccounts();
      final vaultAll = await AccountCredentialVault.listAll();
      final sharedCount =
          await _store.entryCountForBucket(NextPlayQueueStore.sharedBucketId);
      final nonShared = await _store.listNonSharedBuckets();
      final currentBucket = _store.bucketIdForAccount(currentKey);
      final currentCount = await _store.entryCountForBucket(currentBucket);

      final labels = <String, String>{};
      final nonSharedMembers = <String>{};
      for (final bucket in nonShared) {
        nonSharedMembers.addAll(bucket.memberAccountKeys);
      }
      final sharedMembers = <String>{};

      void registerAccount({
        required String sourceKey,
        required String id,
        required String nickname,
      }) {
        final trimmedId = id.trim();
        if (sourceKey.isEmpty || trimmedId.isEmpty) return;
        final key = AccountStore.encodeAccountKey(sourceKey, trimmedId);
        final source = RefreshDataSource.tryFromKey(sourceKey);
        final sourceName = source?.displayName ?? sourceKey;
        final name = nickname.trim().isNotEmpty ? nickname.trim() : trimmedId;
        labels.putIfAbsent(key, () => '$sourceName · $name');
        if (!nonSharedMembers.contains(key)) {
          sharedMembers.add(key);
        }
      }

      for (final meta in accounts) {
        registerAccount(
          sourceKey: meta.source,
          id: meta.id,
          nickname: meta.nickname,
        );
      }
      for (final entry in vaultAll.values) {
        if (!entry.hasAnyCredential) continue;
        registerAccount(
          sourceKey: entry.source,
          id: entry.id,
          nickname: entry.username,
        );
      }
      if (NextPlayQueueStore.isNamedAccountKey(currentKey) &&
          !nonSharedMembers.contains(currentKey)) {
        sharedMembers.add(currentKey);
      }

      if (!mounted) return;
      setState(() {
        _currentAccountKey = currentKey;
        _currentBucketId = currentBucket;
        _currentMode = _store.modeForAccount(currentKey);
        _sharedEntryCount = sharedCount;
        _currentEntryCount = currentCount;
        _sharedMemberKeys = sharedMembers.toList()..sort();
        _nonSharedBuckets = nonShared;
        _labelsByKey = labels;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppToast.showError(context.l10n.nextPlayScopeSwitchFailed);
    }
  }

  String _displayAccount(String accountKey) {
    final mapped = _labelsByKey[accountKey];
    if (mapped != null && mapped.isNotEmpty) return mapped;
    final sep = accountKey.indexOf('__');
    if (sep <= 0) return accountKey;
    final sourceKey = accountKey.substring(0, sep);
    final sourceName =
        RefreshDataSource.tryFromKey(sourceKey)?.displayName ?? sourceKey;
    final encodedId = accountKey.substring(sep + 2);
    try {
      final padLen = (4 - encodedId.length % 4) % 4;
      final normalized = '$encodedId${'=' * padLen}';
      final id = utf8.decode(base64Url.decode(normalized));
      if (id.isNotEmpty) return '$sourceName · $id';
    } catch (_) {}
    return sourceName;
  }

  Future<bool?> _askIsolateCopyOrBlank() {
    final l10n = context.l10n;
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AppAlertDialog(
        title: Text(l10n.nextPlayScopeIsolateDialogTitle),
        content: Text(
          l10n.nextPlayScopeIsolateDialogBody(_currentEntryCount.toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.featureCancel),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.nextPlayScopeIsolateBlank),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.nextPlayScopeIsolateCopy),
          ),
        ],
      ),
    );
  }

  Future<NextPlayBucketLeaveAction?> _askLeaveAction() {
    final l10n = context.l10n;
    return showDialog<NextPlayBucketLeaveAction>(
      context: context,
      builder: (dialogContext) => AppAlertDialog(
        title: Text(l10n.nextPlayScopeLeaveDialogTitle),
        content: Text(
          l10n.nextPlayScopeLeaveDialogBody(_currentEntryCount.toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.featureCancel),
          ),
          OutlinedButton(
            onPressed: () => Navigator.of(dialogContext)
                .pop(NextPlayBucketLeaveAction.discardOld),
            child: Text(l10n.nextPlayScopeLeaveDiscard),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext)
                .pop(NextPlayBucketLeaveAction.mergeIntoTarget),
            child: Text(l10n.nextPlayScopeLeaveMerge),
          ),
        ],
      ),
    );
  }

  Future<NextPlayBucketLeaveAction?> _resolveLeaveActionIfNeeded() async {
    if (_currentMode == NextPlayQueueMode.isolated && _currentEntryCount > 0) {
      return _askLeaveAction();
    }
    return NextPlayBucketLeaveAction.discardOld;
  }

  Future<void> _selectShared() async {
    if (_mutating ||
        !NextPlayQueueStore.isNamedAccountKey(_currentAccountKey) ||
        _currentMode == NextPlayQueueMode.shared) {
      return;
    }
    final leaveAction = await _resolveLeaveActionIfNeeded();
    if (!mounted || leaveAction == null) return;
    setState(() => _mutating = true);
    try {
      await _store.switchAccountToShared(
        accountKey: _currentAccountKey,
        leaveAction: leaveAction,
      );
      if (!mounted) return;
      AppToast.show(
        context.l10n.nextPlayScopeSwitchedShared,
        tone: AppToastTone.success,
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _mutating = false);
      AppToast.showError(context.l10n.nextPlayScopeSwitchFailed);
    }
  }

  Future<void> _selectIsolated() async {
    if (_mutating ||
        !NextPlayQueueStore.isNamedAccountKey(_currentAccountKey) ||
        _currentMode == NextPlayQueueMode.isolated) {
      return;
    }
    bool copy = false;
    if (_currentEntryCount > 0) {
      final choice = await _askIsolateCopyOrBlank();
      if (!mounted || choice == null) return;
      copy = choice;
    }
    setState(() => _mutating = true);
    try {
      await _store.isolateAccount(
        accountKey: _currentAccountKey,
        copyCurrentEntries: copy,
      );
      if (!mounted) return;
      AppToast.show(
        context.l10n.nextPlayScopeSwitchedIsolated,
        tone: AppToastTone.success,
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _mutating = false);
      AppToast.showError(context.l10n.nextPlayScopeSwitchFailed);
    }
  }

  Future<void> _selectBucket(NextPlayBucketSummary bucket) async {
    if (_mutating ||
        !NextPlayQueueStore.isNamedAccountKey(_currentAccountKey) ||
        bucket.bucketId == _currentBucketId) {
      return;
    }
    final leaveAction = await _resolveLeaveActionIfNeeded();
    if (!mounted || leaveAction == null) return;
    setState(() => _mutating = true);
    try {
      await _store.linkAccountToBucket(
        bucket.bucketId,
        accountKey: _currentAccountKey,
        leaveAction: leaveAction,
      );
      if (!mounted) return;
      AppToast.show(
        context.l10n.nextPlayScopeSwitchedLinked,
        tone: AppToastTone.success,
      );
      Navigator.of(context).pop();
    } catch (_) {
      if (!mounted) return;
      setState(() => _mutating = false);
      AppToast.showError(context.l10n.nextPlayScopeSwitchFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final isNamed = NextPlayQueueStore.isNamedAccountKey(_currentAccountKey);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.nextPlayScopeSheetTitle,
                    style: AppTheme.font(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                IconButton(
                  onPressed:
                      _mutating ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: ExpressiveLoadingIndicator(),
            )
          else
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isNamed) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusSmall,
                          ),
                        ),
                        child: MarqueeText(
                          text: l10n.nextPlayScopeCurrentAccount(
                            _displayAccount(_currentAccountKey),
                          ),
                          style: AppTheme.font(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ] else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.secondaryContainer
                              .withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusSmall,
                          ),
                          border: Border.all(
                            color: scheme.outlineVariant.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              size: 18,
                              color: scheme.onSecondaryContainer,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                l10n.nextPlayScopeNoNamedAccount,
                                style: AppTheme.font(
                                  fontSize: 12.5,
                                  height: 1.45,
                                  color: scheme.onSecondaryContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    _OptionCard(
                      icon: Icons.group_outlined,
                      title: l10n.nextPlayScopeSharedTitle,
                      subtitle: _sharedMemberKeys.isEmpty
                          ? l10n.nextPlayScopeSharedSubtitleEmpty(
                              _sharedEntryCount.toString(),
                            )
                          : l10n.nextPlayScopeSharedSubtitleMembers(
                              _sharedEntryCount.toString(),
                              _sharedMemberKeys.map(_displayAccount).join(' / '),
                            ),
                      selected: _currentMode == NextPlayQueueMode.shared,
                      enabled: isNamed && !_mutating,
                      onTap: _selectShared,
                    ),
                    const SizedBox(height: 10),
                    _OptionCard(
                      icon: Icons.person_outline_rounded,
                      title: l10n.nextPlayScopeIsolatedTitle,
                      subtitle: _currentMode == NextPlayQueueMode.isolated
                          ? l10n.nextPlayScopeIsolatedActiveSubtitle(
                              _currentEntryCount.toString(),
                            )
                          : l10n.nextPlayScopeIsolatedSubtitle,
                      selected: _currentMode == NextPlayQueueMode.isolated,
                      enabled: isNamed && !_mutating,
                      onTap: _selectIsolated,
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.only(left: 4, bottom: 8),
                      child: Text(
                        l10n.nextPlayScopeLinkedSectionTitle,
                        style: AppTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    if (_nonSharedBuckets.isNotEmpty) ...[
                      for (final bucket in _nonSharedBuckets)
                        if (!(bucket.bucketId == _currentBucketId &&
                            _currentMode == NextPlayQueueMode.isolated))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _OptionCard(
                              icon: Icons.link_rounded,
                              title: bucket.memberAccountKeys
                                  .map(_displayAccount)
                                  .join(' + '),
                              subtitle: bucket.bucketId == _currentBucketId
                                  ? l10n.nextPlayScopeLinkedBucketCurrent(
                                      bucket.entryCount.toString(),
                                    )
                                  : l10n.nextPlayScopeLinkedBucketSubtitle(
                                      bucket.entryCount.toString(),
                                    ),
                              selected: bucket.bucketId == _currentBucketId,
                              enabled: isNamed && !_mutating,
                              onTap: () => _selectBucket(bucket),
                            ),
                          ),
                    ],
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius: BorderRadius.circular(
                          AppDesignTokens.radiusSmall,
                        ),
                      ),
                      child: Text(
                        l10n.nextPlayScopeLinkedHint,
                        style: AppTheme.font(
                          fontSize: 12,
                          height: 1.45,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _OptionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _OptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Opacity(
      opacity: enabled || selected ? 1.0 : 0.55,
      child: Material(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.35)
            : AppSurfaces.inset(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          side: BorderSide(
            color: selected
                ? scheme.primary.withValues(alpha: 0.85)
                : scheme.outlineVariant.withValues(alpha: 0.55),
            width: selected ? 1.4 : 1.0,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: selected
                        ? scheme.primary.withValues(alpha: 0.14)
                        : scheme.surfaceContainerHighest
                            .withValues(alpha: 0.75),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: Icon(
                    icon,
                    size: 19,
                    color:
                        selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.font(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        style: AppTheme.font(
                          fontSize: 12,
                          height: 1.35,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: selected
                      ? scheme.primary
                      : scheme.onSurfaceVariant.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
