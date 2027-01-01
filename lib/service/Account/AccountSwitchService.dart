import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constant/CacheKeyConstant.dart';
import '../../manager/DivingFish/DivingFishOAuthManager.dart';
import '../../manager/LuoXue/LuoXueOAuthManager.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/LoginStateNotifier.dart';
import '../../utils/SecureCredentialStore.dart';
import '../../utils/UserProfileNotifier.dart';
import 'AccountAuthorizationStore.dart';
import 'AccountCredentialVault.dart';
import 'AccountStore.dart';
import '../Sync/AutoSyncService.dart';
import '../Community/CommunityAvatarStore.dart';
import '../AWMC/AwmcPlayCountStore.dart';
import '../Attendance/NextPlayQueueStore.dart';
import '../History/ChartHistoryStore.dart';
import '../Collection/CollectionProgressService.dart';
import '../Score/PaiziProgressService.dart';
import '../Score/PersonalizedScoreService.dart';
import '../Community/IssueUnreadService.dart';
import '../Community/PlayerExperienceService.dart';
import '../../utils/AppTaskActivity.dart';
import '../../utils/AppError.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/LargeCacheStore.dart';

enum SwitchOutcome { switched, noCache, sameSource, busy, failed }

class AccountUpdateBusy implements Exception {
  const AccountUpdateBusy();

  @override
  String toString() => appL10n.svcAccountDataIsUpdatingTryAgainWhen;
}

/// 活动槽的唯一协调入口。切换、刷新、清理共享一个锁；刷新锁覆盖整个请求周期。
/// 每次破坏性写入前先保存原账号，失败/进程中断时从存档恢复。
class AccountSwitchService {
  AccountSwitchService._();

  static bool _busyValue = false;
  static VoidCallback? _finishAppTask;
  static bool get _busy => _busyValue;
  static set _busy(bool value) {
    if (_busyValue == value) return;
    _busyValue = value;
    if (value) {
      _finishAppTask = AppTaskActivity.begin();
    } else {
      _finishAppTask?.call();
      _finishAppTask = null;
    }
  }

  static int revision = 0;
  static final Object _refreshScope = Object();
  static final Object _refreshGuard = Object();
  static final Object _expectedRefreshIdentity = Object();
  static Future<void>? _initializing;
  static bool get isBusy => _busy;

  static void requireIdle() {
    if (_busy) throw const AccountUpdateBusy();
  }

  /// 同步等待期间允许切换账号；自动刷新在真正获取活动槽锁时再核对快照。
  static Future<T> guardedRefresh<T>(
          bool Function() isCurrent, Future<T> Function() body,
          {String? accountId}) =>
      runZoned(body, zoneValues: {
        _refreshGuard: isCurrent,
        _expectedRefreshIdentity: accountId,
      });

  static void _invalidateRecords() {
    PersonalizedScoreService().clearRecordsCache();
    PaiziProgressService().clearRecordsCache();
    CollectionProgressService().clearRecordsCache();
  }

  static Future<void> _syncCredentialNotifiers(RefreshDataSource source) async {
    await LoginStateNotifier.load();
    await DivingFishOAuthManager().syncStateFromStorage();
    await LuoXueOAuthManager().syncStateFromStorage();
    await AccountAuthorizationStore.awmcQQ();
  }

  static Future<void> _publish(RefreshDataSource source) async {
    revision++;
    _invalidateRecords();
    await CurrentDataSourceNotifier.instance.set(source);
    await _syncCredentialNotifiers(source);
    await CommunityAvatarStore.instance.activate();
    await NextPlayQueueStore.instance.activateForCurrentAccount();
    await UserProfileNotifier.load();
    unawaited(IssueUnreadService.instance.onAccountChanged());
  }

  static Future<void> _activate(
    RefreshDataSource source, {
    String? accountId,
    bool activateCredentials = true,
  }) async {
    var targetId = accountId?.trim() ?? '';
    if (targetId.isEmpty) {
      targetId = await AccountStore.activeAccountIdOf(source);
    }
    if (activateCredentials && targetId.isNotEmpty) {
      await AccountCredentialVault.activateIntoActiveSlot(
        source,
        targetId,
        clearIfMissing: true,
      );
      await AccountStore.setActiveAccountIdOf(source, targetId);
    } else if (targetId.isNotEmpty) {
      await AccountStore.setActiveAccountIdOf(source, targetId);
    }
    await AccountStore.loadArchiveIntoActiveSlot(
      source.key,
      accountId: targetId,
    );
    await _publish(source);
  }

  static Future<void> _pending(
    RefreshDataSource restore, {
    String restoreAccountId = '',
    RefreshDataSource? target,
    String targetAccountId = '',
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final checkpoint = <String, dynamic>{
      'restore': restore.key,
      if (restoreAccountId.isNotEmpty) 'restoreAccountId': restoreAccountId,
    };
    if (target != null) {
      checkpoint['target'] = target.key;
      if (targetAccountId.isNotEmpty) {
        checkpoint['targetAccountId'] = targetAccountId;
      }
      checkpoint['identity'] = prefs.getString(
          AccountStore.identityArchiveKey(target.key, accountId: targetAccountId));
      checkpoint['play'] = await LargeCacheStore.readString(
          AccountStore.playArchiveKey(target.key, accountId: targetAccountId));
      checkpoint['metas'] = prefs.getString(CacheKeyConstant.accountStore);
      checkpoint['metasV2'] = prefs.getString(CacheKeyConstant.accountStoreV2);
    }
    if (!await prefs.setString(
        CacheKeyConstant.accountRotationPending,
        await encodeJsonInBackground(checkpoint))) {
      throw AppError(
        code: 'DATA-ACCOUNT-RECOVERY',
        userMessage: appL10n.svcCouldNotSaveAccountRecoveryInformation,
        stage: '保存账号恢复点',
        source: 'local',
      ).asStateError();
    }
  }

  static Future<void> _finish() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(CacheKeyConstant.accountRotationPending);
  }

  /// 新账号完成 OAuth 授权后登记元信息（保留既有成绩摘要，不触发刷新）。
  static Future<void> onAccountAuthorized({
    required RefreshDataSource source,
    required String accountId,
    String nickname = '',
    int rating = 0,
  }) async {
    await ensureMigrated();
    final normalizedId = accountId.trim();
    if (normalizedId.isEmpty) return;
    final all = await AccountStore.accountsForSource(source);
    final existing = all.cast<AccountMeta?>().firstWhere(
          (m) => m?.id == normalizedId,
          orElse: () => null,
        );
    final resolvedNick = nickname.trim().isNotEmpty
        ? nickname.trim()
        : (existing?.nickname ?? '');
    final meta = AccountMeta(
      source: source.key,
      id: normalizedId,
      nickname: resolvedNick,
      rating: rating != 0 ? rating : (existing?.rating ?? 0),
      best50TotalRA: existing?.best50TotalRA ?? 0,
      best35TotalRA: existing?.best35TotalRA ?? 0,
      best15TotalRA: existing?.best15TotalRA ?? 0,
      hasData: existing?.hasData ?? false,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
    await AccountStore.upsertAccount(meta, makeActive: true);
    await _syncCredentialNotifiers(source);
  }

  /// 准备在「仅切换凭据/尚未缓存成绩」场景下选中同源的某个已授权账号。
  static Future<void> selectAccountForSource(
    RefreshDataSource source,
    String accountId,
  ) async {
    await ensureMigrated();
    if (_busy) return;
    final normalizedId = accountId.trim();
    if (normalizedId.isEmpty) return;
    _busy = true;
    revision++;
    try {
      final prevActiveId = await AccountStore.activeAccountIdOf(source);
      if (prevActiveId.isNotEmpty && prevActiveId != normalizedId) {
        await AccountCredentialVault.snapshotActiveSlotToVault(
          source,
          prevActiveId,
        );
      }
      await AccountCredentialVault.activateIntoActiveSlot(
        source,
        normalizedId,
        clearIfMissing: true,
      );
      await AccountStore.setActiveAccountIdOf(source, normalizedId);
      await _syncCredentialNotifiers(source);
    } finally {
      _busy = false;
    }
  }

  static Future<SwitchOutcome> switchToAccount(
    RefreshDataSource target,
    String targetAccountId,
  ) async {
    await ensureMigrated();
    if (_busy) return SwitchOutcome.busy;
    _busy = true;
    revision++;
    final prefs = await SharedPreferences.getInstance();
    final current = CurrentDataSourceNotifier.instance.value;
    final currentId = AccountStore.resolveActiveIdFor(prefs, current);
    final resolvedTargetId = targetAccountId.trim().isNotEmpty
        ? targetAccountId.trim()
        : await AccountStore.activeAccountIdOf(target);
    try {
      if (current == target &&
          (resolvedTargetId.isEmpty || resolvedTargetId == currentId)) {
        return SwitchOutcome.sameSource;
      }
      if (!await AccountStore.hasCache(target.key,
          accountId: resolvedTargetId)) {
        return SwitchOutcome.noCache;
      }
      if (currentId.isNotEmpty) {
        await AccountCredentialVault.snapshotActiveSlotToVault(
            current, currentId);
      }
      await AccountStore.writeActiveSlotToArchive(
        current.key,
        accountId: currentId,
      );
      await _pending(current, restoreAccountId: currentId);
      await _activate(
        target,
        accountId: resolvedTargetId,
        activateCredentials: true,
      );
      await _finish();
      return SwitchOutcome.switched;
    } catch (e) {
      debugPrint('切换账号失败: $e');
      try {
        await _restorePending();
      } catch (restoreError) {
        debugPrint('账号恢复未完成，保留恢复标记: $restoreError');
      }
      return SwitchOutcome.failed;
    } finally {
      _busy = false;
    }
  }

  static Future<SwitchOutcome> switchTo(RefreshDataSource target) async {
    await ensureMigrated();
    final targetId = await AccountStore.activeAccountIdOf(target);
    return switchToAccount(target, targetId);
  }

  /// 所有成绩刷新入口（含同步后的自动刷新）必须调用此方法。
  /// 锁的获取/释放/回滚由同一个调用持有，拒绝的第二个任务不能回滚第一个任务。
  static Future<T> runRefresh<T>(
    RefreshDataSource source,
    Future<T> Function() body, {
    String? accountId,
  }) async {
    await ensureMigrated();
    requireIdle();
    final guard = Zone.current[_refreshGuard] as bool Function()?;
    _busy = true;
    final prefs = await SharedPreferences.getInstance();
    final previous = CurrentDataSourceNotifier.instance.value;
    final previousId = AccountStore.resolveActiveIdFor(prefs, previous);
    final targetId = (accountId != null && accountId.trim().isNotEmpty)
        ? accountId.trim()
        : await AccountStore.activeAccountIdOf(source);
    try {
      if (guard != null && !guard()) {
        throw AppError(
          code: 'AUTH-ACCOUNT-CHANGED',
          userMessage: appL10n.svcTheAccountChangedSoTheDataRefresh,
          stage: '校验刷新账号归属',
          source: source.key,
          retryable: false,
        ).asStateError();
      }
      revision++;
      if (previousId.isNotEmpty) {
        await AccountCredentialVault.snapshotActiveSlotToVault(
            previous, previousId);
      }
      await AccountStore.writeActiveSlotToArchive(
        previous.key,
        accountId: previousId,
      );
      await _pending(
        previous,
        restoreAccountId: previousId,
        target: source,
        targetAccountId: targetId,
      );
      // 显式传入 accountId 时一并激活该账号凭据；未传则保留刚完成的 OAuth 活动凭据。
      await _activate(
        source,
        accountId: targetId,
        activateCredentials: accountId != null && accountId.trim().isNotEmpty,
      );
      final result = await runZoned(body, zoneValues: {_refreshScope: source});
      final freshMeta = await AccountStore.buildMetaFromActiveSlot(source);
      await AccountStore.writeActiveSlotToArchive(
        source.key,
        accountId: freshMeta.id,
      );
      if (freshMeta.id.isNotEmpty) {
        await AccountCredentialVault.snapshotActiveSlotToVault(
            source, freshMeta.id);
      }
      await AccountStore.upsertAccount(freshMeta, makeActive: true);
      await _publish(source);
      await _finish();
      // AWMC 当前按 QQ 确认归属；另两源由各自登录／授权成功入口通知。
      if (source == RefreshDataSource.awmc) {
        final player = prefs.getString(source.userIdCacheKey);
        if (player != null) {
          unawaited(
              PlayerExperienceService.instance.onAccountAuthenticated(player));
        }
      }
      return result;
    } catch (_) {
      await _restorePending();
      rethrow;
    } finally {
      _busy = false;
    }
  }

  static void requireRefresh(RefreshDataSource source) {
    if (!_busy ||
        Zone.current[_refreshScope] != source ||
        CurrentDataSourceNotifier.instance.value != source) {
      throw AppError(
        code: 'DATA-ACCOUNT-TX',
        userMessage: '成绩写入缺少对应账号的刷新事务，请重新刷新后再试',
        stage: '校验账号刷新事务',
        source: source.key,
      ).asStateError();
    }
  }

  /// 身份已从本次响应确认后调用。换人时丢弃旧人的派生缓存和评论身份。
  static Future<void> bindIdentity(RefreshDataSource source, String id) async {
    requireRefresh(source);
    if (id.isEmpty) {
      throw AppError(
        code: 'DATA-ACCOUNT-ID',
        userMessage: '账号 ID 不能为空',
        stage: '绑定刷新账号身份',
        source: source.key,
        retryable: false,
      ).asStateError();
    }
    final expected = Zone.current[_expectedRefreshIdentity] as String?;
    if (expected != null && expected.isNotEmpty && id != expected) {
      throw AppError(
        code: 'AUTH-ACCOUNT-MISMATCH',
        userMessage: appL10n.svcTheReturnedDataBelongsToAnotherAccount,
        stage: '校验返回账号身份',
        source: source.key,
        retryable: false,
      ).asStateError();
    }
    final prefs = await SharedPreferences.getInstance();
    final oldId = AccountStore.resolveActiveIdFor(prefs, source);
    if (oldId.isNotEmpty && oldId != id) {
      // 同源换号先归档旧号活动槽数据，且不关闭旧号的自动同步任务。
      await AccountStore.writeActiveSlotToArchive(
        source.key,
        accountId: oldId,
      );
      await AccountStore.clearActiveSlot();
      await AwmcPlayCountStore.clear(source: source);
      _invalidateRecords();
    }
    await prefs.setString(source.userIdCacheKey, '${source.key}:$id');
    await prefs.setString(CacheKeyConstant.cachedQQ, id);
  }

  /// 清理同源的指定账号（可选择仅清本地缓存或连同授权凭据一并移除）。
  static Future<void> clearSpecificAccount(
    RefreshDataSource source,
    String accountId, {
    bool removeCredentials = false,
    Future<void> Function()? extraClearCredentials,
  }) async {
    await ensureMigrated();
    requireIdle();
    _busy = true;
    revision++;
    try {
      final prefs = await SharedPreferences.getInstance();
      var targetId = accountId.trim();
      if (targetId.isEmpty) {
        targetId = await AccountStore.activeAccountIdOf(source);
      }
      final currentSource = CurrentDataSourceNotifier.instance.value;
      final activeSlotId = AccountStore.resolveActiveIdFor(prefs, source);
      final sameActiveSlotAccount =
          currentSource == source && (activeSlotId == targetId || targetId.isEmpty);
      final currentSourceActiveId = await AccountStore.activeAccountIdOf(source);
      final isActiveCredentialAccount =
          targetId.isEmpty || currentSourceActiveId == targetId;

      final shouldRemoveCredentials =
          removeCredentials || extraClearCredentials != null;
      if (shouldRemoveCredentials) {
        if (targetId.isNotEmpty) {
          await AutoSyncService.instance.disableForAccount(source.key, targetId);
        } else {
          await AutoSyncService.instance.disableForSource(source.key);
        }
        if (isActiveCredentialAccount) {
          await extraClearCredentials?.call();
          await AccountCredentialVault.clearSourceActiveSlot(source);
        }
        if (targetId.isNotEmpty) {
          await AccountCredentialVault.remove(source, targetId);
        }
      }

      if (targetId.isNotEmpty) {
        await AccountStore.removeAccount(
          source,
          targetId,
          cacheOnly: !shouldRemoveCredentials,
        );
        if (shouldRemoveCredentials) {
          await NextPlayQueueStore.instance.onAccountRemoved(
            AccountStore.encodeAccountKey(source.key, targetId),
          );
        }
      } else {
        await AccountStore.remove(source.key);
      }
      if (sameActiveSlotAccount) {
        await AwmcPlayCountStore.clear(source: source);
      }

      var nextSameSourceId = await AccountStore.activeAccountIdOf(source);
      if (nextSameSourceId.isEmpty && shouldRemoveCredentials) {
        final remainingVault =
            await AccountCredentialVault.listForSource(source);
        if (remainingVault.isNotEmpty) {
          nextSameSourceId = remainingVault.first.id;
        }
      }
      if (shouldRemoveCredentials && nextSameSourceId.isNotEmpty) {
        await AccountCredentialVault.activateIntoActiveSlot(
          source,
          nextSameSourceId,
          clearIfMissing: true,
        );
        await AccountStore.setActiveAccountIdOf(source, nextSameSourceId);
      }

      if (sameActiveSlotAccount) {
        var fallbackSource = RefreshDataSource.defaultSource;
        var fallbackId = '';
        if (nextSameSourceId.isNotEmpty &&
            await AccountStore.hasCache(source.key,
                accountId: nextSameSourceId)) {
          fallbackSource = source;
          fallbackId = nextSameSourceId;
        } else {
          for (final candidate in RefreshDataSource.values) {
            final candidateAccounts =
                await AccountStore.accountsForSource(candidate);
            for (final meta in candidateAccounts) {
              if (await AccountStore.hasCache(candidate.key,
                  accountId: meta.id)) {
                fallbackSource = candidate;
                fallbackId = meta.id;
                break;
              }
            }
            if (fallbackId.isNotEmpty) break;
            if (candidate != source &&
                await AccountStore.hasCache(candidate.key)) {
              fallbackSource = candidate;
              break;
            }
          }
        }
        await _pending(fallbackSource, restoreAccountId: fallbackId);
        await _activate(
          fallbackSource,
          accountId: fallbackId,
          activateCredentials: true,
        );
        await _finish();
      } else {
        await _syncCredentialNotifiers(source);
      }
    } finally {
      _busy = false;
    }
  }

  static Future<void> clearAccountData(RefreshDataSource source,
      {Future<void> Function()? clearCredentials}) async {
    await ensureMigrated();
    final targetId = await AccountStore.activeAccountIdOf(source);
    await clearSpecificAccount(
      source,
      targetId,
      removeCredentials: clearCredentials != null,
      extraClearCredentials: clearCredentials,
    );
  }

  static Future<void> onAccountLoggedOut(RefreshDataSource source,
          {Future<void> Function()? clearCredentials}) =>
      clearAccountData(source, clearCredentials: clearCredentials);

  static Future<void> _restorePending() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(CacheKeyConstant.accountRotationPending);
    if (raw == null) return;
    String key = raw;
    var restoreAccountId = '';
    if (raw.startsWith('{')) {
      final data = await decodeJsonInBackground(raw) as Map;
      key = (data['restore'] ?? data['from'] ?? data['to']) as String;
      restoreAccountId = data['restoreAccountId']?.toString().trim() ?? '';
      final target = data['target'];
      final targetAccountId = data['targetAccountId']?.toString().trim() ?? '';
      if (target is String &&
          RefreshDataSource.values.any((s) => s.key == target)) {
        final playKey =
            AccountStore.playArchiveKey(target, accountId: targetAccountId);
        if (data['play'] == null) {
          await LargeCacheStore.remove(playKey);
        } else {
          await LargeCacheStore.writeString(playKey, data['play'] as String);
        }
        // 提交分成多个 prefs 写入；即使中途被杀，也先恢复目标存档的完整旧版本。
        for (final entry in {
          AccountStore.identityArchiveKey(target, accountId: targetAccountId):
              data['identity'],
          CacheKeyConstant.accountStore: data['metas'],
          if (data.containsKey('metasV2'))
            CacheKeyConstant.accountStoreV2: data['metasV2'],
        }.entries) {
          final ok = entry.value == null
              ? await prefs.remove(entry.key)
              : await prefs.setString(entry.key, entry.value as String);
          if (!ok) {
            throw AppError(
              code: 'DATA-ACCOUNT-ROLLBACK',
              userMessage: appL10n.svcCouldNotRollBackTheAccountArchive,
              stage: '回滚账号存档',
              source: target,
            ).asStateError();
          }
        }
      }
    }
    if (!RefreshDataSource.values.any((s) => s.key == key)) {
      throw AppError(
        code: 'DATA-ACCOUNT-ROLLBACK',
        userMessage: appL10n.svcCouldNotIdentifyTheAccountToRestore,
        stage: '识别待恢复账号',
        source: 'local',
      ).asStateError();
    }
    await _activate(
      RefreshDataSource.fromKey(key),
      accountId: restoreAccountId,
      activateCredentials: true,
    );
    await _finish();
  }

  static Future<void> recoverIfInterrupted() => ensureMigrated();

  /// 并发启动请求共用同一初始化 Future；运行中的事务标记不当作崩溃恢复。
  static Future<void> ensureMigrated() {
    if (_busy) return Future<void>.value();
    return _initializing ??=
        _initialize().whenComplete(() => _initializing = null);
  }

  static Future<void> _initialize() async {
    final prefs = await SharedPreferences.getInstance();
    await _restorePending();
    final savedSource = prefs.get(CacheKeyConstant.lastDataSource);
    if (RefreshDataSource.tryFromKey(savedSource is String ? savedSource : null) ==
        null) {
      // 旧版缺少来源时按水鱼归档，避免升级后把活动槽的旧身份或成绩归入 AWMC。
      final hasLegacyAccountData =
          prefs.containsKey(CacheKeyConstant.accountStore) ||
          prefs.containsKey(CacheKeyConstant.awmcPlayCountsLegacy) ||
          prefs.containsKey(CacheKeyConstant.probeDivingFishBindQQ) ||
          prefs.getKeys().any((key) =>
              AccountStore.playKeys.contains(key) ||
              AccountStore.identityKeys.contains(key) ||
              key.startsWith(CacheKeyConstant.accountArchiveIdentityPrefix) ||
              key.startsWith(CacheKeyConstant.accountArchivePlayPrefix) ||
              key.startsWith('best50_data_'));
      final source = hasLegacyAccountData
          ? RefreshDataSource.shuiyu
          : RefreshDataSource.defaultSource;
      if (!await prefs.setString(CacheKeyConstant.lastDataSource, source.key)) {
        throw AppError(
          code: 'DATA-ACCOUNT-SOURCE-SAVE',
          userMessage: '保存当前数据源设置失败，请检查存储空间后重试',
          stage: '初始化数据源设置',
          source: source.key,
        ).asStateError();
      }
    }
    await CurrentDataSourceNotifier.load();
    if (!prefs.containsKey(CacheKeyConstant.accountStore)) {
      final source = CurrentDataSourceNotifier.instance.value;
      await AccountStore.writeActiveSlotToArchive(source.key);
      await AccountStore.upsert(
          await AccountStore.buildMetaFromActiveSlot(source));
    }
    const migration = 'account_history_identity_migrated_v1';
    const ownersKey = 'account_history_owners_v1';
    if (!prefs.containsKey(migration)) {
      // 固定升级前的归属，磁盘失败重试时也不能把旧文件绑定给后来登录的人。
      var rawOwners = prefs.getString(ownersKey);
      if (rawOwners == null) {
        final metas = await AccountStore.loadAll();
        rawOwners =
            json.encode({for (final e in metas.entries) e.key: e.value.id});
        if (!await prefs.setString(ownersKey, rawOwners)) {
          throw AppError(
            code: 'DATA-ACCOUNT-HISTORY-MIGRATE',
            userMessage: appL10n.svcCouldNotSaveHistoryMigrationInformation,
            stage: '迁移账号历史归属',
            source: 'local',
          ).asStateError();
        }
      }
      final owners = Map<String, dynamic>.from(json.decode(rawOwners) as Map);
      var migrated = true;
      for (final entry in owners.entries) {
        migrated = await ChartHistoryStore.instance
                .migrateLegacy(entry.key, entry.value as String) &&
            migrated;
      }
      if (migrated) await prefs.setBool(migration, true);
    }
    const snapshotMigration = 'account_snapshots_migrated_v1';
    if (!prefs.containsKey(snapshotMigration)) {
      final old = prefs.getString('b50_snapshots');
      if (old != null) {
        final key = 'b50_snapshots_${await AccountStore.accountKey()}';
        if (!prefs.containsKey(key)) await prefs.setString(key, old);
      }
      await prefs.setBool(snapshotMigration, true);
    }

    const multiMigration = 'account_multi_migrated_v2';
    if (!prefs.containsKey(multiMigration)) {
      await _migrateSingleToMultiAccount(prefs);
      await prefs.setBool(multiMigration, true);
    }
    await NextPlayQueueStore.instance.activateForCurrentAccount();
  }

  static Future<void> _migrateSingleToMultiAccount(
      SharedPreferences prefs) async {
    final legacyMetas = await AccountStore.loadAll();
    final knownIds = <String, String>{};
    for (final entry in legacyMetas.entries) {
      final sourceKey = entry.key;
      final meta = entry.value;
      final id = meta.id.trim();
      if (id.isNotEmpty) {
        knownIds[sourceKey] = id;
        final legacyIdentityKey =
            '${CacheKeyConstant.accountArchiveIdentityPrefix}$sourceKey';
        final legacyPlayKey =
            '${CacheKeyConstant.accountArchivePlayPrefix}$sourceKey';
        final targetIdentityKey =
            AccountStore.identityArchiveKey(sourceKey, accountId: id);
        final targetPlayKey =
            AccountStore.playArchiveKey(sourceKey, accountId: id);
        final legacyIdentity = prefs.getString(legacyIdentityKey);
        if (legacyIdentity != null && !prefs.containsKey(targetIdentityKey)) {
          await prefs.setString(targetIdentityKey, legacyIdentity);
        }
        final legacyPlay = await LargeCacheStore.readString(legacyPlayKey);
        if (legacyPlay != null &&
            !await LargeCacheStore.hasNonEmpty(targetPlayKey)) {
          await LargeCacheStore.writeString(targetPlayKey, legacyPlay);
        }
        await AccountStore.upsertAccount(meta, makeActive: true);
      }
    }

    // 兜底把各源活动槽已保存的凭据快照写入 AccountCredentialVault，防止升级后丢失。
    final fishId = knownIds[RefreshDataSource.shuiyu.key] ??
        (await SecureCredentialStore.read(
                CacheKeyConstant.fishOAuthVerifiedQq))
            ?.trim() ??
        prefs.getString(CacheKeyConstant.probeDivingFishBindQQ)?.trim() ??
        '';
    if (fishId.isNotEmpty) {
      await AccountCredentialVault.snapshotActiveSlotToVault(
          RefreshDataSource.shuiyu, fishId);
      if (!await AccountStore.hasAccount(RefreshDataSource.shuiyu, fishId)) {
        final hasToken =
            ((await SecureCredentialStore.read(CacheKeyConstant.fishOAuthToken))
                        ?.trim()
                        .isNotEmpty ??
                    false) ||
                ((await SecureCredentialStore.read(
                            CacheKeyConstant.probeDivingFishToken))
                        ?.trim()
                        .isNotEmpty ??
                    false);
        if (hasToken) {
          await AccountStore.upsertAccount(
            AccountMeta(
              source: RefreshDataSource.shuiyu.key,
              id: fishId,
              hasData: false,
              updatedAt: DateTime.now().millisecondsSinceEpoch,
            ),
            makeActive: true,
          );
        }
      }
    }

    final lxId = knownIds[RefreshDataSource.luoxue.key] ??
        RefreshDataSource.parseUserIdMarker(
            prefs.getString(CacheKeyConstant.luoxueUserId)) ??
        '';
    if (lxId.isNotEmpty) {
      await AccountCredentialVault.snapshotActiveSlotToVault(
          RefreshDataSource.luoxue, lxId);
      if (!await AccountStore.hasAccount(RefreshDataSource.luoxue, lxId)) {
        final hasToken = (await SecureCredentialStore.read(
                    CacheKeyConstant.luoxueAccessToken))
                ?.trim()
                .isNotEmpty ??
            false;
        if (hasToken) {
          await AccountStore.upsertAccount(
            AccountMeta(
              source: RefreshDataSource.luoxue.key,
              id: lxId,
              hasData: false,
              updatedAt: DateTime.now().millisecondsSinceEpoch,
            ),
            makeActive: true,
          );
        }
      }
    }

    final awmcId = knownIds[RefreshDataSource.awmc.key] ??
        (await SecureCredentialStore.read(
                CacheKeyConstant.awmcOAuthVerifiedQq))
            ?.trim() ??
        prefs.getString(CacheKeyConstant.awmcLookupQQ)?.trim() ??
        '';
    if (awmcId.isNotEmpty) {
      await AccountCredentialVault.snapshotActiveSlotToVault(
          RefreshDataSource.awmc, awmcId);
      if (!await AccountStore.hasAccount(RefreshDataSource.awmc, awmcId)) {
        final hasToken = (await SecureCredentialStore.read(
                    CacheKeyConstant.awmcOAuthToken))
                ?.trim()
                .isNotEmpty ??
            false;
        if (hasToken) {
          await AccountStore.upsertAccount(
            AccountMeta(
              source: RefreshDataSource.awmc.key,
              id: awmcId,
              hasData: false,
              updatedAt: DateTime.now().millisecondsSinceEpoch,
            ),
            makeActive: true,
          );
        }
      }
    }
  }
}
