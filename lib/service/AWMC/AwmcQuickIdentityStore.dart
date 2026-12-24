import 'dart:convert';
import 'package:flutter/foundation.dart';

import '../../constant/CacheKeyConstant.dart';
import 'CabinetSection.dart';
import '../../utils/SecureCredentialStore.dart';
import '../Sync/AutoSyncService.dart';
import '../Sync/SyncStatsService.dart';

/// 二维码获取的 userId 由三个数据源共用；各数据源个人 key 仍独立保存。
/// 只使用系统安全存储，不保存二维码，也不进入普通备份。
class AwmcQuickIdentityStore {
  AwmcQuickIdentityStore._();
  static Future<void> _writes = Future.value();
  static final ValueNotifier<bool> _linked = ValueNotifier(false);
  static ValueListenable<bool> get linked => _linked;
  static final _revisionSignal = ValueNotifier<int>(0);
  static ValueListenable<int> get changes => _revisionSignal;
  static int get _revision => _revisionSignal.value;

  static Future<T> _serialized<T>(Future<T> Function() action) {
    final next = _writes.then((_) => action());
    _writes = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  static int? _validId(dynamic value) =>
      value is int && value > 0 && value <= 0xFFFFFFFF ? value : null;

  static Future<Map<String, dynamic>> _read() async {
    final raw =
        await SecureCredentialStore.read(CacheKeyConstant.awmcQuickIdentities);
    if (raw == null) return {};
    try {
      final value = jsonDecode(raw);
      return value is Map ? Map<String, dynamic>.from(value) : {};
    } catch (_) {
      return {};
    }
  }

  static Future<void> _save(int userId) async {
    await SecureCredentialStore.write(CacheKeyConstant.awmcQuickIdentities,
        jsonEncode({'version': 2, 'userId': userId}));
    _revisionSignal.value++;
    _linked.value = true;
  }

  static int? _idFrom(Map<String, dynamic> data) {
    if (data.containsKey('userId')) return _validId(data['userId']);
    // 兼容旧的逐源缓存。旧记录有不同身份时不猜测，重新扫一次二维码即可统一。
    final ids = data.values
        .whereType<Map>()
        .map((item) => _validId(item['userId']))
        .whereType<int>()
        .toSet();
    return ids.length == 1 ? ids.single : null;
  }

  static Future<int?> _sharedId(Map<String, dynamic> data) async {
    final id = _idFrom(data);
    if (id != null && !data.containsKey('userId')) await _save(id);
    return id;
  }

  /// 撤销共用身份时可能需要先找回自动任务，只读已保存的身份以避免等待正在撤销的事务。
  static Future<int?> readForTaskRecovery() async => _idFrom(await _read());

  static Future<int?> read() async {
    await _writes;
    final revision = _revision;
    final data = await _read();
    // 普通读取不进入写队列；只有旧缓存迁移需要串行，并在写前重新读取。
    final id = data.containsKey('userId')
        ? _validId(data['userId'])
        : data.isEmpty
            ? null
            : await _serialized(() async => _sharedId(await _read()));
    if (revision == _revision) _linked.value = id != null;
    return id;
  }

  // 全面同步请求可能持续数分钟。换号或解除绑定后，旧响应不得重新绑定或写缓存。
  static int get revision => _revision;

  /// 单项查询允许未绑定的玩家使用，读写时与换号、解绑串行执行。
  static Future<T?> withQueryIdentity<T>(
    int revision,
    Future<T> Function(int? owner) action,
  ) => _serialized(() async {
    if (revision != _revision) return null;
    return action(_idFrom(await _read()));
  });

  static Future<T?> applyFullSync<T>(int revision, int userId,
          Future<T> Function() save) =>
      _serialized(() async {
        final current = _idFrom(await _read());
        if (revision != _revision || _validId(userId) == null ||
            (current != null && current != userId)) return null;
        if (current == null) await _save(userId);
        return save();
      });

  static Future<void> write(int userId) {
    if (_validId(userId) == null) throw const FormatException('无效的同步凭据');
    return _serialized(() => _save(userId));
  }

  /// 删除共用凭据前撤销所有依赖它的自动同步；撤销失败则保留凭据以便重试。
  static Future<void> forget() => _serialized(() async {
        for (final platform in SyncPlatform.values) {
          await AutoSyncService.instance.disable(platform);
        }
        for (final section in CabinetSection.values.where((s) => s.contacts)) {
          await SecureCredentialStore.delete(section.cacheKey);
        }
        await SecureCredentialStore.delete(CacheKeyConstant.awmcOfficialQuery);
        await SecureCredentialStore.delete(CacheKeyConstant.awmcCommunityQuery);
        await SecureCredentialStore.delete(
            CacheKeyConstant.awmcQuickIdentities);
        _revisionSignal.value++;
        _linked.value = false;
      });

  /// 清理某个数据源只撤销它的任务，不能删除其它数据源仍在使用的共用凭据。
  static Future<void> forgetSource(String source) => _serialized(() async {
        await AutoSyncService.instance.disableForSource(source);
        final data = await _read();
        if (await _sharedId(data) != null || data.containsKey('userId')) return;
        data.removeWhere((key, _) => key.startsWith('$source:'));
        if (data.isEmpty) {
          await SecureCredentialStore.delete(
              CacheKeyConstant.awmcQuickIdentities);
        } else {
          await SecureCredentialStore.write(
              CacheKeyConstant.awmcQuickIdentities, jsonEncode(data));
        }
        _revisionSignal.value++;
        _linked.value = false;
      });
}
