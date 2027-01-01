import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/service/History/ChartHistoryCore.dart';
import 'package:my_first_flutter_app/service/History/ChartHistoryStore.dart';
import 'package:my_first_flutter_app/service/History/ChartLastPlayService.dart';
import 'package:my_first_flutter_app/service/History/RecentPlayService.dart';

void main() {
  final service = ChartLastPlayService.instance;
  final time = DateTime.utc(2026, 1, 1);
  Map<String, dynamic> row(int id, String type, {int? dx, int second = 0}) => {
        'id': id,
        'type': type,
        'level_index': 3,
        'achievements': 99.12341,
        'dx_score': dx,
        'play_time': time.add(Duration(seconds: second)).toIso8601String()
      };
  Future<List<ChartLastPlayEntry>> load(int song, {int limit = 10}) =>
      service.loadForChart(
          songId: song,
          levelIndex: 3,
          sourceKey: 'luoxue',
          accountId: '123',
          limit: limit);
  setUp(() {
    ChartHistoryStore.debugChartEventsLoader = (song, level) async => [];
    service.debugRecentLoader = (code, mode) async => null;
    service.debugHistoryLoader = (_) async => [];
  });
  tearDown(() {
    ChartHistoryStore.debugChartEventsLoader = null;
    service.debugRecentLoader = null;
    service.debugHistoryLoader = null;
  });

  test('ST、DX 和宴谱编号只偏移一次', () async {
    service.debugHistoryLoader = (h) async => h.recent
        ? [
            row(7, 'standard'),
            row(7, 'dx'),
            row(10007, 'DX', second: 1),
            row(7, 'utage'),
            row(100007, '宴', second: 1),
            {...row(7, 'ST'), 'level_index': 2}
          ]
        : [];
    expect(await load(7), hasLength(1));
    expect(await load(10007), hasLength(2));
    expect(await load(100007), hasLength(2));
    expect(await load(9), isEmpty);
  });

  test('单个缓存失败后仍按秒、达成率和 DX 分去重，时间为空排最后', () async {
    service.debugRecentLoader = (code, mode) async {
      if (mode == RecentPlayMode.recent50) throw const FormatException();
      return RecentPlayResult(records: [
        RecentPlayRecord.fromLxnsJson(row(7, 'ST', dx: 123)),
        RecentPlayRecord.fromLxnsJson({...row(7, 'ST'), 'play_time': null}),
      ], fromLocalCache: true, fromServerCache: false, usedPersonalKey: false);
    };
    service.debugHistoryLoader =
        (h) async => h.recent ? [] : [row(7, 'ST'), row(7, 'ST', second: 1)];
    ChartHistoryStore.debugChartEventsLoader = (song, level) async => [
          for (final s in [0, 1, 2])
            ChartHistoryEvent(
                tMs: time.millisecondsSinceEpoch + s * 1000 + 99,
                achievement: 99.12342,
                dxScore: 123)
        ];
    final entries = await load(7);
    expect(entries.map((e) => e.source),
        ['local_history', 'lxns_history', 'recent', 'recent']);
    expect(entries.last.playedAt, isNull);
    expect((await load(7, limit: 1)).single.playedAt!.millisecondsSinceEpoch,
        time.millisecondsSinceEpoch + 2099);
  });

  test('手动记录保留来源', () async {
    final dir = await Directory.systemTemp.createTemp('last_play_');
    ChartHistoryStore.debugDirectoryOverride = dir.path;
    ChartHistoryStore.debugChartEventsLoader = null;
    addTearDown(() async {
      await ChartHistoryStore.instance.invalidateCache();
      ChartHistoryStore.debugDirectoryOverride = null;
      await dir.delete(recursive: true);
    });
    await ChartHistoryStore.instance.recordManualChartPoint(
        songId: 7,
        levelIndex: 3,
        achievement: 100,
        dxScore: 123,
        tMs: time.millisecondsSinceEpoch,
        sourceKey: 'luoxue',
        accountId: '123');
    expect((await load(7)).single.source, 'manual');
  });
}
