import '../entity/Community/AppSurvey.dart';
import '../entity/DivingFish/Song.dart';
import '../service/Library/SongSearchService.dart';

/// 通用问卷乐曲选项匹配器：仅依据本机曲库动态识别单选/多选中的真实曲目选项，
/// 不硬编码任何问卷 ID、标识、候选曲目或投票结果。
class SurveySongMatcher {
  SurveySongMatcher._();

  static final RegExp _idOptionRegex =
      RegExp(r'^(?:song|music|id)[_-]?(\d{1,6})$', caseSensitive: false);
  static final RegExp _numericIdRegex = RegExp(r'^\d{1,6}$');
  static final RegExp _hashTitleRegex = RegExp(r'^#?(\d{1,6})\s+(.+)$');
  static final RegExp _parenArtistRegex = RegExp(r'^(.+?)\s*[（(]([^()（）]+)[）)]$');
  static final List<String> _separators = <String>[
    ' — ',
    ' – ',
    ' - ',
    ' · ',
    ' / ',
  ];

  static bool _preferSong(Song candidate, Song existing) {
    final candUtage = candidate.id.length >= 6;
    final existUtage = existing.id.length >= 6;
    if (candUtage != existUtage) return !candUtage;
    final candDx = candidate.type.toUpperCase() == 'DX';
    final existDx = existing.type.toUpperCase() == 'DX';
    if (candDx != existDx) return candDx;
    return false;
  }

  /// 为每道满足曲目特征阈值（至少 2 项且 >= 50% 非「其他」选项命中）的选择题返回 `optionId -> Song` 映射。
  static Future<Map<String, Map<String, Song>>> matchQuestions(
    List<SurveyQuestion> questions,
  ) async {
    final candidates = questions.where(
      (q) =>
          (q.type == SurveyQuestionType.single ||
              q.type == SurveyQuestionType.multiple) &&
          q.options.length >= 2,
    );
    if (candidates.isEmpty) return const {};

    final songs = await SongSearchService.loadAllSongs();
    if (songs == null || songs.isEmpty) return const {};

    final byId = <String, Song>{};
    final byTitle = <String, Song>{};
    final byTitleAndArtist = <String, Song>{};
    for (final song in songs) {
      byId.putIfAbsent(song.id, () => song);
      final titles = <String>{
        song.title.trim().toLowerCase(),
        song.basicInfo.title.trim().toLowerCase(),
      }..remove('');
      final artist = song.basicInfo.artist.trim().toLowerCase();
      for (final t in titles) {
        final existing = byTitle[t];
        if (existing == null || _preferSong(song, existing)) {
          byTitle[t] = song;
        }
        if (artist.isNotEmpty) {
          final pairKey = '$t\u0000$artist';
          final existingPair = byTitleAndArtist[pairKey];
          if (existingPair == null || _preferSong(song, existingPair)) {
            byTitleAndArtist[pairKey] = song;
          }
        }
      }
    }

    Song? matchOption(SurveyOption opt) {
      if (opt.allowOther) return null;
      final optId = opt.id.trim();
      final label = opt.label.trim();
      if (label.isEmpty) return null;
      final lowerLabel = label.toLowerCase();

      // 方式 A：选项 ID 显式携带歌曲 ID
      final idMatch = _idOptionRegex.firstMatch(optId);
      if (idMatch != null) {
        final hit = byId[idMatch.group(1)!];
        if (hit != null) return hit;
      } else if (_numericIdRegex.hasMatch(optId)) {
        final hit = byId[optId];
        if (hit != null &&
            lowerLabel.contains(hit.basicInfo.title.trim().toLowerCase())) {
          return hit;
        }
      }

      // 方式 B：#1234 曲名
      final hashMatch = _hashTitleRegex.firstMatch(label);
      if (hashMatch != null) {
        final hit = byId[hashMatch.group(1)!];
        if (hit != null) {
          final rest = hashMatch.group(2)!.trim().toLowerCase();
          if (rest.contains(hit.basicInfo.title.trim().toLowerCase()) ||
              rest.contains(hit.title.trim().toLowerCase())) {
            return hit;
          }
        }
      }

      // 方式 C：标签精确等于曲名
      final exact = byTitle[lowerLabel];
      if (exact != null) return exact;

      // 方式 D：曲名（曲师）
      final parenMatch = _parenArtistRegex.firstMatch(label);
      if (parenMatch != null) {
        final t = parenMatch.group(1)!.trim().toLowerCase();
        final a = parenMatch.group(2)!.trim().toLowerCase();
        final pair = byTitleAndArtist['$t\u0000$a'];
        if (pair != null) return pair;
        final byArtistFallback = byTitle[t];
        if (byArtistFallback != null &&
            byArtistFallback.basicInfo.artist.trim().toLowerCase() == a) {
          return byArtistFallback;
        }
      }

      // 方式 E：常见分隔符组合「曲名 - 曲师」或「曲师 - 曲名」
      for (final sep in _separators) {
        final idx = label.indexOf(sep);
        if (idx <= 0 || idx + sep.length >= label.length) continue;
        final left = label.substring(0, idx).trim().toLowerCase();
        final right = label.substring(idx + sep.length).trim().toLowerCase();
        final leftRight = byTitleAndArtist['$left\u0000$right'];
        if (leftRight != null) return leftRight;
        final rightLeft = byTitleAndArtist['$right\u0000$left'];
        if (rightLeft != null) return rightLeft;
      }

      return null;
    }

    final result = <String, Map<String, Song>>{};
    for (final q in candidates) {
      final eligible = q.options.where((o) => !o.allowOther).toList();
      if (eligible.length < 2) continue;
      final hits = <String, Song>{};
      for (final opt in eligible) {
        final song = matchOption(opt);
        if (song != null) hits[opt.id] = song;
      }
      if (hits.length >= 2 && hits.length * 2 >= eligible.length) {
        result[q.id] = hits;
      }
    }
    return result;
  }
}
