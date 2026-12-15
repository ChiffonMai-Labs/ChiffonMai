import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../note_style.dart';
import '../utils/note_asset_manager.dart';
import '../utils/note_utils.dart';

/// TouchHold 绘制器（统一使用经典机台样式，基于 300 逻辑半径）。
class TouchHoldPainter {
  static const double openDistance = closedDistance + 19 * sqrt2;
  static const double closedDistance = 30.0;
  static const double centerRadius = 300 / 37.5 * 0.8;
  static const double progressHalf = 99.75 * 300 / 480;
  static const double _wedgeRadius = progressHalf * sqrt2;
  static const _angles = [-pi / 4, pi / 4, 3 * pi / 4, -3 * pi / 4];
  // 借鉴 LXNS TouchRenderer：四片花瓣的官方机台四段纵向渐变与进度环四色。
  static const _arcadePalettes = <List<Color>>[
    [Color(0xFFFF5511), Color(0xFFF74601), Color(0xFFE74201), Color(0xFFFFF6F2)],
    [Color(0xFFF8DE00), Color(0xFFF6ED00), Color(0xFFECF402), Color(0xFFFFFBEF)],
    [Color(0xFF1EB476), Color(0xFF12A86A), Color(0xFF0AA062), Color(0xFFECFFF8)],
    [Color(0xFF00AAF8), Color(0xFF0097F6), Color(0xFF0289F4), Color(0xFFEFFCFF)],
  ];
  static const _arcadeProgressColors = <Color>[
    Color(0xFFE95513),
    Color(0xFFFAED00),
    Color(0xFF0DAC67),
    Color(0xFF2CA6E0),
  ];

  // 按顺时针顺序（起点 -pi/2）预计算四个象限矩形，避免每帧分配 Rect。
  static const _quadrantRects = <Rect>[
    Rect.fromLTWH(0, -progressHalf, progressHalf, progressHalf),
    Rect.fromLTWH(0, 0, progressHalf, progressHalf),
    Rect.fromLTWH(-progressHalf, 0, progressHalf, progressHalf),
    Rect.fromLTWH(-progressHalf, -progressHalf, progressHalf, progressHalf),
  ];

  // 复用静态 Paint 与扇形 Path，避免热路径每帧堆分配。
  static final Paint _fillPaint = Paint()
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  static final Paint _strokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;
  static final Paint _texturePaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  static final Path _wedgePath = Path();
  static final Rect _wedgeBounds = Rect.fromCircle(
    center: Offset.zero,
    radius: _wedgeRadius,
  );
  static final Rect _textureWedgeBounds = Rect.fromCircle(
    center: Offset.zero,
    radius: progressHalf * 1.6,
  );

  static final Path progressRing = Path()
    ..fillType = PathFillType.evenOdd
    ..addPath(_roundedDiamond(97.75, 82.75), Offset.zero)
    // 保持外轮廓不变，将环带宽度收窄 30%。
    ..addPath(_roundedDiamond(74.125, 60.175), Offset.zero);
  static final Path arcadeProgressRing = Path()
    ..fillType = PathFillType.evenOdd
    ..addPath(_roundedDiamond(97.75, 82.75), Offset.zero)
    ..addPath(_roundedDiamond(64.0, 50.5), Offset.zero);
  static final _petals = [
    for (final angle in _angles)
      NoteUtils.roundedTrianglePath(
        Offset.fromDirection(angle + pi, closedDistance),
        Offset.fromDirection(angle + pi / 2, closedDistance),
        Offset.fromDirection(angle - pi / 2, closedDistance),
        8,
      ),
  ];

  static double petalDistance(double progress) {
    // 前段缓慢内移，后段加速，判定时恰好合拢且速度归零。
    // 直接按 TOUCH 流速对应的完整接近时长计算，避免末段突然起步。
    final p = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    final p2 = p * p;
    final p4 = p2 * p2;
    final closure = p4 * p4 * (9 - 8 * p);
    return openDistance - (openDistance - closedDistance) * closure;
  }

  static const _pointTint = ColorFilter.mode(
    Color(0xFF00E4ED),
    BlendMode.modulate,
  );
  static final Paint _edgeLight = Paint()
    ..shader = ui.Gradient.radial(
      Offset.zero,
      11,
      const [Color(0xFFFFFFFF), Color(0x99FFFBC9), Color(0x00FFED86)],
      const [0, 0.24, 1],
    );

  // 扇面前沿与菱形环带中线的交点，圆角处限制到实际半径。
  static void _paintEdgeLight(Canvas canvas, double progress) {
    if (progress <= 0 || progress >= 1) return;
    final angle = progress * 2 * pi - pi / 2;
    final x = cos(angle);
    final y = sin(angle);
    final radius = min(52.0, 57 / (x.abs() + y.abs()));
    canvas.save();
    canvas.translate(x * radius, y * radius);
    canvas.drawCircle(Offset.zero, 11, _edgeLight);
    canvas.restore();
  }

  static final Paint _pulsePaint = Paint()
    ..shader = ui.Gradient.radial(
      Offset.zero,
      1,
      const [
        Color(0x00FFB82D),
        Color(0x44FFCC40),
        Color(0xDFFFF9A0),
        Color(0x55FFDA44),
        Color(0x00FFBD18),
      ],
      const [0.62, 0.73, 0.82, 0.89, 1],
    );

  // 光圈跟随谱面时间，暂停、变速和拖动时不依赖额外计时器。
  static void _paintPulse(Canvas canvas, double elapsed) {
    // 两道错开的光圈从花瓣下方向进度环外扩散。
    final cycle = elapsed / 0.44;
    for (var i = 0; i < 2; i++) {
      final t = cycle - i * 0.5;
      if (t < 0) continue;
      final phase = t % 1.0;
      final radius = 38 + 50 * phase;
      _pulsePaint.color = Colors.white.withAlpha((255 * sin(pi * phase)).round());
      canvas.save();
      canvas.scale(radius);
      canvas.drawCircle(Offset.zero, 1, _pulsePaint);
      canvas.restore();
    }
  }

  static void paint(
    Canvas canvas, {
    required Offset center,
    required double scale,
    required double timeUntilHead,
    required double approachTime,
    required double duration,
    required bool isEach,
    SimaiNoteStyle noteStyle = SimaiNoteStyle.arcade,
    NoteAssetManager? noteAssets,
  }) {
    if (!scale.isFinite ||
        scale <= 0 ||
        !timeUntilHead.isFinite ||
        !approachTime.isFinite ||
        approachTime <= 0 ||
        timeUntilHead > approachTime ||
        timeUntilHead < -duration) {
      return;
    }
    final alpha = timeUntilHead > approachTime * 0.95
        ? (1 - (timeUntilHead - approachTime * 0.95) / (approachTime * 0.05))
              .clamp(0.0, 1.0)
        : 1.0;
    final age = approachTime - timeUntilHead;
    final petalAlpha = timeUntilHead > 0 ? (age / 0.15).clamp(0.0, 1.0) : 1.0;
    final distance = petalDistance(1 - timeUntilHead / approachTime);
    final bool useTextured =
        noteAssets != null &&
        noteAssets.touchHoldProgressImage != null &&
        noteAssets.touchHoldPetalImage(0) != null;
    if (useTextured) {
      _paintTextured(
        canvas,
        center: center,
        noteAssets: noteAssets,
        scale: scale,
        timeUntilHead: timeUntilHead,
        duration: duration,
        distance: distance,
        alpha: alpha,
        petalAlpha: petalAlpha,
        isEach: isEach,
      );
      return;
    }
    // TouchHold 统一使用经典（机台）样式，不受 noteStyle 设置项影响。
    const double strokeWidth = 2.0;
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    if (timeUntilHead < 0 && duration > 0) {
      _paintPulse(canvas, -timeUntilHead);
      final progress = (-timeUntilHead / duration).clamp(0.0, 1.0);
      _paintProgress(canvas, progress, alpha);
      _paintEdgeLight(canvas, progress);
    }
    final opacity = (255 * alpha * petalAlpha).round();
    for (var index = 0; index < 4; index++) {
      final position = Offset.fromDirection(_angles[index], distance);
      canvas.save();
      canvas.translate(position.dx, position.dy);
      final path = _petals[index];
      _strokePaint
        ..strokeWidth = strokeWidth * 3.0
        ..color = Colors.black.withAlpha(opacity);
      canvas.drawPath(path, _strokePaint);

      final palette = _arcadePalettes[index];
      final tip = Offset.fromDirection(_angles[index] + pi, closedDistance);
      _fillPaint
        ..color = Colors.white.withAlpha(opacity)
        ..shader = ui.Gradient.linear(
          Offset.zero,
          tip,
          [
            palette[0].withAlpha(opacity),
            palette[1].withAlpha(opacity),
            palette[2].withAlpha(opacity),
            palette[3].withAlpha(opacity),
          ],
          const [0.0, 0.35, 0.72, 1.0],
        );
      canvas.drawPath(path, _fillPaint);
      _fillPaint.shader = null;
      _strokePaint
        ..strokeWidth = strokeWidth
        ..color = Colors.white.withAlpha(opacity);
      canvas.drawPath(path, _strokePaint);
      canvas.restore();
    }
    final dotAlpha = (255 * alpha).round();
    _strokePaint
      ..strokeWidth = strokeWidth * 3.0
      ..color = Colors.black.withAlpha(dotAlpha);
    canvas.drawCircle(Offset.zero, centerRadius, _strokePaint);
    _fillPaint
      ..shader = null
      ..color = (isEach ? const Color(0xFFFFFF00) : const Color(0xFF00BFFF))
          .withAlpha(dotAlpha);
    _strokePaint
      ..strokeWidth = strokeWidth
      ..color = Colors.white.withAlpha(dotAlpha);
    canvas.drawCircle(Offset.zero, centerRadius, _fillPaint);
    canvas.drawCircle(Offset.zero, centerRadius, _strokePaint);
    canvas.restore();
  }

  /// 仅保留单层 progressRing 裁切：完整象限直接画矩形，当前推进象限绘制扇形，
  /// 彻底消除双层非矩形 clipPath 嵌套带来的 GPU 模板开销。
  static void _paintProgress(
    Canvas canvas,
    double progress,
    double alpha,
  ) {
    if (progress <= 0) return;
    final int paintAlpha = (255 * alpha).round().clamp(0, 255);
    const double unit = 300 / 480;
    canvas.save();
    canvas.clipPath(arcadeProgressRing);
    final double scaledProgress = progress * 4.0;
    for (var index = 0; index < 4; index++) {
      final double quadProgress = (scaledProgress - index).clamp(0.0, 1.0);
      if (quadProgress <= 0.0) break;
      final angle = -pi / 4 + index * (pi / 2);
      final dx = cos(angle);
      final dy = sin(angle);
      final c = _arcadeProgressColors[index];
      _fillPaint
        ..color = Colors.white.withAlpha(paintAlpha)
        ..shader = ui.Gradient.linear(
          Offset(dx * 50.5 * unit, dy * 50.5 * unit),
          Offset(dx * 82.75 * unit, dy * 82.75 * unit),
          [
            Color.lerp(c, Colors.black, 0.28)!.withAlpha(paintAlpha),
            c.withAlpha(paintAlpha),
            Color.lerp(c, Colors.white, 0.32)!.withAlpha(paintAlpha),
            Color.lerp(c, Colors.white, 0.08)!.withAlpha(paintAlpha),
          ],
          const [0.0, 0.35, 0.72, 1.0],
        );
      if (quadProgress >= 1.0) {
        canvas.drawRect(_quadrantRects[index], _fillPaint);
      } else {
        final double startAngle = -pi / 2 + index * (pi / 2);
        _wedgePath
          ..reset()
          ..moveTo(0, 0)
          ..arcTo(_wedgeBounds, startAngle, quadProgress * (pi / 2), false)
          ..close();
        canvas.drawPath(_wedgePath, _fillPaint);
      }
    }
    _fillPaint.shader = null;
    canvas.restore();
  }

  static Path _roundedDiamond(double axis, double diagonal) {
    const unit = 300 / 480;
    final radius = diagonal * sqrt2 * unit;
    final offset = 2 * (radius - axis * unit);
    return Path()
      ..moveTo(-offset, -radius + offset)
      ..quadraticBezierTo(0, -radius, offset, -radius + offset)
      ..lineTo(radius - offset, -offset)
      ..quadraticBezierTo(radius, 0, radius - offset, offset)
      ..lineTo(offset, radius - offset)
      ..quadraticBezierTo(0, radius, -offset, radius - offset)
      ..lineTo(-radius + offset, offset)
      ..quadraticBezierTo(-radius, 0, -radius + offset, -offset)
      ..close();
  }

  static void _paintTextured(
    Canvas canvas, {
    required Offset center,
    required NoteAssetManager noteAssets,
    required double scale,
    required double timeUntilHead,
    required double duration,
    required double distance,
    required double alpha,
    required double petalAlpha,
    required bool isEach,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.scale(scale);
    if (timeUntilHead < 0 && duration > 0) {
      _paintPulse(canvas, -timeUntilHead);
      final progressImg = noteAssets.touchHoldProgressImage!;
      final double progress = (-timeUntilHead / duration).clamp(0.0, 1.0);
      if (progress > 0) {
        final int paintAlpha = (255 * alpha).round().clamp(0, 255);
        final double boxExtent = progressHalf * 2.0 * (211.0 / 193.0);
        final dstRect = Rect.fromCenter(
          center: Offset.zero,
          width: boxExtent,
          height: boxExtent,
        );
        final srcRect = Rect.fromLTWH(
          0.0,
          0.0,
          progressImg.width.toDouble(),
          progressImg.height.toDouble(),
        );
        _texturePaint.color = Colors.white.withAlpha(paintAlpha);
        if (progress < 1.0) {
          canvas.save();
          _wedgePath
            ..reset()
            ..moveTo(0, 0)
            ..arcTo(_textureWedgeBounds, -pi / 2, progress * 2 * pi, false)
            ..close();
          canvas.clipPath(_wedgePath);
          canvas.drawImageRect(progressImg, srcRect, dstRect, _texturePaint);
          canvas.restore();
        } else {
          canvas.drawImageRect(progressImg, srcRect, dstRect, _texturePaint);
        }
        _paintEdgeLight(canvas, progress);
      }
    }

    final int opacity = (255 * alpha * petalAlpha).round().clamp(0, 255);
    _texturePaint.color = Colors.white.withAlpha(opacity);
    for (var index = 0; index < 4; index++) {
      final petalImg = noteAssets.touchHoldPetalImage(index);
      if (petalImg == null) continue;
      final position = Offset.fromDirection(_angles[index], distance);
      const double petalScale = 0.65;
      final double w = petalImg.width * petalScale;
      final double h = petalImg.height * petalScale;
      canvas.save();
      canvas.translate(position.dx, position.dy);
      canvas.rotate(_angles[index] - pi / 2);
      canvas.drawImageRect(
        petalImg,
        Rect.fromLTWH(
          0.0,
          0.0,
          petalImg.width.toDouble(),
          petalImg.height.toDouble(),
        ),
        Rect.fromCenter(center: const Offset(0, -17.0), width: w, height: h),
        _texturePaint,
      );
      canvas.restore();
    }

    final pointImg = noteAssets.touchHoldPointImage(isEach: isEach);
    final int dotAlpha = (255 * alpha).round().clamp(0, 255);
    if (pointImg != null) {
      const double pointSize = 21.0;
      _texturePaint
        ..color = Colors.white.withAlpha(dotAlpha)
        ..colorFilter = isEach ? null : _pointTint;
      canvas.drawImageRect(
        pointImg,
        Rect.fromLTWH(
          0.0,
          0.0,
          pointImg.width.toDouble(),
          pointImg.height.toDouble(),
        ),
        Rect.fromCenter(
          center: Offset.zero,
          width: pointSize,
          height: pointSize,
        ),
        _texturePaint,
      );
      _texturePaint.colorFilter = null;
    }
    canvas.restore();
  }
}
