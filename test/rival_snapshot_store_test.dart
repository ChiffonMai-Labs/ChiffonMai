import 'dart:io';
import 'package:flutter_test/flutter_test.dart' hide ComparisonResult;
import 'package:my_first_flutter_app/entity/Score/FriendComparisonResult.dart';
import 'package:my_first_flutter_app/service/Score/RivalSnapshotStore.dart';

void main() {
  final store = RivalSnapshotStore.instance;
  late Directory dir;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('rivals_');
    RivalSnapshotStore.debugDirectoryOverride = dir.path;
  });
  tearDown(() async {
    await store.clearCache();
    RivalSnapshotStore.debugDirectoryOverride = null;
    await dir.delete(recursive: true);
  });

  Future<SavedRivalProfile> save(String id) => store.saveFromComparison(
      accountKey: 'a/b',
      friendId: id,
      friendSourceKey: 'luoxue',
      comparison: ComparisonResult(
          commonCharts: [],
          myTotalCharts: 0,
          friendTotalCharts: 1,
          commonCount: 0,
          myWinCount: 0,
          friendWinCount: 0,
          tieCount: 0,
          friendNickname: '好友$id',
          friendRating: 15000,
          myRating: 0,
          friendRecordsByKey: const {
            '42_3': {
              'achievements': 100.5,
              'dxScore': 2200,
              'ra': 315,
              'fc': 'ap',
              'fs': 'fs',
              'rate': 'sssp'
            }
          }));

  test('快照落盘、账号隔离、刷新保留开关及删除', () async {
    final p = await save('7');
    expect(p.id, 'luoxue_7');
    await store.clearCache();
    final match = (await store.lookupChart(42, 3, accountKey: 'a/b')).single;
    expect(match.score.toJson(), p.scores['42_3']!.toJson());
    expect(await store.lookupChart(42, 2, accountKey: 'a/b'), isEmpty);
    expect(await store.listRivals(accountKey: 'a:b'), isEmpty);
    await store.toggleRivalEnabled(p.id, false, accountKey: 'a/b');
    expect((await save('7')).enabled, isFalse);
    expect(await store.lookupChart(42, 3, accountKey: 'a/b'), isEmpty);
    await store.toggleRivalEnabled(p.id, true, accountKey: 'a/b');
    expect(await store.lookupChart(42, 3, accountKey: 'a/b'), hasLength(1));
    await store.removeRival(p.id, accountKey: 'a/b');
    await store.clearCache();
    expect(await store.listRivals(accountKey: 'a/b'), isEmpty);
  });

  test('串行写入仅保留最近更新的五位', () async {
    await Future.wait(['1', '2', '3', '4', '5', '1', '6'].map(save));
    await store.clearCache();
    expect(
        (await store.lookupChart(42, 3, accountKey: 'a/b'))
            .map((m) => m.friendId),
        ['6', '1', '5', '4', '3']);
  });
}
