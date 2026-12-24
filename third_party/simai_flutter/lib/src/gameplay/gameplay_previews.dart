import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../ui/note_motion.dart';
import '../ui/note_style.dart';
import 'gameplay_models.dart';

/// 轻量级预览贴图缓存：同一会话内解码一次即可在各设置预览画布间共享，避免重复 IO 与解码。
class _SimaiPreviewAssetCache {
  static final Map<String, ui.Image> _images = <String, ui.Image>{};
  static final Map<String, Future<ui.Image?>> _pending =
      <String, Future<ui.Image?>>{};

  static ui.Image? getSync(String assetPath) => _images[assetPath];

  static Future<ui.Image?> load(String assetPath) {
    final cached = _images[assetPath];
    if (cached != null) return Future<ui.Image?>.value(cached);
    final inflight = _pending[assetPath];
    if (inflight != null) return inflight;
    final task = () async {
      ui.Codec? codec;
      try {
        final data = await rootBundle.load('packages/simai_flutter/$assetPath');
        codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        _images[assetPath] = frame.image;
        return frame.image;
      } catch (_) {
        return null;
      } finally {
        codec?.dispose();
        _pending.remove(assetPath);
      }
    }();
    _pending[assetPath] = task;
    return task;
  }
}

/// TAP / HOLD 流速实时预览框（使用真实 TAP 贴图与 NoteMotion 出现时长公式）。
class SimaiTapSpeedPreview extends StatefulWidget {
  const SimaiTapSpeedPreview({
    super.key,
    required this.noteSpeed,
    required this.playbackRate,
    required this.noteStyle,
    required this.noteSizeScale,
  });

  final double noteSpeed;
  final double playbackRate;
  final SimaiNoteStyle noteStyle;
  final double noteSizeScale;

  @override
  State<SimaiTapSpeedPreview> createState() => _SimaiTapSpeedPreviewState();
}

class _SimaiTapSpeedPreviewState extends State<SimaiTapSpeedPreview>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _elapsedSeconds = 0.0;
  ui.Image? _tapImage;
  String? _loadedAsset;

  String get _tapAssetPath => switch (widget.noteStyle) {
    SimaiNoteStyle.simple => 'assets/notes/simple/Tap_00.png',
    SimaiNoteStyle.arcade => 'assets/notes/classic/Tap_01.png',
    SimaiNoteStyle.bear => 'assets/notes/bear/Tap_02.png',
    SimaiNoteStyle.bar => 'assets/notes/bar/Tap_03.png',
    SimaiNoteStyle.tapKun => 'assets/notes/tapkun/Tap_04.png',
  };

  @override
  void initState() {
    super.initState();
    _loadAsset();
    _ticker = createTicker((elapsed) {
      if (!mounted) return;
      setState(() => _elapsedSeconds = elapsed.inMicroseconds / 1000000.0);
    })..start();
  }

  @override
  void didUpdateWidget(SimaiTapSpeedPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.noteStyle != widget.noteStyle) {
      _loadAsset();
    }
  }

  void _loadAsset() {
    final path = _tapAssetPath;
    if (_loadedAsset == path && _tapImage != null) return;
    _loadedAsset = path;
    final sync = _SimaiPreviewAssetCache.getSync(path);
    if (sync != null) {
      _tapImage = sync;
      return;
    }
    unawaited(
      _SimaiPreviewAssetCache.load(path).then((img) {
        if (!mounted || _loadedAsset != path) return;
        setState(() => _tapImage = img);
      }),
    );
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effSpeed = NoteMotion.isSonicSpeed(widget.noteSpeed)
        ? NoteMotion.sonicEffectiveSpeed
        : widget.noteSpeed.clamp(0.5, 10.0);
    final approachMs =
        (NoteMotion.approachTimeForSpeed(widget.noteSpeed) * 1000).round();
    final pxPerSec = (180 * effSpeed / 3.6).round();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F141A),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TAP 实时流速预览',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$pxPerSec px/s · ${approachMs}ms',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 48,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _TapSpeedPreviewPainter(
                elapsedSeconds: _elapsedSeconds,
                approachSeconds: NoteMotion.approachTimeForSpeed(
                  widget.noteSpeed,
                ),
                playbackRate: widget.playbackRate,
                noteScale: widget.noteSizeScale,
                tapImage: _tapImage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TapSpeedPreviewPainter extends CustomPainter {
  const _TapSpeedPreviewPainter({
    required this.elapsedSeconds,
    required this.approachSeconds,
    required this.playbackRate,
    required this.noteScale,
    required this.tapImage,
  });

  final double elapsedSeconds;
  final double approachSeconds;
  final double playbackRate;
  final double noteScale;
  final ui.Image? tapImage;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const startX = 16.0;
    final judgeX = size.width - 24.0;

    canvas.drawLine(
      Offset(12, cy),
      Offset(size.width - 12, cy),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..strokeWidth = 1.5,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(judgeX - 1.5, 6, 3, size.height - 12),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xCCFCD34D),
    );

    final dur = max(0.12, approachSeconds / playbackRate);
    final cycle = max(dur + 0.24, 0.72);
    final cur = elapsedSeconds % cycle;
    final p = min(1.0, cur / dur);
    final alpha = cur > dur
        ? max(0.0, 1.0 - (cur - dur) / 0.14)
        : min(1.0, p * 4.0);
    final x = startX + (judgeX - startX) * p;
    final sz = 32.0 * noteScale;

    if (alpha > 0.01) {
      final img = tapImage;
      if (img != null) {
        final dst = Rect.fromCenter(center: Offset(x, cy), width: sz, height: sz);
        final src = Rect.fromLTWH(
          0,
          0,
          img.width.toDouble(),
          img.height.toDouble(),
        );
        canvas.drawImageRect(
          img,
          src,
          dst,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: alpha),
        );
      } else {
        canvas.drawCircle(
          Offset(x, cy),
          11 * noteScale,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..color = const Color(0xFFF472B6).withValues(alpha: alpha),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_TapSpeedPreviewPainter oldDelegate) =>
      elapsedSeconds != oldDelegate.elapsedSeconds ||
      approachSeconds != oldDelegate.approachSeconds ||
      playbackRate != oldDelegate.playbackRate ||
      noteScale != oldDelegate.noteScale ||
      tapImage != oldDelegate.tapImage;
}

/// TOUCH 与 TOUCH HOLD 同框实机贴图预览（四瓣聚合瞬间触发判定 + 四色扫环进度）。
class SimaiTouchAndHoldPreview extends StatefulWidget {
  const SimaiTouchAndHoldPreview({
    super.key,
    required this.touchSpeed,
    required this.playbackRate,
    required this.noteSizeScale,
  });

  final double touchSpeed;
  final double playbackRate;
  final double noteSizeScale;

  @override
  State<SimaiTouchAndHoldPreview> createState() =>
      _SimaiTouchAndHoldPreviewState();
}

class _SimaiTouchAndHoldPreviewState extends State<SimaiTouchAndHoldPreview>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _elapsedSeconds = 0.0;

  ui.Image? _touchPetal;
  ui.Image? _touchPoint;
  final List<ui.Image?> _holdPetals = List<ui.Image?>.filled(4, null);
  ui.Image? _holdRing;
  ui.Image? _holdPoint;

  @override
  void initState() {
    super.initState();
    _loadAllAssets();
    _ticker = createTicker((elapsed) {
      if (!mounted) return;
      setState(() => _elapsedSeconds = elapsed.inMicroseconds / 1000000.0);
    })..start();
  }

  void _loadAllAssets() {
    final paths = <String, ValueChanged<ui.Image?>>{
      'assets/notes/shared/UI_NOTES_Touch_01.png': (im) => _touchPetal = im,
      'assets/notes/shared/UI_NOTES_Touch_Point.png': (im) => _touchPoint = im,
      'assets/notes/shared/UI_NOTES_Touch_Hold_04.png': (im) =>
          _holdPetals[0] = im,
      'assets/notes/shared/UI_NOTES_Touch_Hold_03.png': (im) =>
          _holdPetals[1] = im,
      'assets/notes/shared/UI_NOTES_Touch_Hold_02.png': (im) =>
          _holdPetals[2] = im,
      'assets/notes/shared/UI_NOTES_Touch_Hold_01.png': (im) =>
          _holdPetals[3] = im,
      'assets/notes/shared/UI_NOTES_Touch_Hold_hold.png': (im) =>
          _holdRing = im,
      'assets/notes/shared/UI_NOTES_Touch_Hold_Point.png': (im) =>
          _holdPoint = im,
    };
    paths.forEach((path, assign) {
      final sync = _SimaiPreviewAssetCache.getSync(path);
      if (sync != null) {
        assign(sync);
      } else {
        unawaited(
          _SimaiPreviewAssetCache.load(path).then((img) {
            if (!mounted || img == null) return;
            setState(() => assign(img));
          }),
        );
      }
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final approachMs =
        (NoteMotion.touchApproachTimeForSpeed(widget.touchSpeed) * 1000)
            .round();
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F141A),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'TOUCH / TOUCH HOLD 实时预览',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '${approachMs}ms',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 92,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _TouchAndHoldPreviewPainter(
                elapsedSeconds: _elapsedSeconds,
                approachSeconds: NoteMotion.touchApproachTimeForSpeed(
                  widget.touchSpeed,
                ),
                playbackRate: widget.playbackRate,
                noteScale: widget.noteSizeScale,
                touchPetal: _touchPetal,
                touchPoint: _touchPoint,
                holdPetals: _holdPetals,
                holdRing: _holdRing,
                holdPoint: _holdPoint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TouchAndHoldPreviewPainter extends CustomPainter {
  const _TouchAndHoldPreviewPainter({
    required this.elapsedSeconds,
    required this.approachSeconds,
    required this.playbackRate,
    required this.noteScale,
    required this.touchPetal,
    required this.touchPoint,
    required this.holdPetals,
    required this.holdRing,
    required this.holdPoint,
  });

  final double elapsedSeconds;
  final double approachSeconds;
  final double playbackRate;
  final double noteScale;
  final ui.Image? touchPetal;
  final ui.Image? touchPoint;
  final List<ui.Image?> holdPetals;
  final ui.Image? holdRing;
  final ui.Image? holdPoint;

  static const _touchAngles = <double>[-pi / 2, 0.0, pi / 2, -pi];
  static const _holdAngles = <double>[-pi / 4, pi / 4, 3 * pi / 4, -3 * pi / 4];

  void _drawLabel(Canvas canvas, String text, Offset offset, TextAlign align) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.45),
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: align,
    )..layout();
    final dx = align == TextAlign.right ? offset.dx - tp.width : offset.dx;
    tp.paint(canvas, Offset(dx, offset.dy));
    tp.dispose();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final leftCx = size.width * 0.25;
    final rightCx = size.width * 0.75;
    final scale = noteScale.clamp(0.8, 1.2);
    final tDur = max(0.12, approachSeconds / playbackRate);

    _drawLabel(canvas, 'TOUCH', const Offset(8, 5), TextAlign.left);
    _drawLabel(
      canvas,
      'TOUCH HOLD',
      Offset(size.width - 8, 5),
      TextAlign.right,
    );
    canvas.drawLine(
      Offset(size.width / 2, 10),
      Offset(size.width / 2, size.height - 10),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 1,
    );

    // 1) 左半边：TOUCH（四瓣聚合瞬间触发判定）
    final tCycle = max(tDur + 0.30, 0.80);
    final tElapsed = elapsedSeconds % tCycle;
    final fEnd = 9.0 * scale;
    final fStart = 22.0 * scale;
    double dotAlpha = 1.0;
    double petalAlpha = 1.0;
    double dist = fEnd;
    if (tElapsed > tDur) {
      final post = tElapsed - tDur;
      final fade = post < 0.06 ? 1.0 : max(0.0, 1.0 - (post - 0.06) / 0.14);
      dotAlpha = fade;
      petalAlpha = fade;
    } else {
      final s = 1.0 - max(0.0, tDur - tElapsed) / tDur;
      dist = fStart - (fStart - fEnd) * (s * s * s * s);
      if (tElapsed < 0.09) petalAlpha = tElapsed / 0.09;
      dotAlpha = min(1.0, tElapsed / 0.05);
    }

    if (dotAlpha > 0.01) {
      final ptImg = touchPoint;
      final ptSz = 12.0 * scale;
      if (ptImg != null) {
        canvas.drawImageRect(
          ptImg,
          Rect.fromLTWH(0, 0, ptImg.width.toDouble(), ptImg.height.toDouble()),
          Rect.fromCenter(
            center: Offset(leftCx, cy),
            width: ptSz,
            height: ptSz,
          ),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: dotAlpha),
        );
      }
    }

    if (petalAlpha > 0.01) {
      final pImg = touchPetal;
      final pw = 37.5 * scale;
      final ph = pw * (82.0 / 112.0);
      final paint = Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: petalAlpha);
      for (final ang in _touchAngles) {
        canvas.save();
        canvas.translate(leftCx + cos(ang) * dist, cy + sin(ang) * dist);
        canvas.rotate(ang - pi / 2);
        if (pImg != null) {
          canvas.drawImageRect(
            pImg,
            Rect.fromLTWH(0, 0, pImg.width.toDouble(), pImg.height.toDouble()),
            Rect.fromCenter(center: Offset.zero, width: pw, height: ph),
            paint,
          );
        }
        canvas.restore();
      }
    }

    if (tElapsed >= tDur && tElapsed < tDur + 0.20) {
      final rp = (tElapsed - tDur) / 0.20;
      canvas.drawCircle(
        Offset(leftCx, cy),
        (17.0 + rp * 18.0) * scale,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0
          ..color = const Color(0xFF22D3EE).withValues(alpha: 1.0 - rp),
      );
    }

    // 2) 右半边：TOUCH HOLD
    final holdDur = 0.68 / playbackRate;
    final hCycle = tDur + holdDur + 0.26;
    final hElapsed = elapsedSeconds % hCycle;
    final timeUntilHead = tDur - hElapsed;
    if (hElapsed <= tDur + holdDur + 0.14) {
      final thScale = min(0.48, 0.42 * scale);
      const closedDist = 30.0;
      final openDist = closedDist + 19.0 * sqrt2;
      final fadeIn = hElapsed < tDur * 0.05
          ? (hElapsed / max(0.001, tDur * 0.05))
          : 1.0;
      final fadeOut = hElapsed > tDur + holdDur
          ? max(0.0, 1.0 - (hElapsed - tDur - holdDur) / 0.14)
          : 1.0;
      final alpha = (fadeIn * fadeOut).clamp(0.0, 1.0);
      final petalAlphaH = timeUntilHead > 0
          ? min(1.0, hElapsed / 0.15)
          : 1.0;

      final pRaw = (1.0 - timeUntilHead / tDur).clamp(0.0, 1.0);
      final p2 = pRaw * pRaw;
      final p4 = p2 * p2;
      final closure = p4 * p4 * (9.0 - 8.0 * pRaw);
      final thDist = openDist - (openDist - closedDist) * closure;

      canvas.save();
      canvas.translate(rightCx, cy);
      canvas.scale(thScale, thScale);

      if (timeUntilHead < 0 && holdDur > 0) {
        final elapsedHold = min(holdDur, -timeUntilHead);
        final progress = (elapsedHold / holdDur).clamp(0.0, 1.0);
        final pulseCycle = elapsedHold / 0.44;
        for (int i = 0; i < 2; i++) {
          final pt = pulseCycle - i * 0.5;
          if (pt < 0) continue;
          final phase = pt % 1.0;
          final pr = 38.0 + 50.0 * phase;
          canvas.drawCircle(
            Offset.zero,
            pr,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 4.0
              ..color = const Color(0xFFFFF9A0).withValues(
                alpha: (alpha * sin(pi * phase) * 0.65).clamp(0.0, 1.0),
              ),
          );
        }

        final ringImg = holdRing;
        if (progress > 0 && ringImg != null) {
          const boxExtent = (99.75 * 300 / 480) * 2.0 * (211.0 / 193.0);
          final dstRect = Rect.fromCenter(
            center: Offset.zero,
            width: boxExtent,
            height: boxExtent,
          );
          final srcRect = Rect.fromLTWH(
            0,
            0,
            ringImg.width.toDouble(),
            ringImg.height.toDouble(),
          );
          final ringPaint = Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: alpha);
          if (progress < 1.0) {
            canvas.save();
            final wedge = Path()
              ..moveTo(0, 0)
              ..arcTo(
                Rect.fromCircle(center: Offset.zero, radius: boxExtent),
                -pi / 2,
                progress * 2 * pi,
                false,
              )
              ..close();
            canvas.clipPath(wedge);
            canvas.drawImageRect(ringImg, srcRect, dstRect, ringPaint);
            canvas.restore();
          } else {
            canvas.drawImageRect(ringImg, srcRect, dstRect, ringPaint);
          }

          if (progress > 0 && progress < 1) {
            final eAng = progress * 2 * pi - pi / 2;
            final ex = cos(eAng);
            final ey = sin(eAng);
            final eRad = min(52.0, 57.0 / (ex.abs() + ey.abs()));
            final lightPos = Offset(ex * eRad, ey * eRad);
            canvas.drawCircle(
              lightPos,
              11,
              Paint()
                ..shader = ui.Gradient.radial(
                  lightPos,
                  11,
                  [
                    Colors.white.withValues(alpha: alpha),
                    const Color(0x99FFFBC9).withValues(alpha: 0.65 * alpha),
                    const Color(0x00FFED86),
                  ],
                  const [0.0, 0.24, 1.0],
                ),
            );
          }
        }
      }

      final hpPaint = Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: alpha * petalAlphaH);
      for (int i = 0; i < 4; i++) {
        final pImg = holdPetals[i];
        if (pImg == null) continue;
        final ang = _holdAngles[i];
        final pw = pImg.width * 0.65;
        final ph = pImg.height * 0.65;
        canvas.save();
        canvas.translate(cos(ang) * thDist, sin(ang) * thDist);
        canvas.rotate(ang - pi / 2);
        canvas.drawImageRect(
          pImg,
          Rect.fromLTWH(0, 0, pImg.width.toDouble(), pImg.height.toDouble()),
          Rect.fromCenter(
            center: const Offset(0, -17.0),
            width: pw,
            height: ph,
          ),
          hpPaint,
        );
        canvas.restore();
      }

      final hPtImg = holdPoint;
      if (hPtImg != null) {
        canvas.drawImageRect(
          hPtImg,
          Rect.fromLTWH(
            0,
            0,
            hPtImg.width.toDouble(),
            hPtImg.height.toDouble(),
          ),
          Rect.fromCenter(center: Offset.zero, width: 21, height: 21),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: alpha)
            ..colorFilter = const ColorFilter.mode(
              Color(0xFF00E4ED),
              BlendMode.modulate,
            ),
        );
      }

      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_TouchAndHoldPreviewPainter oldDelegate) => true;
}

/// SLIDE 显示时机预览（真实星星与箭头贴图 + `NoteMotion.slideTrackApproachTime` 提前倍率）。
class SimaiSlideTimingPreview extends StatefulWidget {
  const SimaiSlideTimingPreview({
    super.key,
    required this.noteSpeed,
    required this.slideDisplayTiming,
    required this.playbackRate,
    required this.slideStyle,
    required this.pinkSlideStar,
    required this.rotateSlideStar,
    required this.hideSlideTrack,
    required this.slideTrackOpacity,
    required this.noteSizeScale,
  });

  final double noteSpeed;
  final double slideDisplayTiming;
  final double playbackRate;
  final SimaiNoteStyle slideStyle;
  final bool pinkSlideStar;
  final bool rotateSlideStar;
  final bool hideSlideTrack;
  final double slideTrackOpacity;
  final double noteSizeScale;

  @override
  State<SimaiSlideTimingPreview> createState() =>
      _SimaiSlideTimingPreviewState();
}

class _SimaiSlideTimingPreviewState extends State<SimaiSlideTimingPreview>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _elapsedSeconds = 0.0;
  ui.Image? _starImage;
  ui.Image? _arrowImage;
  String? _loadedStarPath;
  String? _loadedArrowPath;

  String get _starAssetPath {
    if (widget.pinkSlideStar) return 'assets/notes/simple/Star_Pink_00.png';
    return widget.slideStyle == SimaiNoteStyle.arcade
        ? 'assets/notes/classic/Star_01.png'
        : 'assets/notes/simple/Star_00.png';
  }

  String get _arrowAssetPath => widget.slideStyle == SimaiNoteStyle.arcade
      ? 'assets/notes/classic/Slide_01.png'
      : 'assets/notes/simple/Slide_00.png';

  @override
  void initState() {
    super.initState();
    _loadAssets();
    _ticker = createTicker((elapsed) {
      if (!mounted) return;
      setState(() => _elapsedSeconds = elapsed.inMicroseconds / 1000000.0);
    })..start();
  }

  @override
  void didUpdateWidget(SimaiSlideTimingPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slideStyle != widget.slideStyle ||
        oldWidget.pinkSlideStar != widget.pinkSlideStar) {
      _loadAssets();
    }
  }

  void _loadAssets() {
    final starPath = _starAssetPath;
    if (_loadedStarPath != starPath || _starImage == null) {
      _loadedStarPath = starPath;
      final sync = _SimaiPreviewAssetCache.getSync(starPath);
      if (sync != null) {
        _starImage = sync;
      } else {
        unawaited(
          _SimaiPreviewAssetCache.load(starPath).then((img) {
            if (!mounted || _loadedStarPath != starPath) return;
            setState(() => _starImage = img);
          }),
        );
      }
    }
    final arrowPath = _arrowAssetPath;
    if (_loadedArrowPath != arrowPath || _arrowImage == null) {
      _loadedArrowPath = arrowPath;
      final sync = _SimaiPreviewAssetCache.getSync(arrowPath);
      if (sync != null) {
        _arrowImage = sync;
      } else {
        unawaited(
          _SimaiPreviewAssetCache.load(arrowPath).then((img) {
            if (!mounted || _loadedArrowPath != arrowPath) return;
            setState(() => _arrowImage = img);
          }),
        );
      }
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ringTime = NoteMotion.approachTimeForSpeed(widget.noteSpeed);
    final slideTime = NoteMotion.slideTrackApproachTime(
      ringApproachTime: ringTime,
      slideDisplayTiming: widget.slideDisplayTiming,
    );
    final factor = slideTime / ringTime;
    final leadMs = (slideTime * 1000).round();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0F141A),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SLIDE 显示时机预览',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '提前 ${leadMs}ms · ${factor.toStringAsFixed(2)}x',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.72),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            height: 66,
            width: double.infinity,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
            ),
            clipBehavior: Clip.antiAlias,
            child: CustomPaint(
              painter: _SlideTimingPreviewPainter(
                elapsedSeconds: _elapsedSeconds,
                ringApproachSeconds: ringTime,
                slideApproachSeconds: slideTime,
                playbackRate: widget.playbackRate,
                rotateStar: widget.rotateSlideStar,
                hideTrack: widget.hideSlideTrack,
                trackOpacity: widget.slideTrackOpacity,
                noteScale: widget.noteSizeScale,
                starImage: _starImage,
                arrowImage: _arrowImage,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SlideTimingPreviewPainter extends CustomPainter {
  const _SlideTimingPreviewPainter({
    required this.elapsedSeconds,
    required this.ringApproachSeconds,
    required this.slideApproachSeconds,
    required this.playbackRate,
    required this.rotateStar,
    required this.hideTrack,
    required this.trackOpacity,
    required this.noteScale,
    required this.starImage,
    required this.arrowImage,
  });

  final double elapsedSeconds;
  final double ringApproachSeconds;
  final double slideApproachSeconds;
  final double playbackRate;
  final bool rotateStar;
  final bool hideTrack;
  final double trackOpacity;
  final double noteScale;
  final ui.Image? starImage;
  final ui.Image? arrowImage;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    const startX = 68.0;
    final endX = max(startX + 40.0, size.width - 26.0);
    final scale = noteScale.clamp(0.8, 1.2);

    canvas.drawCircle(
      Offset(startX, cy),
      13.0 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.22),
    );

    final arrive = max(0.12, ringApproachSeconds / playbackRate);
    final lead = max(0.04, slideApproachSeconds / playbackRate);
    final trackAt = arrive - lead;
    final slideStart = arrive + 0.18;
    final slideEnd = slideStart + 0.42;
    final shift = max(0.0, -trackAt);
    final total = slideEnd + 0.32 + shift;
    final cur = (elapsedSeconds % total) - shift;

    if (!hideTrack && cur >= trackAt && cur <= slideEnd + 0.10) {
      final rawAlpha = cur < arrive
          ? ((cur - trackAt) / lead).clamp(0.0, 1.0)
          : 1.0;
      final trackAlpha = (rawAlpha * trackOpacity).clamp(0.0, 1.0);
      final ah = 24.0 * scale;
      final aw = ah * (70.0 / 94.0);
      final aImg = arrowImage;
      final aPaint = Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Colors.white.withValues(alpha: trackAlpha);
      const steps = 6;
      for (int i = 1; i <= steps; i++) {
        final sp = i / (steps + 1);
        if (cur >= slideStart && sp < (cur - slideStart) / 0.42) continue;
        final ax = startX + (endX - startX) * sp;
        canvas.save();
        canvas.translate(ax, cy);
        canvas.rotate(pi);
        if (aImg != null) {
          canvas.drawImageRect(
            aImg,
            Rect.fromLTWH(0, 0, aImg.width.toDouble(), aImg.height.toDouble()),
            Rect.fromCenter(center: Offset.zero, width: aw, height: ah),
            aPaint,
          );
        }
        canvas.restore();
      }
    }

    double sx = startX;
    double sa = 1.0;
    double starRot = 0.0;
    if (cur < arrive) {
      final p = max(0.0, cur / arrive);
      sx = 20.0 + (startX - 20.0) * p;
      sa = min(1.0, p * 3.0);
      if (rotateStar) starRot = p * pi * 0.8;
    } else if (cur >= slideStart && cur <= slideEnd) {
      if (hideTrack) {
        sa = 0.0;
      } else {
        final sp = (cur - slideStart) / 0.42;
        sx = startX + (endX - startX) * sp;
        if (rotateStar) starRot = pi * 0.8 + sp * pi * 1.4;
      }
    } else if (cur > slideEnd) {
      if (hideTrack) {
        sa = 0.0;
      } else {
        sx = endX;
        sa = max(0.0, 1.0 - (cur - slideEnd) / 0.15);
        if (rotateStar) starRot = pi * 2.2;
      }
    }

    if (sa > 0.02) {
      final sImg = starImage;
      final sSz = 28.0 * scale;
      canvas.save();
      canvas.translate(sx, cy);
      canvas.rotate(starRot);
      if (sImg != null) {
        canvas.drawImageRect(
          sImg,
          Rect.fromLTWH(0, 0, sImg.width.toDouble(), sImg.height.toDouble()),
          Rect.fromCenter(center: Offset.zero, width: sSz, height: sSz),
          Paint()
            ..filterQuality = FilterQuality.medium
            ..color = Colors.white.withValues(alpha: sa),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SlideTimingPreviewPainter oldDelegate) => true;
}

/// 判定表示模式实时贴图样例预览（4 格暗底舞台 + 220ms 绝赞闪烁 + 主判定在上 / 快慢在下）。
class SimaiJudgementModePreview extends StatefulWidget {
  const SimaiJudgementModePreview({super.key, required this.mode});

  final SimaiJudgementDisplayMode mode;

  @override
  State<SimaiJudgementModePreview> createState() =>
      _SimaiJudgementModePreviewState();
}

class _SimaiJudgementModePreviewState extends State<SimaiJudgementModePreview> {
  Timer? _flashTimer;
  bool _flashOn = false;

  static const ColorFilter _breakHighlightFilter = ColorFilter.matrix(<double>[
    1, 0, 0, 0, 0,
    0, 1.15, 0, 0, 0,
    0, 0, 1, 0, 0,
    0, 0, 0, 1, 0,
  ]);

  @override
  void initState() {
    super.initState();
    _flashTimer = Timer.periodic(const Duration(milliseconds: 220), (_) {
      if (!mounted) return;
      setState(() => _flashOn = !_flashOn);
    });
  }

  @override
  void dispose() {
    _flashTimer?.cancel();
    super.dispose();
  }

  Widget _sprite(
    String fileName, {
    required double height,
    bool highlight = false,
  }) {
    final img = Image.asset(
      'assets/judgements/tap/$fileName',
      package: 'simai_flutter',
      height: height,
      fit: BoxFit.contain,
    );
    if (!highlight) return img;
    return ColorFiltered(colorFilter: _breakHighlightFilter, child: img);
  }

  Widget _slot(
    BuildContext context, {
    required String label,
    String? mainFile,
    String? subFile,
    bool highlight = false,
  }) {
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            height: 44,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (mainFile != null)
                  _sprite(mainFile, height: 22, highlight: highlight),
                if (subFile != null) ...[
                  if (mainFile != null) const SizedBox(height: 2),
                  _sprite(subFile, height: 13),
                ],
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.56),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final cat = mode.category;
    final variant = mode.variant;
    final hideMain = variant == 'D';

    // 1) CP / 绝赞CP
    final String? cpFile = hideMain
        ? null
        : (cat == 1
              ? 'UI_GAM_Perfect.webp'
              : (_flashOn
                    ? 'UI_GAM_Critical_Break.webp'
                    : 'UI_GAM_Critical.webp'));
    final bool cpHighlight = !hideMain && cat != 1 && _flashOn;
    final String cpLabel = cat == 1 ? 'CP/P' : '绝赞CP(闪)';

    // 2) 快 Great
    String? greatMain = 'UI_GAM_Great.webp';
    String? greatSub;
    if (variant == 'B' || variant == 'E') {
      greatSub = 'UI_GAM_Fast.webp';
    } else if (variant == 'C') {
      greatMain = 'UI_GAM_FastGreat.webp';
    } else if (variant == 'D') {
      greatMain = null;
      greatSub = 'UI_GAM_Fast.webp';
    }

    // 3) 慢 Good
    String? goodMain = 'UI_GAM_Good.webp';
    String? goodSub;
    if (variant == 'B' || variant == 'E') {
      goodSub = 'UI_GAM_Late.webp';
    } else if (variant == 'C') {
      goodMain = 'UI_GAM_LateGood.webp';
    } else if (variant == 'D') {
      goodMain = null;
      goodSub = 'UI_GAM_Late.webp';
    }

    // 4) 绝赞 P（仅粒度 1 合并 CP/P 时闪烁红边；粒度 2/3 与普通 NOTE P 共用贴图且无闪烁、无红边）
    String? breakMain;
    String? breakSub;
    bool breakHighlight = false;
    final String breakLabel = cat == 1 ? '绝赞P(闪)' : '绝赞P';
    if (cat == 1) {
      if (!hideMain) {
        breakMain = _flashOn
            ? 'UI_GAM_Perfect_Break.webp'
            : 'UI_GAM_Perfect.webp';
        breakHighlight = _flashOn;
        if (variant == 'E') breakSub = 'UI_GAM_Late.webp';
      }
    } else {
      if (!hideMain) {
        breakMain = (cat == 3 && variant == 'C')
            ? 'UI_GAM_LatePerfect.webp'
            : 'UI_GAM_Perfect.webp';
      }
      if (variant == 'E' || (cat == 3 && (variant == 'B' || variant == 'D'))) {
        breakSub = 'UI_GAM_Late.webp';
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF0B0F14),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: Row(
        children: [
          _slot(
            context,
            label: cpLabel,
            mainFile: cpFile,
            highlight: cpHighlight,
          ),
          _slot(
            context,
            label: '快Great',
            mainFile: greatMain,
            subFile: greatSub,
          ),
          _slot(
            context,
            label: '慢Good',
            mainFile: goodMain,
            subFile: goodSub,
          ),
          _slot(
            context,
            label: breakLabel,
            mainFile: breakMain,
            subFile: breakSub,
            highlight: breakHighlight,
          ),
        ],
      ),
    );
  }
}
