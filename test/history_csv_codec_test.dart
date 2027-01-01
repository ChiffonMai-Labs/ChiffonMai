import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/service/History/ChartHistoryCore.dart';
import 'package:my_first_flutter_app/service/History/ChartHistoryStore.dart';
import 'package:my_first_flutter_app/service/History/HistoryCsvCodec.dart';

void main() {
  test('双引号、逗号、换行、末尾空字段和 BOM', () {
    const cells = ['曲名,"测试"', 'a\r\nb\nc', ''];
    final row = HistoryCsvCodec.formatRow(cells);
    expect(row, '"曲名,""测试""","a\r\nb\nc",');
    expect(HistoryCsvCodec.parseRows('\uFEFF$row\r\n$row\n'), [cells, cells]);
  });

  test('趋势往返保留毫秒和各分项，支持别名', () {
    const point = RatingPoint(
        tMs: 1770000000123,
        rating: 15000,
        best35: 10500,
        best15: 4500,
        recordCount: 55);
    final csv = HistoryCsvCodec.encodeRatingTrend([point]);
    expect(csv, startsWith('\uFEFFdate,rating,best35,best15,record_count\r\n'));
    final preview = HistoryCsvCodec.parse(csv);
    expect(preview.kind, HistoryCsvKind.ratingTrend);
    expect(preview.ratingPoints.single.toJson(), point.toJson());
    expect(
        HistoryCsvCodec.parse(
                '日期,评分,b35,new-rating,成绩数\n2026-01-01,100,70,30,5')
            .ratingPoints
            .single
            .recordCount,
        5);
  });

  test('标准谱面类型、落雪别名和中文表头', () {
    final preview = HistoryCsvCodec.parse(
        ' 歌曲ID ,曲名,谱面类型,Difficulty,达成率,DX分,游玩时间\n7,歌,standard,Re:MASTER,100.5%,500,2026-01-01\n8,曲,SD,0,98%,10,2026-01-02');
    expect(preview.kind, HistoryCsvKind.plays);
    expect(preview.validCount, 2);
    expect(preview.lxnsRows.first['level_index'], 4);
    expect(preview.lxnsRows.first['achievements'], 100.5);
    expect(preview.lxnsRows.last['type'], 'ST');
    final csv = HistoryCsvCodec.encodePlays([
      {...preview.lxnsRows.first, 'type': 'SD'},
      preview.lxnsRows.last
    ], includeBom: false);
    expect(csv, startsWith('song_id,'));
    expect(csv, isNot(contains('SD')));
    expect(csv, contains(',ST,'));
    expect(HistoryCsvCodec.parse(csv).lxnsRows, preview.lxnsRows);
    expect(preview.earliestTime, DateTime(2026));
    expect(preview.latestTime, DateTime(2026, 1, 2));
  });

  test('异常行跳过且仅保留十条原因', () {
    final preview = HistoryCsvCodec.parse([
      'id,diff,acc,created_at',
      '1,MASTER,99,2026-01-01',
      '1,?,99,2026-01-01',
      '2,1,NaN,2026-01-01',
      ...List.filled(10, '3,1,99,?'),
      '4,2,"99,2026-01-01'
    ].join('\n'));
    expect(preview.totalRows, 14);
    expect(preview.validCount, 1);
    expect(preview.skippedCount, 13);
    expect(preview.skipReasons, hasLength(10));
    expect(HistoryCsvCodec.parse('x,y\n1,2').kind, HistoryCsvKind.unknown);
  });

  test('趋势回填按秒覆盖，同日连续同值去重并落盘', () async {
    final dir = await Directory.systemTemp.createTemp('csv_');
    final store = ChartHistoryStore.instance;
    ChartHistoryStore.debugDirectoryOverride = dir.path;
    addTearDown(() async {
      await store.invalidateCache();
      ChartHistoryStore.debugDirectoryOverride = null;
      await dir.delete(recursive: true);
    });
    const points = [
      RatingPoint(tMs: 1000, rating: 100),
      RatingPoint(tMs: 1100, rating: 101),
      RatingPoint(tMs: 2000, rating: 101)
    ];
    Future<int> save() =>
        store.importRatingPoints(points, sourceKey: 'shuiyu', accountId: '123');
    expect(await save(), 1);
    await store.invalidateCache();
    expect(await save(), 0);
    expect(
        (await store.ratingSeries(sourceKey: 'shuiyu', accountId: '123'))
            .single
            .rating,
        101);
  });
}
