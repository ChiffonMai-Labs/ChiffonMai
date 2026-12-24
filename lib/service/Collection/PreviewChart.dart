import '../../entity/DivingFish/Song.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/SongVariantUtil.dart';
import '../Library/SongSearchService.dart';
import 'SubMonitorPresetStore.dart';

/// 主屏、副屏共用同一个实际谱面，显示难度与查成绩的索引分开处理。
class PreviewChart {
  PreviewChart(this.song, SubMonitorChartDifficulty preferred,
      {int utageIndex = 0})
      : type = typeOf(song) {
    final count = song.level.isEmpty ? song.charts.length : song.level.length;
    final last = (count - 1).clamp(0, ChartDifficulty.reMaster);
    if (type == SubMonitorChartType.utage) {
      index = utageIndex.clamp(0, last);
      difficulty = SubMonitorChartDifficulty.utage;
    } else {
      final requested = preferred == SubMonitorChartDifficulty.utage
          ? ChartDifficulty.master
          : preferred.levelIndex;
      index = requested.clamp(0, last);
      difficulty = SubMonitorChartDifficulty.values[index];
    }
  }

  final Song song;
  final SubMonitorChartType type;
  late final int index;
  late final SubMonitorChartDifficulty difficulty;

  static SubMonitorChartType typeOf(Song song) {
    if (song.type.toUpperCase() == 'UTG') return SubMonitorChartType.utage;
    return switch (SongVariantUtil.kindOf(song)) {
      SongVariantKind.utage => SubMonitorChartType.utage,
      SongVariantKind.dx => SubMonitorChartType.deluxe,
      SongVariantKind.standard => SubMonitorChartType.standard,
    };
  }

  String get title =>
      song.basicInfo.title.isEmpty ? song.title : song.basicInfo.title;
  String get level => index < song.level.length ? song.level[index] : '-';
  String get kanji =>
      SongVariantUtil.extractUtageTag(title) ??
      RegExp(r'^【([^】]{1,2})】').firstMatch(title)?.group(1) ??
      '宴';
  bool get buddy =>
      type == SubMonitorChartType.utage &&
      (song.charts.length == 2 || kanji == '協' || title.contains('2P'));

  /// 仅在同曲有唯一对应版本时切换 ID，避免把 ST 的成绩套到 DX 或其他宴谱。
  static Future<Song?> findSong(String id, {SubMonitorChartType? type}) async {
    final cached = await MaimaiMusicDataManager().getCachedSongById(id);
    if (cached != null && (type == null || typeOf(cached) == type)) {
      return cached;
    }
    final songs = await SongSearchService.loadAllSongs();
    if (songs == null) return null;
    final current = songs.where((s) => s.id == id).firstOrNull;
    if (current == null || type == null || typeOf(current) == type) {
      return current;
    }
    final variants = SongVariantUtil.resolveVariants(
      songs,
      currentSongId: id,
      currentTitle: current.basicInfo.title,
      currentType: current.type,
    );
    final candidates = variants.map((v) => v.songId).toSet();
    return songs
        .where((s) => candidates.contains(s.id) && typeOf(s) == type)
        .singleOrNull;
  }

  SubMonitorMusicConfig applyToMusic(
    SubMonitorMusicConfig current,
    Map<String, dynamic>? record, {
    bool keepTitle = false,
  }) {
    return current.copyWith(
      songId: song.id,
      songTitle: keepTitle ? null : title,
      chartType: type,
      difficulty: difficulty,
      levelLabel: level,
      utageKanji: type == SubMonitorChartType.utage ? kanji : null,
      isUtageBuddy: buddy,
      achievement: achievement(record) ?? 0,
    );
  }

  static double? achievement(Map<String, dynamic>? record) {
    final value = double.tryParse(record?['achievements']?.toString() ?? '');
    return value != null && value.isFinite && value >= 0 ? value : null;
  }

  static bool get hasLocalScores {
    final records = UserPlayDataManager().cachedData?['records'];
    return records is List && records.isNotEmpty;
  }

  Future<Map<String, dynamic>?> lookup({Map<String, dynamic>? initial}) async {
    if (initial != null &&
        initial['song_id']?.toString() == song.id &&
        initial['level_index']?.toString() == index.toString() &&
        achievement(initial) != null) {
      return initial;
    }
    final manager = UserPlayDataManager();
    await manager.getCachedUserPlayData();
    final record = manager.findRecordSync(song.id, index);
    return achievement(record) == null ? null : record;
  }
}
