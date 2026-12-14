import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MissingPluginException;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant/CacheKeyConstant.dart';

/// 大体积本地缓存的独立文件存储。
///
/// Android 上 `SharedPreferences` 将所有键值合并到同一个 `FlutterSharedPreferences.xml`，
/// 曲库/游玩成绩/图鉴等数 MB JSON 放在里面会导致冷启动 XML DOM 解析慢、
/// 每次写小开关触发全量写盘，以及原生与 Dart 双份内存常驻。
/// 本工具将托管的大缓存拆为独立文件，首次读取时自动从旧 `SharedPreferences` 迁移并清理旧键。
class LargeCacheStore {
  LargeCacheStore._();

  static const String _dirName = 'large_cache';

  /// 仅供测试覆盖缓存目录，避免触碰真实应用目录。
  @visibleForTesting
  static String? debugDirectoryOverride;

  /// 受托管的精确缓存键（全部为可重拉或独立管理的大体积缓存）。
  static const Set<String> managedExactKeys = {
    CacheKeyConstant.cachedSongs,
    CacheKeyConstant.unionCache,
    CacheKeyConstant.luoxueSongsCache,
    CacheKeyConstant.diffMusicData,
    CacheKeyConstant.userPlayData,
    CacheKeyConstant.recommendationResults,
    CacheKeyConstant.trophiesCollectionsCacheData,
    CacheKeyConstant.iconsCollectionsCacheData,
    CacheKeyConstant.platesCollectionsCacheData,
    CacheKeyConstant.framesCollectionsCacheData,
    CacheKeyConstant.travelBuddiesCollectionsCacheData,
    CacheKeyConstant.partnersCollectionsCacheData,
    CacheKeyConstant.maidataIndexCache,
    CacheKeyConstant.maidataFullCache,
    CacheKeyConstant.coverHashCache,
    CacheKeyConstant.totalRankingsCache,
    CacheKeyConstant.shuiyuRankingsCache,
    CacheKeyConstant.luoxueRankingsCache,
    CacheKeyConstant.awmcRankingsCache,
    CacheKeyConstant.avgRankingsCache,
    'song_aliases',
  };

  /// 受托管的前缀缓存键（按账号/模式/曲目拆分的动态键）。
  static const List<String> managedPrefixes = [
    CacheKeyConstant.accountArchivePlayPrefix,
    CacheKeyConstant.fittedRankingsCachePrefix,
    CacheKeyConstant.songCommentsCachePrefix,
    CacheKeyConstant.maidataCachePrefix,
  ];

  /// 全量榜单和分源榜单缓存会拼接版本号与 `_nonanon` 后缀，在此一并识别。
  static const List<String> _extraRankPrefixes = [
    '${CacheKeyConstant.totalRankingsCache}_',
    '${CacheKeyConstant.shuiyuRankingsCache}_',
    '${CacheKeyConstant.luoxueRankingsCache}_',
    '${CacheKeyConstant.awmcRankingsCache}_',
    '${CacheKeyConstant.avgRankingsCache}_',
  ];

  static bool isManagedKey(String key) {
    if (managedExactKeys.contains(key)) return true;
    for (final prefix in managedPrefixes) {
      if (key.startsWith(prefix)) return true;
    }
    for (final prefix in _extraRankPrefixes) {
      if (key.startsWith(prefix)) return true;
    }
    return false;
  }

  static int _globalRevision = 0;
  static final Map<String, int> _revisions = <String, int>{};
  static final Map<String, Future<void>> _writeQueues = <String, Future<void>>{};
  static final Map<String, String> _fallbackMemory = <String, String>{};
  static bool _useFallbackMemory = false;

  /// 返回指定键的逻辑版本号，供各 Manager 的进程内内存缓存自动失效。
  static int revisionOf(String key) => _globalRevision + (_revisions[key] ?? 0);

  static void _bumpRevision(String key) {
    _revisions[key] = (_revisions[key] ?? 0) + 1;
  }

  static String _safeFileName(String key) {
    final buf = StringBuffer();
    for (final unit in key.codeUnits) {
      final isSafe = (unit >= 0x30 && unit <= 0x39) || // 0-9
          (unit >= 0x41 && unit <= 0x5A) || // A-Z
          (unit >= 0x61 && unit <= 0x7A) || // a-z
          unit == 0x5F || // _
          unit == 0x2D || // -
          unit == 0x2E; // .
      if (isSafe) {
        buf.writeCharCode(unit);
      } else {
        buf.write('_x${unit.toRadixString(16)}_');
      }
    }
    return '$buf.cache';
  }

  static Future<Directory?> _resolveDir() async {
    if (_useFallbackMemory) return null;
    try {
      if (debugDirectoryOverride != null) {
        return Directory(debugDirectoryOverride!);
      }
      final supportDir = await getApplicationSupportDirectory();
      return Directory('${supportDir.path}/$_dirName');
    } on MissingPluginException {
      _useFallbackMemory = true;
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<File?> _fileFor(String key) async {
    final dir = await _resolveDir();
    if (dir == null) return null;
    return File('${dir.path}/${_safeFileName(key)}');
  }

  static Future<T> _enqueue<T>(String key, Future<T> Function() action) {
    final prev = _writeQueues[key] ?? Future<void>.value();
    final completer = Completer<T>();
    final next = prev.catchError((Object _) {}).then((_) async {
      try {
        completer.complete(await action());
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    _writeQueues[key] = next.catchError((Object _) {});
    next.whenComplete(() {
      if (identical(_writeQueues[key], next)) {
        _writeQueues.remove(key);
      }
    });
    return completer.future;
  }

  /// 读取大缓存字符串；若独立文件尚不存在，则从旧 `SharedPreferences` 平滑迁移。
  static Future<String?> readString(String key) async {
    final pending = _writeQueues[key];
    if (pending != null) {
      await pending.catchError((Object _) {});
    }
    final file = await _fileFor(key);
    if (file == null) {
      final mem = _fallbackMemory[key];
      if (mem != null) return mem;
      try {
        final prefs = await SharedPreferences.getInstance();
        return prefs.getString(key);
      } catch (_) {
        return null;
      }
    }

    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.isNotEmpty) return content;
      }
    } catch (e) {
      debugPrint('[LargeCacheStore] 读取文件失败($key): $e');
    }

    // 一次性平滑兼容迁移：旧版本数据仍在 SharedPreferences 中。
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(key);
      if (legacy != null && legacy.isNotEmpty) {
        await _enqueue(key, () async {
          await _atomicWriteFile(file, legacy);
          try {
            await prefs.remove(key);
          } catch (_) {}
        });
        return legacy;
      }
    } catch (_) {}
    return null;
  }

  /// 原子写入大缓存字符串，并清理 `SharedPreferences` 中可能残留的同键旧值。
  static Future<void> writeString(String key, String value) async {
    await _enqueue(key, () async {
      final file = await _fileFor(key);
      if (file == null) {
        _fallbackMemory[key] = value;
      } else {
        await _atomicWriteFile(file, value);
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.containsKey(key)) {
          await prefs.remove(key);
        }
      } catch (_) {}
      _bumpRevision(key);
    });
  }

  static Future<void> _atomicWriteFile(File file, String value) async {
    await file.parent.create(recursive: true);
    final temp = File('${file.path}.tmp.${DateTime.now().microsecondsSinceEpoch}');
    try {
      await temp.writeAsString(value, flush: false);
      await temp.rename(file.path);
    } finally {
      try {
        if (await temp.exists()) await temp.delete();
      } catch (_) {}
    }
  }

  /// 判断缓存是否存在且非空。
  static Future<bool> hasNonEmpty(String key) async {
    final pending = _writeQueues[key];
    if (pending != null) {
      await pending.catchError((Object _) {});
    }
    final file = await _fileFor(key);
    if (file == null) {
      final mem = _fallbackMemory[key];
      if (mem != null && mem.isNotEmpty) return true;
      try {
        final prefs = await SharedPreferences.getInstance();
        final legacy = prefs.getString(key);
        return legacy != null && legacy.isNotEmpty;
      } catch (_) {
        return false;
      }
    }
    try {
      if (await file.exists() && await file.length() > 0) {
        return true;
      }
    } catch (_) {}
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacy = prefs.getString(key);
      return legacy != null && legacy.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// 删除指定键的大缓存（独立文件 + 旧 prefs）。
  static Future<void> remove(String key) async {
    await _enqueue(key, () async {
      final file = await _fileFor(key);
      if (file == null) {
        _fallbackMemory.remove(key);
      } else {
        try {
          if (await file.exists()) await file.delete();
        } catch (e) {
          debugPrint('[LargeCacheStore] 删除缓存失败($key): $e');
        }
      }
      try {
        final prefs = await SharedPreferences.getInstance();
        if (prefs.containsKey(key)) {
          await prefs.remove(key);
        }
      } catch (_) {}
      _bumpRevision(key);
    });
  }

  /// 按前缀批量清理缓存（用于评论缓存全清、账号存档清理等）。
  static Future<void> removeByPrefix(String prefix) async {
    if (_writeQueues.isNotEmpty) {
      await Future.wait(_writeQueues.values.toList());
    }
    final safePrefix = _safeFileName(prefix);
    // 去掉末尾 `.cache` 以便前缀匹配
    final rawPrefix = safePrefix.substring(0, safePrefix.length - 6);
    final dir = await _resolveDir();
    if (dir == null) {
      _fallbackMemory.removeWhere((k, _) => k.startsWith(prefix));
    } else {
      try {
        if (await dir.exists()) {
          await for (final entity in dir.list(followLinks: false)) {
            if (entity is! File) continue;
            final name = entity.uri.pathSegments.last;
            if (name.startsWith(rawPrefix)) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        }
      } catch (e) {
        debugPrint('[LargeCacheStore] 按前缀删除缓存失败($prefix): $e');
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().toList()) {
        if (key.startsWith(prefix)) {
          await prefs.remove(key);
        }
      }
    } catch (_) {}
    _globalRevision++;
  }

  /// 清空全部托管大缓存（供数据备份恢复覆盖时调用）。
  static Future<void> clearAllManaged() async {
    if (_writeQueues.isNotEmpty) {
      await Future.wait(_writeQueues.values.toList());
    }
    final dir = await _resolveDir();
    if (dir == null) {
      _fallbackMemory.clear();
    } else {
      try {
        if (await dir.exists()) {
          await dir.delete(recursive: true);
        }
      } catch (e) {
        debugPrint('[LargeCacheStore] 清空全部托管缓存失败: $e');
      }
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().toList()) {
        if (isManagedKey(key)) {
          await prefs.remove(key);
        }
      }
    } catch (_) {}
    _revisions.clear();
    _globalRevision++;
  }

  /// 计算匹配给定条件的托管缓存总字节数（供缓存统计使用）。
  static Future<int> measureBytesWhere(bool Function(String key) predicate) async {
    var total = 0;
    final dir = await _resolveDir();
    final countedKeys = <String>{};
    if (dir == null) {
      for (final entry in _fallbackMemory.entries) {
        if (predicate(entry.key)) {
          countedKeys.add(entry.key);
          total += utf8.encode(entry.value).length;
        }
      }
    } else {
      try {
        if (await dir.exists()) {
          await for (final entity in dir.list(followLinks: false)) {
            if (entity is! File) continue;
            final name = entity.uri.pathSegments.last;
            if (!name.endsWith('.cache')) continue;
            final rawKey = _decodeSafeFileName(name);
            if (predicate(rawKey)) {
              countedKeys.add(rawKey);
              try {
                total += await entity.length();
              } catch (_) {}
            }
          }
        }
      } catch (_) {}
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        if (countedKeys.contains(key) || !predicate(key)) continue;
        final value = prefs.getString(key);
        if (value != null) {
          total += utf8.encode(value).length;
        }
      }
    } catch (_) {}
    return total;
  }

  static String _decodeSafeFileName(String fileName) {
    final stem = fileName.endsWith('.cache')
        ? fileName.substring(0, fileName.length - 6)
        : fileName;
    return stem.replaceAllMapped(_encodedUnitPattern, (m) {
      final code = int.tryParse(m.group(1)!, radix: 16);
      return code == null ? m.group(0)! : String.fromCharCode(code);
    });
  }

  static final RegExp _encodedUnitPattern = RegExp(r'_x([0-9a-fA-F]+)_');
}
