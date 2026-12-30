import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/service/Attendance/NextPlayQueueStore.dart';
import 'package:my_first_flutter_app/service/History/ScoreChangeSummary.dart';
import 'package:my_first_flutter_app/service/History/ScoreImprovementCore.dart';

ImprovementScore _makeScore({
  required int songId,
  required int levelIndex,
  required String title,
  required double achievement,
  double ds = 13.8,
  int ra = 300,
}) =>
    ImprovementScore({
      'song_id': songId,
      'level_index': levelIndex,
      'type': 'DX',
      'title': title,
      'level': '13+',
      'ds': ds,
      'achievements': achievement,
      'dxScore': 2500,
      'fc': 'fc',
      'fs': '',
      'ra': ra,
      'rate': 'sssp',
      'maxDxScore': 3000,
    });

void main() {
  test('matchCompletedNextPlay 按曲目与难度精确匹配、去重并正确判定目标达成', () {
    final entries = [
      DailyScoreImprovement(
        day: '2026-12-30',
        before: _makeScore(
          songId: 1001,
          levelIndex: 3,
          title: 'Pandora',
          achievement: 99.8,
        ),
        after: _makeScore(
          songId: 1001,
          levelIndex: 3,
          title: 'Pandora',
          achievement: 100.5123,
        ),
        firstAtMs: 1000,
        lastAtMs: 2000,
      ),
      DailyScoreImprovement(
        day: '2026-12-30',
        before: null,
        after: _makeScore(
          songId: 1002,
          levelIndex: 2,
          title: 'Oshama',
          achievement: 99.2,
        ),
        firstAtMs: 1000,
        lastAtMs: 2000,
      ),
      DailyScoreImprovement(
        day: '2026-12-30',
        before: null,
        after: _makeScore(
          songId: 1003,
          levelIndex: 3,
          title: 'Unlisted',
          achievement: 100.0,
        ),
        firstAtMs: 1000,
        lastAtMs: 2000,
      ),
    ];

    final queue = [
      // 限定难度 3，目标 100.5% -> 应匹配且达标
      const NextPlayEntry(
        occurrenceId: 'q1',
        songId: '1001',
        title: 'Pandora',
        artist: 'A',
        difficultyIndices: [3],
        targetAchievement: 100.5,
      ),
      // 同一首歌重复入队 -> 应去重
      const NextPlayEntry(
        occurrenceId: 'q2',
        songId: '1001',
        title: 'Pandora',
        artist: 'A',
        difficultyIndices: [3],
        targetAchievement: 100.8,
      ),
      // 仅限难度 3，而刷新的是难度 2 -> 不应匹配
      const NextPlayEntry(
        occurrenceId: 'q3',
        songId: '1002',
        title: 'Oshama',
        artist: 'B',
        difficultyIndices: [3],
        targetAchievement: 99.0,
      ),
      // 不限难度 -> 应匹配且未达标
      const NextPlayEntry(
        occurrenceId: 'q4',
        songId: '1002',
        title: 'Oshama',
        artist: 'B',
        difficultyIndices: [],
        targetAchievement: 100.0,
      ),
    ];

    final matched = ScoreChangeSummary.matchCompletedNextPlay(entries, queue);
    expect(matched.length, 2);
    expect(matched[0].songId, '1001');
    expect(matched[0].reachedTarget, isTrue);
    expect(matched[0].targetAchievement, 100.5);
    expect(matched[1].songId, '1002');
    expect(matched[1].reachedTarget, isFalse);
    expect(matched[1].targetAchievement, 100.0);
  });

  test('ScoreChangeSummary 序列化与 LatestSyncSummaryStore 账号隔离、收起与过期校验', () {
    final now = DateTime(2026, 12, 30, 18, 0);
    final summary = ScoreChangeSummary(
      accountKey: 'shuiyu:123456',
      entries: [
        DailyScoreImprovement(
          day: '2026-12-30',
          before: _makeScore(
            songId: 2001,
            levelIndex: 3,
            title: 'Test Song',
            achievement: 99.5,
          ),
          after: _makeScore(
            songId: 2001,
            levelIndex: 3,
            title: 'Test Song',
            achievement: 100.6,
          ),
          firstAtMs: 1000,
          lastAtMs: 2000,
        ),
      ],
      improvedCount: 1,
      firstSssPlusCount: 1,
      ratingBefore: 15610,
      ratingAfter: 15628,
      enteredBest50Count: 1,
      recordedAtMs: now.millisecondsSinceEpoch,
      completedNextPlay: const [
        NextPlayCompletedItem(
          songId: '2001',
          title: 'Test Song',
          levelIndex: 3,
          achievement: 100.6,
          targetAchievement: 100.5,
          reachedTarget: true,
        ),
      ],
    );

    final decoded = ScoreChangeSummary.tryFromJson(summary.toJson());
    expect(decoded, isNotNull);
    expect(decoded!.accountKey, 'shuiyu:123456');
    expect(decoded.ratingBefore, 15610);
    expect(decoded.ratingAfter, 15628);
    expect(decoded.completedNextPlay.single.reachedTarget, isTrue);

    final store = LatestSyncSummaryStore.instance;
    store.setStateForTesting(summary: decoded, dismissedAtMs: 0);
    expect(store.visibleForAccount('shuiyu:123456', now: now), isNotNull);
    expect(store.visibleForAccount('luoxue:123456', now: now), isNull);
    expect(store.visibleForAccount('', now: now), isNull);

    // 超过 7 天应过期
    final expiredNow = now.add(const Duration(days: 7, minutes: 1));
    expect(store.visibleForAccount('shuiyu:123456', now: expiredNow), isNull);

    // 手动收起后不应再展示
    store.setStateForTesting(
      summary: decoded,
      dismissedAtMs: decoded.recordedAtMs,
    );
    expect(store.visibleForAccount('shuiyu:123456', now: now), isNull);
  });
}
