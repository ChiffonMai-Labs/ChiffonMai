import '../../utils/AppTaskActivity.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter/foundation.dart';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../manager/Song/MaidataManager.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../utils/LargeCacheStore.dart';
import '../Media/SongMediaCache.dart';

enum AppCacheKind { audio, pv, maidata }

class CacheUsage {
  const CacheUsage({
    required this.audioBytes,
    required this.audioFiles,
    required this.pvBytes,
    required this.pvFiles,
    required this.maidataBytes,
    required this.maidataFiles,
  });

  final int audioBytes;
  final int audioFiles;
  final int pvBytes;
  final int pvFiles;
  final int maidataBytes;
  final int maidataFiles;

  int get bytesForAll => audioBytes + pvBytes + maidataBytes;
}

class CacheManagementService extends ChangeNotifier {
  CacheManagementService._();
  static final instance = CacheManagementService._();

  Future<CacheUsage> inspect() async {
    final maidataManager = MaidataManager();
    await maidataManager.initialize();
    final documents = await getApplicationDocumentsDirectory();
    final audio = await SongMediaCache.instance.audioUsage();
    final pv = await _measureDirectory(
      Directory('${documents.path}/portable_pv_cache'),
    );
    final maidataDirUsage = await _measureDirectory(
      Directory('${documents.path}/maidata_cache'),
    );
    final maidataExtraFiles = await _measureFiles(
      documents,
      (file) =>
          file.path.endsWith('maidata_catalog.json') ||
          file.path.endsWith('maidata_full_cache.json') ||
          file.path.endsWith('maidata_url_map.json'),
    );
    final prefs = await SharedPreferences.getInstance();
    var preferenceBytes = 0;
    for (final key in prefs.getKeys()) {
      if (key.startsWith(CacheKeyConstant.maidataCachePrefix)) {
        final value = prefs.getString(key);
        if (value != null) {
          preferenceBytes += utf8.encode(value).length;
        }
      }
    }
    preferenceBytes += await LargeCacheStore.measureBytesWhere((key) =>
        key == CacheKeyConstant.maidataIndexCache ||
        key == CacheKeyConstant.maidataFullCache);
    return CacheUsage(
      audioBytes: audio.$1,
      audioFiles: audio.$2,
      pvBytes: pv.$1,
      pvFiles: pv.$2,
      maidataBytes: maidataDirUsage.$1 + maidataExtraFiles.$1 + preferenceBytes,
      maidataFiles: maidataManager.cachedCount,
    );
  }

  Future<void> clear(
    AppCacheKind kind, {
    required void Function(double progress) onProgress,
  }) =>
      AppTaskActivity.run(() async {
        onProgress(0);
        switch (kind) {
          case AppCacheKind.audio:
            await SongMediaCache.instance.clear('audio');
          case AppCacheKind.pv:
            await SongMediaCache.instance.clear('pv');
          case AppCacheKind.maidata:
            await MaidataManager().clearCache();
        }
        // 删除通常瞬间完成，保留几个平滑的阶段，让用户明确看到操作已完成。
        onProgress(.55);
        await Future<void>.delayed(const Duration(milliseconds: 90));
        onProgress(.82);
        await Future<void>.delayed(const Duration(milliseconds: 90));
        onProgress(1);
      });

  Future<(int, int)> _measureDirectory(Directory directory) async {
    if (!await directory.exists()) return (0, 0);
    return _measureFiles(directory, (_) => true);
  }

  Future<(int, int)> _measureFiles(
    Directory root,
    bool Function(File file) include,
  ) async {
    var bytes = 0;
    var files = 0;
    try {
      await for (final entity
          in root.list(recursive: true, followLinks: false)) {
        if (entity is! File || !include(entity)) continue;
        try {
          bytes += await entity.length();
          files++;
        } catch (_) {}
      }
    } catch (_) {}
    return (bytes, files);
  }
}
