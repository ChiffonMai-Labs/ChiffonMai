import 'package:flutter_test/flutter_test.dart';
import 'package:simai_flutter/simai_flutter.dart';

void main() {
  test('绝赞 HOLD 在头部安排一次判定音效，普通 HOLD 仍在尾部安排', () {
    final chart = SimaiConvert.deserialize('(120){4}1bh[4:1],2h[4:1],E');
    final timeline = SimaiAutoPlayTimeline.build(
      chart,
      SimaiAutoPlayMode.allCriticalPerfect,
    );
    const offsetMs = 25;
    final events = buildSimaiJudgementSoundEvents(
      chart: chart,
      autoPlayTimeline: timeline,
      userOffsetMs: offsetMs,
    );
    final breakHead = chart.noteCollections.first.time;
    final normalTail =
        chart.noteCollections.last.time + chart.noteCollections.last[0].length!;

    expect(timeline.events.first.targetTime, greaterThan(breakHead));
    expect(events.map((event) => event.kind), [
      SimaiJudgementSoundKind.breakCriticalPerfect,
      SimaiJudgementSoundKind.perfect,
    ]);
    expect(events.map((event) => event.timeUs), [
      (breakHead * 1000000).round() + offsetMs * 1000,
      (normalTail * 1000000).round() + offsetMs * 1000,
    ]);
  });
}
