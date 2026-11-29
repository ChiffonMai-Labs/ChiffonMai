import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/CommonWidgetUtil.dart';
import '../../widgets/AppHeader.dart';

String attendanceRegionLabel(int index) => index.isEven ? appL10n.featureArcade : appL10n.flowStayHome;

int normalizeAttendanceCount(int count) {
  final bounded = count.clamp(2, 100);
  return bounded.isOdd ? bounded + 1 : bounded;
}

class AttendanceWheelPage extends StatefulWidget {
  const AttendanceWheelPage({super.key});
  @override
  State<AttendanceWheelPage> createState() => _AttendanceWheelPageState();
}

class _AttendanceWheelPageState extends State<AttendanceWheelPage>
    with SingleTickerProviderStateMixin {
  static const _countKey = 'attendance_wheel_region_count';
  final _random = math.Random.secure();
  late final AnimationController _controller;
  Animation<double> _rotation = const AlwaysStoppedAnimation(0);
  SharedPreferences? _prefs;
  int _count = 20;
  int? _result;
  int? _target;
  double _angle = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 4))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              // 停转后将角度规范化到 [0, 2π)，避免多轮旋转后产生浮点累积误差。
              const fullTurn = math.pi * 2;
              final normalized = _rotation.value % fullTurn;
              setState(() {
                _angle = normalized;
                _rotation = AlwaysStoppedAnimation(normalized);
                _result = _target;
              });
            }
          });
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _prefs = prefs;
      _count = normalizeAttendanceCount(prefs.getInt(_countKey) ?? 20);
    });
    if (_count != prefs.getInt(_countKey))
      await prefs.setInt(_countKey, _count);
  }

  void _setCount(int value) {
    if (_controller.isAnimating || _prefs == null) return;
    setState(() {
      _count = normalizeAttendanceCount(value);
      _result = null;
      _angle = 0;
      _rotation = const AlwaysStoppedAnimation(0);
    });
    _prefs!.setInt(_countKey, _count);
  }

  void _spin() {
    if (_controller.isAnimating || _prefs == null) return;
    final winner = _random.nextInt(_count);
    const fullTurn = math.pi * 2;
    // 在中奖扇区内随机落点偏移；格数越多扇区越窄，安全边距适当放大以避开分割线、消除压线歧义。
    final margin = (0.04 + (_count / 100) * 0.14).clamp(0.05, 0.18);
    final offset = margin + _random.nextDouble() * (1 - margin * 2);
    final targetAngle =
        (fullTurn - (winner + offset) * fullTurn / _count) % fullTurn;
    final extraTurns = 4 + _random.nextInt(3);
    final end = _angle +
        extraTurns * fullTurn +
        (targetAngle - _angle % fullTurn + fullTurn) % fullTurn;
    setState(() {
      _result = null;
      _target = winner + 1;
      _rotation = Tween<double>(begin: _angle, end: end).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));
      _controller.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spinning = _controller.isAnimating;
    return Scaffold(
      resizeToAvoidBottomInset: false,
        backgroundColor: Colors.transparent,
        body: Stack(fit: StackFit.expand, children: [
          ColoredBox(color: scheme.surface),
          CommonWidgetUtil.buildCommonBgWidget(),
          CommonWidgetUtil.buildCommonChiffonBgWidget(context),
          Column(children: [
             AppHeader(title: context.l10n.featureArcadeRoulette),
            Expanded(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: [
                      Text(context.l10n.flowAlternatingPlayRestSegmentsLetTheWheel,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 20),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                             Text(context.l10n.flowSegments),
                            const SizedBox(width: 12),
                            IconButton(
                                tooltip: context.l10n.flowFewerSegments,
                                onPressed:
                                    spinning || _prefs == null || _count <= 2
                                        ? null
                                        : () => _setCount(_count - 2),
                                icon: const Icon(Icons.remove)),
                            SizedBox(
                                width: 48,
                                child: Text('$_count',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge)),
                            IconButton(
                                tooltip: context.l10n.flowMoreSegments,
                                onPressed:
                                    spinning || _prefs == null || _count >= 100
                                        ? null
                                        : () => _setCount(_count + 2),
                                icon: const Icon(Icons.add)),
                          ]),
                       Text(context.l10n.flow20ByDefaultUpTo100Changes),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: AspectRatio(
                              aspectRatio: 1,
                              child: Stack(
                                  alignment: Alignment.topCenter,
                                  children: [
                                    Positioned.fill(
                                        child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: AnimatedBuilder(
                                                animation: _controller,
                                                builder: (_, __) =>
                                                    Transform.rotate(
                                                        angle: _rotation.value,
                                                        child: CustomPaint(
                                                            painter:
                                                                _WheelPainter(
                                                                    _count,
                                                                    scheme)))))),
                                    Icon(Icons.arrow_drop_down,
                                        size: 48, color: scheme.primary),
                                  ]))),
                      const SizedBox(height: 20),
                      Semantics(
                          liveRegion: true,
                          child: Text(
                              _result == null
                                  ? (spinning ? context.l10n.flowSpinning : context.l10n.flowStartWhenYouAreReady)
                                  : context.l10n.flowThisSpinP0((attendanceRegionLabel(_result! - 1)).toString()),
                              style: Theme.of(context).textTheme.titleLarge)),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                          onPressed: spinning || _prefs == null ? null : _spin,
                          icon: const Icon(Icons.casino_outlined),
                          label:  Text(context.l10n.flowSpin)),
                    ])))
          ])
        ]));
  }
}

class _WheelPainter extends CustomPainter {
  final int count;
  final ColorScheme scheme;
  _WheelPainter(this.count, this.scheme);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweep = math.pi * 2 / count;
    for (var i = 0; i < count; i++) {
      final start = -math.pi / 2 + i * sweep;
      canvas.drawArc(
          rect,
          start,
          sweep,
          true,
          Paint()
            ..color =
                i.isEven ? scheme.primaryContainer : scheme.secondaryContainer);
      canvas.drawLine(
          center,
          center + Offset(math.cos(start), math.sin(start)) * radius,
          Paint()
            ..color = scheme.outlineVariant
            ..strokeWidth = 1);
      final angle = start + sweep / 2;
      final labelRadius = radius * (count > 50 ? .88 : .83);
      final fontSize = (sweep * labelRadius * .8).clamp(5.0, 12.0);
      final painter = TextPainter(
          text: TextSpan(
              text: attendanceRegionLabel(i),
              style: TextStyle(
                  color: i.isEven
                      ? scheme.onPrimaryContainer
                      : scheme.onSecondaryContainer,
                  fontSize: fontSize,
                  height: 1,
                  fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr)
        ..layout();
      // 区域较多时沿半径排数字，避免相邻编号横向重叠。
      canvas.save();
      final labelCenter =
          center + Offset(math.cos(angle), math.sin(angle)) * labelRadius;
      canvas.translate(labelCenter.dx, labelCenter.dy);
      canvas.rotate(angle);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = scheme.outlineVariant
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawCircle(center, radius * .09, Paint()..color = scheme.primary);
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) =>
      count != oldDelegate.count || scheme != oldDelegate.scheme;
}
