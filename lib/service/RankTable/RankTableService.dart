import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../api/ApiUrls.dart';
import '../../entity/LuoXue/LuoXueSongEntity.dart';
import '../../utils/ApiClient.dart';
import '../../utils/JsonIsolate.dart';

class RankData {
  final String name;
  final List<String> songIds;
  final List<int> levelIndexes;
  final int initialHp;
  final int greatDamage;
  final int goodDamage;
  final int missDamage;
  final int healAmount;

  RankData({
    required this.name,
    required this.songIds,
    required this.levelIndexes,
    required this.initialHp,
    required this.greatDamage,
    required this.goodDamage,
    required this.missDamage,
    required this.healAmount,
  });
}

/// 随机段位认定的定数与难度抽选范围。
@immutable
class RandomRankLevelRange {
  final double minLevel;
  final double maxLevel;
  final List<int> difficulties;

  const RandomRankLevelRange({
    required this.minLevel,
    required this.maxLevel,
    required this.difficulties,
  });

  factory RandomRankLevelRange.fromJson(Map<String, dynamic> json) =>
      RandomRankLevelRange(
        minLevel: (json['min_level'] as num).toDouble(),
        maxLevel: (json['max_level'] as num).toDouble(),
        difficulties: (json['difficulties'] as List<dynamic>)
            .map((e) => (e as num).toInt())
            .toList(growable: false),
      );
}

/// 落雪查分器「随机段位认定」档位定义。
@immutable
class RandomRankCourse {
  final int id;
  final String name;
  final int initialHp;
  final int greatDamage;
  final int goodDamage;
  final int missDamage;
  final int healAmount;
  final int trackCount;
  final List<RandomRankLevelRange> levelRanges;

  const RandomRankCourse({
    required this.id,
    required this.name,
    required this.initialHp,
    required this.greatDamage,
    required this.goodDamage,
    required this.missDamage,
    required this.healAmount,
    this.trackCount = 4,
    required this.levelRanges,
  });

  double get minLevel => levelRanges.isEmpty
      ? 0
      : levelRanges.map((r) => r.minLevel).reduce((a, b) => a < b ? a : b);

  double get maxLevel => levelRanges.isEmpty
      ? 0
      : levelRanges.map((r) => r.maxLevel).reduce((a, b) => a > b ? a : b);

  List<int> get difficulties {
    final result = <int>[];
    for (final range in levelRanges) {
      for (final d in range.difficulties) {
        if (!result.contains(d)) result.add(d);
      }
    }
    result.sort();
    return result;
  }

  bool get isExpert {
    final diffs = difficulties;
    return diffs.contains(2) && !diffs.contains(3) && !diffs.contains(4);
  }

  bool get isMaster {
    final diffs = difficulties;
    return diffs.contains(3) || diffs.contains(4);
  }

  /// 按每段 `(difficulties, minLevel..maxLevel)` 配对匹配，避免多区间合并后扩宽范围。
  bool matchesChart(int difficulty, double levelValue) {
    for (final range in levelRanges) {
      if (range.difficulties.contains(difficulty) &&
          levelValue >= range.minLevel - 1e-6 &&
          levelValue <= range.maxLevel + 1e-6) {
        return true;
      }
    }
    return false;
  }

  String get levelRangeText =>
      '${minLevel.toStringAsFixed(1)}–${maxLevel.toStringAsFixed(1)}';

  /// 紧凑显示用等级名（如 `EXPERT初級` -> `初級`）。
  String get tierShortLabel {
    for (final suffix in const ['超上級', '超上级', '上級', '上级', '中級', '中级', '初級', '初级']) {
      if (name.endsWith(suffix)) return suffix;
    }
    return name;
  }

  static RandomRankCourse? tryFromJson(Map<String, dynamic> json) {
    try {
      final id = (json['id'] as num).toInt();
      final name = json['name'] as String;
      final damage = json['damage'] as Map<String, dynamic>;
      final rawRanges = json['level_ranges'] as List<dynamic>;
      final ranges = rawRanges
          .map((e) => RandomRankLevelRange.fromJson(e as Map<String, dynamic>))
          .toList(growable: false);
      if (ranges.isEmpty) return null;
      return RandomRankCourse(
        id: id,
        name: name,
        initialHp: (json['life'] as num).toInt(),
        greatDamage: (damage['great'] as num).toInt(),
        goodDamage: (damage['good'] as num).toInt(),
        missDamage: (damage['miss'] as num).toInt(),
        healAmount: (json['recover'] as num).toInt(),
        levelRanges: ranges,
      );
    } catch (_) {
      return null;
    }
  }
}

/// 随机段位池中被排除的锁定谱面。
@immutable
class RandomRankExcludedChart {
  /// 项目内统一歌曲 ID（DX 谱带 1xxxx 前缀）。
  final String songId;
  final int lxnsSongId;
  final String title;
  final String type;
  final int levelIndex;
  final double levelValue;
  final int? lockType;

  const RandomRankExcludedChart({
    required this.songId,
    required this.lxnsSongId,
    required this.title,
    required this.type,
    required this.levelIndex,
    required this.levelValue,
    this.lockType,
  });
}

class RankListService {
  /// 舞萌DX 2027（CiRCLE）落雪查分器「随机段位认定」内置默认数据（离线立即可用）。
  static const List<RandomRankCourse> defaultRandomCourses = [
    RandomRankCourse(
      id: 602201,
      name: 'EXPERT初級',
      initialHp: 700,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 50,
      levelRanges: [
        RandomRankLevelRange(minLevel: 7.0, maxLevel: 9.6, difficulties: [2]),
      ],
    ),
    RandomRankCourse(
      id: 602202,
      name: 'EXPERT中級',
      initialHp: 600,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 50,
      levelRanges: [
        RandomRankLevelRange(minLevel: 9.7, maxLevel: 11.6, difficulties: [2]),
      ],
    ),
    RandomRankCourse(
      id: 602203,
      name: 'EXPERT上級',
      initialHp: 500,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 50,
      levelRanges: [
        RandomRankLevelRange(minLevel: 11.7, maxLevel: 12.5, difficulties: [2]),
      ],
    ),
    RandomRankCourse(
      id: 602204,
      name: 'EXPERT超上級',
      initialHp: 400,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 50,
      levelRanges: [
        RandomRankLevelRange(minLevel: 12.6, maxLevel: 13.9, difficulties: [2]),
      ],
    ),
    RandomRankCourse(
      id: 602301,
      name: 'MASTER初級',
      initialHp: 700,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 50,
      levelRanges: [
        RandomRankLevelRange(
            minLevel: 10.0, maxLevel: 11.9, difficulties: [3, 4]),
      ],
    ),
    RandomRankCourse(
      id: 602302,
      name: 'MASTER中級',
      initialHp: 500,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 50,
      levelRanges: [
        RandomRankLevelRange(
            minLevel: 12.0, maxLevel: 13.2, difficulties: [3, 4]),
      ],
    ),
    RandomRankCourse(
      id: 602303,
      name: 'MASTER上級',
      initialHp: 300,
      greatDamage: 2,
      goodDamage: 2,
      missDamage: 5,
      healAmount: 20,
      levelRanges: [
        RandomRankLevelRange(
            minLevel: 13.3, maxLevel: 14.4, difficulties: [3, 4]),
      ],
    ),
    RandomRankCourse(
      id: 602304,
      name: 'MASTER超上級',
      initialHp: 100,
      greatDamage: 2,
      goodDamage: 3,
      missDamage: 5,
      healAmount: 20,
      levelRanges: [
        RandomRankLevelRange(
            minLevel: 14.5, maxLevel: 14.9, difficulties: [3, 4]),
      ],
    ),
  ];

  static List<RandomRankCourse>? _remoteRandomCourses;
  static Future<List<RandomRankCourse>>? _randomCoursesFetch;

  List<RandomRankCourse> getRandomCourses() =>
      _remoteRandomCourses ?? defaultRandomCourses;

  List<String> getRandomRankOptions() =>
      [for (final course in getRandomCourses()) course.name];

  RandomRankCourse? getRandomCourse(String rankName) {
    for (final course in getRandomCourses()) {
      if (course.name == rankName) return course;
    }
    return null;
  }

  /// 从落雪查分器拉取最新「随机段位认定」定义，失败时静默回退内置默认数据。
  Future<List<RandomRankCourse>> fetchRandomCourses() {
    final cached = _remoteRandomCourses;
    if (cached != null) return Future.value(cached);
    final inFlight = _randomCoursesFetch;
    if (inFlight != null) return inFlight;

    final future = () async {
      try {
        final response = await ApiClient.get(
          Uri.parse(ApiUrls.LuoXueCoursesApi),
          timeout: const Duration(seconds: 6),
        );
        if (response.statusCode != 200) return getRandomCourses();
        final decoded =
            await decodeJsonInBackground(utf8.decode(response.bodyBytes));
        if (decoded is! Map || decoded['courses'] is! List) {
          return getRandomCourses();
        }
        final parsed = <RandomRankCourse>[];
        for (final raw in decoded['courses'] as List<dynamic>) {
          if (raw is! Map) continue;
          final map = Map<String, dynamic>.from(raw);
          if (map['category'] != '随机段位认定') continue;
          final course = RandomRankCourse.tryFromJson(map);
          if (course != null) parsed.add(course);
        }
        if (parsed.isNotEmpty) {
          _remoteRandomCourses = List<RandomRankCourse>.unmodifiable(parsed);
        }
      } catch (e) {
        debugPrint('[RankListService] 拉取落雪随机段位失败，使用内置数据: $e');
      }
      return getRandomCourses();
    }();
    _randomCoursesFetch = future;
    return future.whenComplete(() => _randomCoursesFetch = null);
  }

  /// 按落雪随机段位规则统一统计曲池总数、可抽谱面允许集合与被排除锁定谱面（lock_type 为 2 或 4）。
  ({
    int totalCharts,
    Set<(String songId, int levelIndex)> allowedCharts,
    List<RandomRankExcludedChart> excluded,
  }) computeRandomCoursePoolDetail(
    RandomRankCourse course,
    LuoXueSongEntity entity,
  ) {
    var totalCharts = 0;
    final allowedCharts = <(String songId, int levelIndex)>{};
    final excluded = <RandomRankExcludedChart>[];

    void scan(
      LuoXueSong song,
      String songId,
      String type,
      List<LuoXueSongDifficulty>? charts,
    ) {
      for (final chart in charts ?? const <LuoXueSongDifficulty>[]) {
        final lv = chart.levelValue.toDouble();
        if (!course.matchesChart(chart.difficulty, lv)) continue;
        totalCharts++;
        // 与落雪前端一致：仅将 locked 且 lock_type 为 2 / 4 的谱面列入排除曲目。
        if (chart.locked == true &&
            (chart.lockType == 2 || chart.lockType == 4)) {
          excluded.add(
            RandomRankExcludedChart(
              songId: songId,
              lxnsSongId: song.id,
              title: song.title,
              type: type,
              levelIndex: chart.difficulty,
              levelValue: lv,
              lockType: chart.lockType,
            ),
          );
        } else {
          allowedCharts.add((songId, chart.difficulty));
        }
      }
    }

    for (final song in entity.songs) {
      if (song.disabled == true) continue;
      final id = song.id;
      scan(song, '$id', 'SD', song.difficulties.standard);
      final dxSongId = '${id < 10000 ? id + 10000 : id}';
      scan(song, dxSongId, 'DX', song.difficulties.dx);
    }

    excluded.sort((a, b) {
      final idCmp = a.lxnsSongId.compareTo(b.lxnsSongId);
      if (idCmp != 0) return idCmp;
      final typeCmp = a.type.compareTo(b.type);
      return typeCmp != 0 ? typeCmp : a.levelIndex.compareTo(b.levelIndex);
    });
    return (
      totalCharts: totalCharts,
      allowedCharts: allowedCharts,
      excluded: excluded,
    );
  }

  /// 按落雪随机段位规则统计曲池谱面总数与被排除的锁定谱面（lock_type 为 2 或 4）。
  ({int totalCharts, List<RandomRankExcludedChart> excluded})
      computeRandomCoursePool(
    RandomRankCourse course,
    LuoXueSongEntity entity,
  ) {
    final detail = computeRandomCoursePoolDetail(course, entity);
    return (totalCharts: detail.totalCharts, excluded: detail.excluded);
  }

  /// 返回该随机段位允许抽取的 `(songId, levelIndex)` 键集合。
  Set<(String songId, int levelIndex)> allowedChartKeys(
    RandomRankCourse course,
    LuoXueSongEntity entity,
  ) =>
      computeRandomCoursePoolDetail(course, entity).allowedCharts;

  /// 返回该随机段位需排除的 `(songId, levelIndex)` 键集合。
  Set<(String songId, int levelIndex)> excludedChartKeys(
    RandomRankCourse course,
    LuoXueSongEntity entity,
  ) {
    final pool = computeRandomCoursePoolDetail(course, entity);
    return {
      for (final item in pool.excluded) (item.songId, item.levelIndex),
    };
  }

  List<String> getRankOptions() {
    return [
      '初段',
      '二段',
      '三段',
      '四段',
      '五段',
      '六段',
      '七段',
      '八段',
      '九段',
      '十段',
      '真初段',
      '真二段',
      '真三段',
      '真四段',
      '真五段',
      '真六段',
      '真七段',
      '真八段',
      '真九段',
      '真十段',
      '真皆传',
      '里皆传',
    ];
  }

  RankData? getRankData(String rankName) {
    // 舞萌DX 2027（CiRCLE 无印）段位认定课题曲与 LIFE 规则
    final rankDataMap = {
      '初段': RankData(
        name: '初段',
        songIds: ['10256', '10706', '11202', '617'],
        levelIndexes: [0, 0, 0, 0],
        initialHp: 350,
        greatDamage: 0,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 20,
      ),
      '二段': RankData(
        name: '二段',
        songIds: ['11764', '11776', '11695', '11726'],
        levelIndexes: [1, 1, 1, 1],
        initialHp: 350,
        greatDamage: 0,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 20,
      ),
      '三段': RankData(
        name: '三段',
        songIds: ['11701', '11831', '535', '647'],
        levelIndexes: [1, 1, 1, 1],
        initialHp: 600,
        greatDamage: 1,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 50,
      ),
      '四段': RankData(
        name: '四段',
        songIds: ['11698', '311', '11765', '417'],
        levelIndexes: [2, 2, 2, 2],
        initialHp: 700,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 50,
      ),
      '五段': RankData(
        name: '五段',
        songIds: ['599', '11003', '11688', '11583'],
        levelIndexes: [2, 2, 2, 2],
        initialHp: 700,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 50,
      ),
      '六段': RankData(
        name: '六段',
        songIds: ['11591', '750', '572', '11272'],
        levelIndexes: [2, 2, 2, 3],
        initialHp: 700,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 50,
      ),
      '七段': RankData(
        name: '七段',
        songIds: ['11271', '11261', '732', '11727'],
        levelIndexes: [3, 3, 3, 3],
        initialHp: 700,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 50,
      ),
      '八段': RankData(
        name: '八段',
        songIds: ['11365', '10204', '11545', '11512'],
        levelIndexes: [3, 3, 3, 3],
        initialHp: 700,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 20,
      ),
      '九段': RankData(
        name: '九段',
        songIds: ['11796', '11141', '11776', '446'],
        levelIndexes: [3, 3, 3, 3],
        initialHp: 800,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 30,
      ),
      '十段': RankData(
        name: '十段',
        songIds: ['682', '11536', '10602', '379'],
        levelIndexes: [3, 3, 3, 3],
        initialHp: 900,
        greatDamage: 2,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 30,
      ),
      '真初段': RankData(
        name: '真初段',
        songIds: ['11010', '11603', '11839', '136'],
        levelIndexes: [3, 3, 3, 2],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真二段': RankData(
        name: '真二段',
        songIds: ['791', '11362', '191', '11198'],
        levelIndexes: [3, 3, 2, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真三段': RankData(
        name: '真三段',
        songIds: ['11260', '794', '239', '726'],
        levelIndexes: [3, 3, 2, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真四段': RankData(
        name: '真四段',
        songIds: ['764', '11341', '581', '453'],
        levelIndexes: [3, 3, 2, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真五段': RankData(
        name: '真五段',
        songIds: ['10404', '11653', '448', '11724'],
        levelIndexes: [3, 3, 3, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真六段': RankData(
        name: '真六段',
        songIds: ['11763', '11770', '11177', '154'],
        levelIndexes: [4, 3, 4, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真七段': RankData(
        name: '真七段',
        songIds: ['11232', '223', '11807', '11413'],
        levelIndexes: [4, 3, 3, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真八段': RankData(
        name: '真八段',
        songIds: ['766', '592', '24', '191'],
        levelIndexes: [3, 3, 4, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真九段': RankData(
        name: '真九段',
        songIds: ['11299', '11618', '589', '11315'],
        levelIndexes: [3, 3, 4, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真十段': RankData(
        name: '真十段',
        songIds: ['11307', '365', '11470', '746'],
        levelIndexes: [3, 4, 3, 3],
        initialHp: 50,
        greatDamage: 2,
        goodDamage: 3,
        missDamage: 5,
        healAmount: 10,
      ),
      '真皆传': RankData(
        name: '真皆传',
        songIds: ['773', '11745', '11311', '11753'],
        levelIndexes: [3, 3, 3, 3],
        initialHp: 50,
        greatDamage: 1,
        goodDamage: 3,
        missDamage: 10,
        healAmount: 5,
      ),
      '里皆传': RankData(
        name: '里皆传',
        songIds: ['834', '11818', '11662', '11663'],
        levelIndexes: [4, 3, 3, 4],
        initialHp: 10,
        greatDamage: 1,
        goodDamage: 3,
        missDamage: 10,
        healAmount: 0,
      ),
    };

    return rankDataMap[rankName];
  }
}
