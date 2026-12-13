import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constant/CacheKeyConstant.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/DivingFishMaskStatus.dart';
import '../../utils/LoginStateNotifier.dart';
import '../../utils/SecureCredentialStore.dart';

/// 单个账号在安全存储中的凭据快照（不进明文备份）。
class AccountVaultEntry {
  final String source; // 'shuiyu' / 'luoxue' / 'awmc'
  final String id; // 水鱼 QQ / 落雪 friendCode / AWMC QQ
  final String username;
  final int updatedAt;
  final Map<String, dynamic> fish;
  final Map<String, dynamic> luoxue;
  final Map<String, dynamic> awmc;

  const AccountVaultEntry({
    required this.source,
    required this.id,
    this.username = '',
    this.updatedAt = 0,
    this.fish = const {},
    this.luoxue = const {},
    this.awmc = const {},
  });

  bool get hasShuiyuAuth =>
      ((fish['authToken'] as String?)?.isNotEmpty ?? false) ||
      ((fish['legacyJwt'] as String?)?.isNotEmpty ?? false);

  bool get hasLuoXueAuth =>
      (luoxue['accessToken'] as String?)?.isNotEmpty ?? false;

  bool get hasAwmcAuth =>
      (awmc['authToken'] as String?)?.isNotEmpty ?? false;

  bool get hasAnyCredential {
    switch (source) {
      case 'shuiyu':
        return hasShuiyuAuth ||
            ((fish['legacyImportToken'] as String?)?.isNotEmpty ?? false);
      case 'luoxue':
        return hasLuoXueAuth ||
            ((luoxue['personalApiKey'] as String?)?.isNotEmpty ?? false);
      case 'awmc':
        return hasAwmcAuth ||
            ((awmc['legacyImportToken'] as String?)?.isNotEmpty ?? false);
      default:
        return false;
    }
  }

  AccountVaultEntry copyWith({
    String? username,
    int? updatedAt,
    Map<String, dynamic>? fish,
    Map<String, dynamic>? luoxue,
    Map<String, dynamic>? awmc,
  }) {
    return AccountVaultEntry(
      source: source,
      id: id,
      username: username ?? this.username,
      updatedAt: updatedAt ?? this.updatedAt,
      fish: fish ?? this.fish,
      luoxue: luoxue ?? this.luoxue,
      awmc: awmc ?? this.awmc,
    );
  }

  Map<String, dynamic> toJson() => {
        'source': source,
        'id': id,
        'username': username,
        'updatedAt': updatedAt,
        if (fish.isNotEmpty) 'fish': fish,
        if (luoxue.isNotEmpty) 'luoxue': luoxue,
        if (awmc.isNotEmpty) 'awmc': awmc,
      };

  factory AccountVaultEntry.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic> subMap(String key) {
      final raw = json[key];
      if (raw is Map<String, dynamic>) return Map<String, dynamic>.from(raw);
      if (raw is Map) return Map<String, dynamic>.from(raw);
      return const {};
    }

    return AccountVaultEntry(
      source: json['source']?.toString() ?? '',
      id: json['id']?.toString() ?? '',
      username: json['username']?.toString() ?? '',
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      fish: subMap('fish'),
      luoxue: subMap('luoxue'),
      awmc: subMap('awmc'),
    );
  }
}

/// 按「数据源 + 账号 ID」隔离的安全凭据库。
///
/// 现有业务方依然读取单槽安全键（`fish_oauth_token`、`luoxue_access_token`、
/// `awmc_oauth_token` 等）；切换同源不同账号时，通过 [snapshotActiveSlotToVault]
/// 与 [activateIntoActiveSlot] 在分账号凭据库和活动槽之间无损切换。
class AccountCredentialVault {
  AccountCredentialVault._();

  static Future<void> _mutations = Future<void>.value();

  static Future<T> _synchronized<T>(Future<T> Function() action) {
    final next = _mutations.then((_) => action());
    _mutations = next.then<void>((_) {}, onError: (Object _) {});
    return next;
  }

  /// 与 `AccountStore.accountKey` 保持一致的稳定命名空间编码。
  static String encodeKey(String sourceKey, String accountId) {
    final normalizedId = accountId.trim();
    if (normalizedId.isEmpty) return sourceKey;
    return '${sourceKey}__${base64Url.encode(utf8.encode(normalizedId)).replaceAll('=', '')}';
  }

  static Future<Map<String, AccountVaultEntry>> _readMapUnlocked() async {
    final raw =
        await SecureCredentialStore.read(CacheKeyConstant.accountCredentialsVault);
    final result = <String, AccountVaultEntry>{};
    if (raw == null || raw.isEmpty) return result;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        decoded.forEach((k, v) {
          if (v is Map<String, dynamic>) {
            final entry = AccountVaultEntry.fromJson(v);
            if (entry.source.isNotEmpty && entry.id.isNotEmpty) {
              result[k.toString()] = entry;
            }
          } else if (v is Map) {
            final entry = AccountVaultEntry.fromJson(Map<String, dynamic>.from(v));
            if (entry.source.isNotEmpty && entry.id.isNotEmpty) {
              result[k.toString()] = entry;
            }
          }
        });
      }
    } catch (e) {
      debugPrint('[AccountVault] 读取凭据库失败: $e');
    }
    return result;
  }

  static Future<void> _writeMapUnlocked(
      Map<String, AccountVaultEntry> map) async {
    if (map.isEmpty) {
      await SecureCredentialStore.delete(
          CacheKeyConstant.accountCredentialsVault);
      return;
    }
    await SecureCredentialStore.write(
      CacheKeyConstant.accountCredentialsVault,
      jsonEncode(map.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  static Future<Map<String, AccountVaultEntry>> listAll() =>
      _synchronized(_readMapUnlocked);

  static Future<List<AccountVaultEntry>> listForSource(
      RefreshDataSource source) async {
    final all = await listAll();
    final list = all.values.where((e) => e.source == source.key).toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  static Future<AccountVaultEntry?> read(
    RefreshDataSource source,
    String accountId,
  ) async {
    final normalizedId = accountId.trim();
    if (normalizedId.isEmpty) return null;
    final all = await listAll();
    return all[encodeKey(source.key, normalizedId)];
  }

  static Future<bool> hasAccount(
    RefreshDataSource source,
    String accountId,
  ) async =>
      (await read(source, accountId)) != null;

  static Future<void> saveShuiyu({
    required String qq,
    String sub = '',
    String username = '',
    String? authToken,
    String? legacyJwt,
    String? legacyImportToken,
    bool? mask,
  }) =>
      _synchronized(() async {
        final normalizedId = qq.trim();
        if (normalizedId.isEmpty) return;
        final key = encodeKey(RefreshDataSource.shuiyu.key, normalizedId);
        final all = await _readMapUnlocked();
        final existing = all[key];
        final fishMap = Map<String, dynamic>.from(existing?.fish ?? const {});
        fishMap['qq'] = normalizedId;
        if (sub.trim().isNotEmpty) fishMap['sub'] = sub.trim();
        if (authToken != null) {
          if (authToken.trim().isEmpty) {
            fishMap.remove('authToken');
          } else {
            fishMap['authToken'] = authToken.trim();
          }
        }
        if (legacyJwt != null) {
          if (legacyJwt.trim().isEmpty) {
            fishMap.remove('legacyJwt');
          } else {
            fishMap['legacyJwt'] = legacyJwt.trim();
          }
        }
        if (legacyImportToken != null) {
          if (legacyImportToken.trim().isEmpty) {
            fishMap.remove('legacyImportToken');
          } else {
            fishMap['legacyImportToken'] = legacyImportToken.trim();
          }
        }
        if (mask != null) fishMap['mask'] = mask;
        all[key] = AccountVaultEntry(
          source: RefreshDataSource.shuiyu.key,
          id: normalizedId,
          username: username.trim().isNotEmpty
              ? username.trim()
              : (existing?.username ?? ''),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          fish: fishMap,
        );
        await _writeMapUnlocked(all);
      });

  static Future<void> saveLuoXue({
    required String friendCode,
    String nickname = '',
    String? accessToken,
    String? refreshToken,
    int? expiresAt,
    String? tokenType,
    String? personalApiKey,
  }) =>
      _synchronized(() async {
        final normalizedId = friendCode.trim();
        if (normalizedId.isEmpty) return;
        final key = encodeKey(RefreshDataSource.luoxue.key, normalizedId);
        final all = await _readMapUnlocked();
        final existing = all[key];
        final lxMap = Map<String, dynamic>.from(existing?.luoxue ?? const {});
        if (accessToken != null) {
          if (accessToken.trim().isEmpty) {
            lxMap.remove('accessToken');
          } else {
            lxMap['accessToken'] = accessToken.trim();
          }
        }
        if (refreshToken != null) {
          if (refreshToken.trim().isEmpty) {
            lxMap.remove('refreshToken');
          } else {
            lxMap['refreshToken'] = refreshToken.trim();
          }
        }
        if (expiresAt != null) lxMap['expiresAt'] = expiresAt;
        if (tokenType != null && tokenType.trim().isNotEmpty) {
          lxMap['tokenType'] = tokenType.trim();
        }
        if (personalApiKey != null) {
          if (personalApiKey.trim().isEmpty) {
            lxMap.remove('personalApiKey');
          } else {
            lxMap['personalApiKey'] = personalApiKey.trim();
          }
        }
        all[key] = AccountVaultEntry(
          source: RefreshDataSource.luoxue.key,
          id: normalizedId,
          username: nickname.trim().isNotEmpty
              ? nickname.trim()
              : (existing?.username ?? ''),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          luoxue: lxMap,
        );
        await _writeMapUnlocked(all);
      });

  static Future<void> saveAwmc({
    required String qq,
    String username = '',
    String? authToken,
    String? legacyImportToken,
  }) =>
      _synchronized(() async {
        final normalizedId = qq.trim();
        if (normalizedId.isEmpty) return;
        final key = encodeKey(RefreshDataSource.awmc.key, normalizedId);
        final all = await _readMapUnlocked();
        final existing = all[key];
        final awmcMap = Map<String, dynamic>.from(existing?.awmc ?? const {});
        awmcMap['qq'] = normalizedId;
        if (authToken != null) {
          if (authToken.trim().isEmpty) {
            awmcMap.remove('authToken');
          } else {
            awmcMap['authToken'] = authToken.trim();
          }
        }
        if (legacyImportToken != null) {
          if (legacyImportToken.trim().isEmpty) {
            awmcMap.remove('legacyImportToken');
          } else {
            awmcMap['legacyImportToken'] = legacyImportToken.trim();
          }
        }
        all[key] = AccountVaultEntry(
          source: RefreshDataSource.awmc.key,
          id: normalizedId,
          username: username.trim().isNotEmpty
              ? username.trim()
              : (existing?.username ?? ''),
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          awmc: awmcMap,
        );
        await _writeMapUnlocked(all);
      });

  static Future<void> remove(RefreshDataSource source, String accountId) =>
      _synchronized(() async {
        final normalizedId = accountId.trim();
        if (normalizedId.isEmpty) return;
        final all = await _readMapUnlocked();
        final removed = all.remove(encodeKey(source.key, normalizedId));
        if (removed != null) {
          await _writeMapUnlocked(all);
        }
      });

  /// 把当前活动槽里属于 [source] + [accountId] 的最新凭据回写到 Vault（保留新轮换的令牌）。
  static Future<void> snapshotActiveSlotToVault(
    RefreshDataSource source,
    String accountId,
  ) =>
      _synchronized(() async {
        final normalizedId = accountId.trim();
        if (normalizedId.isEmpty) return;
        final prefs = await SharedPreferences.getInstance();
        final all = await _readMapUnlocked();
        final key = encodeKey(source.key, normalizedId);
        final existing = all[key];

        switch (source) {
          case RefreshDataSource.shuiyu:
            final verifiedQq =
                (await SecureCredentialStore.read(
                        CacheKeyConstant.fishOAuthVerifiedQq))
                    ?.trim() ??
                '';
            final bindQq =
                prefs.getString(CacheKeyConstant.probeDivingFishBindQQ)?.trim() ??
                    '';
            final activeId = verifiedQq.isNotEmpty ? verifiedQq : bindQq;
            if (activeId.isNotEmpty && activeId != normalizedId) return;
            final authToken =
                (await SecureCredentialStore.read(CacheKeyConstant.fishOAuthToken))
                        ?.trim() ??
                    '';
            final legacyJwt =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.probeDivingFishToken))
                        ?.trim() ??
                    '';
            final legacyImport =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.probeDivingFishImportToken))
                        ?.trim() ??
                    '';
            final mask = prefs.getBool(CacheKeyConstant.probeDivingFishMask);
            if (authToken.isEmpty &&
                legacyJwt.isEmpty &&
                legacyImport.isEmpty &&
                existing == null) {
              return;
            }
            final nextFish = Map<String, dynamic>.from(existing?.fish ?? const {});
            nextFish['qq'] = normalizedId;
            if (authToken.isNotEmpty) nextFish['authToken'] = authToken;
            if (legacyJwt.isNotEmpty) nextFish['legacyJwt'] = legacyJwt;
            if (legacyImport.isNotEmpty) {
              nextFish['legacyImportToken'] = legacyImport;
            }
            if (mask != null) nextFish['mask'] = mask;
            all[key] = AccountVaultEntry(
              source: source.key,
              id: normalizedId,
              username: existing?.username ?? '',
              updatedAt: DateTime.now().millisecondsSinceEpoch,
              fish: nextFish,
            );
            await _writeMapUnlocked(all);
            break;

          case RefreshDataSource.luoxue:
            final accessToken =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.luoxueAccessToken))
                        ?.trim() ??
                    '';
            final refreshToken =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.luoxueRefreshToken))
                        ?.trim() ??
                    '';
            final expiresAt = prefs.getInt(CacheKeyConstant.luoxueExpiresAt);
            final tokenType =
                prefs.getString(CacheKeyConstant.luoxueTokenType)?.trim();
            final personalKey =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.probeLxnsImportToken))
                        ?.trim() ??
                    '';
            if (accessToken.isEmpty &&
                refreshToken.isEmpty &&
                personalKey.isEmpty &&
                existing == null) {
              return;
            }
            final nextLx =
                Map<String, dynamic>.from(existing?.luoxue ?? const {});
            if (accessToken.isNotEmpty) nextLx['accessToken'] = accessToken;
            if (refreshToken.isNotEmpty) nextLx['refreshToken'] = refreshToken;
            if (expiresAt != null) nextLx['expiresAt'] = expiresAt;
            if (tokenType != null && tokenType.isNotEmpty) {
              nextLx['tokenType'] = tokenType;
            }
            if (personalKey.isNotEmpty) nextLx['personalApiKey'] = personalKey;
            all[key] = AccountVaultEntry(
              source: source.key,
              id: normalizedId,
              username: existing?.username ?? '',
              updatedAt: DateTime.now().millisecondsSinceEpoch,
              luoxue: nextLx,
            );
            await _writeMapUnlocked(all);
            break;

          case RefreshDataSource.awmc:
            final verifiedQq =
                (await SecureCredentialStore.read(
                        CacheKeyConstant.awmcOAuthVerifiedQq))
                    ?.trim() ??
                '';
            final lookupQq =
                prefs.getString(CacheKeyConstant.awmcLookupQQ)?.trim() ?? '';
            final activeId = verifiedQq.isNotEmpty ? verifiedQq : lookupQq;
            if (activeId.isNotEmpty && activeId != normalizedId) return;
            final authToken =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.awmcOAuthToken))
                        ?.trim() ??
                    '';
            final legacyImport =
                (await SecureCredentialStore.read(
                            CacheKeyConstant.awmcNetImportToken))
                        ?.trim() ??
                    '';
            if (authToken.isEmpty &&
                legacyImport.isEmpty &&
                existing == null) {
              return;
            }
            final nextAwmc =
                Map<String, dynamic>.from(existing?.awmc ?? const {});
            nextAwmc['qq'] = normalizedId;
            if (authToken.isNotEmpty) nextAwmc['authToken'] = authToken;
            if (legacyImport.isNotEmpty) {
              nextAwmc['legacyImportToken'] = legacyImport;
            }
            all[key] = AccountVaultEntry(
              source: source.key,
              id: normalizedId,
              username: existing?.username ?? '',
              updatedAt: DateTime.now().millisecondsSinceEpoch,
              awmc: nextAwmc,
            );
            await _writeMapUnlocked(all);
            break;
        }
      });

  /// 将 Vault 中 [source] + [accountId] 的凭据激活到单槽全局键。
  /// 当 Vault 存在对应条目时，完整替换为该账号的凭据；不存在且 [clearIfMissing] 为真时清空活动槽凭据。
  static Future<void> activateIntoActiveSlot(
    RefreshDataSource source,
    String accountId, {
    bool clearIfMissing = false,
  }) =>
      _synchronized(() async {
        final normalizedId = accountId.trim();
        final prefs = await SharedPreferences.getInstance();
        final all = await _readMapUnlocked();
        final entry = normalizedId.isEmpty
            ? null
            : all[encodeKey(source.key, normalizedId)];
        if (entry == null && !clearIfMissing) {
          if (source == RefreshDataSource.awmc && normalizedId.isNotEmpty) {
            await prefs.setString(CacheKeyConstant.awmcLookupQQ, normalizedId);
            await prefs.setString(CacheKeyConstant.awmcNetSyncQQ, normalizedId);
          } else if (source == RefreshDataSource.shuiyu &&
              normalizedId.isNotEmpty) {
            await prefs.setString(
                CacheKeyConstant.probeDivingFishBindQQ, normalizedId);
          }
          return;
        }

        switch (source) {
          case RefreshDataSource.shuiyu:
            final fish = entry?.fish ?? const <String, dynamic>{};
            final authToken = (fish['authToken'] as String?)?.trim() ?? '';
            final legacyJwt = (fish['legacyJwt'] as String?)?.trim() ?? '';
            final legacyImport =
                (fish['legacyImportToken'] as String?)?.trim() ?? '';
            final mask = fish['mask'] as bool?;

            if (authToken.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.fishOAuthToken, authToken);
              await SecureCredentialStore.write(
                  CacheKeyConstant.fishOAuthVerifiedQq, normalizedId);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.fishOAuthToken);
              await SecureCredentialStore.delete(
                  CacheKeyConstant.fishOAuthVerifiedQq);
            }
            if (legacyJwt.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.probeDivingFishToken, legacyJwt);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.probeDivingFishToken);
            }
            if (legacyImport.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.probeDivingFishImportToken, legacyImport);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.probeDivingFishImportToken);
            }
            if (normalizedId.isNotEmpty) {
              await prefs.setString(
                  CacheKeyConstant.probeDivingFishBindQQ, normalizedId);
            } else {
              await prefs.remove(CacheKeyConstant.probeDivingFishBindQQ);
            }
            if (mask != null) {
              await prefs.setBool(CacheKeyConstant.probeDivingFishMask, mask);
            } else {
              await prefs.remove(CacheKeyConstant.probeDivingFishMask);
            }
            await DivingFishMaskStatus.instance.reload();
            LoginStateNotifier.setLoggedIn(
                authToken.isNotEmpty || legacyJwt.isNotEmpty);
            break;

          case RefreshDataSource.luoxue:
            final lx = entry?.luoxue ?? const <String, dynamic>{};
            final access = (lx['accessToken'] as String?)?.trim() ?? '';
            final refresh = (lx['refreshToken'] as String?)?.trim() ?? '';
            final expiresAt = lx['expiresAt'] as int?;
            final tokenType = (lx['tokenType'] as String?)?.trim() ?? '';
            final personalKey =
                (lx['personalApiKey'] as String?)?.trim() ?? '';

            if (access.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.luoxueAccessToken, access);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.luoxueAccessToken);
            }
            if (refresh.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.luoxueRefreshToken, refresh);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.luoxueRefreshToken);
            }
            if (expiresAt != null) {
              await prefs.setInt(CacheKeyConstant.luoxueExpiresAt, expiresAt);
            } else {
              await prefs.remove(CacheKeyConstant.luoxueExpiresAt);
            }
            if (tokenType.isNotEmpty) {
              await prefs.setString(
                  CacheKeyConstant.luoxueTokenType, tokenType);
            } else {
              await prefs.remove(CacheKeyConstant.luoxueTokenType);
            }
            if (personalKey.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.probeLxnsImportToken, personalKey);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.probeLxnsImportToken);
            }
            break;

          case RefreshDataSource.awmc:
            final awmc = entry?.awmc ?? const <String, dynamic>{};
            final authToken = (awmc['authToken'] as String?)?.trim() ?? '';
            final legacyImport =
                (awmc['legacyImportToken'] as String?)?.trim() ?? '';

            if (authToken.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.awmcOAuthToken, authToken);
              await SecureCredentialStore.write(
                  CacheKeyConstant.awmcOAuthVerifiedQq, normalizedId);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.awmcOAuthToken);
              await SecureCredentialStore.delete(
                  CacheKeyConstant.awmcOAuthVerifiedQq);
            }
            if (legacyImport.isNotEmpty) {
              await SecureCredentialStore.write(
                  CacheKeyConstant.awmcNetImportToken, legacyImport);
            } else {
              await SecureCredentialStore.delete(
                  CacheKeyConstant.awmcNetImportToken);
            }
            if (normalizedId.isNotEmpty) {
              await prefs.setString(
                  CacheKeyConstant.awmcLookupQQ, normalizedId);
              await prefs.setString(
                  CacheKeyConstant.awmcNetSyncQQ, normalizedId);
            } else {
              await prefs.remove(CacheKeyConstant.awmcLookupQQ);
              await prefs.remove(CacheKeyConstant.awmcNetSyncQQ);
            }
            break;
        }
      });

  static Future<void> clearSourceActiveSlot(RefreshDataSource source) =>
      activateIntoActiveSlot(source, '', clearIfMissing: true);
}
