import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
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
    CacheKeyConstant.maiTagsCache,
    CacheKeyConstant.awmcChartTagsBundle,
    'song_aliases',
  };

  /// 受托管的前缀缓存键（按账号/模式/曲目拆分的动态键）。
  static const List<String> managedPrefixes = [
    CacheKeyConstant.accountArchivePlayPrefix,
    CacheKeyConstant.fittedRankingsCachePrefix,
    CacheKeyConstant.songCommentsCachePrefix,
    CacheKeyConstant.maidataCachePrefix,
    CacheKeyConstant.portableSongLibraryPrefix,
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
  static int _clock = 0;

  /// 返回指定键的逻辑版本号，供各 Manager 的进程内内存缓存自动失效。
  static int revisionOf(String key) => _revisions[key] ?? _globalRevision;

  static void _bumpRevision(String key) {
    _revisions[key] = ++_clock;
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

  static const pendingDeletesKey = 'large_cache_pending_deletes';

  // 目录短暂不可用时仍需记住注销、切换账号或覆盖恢复产生的删除操作。
  // 使用编码后的文件名前缀，星号不会出现在编码后的文件名中。
  static Future<void> _deferDelete(String pattern) =>
      _enqueue(pendingDeletesKey, () async {
        final prefs = await SharedPreferences.getInstance();
        final patterns = {...?prefs.getStringList(pendingDeletesKey), pattern};
        if (!await prefs.setStringList(pendingDeletesKey, patterns.toList())) {
          throw StateError('无法记录待删除的缓存');
        }
      });

  static Future<Directory?> _resolveDir() async {
    final dir = await _locateDir();
    if (dir == null) return null;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.containsKey(pendingDeletesKey)) {
      await _enqueue(pendingDeletesKey, () async {
        final patterns = prefs.getStringList(pendingDeletesKey);
        if (patterns == null) return;
        if (await dir.exists()) {
          await for (final entity in dir.list(followLinks: false)) {
            if (entity is! File) continue;
            final name = entity.uri.pathSegments.last;
            if (patterns.any((p) => p.endsWith('*')
                ? name.startsWith(p.substring(0, p.length - 1))
                : name == p)) {
              await entity.delete();
            }
          }
        }
        if (!await prefs.remove(pendingDeletesKey)) {
          throw StateError('无法清理缓存删除记录');
        }
      });
    }
    return dir;
  }

  static Future<Directory?> _locateDir() async {
    try {
      if (debugDirectoryOverride != null) {
        return Directory(debugDirectoryOverride!);
      }
      final supportDir = await getApplicationSupportDirectory();
      return Directory('${supportDir.path}/$_dirName');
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
    _writeQueues[key] = next;
    next.whenComplete(() {
      if (identical(_writeQueues[key], next)) {
        _writeQueues.remove(key);
      }
    });
    return completer.future;
  }

  /// 目录不可用时写入的偏好值优先于旧文件。迁移前核对版本，避免覆盖新账号。
  static Future<String?> readString(String key) async {
    await _writeQueues[key];
    final revision = revisionOf(key);
    final file = await _fileFor(key);
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(key);
    if (file == null) return legacy;
    if (legacy != null) {
      try {
        await _enqueue(key, () async {
          if (revisionOf(key) != revision || prefs.getString(key) != legacy) {
            return;
          }
          await _atomicWriteFile(file, legacy);
          // 读回一致后才删旧键；校验不过时保留旧键，下次读取再迁移。
          if (await file.readAsString() != legacy) {
            throw StateError('迁移后的文件与原值不一致');
          }
          await prefs.remove(key);
        });
      } catch (e) {
        debugPrint('[LargeCacheStore] 迁移缓存失败($key): $e');
      }
      if (revisionOf(key) != revision) return readString(key);
      return legacy;
    }
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        if (content.isNotEmpty) return content;
      }
    } catch (e) {
      debugPrint('[LargeCacheStore] 读取文件失败($key): $e');
    }
    return null;
  }

  /// 原子写入大缓存字符串，并清理 `SharedPreferences` 中可能残留的同键旧值。
  static Future<void> writeString(String key, String value) async {
    await _enqueue(key, () async {
      final file = await _fileFor(key);
      final prefs = await SharedPreferences.getInstance();
      if (file == null) {
        if (!await prefs.setString(key, value)) {
          throw StateError('缓存写入失败($key)');
        }
      } else {
        await _atomicWriteFile(file, value);
        if (prefs.containsKey(key) && !await prefs.remove(key)) {
          throw StateError('旧缓存清理失败($key)');
        }
      }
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
    final prefs = await SharedPreferences.getInstance();
    final legacy = prefs.getString(key);
    if (legacy != null) return legacy.isNotEmpty;
    if (file == null) return false;
    try {
      return await file.exists() && await file.length() > 0;
    } catch (_) {
      return false;
    }
  }

  /// 删除指定键的大缓存（独立文件 + 旧 prefs）。
  static Future<void> remove(String key) async {
    await _enqueue(key, () async {
      final file = await _fileFor(key);
      if (file == null) {
        await _deferDelete(_safeFileName(key));
      } else if (await file.exists()) {
        await file.delete();
      }
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(key) && !await prefs.remove(key)) {
        throw StateError('缓存删除失败($key)');
      }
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
      await _deferDelete('$rawPrefix*');
    } else if (await dir.exists()) {
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File && entity.uri.pathSegments.last.startsWith(rawPrefix)) {
          await entity.delete();
        }
      }
    }
    await _clearPreferences((key) => key.startsWith(prefix));
  }

  /// 清空全部托管大缓存（供数据备份恢复覆盖时调用）。
  static Future<void> clearAllManaged() async {
    await Future.wait(_writeQueues.values.toList());
    final dir = await _resolveDir();
    if (dir == null) {
      await _deferDelete('*');
    } else if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
    await _clearPreferences(isManagedKey);
  }

  static Future<void> _clearPreferences(bool Function(String) matches) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().toList()) {
        if (key != pendingDeletesKey && matches(key) && !await prefs.remove(key)) {
          throw StateError('缓存删除失败($key)');
        }
      }
    } finally {
      _revisions.clear();
      _globalRevision = ++_clock;
    }
  }

  /// 计算匹配给定条件的托管缓存总字节数（供缓存统计使用）。
  static Future<int> measureBytesWhere(bool Function(String key) predicate) async {
    var total = 0;
    final dir = await _resolveDir();
    final countedKeys = <String>{};
    if (dir != null) {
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
