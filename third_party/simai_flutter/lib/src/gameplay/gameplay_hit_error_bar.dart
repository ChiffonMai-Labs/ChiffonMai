import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'gameplay_models.dart';
import 'gameplay_session.dart';

class _HitTickSample {
  const _HitTickSample({required this.offsetMs, required this.bornMs});

  final double offsetMs;
  final int bornMs;
}

/// 实时逐击误差游标条（-150ms ~ +150ms 色带 + 单击 1.5px 细线 + 顶部均值指针）。
class SimaiHitErrorBar extends StatefulWidget {
  const SimaiHitErrorBar({
    super.key,
    required this.session,
    this.compact = false,
  });

  final SimaiGameplaySession session;
  final bool compact;

  @override
  State<SimaiHitErrorBar> createState() => _SimaiHitErrorBarState();
}

class _SimaiHitErrorBarState extends State<SimaiHitErrorBar>
    with SingleTickerProviderStateMixin {
  static const double _maxWindowMs = 150.0;
  static const int _tickTtlMs = 4200;

  final List<_HitTickSample> _ticks = <_HitTickSample>[];
  final Stopwatch _clock = Stopwatch()..start();
  late final Ticker _ticker;
  int _readCursor = 0;
  double _emaOffsetMs = 0.0;

  @override
  void initState() {
    super.initState();
    _readCursor = widget.session.feedbackTotalCount;
    _ticker = createTicker((_) => _onTick())..start();
  }

  @override
  void didUpdateWidget(SimaiHitErrorBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.session, widget.session)) {
      _ticks.clear();
      _emaOffsetMs = 0.0;
      _readCursor = widget.session.feedbackTotalCount;
    }
  }

  void _onTick() {
    if (!mounted) return;
    final nowMs = _clock.elapsedMilliseconds;
    final total = widget.session.feedbackTotalCount;
    bool changed = false;

    while (_readCursor < total) {
      final record = widget.session.feedbackAtAbsolute(_readCursor++);
      if (record == null) continue;
      if (record.isAuto || record.grade == SimaiJudgeGrade.miss) continue;
      final ms = (record.offsetSeconds * 1000.0)
          .clamp(-_maxWindowMs, _maxWindowMs)
          .toDouble();
      _ticks.add(_HitTickSample(offsetMs: ms, bornMs: nowMs));
      if (_ticks.length > 90) _ticks.removeAt(0);
      _emaOffsetMs = _emaOffsetMs * 0.84 + ms * 0.16;
      changed = true;
    }

    if (_ticks.isNotEmpty) {
      final before = _ticks.length;
      _ticks.removeWhere((t) => nowMs - t.bornMs > _tickTtlMs);
      if (_ticks.length != before || _ticks.isNotEmpty) {
        changed = true;
      }
    }

    if (changed) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    _clock.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final nowMs = _clock.elapsedMilliseconds;
    final avgText =
        '${_emaOffsetMs >= 0 ? '+' : ''}${_emaOffsetMs.toStringAsFixed(1)} ms';

    if (widget.compact) {
      return Container(
        width: 164,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TIMING',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    height: 1.1,
                  ),
                ),
                Text(
                  avgText,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            SizedBox(
              width: double.infinity,
              height: 18,
              child: CustomPaint(
                painter: _HitErrorBarPainter(
                  ticks: _ticks,
                  nowMs: nowMs,
                  avgOffsetMs: _emaOffsetMs,
                  compact: true,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: 248,
      height: 20,
      child: CustomPaint(
        painter: _HitErrorBarPainter(
          ticks: _ticks,
          nowMs: nowMs,
          avgOffsetMs: _emaOffsetMs,
          compact: false,
        ),
      ),
    );
  }
}

class _HitErrorBarPainter extends CustomPainter {
  const _HitErrorBarPainter({
    required this.ticks,
    required this.nowMs,
    required this.avgOffsetMs,
    required this.compact,
  });

  final List<_HitTickSample> ticks;
  final int nowMs;
  final double avgOffsetMs;
  final bool compact;

  static const double _maxWindowMs = 150.0;
  static const double _tickTtlMs = 4200.0;

  static Color _colorForOffsetMs(double ms) {
    final a = ms.abs();
    if (a <= 16.67) return const Color(0xFF38BDF8);
    if (a <= 50.0) return const Color(0xFFFACC15);
    if (a <= 100.0) return const Color(0xFFF472B6);
    return const Color(0xFF4ADE80);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final barH = compact ? 4.5 : 5.5;
    final barY = (size.height - barH) / 2 + 1.5;
    const padX = 6.0;
    final usableW = max(20.0, size.width - padX * 2);
    final cx = padX + usableW / 2;

    double xAt(double ms) => cx + (ms / _maxWindowMs) * (usableW / 2);

    // 1. 判定毫秒色带（±150 / ±100 / ±50 / ±16.67）
    final bandPaint = Paint();
    void drawBand(double halfMs, Color color) {
      final left = xAt(-halfMs);
      final right = xAt(halfMs);
      bandPaint.color = color.withValues(alpha: 0.28);
      canvas.drawRect(Rect.fromLTWH(left, barY, right - left, barH), bandPaint);
    }

    drawBand(150.0, const Color(0xFF22C55E));
    drawBand(100.0, const Color(0xFFEC4899));
    drawBand(50.0, const Color(0xFFFACC15));
    drawBand(16.67, const Color(0xFF38BDF8));

    // 2. 0ms 中央准星线
    canvas.drawRect(
      Rect.fromLTWH(cx - 0.75, barY - 3.5, 1.5, barH + 7),
      Paint()..color = Colors.white.withValues(alpha: 0.88),
    );

    // 3. 逐击 1.5px 细竖线（4.2s 停留：前 25% 全亮，后 75% 平滑淡出）
    final tickTop = barY - (compact ? 3.5 : 5.0);
    final tickH = barH + (compact ? 7.0 : 10.0);
    final tickPaint = Paint();
    for (final tick in ticks) {
      final age = (nowMs - tick.bornMs).toDouble();
      if (age < 0 || age > _tickTtlMs) continue;
      final fadeP = age / _tickTtlMs;
      final alpha = fadeP < 0.25
          ? 1.0
          : pow(1.0 - (fadeP - 0.25) / 0.75, 1.3).toDouble();
      tickPaint.color = _colorForOffsetMs(
        tick.offsetMs,
      ).withValues(alpha: max(0.06, alpha));
      canvas.drawRect(
        Rect.fromLTWH(xAt(tick.offsetMs) - 0.75, tickTop, 1.5, tickH),
        tickPaint,
      );
    }

    // 4. 顶部白色均值滑动三角
    final avgX = xAt(avgOffsetMs);
    final triY = barY - 1.5;
    final tri = Path()
      ..moveTo(avgX, triY)
      ..lineTo(avgX - 3.5, triY - 4.5)
      ..lineTo(avgX + 3.5, triY - 4.5)
      ..close();
    canvas.drawPath(tri, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_HitErrorBarPainter oldDelegate) => true;
}
