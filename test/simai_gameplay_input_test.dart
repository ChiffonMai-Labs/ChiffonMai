import 'package:flutter_test/flutter_test.dart';
import 'package:simai_flutter/simai_flutter.dart';

SimaiGameplaySession _session(String chart) {
  return SimaiGameplaySession(
    chart: SimaiConvert.deserialize(chart),
    settings: const SimaiGameplaySettings(),
  )..installSlideData({});
}

int _sensorBit(int index, NoteGroup group) =>
    SimaiGameplayInputMapper.sensorBit(
      SimaiGameplayInputMapper.sensorIndex(Location(index, group)),
    );

int _outerBit(int lane) =>
    1 << (SimaiGameplayInputMapper.outerLaneBitOffset + lane);

void main() {
  test('相邻 Touch 双押直接命中一枚即可补判，远处 Touch 仍须实际命中', () {
    final session = _session('(176){16}A1/B1/B5,E');
    final time = session.chart.noteCollections.single.time;

    expect(
      session.updatePointerMask(
        pointerId: 1,
        releasedMask: 0,
        pressedMask: _sensorBit(0, NoteGroup.aSensor),
        chartTime: time,
      ),
      isTrue,
    );

    expect(
        session.headFeedbackFor(0, 0)?.grade, SimaiJudgeGrade.criticalPerfect);
    expect(session.headFeedbackFor(0, 1)?.isGroupAssisted, isTrue);
    expect(session.headFeedbackFor(0, 2), isNull);
    session.advanceTo(time + 0.5);
    expect(session.headFeedbackFor(0, 2)?.grade, SimaiJudgeGrade.miss);
  });

  test('四枚相邻 Touch 须实际命中两枚才补判其余两枚', () {
    final session = _session('(176){16}B1/B2/B3/B4,E');
    final time = session.chart.noteCollections.single.time;

    for (var i = 0; i < 2; i++) {
      expect(
        session.updatePointerMask(
          pointerId: i,
          releasedMask: 0,
          pressedMask: _sensorBit(i, NoteGroup.bSensor),
          chartTime: time,
        ),
        isTrue,
      );
      expect(session.feedbackCount, i == 0 ? 1 : 4);
    }
    expect(session.headFeedbackFor(0, 2)?.isGroupAssisted, isTrue);
    expect(session.headFeedbackFor(0, 3)?.isGroupAssisted, isTrue);
  });

  test('Touch 多押群中无人触碰时，超时不产生辅助命中', () {
    final session = _session('(176){16}B1/B2/B3/B4,E');
    session.advanceTo(session.chart.noteCollections.single.time + 0.5);

    expect(session.feedbackCount, 4);
    for (var i = 0; i < 4; i++) {
      final record = session.feedbackAt(i);
      expect(record.grade, SimaiJudgeGrade.miss);
      expect(record.isGroupAssisted, isFalse);
    }
  });

  test('相邻 Touch 串允许在指腹预先覆盖后由中心跨区补判', () {
    final session = _session('(176){16}B1,E1,B5,E');
    final [first, second, distant] = session.chart.noteCollections
        .map((collection) => collection.time)
        .toList();
    final b1 = _sensorBit(0, NoteGroup.bSensor);
    final e1 = _sensorBit(0, NoteGroup.eSensor);
    final b5 = _sensorBit(4, NoteGroup.bSensor);

    expect(session.touchRunSensorMask, b1 | e1);
    session.updatePointerMask(
      pointerId: 1,
      releasedMask: 0,
      pressedMask: b1 | e1 | b5,
      chartTime: first - 0.1,
    );
    expect(session.headFeedbackFor(0, 0), isNotNull);
    expect(session.headFeedbackFor(1, 0), isNull);
    expect(
      session.updatePointerMask(
        pointerId: 1,
        releasedMask: 0,
        pressedMask: 0,
        touchSweepMask: e1,
        allowOuterButtonHeadJudge: false,
        chartTime: second,
      ),
      isTrue,
    );
    expect(
        session.headFeedbackFor(1, 0)?.grade, SimaiJudgeGrade.criticalPerfect);
    expect(
      session.updatePointerMask(
        pointerId: 1,
        releasedMask: 0,
        pressedMask: 0,
        touchSweepMask: b5,
        allowOuterButtonHeadJudge: false,
        chartTime: distant,
      ),
      isFalse,
    );
    expect(session.headFeedbackFor(2, 0), isNull);
  });

  for (final source in SimaiGameplayInputSource.values) {
    test('176 BPM 32 分纵连在手指交叠、略迟时仍逐键判定（${source.name}）', () {
      final session = _session('(176){32}1,1,1,1,E');
      final times = session.chart.noteCollections.map((n) => n.time).toList();
      expect(times[1] - times[0], closeTo(60 / 176 / 8, 1e-9));

      for (var i = 0; i < times.length; i++) {
        final eventTime = times[i] + 0.027;
        expect(
          session.pressLane(
            lane: 0,
            pointerId: i,
            chartTime: eventTime,
            source: source,
          ),
          isTrue,
        );
        expect(
            session.headFeedbackFor(i, 0)?.offsetSeconds, closeTo(0.027, 1e-9));
        if (i > 0) {
          session.releaseLane(
            lane: 0,
            pointerId: i - 1,
            chartTime: eventTime,
            source: source,
          );
        }
      }
      expect(session.committedCount, 4);
    });
  }

  test('纵连偏慢 +50ms 仍按 FIFO 顺序逐键命中，不跳过前一键判 MISS', () {
    final session = _session('(150){16}1,1,1,E');
    final times = session.chart.noteCollections.map((n) => n.time).toList();
    expect(times[1] - times[0], closeTo(0.100, 1e-9));

    for (var i = 0; i < times.length; i++) {
      final eventTime = times[i] + 0.050;
      expect(
        session.pressLane(
          lane: 0,
          pointerId: i + 1,
          chartTime: eventTime,
          source: SimaiGameplayInputSource.innerA,
        ),
        isTrue,
      );
      expect(
        session.headFeedbackFor(i, 0)?.offsetSeconds,
        closeTo(0.050, 1e-9),
      );
    }
    expect(session.committedCount, 3);
  });

  test('常规 12 连纵连在双指交叠敲击下全部命中不抽键 MISS', () {
    for (final division in ['8', '16']) {
      final session = _session('(176){$division}1,1,1,1,1,1,1,1,1,1,1,1,E');
      final times = session.chart.noteCollections.map((n) => n.time).toList();
      expect(times.length, 12);

      for (var i = 0; i < times.length; i++) {
        final eventTime = times[i] + 0.015;
        expect(
          session.pressLane(
            lane: 0,
            pointerId: i + 1,
            chartTime: eventTime,
            source: SimaiGameplayInputSource.innerA,
          ),
          isTrue,
        );
        if (i > 0) {
          session.releaseLane(
            lane: 0,
            pointerId: i,
            chartTime: eventTime + 0.01,
            source: SimaiGameplayInputSource.innerA,
          );
        }
      }
      session.advanceTo(times.last + 0.5);
      expect(session.committedCount, 12);
      for (var i = 0; i < 12; i++) {
        expect(session.headFeedbackFor(i, 0)?.grade, isNot(SimaiJudgeGrade.miss));
      }
    }
  });

  test('外键按下后移动滚入同轨 A 区不提前吞掉下一键，跨轨滑擦仍可触发邻轨 Tap', () {
    final session = _session('(120){8}1,1,2,E');
    final times = session.chart.noteCollections.map((n) => n.time).toList();
    final a1 = _sensorBit(0, NoteGroup.aSensor);
    final a2 = _sensorBit(1, NoteGroup.aSensor);
    final o1 = _outerBit(0);

    // 1. 外键按下 1 轨第一颗 Note
    expect(
      session.updatePointerMask(
        pointerId: 1,
        releasedMask: 0,
        pressedMask: o1,
        chartTime: times[0],
        allowOuterButtonHeadJudge: true,
      ),
      isTrue,
    );
    expect(session.headFeedbackFor(0, 0), isNotNull);

    // 2. 在第二颗 Note 窗口内手指从外键滚入同轨 A1（move 态）：不得提前吞掉第二颗 1 轨 Note
    session.updatePointerMask(
      pointerId: 1,
      releasedMask: 0,
      pressedMask: a1,
      chartTime: times[1] - 0.05,
      allowOuterButtonHeadJudge: false,
    );
    expect(session.headFeedbackFor(1, 0), isNull);

    // 3. 同一指针在 move 态跨轨滑入 A2（此前未按住 2 轨）：仍可蹭键命中 2 轨 Note
    expect(
      session.updatePointerMask(
        pointerId: 1,
        releasedMask: o1 | a1,
        pressedMask: a2,
        chartTime: times[2],
        allowOuterButtonHeadJudge: false,
      ),
      isTrue,
    );
    expect(session.headFeedbackFor(2, 0), isNotNull);
  });

  test('超过 128 条判定反馈触发裁剪后，绝对游标仍可无漏读取最新记录', () {
    final notes = List.filled(140, '1').join(',');
    final session = _session('(180){8}$notes,E');
    final times = session.chart.noteCollections.map((n) => n.time).toList();
    for (var i = 0; i < times.length; i++) {
      session.pressLane(
        lane: 0,
        pointerId: i + 1,
        chartTime: times[i],
      );
      session.releaseLane(
        lane: 0,
        pointerId: i + 1,
        chartTime: times[i] + 0.01,
      );
    }
    expect(session.feedbackTotalCount, 140);
    expect(session.feedbackAtAbsolute(139)?.collectionIndex, 139);
  });
}
