import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/service/Attendance/NextPlayQueueStore.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const acctA = 'shuiyu__MTExMQ';
  const acctB = 'shuiyu__MjIyMg';
  const acctC = 'luoxue__MzMzMw';

  late String currentAccount;
  final store = NextPlayQueueStore.instance;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store.resetForTest();
    currentAccount = acctA;
    store.debugAccountKeyResolver = () async => currentAccount;
  });

  tearDown(() {
    store.resetForTest();
  });

  test('旧版 next_play_queue_v1 无缝载入默认共用队列', () async {
    SharedPreferences.setMockInitialValues({
      'next_play_queue_v1': jsonEncode([
        {
          'occurrenceId': 'legacy_1',
          'songId': '100',
          'title': 'Legacy Song',
          'artist': 'Artist',
          'difficultyIndices': [3],
        },
      ]),
    });

    await store.ensureLoaded();
    expect(store.activeBucketId, NextPlayQueueStore.sharedBucketId);
    expect(store.modeForAccount(acctA), NextPlayQueueMode.shared);
    expect(store.entries.map((e) => e.songId).toList(), ['100']);
  });

  test('启用独立队列支持空白开始与复制当前队列且不污染共用队列', () async {
    await store.add(songId: '1', title: 'Shared Song');
    final sharedOccId = store.entries.first.occurrenceId;

    // 账号 A 复制当前队列隔离
    final bucketA =
        await store.isolateAccount(accountKey: acctA, copyCurrentEntries: true);
    expect(store.activeBucketId, bucketA);
    expect(store.modeForAccount(acctA), NextPlayQueueMode.isolated);
    expect(store.entries.map((e) => e.songId).toList(), ['1']);
    expect(store.entries.first.occurrenceId, isNot(sharedOccId));

    // 修改 A 的独立队列，不影响共用队列
    await store.add(songId: '2', title: 'A Only');
    final sharedEntries = await store.entriesForAccount(acctB);
    expect(sharedEntries.map((e) => e.songId).toList(), ['1']);

    // 账号 B 空白开始隔离
    currentAccount = acctB;
    await store.activateForCurrentAccount();
    expect(store.entries.map((e) => e.songId).toList(), ['1']);
    await store.isolateAccount(accountKey: acctB, copyCurrentEntries: false);
    expect(store.entries, isEmpty);
    expect(store.modeForAccount(acctB), NextPlayQueueMode.isolated);
  });

  test('切换当前账号会切换队列并通知监听者', () async {
    await store.isolateAccount(accountKey: acctA);
    await store.add(songId: '10', title: 'Song A');

    var notifications = 0;
    void listener() => notifications++;
    store.addListener(listener);
    addTearDown(() => store.removeListener(listener));

    currentAccount = acctB;
    await store.activateForCurrentAccount();
    expect(store.entries, isEmpty);
    expect(store.activeBucketId, NextPlayQueueStore.sharedBucketId);
    expect(notifications, greaterThan(0));

    currentAccount = acctA;
    await store.activateForCurrentAccount();
    expect(store.entries.map((e) => e.songId).toList(), ['10']);
  });

  test('联动共用后离开不会破坏留存成员，再隔离不会复用旧桶冲突', () async {
    final bucketA = await store.isolateAccount(accountKey: acctA);
    await store.add(songId: '11', title: 'Group Song');

    currentAccount = acctB;
    await store.activateForCurrentAccount();
    await store.linkAccountToBucket(bucketA, accountKey: acctB);
    expect(store.modeForAccount(acctA), NextPlayQueueMode.linked);
    expect(store.modeForAccount(acctB), NextPlayQueueMode.linked);
    expect(store.entries.map((e) => e.songId).toList(), ['11']);

    // A 离开回到共用队列，B 的队列内容必须完整保留
    currentAccount = acctA;
    await store.activateForCurrentAccount();
    await store.switchAccountToShared(accountKey: acctA);
    expect(store.modeForAccount(acctA), NextPlayQueueMode.shared);
    expect(store.modeForAccount(acctB), NextPlayQueueMode.isolated);
    expect(
      (await store.entriesForAccount(acctB)).map((e) => e.songId).toList(),
      ['11'],
    );

    // A 再次隔离，新 bucketId 绝不能与 B 仍在使用的 bucketA 冲突
    final bucketA2 = await store.isolateAccount(accountKey: acctA);
    expect(bucketA2, isNot(bucketA));
    await store.add(songId: '22', title: 'A New');
    expect(
      (await store.entriesForAccount(acctB)).map((e) => e.songId).toList(),
      ['11'],
    );
  });

  test('独享队列离开时支持合并去重或直接丢弃，并清理孤立桶', () async {
    final prefs = await SharedPreferences.getInstance();
    await store.add(
      songId: '50',
      title: 'Dup Song',
      difficultyIndices: [2, 3],
      targetAchievement: 100.5,
      note: '练手感',
    );

    final bucketA =
        await store.isolateAccount(accountKey: acctA, copyCurrentEntries: false);
    await store.add(
      songId: '50',
      title: 'Dup Song',
      difficultyIndices: [3, 2],
      targetAchievement: 100.5,
      note: ' 练手感 ',
    );
    await store.add(songId: '51', title: 'Unique A');

    // 合并回共用队列：逻辑重复项跳过，独有项合并，旧桶键被 GC
    await store.switchAccountToShared(
      accountKey: acctA,
      leaveAction: NextPlayBucketLeaveAction.mergeIntoTarget,
    );
    expect(store.entries.map((e) => e.songId).toList(), ['50', '51']);
    expect(prefs.containsKey(NextPlayQueueStore.bucketPrefsKey(bucketA)), isFalse);

    // 丢弃离开：目标队列保持不变，旧桶键被 GC
    final bucketA2 = await store.isolateAccount(accountKey: acctA);
    await store.add(songId: '99', title: 'Discard Me');
    await store.switchAccountToShared(
      accountKey: acctA,
      leaveAction: NextPlayBucketLeaveAction.discardOld,
    );
    expect(store.entries.map((e) => e.songId).toList(), ['50', '51']);
    expect(
      prefs.containsKey(NextPlayQueueStore.bucketPrefsKey(bucketA2)),
      isFalse,
    );
  });

  test('删号解绑：独享桶清理、联动成员保留、共用桶不受影响', () async {
    final prefs = await SharedPreferences.getInstance();
    await store.add(songId: '1', title: 'Shared');

    final bucketA = await store.isolateAccount(accountKey: acctA);
    await store.add(songId: '2', title: 'Solo');
    await store.onAccountRemoved(acctA);
    expect(prefs.containsKey(NextPlayQueueStore.bucketPrefsKey(bucketA)), isFalse);
    expect(store.activeBucketId, NextPlayQueueStore.sharedBucketId);
    expect(store.entries.map((e) => e.songId).toList(), ['1']);

    // 联动组 B + C 删除 B，保留 C 的队列
    currentAccount = acctB;
    await store.activateForCurrentAccount();
    final groupBucket = await store.isolateAccount(accountKey: acctB);
    await store.add(songId: '3', title: 'Group');
    await store.linkAccountToBucket(groupBucket, accountKey: acctC);

    await store.onAccountRemoved(acctB);
    expect(
      prefs.containsKey(NextPlayQueueStore.bucketPrefsKey(groupBucket)),
      isTrue,
    );
    expect(
      (await store.entriesForAccount(acctC)).map((e) => e.songId).toList(),
      ['3'],
    );
    await store.onAccountRemoved(acctC);
    expect(
      prefs.containsKey(NextPlayQueueStore.bucketPrefsKey(groupBucket)),
      isFalse,
    );
  });

  test('entriesForAccount 读取非活跃账号不改变当前状态', () async {
    await store.add(songId: '10', title: 'Shared');
    await store.isolateAccount(accountKey: acctA);
    await store.add(songId: '20', title: 'A');

    final bEntries = await store.entriesForAccount(acctB);
    expect(bEntries.map((e) => e.songId).toList(), ['10']);
    expect(store.activeAccountKey, acctA);
    expect(store.entries.map((e) => e.songId).toList(), ['20']);
  });

  test('removeByOccurrenceIdAcrossBuckets 可移出非活跃队列条目', () async {
    await store.add(songId: '1', title: 'Shared Keep');
    final sharedOccId = store.entries.first.occurrenceId;

    await store.isolateAccount(accountKey: acctA);
    await store.add(songId: '2', title: 'Active Keep');

    final removed = await store.removeByOccurrenceIdAcrossBuckets(sharedOccId);
    expect(removed, isTrue);
    expect(await store.entriesForAccount(acctB), isEmpty);
    expect(store.entries.map((e) => e.songId).toList(), ['2']);
  });

  test('备份恢复 reload（含 v2 映射与旧版无映射）及损坏映射容错', () async {
    final prefs = await SharedPreferences.getInstance();
    // 损坏的 bindings JSON 容错回落到共用队列
    await prefs.setString('next_play_queue_bindings_v1', '{broken json');
    await prefs.setString(
      'next_play_queue_v1',
      jsonEncode([
        {
          'occurrenceId': 's1',
          'songId': '7',
          'title': 'Fallback Song',
        },
      ]),
    );
    await store.reload();
    expect(store.activeBucketId, NextPlayQueueStore.sharedBucketId);
    expect(store.entries.map((e) => e.songId).toList(), ['7']);

    // 模拟恢复含 v2 映射的备份
    await prefs.setString(
      'next_play_queue_bindings_v1',
      jsonEncode({acctA: 'acct_$acctA'}),
    );
    await prefs.setString(
      'next_play_queue_v2_acct_$acctA',
      jsonEncode([
        {
          'occurrenceId': 'a1',
          'songId': '88',
          'title': 'Restored A',
        },
      ]),
    );
    await store.reload();
    expect(store.modeForAccount(acctA), NextPlayQueueMode.isolated);
    expect(store.entries.map((e) => e.songId).toList(), ['88']);
  });

  test('并发 add 后立即切号写入目标为捕获的旧桶，不污染新账号', () async {
    await store.isolateAccount(accountKey: acctA);
    final addFuture = store.add(songId: '123', title: 'Race Song');
    currentAccount = acctB;
    final switchFuture = store.activateForCurrentAccount();
    await Future.wait([addFuture, switchFuture]);

    expect(store.entries, isEmpty);
    expect(
      (await store.entriesForAccount(acctA)).map((e) => e.songId).toList(),
      ['123'],
    );
  });
}
