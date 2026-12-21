import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../utils/AppTheme.dart';
import '../utils/WavyProgressPreferences.dart';

/// Material 3 Expressive 风格动态波浪线进度条。
///
/// 支持确定态（波浪激活段 + 断口间隙 + 直线剩余轨道 + 右端停止圆点）与
/// 不确定态（流动波浪段 + 两侧直线轨道）。在 0%、100% 或系统开启
/// 「减少动态效果」时自动停止动画，避免持续耗电。
class WavyLinearProgressIndicator extends StatefulWidget {
  final double? value;
  final Color? color;
  final Animation<Color?>? valueColor;
  final Color? backgroundColor;
  final double minHeight;
  final bool animate;

  const WavyLinearProgressIndicator({
    super.key,
    this.value,
    this.color,
    this.valueColor,
    this.backgroundColor,
    this.minHeight = 4,
    this.animate = true,
  });

  @override
  State<WavyLinearProgressIndicator> createState() =>
      _WavyLinearProgressIndicatorState();
}

class _WavyLinearProgressIndicatorState
    extends State<WavyLinearProgressIndicator> with TickerProviderStateMixin {
  late final AnimationController _phaseController;
  late final AnimationController _indeterminateController;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _phaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _indeterminateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncTickers();
  }

  @override
  void didUpdateWidget(covariant WavyLinearProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value ||
        oldWidget.animate != widget.animate) {
      _syncTickers();
    }
  }

  void _syncTickers() {
    final target = widget.value;
    if (_disableAnimations || !widget.animate) {
      _phaseController.stop();
      _indeterminateController.stop();
      return;
    }
    if (target == null) {
      _phaseController.stop();
      if (!_indeterminateController.isAnimating) {
        _indeterminateController.repeat();
      }
      return;
    }
    _indeterminateController.stop();
    final clamped = target.clamp(0.0, 1.0);
    if (clamped > 0.005 && clamped < 0.995) {
      if (!_phaseController.isAnimating) {
        _phaseController.repeat();
      }
    } else {
      _phaseController.stop();
    }
  }

  @override
  void dispose() {
    _phaseController.dispose();
    _indeterminateController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final indicatorTheme = ProgressIndicatorTheme.of(context);
    final activeColor = widget.valueColor?.value ??
        widget.color ??
        indicatorTheme.color ??
        scheme.primary;
    final trackColor = widget.backgroundColor ??
        indicatorTheme.linearTrackColor ??
        scheme.surfaceContainerHighest;
    final strokeWidth = widget.minHeight.clamp(3.0, 5.5).toDouble();
    final amplitude = (widget.minHeight * 0.65).clamp(2.2, 3.4).toDouble();
    final totalHeight = (strokeWidth + amplitude * 2 + 2.0).clamp(10.0, 14.0);
    final target = widget.value;

    if (target == null) {
      // 开启「减少动态效果」时退回静态圆角进度条，不保持持续帧刷新。
      if (_disableAnimations) {
        return LinearProgressIndicator(
          value: 0.35,
          color: activeColor,
          backgroundColor: trackColor,
          minHeight: strokeWidth,
          borderRadius: BorderRadius.circular(strokeWidth),
        );
      }
      return SizedBox(
        height: totalHeight,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _indeterminateController,
          builder: (context, _) {
            final t = _indeterminateController.value;
            // 头尾采用非对称缓动，呈现 M3E 伸缩滑移的流动波浪段。
            final head = Curves.easeInOutCubic.transform(
              ((t * 1.35)).clamp(0.0, 1.0),
            );
            final tail = Curves.easeInCubic.transform(
              (((t - 0.25) / 0.75)).clamp(0.0, 1.0),
            );
            return CustomPaint(
              painter: _WavyLinearPainter(
                value: null,
                rangeStart: tail.clamp(0.0, 1.0),
                rangeEnd: head.clamp(0.0, 1.0),
                phase: -t * math.pi * 4.0,
                strokeWidth: strokeWidth,
                amplitude: amplitude,
                wavelength: 28.0,
                gap: 4.5,
                activeColor: activeColor,
                trackColor: trackColor,
              ),
            );
          },
        ),
      );
    }

    final clamped = target.clamp(0.0, 1.0).toDouble();
    Widget paintWithValue(double v) => SizedBox(
          height: totalHeight,
          width: double.infinity,
          child: AnimatedBuilder(
            animation: _phaseController,
            builder: (context, _) => CustomPaint(
              painter: _WavyLinearPainter(
                value: v,
                phase: -_phaseController.value * math.pi * 2.0,
                strokeWidth: strokeWidth,
                amplitude: v > 0.005 && v < 0.995 ? amplitude : 0.0,
                wavelength: 28.0,
                gap: 4.5,
                activeColor: activeColor,
                trackColor: trackColor,
              ),
            ),
          ),
        );

    if (!widget.animate) return paintWithValue(clamped);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: clamped, end: clamped),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
      builder: (context, animated, _) => paintWithValue(animated),
    );
  }
}

/// 在给定水平区间内绘制两端余弦淡入淡出的圆帽正弦波。
void _drawWavySegment(
  Canvas canvas, {
  required double x0,
  required double x1,
  required double cy,
  required double strokeWidth,
  required double amplitude,
  required double wavelength,
  required double phase,
  required Color color,
}) {
  final span = x1 - x0;
  if (span <= 0.5) return;
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = strokeWidth
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  if (amplitude <= 0.05) {
    canvas.drawLine(Offset(x0, cy), Offset(x1, cy), paint);
    return;
  }

  final steps = math.max(16, (span * 1.4).round());
  final fade = math.min(4.0, span * 0.15);
  final path = Path();
  for (var i = 0; i <= steps; i++) {
    final px = x0 + span * (i / steps);
    var env = 1.0;
    if (fade > 0.1) {
      final dLeft = px - x0;
      final dRight = x1 - px;
      if (dLeft < fade) {
        env = math.min(env, math.sin((dLeft / fade) * math.pi / 2.0));
      }
      if (dRight < fade) {
        env = math.min(env, math.sin((dRight / fade) * math.pi / 2.0));
      }
    }
    final py = cy +
        math.sin((px - x0) / wavelength * 2.0 * math.pi + phase) *
            amplitude *
            env;
    if (i == 0) {
      path.moveTo(px, py);
    } else {
      path.lineTo(px, py);
    }
  }
  canvas.drawPath(path, paint);
}

class _WavyLinearPainter extends CustomPainter {
  final double? value;
  final double rangeStart;
  final double rangeEnd;
  final double phase;
  final double strokeWidth;
  final double amplitude;
  final double wavelength;
  final double gap;
  final Color activeColor;
  final Color trackColor;

  const _WavyLinearPainter({
    required this.value,
    this.rangeStart = 0.0,
    this.rangeEnd = 0.0,
    required this.phase,
    required this.strokeWidth,
    required this.amplitude,
    required this.wavelength,
    required this.gap,
    required this.activeColor,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    if (width <= strokeWidth) return;
    final cy = size.height / 2.0;
    final halfStroke = strokeWidth / 2.0;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final activeDotPaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    void drawTrack(double left, double right) {
      if (right - left < strokeWidth) return;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(left, cy - halfStroke, right, cy + halfStroke),
          Radius.circular(halfStroke),
        ),
        trackPaint,
      );
    }

    final current = value;
    if (current == null) {
      final wx0 = width * rangeStart + halfStroke;
      final wx1 = width * rangeEnd - halfStroke;
      if (wx1 <= wx0 + strokeWidth) {
        drawTrack(0, width);
        return;
      }
      drawTrack(0, wx0 - gap - halfStroke);
      drawTrack(wx1 + gap + halfStroke, width);
      _drawWavySegment(
        canvas,
        x0: wx0,
        x1: wx1,
        cy: cy,
        strokeWidth: strokeWidth,
        amplitude: amplitude,
        wavelength: wavelength,
        phase: phase,
        color: activeColor,
      );
      return;
    }

    final clamped = current.clamp(0.0, 1.0);
    final activeEnd = (width * clamped).clamp(0.0, width - halfStroke);
    if (clamped > 0.005) {
      final startX = halfStroke;
      if (activeEnd > startX) {
        _drawWavySegment(
          canvas,
          x0: startX,
          x1: activeEnd,
          cy: cy,
          strokeWidth: strokeWidth,
          amplitude: amplitude,
          wavelength: wavelength,
          phase: phase,
          color: activeColor,
        );
      }
    }

    final trackStart =
        clamped > 0.005 ? activeEnd + gap + halfStroke : 0.0;
    drawTrack(trackStart, width);

    // 确定态未完成时在右端绘制停止圆点，符合 M3E 视觉特征。
    if (clamped < 0.985) {
      final dotRadius = math.max(2.0, strokeWidth * 0.55);
      canvas.drawCircle(Offset(width - dotRadius, cy), dotRadius, activeDotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WavyLinearPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.rangeStart != rangeStart ||
      oldDelegate.rangeEnd != rangeEnd ||
      oldDelegate.phase != phase ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.amplitude != amplitude ||
      oldDelegate.wavelength != wavelength ||
      oldDelegate.gap != gap ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}

/// 随身听播放条专用的波浪滑条轨道。
///
/// 当 [amplitude] 接近 0 时直接委托 [GappedSliderTrackShape] 绘制，
/// 保证暂停态与默认 M3E 粗轨外观完全一致。
class WavySliderTrackShape extends SliderTrackShape with BaseSliderTrackShape {
  final double amplitude;
  final double wavelength;
  final double phase;
  final double trackGap;
  final double waveStrokeWidth;

  const WavySliderTrackShape({
    required this.amplitude,
    this.wavelength = 22.0,
    this.phase = 0.0,
    this.trackGap = 4.0,
    this.waveStrokeWidth = 3.6,
  });

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    if (sliderTheme.trackHeight == null || sliderTheme.trackHeight! <= 0) {
      return;
    }
    if (amplitude <= 0.01) {
      const GappedSliderTrackShape().paint(
        context,
        offset,
        parentBox: parentBox,
        sliderTheme: sliderTheme,
        enableAnimation: enableAnimation,
        textDirection: textDirection,
        thumbCenter: thumbCenter,
        secondaryOffset: secondaryOffset,
        isDiscrete: isDiscrete,
        isEnabled: isEnabled,
        additionalActiveTrackHeight: additionalActiveTrackHeight,
      );
      return;
    }

    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final activeColor = ColorTween(
          begin: sliderTheme.disabledActiveTrackColor,
          end: sliderTheme.activeTrackColor,
        ).evaluate(enableAnimation) ??
        sliderTheme.activeTrackColor ??
        Colors.teal;
    final inactiveColor = ColorTween(
          begin: sliderTheme.disabledInactiveTrackColor,
          end: sliderTheme.inactiveTrackColor,
        ).evaluate(enableAnimation) ??
        sliderTheme.inactiveTrackColor ??
        Colors.black12;

    final canvas = context.canvas;
    final cy = trackRect.center.dy;
    final gap = trackGap + 2.0;
    final isRtl = textDirection == TextDirection.rtl;
    final ampRatio = (amplitude / 2.6).clamp(0.0, 1.0);
    final inactiveHeight =
        trackRect.height + (4.0 - trackRect.height) * ampRatio;
    final inactiveHalf = inactiveHeight / 2.0;

    final inactivePaint = Paint()
      ..color = inactiveColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    void drawInactive(double left, double right) {
      if (right - left < inactiveHeight) return;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(left, cy - inactiveHalf, right, cy + inactiveHalf),
          Radius.circular(inactiveHalf),
        ),
        inactivePaint,
      );
    }

    if (!isRtl) {
      final activeEnd = math.min(trackRect.right, thumbCenter.dx - gap);
      if (activeEnd > trackRect.left + waveStrokeWidth / 2.0) {
        _drawWavySegment(
          canvas,
          x0: trackRect.left + waveStrokeWidth / 2.0,
          x1: activeEnd,
          cy: cy,
          strokeWidth: waveStrokeWidth,
          amplitude: amplitude,
          wavelength: wavelength,
          phase: phase,
          color: activeColor,
        );
      }
      drawInactive(math.max(trackRect.left, thumbCenter.dx + gap), trackRect.right);
    } else {
      final activeStart = math.max(trackRect.left, thumbCenter.dx + gap);
      if (trackRect.right - waveStrokeWidth / 2.0 > activeStart) {
        _drawWavySegment(
          canvas,
          x0: activeStart,
          x1: trackRect.right - waveStrokeWidth / 2.0,
          cy: cy,
          strokeWidth: waveStrokeWidth,
          amplitude: amplitude,
          wavelength: wavelength,
          phase: -phase,
          color: activeColor,
        );
      }
      drawInactive(trackRect.left, math.min(trackRect.right, thumbCenter.dx - gap));
    }
  }
}

/// 随身听使用的波浪播放进度条。
///
/// 未开启波浪偏好时直接退回 [AppTheme.compactExpressiveSliderTheme] 且不启动 Ticker；
/// 开启后播放态滚动波浪、暂停态平滑拉直为默认粗轨并停止 Ticker。
class WavyExpressiveSlider extends StatefulWidget {
  final double value;
  final bool isPlaying;
  final ValueChanged<double>? onChanged;
  final ValueChanged<double>? onChangeStart;
  final ValueChanged<double>? onChangeEnd;
  final EdgeInsetsGeometry padding;
  final Color? activeColor;
  final Color? inactiveColor;
  final Color? thumbColor;

  const WavyExpressiveSlider({
    super.key,
    required this.value,
    required this.isPlaying,
    this.onChanged,
    this.onChangeStart,
    this.onChangeEnd,
    this.padding = const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
    this.activeColor,
    this.inactiveColor,
    this.thumbColor,
  });

  @override
  State<WavyExpressiveSlider> createState() => _WavyExpressiveSliderState();
}

class _WavyExpressiveSliderState extends State<WavyExpressiveSlider>
    with TickerProviderStateMixin {
  late final AnimationController _ampController;
  late final AnimationController _phaseController;
  bool _disableAnimations = false;

  @override
  void initState() {
    super.initState();
    _ampController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addStatusListener(_onAmpStatus);
    _phaseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    WavyProgressPreferences.instance.addListener(_onPrefChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _disableAnimations = MediaQuery.disableAnimationsOf(context);
    _syncAnimations();
  }

  @override
  void didUpdateWidget(covariant WavyExpressiveSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isPlaying != widget.isPlaying) {
      _syncAnimations();
    }
  }

  void _onPrefChanged() {
    if (!mounted) return;
    _syncAnimations();
    setState(() {});
  }

  void _onAmpStatus(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        (!widget.isPlaying ||
            !WavyProgressPreferences.instance.enabled ||
            _disableAnimations)) {
      _phaseController.stop();
    }
  }

  void _syncAnimations() {
    final enabled = WavyProgressPreferences.instance.enabled;
    if (!enabled || _disableAnimations) {
      _ampController.stop();
      _ampController.value = 0.0;
      _phaseController.stop();
      return;
    }
    if (widget.isPlaying) {
      _ampController.forward();
      if (!_phaseController.isAnimating) {
        _phaseController.repeat();
      }
    } else {
      _ampController.reverse();
      if (_ampController.value <= 0.001) {
        _phaseController.stop();
      }
    }
  }

  @override
  void dispose() {
    WavyProgressPreferences.instance.removeListener(_onPrefChanged);
    _ampController.removeStatusListener(_onAmpStatus);
    _ampController.dispose();
    _phaseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final baseTheme = AppTheme.compactExpressiveSliderTheme(
      context,
      activeColor: widget.activeColor,
      inactiveColor: widget.inactiveColor,
      thumbColor: widget.thumbColor,
      padding: widget.padding,
    );

    if (!WavyProgressPreferences.instance.enabled) {
      return SliderTheme(
        data: baseTheme,
        child: Slider(
          value: widget.value,
          onChanged: widget.onChanged,
          onChangeStart: widget.onChangeStart,
          onChangeEnd: widget.onChangeEnd,
        ),
      );
    }

    return AnimatedBuilder(
      animation: Listenable.merge([_ampController, _phaseController]),
      builder: (context, _) {
        final amp = 2.6 * Curves.easeOutCubic.transform(_ampController.value);
        final phase = -_phaseController.value * math.pi * 2.0;
        return SliderTheme(
          data: baseTheme.copyWith(
            trackShape: WavySliderTrackShape(
              amplitude: amp,
              wavelength: 22.0,
              phase: phase,
              trackGap: 4.0,
              waveStrokeWidth: 3.6,
            ),
          ),
          child: Slider(
            value: widget.value,
            onChanged: widget.onChanged,
            onChangeStart: widget.onChangeStart,
            onChangeEnd: widget.onChangeEnd,
          ),
        );
      },
    );
  }
}
