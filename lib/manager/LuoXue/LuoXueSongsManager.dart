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

  // 请求代次与清缓存世代：防止旧请求覆盖新数据或复活已清除缓存。
  int _requestSeq = 0;
  int _committedSeq = 0;
  int _clearEpoch = 0;

  // 进行中的加载（避免并发重复解析或请求）
  Future<LuoXueSongEntity?>? _loadFuture;
  Future<LuoXueSongEntity?>? _forceLoadFuture;
  Future<({bool ok, LuoXueSongEntity? entity})>? _networkRefreshInFlight;

  @visibleForTesting
  Future<LuoXueSongEntity?> Function()? networkFetcherForTest;
  @visibleForTesting
  Future<({LuoXueSongEntity? entity, int? timestampMs})> Function()?
      cacheReaderForTest;
  @visibleForTesting
  Future<void> Function(LuoXueSongEntity entity, int timestampMs)?
      cacheWriterForTest;
  @visibleForTesting
  int Function()? nowMsProviderForTest;

  int _nowMs() =>
      nowMsProviderForTest?.call() ?? DateTime.now().millisecondsSinceEpoch;

  @visibleForTesting
  void resetForTesting() {
    _luoXueSongEntity = null;
    _memoryCachedAtMs = null;
    _requestSeq = 0;
    _committedSeq = 0;
    _clearEpoch++;
    _loadFuture = null;
    _forceLoadFuture = null;
    _networkRefreshInFlight = null;
    networkFetcherForTest = null;
    cacheReaderForTest = null;
    cacheWriterForTest = null;
    nowMsProviderForTest = null;
  }

  /// 检查内存或磁盘上的落雪曲库缓存是否仍在有效期内。
  Future<bool> isCacheValid({Duration maxAge = cacheTtl}) async {
    final now = _nowMs();
    final memAt = _memoryCachedAtMs;
    if (_luoXueSongEntity != null && memAt != null) {
      return now - memAt <= maxAge.inMilliseconds;
    }
    if (cacheReaderForTest != null) {
      final snap = await cacheReaderForTest!();
      return snap.entity != null &&
          snap.timestampMs != null &&
          now - snap.timestampMs! <= maxAge.inMilliseconds;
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
          _nowMs() - memAt <= cacheTtl.inMilliseconds) {
        return cachedEntity;
      }
      final inFlight = _loadFuture;
      if (inFlight != null) return inFlight;

      final future = _loadLuoXueSongs(forceNetwork: false);
      _loadFuture = future;
      try {
        return await future;
      } finally {
        if (identical(_loadFuture, future)) {
          _loadFuture = null;
        }
      }
    }

    final inFlightForce = _forceLoadFuture;
    if (inFlightForce != null) return inFlightForce;

    final future = _loadLuoXueSongs(forceNetwork: true);
    _forceLoadFuture = future;
    try {
      return await future;
    } finally {
      if (identical(_forceLoadFuture, future)) {
        _forceLoadFuture = null;
      }
    }
  }

  /// 协同网络刷新：并发强制刷新与公共刷新共享同一次网络请求，并校验请求代次与清缓存世代。
  Future<({bool ok, LuoXueSongEntity? entity})> _performNetworkRefresh() {
    final existing = _networkRefreshInFlight;
    if (existing != null) return existing;

    final ticket = ++_requestSeq;
    final epoch = _clearEpoch;
    late final Future<({bool ok, LuoXueSongEntity? entity})> task;
    task = () async {
      try {
        final fetched = await _fetchFromNetwork();
        if (fetched == null) {
          return (ok: false, entity: null);
        }
        // 清缓存或已有更新请求提交时，绝不写回旧结果。
        if (epoch != _clearEpoch || ticket < _committedSeq) {
          return (ok: false, entity: _luoXueSongEntity);
        }
        final savedAt = _nowMs();
        await _saveToCache(
          fetched,
          timestampMs: savedAt,
          expectedEpoch: epoch,
          ticket: ticket,
        );
        if (epoch == _clearEpoch && ticket >= _committedSeq) {
          _committedSeq = ticket;
          _luoXueSongEntity = fetched;
          _memoryCachedAtMs = savedAt;
        }
        return (ok: true, entity: fetched);
      } catch (e) {
        debugPrint('Error refreshing LuoXue songs: $e');
        return (ok: false, entity: null);
      } finally {
        if (identical(_networkRefreshInFlight, task)) {
          _networkRefreshInFlight = null;
        }
      }
    }();
    _networkRefreshInFlight = task;
    return task;
  }

  /// 供「刷新数据」流程调用：缓存有效且未要求强制刷新时跳过网络。
  Future<bool> fetchAndCache({bool forceNetwork = false}) async {
    if (!forceNetwork && await isCacheValid()) {
      debugPrint('[LuoXueSongsManager] 落雪曲库缓存有效，跳过网络刷新');
      return true;
    }
    final result = await _performNetworkRefresh();
    return result.ok;
  }

  Future<LuoXueSongEntity?> _fetchFromNetwork() async {
    if (networkFetcherForTest != null) {
      return networkFetcherForTest!();
    }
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

  Future<({LuoXueSongEntity? entity, int? timestampMs})> _readCacheSnapshot() async {
    if (cacheReaderForTest != null) {
      return cacheReaderForTest!();
    }
    final prefs = await SharedPreferences.getInstance();
    final cachedTs = prefs.getInt(CacheKeyConstant.luoxueSongsCacheTimestamp);
    final entity = await _loadFromCache();
    return (entity: entity, timestampMs: cachedTs);
  }

  Future<LuoXueSongEntity?> _loadLuoXueSongs({
    required bool forceNetwork,
  }) async {
    final epoch = _clearEpoch;
    final startTicket = ++_requestSeq;
    try {
      if (!forceNetwork) {
        final snapshot = await _readCacheSnapshot();
        if (epoch != _clearEpoch) return null;
        if (startTicket < _committedSeq && _luoXueSongEntity != null) {
          return _luoXueSongEntity;
        }
        final cachedTs = snapshot.timestampMs;
        final isFresh = cachedTs != null &&
            _nowMs() - cachedTs <= cacheTtl.inMilliseconds;
        if (isFresh && snapshot.entity != null) {
          if (startTicket >= _committedSeq && _luoXueSongEntity == null) {
            _committedSeq = startTicket;
            _luoXueSongEntity = snapshot.entity;
            _memoryCachedAtMs = cachedTs;
          }
          return _luoXueSongEntity ?? snapshot.entity;
        }
      }

      final refresh = await _performNetworkRefresh();
      if (epoch != _clearEpoch) return null;
      if (refresh.ok && refresh.entity != null) {
        return _luoXueSongEntity ?? refresh.entity;
      }

      // 网络失败回退：仅当期间未清缓存且尚无更新数据提交时才恢复磁盘旧缓存，避免覆盖新数据与时间戳。
      if (epoch == _clearEpoch &&
          startTicket >= _committedSeq &&
          _luoXueSongEntity == null) {
        final fallbackSnapshot = await _readCacheSnapshot();
        if (epoch == _clearEpoch &&
            startTicket >= _committedSeq &&
            _luoXueSongEntity == null &&
            fallbackSnapshot.entity != null) {
          _luoXueSongEntity = fallbackSnapshot.entity;
          _memoryCachedAtMs = fallbackSnapshot.timestampMs;
        }
      }
      return epoch == _clearEpoch ? _luoXueSongEntity : null;
    } catch (e) {
      debugPrint('Error fetching LuoXue songs: $e');
      if (epoch == _clearEpoch &&
          startTicket >= _committedSeq &&
          _luoXueSongEntity == null) {
        final fallbackSnapshot = await _readCacheSnapshot();
        if (epoch == _clearEpoch &&
            startTicket >= _committedSeq &&
            _luoXueSongEntity == null &&
            fallbackSnapshot.entity != null) {
          _luoXueSongEntity = fallbackSnapshot.entity;
          _memoryCachedAtMs = fallbackSnapshot.timestampMs;
        }
      }
      return epoch == _clearEpoch ? _luoXueSongEntity : null;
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
  Future<void> _saveToCache(
    LuoXueSongEntity entity, {
    int? timestampMs,
    int? expectedEpoch,
    int? ticket,
  }) async {
    try {
      final now = timestampMs ?? _nowMs();
      if (cacheWriterForTest != null) {
        if (expectedEpoch != null && expectedEpoch != _clearEpoch) return;
        if (ticket != null && ticket < _committedSeq) return;
        await cacheWriterForTest!(entity, now);
        return;
      }
      final jsonData = _entityToJson(entity);
      final encoded = await encodeJsonInBackground(jsonData);
      if (expectedEpoch != null && expectedEpoch != _clearEpoch) return;
      if (ticket != null && ticket < _committedSeq) return;
      await LargeCacheStore.writeString(
          CacheKeyConstant.luoxueSongsCache, encoded);
      if (expectedEpoch != null && expectedEpoch != _clearEpoch) return;
      if (ticket != null && ticket < _committedSeq) return;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(CacheKeyConstant.luoxueSongsCacheTimestamp, now);
      if (expectedEpoch == null || expectedEpoch == _clearEpoch) {
        if (ticket == null || ticket >= _committedSeq) {
          _memoryCachedAtMs = now;
        }
      }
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
    _clearEpoch++;
    _luoXueSongEntity = null;
    _memoryCachedAtMs = null;
    _loadFuture = null;
    _forceLoadFuture = null;
    _networkRefreshInFlight = null;
    try {
      await LargeCacheStore.remove(CacheKeyConstant.luoxueSongsCache);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(CacheKeyConstant.luoxueSongsCacheTimestamp);
    } catch (e) {
      debugPrint('Error clearing cache: $e');
    }
  }
}
