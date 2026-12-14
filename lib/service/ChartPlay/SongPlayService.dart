import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';

class SongPlayService {
  // 单例模式
  static final SongPlayService _instance = SongPlayService._internal();
  factory SongPlayService() => _instance;
  SongPlayService._internal();

  // 加载所有落雪歌曲数据
  Future<Map<Song, dynamic>?> loadAllSongs() async {
    try {
      // 获取落雪歌曲数据
      final luoXueSongsManager = LuoXueSongsManager();
      final luoXueSongEntity = await luoXueSongsManager.getLuoXueSongs();
      
      if (luoXueSongEntity == null || luoXueSongEntity.songs.isEmpty) {
        return null;
      }

      // 获取缓存的歌曲数据
      final maimaiMusicManager = MaimaiMusicDataManager();
      List<Song> cachedSongs = [];
      
      if (await maimaiMusicManager.hasCachedData()) {
        cachedSongs = await maimaiMusicManager.getCachedSongs() ?? [];
      }

      // 预建 (title, type) 索引，避免对全量落雪曲库执行 O(N×M) 线性扫描
      final songByTitleAndType = <(String, String), Song>{};
      for (final song in cachedSongs) {
        songByTitleAndType.putIfAbsent(
            (song.basicInfo.title, song.type), () => song);
      }

      // 构建歌曲映射
      final Map<Song, dynamic> songMap = {};
      final random = Random();

      for (final luoXueSong in luoXueSongEntity.songs) {
        // 检查是否有standard或dx难度
        bool hasStandard = luoXueSong.difficulties.standard != null && luoXueSong.difficulties.standard!.isNotEmpty;
        bool hasDx = luoXueSong.difficulties.dx != null && luoXueSong.difficulties.dx!.isNotEmpty;
        
        if (!hasStandard && !hasDx) {
          continue;
        }

        // 随机选择类型
        String selectedType = hasStandard && hasDx 
            ? (random.nextBool() ? 'SD' : 'DX') 
            : (hasStandard ? 'SD' : 'DX');

        // 查找对应的缓存歌曲
        final matchedSong = songByTitleAndType[(luoXueSong.title, selectedType)] ??
            Song(
              id: '',
              title: luoXueSong.title,
              type: selectedType,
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
                from: luoXueSong.version.toString(),
                isNew: false,
              ),
            );

        // 将落雪歌曲信息与缓存歌曲关联
        songMap[matchedSong] = {
          'luoXueId': luoXueSong.id.toString(),
          'type': selectedType,
        };
      }

      return songMap;
    } catch (e) {
      debugPrint('加载歌曲数据失败: $e');
      return null;
    }
  }

  // 根据歌曲标题和类型查找落雪歌曲ID
  Future<String?> findLuoXueSongId(String songTitle, String songType) async {
    try {
      final songMap = await loadAllSongs();
      if (songMap == null || songMap.isEmpty) {
        return null;
      }

      // 查找匹配的歌曲
      for (var entry in songMap.entries) {
        final song = entry.key;
        if (song.basicInfo.title == songTitle && song.type == songType) {
          var luoXueId = entry.value['luoXueId'];
          return luoXueId.toString();
        }
      }

      return null;
    } catch (e) {
      debugPrint('查找落雪歌曲ID失败: $e');
      return null;
    }
  }

  /// 通过曲绘 ID（coverId）查找落雪歌曲 ID。
  ///
  /// 用于宴会场歌曲：songId 是 6 位数（如 100018），曲绘实际用的是另一个 id（如 18），
  /// 落雪那边的歌曲 ID 与曲绘 ID 是一致的，所以用 cover id 就能找到对应的落雪歌曲。
  ///
  /// 返回落雪歌曲 ID（字符串形式），找不到返回 null。
  Future<String?> findLuoXueSongIdByCoverId(String coverId) async {
    try {
      final luoXueSongsManager = LuoXueSongsManager();
      final luoXueSongEntity = await luoXueSongsManager.getLuoXueSongs();

      if (luoXueSongEntity == null || luoXueSongEntity.songs.isEmpty) {
        return null;
      }

      final coverIdInt = int.tryParse(coverId);
      if (coverIdInt == null) {
        return null;
      }

      for (final song in luoXueSongEntity.songs) {
        if (song.id == coverIdInt) {
          return song.id.toString();
        }
      }
      return null;
    } catch (e) {
      debugPrint('通过曲绘 ID 查找落雪歌曲 ID 失败: $e');
      return null;
    }
  }

  // 根据落雪歌曲ID获取歌曲信息
  Future<Map<String, dynamic>?> getSongInfoByLuoXueId(String luoXueId) async {
    try {
      // 获取落雪歌曲数据
      final luoXueSongsManager = LuoXueSongsManager();
      final luoXueSongEntity = await luoXueSongsManager.getLuoXueSongs();
      
      if (luoXueSongEntity == null || luoXueSongEntity.songs.isEmpty) {
        return null;
      }

      // 查找匹配的落雪歌曲
      final luoXueSong = luoXueSongEntity.songs.firstWhere(
        (song) => song.id.toString() == luoXueId,
      );// 获取缓存的歌曲数据
      final maimaiMusicManager = MaimaiMusicDataManager();
      List<Song> cachedSongs = [];
      
      if (await maimaiMusicManager.hasCachedData()) {
        cachedSongs = await maimaiMusicManager.getCachedSongs() ?? [];
      }

      // 查找对应的缓存歌曲（先查 SD 再兜底 DX，保持与原 firstWhere 一致）
      final matchedSong =
          maimaiMusicManager.findSongByTitleAndType(luoXueSong.title, 'SD') ??
              maimaiMusicManager.findSongByTitleAndType(luoXueSong.title, 'DX') ??
              cachedSongs
                  .where((song) => song.basicInfo.title == luoXueSong.title)
                  .firstOrNull;

      return {
        'luoXueSong': luoXueSong,
        'maimaiSong': matchedSong,
      };
    } catch (e) {
      debugPrint('获取歌曲信息失败: $e');
      return null;
    }
  }
}