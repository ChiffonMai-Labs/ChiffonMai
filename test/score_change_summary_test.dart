import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/l10n/app_localizations_zh.dart';
import 'package:my_first_flutter_app/service/History/ChartHistoryStore.dart';
import 'package:my_first_flutter_app/service/History/ScoreChangeSummary.dart';
import 'package:my_first_flutter_app/service/History/ScoreImprovementCore.dart';
import 'package:my_first_flutter_app/widgets/ScoreChangeSummaryUi.dart';

Map<String, dynamic> score(int id, double achievement,
        {String? fc = '', int ra = 300, double ds = 14}) =>
    {
      'song_id': id,
      'level_index': 3,
      'type': 'DX',
      'title': '谱面 $id',
      'level': '14',
      'ds': ds,
      'achievements': achievement,
      'dxScore': 2000,
      'fc': fc,
      'fs': '',
      'ra': ra,
    };

ScoreChangeSummary? summaryOf(ScoreRefreshDiff? diff,
        {Best50Snapshot? before, Best50Snapshot? after}) =>
    ScoreChangeSummary.build(
        accountKey: 'k',
        diff: diff!,
        best50Before: before,
        best50After: after);

void main() {
  test('首次记录只提示开始记录，不把全部成绩当成新纪录', () {
    final summary = summaryOf(ScoreImprovementHistory()
        .record([score(1, 100.6, fc: 'ap')], atMs: 1000))!;
    expect(summary.isBaseline, isTrue);
    expect(summary.entries, isEmpty);
  });

  test('没有变化、只有定数修订或只有回退时不展示', () {
    final history = ScoreImprovementHistory()
      ..record([score(1, 99)], atMs: 1000);
    expect(summaryOf(history.record([score(1, 99)], atMs: 2000)), isNull);
    expect(
        summaryOf(
            history.record([score(1, 99, ds: 14.2, ra: 305)], atMs: 3000)),
        isNull);
    expect(summaryOf(history.record([score(1, 98)], atMs: 4000)), isNull);
  });

  test('涨分：统计纪录、新谱面和进入 Best50；无前后对比时不给出这两项', () {
    final history = ScoreImprovementHistory()
      ..record([score(1, 99), score(2, 99), score(3, 99)], atMs: 1000);
    final diff = history.record(
        [score(1, 99.5), score(2, 100, ra: 310), score(3, 99), score(4, 97)],
        atMs: 2000);
    final summary = summaryOf(diff,
        before: (rating: 15610, charts: {'1/3', '3/3'}),
        after: (rating: 15628, charts: {'1/3', '2/3'}))!;
    expect(summary.improvedCount, 2);
    expect(summary.newChartCount, 1);
    expect(summary.enteredBest50Count, 1);
    expect(summary.entries.first.after.songId, 2);
    expect(
        scoreChangeSummaryText(AppLocalizationsZh(), summary),
        '与上次相比 · Rating 15610 → 15628（+18） · 2 张谱面刷新纪录'
        ' · 1 张进入 Best50');

    final unknown = summaryOf(diff)!;
    expect(unknown.ratingBefore, isNull);
    expect(unknown.enteredBest50Count, isNull);
  });

  test('首次 SSS+ / AP 需要旧记录；回退后再次达成、旧连击未知都不算首次', () {
    final history = ScoreImprovementHistory()
      ..record([score(1, 100), score(2, 100, fc: null)], atMs: 1000);
    final first = summaryOf(history.record([
      score(1, 100.5, fc: 'ap'),
      score(2, 100.1, fc: 'ap'),
      score(3, 100.8, fc: 'app'),
    ], atMs: 2000))!;
    expect(first.firstSssPlusCount, 1);
    expect(first.firstApCount, 1);
    // 隔天回退，再隔天重新达成
    const day = 86400000;
    history.record([score(1, 100)], atMs: day * 2);
    final again = summaryOf(
        history.record([score(1, 100.6, fc: 'ap')], atMs: day * 4))!;
    expect(again.improvedCount, 1);
    expect(again.firstSssPlusCount, 0);
    expect(again.firstApCount, 0);
  });

  test('前后成绩不完整时不对比 Rating', () {
    bool comparable(Set<String> previous, Set<String> incoming, int known) =>
        ScoreChangeSummary.isComparable(
            diff: ScoreRefreshDiff(baseline: false, knownCount: known),
            previousKeys: previous,
            incomingKeys: incoming);
    expect(comparable({'a', 'b'}, {'a', 'b', 'c'}, 2), isTrue);
    expect(comparable({'a', 'b'}, {'a'}, 1), isFalse);
    // c 以前记录过，上次的成绩里却没有它
    expect(comparable({'a', 'b'}, {'a', 'b', 'c'}, 3), isFalse);
    expect(comparable({}, {'a'}, 1), isFalse);
  });

  test('换数据源、换账号各自建基线；打码成绩前后不比较；补录依据排除首次', () async {
    final temp = await Directory.systemTemp.createTemp('score-change-');
    final store = ChartHistoryStore.instance;
    ChartHistoryStore.debugDirectoryOverride = temp.path;
    store.debugClearCache();
    addTearDown(() async {
      store.debugClearCache();
      ChartHistoryStore.debugDirectoryOverride = null;
      await temp.delete(recursive: true);
    });
    Future<ScoreRefreshDiff?> record(String source, String id, double value,
            {bool masked = false}) =>
        store.recordChartSnapshot({
          'records': [score(1, value)]
        }, sourceKey: source, accountId: id, masked: masked);

    expect((await record('shuiyu', 'a', 99))!.baseline, isTrue);
    expect((await record('luoxue', 'a', 100.5))!.baseline, isTrue);
    expect((await record('shuiyu', 'b', 100.5))!.baseline, isTrue);
    expect((await record('shuiyu', 'a', 99.5))!.changes, hasLength(1));
    expect(await record('shuiyu', 'a', 97, masked: true), isNull);
    store.debugClearCache(); // 重启后仍记得上次是打码成绩
    expect(await record('shuiyu', 'a', 99.5), isNull);
    await store.recordManualChartPoint(
        songId: 1,
        levelIndex: 3,
        achievement: 100.7,
        dxScore: 2100,
        tMs: 5000,
        sourceKey: 'shuiyu',
        accountId: 'a');
    final diff = (await record('shuiyu', 'a', 100.8))!;
    expect(diff.changes, hasLength(1));
    expect(diff.firstSssPlus, isEmpty);
  });
}
