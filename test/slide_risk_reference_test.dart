import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/service/ChartPlay/ChartRiskJudge.dart';
import 'package:my_first_flutter_app/service/ChartPlay/SlideRiskCore.dart';
import 'package:my_first_flutter_app/service/ChartPlay/SlideRiskService.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<List<SlideFinding>> run(String body) =>
      SlideRiskService.analyze('$body,,,,,,,,,,,,,,,,,,,,E', () => false);

  test('与原判定一致的叠键、长按、TOUCH 和多押时间', () async {
    for (final (body, tick) in [
      ('1/1', 28),
      ('1h[4:1],1', 39),
      ('A1/A1', 28),
      ('1h[4:1],1h[4:1]', 102),
      ('1/3/5', 0),
      ('1,1', -1)
    ]) {
      final report = await SlideRiskService.report(
          '(120){32}$body,,,,,,,,,,E', () => false);
      final dynamicEvents = report.events.where((e) => !e.predicted);
      expect(report.events.where((e) => e.predicted).length, tick > 0 ? 1 : 0);
      if (tick < 0) {
        expect(dynamicEvents, isEmpty);
        continue;
      }
      expect(dynamicEvents.single.tick, tick);
      expect(dynamicEvents.single.kind,
          tick == 0 ? MuriKind.multiTouch : MuriKind.overlap);
      expect(
          ChartRiskReport.decode(jsonDecode(jsonEncode(report.encode())))
              .encode(),
          report.encode());
    }
  });
  test('11663 Re:MASTER 单点 TAP 与可单手消组的 TOUCH 原拍分配左右手', () async {
    for (final body in [
      'C1f/B3/A3/E4/8b',
      'C1f/B6/E6/A6/2b',
      'C1f/B2/A2/E3/7b',
      'A5/E6f/A6/2b',
      'A3/E4/A4/7b',
      'B4/B5/E5f/1b',
    ]) {
      final report = await SlideRiskService.report(
          '(120){8}$body,,,,,,,,E', () => false);
      expect(report.events.where((e) => e.kind == MuriKind.multiTouch),
          isEmpty, reason: body);
      expect(report.plan.steps.map((s) => s.hand), unorderedEquals([1, 2]),
          reason: body);
      expect(report.plan.steps.every((s) => s.move == MoveKind.normal), isTrue,
          reason: body);
    }
  });
  test('孤立触点、单手无法消组的整圈 TOUCH 和独立长按、滑轨仍报三手', () async {
    for (final body in [
      '1/A4/A7',
      '1/3/5',
      '1/B1/B2/B3/B4/B5/B6/B7/B8',
      '1h[4:1]/3h[4:1]/5h[4:1]',
      '1-5[4:1]/3-7[4:1]/5-1[4:1]',
    ]) {
      final report = await SlideRiskService.report(
          '(120){8}$body,,,,,,,,E', () => false);
      final events = report.events.where((e) => e.kind == MuriKind.multiTouch);
      expect(events.any((e) => e.tick == 0 && e.hands == 3), isTrue,
          reason: body);
      if (body.contains('-')) {
        expect(events.any((e) => e.tick == 90 && e.hands == 3), isTrue,
            reason: body);
      }
    }
  });
  test('相同配置按速度区分外键与撞尾，逐条对照 180 Hz 时间', () async {
    for (final bpm in [175, 257]) {
      final report = await SlideRiskService.report(
          '($bpm){8}1,1,1-3[8:1],1-7[8:1],1-4[8:1],1-6[8:1],1-5[8:7],1,,,,,,,,,,,,E',
          () => false);
      expect(report.events.where((e) => e.predicted).map((e) => e.kind),
          List.filled(3, MuriKind.slideHeadTap));
      expect(
          report.events
              .where((e) => !e.predicted)
              .map((e) => (e.kind, e.tick))
              .toList(),
          bpm == 175
              ? [
                  (MuriKind.slideHeadTap, 130),
                  (MuriKind.slideHeadTap, 161),
                  (MuriKind.slideHeadTap, 191)
                ]
              : [
                  (MuriKind.slideHeadTap, 89),
                  (MuriKind.tapOnSlide, 106),
                  (MuriKind.tapOnSlide, 127)
                ]);
    }
  });
  test('双手分配与绕行调整必须通过整谱复核', () async {
    final report = await SlideRiskService.report(
        '(240){8},4/7,3-5[8:1],,3/5,6-4[8:1],,3/6,,,,,,,,,,,E', () => false);
    expect(report.events.any((e) => e.kind == MuriKind.slideTooFast), true);
    expect(report.plan.remaining, isEmpty);
    expect(report.plan.steps.every((s) => s.hand != 0), true);
    final bend = report.plan.steps.singleWhere((s) => s.move == MoveKind.bend);
    expect(bend.points.length, 25);
    expect(bend.via, isNotEmpty);
  });
  test('长星的默认提前完成保留为慢星警告，缓存可恢复判定顺序', () async {
    final stars = await run('(85){1},2v3[2:7]/6v7[2:7]');
    expect(stars, hasLength(2));
    for (final star in stars) {
      expect(star.at, 1988);
      expect(star.early, isTrue);
      expect(star.warning, isTrue);
      expect(star.windowMs, 600);
      expect(star.route, isNotEmpty);
      expect(SlideFinding.decode(star.encode()).encode(), star.encode());
    }
  });
  test('同一条滑轨的撞尾只报告进入 A 区后 150 毫秒内的按键', () async {
    final stars = await run('(120){16}1-5[1:1]${',' * 17}5,5,5');
    expect(stars.single.tails, [(5, 67)]);
  });
  test('普通直线、Wi-Fi 和连接星均能独立结束', () async {
    for (final shape in ['1-5', '1w5', '1-5-1']) {
      final s = (await run('(120){8}$shape[1:1]')).single;
      expect(s.early, isFalse);
      expect(s.baseline, isNotNull);
      expect(s.severity, greaterThanOrEqualTo(0));
    }
  });
  test('内屏冲突保留标准时刻，TOUCH 不给出外键建议', () async {
    for (final key in ['5', 'A5']) {
      final s = (await run('(120){8}1-5[1:1],,,,,,,$key')).single;
      expect(s.at, 315);
      expect(s.early, isTrue);
      if (key == 'A5') expect(s.tryButton, isFalse);
    }
  });
}
