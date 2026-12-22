import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/service/Recommend/DailyRecommendService.dart';

Song _makeSong({
  required String id,
  required List<double> ds,
  String type = 'DX',
  List<int>? cids,
  bool isExtra = false,
}) {
  return Song(
    id: id,
    title: 'Song $id',
    type: type,
    ds: ds,
    level: [for (final d in ds) d.toStringAsFixed(0)],
    cids: cids ?? [for (var i = 0; i < ds.length; i++) int.parse(id) * 10 + i],
    charts: const [],
    basicInfo: BasicInfo(
      title: 'Song $id',
      artist: 'Artist $id',
      genre: 'maimai',
      bpm: 150,
      releaseDate: '2026-01-01',
      from: 'maimai でらっくす',
      isNew: false,
    ),
    isExtra: isExtra,
  );
}

void main() {
  group('DailyRecommendService.calculateDsRangeForRating', () {
    test('无缓存或非正 Rating 返回 null 以触发全随机', () {
      expect(DailyRecommendService.calculateDsRangeForRating(null), isNull);
      expect(DailyRecommendService.calculateDsRangeForRating(0), isNull);
      expect(DailyRecommendService.calculateDsRangeForRating(-500), isNull);
    });

    test('低中超高 Rating 均返回符合直觉且有界的定数区间', () {
      expect(
        DailyRecommendService.calculateDsRangeForRating(1000),
        (minDs: 1.0, maxDs: 2.5),
      );
      expect(
        DailyRecommendService.calculateDsRangeForRating(5000),
        (minDs: 3.7, maxDs: 5.2),
      );
      expect(
        DailyRecommendService.calculateDsRangeForRating(10000),
        (minDs: 8.1, maxDs: 9.6),
      );
      expect(
        DailyRecommendService.calculateDsRangeForRating(13000),
        (minDs: 10.8, maxDs: 12.3),
      );
      expect(
        DailyRecommendService.calculateDsRangeForRating(15000),
        (minDs: 12.6, maxDs: 14.1),
      );
      expect(
        DailyRecommendService.calculateDsRangeForRating(16000),
        (minDs: 13.5, maxDs: 15.0),
      );
      expect(
        DailyRecommendService.calculateDsRangeForRating(17000),
        (minDs: 14.0, maxDs: 15.0),
      );
    });
  });

  group('DailyRecommendService.selectRecommendations', () {
    test('有 Rating 时优先选定数区间内未玩难度，并排除宴谱与 maidata 导入曲', () {
      final songs = [
        _makeSong(id: '101', ds: [5.0, 8.0, 11.2, 13.5]),
        _makeSong(id: '102', ds: [4.5, 7.5, 11.5, 13.8]),
        _makeSong(id: '103', ds: [5.5, 8.5, 11.8, 13.2]),
        _makeSong(id: '104', ds: [6.0, 9.0, 12.0, 14.0]),
        _makeSong(id: '105', ds: [5.0, 8.0, 11.0, 13.4]),
        // 6 位宴谱与 maidata 导入曲应被排除
        _makeSong(id: '100101', ds: [13.5], type: '宴'),
        _makeSong(id: '106', ds: [13.5], cids: [0]),
        _makeSong(id: '107', ds: [13.5], isExtra: true),
      ];

      // Rating 15000 -> 12.6–14.1；101 的 index 3 已玩，其余未玩
      final result = DailyRecommendService.selectRecommendations(
        allSongs: songs,
        playedKeys: {'101_3'},
        userRating: 15000,
        random: Random(42),
        count: 4,
      );

      expect(result.isRatingMatched, isTrue);
      expect(result.usedRating, 15000);
      expect(result.minDs, 12.6);
      expect(result.maxDs, 14.1);
      expect(result.picks.length, 4);
      expect(
        result.picks.map((p) => p.song.id),
        isNot(contains('101')),
      );
      expect(
        result.picks.map((p) => p.song.id),
        isNot(anyOf(contains('100101'), contains('106'), contains('107'))),
      );
      for (final pick in result.picks) {
        expect(pick.isUnplayed, isTrue);
        expect(pick.recommendedDs, inInclusiveRange(12.6, 14.1));
      }
    });

    test('区间内未玩候选不足时逐级回退：已玩区间 -> 最近定数兜底', () {
      final songs = [
        _makeSong(id: '201', ds: [6.0, 9.0, 11.5, 13.2]), // 区间内未玩
        _makeSong(id: '202', ds: [6.0, 9.0, 11.8, 13.5]), // 区间内已玩
        _makeSong(id: '203', ds: [6.0, 9.0, 11.0, 12.4]), // 低于下界 0.2
        _makeSong(id: '204', ds: [6.0, 9.0, 11.0, 14.8]), // 高于上界 0.7
      ];

      final result = DailyRecommendService.selectRecommendations(
        allSongs: songs,
        playedKeys: {'202_3'},
        userRating: 15000, // 12.6–14.1
        random: Random(7),
        count: 4,
      );

      expect(result.picks.length, 4);
      final byId = {for (final p in result.picks) p.song.id: p};
      expect(byId['201']!.recommendedLevelIndex, 3);
      expect(byId['201']!.isUnplayed, isTrue);
      expect(byId['202']!.recommendedLevelIndex, 3);
      expect(byId['202']!.isUnplayed, isFalse);
      expect(byId['203']!.recommendedLevelIndex, 3);
      expect(byId['204']!.recommendedLevelIndex, 3);
    });

    test('无缓存用户数据时全随机覆盖多种难度，且换一批优先避开上一批', () {
      final songs = [
        for (var i = 1; i <= 8; i++)
          _makeSong(id: '${300 + i}', ds: [4.0, 7.0, 10.0, 13.0, 14.2]),
      ];

      final pickedLevels = <int>{};
      for (var seed = 0; seed < 20; seed++) {
        final result = DailyRecommendService.selectRecommendations(
          allSongs: songs,
          playedKeys: const {},
          userRating: null,
          random: Random(seed),
          count: 4,
        );
        expect(result.isRatingMatched, isFalse);
        expect(result.usedRating, isNull);
        expect(result.minDs, isNull);
        expect(result.maxDs, isNull);
        for (final pick in result.picks) {
          pickedLevels.add(pick.recommendedLevelIndex);
        }
      }
      // 确认不会写死偏向最高难度，而是真正覆盖多种有效难度。
      expect(pickedLevels.length, greaterThanOrEqualTo(4));

      // 验证排除集合在候选充足时能避开上一批曲目。
      final excluded = {'301', '302', '303', '304'};
      final refreshed = DailyRecommendService.selectRecommendations(
        allSongs: songs,
        playedKeys: const {},
        userRating: null,
        random: Random(99),
        excludeSongIds: excluded,
        count: 4,
      );
      expect(refreshed.picks.length, 4);
      expect(
        refreshed.picks.every((p) => !excluded.contains(p.song.id)),
        isTrue,
      );
    });
  });
}
