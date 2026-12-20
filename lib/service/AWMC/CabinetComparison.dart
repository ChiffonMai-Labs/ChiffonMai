import '../../utils/ChartDifficulty.dart';
import '../../utils/SongFilterUtil.dart';
import 'AwmcQuickSyncCore.dart';

typedef CabinetMatch = ({
  String title,
  AwmcQuickScore rival,
  int mine,
  int? dx
});

/// 只比较共同普通谱面，不计算对方 Rating，不补造 FC、FS。
class CabinetComparison {
  final _mine = <(int, int), ({String title, int achievement, int? dx})>{};
  final _matches = <(int, int), CabinetMatch>{};
  final _seen = <int>{};
  int next = 0;
  bool get hasMine => _mine.isNotEmpty;
  bool get started => _seen.isNotEmpty;

  CabinetComparison(List records) {
    for (final row in records.whereType<Map>()) {
      final id = int.tryParse('${row['song_id']}');
      final level = ChartDifficulty.parseStandardIndex(row['level_index']);
      final percent = double.tryParse('${row['achievements']}');
      if (id == null ||
          id <= 0 ||
          level == null ||
          percent == null ||
          !percent.isFinite ||
          percent <= 0 ||
          percent > 101 ||
          ChartDifficulty.isUtageSong(id, type: row['type']?.toString()) ||
          SongFilterUtil.isArchivedRankingSong(id, hasDirectSong: true))
        continue;
      final key = (id, level);
      final achievement = (percent * 10000).round();
      final dx = int.tryParse('${row['dxScore'] ?? row['dx_score']}');
      final old = _mine[key];
      _mine[key] = (
        title: row['title']?.toString() ?? '#$id',
        achievement: old != null && old.achievement > achievement
            ? old.achievement
            : achievement,
        dx: dx == null || dx < 0 || (old?.dx ?? -1) > dx ? old?.dx : dx
      );
    }
  }

  /// 页码异常时保留已读结果，不主动发起下次计费请求。
  bool addPage(Object? data, int rivalId) {
    if (started && next == 0 || _seen.length >= 100) return false;
    if (data is! Map && data is! List) return false;
    if (data is Map &&
        data['rivalId'] != null &&
        '${data['rivalId']}' != '$rivalId') return false;
    final cursor = data is Map ? int.tryParse('${data['nextIndex'] ?? 0}') : 0;
    if (cursor == null ||
        cursor < 0 ||
        cursor > 0xFFFFFFFF ||
        (cursor != 0 && (cursor == next || _seen.contains(cursor))) ||
        (cursor == 0 &&
            data is Map &&
            (data['hasMore'] == true || data['partial'] == true))) return false;
    final scores = AwmcQuickScore.parse(data);
    if (scores.isEmpty) return false;
    for (final score in scores) {
      final key = (score.songId, score.levelIndex);
      final mine = _mine[key];
      if (mine == null) continue;
      final old = _matches[key]?.rival;
      final rival = AwmcQuickScore(
          score.songId,
          score.levelIndex,
          old != null && old.achievement > score.achievement
              ? old.achievement
              : score.achievement,
          old != null && old.dxScore > score.dxScore
              ? old.dxScore
              : score.dxScore);
      _matches[key] = (
        title: mine.title,
        rival: rival,
        mine: mine.achievement,
        dx: mine.dx
      );
    }
    _seen.add(next);
    next = cursor;
    return true;
  }

  List<CabinetMatch> get matches => _matches.values.toList()
    ..sort((a, b) => (b.mine - b.rival.achievement)
        .abs()
        .compareTo((a.mine - a.rival.achievement).abs()));
}
