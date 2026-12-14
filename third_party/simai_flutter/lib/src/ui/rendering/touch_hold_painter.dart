import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../note_style.dart';
import '../utils/note_asset_manager.dart';
import '../utils/note_utils.dart';

/// TouchHold 绘制器（统一使用经典机台样式，基于 300 逻辑半径）。
class TouchHoldPainter {
  static const double openDistance = 300 / 6.25 * 1.1;
  static const double closedDistance = 300 / 12.5 * 1.3;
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
    final p = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    return openDistance - (openDistance - closedDistance) * p * p * p * p;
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
        timeUntilHead < -duration - 0.05) {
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
      _paintProgress(
        canvas,
        (-timeUntilHead / duration).clamp(0.0, 1.0),
        alpha,
      );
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
      }
    }

    final int opacity = (255 * alpha * petalAlpha).round().clamp(0, 255);
    _texturePaint.color = Colors.white.withAlpha(opacity);
    for (var index = 0; index < 4; index++) {
      final petalImg = noteAssets.touchHoldPetalImage(index);
      if (petalImg == null) continue;
      final position = Offset.fromDirection(_angles[index], distance);
      const double petalScale = 0.68;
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
        Rect.fromCenter(center: const Offset(0, -14.0), width: w, height: h),
        _texturePaint,
      );
      canvas.restore();
    }

    final pointImg = noteAssets.touchHoldPointImage(isEach: isEach);
    final int dotAlpha = (255 * alpha).round().clamp(0, 255);
    if (pointImg != null) {
      const double pointSize = centerRadius * 2.0 * (32.0 / 24.0);
      _texturePaint.color = Colors.white.withAlpha(dotAlpha);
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
    }
    canvas.restore();
  }
}
