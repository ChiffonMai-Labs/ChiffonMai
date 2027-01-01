import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/service/Collection/PreviewChart.dart';
import 'package:my_first_flutter_app/service/Collection/ScoreResultPresetStore.dart';
import 'package:my_first_flutter_app/service/Collection/SubMonitorPresetStore.dart';
import 'package:my_first_flutter_app/service/Collection/TrackStartPresetStore.dart';
import 'package:my_first_flutter_app/service/History/ChartLastPlayService.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const defaults = ScoreResultConfig();
  const filled = ScoreResultConfig(
    layoutMode: ScoreResultLayoutMode.circleMain,
    theme: TrackStartTheme.prism,
    songId: '42',
    songTitle: '测试曲',
    chartType: SubMonitorChartType.utage,
    difficulty: SubMonitorChartDifficulty.utage,
    levelLabel: '13',
    utageKanji: '協',
    isUtageBuddy: true,
    utageIndex: 1,
    trackNumber: 2,
    trackTotal: 3,
    achievement: 99.9,
    previousBest: 99.4,
    showNewRecord: false,
    dxScore: 102,
    maxDxScore: 120,
    dxScoreDelta: -5,
    dxStarOverride: 4,
    clearBadge: TrackStartClearBadge.fcp,
    syncBadge: TrackStartSyncBadge.fdxp,
    playerRating: 15000,
    ratingDelta: 3,
    partnerId: 27,
    mascotFallback: TrackStartMascot.happychan,
    bottomAction: ScoreResultBottomAction.skip,
    showTopSubMonitorTable: false,
    versionText: '测试版',
    judgements: ScoreResultJudgements(
      showDetails: true,
      critical: 30,
      perfect: 4,
      great: 3,
      good: 2,
      miss: 1,
      fast: 0,
      late: 3,
      maxCombo: 28,
      totalCombo: 40,
      maxSync: 36,
      totalSync: 80,
      matrix: {
        'tap': [30, 4, 3, 2, 1],
        'break': [0, 0, 0, 0, 0],
      },
    ),
  );

  test('配置与细项判定可往返，显式清空的可选字段不会恢复示例值', () {
    final restored = ScoreResultConfig.fromJson(
      jsonDecode(jsonEncode(filled)) as Map<String, dynamic>,
    );
    expect(restored.toJson(), filled.toJson());
    final details = restored.judgements;
    expect(details.matrix, filled.judgements.matrix);
    expect(
      details.hasTotals &&
          details.hasMatrix &&
          details.hasFastLate &&
          details.hasCombo &&
          details.hasSync,
      isTrue,
    );
    final cleared = restored.copyWith(
      clearSongId: true,
      clearPreviousBest: true,
      clearDxScoreDelta: true,
      clearDxStarOverride: true,
      clearRatingDelta: true,
      clearPartnerId: true,
    );
    final result = ScoreResultConfig.fromJson(cleared.toJson());
    expect([
      result.songId,
      result.previousBest,
      result.dxScoreDelta,
      result.dxStarOverride,
      result.ratingDelta,
      result.partnerId,
    ], everyElement(isNull));
  });

  test('损坏字段独立回退，过滤非法判定行并保留显式全零行', () {
    final result = ScoreResultConfig.fromJson({
      'chartType': '?',
      'achievement': false,
      'songId': 123,
      'previousBest': '错误',
      'trackNumber': 7,
      'trackTotal': 0,
      'songTitle': '保留',
      'judgements': {
        'matrix': {
          'tap': [0, 0, 0, 0, 0],
          'hold': [1],
          'slide': [1, 2, 3, 4, null],
          'touch': [0, 0, 0, 0, -1],
          'other': [1, 2, 3, 4, 5],
        },
      },
    });
    expect(
      result.toJson(),
      defaults
          .copyWith(
            songTitle: '保留',
            trackNumber: 4,
            trackTotal: 1,
            judgements: const ScoreResultJudgements(
              matrix: {
                'tap': [0, 0, 0, 0, 0],
              },
            ),
          )
          .toJson(),
    );
    expect(result.judgements.hasMatrix, isTrue);
    expect(result.judgements.showDetails, isFalse);
  });

  test('评级覆盖所有分界', () {
    final ranks = <double, String>{
      100.5: 'sssp',
      100: 'sss',
      99.5: 'ssp',
      99: 'ss',
      98: 'sp',
      97: 's',
      94: 'aaa',
      90: 'aa',
      80: 'a',
      75: 'bbb',
      70: 'bb',
      60: 'b',
      50: 'c',
      49.9999: 'd',
    };
    ranks.forEach(
      (score, key) =>
          expect(defaults.copyWith(achievement: score).rankAssetKey, key),
    );
  });

  test('星级按比例计算，手动覆盖限制在零至五星', () {
    const scores = [84, 85, 90, 93, 95, 97];
    for (var i = 0; i < scores.length; i++) {
      expect(
        defaults.copyWith(dxScore: scores[i], maxDxScore: 100).effectiveDxStars,
        i,
      );
    }
    expect(defaults.copyWith(maxDxScore: 0).effectiveDxStars, 0);
    expect(filled.effectiveDxStars, 4);
    expect(filled.copyWith(dxStarOverride: -1).effectiveDxStars, 0);
    expect(filled.copyWith(dxStarOverride: 6).effectiveDxStars, 5);
  });

  test('达标与新纪录分别处理临界值、开关和空历史', () {
    const config = ScoreResultConfig(achievement: 80, previousBest: 79);
    expect(config.isCleared, isTrue);
    expect(config.copyWith(achievement: 79.9999).isCleared, isFalse);
    expect(config.achievementDelta, 1);
    expect(config.effectiveNewRecord, isTrue);
    expect(config.copyWith(previousBest: 80).effectiveNewRecord, isFalse);
    expect(config.copyWith(showNewRecord: false).effectiveNewRecord, isFalse);
    final unknown = config.copyWith(clearPreviousBest: true);
    expect(unknown.achievementDelta, isNull);
    expect(unknown.effectiveNewRecord, isFalse);
  });

  test('选曲按实际宴谱索引计算满分，有无成绩都不沿用细项判定', () {
    final chart = PreviewChart(
      Song.fromJson({
        'id': '123456',
        'title': '【協】双人',
        'type': 'UTG',
        'level': ['12', '13+'],
        'charts': [
          {
            'notes': [1, 1, 1, 1, 1],
          },
          {
            'notes': [10, 20, 30, 40, 5],
          },
        ],
        'basic_info': <String, dynamic>{},
      }),
      SubMonitorChartDifficulty.master,
      utageIndex: 1,
    );
    final result = defaults
        .copyWith(judgements: filled.judgements)
        .applySongAndRecord(
          chart,
          {'achievements': 98.75, 'dxScore': 300, 'fc': 'FC+', 'fs': 'FS+'},
          previousBest: 96,
          playerRating: 14500,
        );
    expect(result.songId, '123456');
    expect(result.songTitle, '【協】双人');
    expect(result.chartType, SubMonitorChartType.utage);
    expect(result.difficulty, SubMonitorChartDifficulty.utage);
    expect(result.levelLabel, '13+');
    expect(result.utageKanji, '協');
    expect(result.isUtageBuddy, isTrue);
    expect(result.utageIndex, 1);
    expect(result.maxDxScore, 315);
    expect(result.achievement, 98.75);
    expect(result.dxScore, 300);
    expect(result.clearBadge, TrackStartClearBadge.fcp);
    expect(result.syncBadge, TrackStartSyncBadge.fsp);
    expect(result.previousBest, 96);
    expect(result.playerRating, 14500);
    expect(result.judgements, ScoreResultJudgements.empty);
    final empty = filled.applySongAndRecord(chart, null);
    expect(empty.achievement, 0);
    expect(empty.dxScore, 0);
    expect(empty.clearBadge, TrackStartClearBadge.none);
    expect(empty.syncBadge, TrackStartSyncBadge.none);
    expect(empty.judgements, ScoreResultJudgements.empty);
    expect(empty.effectiveDxStars, 0);
  });

  test('应用最近游玩记录时清空判定，缺失的 DX 分数保留原值', () {
    final result = filled.applyLastPlay(
      const ChartLastPlayEntry(
        achievements: 98,
        dxScore: 85,
        fc: 'ap',
        fs: 'fs',
        source: '测试',
      ),
    );
    expect(result.achievement, 98);
    expect(result.dxScore, 85);
    expect(result.clearBadge, TrackStartClearBadge.ap);
    expect(result.syncBadge, TrackStartSyncBadge.fs);
    expect(result.judgements, ScoreResultJudgements.empty);
    final sparse = result.applyLastPlay(
      const ChartLastPlayEntry(achievements: 89, source: '测试'),
    );
    expect(sparse.dxScore, 85);
    expect(sparse.clearBadge, TrackStartClearBadge.none);
    expect(sparse.syncBadge, TrackStartSyncBadge.none);
  });

  test('草稿可保存、读取和清除，损坏内容回退默认值', () async {
    SharedPreferences.setMockInitialValues({});
    final store = ScoreResultPresetStore.instance;
    expect((await store.loadDraft()).toJson(), defaults.toJson());
    await store.saveDraft(filled);
    expect((await store.loadDraft()).toJson(), filled.toJson());
    await store.clearDraft();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey(ScoreResultPresetStore.draftKey), isFalse);
    await prefs.setString(ScoreResultPresetStore.draftKey, '{');
    expect((await store.loadDraft()).toJson(), defaults.toJson());
  });
}
