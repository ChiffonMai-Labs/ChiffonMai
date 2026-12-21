import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../api/ApiUrls.dart';
import '../../entity/LuoXue/LuoXueSongEntity.dart';
import '../../entity/DivingFish/Song.dart';
import '../../constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/LargeCacheStore.dart';

class LuoXueSongsManager {
  // 单例模式
  static final LuoXueSongsManager _instance = LuoXueSongsManager._internal();
  factory LuoXueSongsManager() => _instance;
  LuoXueSongsManager._internal();

  static const Duration cacheTtl =
      Duration(days: CacheKeyConstant.luoxueSongsTtlDays);

  // 落雪歌曲实体与对应缓存时间戳
  LuoXueSongEntity? _luoXueSongEntity;
  int? _memoryCachedAtMs;

  // 进行中的加载（避免并发重复解析或请求）
  Future<LuoXueSongEntity?>? _loadFuture;
  Future<LuoXueSongEntity?>? _forceLoadFuture;

  /// 检查内存或磁盘上的落雪曲库缓存是否仍在有效期内。
  Future<bool> isCacheValid({Duration maxAge = cacheTtl}) async {
    final now = DateTime.now().millisecondsSinceEpoch;
    final memAt = _memoryCachedAtMs;
    if (_luoXueSongEntity != null && memAt != null) {
      return now - memAt <= maxAge.inMilliseconds;
    }
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(CacheKeyConstant.luoxueSongsCacheTimestamp);
    if (timestamp == null) return false;
    if (now - timestamp > maxAge.inMilliseconds) return false;
    return LargeCacheStore.hasNonEmpty(CacheKeyConstant.luoxueSongsCache);
  }

  /// 获取落雪歌曲数据（默认 1 天有效期，过期或 [forceNetwork] 时经快照拉取新数据）。
  Future<LuoXueSongEntity?> getLuoXueSongs({bool forceNetwork = false}) async {
    if (!forceNetwork) {
      final cachedEntity = _luoXueSongEntity;
      final memAt = _memoryCachedAtMs;
      if (cachedEntity != null &&
          memAt != null &&
          DateTime.now().millisecondsSinceEpoch - memAt <=
              cacheTtl.inMilliseconds) {
        return cachedEntity;
      }
      final inFlight = _loadFuture;
      if (inFlight != null) return inFlight;

      final future = _loadLuoXueSongs(forceNetwork: false);
      _loadFuture = future;
      try {
        return await future;
      } finally {
        _loadFuture = null;
      }
    }

    final inFlightForce = _forceLoadFuture;
    if (inFlightForce != null) return inFlightForce;

    final future = _loadLuoXueSongs(forceNetwork: true);
    _forceLoadFuture = future;
    try {
      return await future;
    } finally {
      _forceLoadFuture = null;
    }
  }

  /// 供「刷新数据」流程调用：缓存有效且未要求强制刷新时跳过网络。
  Future<bool> fetchAndCache({bool forceNetwork = false}) async {
    if (!forceNetwork && await isCacheValid()) {
      debugPrint('[LuoXueSongsManager] 落雪曲库缓存有效，跳过网络刷新');
      return true;
    }
    try {
      final fetched = await _fetchFromNetwork();
      if (fetched == null) return false;
      _luoXueSongEntity = fetched;
      await _saveToCache(fetched);
      return true;
    } catch (e) {
      debugPrint('Error refreshing LuoXue songs: $e');
      return false;
    }
  }

  Future<LuoXueSongEntity?> _fetchFromNetwork() async {
    final response = await ApiClient.get(Uri.parse(ApiUrls.LuoXueSongsApi));
    if (response.statusCode != 200) {
      debugPrint('Failed to fetch LuoXue songs: ${response.statusCode}');
      return null;
    }
    String responseBody;
    try {
      responseBody = utf8.decode(response.bodyBytes);
    } catch (e) {
      // 如果 UTF-8 解析失败，尝试使用 Latin1 编码
      debugPrint('UTF-8 解析失败，尝试使用 Latin1 编码: $e');
      responseBody = response.body;
    }
    return compute(_parseEntityFromJsonString, responseBody);
  }

  static LuoXueSongEntity _parseEntityFromJsonString(String raw) {
    final jsonData = json.decode(raw);
    return LuoXueSongEntity.fromJson(jsonData);
  }

  Future<LuoXueSongEntity?> _loadLuoXueSongs({
    required bool forceNetwork,
  }) async {
    LuoXueSongEntity? fallback = _luoXueSongEntity;
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedTs =
          prefs.getInt(CacheKeyConstant.luoxueSongsCacheTimestamp);
      final now = DateTime.now().millisecondsSinceEpoch;
      final isFresh = cachedTs != null &&
          now - cachedTs <= cacheTtl.inMilliseconds;

      if (!forceNetwork && isFresh) {
        final cachedData = await _loadFromCache();
        if (cachedData != null) {
          _luoXueSongEntity = cachedData;
          _memoryCachedAtMs = cachedTs;
          return cachedData;
        }
      }

      final fetched = await _fetchFromNetwork();
      if (fetched != null) {
        _luoXueSongEntity = fetched;
        await _saveToCache(fetched);
        return _luoXueSongEntity;
      }

      // 网络请求未成功时回退已有旧缓存，避免清空更新日历等页面数据。
      fallback ??= await _loadFromCache();
      if (fallback != null) {
        _luoXueSongEntity = fallback;
        _memoryCachedAtMs ??= cachedTs;
      }
      return fallback;
    } catch (e) {
      debugPrint('Error fetching LuoXue songs: $e');
      fallback ??= await _loadFromCache();
      if (fallback != null) {
        _luoXueSongEntity = fallback;
      }
      return fallback;
    }
  }

  // 将落雪歌曲映射到缓存的歌曲集
  Map<Song, LuoXueSong> mapLuoXueSongsToCachedSongs(List<Song> cachedSongs) {
    final Map<Song, LuoXueSong> mapping = {};

    if (_luoXueSongEntity == null) return mapping;

    // 预建 (title, type) 索引，保留首次出现的歌曲，避免 O(N×M) 线性扫描。
    final songByTitleAndType = <(String, String), Song>{};
    for (final song in cachedSongs) {
      songByTitleAndType.putIfAbsent((song.title, song.type), () => song);
    }

    for (final luoXueSong in _luoXueSongEntity!.songs) {
      // 处理 standard 类型（对应 SD）
      if (luoXueSong.difficulties.standard != null &&
          luoXueSong.difficulties.standard!.isNotEmpty) {
        final matchedSong = songByTitleAndType[(luoXueSong.title, 'SD')] ??
            Song(
              id: '',
              title: luoXueSong.title,
              type: 'SD',
              ds: [],
              level: [],
              cids: [],
              charts: [],
              basicInfo: BasicInfo(
                title: luoXueSong.title,
                artist: luoXueSong.artist,
                genre: luoXueSong.genre,
                bpm: luoXueSong.bpm,
                releaseDate: '',
                from: '',
                isNew: false,
              ),
            );
        mapping[matchedSong] = luoXueSong;
      }

      // 处理 dx 类型（对应 DX）
      if (luoXueSong.difficulties.dx != null &&
          luoXueSong.difficulties.dx!.isNotEmpty) {
        final matchedSong = songByTitleAndType[(luoXueSong.title, 'DX')] ??
            Song(
              id: '',
              title: luoXueSong.title,
              type: 'DX',
              ds: [],
              level: [],
              cids: [],
              charts: [],
              basicInfo: BasicInfo(
                title: luoXueSong.title,
                artist: luoXueSong.artist,
                genre: luoXueSong.genre,
                bpm: luoXueSong.bpm,
                releaseDate: '',
                from: '',
                isNew: false,
              ),
            );
        mapping[matchedSong] = luoXueSong;
      }
    }

    return mapping;
  }

  // 从缓存加载
  Future<LuoXueSongEntity?> _loadFromCache() async {
    try {
      final cachedData =
          await LargeCacheStore.readString(CacheKeyConstant.luoxueSongsCache);
      if (cachedData != null) {
        return await compute(_parseEntityFromJsonString, cachedData);
      }
      return null;
    } catch (e) {
      debugPrint('Error loading from cache: $e');
      return null;
    }
  }

  // 保存到缓存
  Future<void> _saveToCache(LuoXueSongEntity entity) async {
    try {
      final jsonData = _entityToJson(entity);
      final encoded = await encodeJsonInBackground(jsonData);
      await LargeCacheStore.writeString(
          CacheKeyConstant.luoxueSongsCache, encoded);
      final now = DateTime.now().millisecondsSinceEpoch;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(CacheKeyConstant.luoxueSongsCacheTimestamp, now);
      _memoryCachedAtMs = now;
    } catch (e) {
      debugPrint('Error saving to cache: $e');
    }
  }

  // 将实体转换为JSON（因为实体类没有toJson方法）
  Map<String, dynamic> _entityToJson(LuoXueSongEntity entity) {
    return {
      'songs': entity.songs.map((song) => _songToJson(song)).toList(),
      'genres': entity.genres.map((genre) => _genreToJson(genre)).toList(),
      'versions': entity.versions.map((version) => _versionToJson(version)).toList(),
    };
  }

  Map<String, dynamic> _songToJson(LuoXueSong song) {
    return {
      'id': song.id,
      'title': song.title,
      'artist': song.artist,
      'genre': song.genre,
      'bpm': song.bpm,
      'map': song.map,
      'version': song.version,
      'rights': song.rights,
      'locked': song.locked,
      'disabled': song.disabled,
      'difficulties': _difficultiesToJson(song.difficulties),
    };
  }

  Map<String, dynamic> _difficultiesToJson(LuoXueSongDifficulties difficulties) {
    return {
      'standard': difficulties.standard?.map((d) => _difficultyToJson(d)).toList(),
      'dx': difficulties.dx?.map((d) => _difficultyToJson(d)).toList(),
      'utage': difficulties.utage?.map((u) => _utageToJson(u)).toList(),
    };
  }

  Map<String, dynamic> _difficultyToJson(LuoXueSongDifficulty difficulty) {
    return {
      'type': difficulty.type,
      'difficulty': difficulty.difficulty,
      'level': difficulty.level,
      'level_value': difficulty.levelValue,
      'note_designer': difficulty.noteDesigner,
      'version': difficulty.version,
      'release_date': difficulty.releaseDate,
      'locked': difficulty.locked,
      'lock_type': difficulty.lockType,
      'notes': difficulty.notes != null ? _notesToJson(difficulty.notes!) : null,
    };
  }

  Map<String, dynamic> _utageToJson(LuoXueSongDifficultyUtage utage) {
    return {
      'kanji': utage.kanji,
      'description': utage.description,
      'is_buddy': utage.isBuddy,
      'level': utage.level,
      'release_date': utage.releaseDate,
      'locked': utage.locked,
      'notes': utage.notes != null ? _anyNotesToJson(utage.notes!) : null,
    };
  }

  Map<String, dynamic> _anyNotesToJson(Object notes) {
    if (notes is LuoXueSongNotes) {
      return _notesToJson(notes);
    } else if (notes is LuoXueBuddyNotes) {
      return _buddyNotesToJson(notes);
    }
    return {};
  }

  Map<String, dynamic> _buddyNotesToJson(LuoXueBuddyNotes notes) {
    return {
      'left': notes.left != null ? _notesToJson(notes.left!) : null,
      'right': notes.right != null ? _notesToJson(notes.right!) : null,
    };
  }

  Map<String, dynamic> _notesToJson(LuoXueSongNotes notes) {
    return {
      'total': notes.total,
      'tap': notes.tap,
      'hold': notes.hold,
      'slide': notes.slide,
      'touch': notes.touch,
      'break': notes.breakNote, // 注意：JSON中的字段名为break
    };
  }

  Map<String, dynamic> _genreToJson(LuoXueGenre genre) {
    return {
      'id': genre.id,
      'title': genre.title,
      'genre': genre.genre,
    };
  }

  Map<String, dynamic> _versionToJson(LuoXueVersion version) {
    return {
      'id': version.id,
      'title': version.title,
      'version': version.version,
    };
  }

  /// 确保返回的落雪曲库包含谱面 `lock_type` 字段（旧版缓存缺失时经快照刷新一次）。
  /// 刷新失败时优雅回退旧缓存，不阻塞随机段位或抽歌。
  Future<LuoXueSongEntity?> getLuoXueSongsEnsuringLockType() async {
    final current = await getLuoXueSongs();
    if (current != null && _hasLockTypeData(current)) return current;
    return await getLuoXueSongs(forceNetwork: true) ?? current;
  }

  static bool _hasLockTypeData(LuoXueSongEntity entity) {
    for (final song in entity.songs) {
      for (final d
          in song.difficulties.standard ?? const <LuoXueSongDifficulty>[]) {
        if (d.lockType != null) return true;
      }
      for (final d in song.difficulties.dx ?? const <LuoXueSongDifficulty>[]) {
        if (d.lockType != null) return true;
      }
    }
    return false;
  }

  /// 仅从内存或本地缓存读取落雪曲库（不触发网络请求），供曲库页摘要预览使用。
  Future<LuoXueSongEntity?> getCachedLuoXueSongs() async =>
      _luoXueSongEntity ?? await _loadFromCache();

  /// 仅从本地缓存读取 Buddy 宴谱的 6 位及以上 songId 集合（不触发网络请求）。
  Future<Set<String>> getCachedBuddyUtageSongIds() async {
    final entity = _luoXueSongEntity ?? await _loadFromCache();
    if (entity == null) return const {};
    return {
      for (final song in entity.songs)
        if (song.id >= 100000 &&
            (song.difficulties.utage?.any((u) => u.isBuddy) ?? false))
          song.id.toString(),
    };
  }

  // 清除缓存
  Future<void> clearCache() async {
    try {
      await LargeCacheStore.remove(CacheKeyConstant.luoxueSongsCache);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(CacheKeyConstant.luoxueSongsCacheTimestamp);
      _luoXueSongEntity = null;
      _memoryCachedAtMs = null;
    } catch (e) {
      debugPrint('Error clearing cache: $e');
    }
  }
}
