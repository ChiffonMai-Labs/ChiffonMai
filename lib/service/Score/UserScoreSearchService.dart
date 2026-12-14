import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../entity/DivingFish/Song.dart';

class UserScoreSearchService {
  // 单例模式
  static final UserScoreSearchService _instance = UserScoreSearchService._internal();
  factory UserScoreSearchService() => _instance;
  UserScoreSearchService._internal();

  // 从缓存获取用户游玩数据
  Future<Map<String, dynamic>?> getUserPlayData() async {
    final userPlayDataManager = UserPlayDataManager();
    return await userPlayDataManager.getCachedUserPlayData();
  }

  static double _parseNum(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  // 获取排序后的歌曲列表
  Future<List<dynamic>> getSortedSongs(
      Map<String, dynamic> userPlayData, String sortBy) async {
    if (userPlayData.containsKey('records') && userPlayData['records'] is List) {
      final rawRecords = userPlayData['records'] as List;

      // 根据排序方式进行排序（预提取排序键，避免比较器内反复解析字符串）
      switch (sortBy) {
        case 'Rating':
          final keyed = <(dynamic, int)>[
            for (final r in rawRecords) (r, (r['ra'] as num?)?.toInt() ?? 0),
          ]..sort((a, b) => b.$2.compareTo(a.$2));
          return [for (final item in keyed) item.$1];
        case '达成率':
          final keyed = <(dynamic, double)>[
            for (final r in rawRecords) (r, _parseNum(r['achievements'])),
          ]..sort((a, b) => b.$2.compareTo(a.$2));
          return [for (final item in keyed) item.$1];
        case '定数':
          final keyed = <(dynamic, double)>[
            for (final r in rawRecords) (r, _parseNum(r['ds'])),
          ]..sort((a, b) => b.$2.compareTo(a.$2));
          return [for (final item in keyed) item.$1];
        case 'DX分数达成率':
          await _initSongCache();
          _ensureSongIndex();
          final keyed = <(dynamic, double)>[
            for (final r in rawRecords) (r, calculateDXScoreRateSync(r)),
          ]..sort((a, b) => b.$2.compareTo(a.$2));
          return [for (final item in keyed) item.$1];
        default:
          final keyed = <(dynamic, int)>[
            for (final r in rawRecords) (r, (r['ra'] as num?)?.toInt() ?? 0),
          ]..sort((a, b) => b.$2.compareTo(a.$2));
          return [for (final item in keyed) item.$1];
      }
    }
    return [];
  }

  // 缓存变量与 O(1) 歌曲/满分索引
  List<Song>? _cachedSongs;
  Map<String, Song> _songById = const {};
  Map<String, List<int>> _maxDxBySongId = const {};
  int _indexedRevision = -1;

  void _ensureSongIndex() {
    final manager = MaimaiMusicDataManager();
    final songs = _cachedSongs;
    if (songs == null || songs.isEmpty) return;
    if (_indexedRevision == manager.cacheRevision && _songById.isNotEmpty) {
      return;
    }
    final byId = <String, Song>{};
    final maxDx = <String, List<int>>{};
    for (final song in songs) {
      byId[song.id] = song;
      maxDx[song.id] = [
        for (final chart in song.charts)
          chart.notes.fold<int>(0, (sum, n) => sum + n) * 3,
      ];
    }
    _songById = byId;
    _maxDxBySongId = maxDx;
    _indexedRevision = manager.cacheRevision;
  }

  // 初始化歌曲缓存（公共方法）
  Future<void> initSongCache() async {
    final manager = MaimaiMusicDataManager();
    if (_cachedSongs == null || _indexedRevision != manager.cacheRevision) {
      if (await manager.hasCachedData()) {
        _cachedSongs = await manager.getCachedSongs();
        _ensureSongIndex();
        debugPrint('缓存初始化成功，共 ${_cachedSongs?.length ?? 0} 首歌曲');
      } else {
        debugPrint('无缓存数据，尝试从API获取...');
        // 尝试从API获取数据
        bool success = await manager.fetchAndUpdateMusicData();
        if (success) {
          _cachedSongs = await manager.getCachedSongs();
          _ensureSongIndex();
          debugPrint('从API获取数据成功，共 ${_cachedSongs?.length ?? 0} 首歌曲');
        } else {
          debugPrint('从API获取数据失败');
        }
      }
    }
  }

  // 初始化歌曲缓存（私有方法）
  Future<void> _initSongCache() async {
    await initSongCache();
  }

  // 计算DX分数达成率（私有方法）
  Future<double> _calculateDXScoreRate(dynamic record) async {
    if (record == null) return 0.0;
    await _initSongCache();
    return calculateDXScoreRateSync(record);
  }
  
  // 计算DX分数达成率（公共方法）
  Future<double> calculateDXScoreRate(dynamic record) async {
    return await _calculateDXScoreRate(record);
  }

  // 计算DX分数达成率（同步公共方法）
  double calculateDXScoreRateSync(dynamic record) {
    final maxScore = calculateMaxScoreSync(record);
    final rawDx = record['dxScore'];
    final int dxScore =
        rawDx is int ? rawDx : (int.tryParse(rawDx?.toString() ?? '') ?? 0);
    return maxScore > 0 ? dxScore / maxScore : 0.0;
  }

  // 计算最大DX分（同步公共方法）：根据 notes 总和 * 3 得到满分。
  // 与 calculateDXScoreRateSync 共享同一份缓存逻辑，单独抽出来供 UI 卡片直接展示分数/满分。
  int calculateMaxScoreSync(dynamic record) {
    if (record == null) return 0;
    final String songId = record['song_id'].toString();
    final rawLevel = record['level_index'];
    final int levelIndex = rawLevel is int
        ? rawLevel
        : (int.tryParse(rawLevel?.toString() ?? '') ?? 0);

    try {
      _ensureSongIndex();
      final song = _songById[songId];
      final maxScores = _maxDxBySongId[songId];
      if (song != null && maxScores != null) {
        if (song.ds.length == 2) {
          if (maxScores.length >= 2) {
            return maxScores[0] + maxScores[1];
          }
        } else if (levelIndex >= 0 && levelIndex < maxScores.length) {
          return maxScores[levelIndex];
        }
      }
    } catch (e) {
      debugPrint('计算最大DX分时出错: $e');
    }
    return 0;
  }

  // 分页获取歌曲数据
  List<dynamic> getPagedSongs(List<dynamic> songs, int page, int pageSize) {
    int startIndex = (page - 1) * pageSize;
    int endIndex = startIndex + pageSize;
    if (startIndex >= songs.length) {
      return [];
    }
    if (endIndex > songs.length) {
      endIndex = songs.length;
    }
    return songs.sublist(startIndex, endIndex);
  }
  
  /// 连击 / 同步筛选项对应的成绩字段值（空串表示没有该评价）。
  static const Map<String, String> comboFilterValues = {
    '无连击': '',
    'FC': 'fc',
    'FC+': 'fcp',
    'AP': 'ap',
    'AP+': 'app',
  };
  static const Map<String, String> syncFilterValues = {
    '无同步': '',
    'SYNC': 'sync',
    'FS': 'fs',
    'FS+': 'fsp',
    'FDX': 'fsd',
    'FDX+': 'fsdp',
  };

  static bool _inAnyRange(
      double value, List<String> ranges, double defaultMin, double defaultMax) {
    return ranges.any((range) {
      final parts = range.split('-');
      if (parts.length != 2) return true;
      final min = double.tryParse(parts[0]) ?? defaultMin;
      final max = double.tryParse(parts[1]) ?? defaultMax;
      return value >= min && value <= max;
    });
  }

  static bool _matchesDifficulty(dynamic song, String difficulty) {
    final songId = song['song_id'].toString();
    final isUtage = songId.length == 6 && int.tryParse(songId) != null;
    if (difficulty == ChartDifficulty.utageLabel) return isUtage;
    final levelIndex = ChartDifficulty.standardIndexByLabel[difficulty];
    if (levelIndex == null) return true;
    if (song['level_index'] != levelIndex) return false;
    // 选择 BASIC 时，过滤掉 ID 为 6 位数的歌曲
    return !(difficulty == ChartDifficulty.basicLabel && isUtage);
  }

  /// 筛选歌曲。同一条件内多选取并集（满足任意一项），不同条件之间取交集。
  /// 连击和同步是两个维度，分开取并集后再取交集，例如「AP + FDX」。
  Future<List<dynamic>> filterSongs(
      List<dynamic> songs, Map<String, List<String>> filterConditions) async {
    // 初始化缓存
    await _initSongCache();
    _ensureSongIndex();
    final versions = filterConditions[appL10n.flowVersionFilter] ?? const <String>[];
    final dsRanges = filterConditions['定数筛选'] ?? const <String>[];
    final difficulties = filterConditions['难度筛选'] ?? const <String>[];
    final achievementRanges = filterConditions['达成率筛选'] ?? const <String>[];
    final combos = filterConditions['连击/同步筛选'] ?? const <String>[];
    final fcValues = {
      for (final item in combos)
        if (comboFilterValues[item] case final value?) value,
    };
    final fsValues = {
      for (final item in combos)
        if (syncFilterValues[item] case final value?) value,
    };

    return songs.where((song) {
      // 版本筛选：从缓存的音乐数据中获取版本信息
      if (versions.isNotEmpty) {
        final songId = song['song_id'].toString();
        final found = _songById[songId];
        if (found == null ||
            found.isExtra ||
            !versions.contains(found.basicInfo.from)) {
          return false;
        }
      }

      if (dsRanges.isNotEmpty &&
          !_inAnyRange(double.tryParse(song['ds'].toString()) ?? 0, dsRanges,
              1.0, 15.0)) {
        return false;
      }

      if (difficulties.isNotEmpty &&
          !difficulties.any((item) => _matchesDifficulty(song, item))) {
        return false;
      }

      if (achievementRanges.isNotEmpty &&
          !_inAnyRange(double.tryParse(song['achievements'].toString()) ?? 0,
              achievementRanges, 0, 101)) {
        return false;
      }

      if (fcValues.isNotEmpty &&
          !fcValues.contains(song['fc']?.toString().toLowerCase() ?? '')) {
        return false;
      }
      if (fsValues.isNotEmpty &&
          !fsValues.contains(song['fs']?.toString().toLowerCase() ?? '')) {
        return false;
      }
      return true;
    }).toList();
  }

  // 根据 level_index 获取对应的颜色
  Color getBorderColor(int levelIndex) {
    switch (levelIndex) {
      case ChartDifficulty.basic: // BASIC
        return Colors.green;
      case ChartDifficulty.advanced: // ADVANCED
        return Colors.yellow;
      case ChartDifficulty.expert: // EXPERT
        return Colors.red;
      case ChartDifficulty.master: // MASTER
        return Colors.purple.shade400;
      case ChartDifficulty.reMaster: // Re:MASTER
        return Colors.purple.shade200; 
      default:
        return Colors.grey;
    }
  }
}