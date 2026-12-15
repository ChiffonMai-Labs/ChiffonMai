import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 定数历史查看口径：日服（默认） / 国服。
enum ChartConstantHistoryRegion {
  jp,
  cn;

  String get prefValue => name;

  static ChartConstantHistoryRegion fromPref(String? raw) => switch (raw) {
        'cn' => ChartConstantHistoryRegion.cn,
        _ => ChartConstantHistoryRegion.jp,
      };
}

typedef ChartConstantVersionMeta = ({String id, String label});
typedef ChartConstantHistoryEntry = ({
  String version,
  String label,
  double? value,
});

/// 紧凑格式的跨版本定数历史目录（日服 + 国服）。
class ChartConstantHistoryCatalog {
  final int schemaVersion;
  final String updatedAt;
  final List<ChartConstantVersionMeta> jpVersions;
  final List<ChartConstantVersionMeta> cnVersions;
  final Map<String, List<List<double?>>> jp;
  final Map<String, List<List<double?>>> jpByTitle;
  final Map<String, List<List<double?>>> cn;

  const ChartConstantHistoryCatalog({
    required this.schemaVersion,
    required this.updatedAt,
    required this.jpVersions,
    required this.cnVersions,
    required this.jp,
    required this.jpByTitle,
    required this.cn,
  });

  bool get hasJpData =>
      jpVersions.isNotEmpty && (jp.isNotEmpty || jpByTitle.isNotEmpty);

  bool get hasCnData => cnVersions.isNotEmpty && cn.isNotEmpty;

  factory ChartConstantHistoryCatalog.fromJson(Map<String, dynamic> json) {
    List<ChartConstantVersionMeta> parseVersions(Object? raw) {
      if (raw is! List) return const [];
      final out = <ChartConstantVersionMeta>[];
      for (final item in raw) {
        if (item is! Map) continue;
        final id = item['id']?.toString() ?? '';
        final label = item['label']?.toString() ?? id;
        if (id.isNotEmpty) {
          out.add((id: id, label: label));
        }
      }
      return out;
    }

    Map<String, List<List<double?>>> parseMatrixMap(Object? raw) {
      if (raw is! Map) return const {};
      final out = <String, List<List<double?>>>{};
      raw.forEach((key, value) {
        if (key is! String || value is! List) return;
        final matrix = <List<double?>>[];
        for (final diffRow in value) {
          if (diffRow is! List) {
            matrix.add(const []);
            continue;
          }
          matrix.add([
            for (final v in diffRow)
              (v is num && v.isFinite && v > 0) ? v.toDouble() : null,
          ]);
        }
        out[key] = matrix;
      });
      return out;
    }

    return ChartConstantHistoryCatalog(
      schemaVersion: (json['schemaVersion'] as num?)?.toInt() ?? 1,
      updatedAt: json['updatedAt']?.toString() ?? '',
      jpVersions: parseVersions(json['jpVersions']),
      cnVersions: parseVersions(json['cnVersions']),
      jp: parseMatrixMap(json['jp']),
      jpByTitle: parseMatrixMap(json['jpByTitle']),
      cn: parseMatrixMap(json['cn']),
    );
  }

  /// 查询日服定数历史序列；优先用基础曲目 ID 匹配，其次用归一化曲名兜底。
  List<ChartConstantHistoryEntry> lookupJp({
    required int? baseId,
    required String sheetType,
    required int diffIndex,
    String? title,
  }) {
    if (jpVersions.isEmpty || diffIndex < 0 || diffIndex > 4) return const [];
    List<List<double?>>? matrix;
    if (baseId != null && baseId > 0) {
      matrix = jp['$baseId|$sheetType'];
    }
    if (matrix == null && title != null && title.trim().isNotEmpty) {
      matrix = jpByTitle['${ChartConstantHistoryManager.normalizeTitle(title)}|$sheetType'];
    }
    if (matrix == null || diffIndex >= matrix.length) return const [];
    final row = matrix[diffIndex];
    if (row.isEmpty) return const [];
    final entries = <ChartConstantHistoryEntry>[
      for (var i = 0; i < jpVersions.length; i++)
        (
          version: jpVersions[i].id,
          label: jpVersions[i].label,
          value: i < row.length ? row[i] : null,
        ),
    ];
    return entries.any((e) => e.value != null) ? entries : const [];
  }

  /// 查询国服定数历史序列（全版本覆盖，含全部难度）。
  List<ChartConstantHistoryEntry> lookupCn({
    required int? baseId,
    required String sheetType,
    required int diffIndex,
  }) {
    if (cnVersions.isEmpty || baseId == null || baseId <= 0) return const [];
    if (diffIndex < 0 || diffIndex > 4) return const [];
    final matrix = cn['$baseId|$sheetType'];
    if (matrix == null || diffIndex >= matrix.length) return const [];
    final row = matrix[diffIndex];
    if (row.isEmpty) return const [];
    final entries = <ChartConstantHistoryEntry>[
      for (var i = 0; i < cnVersions.length; i++)
        (
          version: cnVersions[i].id,
          // 聚合接口和旧缓存仍可能将国服初代标记为 DX。
          label: cnVersions[i].id == '20000' || cnVersions[i].label == 'DX'
              ? 'DX 2020'
              : cnVersions[i].label,
          value: i < row.length ? row[i] : null,
        ),
    ];
    return entries.any((e) => e.value != null) ? entries : const [];
  }
}

ChartConstantHistoryCatalog _decodeCatalogInIsolate(String jsonStr) {
  final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
  return ChartConstantHistoryCatalog.fromJson(decoded);
}

/// 跨版本定数历史管理器（日服 + 国服双口径）。
///
/// 优先访问自家服务端 `/api/chart-constant-history`（体积小、含 ETag 缓存）；
/// 若服务端不可用，日服由已有 `DXDataManager` 兜底，国服按需直接从落雪分版本拉取并本地缓存。
class ChartConstantHistoryManager {
  static final ChartConstantHistoryManager _instance =
      ChartConstantHistoryManager._internal();
  factory ChartConstantHistoryManager() => _instance;
  ChartConstantHistoryManager._internal() : _now = DateTime.now;

  @visibleForTesting
  ChartConstantHistoryManager.forTesting(this._now);

  final DateTime Function() _now;

  static const int cacheVersion = 1;
  static const Duration probeTtl = Duration(hours: 6);
  static const Duration cnFallbackTtl = Duration(hours: 24);
  static const String _regionPrefKey = 'chart_constant_history_region_v1';
  static const String _unifiedBodyFile =
      'chart_constant_history_v$cacheVersion.json';
  static const String _unifiedMetaFile =
      'chart_constant_history_v${cacheVersion}_meta.json';
  static const String _cnFallbackFile =
      'chart_constant_history_cn_v$cacheVersion.json';

  static const List<ChartConstantVersionMeta> _defaultCnVersions = [
    (id: '20000', label: 'DX 2020'),
    (id: '21000', label: 'DX 2021'),
    (id: '22000', label: 'DX 2022'),
    (id: '23000', label: 'DX 2023'),
    (id: '24000', label: 'DX 2024'),
    (id: '25000', label: 'DX 2025'),
    (id: '25500', label: 'DX 2026'),
    (id: '26000', label: 'DX 2027'),
  ];

  /// 用户当前选择的口径，默认严格保持日服列表。
  final ValueNotifier<ChartConstantHistoryRegion> regionNotifier =
      ValueNotifier<ChartConstantHistoryRegion>(
    ChartConstantHistoryRegion.jp,
  );
  bool _regionLoaded = false;

  final ValueNotifier<int> catalogRevision = ValueNotifier<int>(0);
  ChartConstantHistoryCatalog? _unifiedCatalog;
  String? _unifiedEtag;
  DateTime? _unifiedCheckedAt;
  Future<ChartConstantHistoryCatalog?>? _unifiedInflight;
  Future<void>? _unifiedCheckInflight;

  ChartConstantHistoryCatalog? _cnFallbackCatalog;
  Future<ChartConstantHistoryCatalog?>? _cnFallbackInflight;

  ChartConstantHistoryCatalog? get cachedUnified => _unifiedCatalog;
  DateTime? _cnFallbackSavedAt;

  ChartConstantHistoryCatalog? get cachedCnFallback {
    final savedAt = _cnFallbackSavedAt;
    if (savedAt == null || _now().difference(savedAt) >= cnFallbackTtl) {
      return null;
    }
    return _cnFallbackCatalog;
  }

  /// 将歌曲 ID 归一化为基础 ID（ST/DX 映射用，宴会场 6 位数返回 null）。
  static int? normalizeBaseId(String songId) {
    final parsed = int.tryParse(songId.trim());
    if (parsed == null || parsed <= 0 || parsed >= 100000) return null;
    return parsed >= 10000 ? parsed - 10000 : parsed;
  }

  /// 标题归一化（全角空格统一、折叠空白、小写），与服务端保持同一口径。
  static String normalizeTitle(String title) => title
      .replaceAll('\u3000', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();

  /// 加载上次记忆的地区选择（首次默认日服）。
  Future<ChartConstantHistoryRegion> loadRegionPreference() async {
    if (_regionLoaded) return regionNotifier.value;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value =
          ChartConstantHistoryRegion.fromPref(prefs.getString(_regionPrefKey));
      if (!_regionLoaded) {
        regionNotifier.value = value;
      }
    } catch (_) {
      // 忽略读盘异常，保持默认日服口径
    }
    _regionLoaded = true;
    return regionNotifier.value;
  }

  /// 切换并持久化地区口径。
  Future<void> setRegion(ChartConstantHistoryRegion region) async {
    _regionLoaded = true;
    if (regionNotifier.value != region) {
      regionNotifier.value = region;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_regionPrefKey, region.prefValue);
    } catch (e) {
      debugPrint('[ChartConstantHistory] 保存地区偏好失败: $e');
    }
  }

  /// 读取自家服务端聚合的双口径目录（内存 → 磁盘 → 网络）。
  Future<ChartConstantHistoryCatalog?> loadUnified() {
    if (_unifiedCatalog != null) {
      unawaited(_probeUnifiedUpdate());
      return Future.value(_unifiedCatalog);
    }
    return _unifiedInflight ??=
        _loadUnified().whenComplete(() => _unifiedInflight = null);
  }

  Future<ChartConstantHistoryCatalog?> _loadUnified() async {
    final local = await _readUnifiedDisk();
    if (local != null) {
      _unifiedCatalog = local.catalog;
      _unifiedEtag = local.etag;
      _unifiedCheckedAt = local.savedAt;
      unawaited(_probeUnifiedUpdate());
      return _unifiedCatalog;
    }
    await _probeUnifiedUpdate(force: true);
    return _unifiedCatalog;
  }

  Future<void> _probeUnifiedUpdate({bool force = false}) {
    if (_unifiedCheckInflight != null) return _unifiedCheckInflight!;
    final future = _doProbeUnifiedUpdate(force: force)
        .whenComplete(() => _unifiedCheckInflight = null);
    _unifiedCheckInflight = future;
    return future;
  }

  Future<void> _doProbeUnifiedUpdate({required bool force}) async {
    if (!force &&
        _unifiedCheckedAt != null &&
        _now().difference(_unifiedCheckedAt!) < probeTtl) {
      return;
    }
    try {
      final res = await ApiClient.get(
        Uri.parse(ApiUrls.ChartConstantHistoryUrl),
        headers: {
          'Accept': 'application/json',
          if (_unifiedEtag != null) 'If-None-Match': _unifiedEtag!,
        },
        timeout: const Duration(seconds: 12),
      );
      if (res.statusCode == 304) {
        _unifiedCheckedAt = _now();
        return;
      }
      if (res.statusCode != 200) {
        debugPrint('[ChartConstantHistory] 服务端聚合接口返回 HTTP ${res.statusCode}');
        return;
      }
      final bodyStr = utf8.decode(res.bodyBytes);
      final catalog = await compute(_decodeCatalogInIsolate, bodyStr);
      final etag = _normalizeEtag(res.headers['etag']);
      _unifiedCatalog = catalog;
      _unifiedEtag = etag;
      _unifiedCheckedAt = _now();
      catalogRevision.value++;
      await _writeUnifiedDisk(bodyStr, etag);
    } catch (e) {
      debugPrint('[ChartConstantHistory] 拉取服务端聚合历史失败: $e');
    }
  }

  /// 按需加载国服定数历史兜底（当聚合接口暂不可用或缺少 CN 数据时从落雪分版本获取）。
  Future<ChartConstantHistoryCatalog?> loadCnFallback() {
    final cached = cachedCnFallback;
    if (cached != null) {
      return Future.value(cached);
    }
    return _cnFallbackInflight ??=
        _loadCnFallback().whenComplete(() => _cnFallbackInflight = null);
  }

  Future<ChartConstantHistoryCatalog?> _loadCnFallback() async {
    final disk = await _readCnFallbackDisk();
    if (disk != null) {
      _cnFallbackCatalog = disk;
      return disk;
    }

    try {
      final versions = List<ChartConstantVersionMeta>.from(_defaultCnVersions);
      final rawByVersion = <String, Map<String, dynamic>>{};

      // 先拉最新基线 26000，探测是否已有更新的国服版本代号
      try {
        final latest = await _fetchLuoXueVersionList('26000');
        if (latest != null) {
          rawByVersion['26000'] = latest;
          final rawVersions = latest['versions'];
          if (rawVersions is List) {
            final mapById = <String, ChartConstantVersionMeta>{
              for (final v in versions) v.id: v,
            };
            for (final item in rawVersions) {
              if (item is! Map) continue;
              final verNum = (item['version'] as num?)?.toInt();
              if (verNum == null || verNum < 20000) continue;
              final id = verNum.toString();
              mapById[id] = (
                id: id,
                label: _formatCnVersionLabel(item['title']?.toString(), verNum),
              );
            }
            versions
              ..clear()
              ..addAll(mapById.values)
              ..sort((a, b) =>
                  (int.tryParse(a.id) ?? 0).compareTo(int.tryParse(b.id) ?? 0));
          }
        }
      } catch (e) {
        debugPrint('[ChartConstantHistory] 落雪国服最新版本探测失败: $e');
      }

      final pending =
          versions.where((v) => !rawByVersion.containsKey(v.id)).toList();
      for (var i = 0; i < pending.length; i += 3) {
        final end = (i + 3).clamp(0, pending.length).toInt();
        final chunk = pending.sublist(i, end);
        await Future.wait(chunk.map((v) async {
          try {
            final data = await _fetchLuoXueVersionList(v.id);
            if (data != null) {
              rawByVersion[v.id] = data;
            }
          } catch (e) {
            debugPrint('[ChartConstantHistory] 落雪国服版本 ${v.id} 失败: $e');
          }
        }));
      }

      final activeVersions =
          versions.where((v) => rawByVersion.containsKey(v.id)).toList();
      if (activeVersions.isEmpty) return null;

      final cnMatrixMap = <String, List<List<double?>>>{};
      for (var verIdx = 0; verIdx < activeVersions.length; verIdx++) {
        final data = rawByVersion[activeVersions[verIdx].id]!;
        final songs = data['songs'];
        if (songs is! List) continue;
        for (final song in songs) {
          if (song is! Map) continue;
          final rawId = (song['id'] as num?)?.toInt();
          if (rawId == null || rawId <= 0 || rawId >= 100000) continue;
          final baseId = rawId >= 10000 ? rawId - 10000 : rawId;
          final diffs = song['difficulties'];
          if (diffs is! Map) continue;
          for (final pair in const [('standard', 'std'), ('dx', 'dx')]) {
            final list = diffs[pair.$1];
            if (list is! List) continue;
            final key = '$baseId|${pair.$2}';
            for (final chart in list) {
              if (chart is! Map) continue;
              final diffIdx = (chart['difficulty'] as num?)?.toInt();
              final lv = (chart['level_value'] as num?)?.toDouble();
              if (diffIdx == null || diffIdx < 0 || diffIdx > 4) continue;
              if (lv == null || !lv.isFinite || lv <= 0) continue;
              final matrix = cnMatrixMap.putIfAbsent(
                key,
                () => List<List<double?>>.generate(
                  5,
                  (_) => List<double?>.filled(activeVersions.length, null),
                ),
              );
              matrix[diffIdx][verIdx] = lv;
            }
          }
        }
      }

      if (cnMatrixMap.isEmpty) return null;
      final catalog = ChartConstantHistoryCatalog(
        schemaVersion: cacheVersion,
        updatedAt: _now().toIso8601String(),
        jpVersions: const [],
        cnVersions: activeVersions,
        jp: const {},
        jpByTitle: const {},
        cn: cnMatrixMap,
      );
      _cnFallbackSavedAt = _now();
      _cnFallbackCatalog = catalog;
      unawaited(_writeCnFallbackDisk(catalog));
      return catalog;
    } catch (e) {
      debugPrint('[ChartConstantHistory] 国服兜底构建失败: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> _fetchLuoXueVersionList(String version) async {
    final uri =
        Uri.parse('${ApiUrls.LuoXueSongsApi}?version=${Uri.encodeQueryComponent(version)}');
    final res = await ApiClient.get(
      uri,
      timeout: const Duration(seconds: 15),
    );
    if (res.statusCode != 200) return null;
    final body = utf8.decode(res.bodyBytes);
    return await compute(_decodeMapInIsolate, body);
  }

  static Map<String, dynamic> _decodeMapInIsolate(String raw) =>
      jsonDecode(raw) as Map<String, dynamic>;

  static String _formatCnVersionLabel(String? title, int versionNum) {
    final trimmed = (title ?? '').trim();
    if (versionNum == 20000) return 'DX 2020';
    final match = RegExp(r'^舞萌DX\s*(\d{4})$').firstMatch(trimmed);
    if (match != null) return 'DX ${match.group(1)}';
    return trimmed.isNotEmpty ? trimmed : versionNum.toString();
  }

  static String? _normalizeEtag(String? raw) {
    if (raw == null) return null;
    final s = raw.trim().replaceFirst(RegExp(r'^W/'), '').trim();
    return s.isEmpty ? null : s;
  }

  Future<({ChartConstantHistoryCatalog catalog, String? etag, DateTime savedAt})?>
      _readUnifiedDisk() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final bodyFile = File('${dir.path}/$_unifiedBodyFile');
      if (!await bodyFile.exists()) return null;
      final metaFile = File('${dir.path}/$_unifiedMetaFile');
      String? etag;
      DateTime savedAt = await bodyFile.lastModified();
      if (await metaFile.exists()) {
        final meta = jsonDecode(await metaFile.readAsString());
        if (meta is Map<String, dynamic>) {
          etag = _normalizeEtag(meta['etag']?.toString());
          final ms = meta['savedAtMs'];
          if (ms is num) {
            savedAt = DateTime.fromMillisecondsSinceEpoch(ms.toInt());
          }
        }
      }
      final bodyStr = await bodyFile.readAsString();
      final catalog = await compute(_decodeCatalogInIsolate, bodyStr);
      return (catalog: catalog, etag: etag, savedAt: savedAt);
    } catch (e) {
      debugPrint('[ChartConstantHistory] 读取本地聚合缓存失败: $e');
      return null;
    }
  }

  Future<void> _writeUnifiedDisk(String bodyStr, String? etag) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final bodyFile = File('${dir.path}/$_unifiedBodyFile');
      final bodyTmp = File('${bodyFile.path}.tmp');
      await bodyTmp.writeAsString(bodyStr, flush: true);
      await bodyTmp.rename(bodyFile.path);

      final metaFile = File('${dir.path}/$_unifiedMetaFile');
      final metaTmp = File('${metaFile.path}.tmp');
      await metaTmp.writeAsString(
        jsonEncode({
          'etag': etag,
          'savedAtMs': _now().millisecondsSinceEpoch,
        }),
        flush: true,
      );
      await metaTmp.rename(metaFile.path);
    } catch (e) {
      debugPrint('[ChartConstantHistory] 写入本地聚合缓存失败: $e');
    }
  }

  Future<ChartConstantHistoryCatalog?> _readCnFallbackDisk() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cnFallbackFile');
      if (!await file.exists()) return null;
      final modified = await file.lastModified();
      if (_now().difference(modified) >= cnFallbackTtl) return null;
      final raw = await file.readAsString();
      final catalog = await compute(_decodeCatalogInIsolate, raw);
      _cnFallbackSavedAt = modified;
      return catalog;
    } catch (e) {
      debugPrint('[ChartConstantHistory] 读取本地国服兜底缓存失败: $e');
      return null;
    }
  }

  Future<void> _writeCnFallbackDisk(ChartConstantHistoryCatalog catalog) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/$_cnFallbackFile');
      final tmp = File('${file.path}.tmp');
      final payload = jsonEncode({
        'schemaVersion': catalog.schemaVersion,
        'updatedAt': catalog.updatedAt,
        'jpVersions': const [],
        'cnVersions': [
          for (final v in catalog.cnVersions) {'id': v.id, 'label': v.label},
        ],
        'jp': const {},
        'jpByTitle': const {},
        'cn': catalog.cn,
      });
      await tmp.writeAsString(payload, flush: true);
      await tmp.rename(file.path);
    } catch (e) {
      debugPrint('[ChartConstantHistory] 写入本地国服兜底缓存失败: $e');
    }
  }
}
