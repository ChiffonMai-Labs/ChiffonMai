import 'dart:collection';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'AwmcQuickIdentityStore.dart';
import 'CabinetSection.dart';
import '../../l10n/AppMessages.dart';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../entity/AWMC/AwmcCabinetAppearance.dart';
import '../../utils/ApiClient.dart';
import '../../utils/SecureCredentialStore.dart';
import '../Community/CommunityAvatarStore.dart';

typedef AwmcOwnedItem = ({String id, String kind, String name, String? slug});
typedef AwmcPlayRegion = ({String name, int? count});

/// 已同步持有的收藏品快照（按收藏品目录类型索引 ID）。
class AwmcOwnedCollectionSnapshot {
  final Map<String, Set<int>> idsByType;
  final int updatedAtMs;

  const AwmcOwnedCollectionSnapshot({
    required this.idsByType,
    required this.updatedAtMs,
  });

  bool supportsType(String collectionType) =>
      AwmcCabinetData.trackableCollectionTypes.contains(collectionType);

  bool contains(String collectionType, int id) =>
      idsByType[collectionType]?.contains(id) ?? false;
}

/// 合并「已拥有收藏品」与「机台当前装备」后的搭档持有快照。
///
/// 若机台当前装备了某个搭档，即使 `item-list` 尚未同步或未包含该 ID，也自动并入已拥有集合。
class AwmcPartnerOwnershipState {
  final Set<int> ownedPartnerIds;
  final int? equippedPartnerId;
  final bool hasOwnedItemsCache;
  final bool hasCabinetAppearanceCache;
  final int? itemsUpdatedAtMs;
  final int? appearanceUpdatedAtMs;

  const AwmcPartnerOwnershipState({
    required this.ownedPartnerIds,
    this.equippedPartnerId,
    required this.hasOwnedItemsCache,
    required this.hasCabinetAppearanceCache,
    this.itemsUpdatedAtMs,
    this.appearanceUpdatedAtMs,
  });

  const AwmcPartnerOwnershipState.empty()
      : ownedPartnerIds = const <int>{},
        equippedPartnerId = null,
        hasOwnedItemsCache = false,
        hasCabinetAppearanceCache = false,
        itemsUpdatedAtMs = null,
        appearanceUpdatedAtMs = null;

  bool get hasAnyData => hasOwnedItemsCache || equippedPartnerId != null;

  bool isOwned(int? partnerId) =>
      partnerId != null && partnerId > 0 && ownedPartnerIds.contains(partnerId);

  bool isEquipped(int? partnerId) =>
      partnerId != null &&
      partnerId > 0 &&
      equippedPartnerId == partnerId;
}

class AwmcCabinetData {
  static const _provinces = {
    '11': '北京',
    '12': '天津',
    '13': '河北',
    '14': '山西',
    '15': '内蒙古',
    '21': '辽宁',
    '22': '吉林',
    '23': '黑龙江',
    '31': '上海',
    '32': '江苏',
    '33': '浙江',
    '34': '安徽',
    '35': '福建',
    '36': '江西',
    '37': '山东',
    '41': '河南',
    '42': '湖北',
    '43': '湖南',
    '44': '广东',
    '45': '广西',
    '46': '海南',
    '50': '重庆',
    '51': '四川',
    '52': '贵州',
    '53': '云南',
    '54': '西藏',
    '61': '陕西',
    '62': '甘肃',
    '63': '青海',
    '64': '宁夏',
    '65': '新疆',
    '71': '台湾',
    '81': '香港',
    '82': '澳门',
  };

  static final _slug = RegExp(r'^[A-Za-z0-9_-]{1,120}$');
  static const _cachePrefix = 'awmc-collection-upstream:';
  static const _cacheLifetime = Duration(days: 7);
  static const _checkWindow = Duration(milliseconds: 60150);
  static final _recentChecks = Queue<DateTime>();

  /// 收藏品 slug 前缀与本地目录类型键的映射。
  static const Map<String, String> collectionTypeBySlugPrefix = {
    'plate': 'plates',
    'title': 'trophies',
    'icon': 'icons',
    'frame': 'frames',
    'partner': 'partners',
  };

  /// 支持追踪持有状态的收藏品类型（对应 `/v1/user/item-list` 的有效类别）。
  static const Set<String> trackableCollectionTypes = {
    'plates',
    'trophies',
    'icons',
    'frames',
    'partners',
  };

  /// 本地已持有道具缓存变更版本号，供收藏品查询与详情页实时刷新。
  static final ValueNotifier<int> ownedItemsRevision = ValueNotifier<int>(0);

  /// 机台当前装扮缓存变更版本号，供动态立绘、收藏品页与首页看板实时刷新。
  static final ValueNotifier<int> cabinetAppearanceRevision =
      ValueNotifier<int>(0);

  /// 根据道具 slug 解析对应的收藏品目录类型，无法映射返回 null。
  static String? collectionTypeForSlug(String? slug) {
    if (slug == null || slug.isEmpty) return null;
    final prefix = slug.split('-').first;
    return collectionTypeBySlugPrefix[prefix];
  }

  /// 根据 maimai DX `itemKind` 数值解析对应的收藏品目录类型（兼容礼物拆解后的内层类型）。
  static String? collectionTypeForItemKind(int kind) => switch (kind) {
        1 => 'plates',
        2 => 'trophies',
        3 => 'icons',
        9 => 'travelBuddies',
        10 => 'partners',
        11 => 'frames',
        _ => null,
      };

  /// 解析机台配布礼物 ID（格式为 `innerKind * 1000000 + innerId`），无法拆解返回 null。
  static ({int innerKind, int innerId})? decodePresentItemId(int presentId) {
    if (presentId < 1000000) return null;
    final innerKind = presentId ~/ 1000000;
    final innerId = presentId % 1000000;
    if (innerId <= 0) return null;
    const supportedInnerKinds = {1, 2, 3, 5, 6, 7, 9, 10, 11, 12, 14};
    if (!supportedInnerKinds.contains(innerKind)) return null;
    return (innerKind: innerKind, innerId: innerId);
  }

  /// 解析万花筒钥匙 ID（兼容 `1..10` 与 `10001..10010`）对应的钥匙名称、门配色与预览图。
  static ({
    String name,
    String subtitle,
    String gateColor,
    String gateTitle,
    String? assetPath,
    int accentArgb,
  })? resolveKaleidxScopeKey(int id) {
    final idx = id >= 10001 && id <= 10010 ? id - 10000 : id;
    return switch (idx) {
      1 => (
          name: '青之扉钥匙',
          subtitle: '蓝色之门 · KALEIDXSCOPE',
          gateColor: 'blue',
          gateTitle: '青の扉（蓝色之门）',
          assetPath: 'assets/kaleidxscope/blue.webp',
          accentArgb: 0xFF2196F3,
        ),
      2 => (
          name: '白之扉钥匙',
          subtitle: '白色之门 · KALEIDXSCOPE',
          gateColor: 'white',
          gateTitle: '白の扉（白色之门）',
          assetPath: 'assets/kaleidxscope/white.webp',
          accentArgb: 0xFF78909C,
        ),
      3 => (
          name: '紫之扉钥匙',
          subtitle: '紫色之门 · KALEIDXSCOPE',
          gateColor: 'purple',
          gateTitle: '紫の扉（紫色之门）',
          assetPath: 'assets/kaleidxscope/purple.webp',
          accentArgb: 0xFF9C27B0,
        ),
      4 => (
          name: '黑之扉钥匙',
          subtitle: '黑色之门 · KALEIDXSCOPE',
          gateColor: 'black',
          gateTitle: '黑の扉（黑色之门）',
          assetPath: 'assets/kaleidxscope/black.webp',
          accentArgb: 0xFF455A64,
        ),
      5 => (
          name: '黄之扉钥匙',
          subtitle: '黄色之门 · KALEIDXSCOPE',
          gateColor: 'yellow',
          gateTitle: '黄の扉（黄色之门）',
          assetPath: 'assets/kaleidxscope/yellow.webp',
          accentArgb: 0xFFF9A825,
        ),
      6 => (
          name: '红之扉钥匙',
          subtitle: '红色之门 · KALEIDXSCOPE',
          gateColor: 'red',
          gateTitle: '赤の扉（红色之门）',
          assetPath: 'assets/kaleidxscope/red.webp',
          accentArgb: 0xFFE53935,
        ),
      7 => (
          name: '棱镜塔钥匙',
          subtitle: '07 棱镜塔 · KALEIDXSCOPE',
          gateColor: 'prism',
          gateTitle: '07 棱镜塔',
          assetPath: 'assets/kaleidxscope/prism.webp',
          accentArgb: 0xFF00ACC1,
        ),
      8 => (
          name: '乱码之门钥匙',
          subtitle: '08 乱码之门 · ERROR',
          gateColor: 'error',
          gateTitle: '08 乱码之门 · ERROR',
          assetPath: null,
          accentArgb: 0xFFD32F2F,
        ),
      9 => (
          name: '希望之门钥匙',
          subtitle: '09 希望之门 · KALEIDXSCOPE',
          gateColor: 'hope',
          gateTitle: '09 希望之门',
          assetPath: 'assets/kaleidxscope/hope.webp',
          accentArgb: 0xFF26A69A,
        ),
      10 => (
          name: '最终相钥匙',
          subtitle: '10 最终相 · KALEIDXSCOPE',
          gateColor: 'final',
          gateTitle: '10 最终相 · KALEIDXSCOPE',
          assetPath: 'assets/kaleidxscope/final.webp',
          accentArgb: 0xFF5C6BC0,
        ),
      _ => null,
    };
  }

  /// 解析功能票券 ID 对应的名称、倍率角标、说明与主题色。
  static ({String name, String badge, String description, int accentArgb})
      resolveTicketInfo(int id) {
    return switch (id) {
      10001 => (
          name: '活动 1.5 倍区域前进票',
          badge: '1.5×',
          description: '区域前进 150%',
          accentArgb: 0xFF29B6F6,
        ),
      10002 => (
          name: '活动 2 倍区域前进票',
          badge: '2×',
          description: '区域前进 200%',
          accentArgb: 0xFF66BB6A,
        ),
      10003 => (
          name: '活动 3 倍区域前进票',
          badge: '3×',
          description: '区域前进 300%',
          accentArgb: 0xFFFFA726,
        ),
      10004 => (
          name: '活动 4 倍区域前进票',
          badge: '4×',
          description: '区域前进 400%',
          accentArgb: 0xFFFF7043,
        ),
      10005 => (
          name: '活动 5 倍区域前进票',
          badge: '5×',
          description: '区域前进 500%',
          accentArgb: 0xFFEF5350,
        ),
      11001 => (
          name: '免费 1.5 倍区域前进票',
          badge: '1.5×',
          description: '免费功能票 · 区域前进 150%',
          accentArgb: 0xFF29B6F6,
        ),
      11002 => (
          name: '免费 2 倍区域前进票',
          badge: '2×',
          description: '免费功能票 · 区域前进 200%',
          accentArgb: 0xFF66BB6A,
        ),
      11003 => (
          name: '免费 3 倍区域前进票',
          badge: '3×',
          description: '免费功能票 · 区域前进 300%',
          accentArgb: 0xFFFFA726,
        ),
      11005 => (
          name: '免费 5 倍区域前进票',
          badge: '5×',
          description: '免费功能票 · 区域前进 500%',
          accentArgb: 0xFFEF5350,
        ),
      2 || 20001 || 20002 => (
          name: '2 倍区域前进票',
          badge: '2×',
          description: '区域前进 200%',
          accentArgb: 0xFF66BB6A,
        ),
      3 || 20003 => (
          name: '3 倍区域前进票',
          badge: '3×',
          description: '区域前进 300%',
          accentArgb: 0xFFFFA726,
        ),
      5 || 20005 => (
          name: '5 倍区域前进票',
          badge: '5×',
          description: '区域前进 500%',
          accentArgb: 0xFFEF5350,
        ),
      30001 => (
          name: '商店 / 联动功能票',
          badge: 'SP',
          description: '联动或商店兑换票券',
          accentArgb: 0xFFAB47BC,
        ),
      30002 => (
          name: '旅行伙伴等级 5 倍票',
          badge: '5×',
          description: '旅行伙伴经验 500%',
          accentArgb: 0xFFEC407A,
        ),
      50001 => (
          name: '周常功能票',
          badge: 'WK',
          description: '每周商店兑换票券',
          accentArgb: 0xFF5C6BC0,
        ),
      60001 => (
          name: '角色育成功能票',
          badge: 'CH',
          description: '旅行伙伴育成加成票',
          accentArgb: 0xFFEC407A,
        ),
      _ when id >= 10000 && id < 11000 => (
          name: '活动功能票',
          badge: 'EV',
          description: '活动配布功能票券',
          accentArgb: 0xFF29B6F6,
        ),
      _ when id >= 11000 && id < 12000 => (
          name: '免费功能票',
          badge: 'FR',
          description: '免费分发功能票券',
          accentArgb: 0xFF26A69A,
        ),
      _ when id >= 20000 && id < 30000 => (
          name: '区域前进功能票',
          badge: 'GO',
          description: '区域前进倍率票券',
          accentArgb: 0xFF66BB6A,
        ),
      _ when id >= 30000 && id < 40000 => (
          name: '联动 / 商店功能票',
          badge: 'SP',
          description: '联动或商店兑换票券',
          accentArgb: 0xFFAB47BC,
        ),
      _ when id >= 50000 && id < 60000 => (
          name: '周常功能票',
          badge: 'WK',
          description: '每周商店兑换票券',
          accentArgb: 0xFF5C6BC0,
        ),
      _ when id >= 60000 && id < 70000 => (
          name: '伙伴育成功能票',
          badge: 'CH',
          description: '旅行伙伴育成加成票',
          accentArgb: 0xFFEC407A,
        ),
      _ => (
          name: '功能票券',
          badge: 'TK',
          description: '机台消耗型功能票券',
          accentArgb: 0xFF78909C,
        ),
    };
  }

  static const _collectionItemKinds = <int, ({String label, String? slugPrefix})>{
    1: (label: '姓名框', slugPrefix: 'plate'),
    2: (label: '称号', slugPrefix: 'title'),
    3: (label: '头像', slugPrefix: 'icon'),
    4: (label: '礼物', slugPrefix: null),
    5: (label: '乐曲解锁', slugPrefix: null),
    6: (label: 'MASTER 解锁', slugPrefix: null),
    7: (label: 'Re:MASTER 解锁', slugPrefix: null),
    8: (label: '活动道具', slugPrefix: null),
    10: (label: '搭档', slugPrefix: 'partner'),
    11: (label: '背景', slugPrefix: 'frame'),
    12: (label: '票券', slugPrefix: null),
    14: (label: '万花筒钥匙', slugPrefix: null),
  };

  static List<AwmcOwnedItem> ownedItems(Object? source) {
    final data = _unwrap(source);
    final rawRows = <Map>[];
    if (data is List) {
      rawRows.addAll(data.whereType<Map>());
    } else if (data is Map) {
      final direct = data['userItemList'] ?? data['itemList'] ?? data['items'];
      if (direct is List) {
        rawRows.addAll(direct.whereType<Map>());
      } else {
        for (final value in data.values) {
          if (value is Map && value['userItemList'] is List) {
            rawRows.addAll((value['userItemList'] as List).whereType<Map>());
          }
        }
      }
    }
    if (rawRows.isEmpty) return const [];

    final items = <(String, String), ({AwmcOwnedItem item, int? kindNum, int? idNum})>{};
    for (final row in rawRows) {
      if (row['isValid'] == false) continue;
      final id = _string(row['itemId'] ?? row['gameId'] ?? row['id']);
      if (id.isEmpty) continue;
      final rawKind = _string(row['itemKind'] ?? row['type']);
      final kindNum = int.tryParse(rawKind);
      final mapped = kindNum == null ? null : _collectionItemKinds[kindNum];
      final kindLabel = mapped?.label ?? rawKind;

      final explicitSlug = _string(row['slug']);
      String? slug = _slug.hasMatch(explicitSlug) ? explicitSlug : null;
      if (slug == null && mapped?.slugPrefix != null) {
        final candidate = '${mapped!.slugPrefix}-$id';
        if (_slug.hasMatch(candidate)) slug = candidate;
      }

      items[(rawKind, id)] = (
        item: (
          id: id,
          kind: kindLabel,
          name: _string(row['name'] ?? row['itemName']),
          slug: slug,
        ),
        kindNum: kindNum,
        idNum: int.tryParse(id),
      );
    }

    final sorted = items.values.toList()
      ..sort((a, b) {
        final aHasSlug = a.item.slug != null;
        final bHasSlug = b.item.slug != null;
        if (aHasSlug != bHasSlug) return aHasSlug ? -1 : 1;
        if (a.kindNum != null && b.kindNum != null && a.kindNum != b.kindNum) {
          return a.kindNum!.compareTo(b.kindNum!);
        }
        if (a.idNum != null && b.idNum != null && a.idNum != b.idNum) {
          return a.idNum!.compareTo(b.idNum!);
        }
        return 0;
      });
    return [for (final entry in sorted) entry.item];
  }

  static const _wahlapRegions = <int, String>{
    1: '北京',
    2: '重庆',
    3: '上海',
    4: '天津',
    5: '安徽',
    6: '福建',
    7: '甘肃',
    8: '广东',
    9: '贵州',
    10: '海南',
    11: '河北',
    12: '黑龙江',
    13: '河南',
    14: '湖北',
    15: '湖南',
    16: '江苏',
    17: '江西',
    18: '吉林',
    19: '辽宁',
    20: '青海',
    21: '陕西',
    22: '山东',
    23: '山西',
    24: '四川',
    26: '云南',
    27: '浙江',
    28: '广西',
    29: '内蒙古',
    30: '宁夏',
    31: '新疆',
    32: '西藏',
  };

  static List<AwmcPlayRegion> regions(Object? source) {
    final data = _unwrap(source);
    final rows = data is List
        ? data
        : data is Map
            ? data['userRegionList'] ?? data['regionList'] ?? data['regions']
            : null;
    if (rows is! List) return const [];
    final regions = <AwmcPlayRegion>[];
    for (final row in rows.whereType<Map>()) {
      var name =
          _string(row['regionName'] ?? row['provinceName'] ?? row['name']);
      final province = _string(row['provinceCode']);
      if (name.isEmpty && (province.length == 2 || province.length == 6)) {
        name = _provinces[province.substring(0, 2)] ?? '';
      }
      if (name.isEmpty) {
        final rawRegionId = _string(row['regionId']);
        if (rawRegionId.isNotEmpty) {
          final id = int.tryParse(rawRegionId);
          name = (id != null ? _wahlapRegions[id] : null) ?? '地区 #$rawRegionId';
        }
      }
      if (name.isEmpty) name = province;
      if (name.isEmpty) continue;
      final count = int.tryParse(
          '${row['playCount'] ?? row['visitCount'] ?? row['playNum']}');
      regions
          .add((name: name, count: count != null && count >= 0 ? count : null));
    }
    return regions..sort((a, b) => (b.count ?? -1).compareTo(a.count ?? -1));
  }

  static ({String name, String rating, String playCount}) preview(
      Object? source) {
    final data = _unwrap(source);
    Object? row = data is Map ? data['userData'] ?? data['user'] ?? data : data;
    if (row is List) row = row.firstOrNull;
    if (row is! Map) return (name: '', rating: '', playCount: '');
    return (
      name: _string(row['userName'] ?? row['nickname']),
      rating: _string(row['playerRating'] ?? row['rating']),
      playCount: _string(row['playCount']),
    );
  }

  static Future<Map<String, bool>> checkVisible(
    Iterable<String> slugs, {
    required bool Function() isActive,
  }) async {
    final page = slugs.where(_slug.hasMatch).toSet().take(24).toList();
    final result = <String, bool>{};
    final prefs = await SharedPreferences.getInstance();
    for (var start = 0; start < page.length && isActive(); start += 2) {
      final pairs = await Future.wait(
        page.skip(start).take(2).map((slug) => _check(slug, prefs, isActive)),
      );
      for (final (slug, exists) in pairs) {
        if (exists != null) result[slug] = exists;
      }
    }
    return result;
  }

  static Future<(String, bool?)> _check(
      String slug, SharedPreferences prefs, bool Function() isActive) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final key = '$_cachePrefix$slug';
    final cached = prefs.getString(key)?.split(':');
    if (cached != null && cached.length == 2) {
      final expiry = int.tryParse(cached[0]);
      if (expiry != null && expiry > now) return (slug, cached[1] == '1');
    }
    try {
      if (!await _claimCheckSlot(isActive)) return (slug, null);
      final response = await ApiClient.get(_collectionUrl('upstream', slug));
      if (response.headers['x-chiffonmai-collection-proxy'] != '1') {
        return (slug, null);
      }
      final bool? exists;
      if (response.statusCode == 404) {
        exists = false;
      } else if (response.statusCode == 200) {
        final data = _unwrap(jsonDecode(utf8.decode(response.bodyBytes)));
        exists = data is Map && data['exists'] is bool
            ? data['exists'] as bool
            : null;
      } else {
        exists = null;
      }
      if (exists != null) {
        await prefs.setString(
            key, '${now + _cacheLifetime.inMilliseconds}:${exists ? 1 : 0}');
      }
      return (slug, exists);
    } on Exception {
      return (slug, null);
    }
  }

  static Future<bool> _claimCheckSlot(bool Function() isActive) async {
    while (isActive()) {
      final now = DateTime.now();
      while (_recentChecks.isNotEmpty &&
          now.difference(_recentChecks.first) >= _checkWindow) {
        _recentChecks.removeFirst();
      }
      if (_recentChecks.length < 30) {
        _recentChecks.add(now);
        return true;
      }
      await Future<void>.delayed(
          _recentChecks.first.add(_checkWindow).difference(now));
    }
    return false;
  }

  static Future<({String title, String description})?> item(String slug) async {
    if (!_slug.hasMatch(slug)) return null;
    final response = await ApiClient.get(_collectionUrl('item', slug));
    if (response.statusCode != 200) return null;
    var data = _unwrap(jsonDecode(utf8.decode(response.bodyBytes)));
    if (data is Map && data['item'] is Map) data = data['item'];
    if (data is! Map) return null;
    final title = _string(data['name'] ?? data['title']);
    if (title.isEmpty) return null;
    return (title: title, description: _string(data['description']));
  }

  static Uri _collectionUrl(String mode, String slug) => Uri.parse(
      '${ApiUrls.BackendBaseUrl}/api/awmc/api/collection/$mode/$slug');

  static Object? _unwrap(Object? value) =>
      value is Map && value['data'] != null ? value['data'] : value;

  static String _string(Object? value) =>
      value is String || value is num ? value.toString().trim() : '';

  /// 读取本地持久化缓存的游玩地区数据（无过期时间）。
  static Future<({Object? data, int updatedAtMs})?> loadCachedRegions() =>
      _loadCabinetCache(CacheKeyConstant.awmcCabinetRegionsCache);

  /// 读取本地持久化缓存的已拥有道具数据（无过期时间）。
  static Future<({Object? data, int updatedAtMs})?> loadCachedOwnedItems() =>
      _loadCabinetCache(CacheKeyConstant.awmcCabinetItemsCache);

  /// 读取本地缓存并构建按收藏品类型分组的已持有 ID 快照；未同步过返回 null。
  static Future<AwmcOwnedCollectionSnapshot?>
      loadOwnedCollectionSnapshot() async {
    final cached = await loadCachedOwnedItems();
    if (cached == null) return null;
    final idsByType = <String, Set<int>>{
      for (final type in trackableCollectionTypes) type: <int>{},
    };
    for (final item in ownedItems(cached.data)) {
      final collectionType = collectionTypeForSlug(item.slug);
      final id = int.tryParse(item.id);
      if (collectionType != null && id != null) {
        idsByType[collectionType]?.add(id);
      }
    }
    return AwmcOwnedCollectionSnapshot(
      idsByType: idsByType,
      updatedAtMs: cached.updatedAtMs,
    );
  }

  /// 持久化保存游玩地区查询结果（无过期时间），成功时返回写入时间戳。
  static Future<int?> saveCachedRegions(Object? data) =>
      _saveCabinetCache(CacheKeyConstant.awmcCabinetRegionsCache, data);

  /// 持久化保存已拥有道具查询结果（无过期时间），成功时返回写入时间戳。
  static Future<int?> saveCachedOwnedItems(Object? data) async {
    // 查询结果为空或未能解析时，保留已有收藏品和更新时间。
    if (ownedItems(data).isEmpty) return null;
    final savedAt =
        await _saveCabinetCache(CacheKeyConstant.awmcCabinetItemsCache, data);
    if (savedAt != null) {
      ownedItemsRevision.value++;
    }
    return savedAt;
  }

  /// 保存最近一次读取到的机台当前装备装扮（按 playerId 隔离，最多保留 10 个账号）。
  static Future<int?> saveCachedCabinetAppearance(
    AwmcCabinetAppearance appearance, {
    String? playerId,
  }) async {
    if (!appearance.hasImportableChoices) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final existing = _readAppearanceEnvelope(prefs);
      final byPlayer = Map<String, dynamic>.from(
        existing['byPlayer'] is Map ? existing['byPlayer'] as Map : const {},
      );
      final trimmedPlayerId = playerId?.trim() ?? '';
      final entry = <String, dynamic>{
        'updatedAtMs': nowMs,
        'appearance': appearance.toJson(),
      };
      if (trimmedPlayerId.isNotEmpty) {
        byPlayer[trimmedPlayerId] = entry;
        if (byPlayer.length > 10) {
          final sortedKeys = byPlayer.keys.toList()
            ..sort((a, b) {
              final at = (byPlayer[a] as Map?)?['updatedAtMs'];
              final bt = (byPlayer[b] as Map?)?['updatedAtMs'];
              final am = at is num ? at.toInt() : 0;
              final bm = bt is num ? bt.toInt() : 0;
              return bm.compareTo(am);
            });
          for (final oldKey in sortedKeys.skip(10)) {
            byPlayer.remove(oldKey);
          }
        }
      }
      final payload = jsonEncode(<String, dynamic>{
        'version': 1,
        'byPlayer': byPlayer,
        'latest': <String, dynamic>{
          if (trimmedPlayerId.isNotEmpty) 'playerId': trimmedPlayerId,
          'updatedAtMs': nowMs,
          'appearance': appearance.toJson(),
        },
      });
      if (!await prefs.setString(
        CacheKeyConstant.awmcCabinetAppearanceCache,
        payload,
      )) {
        return null;
      }
      cabinetAppearanceRevision.value++;
      return nowMs;
    } catch (_) {
      return null;
    }
  }

  /// 读取本地缓存的机台当前装备装扮。
  /// 传入 [playerId] 时严格只返回该账号的数据，避免跨账号串号；未传时优先当前社区账号，仅在未登录时回退 latest。
  static Future<({AwmcCabinetAppearance appearance, int updatedAtMs})?>
      loadCachedCabinetAppearance({String? playerId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final envelope = _readAppearanceEnvelope(prefs);
      if (envelope.isEmpty) return null;
      final byPlayer = envelope['byPlayer'] is Map
          ? envelope['byPlayer'] as Map
          : const <dynamic, dynamic>{};

      final requested = playerId?.trim() ?? '';
      final activePlayer =
          CommunityAvatarStore.instance.value.playerId?.trim() ?? '';
      final targetPlayer = requested.isNotEmpty ? requested : activePlayer;

      Object? rawEntry;
      if (targetPlayer.isNotEmpty) {
        rawEntry = byPlayer[targetPlayer];
      } else {
        rawEntry = envelope['latest'];
      }
      if (rawEntry is! Map) return null;
      final appearance =
          AwmcCabinetAppearance.tryFromJson(rawEntry['appearance']);
      final rawUpdatedAt = rawEntry['updatedAtMs'];
      final updatedAtMs = rawUpdatedAt is int
          ? rawUpdatedAt
          : rawUpdatedAt is num
              ? rawUpdatedAt.toInt()
              : null;
      if (appearance == null || updatedAtMs == null || updatedAtMs <= 0) {
        return null;
      }
      return (appearance: appearance, updatedAtMs: updatedAtMs);
    } catch (_) {
      return null;
    }
  }

  /// 清除机台装扮本地缓存；传入 [playerId] 时仅清除指定账号。
  static Future<void> clearCachedCabinetAppearance({String? playerId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = playerId?.trim() ?? '';
      if (trimmed.isEmpty) {
        await prefs.remove(CacheKeyConstant.awmcCabinetAppearanceCache);
        cabinetAppearanceRevision.value++;
        return;
      }
      final envelope = _readAppearanceEnvelope(prefs);
      if (envelope.isEmpty) return;
      final byPlayer = Map<String, dynamic>.from(
        envelope['byPlayer'] is Map ? envelope['byPlayer'] as Map : const {},
      )..remove(trimmed);
      final latest = envelope['latest'];
      final nextLatest = latest is Map && latest['playerId'] == trimmed
          ? null
          : latest;
      final payload = jsonEncode(<String, dynamic>{
        'version': 1,
        'byPlayer': byPlayer,
        if (nextLatest != null) 'latest': nextLatest,
      });
      await prefs.setString(
        CacheKeyConstant.awmcCabinetAppearanceCache,
        payload,
      );
      cabinetAppearanceRevision.value++;
    } catch (_) {}
  }

  static Map<String, dynamic> _readAppearanceEnvelope(SharedPreferences prefs) {
    final raw = prefs.getString(CacheKeyConstant.awmcCabinetAppearanceCache);
    if (raw == null || raw.isEmpty) return const <String, dynamic>{};
    final decoded = jsonDecode(raw);
    if (decoded is! Map || decoded['version'] != 1) {
      return const <String, dynamic>{};
    }
    return Map<String, dynamic>.from(decoded);
  }

  /// 综合「已有收藏品缓存」「机台当前装备缓存」「全面同步资料」「社区装扮」计算搭档持有与装备状态。
  static Future<AwmcPartnerOwnershipState> loadPartnerOwnershipState({
    String? playerId,
  }) async {
    final ownedSnapshot = await loadOwnedCollectionSnapshot();
    final owned = <int>{};
    if (ownedSnapshot != null) {
      owned.addAll(ownedSnapshot.idsByType['partners'] ?? const <int>{});
      // 部分机台 item-list 不返回默认初始搭档 1（でらっくま），已同步时默认视为拥有。
      owned.add(1);
    }

    final avatarState = CommunityAvatarStore.instance.value;
    final requestedPlayer = playerId?.trim() ?? '';
    final activePlayer = avatarState.playerId?.trim() ?? '';
    final effectivePlayer =
        requestedPlayer.isNotEmpty ? requestedPlayer : activePlayer;

    int? equippedPartnerId;
    int? appearanceUpdatedAtMs;
    var hasCabinetAppearanceCache = false;

    final cachedAppearance = await loadCachedCabinetAppearance(
      playerId: effectivePlayer.isNotEmpty ? effectivePlayer : null,
    );
    if (cachedAppearance != null) {
      hasCabinetAppearanceCache = true;
      appearanceUpdatedAtMs = cachedAppearance.updatedAtMs;
      final id = cachedAppearance.appearance.partnerId;
      if (id != null && id > 0) equippedPartnerId = id;
    }

    if (equippedPartnerId == null) {
      final profileCache = await _loadCabinetCache(
        'awmc_account_profile_v1',
        requireOwner: true,
      );
      if (profileCache != null && profileCache.data is Map) {
        final fromProfile = AwmcCabinetAppearance.fromUserMap(
          profileCache.data as Map,
        )?.partnerId;
        if (fromProfile != null && fromProfile > 0) {
          equippedPartnerId = fromProfile;
          appearanceUpdatedAtMs ??= profileCache.updatedAtMs;
        }
      }
    }

    if (equippedPartnerId == null &&
        avatarState.travelPartner != null &&
        (effectivePlayer.isEmpty || activePlayer == effectivePlayer)) {
      final rawPartnerId = avatarState.travelPartner!['id'];
      final id = switch (rawPartnerId) {
        int n => n,
        String text => int.tryParse(text),
        _ => null,
      };
      if (id != null && id > 0) {
        equippedPartnerId = id;
      }
    }

    // 机台正在装备的搭档一定已拥有，直接并入已拥有集合。
    if (equippedPartnerId != null && equippedPartnerId > 0) {
      owned.add(equippedPartnerId);
    }

    return AwmcPartnerOwnershipState(
      ownedPartnerIds: Set<int>.unmodifiable(owned),
      equippedPartnerId: equippedPartnerId,
      hasOwnedItemsCache: ownedSnapshot != null,
      hasCabinetAppearanceCache: hasCabinetAppearanceCache,
      itemsUpdatedAtMs: ownedSnapshot?.updatedAtMs,
      appearanceUpdatedAtMs: appearanceUpdatedAtMs,
    );
  }

  static Future<({Object? data, int updatedAtMs})?> loadCommunitySummary(
          {required bool festa}) =>
      _loadCabinetCache(festa ? 'awmc_account_festa_v1' : 'awmc_account_circle_v1',
          requireOwner: true);

  static Future<({Object? data, int updatedAtMs})?> loadPersonal(
          CabinetSection section) =>
      _loadCabinetCache(section.cacheKey, requireOwner: true, secure: section.contacts);

  static String _owner(int id) => sha256.convert(utf8.encode('cabinet:$id')).toString();

  // 全面同步只保存白名单字段。各模块独立更新，空或无法解析的内容不替换已有缓存。
  static Future<String> saveAccount(int id, Map account) async {
    final messages = <String>[];
    var missing = false;
    final sections = {
      'profile': appL10n.fullSyncProfile,
      'items': appL10n.fullSyncItems,
      'regions': appL10n.fullSyncRegions,
      'circle': appL10n.fullSyncCircle,
      'festa': 'Festa',
    };
    for (final entry in sections.entries) {
      final key = entry.key;
      final value = account[key];
      String? result;
      try {
        if (key == 'items' || key == 'regions') {
          final items = key == 'items';
          final count = items ? ownedItems(value).length : regions(value).length;
          if (value is List && count > 0 && count == value.length) {
            final saved = await _saveCabinetCache(
              items ? CacheKeyConstant.awmcCabinetItemsCache : CacheKeyConstant.awmcCabinetRegionsCache,
              value, owner: _owner(id));
            if (saved != null) {
              if (items) ownedItemsRevision.value++;
              result = '$count';
            }
          }
        } else if (value is Map && value.isNotEmpty) {
          final saved = await _saveCabinetCache('awmc_account_${key}_v1', value, owner: _owner(id));
          if (key == 'profile') {
            final parsedAppearance = AwmcCabinetAppearance.fromUserMap(value);
            if (parsedAppearance != null &&
                parsedAppearance.hasImportableChoices) {
              await saveCachedCabinetAppearance(
                parsedAppearance,
                playerId: 'awmc:$id',
              );
            }
          }
          if (saved != null) {
            final name = value['userName'] ?? value['nickname'] ??
                value['circleName'] ?? value['festaName'] ?? value['name'];
            final rating = value['playerRating'] ?? value['rating'];
            final points = value['point'] ?? value['points'] ?? value['totalPoint'];
            final rank = value['rank'] ?? value['ranking'];
            result = [
              if (name != null) '$name',
              if (value['circleId'] != null) 'ID ${value['circleId']}',
              if (rating != null) 'Rating $rating',
              if (value['playCount'] != null) '${appL10n.fullSyncPlays} ${value['playCount']}',
              if (points != null) '${appL10n.fullSyncPoints} $points',
              if (rank != null) '${appL10n.fullSyncRank} $rank',
            ].join(' · ');
          }
        }
      } catch (_) {
        // 附加数据写入失败不影响其他模块和已读取的成绩。
      }
      if (result == null) missing = true;
      messages.add('${entry.value} · ${result ?? appL10n.fullSyncMissing}');
    }
    // 同一批次共用时间戳，避免把上次保留的推荐当作本次共同推荐。
    final batchTime = DateTime.now().millisecondsSinceEpoch;
    for (final section in CabinetSection.values) {
      final rows = account[section.name];
      final saved = rows is List && (rows.isNotEmpty || section.contacts) && section.validRows(rows)
          ? await _saveCabinetCache(section.cacheKey, rows,
              owner: _owner(id), updatedAtMs: batchTime, secure: section.contacts)
          : null;
      if (saved == null) missing = true;
      messages.add('${section.label(appL10n)} · ${saved == null ? appL10n.fullSyncMissing : (rows as List).length}');
    }
    if (missing) messages.add(appL10n.fullSyncKept);
    return messages.join('\n');
  }

  /// 读取机台查询本地缓存，不设过期时间，解析异常时安全回退为空。
  static Future<({Object? data, int updatedAtMs})?> _loadCabinetCache(
      String key, {bool requireOwner = false, bool secure = false}) async {
    try {
      final raw = secure ? await SecureCredentialStore.read(key)
          : (await SharedPreferences.getInstance()).getString(key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      if (decoded['version'] != 1) return null;
      if (requireOwner || decoded.containsKey('owner')) {
        final id = await AwmcQuickIdentityStore.readForTaskRecovery();
        if (id == null || decoded['owner'] != _owner(id)) return null;
      }
      final rawUpdatedAt = decoded['updatedAtMs'];
      final updatedAtMs = rawUpdatedAt is int
          ? rawUpdatedAt
          : rawUpdatedAt is num
              ? rawUpdatedAt.toInt()
              : null;
      if (updatedAtMs == null || updatedAtMs <= 0) return null;
      if (!decoded.containsKey('data')) return null;
      return (data: decoded['data'], updatedAtMs: updatedAtMs);
    } catch (_) {
      return null;
    }
  }

  /// 将机台查询结果序列化写入本地缓存（无过期时间），异常时安全返回 null。
  static Future<int?> _saveCabinetCache(String key, Object? data,
      {String? owner, int? updatedAtMs, bool secure = false}) async {
    try {
      final nowMs = updatedAtMs ?? DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode(<String, Object?>{
        'version': 1,
        if (owner != null) 'owner': owner,
        'updatedAtMs': nowMs,
        'data': data,
      });
      if (secure) {
        await SecureCredentialStore.write(key, payload);
        return nowMs;
      }
      final prefs = await SharedPreferences.getInstance();
      final saved = await prefs.setString(key, payload);
      return saved ? nowMs : null;
    } catch (_) {
      return null;
    }
  }
}
