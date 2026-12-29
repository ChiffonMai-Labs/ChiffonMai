import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../entity/LivePortrait/LivePortraitModel.dart';
import 'LivePortraitPlayer.dart';

/// 纯程序化原创几何矢量示例包（不含任何第三方或游戏版权素材）。
/// 用于在未导入外部动画包时验证 `chiffon-motion/1` 分层、旋转、眨眼换帧与加色光效。
class LivePortraitDemoFactory {
  LivePortraitDemoFactory._();

  static const String demoPackId = 'builtin-demo';
  static LivePortraitBundle? _cached;

  static Future<LivePortraitBundle> build() async {
    final existing = _cached;
    if (existing != null) return existing;

    final images = <String, Uint8List>{
      'layers/ear_left.png': await _renderEar(left: true),
      'layers/ear_right.png': await _renderEar(left: false),
      'layers/body.png': await _renderBody(),
      'layers/face_open.png': await _renderFace(closed: false),
      'layers/face_blink.png': await _renderFace(closed: true),
      'layers/sparkle.png': await _renderSparkle(),
    };

    final model = LivePortraitModel(
      schema: kLivePortraitSchema,
      id: demoPackId,
      displayName: 'ChiffonMotion 示例徽章',
      canvas: const LivePortraitCanvas(
        left: -170,
        top: -170,
        width: 340,
        height: 340,
      ),
      defaultClip: 'idle',
      nodes: const [
        LivePortraitNode(id: 0, parent: -1, name: 'root'),
        LivePortraitNode(
          id: 1,
          parent: 0,
          name: 'ear_left',
          x: -54,
          y: -60,
          w: 72,
          h: 96,
          px: 0.6,
          py: 0.85,
          image: 'layers/ear_left.png',
        ),
        LivePortraitNode(
          id: 2,
          parent: 0,
          name: 'ear_right',
          x: 54,
          y: -60,
          w: 72,
          h: 96,
          px: 0.4,
          py: 0.85,
          image: 'layers/ear_right.png',
        ),
        LivePortraitNode(
          id: 3,
          parent: 0,
          name: 'body',
          x: 0,
          y: 12,
          w: 186,
          h: 170,
          image: 'layers/body.png',
        ),
        LivePortraitNode(
          id: 4,
          parent: 3,
          name: 'face',
          x: 0,
          y: 6,
          w: 132,
          h: 82,
          variants: ['layers/face_open.png', 'layers/face_blink.png'],
          variantIndex: 0,
        ),
        LivePortraitNode(
          id: 5,
          parent: 0,
          name: 'sparkle_left',
          x: -102,
          y: -48,
          w: 44,
          h: 44,
          blend: LivePortraitBlendMode.add,
          opacity: 0.7,
          image: 'layers/sparkle.png',
        ),
        LivePortraitNode(
          id: 6,
          parent: 0,
          name: 'sparkle_right',
          x: 106,
          y: -18,
          w: 36,
          h: 36,
          blend: LivePortraitBlendMode.add,
          opacity: 0.6,
          image: 'layers/sparkle.png',
        ),
      ],
      clips: const [
        LivePortraitClip(
          name: 'idle',
          duration: 3.2,
          loop: true,
          tracks: [
            LivePortraitTrack(
              nodeId: 0,
              prop: LivePortraitTrackProp.y,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.8, 1.6, 2.4, 3.2],
              values: [0.0, -7.0, 0.0, -5.0, 0.0],
            ),
            LivePortraitTrack(
              nodeId: 1,
              prop: LivePortraitTrackProp.rotDeg,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.8, 1.6, 2.4, 3.2],
              values: [-6.0, -14.0, -4.0, -12.0, -6.0],
            ),
            LivePortraitTrack(
              nodeId: 2,
              prop: LivePortraitTrackProp.rotDeg,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.8, 1.6, 2.4, 3.2],
              values: [6.0, 14.0, 4.0, 12.0, 6.0],
            ),
            LivePortraitTrack(
              nodeId: 4,
              prop: LivePortraitTrackProp.variantIndex,
              mode: LivePortraitTrackMode.step,
              times: [0.0, 2.1, 2.28, 3.2],
              values: [0, 1, 0, 0],
            ),
            LivePortraitTrack(
              nodeId: 5,
              prop: LivePortraitTrackProp.opacity,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.8, 1.6, 2.4, 3.2],
              values: [0.25, 0.9, 0.3, 0.85, 0.25],
            ),
            LivePortraitTrack(
              nodeId: 6,
              prop: LivePortraitTrackProp.opacity,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 1.0, 2.0, 3.2],
              values: [0.85, 0.2, 0.95, 0.85],
            ),
          ],
        ),
        LivePortraitClip(
          name: 'cheer',
          duration: 1.0,
          loop: false,
          tracks: [
            LivePortraitTrack(
              nodeId: 0,
              prop: LivePortraitTrackProp.y,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.16, 0.36, 0.56, 0.78, 1.0],
              values: [0.0, 8.0, -28.0, 4.0, -10.0, 0.0],
            ),
            LivePortraitTrack(
              nodeId: 0,
              prop: LivePortraitTrackProp.sx,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.16, 0.36, 0.56, 1.0],
              values: [1.0, 1.09, 0.93, 1.05, 1.0],
            ),
            LivePortraitTrack(
              nodeId: 0,
              prop: LivePortraitTrackProp.sy,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.16, 0.36, 0.56, 1.0],
              values: [1.0, 0.9, 1.09, 0.95, 1.0],
            ),
            LivePortraitTrack(
              nodeId: 1,
              prop: LivePortraitTrackProp.rotDeg,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.36, 0.7, 1.0],
              values: [-6.0, -28.0, 2.0, -6.0],
            ),
            LivePortraitTrack(
              nodeId: 2,
              prop: LivePortraitTrackProp.rotDeg,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.36, 0.7, 1.0],
              values: [6.0, 28.0, -2.0, 6.0],
            ),
            LivePortraitTrack(
              nodeId: 4,
              prop: LivePortraitTrackProp.variantIndex,
              mode: LivePortraitTrackMode.step,
              times: [0.0, 0.18, 0.62, 1.0],
              values: [0, 1, 0, 0],
            ),
            LivePortraitTrack(
              nodeId: 5,
              prop: LivePortraitTrackProp.sx,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.36, 1.0],
              values: [0.8, 1.45, 0.8],
            ),
            LivePortraitTrack(
              nodeId: 5,
              prop: LivePortraitTrackProp.sy,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 0.36, 1.0],
              values: [0.8, 1.45, 0.8],
            ),
            LivePortraitTrack(
              nodeId: 6,
              prop: LivePortraitTrackProp.rotDeg,
              mode: LivePortraitTrackMode.linear,
              times: [0.0, 1.0],
              values: [0.0, 180.0],
            ),
          ],
        ),
      ],
    );

    return _cached = LivePortraitBundle(model: model, memoryImages: images);
  }

  static Future<Uint8List> _encode(
    int width,
    int height,
    void Function(Canvas canvas, Size size) painter,
  ) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    painter(canvas, Size(width.toDouble(), height.toDouble()));
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    try {
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      return bytes!.buffer.asUint8List();
    } finally {
      image.dispose();
    }
  }

  static Future<Uint8List> _renderEar({required bool left}) =>
      _encode(144, 192, (canvas, size) {
        final path = Path();
        if (left) {
          path
            ..moveTo(86, 170)
            ..quadraticBezierTo(18, 130, 32, 22)
            ..quadraticBezierTo(100, 42, 122, 152)
            ..close();
        } else {
          path
            ..moveTo(58, 170)
            ..quadraticBezierTo(126, 130, 112, 22)
            ..quadraticBezierTo(44, 42, 22, 152)
            ..close();
        }
        canvas.drawPath(path, Paint()..color = const Color(0xFF00897B));
        final inner = Path();
        if (left) {
          inner
            ..moveTo(84, 146)
            ..quadraticBezierTo(42, 116, 48, 52)
            ..quadraticBezierTo(88, 66, 102, 134)
            ..close();
        } else {
          inner
            ..moveTo(60, 146)
            ..quadraticBezierTo(102, 116, 96, 52)
            ..quadraticBezierTo(56, 66, 42, 134)
            ..close();
        }
        canvas.drawPath(inner, Paint()..color = const Color(0xFFB2DFDB));
      });

  static Future<Uint8List> _renderBody() => _encode(372, 340, (canvas, size) {
        final rect = Rect.fromLTWH(20, 20, 332, 300);
        final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(146));
        final shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF26A69A), Color(0xFF00695C)],
        ).createShader(rect);
        canvas.drawRRect(rrect, Paint()..shader = shader);
        canvas.drawRRect(
          rrect,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10
            ..color = const Color(0xFFE0F2F1),
        );
        // 胸前简洁圆角菱形徽记
        final center = Offset(size.width / 2, 266);
        final badge = Path()
          ..moveTo(center.dx, center.dy - 22)
          ..lineTo(center.dx + 22, center.dy)
          ..lineTo(center.dx, center.dy + 22)
          ..lineTo(center.dx - 22, center.dy)
          ..close();
        canvas.drawPath(badge, Paint()..color = const Color(0xFFFFD54F));
      });

  static Future<Uint8List> _renderFace({required bool closed}) =>
      _encode(264, 164, (canvas, size) {
        final cheekPaint = Paint()..color = const Color(0x88FFAB91);
        canvas.drawOval(const Rect.fromLTWH(22, 86, 44, 24), cheekPaint);
        canvas.drawOval(const Rect.fromLTWH(198, 86, 44, 24), cheekPaint);
        final eyePaint = Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = closed ? PaintingStyle.stroke : PaintingStyle.fill
          ..strokeWidth = 10
          ..strokeCap = StrokeCap.round;
        if (closed) {
          canvas.drawArc(
            const Rect.fromLTWH(56, 42, 44, 34),
            0.15 * math.pi,
            0.7 * math.pi,
            false,
            eyePaint,
          );
          canvas.drawArc(
            const Rect.fromLTWH(164, 42, 44, 34),
            0.15 * math.pi,
            0.7 * math.pi,
            false,
            eyePaint,
          );
        } else {
          canvas.drawOval(const Rect.fromLTWH(60, 34, 34, 44), eyePaint);
          canvas.drawOval(const Rect.fromLTWH(170, 34, 34, 44), eyePaint);
          final shine = Paint()..color = const Color(0xFF80CBC4);
          canvas.drawCircle(const Offset(82, 48), 8, shine);
          canvas.drawCircle(const Offset(192, 48), 8, shine);
        }
        final smile = Paint()
          ..color = const Color(0xFFFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          const Rect.fromLTWH(108, 88, 48, 32),
          0.12 * math.pi,
          0.76 * math.pi,
          false,
          smile,
        );
      });

  static Future<Uint8List> _renderSparkle() =>
      _encode(96, 96, (canvas, size) {
        final c = Offset(size.width / 2, size.height / 2);
        final glow = Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xEEFFF59D), Color(0x00FFF59D)],
          ).createShader(Rect.fromCircle(center: c, radius: 44));
        canvas.drawCircle(c, 44, glow);
        final star = Path();
        for (var i = 0; i < 8; i++) {
          final angle = i * math.pi / 4;
          final r = i.isEven ? 34.0 : 10.0;
          final pt = Offset(c.dx + math.cos(angle) * r, c.dy + math.sin(angle) * r);
          if (i == 0) {
            star.moveTo(pt.dx, pt.dy);
          } else {
            star.lineTo(pt.dx, pt.dy);
          }
        }
        star.close();
        canvas.drawPath(star, Paint()..color = const Color(0xFFFFFFFF));
      });
}
