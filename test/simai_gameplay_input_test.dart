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

  test('纵连漏掉第一拍时，正好落在第二拍的输入仍判给第二键', () {
    final session = _session('(176){32}1,1,E');

    session.pressLane(
        lane: 0,
        pointerId: 1,
        chartTime: session.chart.noteCollections[1].time);

    expect(session.headFeedbackFor(0, 0), isNull);
    expect(
        session.headFeedbackFor(1, 0)?.grade, SimaiJudgeGrade.criticalPerfect);
  });

  test('普通同轨 Tap 仍需要原按压结束后才重新判定', () {
    final session = _session('(176){8}1,1,E');
    final times = session.chart.noteCollections.map((n) => n.time).toList();

    expect(
        session.pressLane(lane: 0, pointerId: 1, chartTime: times[0]), isTrue);
    expect(
        session.pressLane(lane: 0, pointerId: 2, chartTime: times[1]), isFalse);
    expect(session.headFeedbackFor(1, 0), isNull);
  });
}
