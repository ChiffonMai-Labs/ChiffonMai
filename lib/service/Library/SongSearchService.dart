import 'package:my_first_flutter_app/utils/CharterCatalog.dart';
import 'package:my_first_flutter_app/service/Library/CharterCatalogService.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcChartTagService.dart';
import 'package:my_first_flutter_app/manager/DXRating/MaiTagsManager.dart';
import 'package:my_first_flutter_app/utils/SongDetailPreferences.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/utils/DifficultyConstantFilter.dart';
import 'package:my_first_flutter_app/utils/SongQueryMatcher.dart';

// 搜索服务
class SongSearchService {
  static List<Song>? _indexedSongsRef;
  static List<PreparedSongSearchEntry> _preparedEntries = const [];
  static List<Song>? _filterCacheSongsRef;
  static final Map<bool, List<String>> _charterListCache = {};
  static final Map<bool, List<String>> _artistListCache = {};
  static final Map<bool, LibraryConstantStats> _constantStatsCache = {};

  static List<PreparedSongSearchEntry> _ensurePreparedEntries(
      List<Song> allSongs) {
    if (identical(_indexedSongsRef, allSongs)) {
      return _preparedEntries;
    }
    final entries = [
      for (final song in allSongs) PreparedSongSearchEntry(song),
    ];
    _indexedSongsRef = allSongs;
    _preparedEntries = entries;
    return entries;
  }

  static void _ensureFilterListsRef(List<Song> allSongs) {
    if (!identical(_filterCacheSongsRef, allSongs)) {
      _filterCacheSongsRef = allSongs;
      _charterListCache.clear();
      _artistListCache.clear();
      _constantStatsCache.clear();
    }
  }

  /// 获取并按曲库引用缓存各难度定数范围与可选定数集合，避免重复遍历完整曲库。
  static Future<LibraryConstantStats?> getConstantStats({
    bool extraOnly = false,
  }) async {
    try {
      final allSongs = await loadAllSongs();
      if (allSongs == null || allSongs.isEmpty) return null;
      _ensureFilterListsRef(allSongs);
      final cached = _constantStatsCache[extraOnly];
      if (cached != null) return cached;
      final scoped = extraOnly
          ? allSongs.where((song) => song.isExtra)
          : allSongs;
      return _constantStatsCache[extraOnly] =
          LibraryConstantStats.fromSongs(scoped);
    } catch (e) {
      debugPrint('统计定数范围失败: $e');
      return null;
    }
  }
  // 加载所有歌曲数据（带缓存）
  static Future<List<Song>?> loadAllSongs() async {
    try {
      // 检查是否已经通过API获取了数据（包括本地缓存）
      if (await MaimaiMusicDataManager().hasCachedData()) {
        final songs = await MaimaiMusicDataManager().getCachedSongs();
        if (songs != null && songs.isNotEmpty) return songs;
      }
      
      // 如果API数据不存在，尝试从资产文件加载JSON数据作为 fallback
      final jsonString = await rootBundle.loadString('assets/others/union-divingfish.json');
      return await compute(_parseBundledLibrary, jsonString);
    } catch (e) {
      debugPrint('加载歌曲数据失败: $e');
      return [];
    }
  }

  static List<Song> _parseBundledLibrary(String source) =>
      (jsonDecode(source) as List).map((row) => Song.fromJson(row)).toList();

  static List<String> _aliasesForSong(
    Song song,
    Map<String, List<String>> aliasMap,
  ) {
    final byBasicTitle = aliasMap[song.basicInfo.title];
    final byTitle =
        song.title == song.basicInfo.title ? null : aliasMap[song.title];
    if (byBasicTitle == null && byTitle == null) return const [];
    if (byTitle == null) return byBasicTitle!;
    if (byBasicTitle == null) return byTitle;
    return {...byBasicTitle, ...byTitle}.toList(growable: false);
  }

  // 搜索函数
  // 支持通过 [scope] 指定搜索范围；未传时向后兼容 [titleOnly]。
  static Future<List<Song>> searchSongs(
    String query, {
    bool titleOnly = false,
    SongSearchScope? scope,
  }) async {
    final normalizedQuery = normalizeSongQuery(query);
    if (normalizedQuery.isEmpty) {
      return [];
    }

    final allSongs = await loadAllSongs();
    if (allSongs == null) return [];

    final resolvedScope =
        scope ?? (titleOnly ? SongSearchScope.titleOnly : SongSearchScope.all);

    // 范围包含别名时确保缓存别名与本地别名均已加载进内存。
    final needsAliases = resolvedScope != SongSearchScope.titleOnly &&
        resolvedScope != SongSearchScope.version;
    if (needsAliases) {
      await SongAliasManager.instance.init(refreshFromNetwork: false);
    }

    await CharterCatalogService.load();
    final entries = _ensurePreparedEntries(allSongs);
    final aliasMap = needsAliases
        ? SongAliasManager.instance.aliases
        : const <String, List<String>>{};

    return [
      for (final entry in entries)
        if (matchesPreparedSongQuery(
          entry,
          normalizedQuery,
          aliases: needsAliases
              ? _aliasesForSong(entry.song, aliasMap)
              : const [],
          scope: resolvedScope,
        ))
          entry.song,
    ];
  }

  // 获取所有谱师列表（去重，按名称排序）
  static Future<List<String>> getCharterList({bool extraOnly = false}) async {
    try {
      final allSongs = await loadAllSongs();
      if (allSongs == null) return [];
      await CharterCatalogService.load();
      _ensureFilterListsRef(allSongs);
      final cached = _charterListCache[extraOnly];
      if (cached != null) return cached;

      final Set<String> charters = {};
      for (final song in allSongs) {
        if (!_includeInFilterList(song, extraOnly)) continue;
        for (var i = 0; i < song.charts.length; i++) {
          charters.addAll(CharterCatalog.current.authors(song, i));
        }
      }
      return _charterListCache[extraOnly] = charters.toList()..sort();
    } catch (e) {
      debugPrint('获取谱师列表时出错: $e');
      return [];
    }
  }

  // 获取所有曲师列表（去重，按名称排序）
  static Future<List<String>> getArtistList({bool extraOnly = false}) async {
    try {
      final allSongs = await loadAllSongs();
      if (allSongs == null) return [];
      _ensureFilterListsRef(allSongs);
      final cached = _artistListCache[extraOnly];
      if (cached != null) return cached;

      final Set<String> artists = {};
      for (final song in allSongs) {
        if (!_includeInFilterList(song, extraOnly)) continue;
        final artist = song.basicInfo.artist.trim();
        if (artist.isNotEmpty) {
          artists.add(artist);
        }
      }
      return _artistListCache[extraOnly] = artists.toList()..sort();
    } catch (e) {
      debugPrint('获取曲师列表时出错: $e');
      return [];
    }
  }

  /// 非国服入口只认 isExtra；普通查询覆盖全量曲库（含非国服与宴会场）。
  static bool _includeInFilterList(Song song, bool extraOnly) {
    if (extraOnly) return song.isExtra;
    return true;
  }

  // 根据标签筛选歌曲（支持复选，满足所选标签集中的一个即可）
  static Future<List<Song>> filterSongsByTags(
    List<int> selectedTagIds, {
    SongDetailTagSource source = SongDetailTagSource.awmc,
  }) async {
    if (selectedTagIds.isEmpty) {
      return [];
    }

    final allSongs = await loadAllSongs();
    if (allSongs == null || allSongs.isEmpty) {
      return [];
    }

    // 获取歌曲ID到标签ID列表的映射
    final songIdToTagIdsMap = source == SongDetailTagSource.dxrating
        ? await MaiTagsManager().getSongIdToTagIdsMap()
        : await AwmcChartTagService.getSongIdToTagIdsMap();
    
    // 筛选满足条件的歌曲
    return allSongs.where((song) {
      // 检查歌曲的任意谱面是否包含所选标签中的任意一个
      // 构建可能的谱面标识组合（谱面ID + 谱面类型 + 谱面难度）
      List<String> possibleKeys = [];
      
      // ST歌曲（song.id长度为5）
      if (song.id.length == 5) {
        // ST歌曲有4个难度：Basic, Advanced, Expert, Master
        for (String diff in ChartDifficulty.legacyLabels.take(4)) {
          possibleKeys.add('${song.id}#ST#$diff');
        }
      }
      // DX歌曲（song.id长度为5，type为'DX'）
      if (song.id.length == 5 && song.type == 'DX') {
        // DX歌曲额外有4个难度：Basic, Advanced, Expert, Master
        for (String diff in ChartDifficulty.legacyLabels.take(4)) {
          possibleKeys.add('${song.id}#DX#$diff');
        }
      }
      // UTAGE歌曲（song.id长度为6）
      if (song.id.length == 6) {
        // UTAGE歌曲通常只有一个谱面类型
        for (String diff in ChartDifficulty.legacyLabels.take(4)) {
          possibleKeys.add('${song.id}#UTAGE#$diff');
        }
      }

      // 检查是否有任意一个谱面标识对应的标签列表包含所选标签中的任意一个
      for (String key in possibleKeys) {
        List<int>? tagIds = songIdToTagIdsMap[key];
        if (tagIds != null && tagIds.isNotEmpty) {
          // 检查是否有交集（满足所选标签中的任意一个即可）
          for (int selectedTagId in selectedTagIds) {
            if (tagIds.contains(selectedTagId)) {
              return true;
            }
          }
        }
      }
      
      return false;
    }).toList();
  }
}
