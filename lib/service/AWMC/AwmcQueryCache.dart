import '../../constant/CacheKeyConstant.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/SecureCredentialStore.dart';
import 'AwmcQuickIdentityStore.dart';

/// 仅保留查询参数和业务结果。公开资源搜索不依赖机台身份。
enum AwmcQueryCache {
  official(CacheKeyConstant.awmcOfficialQuery),
  knowledge(CacheKeyConstant.awmcKnowledgeQuery),
  community(CacheKeyConstant.awmcCommunityQuery);

  const AwmcQueryCache(this.key);
  final String key;

  static Future<void> _searchWrites = Future.value();

  Future<T?> _access<T>(int revision, Future<T> Function(int?) action) {
    if (this != knowledge) {
      return AwmcQuickIdentityStore.withQueryIdentity(revision, action);
    }
    final next = _searchWrites.then((_) => action(null));
    _searchWrites = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  Future<Map?> read(int revision) async {
    try {
      return await _access<Map?>(revision, (owner) async {
        final raw = await SecureCredentialStore.read(key);
        if (raw == null) return null;
        final value = await decodeJsonInBackground(raw);
        if (value is! Map ||
            !value.containsKey('owner') ||
            value['owner'] != owner) return null;
        return value['data'] as Map?;
      });
    } catch (_) {
      // 缓存不可用时仍允许正常查询。
      return null;
    }
  }

  Future<bool> save(int revision, Map<String, Object?> data) async {
    try {
      return await _access<bool>(revision, (owner) async {
            final raw =
                await encodeJsonInBackground({'owner': owner, 'data': data});
            if (raw.toUpperCase().contains('SGWCMAID')) return false;
            await SecureCredentialStore.write(key, raw);
            return true;
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }
}
