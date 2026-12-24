import 'dart:math';

import 'package:flutter/material.dart';

import '../../gameplay/gameplay_models.dart';

const double simaiTapJudgementFeedbackDuration = 0.32;
const double simaiJudgementFeedbackDuration = 0.42;

/// 判定反馈视觉分级，用于区分支行（CRITICAL / FAST / LATE）、绝赞与主判定配色。
enum SimaiJudgementVisualKind {
  critical,
  criticalPerfect,
  breakCritical,
  breakCriticalPerfect,
  breakMergedCriticalPerfect,
  perfect,
  great,
  good,
  miss,
  fast,
  late,
}

class SimaiJudgementLine {
  const SimaiJudgementLine({
    required this.text,
    required this.color,
    this.kind = SimaiJudgementVisualKind.perfect,
    this.isSubLine = false,
  });

  final String text;
  final Color color;
  final SimaiJudgementVisualKind kind;
  final bool isSubLine;
}

class SimaiJudgementAnimationState {
  const SimaiJudgementAnimationState({
    required this.opacity,
    required this.scale,
  });

  final double opacity;
  final double scale;

  bool get visible => opacity > 0.001;
}

class SimaiArcGlyphPlacement {
  const SimaiArcGlyphPlacement({required this.angle, required this.rotation});

  final double angle;
  final double rotation;
}

List<SimaiArcGlyphPlacement> simaiArcGlyphLayout({
  required List<double> advances,
  required double centerAngle,
  required double radius,
  required bool clockwise,
}) {
  if (advances.isEmpty || !radius.isFinite || radius <= 0) {
    return const <SimaiArcGlyphPlacement>[];
  }
  final safeAdvances = advances
      .map((advance) => advance.isFinite ? max(0.0, advance) : 0.0)
      .toList(growable: false);
  final totalAdvance = safeAdvances.fold<double>(
    0.0,
    (sum, value) => sum + value,
  );
  final direction = clockwise ? 1.0 : -1.0;
  var cursor = -totalAdvance / 2;
  return <SimaiArcGlyphPlacement>[
    for (final advance in safeAdvances)
      (() {
        final angle = centerAngle + direction * (cursor + advance / 2) / radius;
        cursor += advance;
        return SimaiArcGlyphPlacement(
          angle: angle,
          rotation: angle + (clockwise ? pi / 2 : -pi / 2),
        );
      })(),
  ];
}

SimaiJudgementAnimationState simaiJudgementAnimationAt(
  double age, {
  bool isSlide = false,
}) {
  final double duration = isSlide
      ? simaiJudgementFeedbackDuration
      : simaiTapJudgementFeedbackDuration;
  if (!age.isFinite || age < 0 || age >= duration) {
    return const SimaiJudgementAnimationState(opacity: 0, scale: 1);
  }
  if (isSlide) {
    const fadeInEnd = 0.055;
    const fadeStart = 0.290;
    if (age < fadeInEnd) {
      final progress = Curves.easeOutCubic.transform(age / fadeInEnd);
      return SimaiJudgementAnimationState(opacity: progress, scale: 1.0);
    }
    if (age <= fadeStart) {
      return const SimaiJudgementAnimationState(opacity: 1.0, scale: 1.0);
    }
    final progress = ((age - fadeStart) / (duration - fadeStart)).clamp(
      0.0,
      1.0,
    );
    return SimaiJudgementAnimationState(
      opacity: 1.0 - Curves.easeInQuad.transform(progress),
      scale: 1.0,
    );
  }
  const overshootDuration = 0.040;
  const settleDuration = 0.085;
  const fadeStart = 0.220;
  if (age < overshootDuration) {
    final progress = Curves.easeOutCubic.transform(age / overshootDuration);
    return SimaiJudgementAnimationState(
      opacity: 0.50 + 0.50 * progress,
      scale: 0.72 + 0.40 * progress,
    );
  }
  if (age < settleDuration) {
    final progress = Curves.easeOutCubic.transform(
      (age - overshootDuration) / (settleDuration - overshootDuration),
    );
    return SimaiJudgementAnimationState(
      opacity: 1.0,
      scale: 1.12 - 0.12 * progress,
    );
  }
  if (age <= fadeStart) {
    return const SimaiJudgementAnimationState(opacity: 1.0, scale: 1.0);
  }
  final progress = ((age - fadeStart) / (duration - fadeStart)).clamp(0.0, 1.0);
  final eased = Curves.easeInQuad.transform(progress);
  return SimaiJudgementAnimationState(
    opacity: 1.0 - eased,
    scale: 1.0 - 0.04 * eased,
  );
}

class SimaiJudgementPresentation {
  const SimaiJudgementPresentation({this.gradeLine, this.timingLine});

  final SimaiJudgementLine? gradeLine;
  final SimaiJudgementLine? timingLine;

  String? get text {
    final values = lines(timingFirst: true);
    return values.isEmpty ? null : values.map((line) => line.text).join(' ');
  }

  Color get color =>
      gradeLine?.color ?? timingLine?.color ?? Colors.transparent;

  SimaiJudgementVisualKind get primaryKind =>
      gradeLine?.kind ?? timingLine?.kind ?? SimaiJudgementVisualKind.perfect;

  List<SimaiJudgementLine> lines({required bool timingFirst}) {
    final grade = gradeLine;
    final timing = timingLine;
    if (grade == null && timing == null) return const <SimaiJudgementLine>[];
    if (grade == null) return <SimaiJudgementLine>[timing!];
    if (timing == null) return <SimaiJudgementLine>[grade];
    return timingFirst
        ? <SimaiJudgementLine>[timing, grade]
        : <SimaiJudgementLine>[grade, timing];
  }

  static SimaiJudgementPresentation forRecord(
    SimaiJudgementRecord record,
    SimaiJudgementDisplayMode mode, {
    bool displayBreakScore = false,
  }) {
    final allowsTiming = _allowsTiming(record, mode);
    final timingText = switch (record.timing) {
      SimaiJudgeTiming.fast => 'FAST',
      SimaiJudgeTiming.late => 'LATE',
      SimaiJudgeTiming.none => null,
    };
    final bool isBreak = record.scoringType == SimaiGameplayScoringType.breakNote;
    final breakScoreText = displayBreakScore && isBreak
        ? _breakScoreText(record)
        : null;
    final gradeText = breakScoreText ?? _gradeText(record, mode);
    final gradeColor = _gradeColor(record.grade);
    final gradeKind = breakScoreText != null
        ? (record.grade == SimaiJudgeGrade.criticalPerfect
              ? SimaiJudgementVisualKind.breakCritical
              : _gradeKind(record.grade, _gradeText(record, mode), isBreak: true))
        : (isBreak && mode.category == 1 && gradeText == 'PERFECT'
              ? SimaiJudgementVisualKind.breakMergedCriticalPerfect
              : _gradeKind(record.grade, gradeText, isBreak: isBreak));
    final timingColor = switch (record.timing) {
      SimaiJudgeTiming.fast => const Color(0xFF36C2FF),
      SimaiJudgeTiming.late => const Color(0xFFFF4F64),
      SimaiJudgeTiming.none => gradeColor,
    };
    final timingKind = switch (record.timing) {
      SimaiJudgeTiming.fast => SimaiJudgementVisualKind.fast,
      SimaiJudgeTiming.late => SimaiJudgementVisualKind.late,
      SimaiJudgeTiming.none => gradeKind,
    };
    final visibleTiming = allowsTiming ? timingText : null;
    final showsCritical = breakScoreText == null && gradeText == 'CRITICAL PERFECT';

    // Critical occupies the same visual row as FAST/LATE while PERFECT stays
    // on the grade row. Variant D still hides C-Perfect as documented.
    if (showsCritical && mode.variant != 'D') {
      return SimaiJudgementPresentation(
        gradeLine: SimaiJudgementLine(
          text: 'PERFECT',
          color: gradeColor,
          kind: isBreak
              ? SimaiJudgementVisualKind.breakCriticalPerfect
              : SimaiJudgementVisualKind.criticalPerfect,
        ),
        timingLine: SimaiJudgementLine(
          text: 'CRITICAL',
          color: isBreak ? const Color(0xFFFFF49A) : const Color(0xFFFFF176),
          kind: isBreak
              ? SimaiJudgementVisualKind.breakCritical
              : SimaiJudgementVisualKind.critical,
          isSubLine: true,
        ),
      );
    }

    return switch (mode.variant) {
      'A' => SimaiJudgementPresentation(
        gradeLine: SimaiJudgementLine(
          text: gradeText,
          color: gradeColor,
          kind: gradeKind,
        ),
      ),
      'B' || 'E' => SimaiJudgementPresentation(
        gradeLine: SimaiJudgementLine(
          text: gradeText,
          color: gradeColor,
          kind: gradeKind,
        ),
        timingLine: visibleTiming == null
            ? null
            : SimaiJudgementLine(
                text: visibleTiming,
                color: gradeColor,
                kind: gradeKind,
                isSubLine: true,
              ),
      ),
      // 机台 x-C：保留主判定原色，副行以蓝/红双色显示 FAST/LATE。
      'C' => SimaiJudgementPresentation(
        gradeLine: SimaiJudgementLine(
          text: gradeText,
          color: gradeColor,
          kind: gradeKind,
        ),
        timingLine: visibleTiming == null
            ? null
            : SimaiJudgementLine(
                text: visibleTiming,
                color: timingColor,
                kind: timingKind,
                isSubLine: true,
              ),
      ),
      // 机台 x-D：隐藏主判定字样仅显示 FAST/LATE，但 MISS 仍需保留显示。
      'D' => record.grade == SimaiJudgeGrade.miss
          ? SimaiJudgementPresentation(
              gradeLine: SimaiJudgementLine(
                text: gradeText,
                color: gradeColor,
                kind: gradeKind,
              ),
            )
          : SimaiJudgementPresentation(
              timingLine: visibleTiming == null
                  ? null
                  : SimaiJudgementLine(
                      text: visibleTiming,
                      color: timingColor,
                      kind: timingKind,
                    ),
            ),
      _ => SimaiJudgementPresentation(
        gradeLine: SimaiJudgementLine(
          text: gradeText,
          color: gradeColor,
          kind: gradeKind,
        ),
      ),
    };
  }

  static bool _allowsTiming(
    SimaiJudgementRecord record,
    SimaiJudgementDisplayMode mode,
  ) {
    if (record.timing == SimaiJudgeTiming.none) return false;
    if (record.grade == SimaiJudgeGrade.great ||
        record.grade == SimaiJudgeGrade.good) {
      return true;
    }
    if (mode.category == 3 && record.grade == SimaiJudgeGrade.perfect) {
      return true;
    }
    return mode.variant == 'E' &&
        record.scoringType == SimaiGameplayScoringType.breakNote &&
        record.grade == SimaiJudgeGrade.perfect;
  }

  static String _breakScoreText(SimaiJudgementRecord record) =>
      switch (record.grade) {
        SimaiJudgeGrade.criticalPerfect => '2600',
        SimaiJudgeGrade.perfect =>
          (record.band == SimaiJudgeBand.perfect1 ||
                  record.offsetSeconds.abs() <=
                      2 * SimaiTapJudgementRules.frameSeconds + 1e-9)
              ? '2550'
              : '2500',
        SimaiJudgeGrade.great => switch (record.band) {
          SimaiJudgeBand.great1 => '2000',
          SimaiJudgeBand.great2 => '1500',
          _ => '1250',
        },
        SimaiJudgeGrade.good => '1000',
        SimaiJudgeGrade.miss => '0',
      };

  static String _gradeText(
    SimaiJudgementRecord record,
    SimaiJudgementDisplayMode mode,
  ) {
    return switch (record.grade) {
      SimaiJudgeGrade.criticalPerfect =>
        mode.category == 1 ? 'PERFECT' : 'CRITICAL PERFECT',
      SimaiJudgeGrade.perfect => 'PERFECT',
      SimaiJudgeGrade.great => 'GREAT',
      SimaiJudgeGrade.good => 'GOOD',
      SimaiJudgeGrade.miss => 'MISS',
    };
  }

  static SimaiJudgementVisualKind _gradeKind(
    SimaiJudgeGrade grade,
    String gradeText, {
    bool isBreak = false,
  }) => switch (grade) {
    SimaiJudgeGrade.criticalPerfect =>
      gradeText == 'CRITICAL PERFECT'
          ? (isBreak
                ? SimaiJudgementVisualKind.breakCriticalPerfect
                : SimaiJudgementVisualKind.criticalPerfect)
          : (isBreak
                ? SimaiJudgementVisualKind.breakMergedCriticalPerfect
                : SimaiJudgementVisualKind.perfect),
    SimaiJudgeGrade.perfect => SimaiJudgementVisualKind.perfect,
    SimaiJudgeGrade.great => SimaiJudgementVisualKind.great,
    SimaiJudgeGrade.good => SimaiJudgementVisualKind.good,
    SimaiJudgeGrade.miss => SimaiJudgementVisualKind.miss,
  };

  static Color _gradeColor(SimaiJudgeGrade grade) => switch (grade) {
    SimaiJudgeGrade.criticalPerfect => const Color(0xFFFFE04A),
    SimaiJudgeGrade.perfect => const Color(0xFFFFC418),
    SimaiJudgeGrade.great => const Color(0xFFFF52A2),
    SimaiJudgeGrade.good => const Color(0xFF42DC5A),
    SimaiJudgeGrade.miss => const Color(0xFFAAB4C4),
  };
}

/// 官机判定表示贴图解析结果（支持单点主图、Fast/Late 副徽章与 Slide 横幅回退）。
class SimaiJudgementSpriteSpec {
  const SimaiJudgementSpriteSpec({
    this.primaryAsset,
    this.subBadgeAsset,
    this.isSlideRibbon = false,
    this.isBreakEmphasis = false,
    this.flashAsset,
  });

  static const SimaiJudgementSpriteSpec empty = SimaiJudgementSpriteSpec();

  /// 主判定贴图相对路径（位于 `assets/judgements/` 下，如 `tap/UI_GAM_Perfect.webp`）。
  final String? primaryAsset;

  /// `x-B` / `x-E` 分行显示的 Fast/Late 副徽章相对路径。
  final String? subBadgeAsset;

  /// 为 `true` 时表示 Slide 专用横幅贴图；为 `false` 时使用单点贴图（如 `x-D` 的 Fast/Late）。
  final bool isSlideRibbon;

  /// Break 高亮权重，用于轻微放大 Break / Critical 贴图。
  final bool isBreakEmphasis;

  /// 绝赞判定交替显示黄字黑边和亮字红边，合并模式使用单行 PERFECT。
  final String? flashAsset;

  bool get isEmpty => primaryAsset == null && subBadgeAsset == null;

  static String? _timingBadgeAsset(
    SimaiJudgementRecord record,
    SimaiJudgementDisplayMode mode,
  ) {
    if (!SimaiJudgementPresentation._allowsTiming(record, mode)) return null;
    return switch (record.timing) {
      SimaiJudgeTiming.fast => 'tap/UI_GAM_Fast.webp',
      SimaiJudgeTiming.late => 'tap/UI_GAM_Late.webp',
      SimaiJudgeTiming.none => null,
    };
  }

  static SimaiJudgementSpriteSpec _resolveNonSlideTimed({
    required String baseWord,
    required String normalAsset,
    required String? timingBadge,
    required SimaiJudgeTiming timing,
    required String variant,
    bool isBreakEmphasis = false,
  }) {
    if (variant == 'D') {
      return timingBadge == null
          ? empty
          : SimaiJudgementSpriteSpec(primaryAsset: timingBadge);
    }
    if (variant == 'C' && timingBadge != null) {
      final prefix = timing == SimaiJudgeTiming.fast ? 'Fast' : 'Late';
      return SimaiJudgementSpriteSpec(
        primaryAsset: 'tap/UI_GAM_$prefix$baseWord.webp',
        isBreakEmphasis: isBreakEmphasis,
      );
    }
    if ((variant == 'B' || variant == 'E') && timingBadge != null) {
      return SimaiJudgementSpriteSpec(
        primaryAsset: normalAsset,
        subBadgeAsset: timingBadge,
        isBreakEmphasis: isBreakEmphasis,
      );
    }
    return SimaiJudgementSpriteSpec(
      primaryAsset: normalAsset,
      isBreakEmphasis: isBreakEmphasis,
    );
  }

  static SimaiJudgementSpriteSpec forNonSlide(
    SimaiJudgementRecord record,
    SimaiJudgementDisplayMode mode,
  ) {
    final isBreak = record.scoringType == SimaiGameplayScoringType.breakNote;
    final timingBadge = _timingBadgeAsset(record, mode);
    if (isBreak &&
        mode.category == 1 &&
        mode.variant != 'D' &&
        (record.grade == SimaiJudgeGrade.criticalPerfect ||
            record.grade == SimaiJudgeGrade.perfect)) {
      return SimaiJudgementSpriteSpec(
        primaryAsset: 'tap/UI_GAM_Perfect.webp',
        flashAsset: 'tap/UI_GAM_Perfect_Break.webp',
        subBadgeAsset: timingBadge,
        isBreakEmphasis: true,
      );
    }
    switch (record.grade) {
      case SimaiJudgeGrade.criticalPerfect:
        if (mode.variant == 'D') return empty;
        if (mode.category == 1) {
          return const SimaiJudgementSpriteSpec(
            primaryAsset: 'tap/UI_GAM_Perfect.webp',
          );
        }
        return SimaiJudgementSpriteSpec(
          primaryAsset: 'tap/UI_GAM_Critical.webp',
          flashAsset: isBreak ? 'tap/UI_GAM_Critical_Break.webp' : null,
          isBreakEmphasis: isBreak,
        );
      case SimaiJudgeGrade.perfect:
        // 粒度 1 的绝赞 P 已在上方提前返回；走到这里的粒度 2/3 绝赞 P 与普通 NOTE P 共用贴图、无闪烁红边与额外放大。
        return _resolveNonSlideTimed(
          baseWord: 'Perfect',
          normalAsset: 'tap/UI_GAM_Perfect.webp',
          timingBadge: timingBadge,
          timing: record.timing,
          variant: mode.variant,
        );
      case SimaiJudgeGrade.great:
        return _resolveNonSlideTimed(
          baseWord: 'Great',
          normalAsset: 'tap/UI_GAM_Great.webp',
          timingBadge: timingBadge,
          timing: record.timing,
          variant: mode.variant,
        );
      case SimaiJudgeGrade.good:
        return _resolveNonSlideTimed(
          baseWord: 'Good',
          normalAsset: 'tap/UI_GAM_Good.webp',
          timingBadge: timingBadge,
          timing: record.timing,
          variant: mode.variant,
        );
      case SimaiJudgeGrade.miss:
        return const SimaiJudgementSpriteSpec(
          primaryAsset: 'tap/UI_GAM_Miss.webp',
        );
    }
  }

  static SimaiJudgementSpriteSpec forSlide(
    SimaiJudgementRecord record,
    SimaiJudgementDisplayMode mode, {
    required String shapePrefix,
  }) {
    final isBreak = record.scoringType == SimaiGameplayScoringType.breakNote;
    final timingBadge = _timingBadgeAsset(record, mode);
    switch (record.grade) {
      case SimaiJudgeGrade.criticalPerfect:
        if (mode.variant == 'D') return empty;
        final suffix = (isBreak || mode.category >= 2) ? 'Critical' : 'Perfect';
        return SimaiJudgementSpriteSpec(
          primaryAsset: 'slide/$shapePrefix$suffix.webp',
          isSlideRibbon: true,
          isBreakEmphasis: isBreak,
        );
      case SimaiJudgeGrade.perfect:
        if (mode.variant == 'D') {
          return timingBadge == null
              ? empty
              : SimaiJudgementSpriteSpec(primaryAsset: timingBadge);
        }
        if (mode.variant == 'C' && timingBadge != null) {
          final prefix = record.timing == SimaiJudgeTiming.fast
              ? 'Fast'
              : 'Late';
          return SimaiJudgementSpriteSpec(
            primaryAsset: 'slide/$shapePrefix${prefix}Perfect_02.webp',
            isSlideRibbon: true,
            isBreakEmphasis: isBreak && mode.category == 1,
          );
        }
        final baseRibbon = 'slide/${shapePrefix}Perfect.webp';
        if ((mode.variant == 'B' || mode.variant == 'E') &&
            timingBadge != null) {
          return SimaiJudgementSpriteSpec(
            primaryAsset: baseRibbon,
            subBadgeAsset: timingBadge,
            isSlideRibbon: true,
            isBreakEmphasis: isBreak && mode.category == 1,
          );
        }
        return SimaiJudgementSpriteSpec(
          primaryAsset: baseRibbon,
          isSlideRibbon: true,
          isBreakEmphasis: isBreak && mode.category == 1,
        );
      case SimaiJudgeGrade.great:
      case SimaiJudgeGrade.good:
        if (mode.variant == 'D') {
          return timingBadge == null
              ? empty
              : SimaiJudgementSpriteSpec(primaryAsset: timingBadge);
        }
        final word = record.grade == SimaiJudgeGrade.great ? 'Great' : 'Good';
        if (mode.variant == 'C' && timingBadge != null) {
          final prefix = record.timing == SimaiJudgeTiming.fast
              ? 'Fast'
              : 'Late';
          return SimaiJudgementSpriteSpec(
            primaryAsset: 'slide/$shapePrefix$prefix${word}_02.webp',
            isSlideRibbon: true,
          );
        }
        final prefix = record.timing == SimaiJudgeTiming.late ? 'Late' : 'Fast';
        return SimaiJudgementSpriteSpec(
          primaryAsset: 'slide/$shapePrefix$prefix${word}_01.webp',
          isSlideRibbon: true,
        );
      case SimaiJudgeGrade.miss:
        final suffix = record.timing == SimaiJudgeTiming.fast ? 'Fast' : 'Late';
        return SimaiJudgementSpriteSpec(
          primaryAsset: 'slide/$shapePrefix$suffix.webp',
          isSlideRibbon: true,
        );
    }
  }

  /// 收集当前判定表示模式下实际会用到的单点/Fast/Late 贴图路径。
  static Set<String> requiredTapAssetsFor(SimaiJudgementDisplayMode mode) =>
      requiredAssetsFor(mode);

  /// 收集当前模式与谱面滑条形状下实际会用到的全部判定表示贴图路径。
  static Set<String> requiredAssetsFor(
    SimaiJudgementDisplayMode mode, {
    bool hasStraightSlide = false,
    bool hasCircleSlide = false,
    bool hasFanSlide = false,
  }) {
    final assets = <String>{};
    final slidePrefixes = <String>[
      if (hasStraightSlide) ...const <String>[
        'UI_GAM_Slide_L_',
        'UI_GAM_Slide_R_',
      ],
      if (hasCircleSlide) ...const <String>[
        'UI_GAM_SlideCircle_L_',
        'UI_GAM_SlideCircle_R_',
      ],
      if (hasFanSlide) ...const <String>[
        'UI_GAM_SlideFan_U_',
        'UI_GAM_SlideFan_D_',
      ],
    ];
    for (final grade in SimaiJudgeGrade.values) {
      for (final timing in const [
        SimaiJudgeTiming.none,
        SimaiJudgeTiming.fast,
        SimaiJudgeTiming.late,
      ]) {
        for (final scoring in const [
          SimaiGameplayScoringType.tap,
          SimaiGameplayScoringType.breakNote,
        ]) {
          final sample = SimaiJudgementRecord(
            collectionIndex: 0,
            noteIndex: 0,
            slidePathIndex: null,
            targetTime: 0,
            judgedTime: 0,
            offsetSeconds: 0,
            grade: grade,
            band: null,
            timing: timing,
            scoringType: scoring,
            isAuto: false,
          );
          final tapSpec = forNonSlide(sample, mode);
          if (tapSpec.primaryAsset != null) assets.add(tapSpec.primaryAsset!);
          if (tapSpec.flashAsset != null) assets.add(tapSpec.flashAsset!);
          if (tapSpec.subBadgeAsset != null) {
            assets.add(tapSpec.subBadgeAsset!);
          }
          final fallbackSlideSpec = forSlide(
            sample,
            mode,
            shapePrefix: 'UI_GAM_Slide_R_',
          );
          if (!fallbackSlideSpec.isSlideRibbon &&
              fallbackSlideSpec.primaryAsset != null) {
            assets.add(fallbackSlideSpec.primaryAsset!);
          }
          for (final prefix in slidePrefixes) {
            final slideSpec = forSlide(sample, mode, shapePrefix: prefix);
            if (slideSpec.primaryAsset != null) {
              assets.add(slideSpec.primaryAsset!);
            }
            if (slideSpec.subBadgeAsset != null) {
              assets.add(slideSpec.subBadgeAsset!);
            }
          }
        }
      }
    }
    return assets;
  }
}
