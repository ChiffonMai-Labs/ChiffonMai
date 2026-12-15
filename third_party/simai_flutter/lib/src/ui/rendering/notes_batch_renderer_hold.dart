part of 'notes_batch_renderer.dart';

// 预计算单位正六边形 6 个顶点的余弦/正弦基向量，每音符仅需一次 cos/sin。
const double _hexSin60 = 0.8660254037844386;
const List<double> _hexUnitX = <double>[1.0, 0.5, -0.5, -1.0, -0.5, 0.5];
const List<double> _hexUnitY = <double>[
  0.0,
  _hexSin60,
  _hexSin60,
  0.0,
  -_hexSin60,
  -_hexSin60,
];

// 复用 Hold 静态画笔与路径，彻底消除热路径 Paint/Path/List 堆分配。
final Paint _holdHighlightPaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

final Paint _holdFillPaint = Paint()
  ..style = PaintingStyle.fill
  ..isAntiAlias = true;

final Paint _holdStrokePaint = Paint()
  ..style = PaintingStyle.stroke
  ..strokeJoin = StrokeJoin.round
  ..isAntiAlias = true;

final Path _holdHighlightPath = Path();
final Path _holdOuterPath = Path();
final Path _holdInnerPath = Path();
final Path _holdCombinedPath = Path()..fillType = PathFillType.evenOdd;
final Path _holdSegmentPath = Path();

final Paint _holdTexturePaint = Paint()
  ..filterQuality = FilterQuality.medium
  ..isAntiAlias = true;

const List<double> _holdActiveBrightnessCurve = <double>[
  0.714, 0.51, 0.286, 0.095, 0.0, 0.01, 0.095, 0.293,
  0.552, 0.762, 0.917, 0.976, 1.0, 0.995, 0.969, 0.917,
];
const double _holdActiveCycleMs = 16000.0 / 60.0;

Color _tintHoldColor(Color base, double factor, int alpha) {
  if ((factor - 1.0).abs() < 1e-4) return base.withAlpha(alpha);
  final r = (base.r * 255.0 * factor).round().clamp(0, 255);
  final g = (base.g * 255.0 * factor).round().clamp(0, 255);
  final b = (base.b * 255.0 * factor).round().clamp(0, 255);
  return Color.fromARGB(alpha, r, g, b);
}

double _holdActiveBrightness(double elapsedMs) {
  if (elapsedMs < 0) return 1.0;
  final steps = _holdActiveBrightnessCurve.length;
  final pos = ((elapsedMs % _holdActiveCycleMs) / _holdActiveCycleMs) * steps;
  final index = pos.floor();
  final t = pos - index;
  final a = _holdActiveBrightnessCurve[index % steps];
  final b = _holdActiveBrightnessCurve[(index + 1) % steps];
  return 0.82 + (a + (b - a) * t) * 0.18;
}

/// 原地向 [path] 写入 Hold 胶囊六边形外包络（顶点顺序与原 getHull 一致），零 List/Offset 分配。
void _writeHoldHullPath(
  Path path,
  Offset head,
  Offset tail,
  double radius,
  double ca,
  double sa,
) {
  final double vx0 = (ca * _hexUnitX[0] - sa * _hexUnitY[0]) * radius;
  final double vy0 = (sa * _hexUnitX[0] + ca * _hexUnitY[0]) * radius;
  final double vx1 = (ca * _hexUnitX[1] - sa * _hexUnitY[1]) * radius;
  final double vy1 = (sa * _hexUnitX[1] + ca * _hexUnitY[1]) * radius;
  final double vx2 = (ca * _hexUnitX[2] - sa * _hexUnitY[2]) * radius;
  final double vy2 = (sa * _hexUnitX[2] + ca * _hexUnitY[2]) * radius;
  final double vx3 = (ca * _hexUnitX[3] - sa * _hexUnitY[3]) * radius;
  final double vy3 = (sa * _hexUnitX[3] + ca * _hexUnitY[3]) * radius;
  final double vx4 = (ca * _hexUnitX[4] - sa * _hexUnitY[4]) * radius;
  final double vy4 = (sa * _hexUnitX[4] + ca * _hexUnitY[4]) * radius;
  final double vx5 = (ca * _hexUnitX[5] - sa * _hexUnitY[5]) * radius;
  final double vy5 = (sa * _hexUnitX[5] + ca * _hexUnitY[5]) * radius;

  // 顺序：[t[2], h[2], h[1], h[0], h[5], t[5], t[4], t[3]]
  path
    ..reset()
    ..moveTo(tail.dx + vx2, tail.dy + vy2)
    ..lineTo(head.dx + vx2, head.dy + vy2)
    ..lineTo(head.dx + vx1, head.dy + vy1)
    ..lineTo(head.dx + vx0, head.dy + vy0)
    ..lineTo(head.dx + vx5, head.dy + vy5)
    ..lineTo(tail.dx + vx5, tail.dy + vy5)
    ..lineTo(tail.dx + vx4, tail.dy + vy4)
    ..lineTo(tail.dx + vx3, tail.dy + vy3)
    ..close();
}

void _drawHold(
  Canvas canvas, {
  required SimaiGame game,
  required Note note,
  required double noteTime,
  required int collectionIndex,
  required int noteIndex,
  required bool isEach,
  required bool isOpposite,
  required BaseNoteDrawState state,
}) {
  if (state.progress < 0.0) return;
  if (note.location.group != NoteGroup.tap) return;

  final bool isBreak =
      note.type == NoteType.breakNote || (note.styles & NoteStyles.mine) != 0;
  final bool isEx = (note.styles & NoteStyles.ex) != 0 && game.highlightExNotes;

  final Color baseColor = isBreak
      ? SimaiColors.holdBreak
      : (isEach ? SimaiColors.holdEach : SimaiColors.holdNormal);

  const int alpha = 255;

  if (state.progress < 1.0) {
    _drawApproachArc(
      canvas,
      game: game,
      progress: state.progress,
      currentRadius: state.currentRadius,
      drawAngle: state.drawAngle,
      color: baseColor,
      alpha: alpha,
      connectEach: isEach,
      isOpposite: isOpposite,
    );
  }

  final double duration = note.length ?? 0;
  final double endTime = noteTime + duration;
  if (game.chartTime >= endTime) return;

  final session = game.gameplaySession;
  final double tailProgressRaw =
      1.0 - (endTime - game.chartTime) / state.approachTime;

  final double startRadius =
      game.chartRadius * BaseNoteComponent.initialRadiusRatio;

  final double tm = tailProgressRaw < BaseNoteComponent.scaleInProgressRatio
      ? 0.0
      : ((tailProgressRaw - BaseNoteComponent.scaleInProgressRatio) /
                (1.0 - BaseNoteComponent.scaleInProgressRatio))
            .clamp(0.0, 1.0);
  final double tailRadius = startRadius + (game.chartRadius - startRadius) * tm;

  final Offset tailPos = Offset(
    game.chartCenter.dx + tailRadius * cos(state.drawAngle),
    game.chartCenter.dy + tailRadius * sin(state.drawAngle),
  );

  final bool isPressed =
      (session == null &&
          game.chartTime >= noteTime &&
          game.autoPlayTimeline.headGradeFor(collectionIndex, noteIndex) !=
              SimaiJudgeGrade.miss) ||
      (session != null &&
          session.isHoldPressed(collectionIndex, noteIndex, game.chartTime));
  final double pressedElapsedMs = isPressed
      ? (game.chartTime - noteTime) * 1000.0
      : -1.0;
  final bool isMissed =
      session != null &&
      !isPressed &&
      game.chartTime > noteTime &&
      (session.isHeadResolved(collectionIndex, noteIndex) ||
          game.chartTime > noteTime + SimaiTapJudgementRules.maximumWindowSeconds);

  // Hold 运行在 Pass 1 底层矢量阶段，无需触发 SpriteBatch flush。
  _drawHoldHexagon(
    canvas,
    head: state.drawPosition,
    tail: tailPos,
    rotation: state.drawAngle,
    color: baseColor,
    scale: state.drawScale,
    alpha: alpha,
    noteScale: game.noteScale,
    chartRadius: game.chartRadius,
    highlight: isEx,
    holdStyle: game.holdStyle,
    isBreak: isBreak,
    isEach: isEach,
    isPressed: isPressed,
    isMissed: isMissed,
    pressedElapsedMs: pressedElapsedMs,
    noteAssets: game.noteAssets,
  );
}

void _drawHoldHexagon(
  Canvas canvas, {
  required Offset head,
  required Offset tail,
  required double rotation,
  required Color color,
  required double scale,
  required int alpha,
  required double noteScale,
  required double chartRadius,
  required bool highlight,
  required SimaiNoteStyle holdStyle,
  required bool isBreak,
  required bool isEach,
  required bool isPressed,
  required bool isMissed,
  required double pressedElapsedMs,
  NoteAssetManager? noteAssets,
}) {
  final double outerRadius = NoteGeometry.tapStarHoldRadius * scale * noteScale;

  final double dx = head.dx - tail.dx;
  final double dy = head.dy - tail.dy;
  final double angle = (dx.abs() < 0.001 && dy.abs() < 0.001)
      ? rotation
      : atan2(dy, dx);
  final double ca = cos(angle);
  final double sa = sin(angle);

  final SimaiNoteStyle effectiveStyle =
      SimaiNoteStyle.normalizeForHold(holdStyle);
  if (effectiveStyle == SimaiNoteStyle.arcade ||
      effectiveStyle == SimaiNoteStyle.simple) {
    final bodyImage = noteAssets?.holdBodyImage(
      isBreak: isBreak,
      isEach: isEach,
      isPressed: isPressed,
      isMissed: isMissed,
    );
    if (bodyImage != null) {
      _drawTexturedHoldBody(
        canvas,
        noteAssets: noteAssets!,
        bodyImage: bodyImage,
        head: head,
        tail: tail,
        angle: angle,
        outerRadius: outerRadius,
        alpha: alpha,
        highlight: highlight,
        isBreak: isBreak,
        isEach: isEach,
        isPressed: isPressed,
        isMissed: isMissed,
      );
      return;
    }
  }
  if (effectiveStyle == SimaiNoteStyle.arcade) {
    _drawArcadeHoldBody(
      canvas,
      head: head,
      tail: tail,
      ca: ca,
      sa: sa,
      outerRadius: outerRadius,
      scale: scale,
      alpha: alpha,
      noteScale: noteScale,
      chartRadius: chartRadius,
      highlight: highlight,
      isBreak: isBreak,
      isEach: isEach,
      isPressed: isPressed,
      pressedElapsedMs: pressedElapsedMs,
    );
    return;
  }
  if (effectiveStyle == SimaiNoteStyle.simple) {
    _drawAstroSimpleHoldBody(
      canvas,
      head: head,
      tail: tail,
      ca: ca,
      sa: sa,
      outerRadius: outerRadius,
      scale: scale,
      alpha: alpha,
      noteScale: noteScale,
      chartRadius: chartRadius,
      highlight: highlight,
      isBreak: isBreak,
      isEach: isEach,
      isPressed: isPressed,
      pressedElapsedMs: pressedElapsedMs,
    );
    return;
  }

  if (highlight && alpha > 0) {
    _holdHighlightPaint
      ..color = color.withAlpha((alpha * 0.4).toInt())
      ..strokeWidth = 12.0 * scale * noteScale;
    _writeHoldHullPath(
      _holdHighlightPath,
      head,
      tail,
      outerRadius + 6.0 * scale * noteScale,
      ca,
      sa,
    );
    canvas.drawPath(_holdHighlightPath, _holdHighlightPaint);
  }

  const double innerRatio = 0.7;
  final double innerRadius = outerRadius * innerRatio;

  _writeHoldHullPath(_holdOuterPath, head, tail, outerRadius, ca, sa);
  _writeHoldHullPath(_holdInnerPath, head, tail, innerRadius, ca, sa);

  // Path.reset() 会把 fillType 清回 nonZero，必须重新指定 evenOdd 确保 Hold 中央镂空。
  _holdCombinedPath
    ..reset()
    ..fillType = PathFillType.evenOdd
    ..addPath(_holdOuterPath, Offset.zero)
    ..addPath(_holdInnerPath, Offset.zero);

  _holdFillPaint
    ..shader = null
    ..color = color.withAlpha(alpha);
  canvas.drawPath(_holdCombinedPath, _holdFillPaint);

  _holdStrokePaint
    ..color = Colors.white.withAlpha(alpha)
    ..strokeWidth = 2.0 * scale * noteScale;
  // 一次描边即可同时勾勒内外轮廓两条闭合子路径。
  canvas.drawPath(_holdCombinedPath, _holdStrokePaint);

  final double dotRadius = 5.0 * scale * noteScale;
  canvas.drawCircle(head, dotRadius, _holdFillPaint);
  canvas.drawCircle(tail, dotRadius, _holdFillPaint);
}

/// 官方机台风格 Hold（借鉴 LXNS `HoldRenderer`：6 段梯形渐变色带、中央透明镂空、黑白双线与按压辉光）。
void _drawArcadeHoldBody(
  Canvas canvas, {
  required Offset head,
  required Offset tail,
  required double ca,
  required double sa,
  required double outerRadius,
  required double scale,
  required int alpha,
  required double noteScale,
  required double chartRadius,
  required bool highlight,
  required bool isBreak,
  required bool isEach,
  required bool isPressed,
  required double pressedElapsedMs,
}) {
  final double strokeW = 2.0 * scale * noteScale;
  const double innerRatio = SimaiVisualTokens.holdInnerRatio;
  final double innerRadius = outerRadius * innerRatio;

  _writeHoldHullPath(_holdOuterPath, head, tail, outerRadius, ca, sa);
  _writeHoldHullPath(_holdInnerPath, head, tail, innerRadius, ca, sa);

  if (highlight && alpha > 0) {
    final Color exColor = isBreak
        ? SimaiVisualTokens.colorExOverlayBreak
        : (isEach
              ? SimaiVisualTokens.colorExOverlaySimultaneous
              : SimaiVisualTokens.colorExOverlayNormal);
    _writeHoldHullPath(
      _holdHighlightPath,
      head,
      tail,
      outerRadius * 1.19,
      ca,
      sa,
    );
    _holdCombinedPath
      ..reset()
      ..fillType = PathFillType.evenOdd
      ..addPath(_holdHighlightPath, Offset.zero)
      ..addPath(_holdOuterPath, Offset.zero);
    _holdFillPaint
      ..shader = null
      ..color = exColor.withAlpha((exColor.a * alpha).round().clamp(0, 255));
    canvas.drawPath(_holdCombinedPath, _holdFillPaint);
  }

  // 先画加宽黑底描边，后续环带色块覆盖内侧，仅外露 1× 清晰黑边。
  _holdStrokePaint
    ..color = Colors.black.withAlpha(alpha)
    ..strokeWidth = strokeW * 3.0;
  if (!highlight) {
    canvas.drawPath(_holdOuterPath, _holdStrokePaint);
  }
  canvas.drawPath(_holdInnerPath, _holdStrokePaint);

  final Color gradStart = isBreak
      ? SimaiVisualTokens.colorBreakGradientStart
      : (isEach
            ? SimaiVisualTokens.colorSimultaneousGradientStart
            : SimaiVisualTokens.colorTapGradientStart);
  final Color gradEnd = isBreak
      ? SimaiVisualTokens.colorBreakGradientEnd
      : (isEach
            ? SimaiVisualTokens.colorSimultaneousGradientEnd
            : SimaiVisualTokens.colorTapGradientEnd);
  final double brightness =
      isPressed ? _holdActiveBrightness(pressedElapsedMs) : 1.0;
  final Color lightColor = _tintHoldColor(
    Color.lerp(gradStart, Colors.white, SimaiVisualTokens.noteLightenRatio)!,
    brightness,
    alpha,
  );
  final Color bodyColor = _tintHoldColor(gradEnd, brightness, alpha);

  // 外包络 6 个顶点按逆/顺时针闭环依次为：h0, h1, t2, t3, t4, h5（内环按 innerRatio 同构缩放）。
  final double ox0 = (ca * _hexUnitX[0] - sa * _hexUnitY[0]) * outerRadius;
  final double oy0 = (sa * _hexUnitX[0] + ca * _hexUnitY[0]) * outerRadius;
  final double ox1 = (ca * _hexUnitX[1] - sa * _hexUnitY[1]) * outerRadius;
  final double oy1 = (sa * _hexUnitX[1] + ca * _hexUnitY[1]) * outerRadius;
  final double ox5 = (ca * _hexUnitX[5] - sa * _hexUnitY[5]) * outerRadius;
  final double oy5 = (sa * _hexUnitX[5] + ca * _hexUnitY[5]) * outerRadius;

  // 纯色分层绘制：底环主体带 + 头部斜边高光带，消除每条 Hold 每帧 7 个 Shader 分配。
  _holdCombinedPath
    ..reset()
    ..fillType = PathFillType.evenOdd
    ..addPath(_holdOuterPath, Offset.zero)
    ..addPath(_holdInnerPath, Offset.zero);
  _holdFillPaint
    ..shader = null
    ..color = bodyColor;
  canvas.drawPath(_holdCombinedPath, _holdFillPaint);

  _holdSegmentPath
    ..reset()
    ..moveTo(head.dx + ox5, head.dy + oy5)
    ..lineTo(head.dx + ox0, head.dy + oy0)
    ..lineTo(head.dx + ox1, head.dy + oy1)
    ..lineTo(head.dx + ox1 * innerRatio, head.dy + oy1 * innerRatio)
    ..lineTo(head.dx + ox0 * innerRatio, head.dy + oy0 * innerRatio)
    ..lineTo(head.dx + ox5 * innerRatio, head.dy + oy5 * innerRatio)
    ..close();
  _holdFillPaint.color = Color.lerp(bodyColor, lightColor, 0.72)!;
  canvas.drawPath(_holdSegmentPath, _holdFillPaint);

  _holdStrokePaint
    ..color = _tintHoldColor(Colors.white, brightness, alpha)
    ..strokeWidth = strokeW;
  canvas.drawPath(_holdOuterPath, _holdStrokePaint);
  canvas.drawPath(_holdInnerPath, _holdStrokePaint);

  final Color dotBaseColor = isBreak
      ? SimaiColors.holdBreak
      : (isEach ? SimaiColors.holdEach : SimaiColors.holdNormal);
  final double dotRadius = outerRadius * 0.15;
  if (isPressed && chartRadius > 0) {
    final double glowOuter = chartRadius * 0.056;
    if (glowOuter >= 1.0) {
      _holdFillPaint.color = gradStart.withAlpha((alpha * 0.34).round());
      canvas.drawCircle(head, glowOuter, _holdFillPaint);
      _holdFillPaint.color = gradStart.withAlpha((alpha * 0.62).round());
      canvas.drawCircle(head, glowOuter * 0.62, _holdFillPaint);
      _holdFillPaint.color = Colors.white.withAlpha((alpha * 0.92).round());
      canvas.drawCircle(head, max(dotRadius * 1.25, glowOuter * 0.30), _holdFillPaint);
    }
  } else {
    _holdFillPaint.color = dotBaseColor.withAlpha(alpha);
    canvas.drawCircle(head, dotRadius, _holdFillPaint);
  }
  _holdFillPaint.color = _tintHoldColor(dotBaseColor, brightness, alpha);
  canvas.drawCircle(tail, dotRadius, _holdFillPaint);
}

/// 参考 AstroDX `Design/Sample Skin` 的简洁风格 Hold：
/// 圆角六边形轮廓、外彩边 + 内白管线双层描边、侧轨深饱和与端头高光渐变、纯净镂空中心。
void _drawAstroSimpleHoldBody(
  Canvas canvas, {
  required Offset head,
  required Offset tail,
  required double ca,
  required double sa,
  required double outerRadius,
  required double scale,
  required int alpha,
  required double noteScale,
  required double chartRadius,
  required bool highlight,
  required bool isBreak,
  required bool isEach,
  required bool isPressed,
  required double pressedElapsedMs,
}) {
  final double strokeW = 2.0 * scale * noteScale;
  const double innerRatio = 0.56;
  final double innerRadius = outerRadius * innerRatio;

  _writeHoldHullPath(_holdOuterPath, head, tail, outerRadius, ca, sa);
  _writeHoldHullPath(_holdInnerPath, head, tail, innerRadius, ca, sa);

  if (highlight && alpha > 0) {
    final Color exColor = isBreak
        ? SimaiVisualTokens.colorExOverlayBreak
        : (isEach
              ? SimaiVisualTokens.colorExOverlaySimultaneous
              : SimaiVisualTokens.colorExOverlayNormal);
    _writeHoldHullPath(
      _holdHighlightPath,
      head,
      tail,
      outerRadius * 1.19,
      ca,
      sa,
    );
    _holdCombinedPath
      ..reset()
      ..fillType = PathFillType.evenOdd
      ..addPath(_holdHighlightPath, Offset.zero)
      ..addPath(_holdOuterPath, Offset.zero);
    _holdFillPaint
      ..shader = null
      ..color = exColor.withAlpha((exColor.a * alpha).round().clamp(0, 255));
    canvas.drawPath(_holdCombinedPath, _holdFillPaint);
  }

  final Color rimBase = isBreak
      ? SimaiAstroSimpleColors.holdBreakRim
      : (isEach
            ? SimaiAstroSimpleColors.holdEachRim
            : SimaiAstroSimpleColors.holdPinkRim);
  final Color railBase = isBreak
      ? SimaiAstroSimpleColors.holdBreakRail
      : (isEach
            ? SimaiAstroSimpleColors.holdEachRail
            : SimaiAstroSimpleColors.holdPinkRail);
  final Color capBase = isBreak
      ? SimaiAstroSimpleColors.holdBreakCap
      : (isEach
            ? SimaiAstroSimpleColors.holdEachCap
            : SimaiAstroSimpleColors.holdPinkCap);
  final Color glowBase = isBreak
      ? SimaiAstroSimpleColors.holdBreakGlow
      : (isEach
            ? SimaiAstroSimpleColors.holdEachGlow
            : SimaiAstroSimpleColors.holdPinkGlow);

  final double brightness =
      isPressed ? _holdActiveBrightness(pressedElapsedMs) : 1.0;
  final Color rimColor = _tintHoldColor(rimBase, brightness, alpha);
  final Color railColor = _tintHoldColor(railBase, brightness, alpha);
  final Color capColor = _tintHoldColor(capBase, brightness, alpha);
  final Color glowColor = _tintHoldColor(glowBase, brightness, alpha);

  // 轮廓描边配色对齐经典 HOLD 的纯黑描边，免逐帧模糊开销，并与 EX 保护套拉开对比度。
  // 开启 EX 保护套时不画外圈黑边，避免脏边渗入保护套内缘。
  _holdStrokePaint
    ..color = Colors.black.withAlpha(alpha)
    ..strokeWidth = strokeW * 4.2;
  if (!highlight) {
    canvas.drawPath(_holdOuterPath, _holdStrokePaint);
  }
  _holdStrokePaint.strokeWidth = strokeW * 2.8;
  canvas.drawPath(_holdInnerPath, _holdStrokePaint);

  // 外层高饱和彩框。
  _holdStrokePaint
    ..color = rimColor
    ..strokeWidth = strokeW * 2.5;
  canvas.drawPath(_holdOuterPath, _holdStrokePaint);
  _holdStrokePaint.strokeWidth = strokeW * 2.0;
  canvas.drawPath(_holdInnerPath, _holdStrokePaint);

  // 主体横向宝石渐变：两侧直轨深饱和、中轴端头提亮。
  final Offset mid = Offset((head.dx + tail.dx) * 0.5, (head.dy + tail.dy) * 0.5);
  final Offset perp = Offset(-sa * outerRadius, ca * outerRadius);
  _holdCombinedPath
    ..reset()
    ..fillType = PathFillType.evenOdd
    ..addPath(_holdOuterPath, Offset.zero)
    ..addPath(_holdInnerPath, Offset.zero);
  _holdFillPaint.shader = ui.Gradient.linear(
    mid - perp,
    mid + perp,
    [railColor, capColor, glowColor, capColor, railColor],
    const [0.0, 0.28, 0.5, 0.72, 1.0],
  );
  canvas.drawPath(_holdCombinedPath, _holdFillPaint);
  _holdFillPaint.shader = null;

  // 紧贴彩框内侧的纯白亮线，呼应 AstroDX hold.png 双层边框。
  _writeHoldHullPath(
    _holdHighlightPath,
    head,
    tail,
    outerRadius - strokeW * 0.65,
    ca,
    sa,
  );
  _holdStrokePaint
    ..color = _tintHoldColor(Colors.white, brightness, alpha)
    ..strokeWidth = strokeW * 1.1;
  canvas.drawPath(_holdHighlightPath, _holdStrokePaint);

  _writeHoldHullPath(
    _holdHighlightPath,
    head,
    tail,
    innerRadius + strokeW * 0.55,
    ca,
    sa,
  );
  canvas.drawPath(_holdHighlightPath, _holdStrokePaint);

  if (isPressed && chartRadius > 0) {
    final double glowOuter = chartRadius * 0.058;
    if (glowOuter >= 1.0) {
      _holdFillPaint.shader = ui.Gradient.radial(
        head,
        glowOuter,
        [
          Colors.white.withAlpha((alpha * 0.92).round()),
          glowColor.withAlpha((alpha * 0.62).round()),
          const Color(0x00000000),
        ],
        const [0.0, 0.45, 1.0],
      );
      canvas.drawCircle(head, glowOuter, _holdFillPaint);
      _holdFillPaint.shader = null;
    }
  }
}

void _drawVerticalThreeSlice(
  Canvas canvas,
  ui.Image image,
  double localLength,
  double topCapPx,
  double bottomCapPx,
  Paint paint,
) {
  final double imgW = image.width.toDouble();
  final double imgH = image.height.toDouble();
  if (localLength >= topCapPx + bottomCapPx) {
    final center = Rect.fromLTRB(1.0, topCapPx, imgW - 1.0, imgH - bottomCapPx);
    final dst = Rect.fromCenter(
      center: Offset.zero,
      width: imgW,
      height: localLength,
    );
    canvas.drawImageNine(image, center, dst, paint);
    return;
  }
  final double halfLen = max(0.5, localLength * 0.5);
  final double capScale =
      (halfLen / max(topCapPx, bottomCapPx)).clamp(0.0, 1.0);
  final double usedTopSrc = topCapPx * capScale;
  final double usedBotSrc = bottomCapPx * capScale;
  canvas.drawImageRect(
    image,
    Rect.fromLTRB(0.0, 0.0, imgW, usedTopSrc),
    Rect.fromLTRB(-imgW * 0.5, -halfLen, imgW * 0.5, 0.0),
    paint,
  );
  canvas.drawImageRect(
    image,
    Rect.fromLTRB(0.0, imgH - usedBotSrc, imgW, imgH),
    Rect.fromLTRB(-imgW * 0.5, 0.0, imgW * 0.5, halfLen),
    paint,
  );
}

void _drawTexturedHoldBody(
  Canvas canvas, {
  required NoteAssetManager noteAssets,
  required ui.Image bodyImage,
  required Offset head,
  required Offset tail,
  required double angle,
  required double outerRadius,
  required int alpha,
  required bool highlight,
  required bool isBreak,
  required bool isEach,
  required bool isPressed,
  required bool isMissed,
}) {
  if (outerRadius <= 0 || alpha <= 0) return;
  final double span = (head - tail).distance;
  final Offset mid = Offset(
    (head.dx + tail.dx) * 0.5,
    (head.dy + tail.dy) * 0.5,
  );
  final double targetWidth = outerRadius * 1.975;
  final double targetLength = span + outerRadius * 2.34;
  final double uniformScale = targetWidth / bodyImage.width;
  if (uniformScale <= 0 || !uniformScale.isFinite) return;
  final double localLength = targetLength / uniformScale;
  final double capPx = noteAssets.holdCapHeightPx;

  canvas.save();
  canvas.translate(mid.dx, mid.dy);
  canvas.rotate(angle + pi / 2);
  canvas.scale(uniformScale, uniformScale);

  if (highlight) {
    final exImage = noteAssets.holdExImage(isBreak: isBreak);
    if (exImage != null) {
      final Color exTint = isBreak
          ? const Color(0xFFFFD6A0)
          : (isEach ? const Color(0xFFFFF7B0) : const Color(0xFFFFD5F2));
      _holdTexturePaint
        ..color = const Color(0xFFFFFFFF)
        ..colorFilter = ColorFilter.mode(
          exTint.withAlpha(alpha),
          BlendMode.modulate,
        );
      _drawVerticalThreeSlice(
        canvas,
        exImage,
        localLength + 2 * NoteAssetManager.holdGlowPadding,
        capPx + NoteAssetManager.holdGlowPadding,
        capPx + NoteAssetManager.holdGlowPadding,
        _holdTexturePaint,
      );
      _holdTexturePaint.colorFilter = null;
    }
  }

  _holdTexturePaint
    ..colorFilter = null
    ..color = Colors.white.withAlpha(alpha);
  _drawVerticalThreeSlice(
    canvas,
    bodyImage,
    localLength,
    capPx,
    capPx,
    _holdTexturePaint,
  );
  canvas.restore();

  final endImage = noteAssets.holdEndImage(isBreak: isBreak, isEach: isEach);
  if (endImage != null) {
    final int endAlpha = isMissed ? (alpha * 0.55).round() : alpha;
    final double endSize = outerRadius * 0.95;
    final srcRect = Rect.fromLTWH(
      0.0,
      0.0,
      endImage.width.toDouble(),
      endImage.height.toDouble(),
    );
    _holdTexturePaint
      ..colorFilter = null
      ..color = Colors.white.withAlpha(endAlpha);
    if (!isMissed) {
      final double headSize = isPressed ? endSize * 1.55 : endSize;
      canvas.drawImageRect(
        endImage,
        srcRect,
        Rect.fromCenter(center: head, width: headSize, height: headSize),
        _holdTexturePaint,
      );
    }
    canvas.drawImageRect(
      endImage,
      srcRect,
      Rect.fromCenter(center: tail, width: endSize, height: endSize),
      _holdTexturePaint,
    );
  }
}
