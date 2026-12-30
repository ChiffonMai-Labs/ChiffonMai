import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constant/CacheKeyConstant.dart';
import '../../utils/AppError.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/LargeCacheStore.dart';
import '../AWMC/AwmcQuickIdentityStore.dart';
import '../History/LxnsLocalHistory.dart';

/// 单个数据源（账号）的元信息，用于切换面板展示。
class AccountMeta {
  final String source; // 'shuiyu' / 'luoxue' / 'awmc'
  final String id; // 水鱼 QQ / 落雪 friendCode / AWMC NET QQ
  final String nickname;
  final int rating; // 段位（additional_rating），落雪与 AWMC NET 没有则 0
  final int best50TotalRA;
  final int best35TotalRA;
  final int best15TotalRA;
  final bool hasData; // 是否缓存过成绩
  final int updatedAt; // ms

  const AccountMeta({
    required this.source,
    this.id = '',
    this.nickname = '',
    this.rating = 0,
    this.best50TotalRA = 0,
    this.best35TotalRA = 0,
    this.best15TotalRA = 0,
    this.hasData = false,
    this.updatedAt = 0,
  });

  AccountMeta copyWith({
    String? id,
    String? nickname,
    int? rating,
    int? best50TotalRA,
    int? best35TotalRA,
    int? best15TotalRA,
    bool? hasData,
    int? updatedAt,
  }) {
    return AccountMeta(
      source: source,
      id: id ?? this.id,
      nickname: nickname ?? this.nickname,
      rating: rating ?? this.rating,
      best50TotalRA: best50TotalRA ?? this.best50TotalRA,
      best35TotalRA: best35TotalRA ?? this.best35TotalRA,
      best15TotalRA: best15TotalRA ?? this.best15TotalRA,
      hasData: hasData ?? this.hasData,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'source': source,
        'id': id,
        'nickname': nickname,
        'rating': rating,
        'best50TotalRA': best50TotalRA,
        'best35TotalRA': best35TotalRA,
        'best15TotalRA': best15TotalRA,
        'hasData': hasData,
        'updatedAt': updatedAt,
      };

  factory AccountMeta.fromJson(Map<String, dynamic> json) {
    return AccountMeta(
      source: json['source']?.toString() ?? '',
      id: json['id']?.toString() ?? '',
      nickname: json['nickname']?.toString() ?? '',
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      best50TotalRA: (json['best50TotalRA'] as num?)?.toInt() ?? 0,
      best35TotalRA: (json['best35TotalRA'] as num?)?.toInt() ?? 0,
      best15TotalRA: (json['best15TotalRA'] as num?)?.toInt() ?? 0,
      hasData: json['hasData'] == true,
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

/// 多账号（多数据源）系统的存储层。
///
/// 设计：现有那一套「单槽」prefs 键（`user_play_data` / `userNickname` /
/// `last_used_qq` ...）继续作为**当前账号活动槽**，读取端完全不用改；
/// 每个数据源（水鱼 / 落雪 / AWMC NET）另存一份**存档**，切换时把活动槽与存档互相写入。
///
/// 键分两组：
///   * play：成绩 / Best50 / 推荐结果 / 排行榜参与 —— 可重新拉取，不进备份
///   * identity：昵称 / QQ / userId / 评论身份 / 评分摘要 —— 用户数据，进备份
class AccountStore {
  AccountStore._();

  /// play 组：活动槽里属于「成绩」的键（不含动态的 `best50_data_{id}`）。
  static const List<String> playKeys = [
    CacheKeyConstant.userPlayData,
    // 各数据源自己的更新时间也属于成绩活动槽，必须随账号一起搬运。
    'user_play_data_last_update',
    'awmc_net_user_play_data_last_update',
    CacheKeyConstant.recommendationResults,
    CacheKeyConstant.participateRankings,
    CacheKeyConstant.pendingRatingRemoval,
    CacheKeyConstant.pendingSongRemoval,
    CacheKeyConstant.showNickname,
    CacheKeyConstant.showBriefProfile,
    'last_used_qq',
  ];

  /// identity 组：活动槽里属于「身份」的键。
  static const List<String> identityKeys = [
    CacheKeyConstant.userNickname,
    CacheKeyConstant.cachedQQ,
    CacheKeyConstant.shuiyuUserId,
    CacheKeyConstant.luoxueUserId,
    CacheKeyConstant.awmcUserId,
    CacheKeyConstant.selectedPlateIdCache,
    'best50TotalRA',
    'best35TotalRA',
    'best15TotalRA',
    CacheKeyConstant.commentDataSource,
    CacheKeyConstant.commentOriginalId,
    CacheKeyConstant.commentNickname,
  ];

  /// 稳定的同步编码键：`<source>__<base64Url(accountId)>`。
  static String encodeAccountKey(String sourceKey, String accountId) {
    final source = sourceKey.trim();
    final id = accountId.trim();
    if (source.contains('__')) return source;
    if (id.isEmpty) return source;
    return '${source}__${base64Url.encode(utf8.encode(id)).replaceAll('=', '')}';
  }

  static String identityArchiveKey(String source, {String? accountId}) =>
      '${CacheKeyConstant.accountArchiveIdentityPrefix}${encodeAccountKey(source, accountId ?? '')}';

  static String playArchiveKey(String source, {String? accountId}) =>
      '${CacheKeyConstant.accountArchivePlayPrefix}${encodeAccountKey(source, accountId ?? '')}';

  static String _legacyIdentityArchiveKey(String source) =>
      '${CacheKeyConstant.accountArchiveIdentityPrefix}$source';

  static String _legacyPlayArchiveKey(String source) =>
      '${CacheKeyConstant.accountArchivePlayPrefix}$source';

  /// 当前活动槽里按 QQ/ID 分键的 Best50 缓存键（键名形如 `best50_data_{id}`，没有则 null）。
  static Future<String?> _best50KeyOfActiveSlot(SharedPreferences prefs) async {
    final lastQQ = prefs.getString('last_used_qq');
    if (lastQQ == null || lastQQ.isEmpty) return null;
    return 'best50_data_$lastQQ';
  }

  // ───────────────────────── 元信息（v2 多账号 + v1 活跃镜像）─────────────────────────

  static Map<String, AccountMeta> _decodeV1Map(SharedPreferences prefs) {
    final raw = prefs.getString(CacheKeyConstant.accountStore);
    final result = <String, AccountMeta>{};
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = json.decode(raw);
        if (decoded is Map) {
          decoded.forEach((k, v) {
            if (v is Map<String, dynamic>) {
              result[k.toString()] = AccountMeta.fromJson(v);
            } else if (v is Map) {
              result[k.toString()] =
                  AccountMeta.fromJson(Map<String, dynamic>.from(v));
            }
          });
        }
      } catch (e) {
        debugPrint('读取 v1 账号元信息失败: $e');
      }
    }
    return result;
  }

  static ({Map<String, AccountMeta> accounts, Map<String, String> activeBySource})
      _loadV2FromPrefs(SharedPreferences prefs) {
    final rawV2 = prefs.getString(CacheKeyConstant.accountStoreV2);
    final accounts = <String, AccountMeta>{};
    final activeBySource = <String, String>{};
    if (rawV2 != null && rawV2.isNotEmpty) {
      try {
        final decoded = json.decode(rawV2);
        if (decoded is Map) {
          final rawAccounts = decoded['accounts'];
          if (rawAccounts is Map) {
            rawAccounts.forEach((k, v) {
              final map = v is Map<String, dynamic>
                  ? v
                  : (v is Map ? Map<String, dynamic>.from(v) : null);
              if (map == null) return;
              final meta = AccountMeta.fromJson(map);
              if (meta.source.isNotEmpty && meta.id.trim().isNotEmpty) {
                accounts[encodeAccountKey(meta.source, meta.id)] = meta;
              }
            });
          }
          final rawActive = decoded['activeBySource'];
          if (rawActive is Map) {
            rawActive.forEach((k, v) {
              final id = v?.toString().trim() ?? '';
              if (k.toString().isNotEmpty && id.isNotEmpty) {
                activeBySource[k.toString()] = id;
              }
            });
          }
          return (accounts: accounts, activeBySource: activeBySource);
        }
      } catch (e) {
        debugPrint('读取 v2 账号元信息失败: $e');
      }
    }

    // 未迁移到 v2 前，兼容回落到 v1 数据。
    final v1 = _decodeV1Map(prefs);
    v1.forEach((sourceKey, meta) {
      final id = meta.id.trim();
      if (id.isEmpty) return;
      accounts[encodeAccountKey(sourceKey, id)] = meta;
      activeBySource[sourceKey] = id;
    });
    return (accounts: accounts, activeBySource: activeBySource);
  }

  static String _pickActiveIdForSource(
    String sourceKey,
    Map<String, AccountMeta> accounts,
    Map<String, String> activeBySource,
  ) {
    final preferred = activeBySource[sourceKey]?.trim() ?? '';
    if (preferred.isNotEmpty &&
        accounts.containsKey(encodeAccountKey(sourceKey, preferred))) {
      return preferred;
    }
    final remaining = accounts.values
        .where((m) => m.source == sourceKey && m.id.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return remaining.isNotEmpty ? remaining.first.id.trim() : '';
  }

  /// 返回每个数据源当前活跃账号的元信息表（兼容所有既有单源读取方）。
  static Future<Map<String, AccountMeta>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    final v1 = _decodeV1Map(prefs);
    final result = <String, AccountMeta>{};
    for (final source in RefreshDataSource.values) {
      final activeId =
          _pickActiveIdForSource(source.key, v2.accounts, v2.activeBySource);
      if (activeId.isNotEmpty) {
        final meta = v2.accounts[encodeAccountKey(source.key, activeId)];
        if (meta != null) {
          result[source.key] = meta;
          continue;
        }
      }
      final fallback = v1[source.key];
      if (fallback != null) {
        result[source.key] = fallback;
      }
    }
    return result;
  }

  /// 返回本机保存的所有有 ID 账号列表（按最近更新时间倒序）。
  static Future<List<AccountMeta>> loadAllAccounts() async {
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    final list = v2.accounts.values
        .where((m) => m.source.isNotEmpty && m.id.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  /// 返回指定数据源下保存的全部账号（活跃账号置顶，其余按更新时间倒序）。
  static Future<List<AccountMeta>> accountsForSource(
      RefreshDataSource source) async {
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    final activeId =
        _pickActiveIdForSource(source.key, v2.accounts, v2.activeBySource);
    final list = v2.accounts.values
        .where((m) => m.source == source.key && m.id.trim().isNotEmpty)
        .toList()
      ..sort((a, b) {
        if (a.id == activeId && b.id != activeId) return -1;
        if (b.id == activeId && a.id != activeId) return 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return list;
  }

  static Future<String> activeAccountIdOf(RefreshDataSource source) async {
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    final picked =
        _pickActiveIdForSource(source.key, v2.accounts, v2.activeBySource);
    if (picked.isNotEmpty) return picked;
    final activeSource = RefreshDataSource.fromKey(
        prefs.getString(CacheKeyConstant.lastDataSource));
    if (activeSource == source) {
      return resolveActiveIdFor(prefs, source);
    }
    return '';
  }

  static Future<bool> hasAccount(
    RefreshDataSource source,
    String accountId,
  ) async {
    final id = accountId.trim();
    if (id.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    return v2.accounts.containsKey(encodeAccountKey(source.key, id));
  }

  static Future<void> setActiveAccountIdOf(
    RefreshDataSource source,
    String accountId,
  ) async {
    final normalizedId = accountId.trim();
    if (normalizedId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    v2.activeBySource[source.key] = normalizedId;
    await _persistV2(prefs, v2.accounts, v2.activeBySource);
  }

  static Future<void> upsertAccount(
    AccountMeta meta, {
    bool makeActive = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    final normalizedId = meta.id.trim();
    if (normalizedId.isEmpty) {
      // 无 ID 占位元信息仅在该源尚未有具名账号时写入 v1 兼容槽。
      final hasNamed = v2.accounts.values.any((m) => m.source == meta.source);
      if (hasNamed) return;
      final v1 = _decodeV1Map(prefs);
      v1[meta.source] = meta;
      await _requireWrite(prefs.setString(
        CacheKeyConstant.accountStore,
        json.encode(v1.map((k, v) => MapEntry(k, v.toJson()))),
      ));
      revision.value++;
      return;
    }

    final normalizedMeta = meta.copyWith(id: normalizedId);
    final key = encodeAccountKey(meta.source, normalizedId);
    v2.accounts[key] = normalizedMeta;
    final currentActive = v2.activeBySource[meta.source]?.trim() ?? '';
    if (makeActive ||
        currentActive.isEmpty ||
        !v2.accounts.containsKey(encodeAccountKey(meta.source, currentActive))) {
      v2.activeBySource[meta.source] = normalizedId;
    }
    await _persistV2(prefs, v2.accounts, v2.activeBySource);
  }

  static Future<void> upsert(AccountMeta meta) =>
      upsertAccount(meta, makeActive: true);

  /// 移除指定数据源下的单个账号存档；[cacheOnly] 为 true 时保留账号条目并仅清成绩缓存。
  static Future<void> removeAccount(
    RefreshDataSource source,
    String accountId, {
    bool cacheOnly = false,
  }) async {
    final normalizedId = accountId.trim();
    if (normalizedId.isEmpty) {
      await remove(source.key);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    final key = encodeAccountKey(source.key, normalizedId);

    await prefs.remove(identityArchiveKey(source.key, accountId: normalizedId));
    await LargeCacheStore.remove(
        playArchiveKey(source.key, accountId: normalizedId));

    if (cacheOnly) {
      final existing = v2.accounts[key];
      if (existing != null) {
        v2.accounts[key] = existing.copyWith(
          hasData: false,
          best50TotalRA: 0,
          best35TotalRA: 0,
          best15TotalRA: 0,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
        );
        await _persistV2(prefs, v2.accounts, v2.activeBySource);
      }
      return;
    }

    if (source == RefreshDataSource.luoxue && RegExp(r'^[1-9]\d{0,19}$').hasMatch(normalizedId)) {
      await LxnsLocalHistory(normalizedId).clear();
    }
    v2.accounts.remove(key);
    final remaining = v2.accounts.values
        .where((m) => m.source == source.key && m.id.trim().isNotEmpty)
        .toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (remaining.isEmpty) {
      v2.activeBySource.remove(source.key);
      await AwmcQuickIdentityStore.forgetSource(source.key);
      await prefs.remove(_legacyIdentityArchiveKey(source.key));
      await LargeCacheStore.remove(_legacyPlayArchiveKey(source.key));
    } else if (v2.activeBySource[source.key]?.trim() == normalizedId) {
      v2.activeBySource[source.key] = remaining.first.id.trim();
    }
    await _persistV2(prefs, v2.accounts, v2.activeBySource);
  }

  static Future<void> remove(String source) async {
    final dataSource = RefreshDataSource.tryFromKey(source);
    if (dataSource != null) {
      final activeId = await activeAccountIdOf(dataSource);
      if (activeId.isNotEmpty) {
        await removeAccount(dataSource, activeId);
        return;
      }
    }
    await AwmcQuickIdentityStore.forgetSource(source);
    final prefs = await SharedPreferences.getInstance();
    final v2 = _loadV2FromPrefs(prefs);
    v2.accounts.removeWhere((_, m) => m.source == source);
    v2.activeBySource.remove(source);
    await _persistV2(prefs, v2.accounts, v2.activeBySource);
    await prefs.remove(_legacyIdentityArchiveKey(source));
    await LargeCacheStore.remove(_legacyPlayArchiveKey(source));
  }

  static Future<void> _requireWrite(Future<bool> result) async {
    if (!await result) {
      throw AppError(
        code: 'DATA-ACCOUNT-WRITE',
        userMessage: appL10n.svcCouldNotWriteTheAccountArchive,
        stage: '写入账号存档',
        source: 'local',
      ).asStateError();
    }
  }

  /// 账号列表每次写入后递增，供「切换账号」下方的状态标签即时刷新。
  static final ValueNotifier<int> revision = ValueNotifier(0);

  static Future<void> _persistV2(
    SharedPreferences prefs,
    Map<String, AccountMeta> accounts,
    Map<String, String> activeBySource,
  ) async {
    final cleanedActive = <String, String>{};
    for (final source in RefreshDataSource.values) {
      final picked =
          _pickActiveIdForSource(source.key, accounts, activeBySource);
      if (picked.isNotEmpty) cleanedActive[source.key] = picked;
    }

    final v2Payload = <String, dynamic>{
      'accounts': accounts.map((k, v) => MapEntry(k, v.toJson())),
      'activeBySource': cleanedActive,
    };
    await _requireWrite(prefs.setString(
      CacheKeyConstant.accountStoreV2,
      json.encode(v2Payload),
    ));

    // 同步写入 v1 活跃账号镜像，保证现有仅按 source 查询的模块无缝兼容。
    final v1Mirror = <String, dynamic>{};
    for (final entry in cleanedActive.entries) {
      final meta = accounts[encodeAccountKey(entry.key, entry.value)];
      if (meta != null) {
        v1Mirror[entry.key] = meta.toJson();
      }
    }
    await _requireWrite(prefs.setString(
      CacheKeyConstant.accountStore,
      json.encode(v1Mirror),
    ));

    final currentSource = RefreshDataSource.fromKey(
        prefs.getString(CacheKeyConstant.lastDataSource));
    final currentActiveId = cleanedActive[currentSource.key] ?? '';
    await prefs.setString(
      CacheKeyConstant.activeAccountKey,
      encodeAccountKey(currentSource.key, currentActiveId),
    );
    revision.value++;
  }

  // ───────────────────────── 存档读写 ─────────────────────────

  static Future<String?> _resolvePlayArchiveRaw(
    SharedPreferences prefs,
    String source,
    String accountId,
  ) async {
    final normalizedId = accountId.trim();
    if (normalizedId.isNotEmpty) {
      final keyedRaw = await LargeCacheStore.readString(
          playArchiveKey(source, accountId: normalizedId));
      if (keyedRaw != null && keyedRaw.isNotEmpty) return keyedRaw;
      // 仅在尚未完成 v2 迁移且 v1 记录归属该 ID 时兼容旧单槽键，防止把一号存档错判给二号。
      if (!prefs.containsKey(CacheKeyConstant.accountStoreV2)) {
        final v1 = _decodeV1Map(prefs);
        if (v1[source]?.id.trim() == normalizedId) {
          return LargeCacheStore.readString(_legacyPlayArchiveKey(source));
        }
      }
      return null;
    }
    return LargeCacheStore.readString(_legacyPlayArchiveKey(source));
  }

  static String? _resolveIdentityArchiveRaw(
    SharedPreferences prefs,
    String source,
    String accountId,
  ) {
    final normalizedId = accountId.trim();
    if (normalizedId.isNotEmpty) {
      final keyedRaw =
          prefs.getString(identityArchiveKey(source, accountId: normalizedId));
      if (keyedRaw != null && keyedRaw.isNotEmpty) return keyedRaw;
      if (!prefs.containsKey(CacheKeyConstant.accountStoreV2)) {
        final v1 = _decodeV1Map(prefs);
        if (v1[source]?.id.trim() == normalizedId) {
          return prefs.getString(_legacyIdentityArchiveKey(source));
        }
      }
      return null;
    }
    return prefs.getString(_legacyIdentityArchiveKey(source));
  }

  static Future<bool> hasCache(String source, {String? accountId}) async {
    final prefs = await SharedPreferences.getInstance();
    var targetId = accountId?.trim() ?? '';
    if (targetId.isEmpty) {
      final dataSource = RefreshDataSource.tryFromKey(source);
      if (dataSource != null) {
        final v2 = _loadV2FromPrefs(prefs);
        targetId =
            _pickActiveIdForSource(source, v2.accounts, v2.activeBySource);
      }
    }
    final raw = await _resolvePlayArchiveRaw(prefs, source, targetId);
    if (raw == null || raw.isEmpty) return false;
    try {
      final decoded = await decodeJsonInBackground(raw);
      if (decoded is Map) {
        return decoded[CacheKeyConstant.userPlayData] != null;
      }
    } catch (_) {}
    return false;
  }

  /// 把当前活动槽写进 [source] + [accountId] 的存档。
  static Future<void> writeActiveSlotToArchive(
    String source, {
    String? accountId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    try {
      var targetId = accountId?.trim() ?? '';
      if (targetId.isEmpty) {
        final dataSource = RefreshDataSource.tryFromKey(source);
        if (dataSource != null) {
          final slotId = resolveActiveIdFor(prefs, dataSource);
          if (slotId.isNotEmpty) {
            targetId = slotId;
          } else {
            final v2 = _loadV2FromPrefs(prefs);
            targetId =
                _pickActiveIdForSource(source, v2.accounts, v2.activeBySource);
          }
        }
      }

      final playMap = <String, dynamic>{};
      for (final k in playKeys) {
        final Object? v = LargeCacheStore.isManagedKey(k)
            ? await LargeCacheStore.readString(k)
            : prefs.get(k);
        if (v != null) playMap[k] = v;
      }
      final best50Key = await _best50KeyOfActiveSlot(prefs);
      if (best50Key != null) {
        final v = prefs.get(best50Key);
        if (v != null) playMap[best50Key] = v;
      }
      final playKey = playArchiveKey(source, accountId: targetId);
      final encodedPlay = await encodeJsonInBackground(playMap);
      await LargeCacheStore.writeString(playKey, encodedPlay);

      final identityMap = <String, dynamic>{};
      for (final k in identityKeys) {
        if (RefreshDataSource.values
            .any((s) => k == s.userIdCacheKey && s.key != source)) {
          continue;
        }
        final v = prefs.get(k);
        if (v != null) identityMap[k] = v;
      }
      final identityKey = identityArchiveKey(source, accountId: targetId);
      await _requireWrite(
        prefs.setString(identityKey, json.encode(identityMap)),
      );
    } catch (e) {
      debugPrint('写账号存档失败($source): $e');
      rethrow;
    }
  }

  /// 把 [source] + [accountId] 的存档写回活动槽（覆盖）。
  static Future<void> loadArchiveIntoActiveSlot(
    String source, {
    String? accountId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    var targetId = accountId?.trim() ?? '';
    if (targetId.isEmpty) {
      final v2 = _loadV2FromPrefs(prefs);
      targetId = _pickActiveIdForSource(source, v2.accounts, v2.activeBySource);
    }
    final identityRaw = _resolveIdentityArchiveRaw(prefs, source, targetId);
    final playRaw = await _resolvePlayArchiveRaw(prefs, source, targetId);
    final decodedIdentity = (identityRaw != null && identityRaw.isNotEmpty)
        ? await decodeJsonInBackground(identityRaw)
        : null;
    final decodedPlay = (playRaw != null && playRaw.isNotEmpty)
        ? await decodeJsonInBackground(playRaw)
        : null;
    for (final decoded in [decodedIdentity, decodedPlay]) {
      if (decoded != null && decoded is! Map) {
        throw FormatException(appL10n.svcTheAccountArchiveHasAnInvalidFormat);
      }
    }
    await clearActiveSlot();
    await _applyDecodedArchive(prefs, decodedIdentity, source);
    await _applyDecodedArchive(prefs, decodedPlay, source);
  }

  static Future<void> _applyDecodedArchive(
      SharedPreferences prefs, dynamic decoded, String source) async {
    if (decoded is! Map) return;
    try {
      final writes = <Future<bool>>[];
      final largeWrites = <Future<void>>[];
      decoded.forEach((k, v) {
        final key = k.toString();
        if (!playKeys.contains(key) &&
            !identityKeys.contains(key) &&
            !key.startsWith('best50_data_')) {
          return;
        }
        if (RefreshDataSource.values
            .any((s) => key == s.userIdCacheKey && s.key != source)) {
          return;
        }
        if (v is String) {
          if (LargeCacheStore.isManagedKey(key)) {
            largeWrites.add(LargeCacheStore.writeString(key, v));
          } else {
            writes.add(prefs.setString(key, v));
          }
        } else if (v is int) {
          writes.add(prefs.setInt(key, v));
        } else if (v is bool) {
          writes.add(prefs.setBool(key, v));
        } else if (v is double) {
          writes.add(prefs.setDouble(key, v));
        }
      });
      if (largeWrites.isNotEmpty) {
        await Future.wait(largeWrites);
      }
      for (final result in await Future.wait(writes)) {
        if (!result) {
          throw AppError(
            code: 'DATA-ACCOUNT-RESTORE',
            userMessage: appL10n.svcCouldNotRestoreTheAccountArchive,
            stage: '恢复账号存档',
            source: source,
          ).asStateError();
        }
      }
    } catch (e) {
      debugPrint('读账号存档失败($source): $e');
      rethrow;
    }
  }

  /// 清空活动槽里属于账号的键；**不动** token / lastDataSource / 主题 / 曲库缓存。
  static Future<void> clearActiveSlot() async {
    final prefs = await SharedPreferences.getInstance();
    final best50Key = await _best50KeyOfActiveSlot(prefs);
    final keys = <String>[
      ...playKeys,
      ...identityKeys,
      if (best50Key != null) best50Key,
    ];
    await Future.wait([
      for (final k in keys)
        if (LargeCacheStore.isManagedKey(k))
          LargeCacheStore.remove(k)
        else
          prefs.remove(k),
    ]);
  }

  /// 稳定的本地命名空间，平台 + ID。异步任务开始时捕获，结束时不重新取。
  static Future<String> accountKey(
      {String? sourceKey, String? accountId}) async {
    final source = sourceKey ?? CurrentDataSourceNotifier.instance.value.key;
    if (source.contains('__')) return source;
    var id = accountId;
    if (id == null) {
      final prefs = await SharedPreferences.getInstance();
      final active = RefreshDataSource.fromKey(
          prefs.getString(CacheKeyConstant.lastDataSource));
      if (active.key == source) {
        final marker = prefs.getString(active.userIdCacheKey);
        id = marker?.startsWith('$source:') == true
            ? RefreshDataSource.parseUserIdMarker(marker)
            : null;
        id ??= prefs.getString(CacheKeyConstant.cachedQQ);
      } else {
        final dataSource = RefreshDataSource.tryFromKey(source);
        id = dataSource != null
            ? await activeAccountIdOf(dataSource)
            : (await loadAll())[source]?.id;
      }
    }
    return encodeAccountKey(source, id ?? '');
  }

  static Future<Map<String, dynamic>> settingsFor(
    RefreshDataSource source, {
    String? accountId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final targetId = (accountId != null && accountId.trim().isNotEmpty)
        ? accountId.trim()
        : await activeAccountIdOf(source);
    final activeSlotId = resolveActiveIdFor(prefs, source);
    if (CurrentDataSourceNotifier.instance.value == source &&
        (targetId.isEmpty || activeSlotId == targetId)) {
      return {
        CacheKeyConstant.participateRankings:
            prefs.getBool(CacheKeyConstant.participateRankings) ?? false,
        CacheKeyConstant.showNickname:
            prefs.getBool(CacheKeyConstant.showNickname) ?? false,
        CacheKeyConstant.showBriefProfile:
            prefs.getBool(CacheKeyConstant.showBriefProfile) ?? false,
      };
    }
    final raw = await _resolvePlayArchiveRaw(prefs, source.key, targetId);
    if (raw == null) return {};
    final data = await decodeJsonInBackground(raw);
    return data is Map ? Map<String, dynamic>.from(data) : {};
  }

  /// 返回指定目标账号的成绩副本；不借用其它源的活动槽，身份不符时直接终止。
  static Future<List<dynamic>> recordsForAccount(
      RefreshDataSource source, String accountId) async {
    final prefs = await SharedPreferences.getInstance();
    final active = RefreshDataSource.fromKey(
        prefs.getString(CacheKeyConstant.lastDataSource));
    String? raw;
    String? owner;
    if (active == source && resolveActiveIdFor(prefs, source) == accountId) {
      owner = resolveActiveIdFor(prefs, source);
      raw = await LargeCacheStore.readString(CacheKeyConstant.userPlayData);
    } else {
      final identityRaw =
          _resolveIdentityArchiveRaw(prefs, source.key, accountId);
      final playRaw = await _resolvePlayArchiveRaw(prefs, source.key, accountId);
      if (identityRaw != null && playRaw != null) {
        final identity = jsonDecode(identityRaw) as Map;
        final play = await decodeJsonInBackground(playRaw) as Map;
        final marker = identity[source.userIdCacheKey]?.toString();
        owner = (marker?.startsWith('${source.key}:') == true
                ? RefreshDataSource.parseUserIdMarker(marker)
                : null) ??
            identity[CacheKeyConstant.cachedQQ]?.toString();
        raw = play[CacheKeyConstant.userPlayData]?.toString();
      }
    }
    if (owner != accountId || raw == null) {
      throw AppError(
        code: 'DATA-ACCOUNT-NEED-REFRESH',
        userMessage: appL10n.svcRefreshTheTargetP0AccountSData(
            (appLocalizeLabel(source.displayName)).toString()),
        stage: '校验目标账号缓存',
        source: source.key,
        retryable: false,
      ).asStateError();
    }
    final data = await decodeJsonInBackground(raw);
    final records = data is Map ? data['records'] : null;
    if (records is! List) {
      throw AppError(
        code: 'DATA-ACCOUNT-CACHE-INVALID',
        userMessage: appL10n.svcTheP0ScoreCacheIsInvalidRefresh(
            (appLocalizeLabel(source.displayName)).toString()),
        stage: '校验目标账号成绩缓存',
        source: source.key,
      ).asStateError();
    }
    return records;
  }

  // ───────────────────────── 便捷读取（生成 meta）─────────────────────────

  /// 用当前活动槽里的值补全一个账号的元信息（刷新成功后调用）。
  static Future<AccountMeta> buildMetaFromActiveSlot(
    RefreshDataSource source, {
    String? id,
    String? nickname,
    int? rating,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final best50 = prefs.getInt('best50TotalRA') ?? 0;
    final best35 = prefs.getInt('best35TotalRA') ?? 0;
    final best15 = prefs.getInt('best15TotalRA') ?? 0;
    final resolvedId = id ?? resolveActiveIdFor(prefs, source);
    final resolvedNick = nickname ?? prefs.getString('userNickname') ?? '';
    return AccountMeta(
      source: source.key,
      id: resolvedId,
      nickname: resolvedNick,
      rating: rating ?? 0,
      best50TotalRA: best50,
      best35TotalRA: best35,
      best15TotalRA: best15,
      hasData: await LargeCacheStore.hasNonEmpty(CacheKeyConstant.userPlayData),
      updatedAt: DateTime.now().millisecondsSinceEpoch,
    );
  }

  /// 取活动槽里当前源的账号 id。
  ///
  /// 优先用按源区分的标记键（`shuiyu_user_id` / `luoxue_user_id` / `awmc_user_id`，
  /// 只会被对应源的刷新写入），避免共用的 `cachedQQ` 在异常路径下把另一个源的
  /// QQ/ID 串过来。
  static String resolveActiveIdFor(
      SharedPreferences prefs, RefreshDataSource source) {
    final marker = prefs.getString(source.userIdCacheKey);
    final value = marker?.startsWith('${source.key}:') == true
        ? RefreshDataSource.parseUserIdMarker(marker)
        : null;
    if (value != null && value.isNotEmpty) return value;
    // 兜底：只有拿不到按源标记时才用共用的 cachedQQ（仅限当前源确实是该源）
    final current = RefreshDataSource.fromKey(
        prefs.getString(CacheKeyConstant.lastDataSource));
    if (current == source) {
      return prefs.getString(CacheKeyConstant.cachedQQ) ?? '';
    }
    return '';
  }
}
