import 'dart:math';
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../audio/judgement_sound_bank.dart'
    show SimaiCustomJudgementSounds, SimaiJudgementSoundVolumes;
import '../structures/location.dart';
import '../structures/note_group.dart';
import '../ui/custom_note_skin.dart';
import '../ui/hit_effect_style.dart';
import '../ui/note_motion.dart';
import '../ui/note_style.dart';
import '../ui/simai_game.dart'
    show simaiDefaultHitSoundVolume, simaiMaxHitSoundVolume;
import '../ui/simai_mirror.dart';
import '../ui/slide_path_style.dart';
import '../ui/simai_player.dart' show SimaiBackgroundMode;

enum SimaiJudgeGrade { criticalPerfect, perfect, great, good, miss }

enum SimaiJudgeBand {
  criticalPerfect,
  perfect1,
  perfect2,
  great1,
  great2,
  great3,
  good,
  miss,
}

enum SimaiJudgeTiming { fast, none, late }

enum SimaiGameplayScoringType { tap, touch, hold, slide, breakNote }

enum SimaiGameplayInputSource { outerButton, innerA }

sealed class SimaiGameplayInputTarget {
  const SimaiGameplayInputTarget();
}

@immutable
final class SimaiGameplayOuterButtonTarget extends SimaiGameplayInputTarget {
  const SimaiGameplayOuterButtonTarget(this.lane)
    : assert(lane >= 0 && lane < 8);

  final int lane;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SimaiGameplayOuterButtonTarget && lane == other.lane;

  @override
  int get hashCode => Object.hash(SimaiGameplayOuterButtonTarget, lane);
}

@immutable
final class SimaiGameplaySensorTarget extends SimaiGameplayInputTarget {
  SimaiGameplaySensorTarget(Location location)
    : assert(location.group != NoteGroup.tap),
      location = Location(location.index, location.group);

  final Location location;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SimaiGameplaySensorTarget && location == other.location;

  @override
  int get hashCode => Object.hash(SimaiGameplaySensorTarget, location);
}

@immutable
class SimaiGameplayLaneInput {
  const SimaiGameplayLaneInput({required this.lane, required this.source});

  final int lane;
  final SimaiGameplayInputSource source;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SimaiGameplayLaneInput &&
          lane == other.lane &&
          source == other.source;

  @override
  int get hashCode => Object.hash(lane, source);
}

enum SimaiGameplayClearType {
  failed,
  clear,
  fullCombo,
  fullComboPlus,
  allPerfect,
  allPerfectPlus,
}

enum SimaiJudgementDisplayMode {
  oneA(1, 'A'),
  oneB(1, 'B'),
  oneC(1, 'C'),
  oneD(1, 'D'),
  oneE(1, 'E'),
  twoA(2, 'A'),
  twoB(2, 'B'),
  twoC(2, 'C'),
  twoD(2, 'D'),
  twoE(2, 'E'),
  threeA(3, 'A'),
  threeB(3, 'B'),
  threeC(3, 'C'),
  threeD(3, 'D');

  const SimaiJudgementDisplayMode(this.category, this.variant);

  final int category;
  final String variant;

  String get label => '$category-$variant';

  String get description {
    final precision = category == 1
        ? '所有 Perfect 合并显示'
        : '区分 Critical Perfect 与 Perfect';
    final timingScope = category == 3
        ? 'Perfect、Great、Good 可显示 Fast/Late'
        : 'Great、Good 可显示 Fast/Late';
    final variantRule = switch (variant) {
      'A' => '隐藏 Fast/Late',
      'B' => '原色判定并分行显示 Fast/Late',
      'C' => '判定文字按 Fast(蓝) / Late(红) 变色',
      'D' => '隐藏常规判定，仅显示 Fast/Late 与 Miss',
      'E' => '同 B，绝赞 Perfect 也显示 Fast/Late',
      _ => '',
    };
    return '$precision；$timingScope；$variantRule';
  }
}

/// 谱面游玩时的盘面中央显示模式（与预览态 11 种模式一一对应）。
enum SimaiGameplayCenterDisplayMode {
  achievementAdd('0%+'),
  achievement100Plus('100%+'),
  achievement101Subtract('101%-'),
  dxScoreAdd('DX分数+'),
  dxScoreSubtract('DX分数-'),
  dxStars('星数+x'),
  combo('连击数'),
  overS('超过S级'),
  overSS('超过SS级'),
  overSSS('超过SSS级'),
  none('什么都不显示');

  const SimaiGameplayCenterDisplayMode(this.label);

  /// 界面选择器展示的中文名称。
  final String label;

  /// 解析枚举名称并兼容历史旧键（`achievement` 与 `achievement100Subtract`）。
  static SimaiGameplayCenterDisplayMode fromNameOrLegacy(
    Object? raw, {
    SimaiGameplayCenterDisplayMode fallback =
        SimaiGameplayCenterDisplayMode.achievementAdd,
  }) {
    if (raw is SimaiGameplayCenterDisplayMode) return raw;
    if (raw is String) {
      if (raw == 'achievement') {
        return SimaiGameplayCenterDisplayMode.achievementAdd;
      }
      if (raw == 'achievement100Subtract') {
        return SimaiGameplayCenterDisplayMode.achievement100Plus;
      }
      for (final value in values) {
        if (value.name == raw) return value;
      }
    } else if (raw is int && raw >= 0 && raw < values.length) {
      return values[raw];
    }
    return fallback;
  }
}

/// 游玩方向（横屏侧翼布局 / 竖屏双屏布局）。
enum SimaiGameplayOrientation {
  landscape('横屏'),
  portrait('竖屏');

  const SimaiGameplayOrientation(this.label);
  final String label;
}

/// 实时误差游标条显示位置。
enum SimaiHitErrorBarPosition {
  hidden('隐藏'),
  bottom('底部'),
  topRight('右上角');

  const SimaiHitErrorBarPosition(this.label);
  final String label;
}

/// 轨道跳过条件（含固定失误容错计数）。
enum SimaiFailureAction { skip, retry, practice }

enum SimaiTrackSkipMode {
  off('关'),
  s('S'),
  ss('SS'),
  sss('SSS'),
  sssPlus('SSS+'),
  fc('FC'),
  best('BEST'),
  ap('AP'),
  life('LIFE');

  const SimaiTrackSkipMode(this.label);
  final String label;
}

/// 游玩暂停键防误触方式。
enum SimaiPauseTriggerMode {
  singleTap('单击'),
  doubleTap('双击'),
  longPress('长按 0.5s');

  const SimaiPauseTriggerMode(this.label);
  final String label;
}

/// TAP / HOLD / SLIDE 外环判定文字位置。
enum SimaiTapJudgementPosition {
  hidden('隐藏'),
  inner('内侧'),
  judgeLine('判定线'),
  outer('外侧');

  const SimaiTapJudgementPosition(this.label);
  final String label;
}

/// TOUCH 判定文字位置。
enum SimaiTouchJudgementPosition {
  hidden('隐藏'),
  inner('偏内'),
  standard('标准'),
  outer('偏外');

  const SimaiTouchJudgementPosition(this.label);
  final String label;
}

/// 训练向随机谱面模式。
enum SimaiGameplayRandomMode {
  off('关'),
  random('随机'),
  sRandom('S-随机');

  const SimaiGameplayRandomMode(this.label);
  final String label;
}

/// 判定严格度档位（默认 / MAJI / GACHI / GORI）。
enum SimaiJudgeStyle {
  normal('默认'),
  maji('MAJI'),
  gachi('GACHI'),
  gori('GORI');

  const SimaiJudgeStyle(this.label);
  final String label;
}

/// 触摸反馈分区可视化分级。
enum SimaiTouchFeedbackLevel {
  all('全部'),
  outerOnly('仅外圈'),
  innerOnly('仅内屏'),
  off('关闭');

  const SimaiTouchFeedbackLevel(this.label);
  final String label;
}

/// A/B/C/D/E 五个传感区的独立接触半径补偿（以盘面半径比例计，`-0.10 ~ +0.20`）。
@immutable
class SimaiTouchZoneRadiusOffsets {
  const SimaiTouchZoneRadiusOffsets({
    this.a = 0.0,
    this.b = 0.0,
    this.c = 0.0,
    this.d = 0.0,
    this.e = 0.0,
  });

  static const SimaiTouchZoneRadiusOffsets zero = SimaiTouchZoneRadiusOffsets();
  static const double minOffset = -0.10;
  static const double maxOffset = 0.20;
  static const int divisions = 30;

  final double a;
  final double b;
  final double c;
  final double d;
  final double e;

  bool get isZero =>
      a == 0.0 && b == 0.0 && c == 0.0 && d == 0.0 && e == 0.0;

  double get maxPositive => max(0.0, [a, b, c, d, e].reduce(max));

  double bonusForGroup(NoteGroup group) => switch (group) {
    NoteGroup.aSensor => a,
    NoteGroup.bSensor => b,
    NoteGroup.cSensor => c,
    NoteGroup.dSensor => d,
    NoteGroup.eSensor => e,
    NoteGroup.tap => 0.0,
  };

  SimaiTouchZoneRadiusOffsets normalized() {
    double norm(double v) {
      final safe = v.isFinite ? v : 0.0;
      final clamped = safe.clamp(minOffset, maxOffset).toDouble();
      final q = (clamped * 100.0).round() / 100.0;
      return q.abs() < 1e-6 ? 0.0 : q;
    }

    return SimaiTouchZoneRadiusOffsets(
      a: norm(a),
      b: norm(b),
      c: norm(c),
      d: norm(d),
      e: norm(e),
    );
  }

  SimaiTouchZoneRadiusOffsets copyWith({
    double? a,
    double? b,
    double? c,
    double? d,
    double? e,
  }) => SimaiTouchZoneRadiusOffsets(
    a: a ?? this.a,
    b: b ?? this.b,
    c: c ?? this.c,
    d: d ?? this.d,
    e: e ?? this.e,
  );

  Map<String, dynamic> toJson() {
    final safe = normalized();
    return <String, dynamic>{
      'a': safe.a,
      'b': safe.b,
      'c': safe.c,
      'd': safe.d,
      'e': safe.e,
    };
  }

  factory SimaiTouchZoneRadiusOffsets.fromJson(Object? raw) {
    if (raw is! Map) return zero;
    double read(Object? v) => v is num && v.isFinite ? v.toDouble() : 0.0;
    return SimaiTouchZoneRadiusOffsets(
      a: read(raw['a']),
      b: read(raw['b']),
      c: read(raw['c']),
      d: read(raw['d']),
      e: read(raw['e']),
    ).normalized();
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SimaiTouchZoneRadiusOffsets &&
          a == other.a &&
          b == other.b &&
          c == other.c &&
          d == other.d &&
          e == other.e;

  @override
  int get hashCode => Object.hash(a, b, c, d, e);
}

@immutable
class SimaiGameplaySettings {
  const SimaiGameplaySettings({
    this.noteSpeed = 8.0,
    this.touchSpeed = 8.0,
    this.slideDisplayTiming = 0.0,
    this.playbackRate = 1.0,
    this.musicOffsetMs = 0,
    this.judgementOffsetMs = 0,
    this.hitSoundOffsetMs = 0,
    this.musicVolume = 0.5,
    this.hitSoundVolume = simaiDefaultHitSoundVolume,
    this.answerSoundEnabled = true,
    this.hitSoundEnabled = false,
    this.judgementSoundEnabled = true,
    this.judgementSoundVolumes = SimaiJudgementSoundVolumes.defaults,
    this.customJudgementSounds = SimaiCustomJudgementSounds.empty,
    this.customHitSoundPath,
    this.contactRadiusScale = 1.0,
    this.chartScale = 0.86,
    this.noteSizeScale = 1.0,
    this.tapScale = 1.0,
    this.holdScale = 1.0,
    this.touchScale = 1.0,
    this.slideScale = 1.0,
    this.noteAppearRate = NoteMotion.defaultNoteAppearRate,
    this.stageVerticalOffsetRatio = 0.0,
    this.slideTrackOpacity = 1.0,
    this.backgroundOpacity = 0.35,
    this.mirrorMode = SimaiMirrorMode.none,
    this.rotationSteps = 0,
    this.slidePathStyle = SimaiSlidePathStyle.classic,
    this.backgroundMode = SimaiBackgroundMode.judgeLine,
    this.judgementDisplayMode = SimaiJudgementDisplayMode.twoB,
    this.displayBreakScore = false,
    this.centerDisplayMode = SimaiGameplayCenterDisplayMode.achievementAdd,
    this.topRightDisplayMode = SimaiGameplayCenterDisplayMode.none,
    this.noteStyle = SimaiNoteStyle.simple,
    this.holdStyle = SimaiNoteStyle.simple,
    this.slideStyle = SimaiNoteStyle.simple,
    this.customNoteSkin = SimaiCustomNoteSkin.empty,
    this.rotateSlideStar = true,
    this.pinkSlideStar = false,
    this.standardBreakSlide = false,
    this.hideSlideTrack = false,
    this.highlightExNotes = true,
    this.showApproachLine = true,
    this.showHitEffects = true,
    this.hitEffectStyle = SimaiHitEffectStyle.ring,
    this.touchFeedbackLevel = SimaiTouchFeedbackLevel.all,
    this.touchZoneRadiusOffsets = SimaiTouchZoneRadiusOffsets.zero,
    this.showTouchIndicators = true,
    this.orientation = SimaiGameplayOrientation.landscape,
    this.hitErrorBarPosition = SimaiHitErrorBarPosition.bottom,
    this.trackSkipMode = SimaiTrackSkipMode.off,
    this.trackSkipLife = 10,
    this.failureAction = SimaiFailureAction.skip,
    this.countdownSeconds = 3,
    this.pauseTriggerMode = SimaiPauseTriggerMode.doubleTap,
    this.tapJudgementPosition = SimaiTapJudgementPosition.inner,
    this.touchJudgementPosition = SimaiTouchJudgementPosition.standard,
    this.showHudProgressBar = true,
    this.showHudSongInfo = true,
    this.showHudStats = true,
    this.modAllEx = false,
    this.modAllBreak = false,
    this.randomMode = SimaiGameplayRandomMode.off,
    this.judgeStyle = SimaiJudgeStyle.normal,
    this.subdivideSlideJudgeGrade = false,
  });

  final double noteSpeed;
  final double touchSpeed;
  final double slideDisplayTiming;
  final double playbackRate;
  final int musicOffsetMs;
  final int judgementOffsetMs;
  final int hitSoundOffsetMs;
  final double musicVolume;
  final double hitSoundVolume;

  /// 是否开启预调度正解音（与 BGM 同流混音，零相对延迟）。
  final bool answerSoundEnabled;

  /// 是否开启反应式打击音（命中时即时发声，移动端受音频输出缓冲延迟影响）。
  final bool hitSoundEnabled;

  /// 是否开启街机式判定时音效（按音符类型与绝赞/档位即时播放不同反馈音）。
  final bool judgementSoundEnabled;

  /// 各判定音效的独立音量倍率映射（0.0 ~ simaiMaxHitSoundVolume，默认全部 100%）。
  final SimaiJudgementSoundVolumes judgementSoundVolumes;

  /// 各判定音色的自定义文件路径映射（未配置项沿用内置机台音效）。
  final SimaiCustomJudgementSounds customJudgementSounds;

  /// 自定义正解音 / 打击音路径（为空时沿用内置音色）。
  final String? customHitSoundPath;

  /// 触摸接触圆半径缩放倍率（0.8 ~ 1.6）。
  final double contactRadiusScale;

  /// 游玩盘面半径占比（0.75 ~ 0.95）。
  final double chartScale;

  /// 音符视觉大小倍率（0.80 ~ 1.20，仅作用于显示，不改变触控判定尺寸）。
  final double noteSizeScale;
  final double tapScale;
  final double holdScale;
  final double touchScale;
  final double slideScale;

  /// 音符淡入到开始外飞的进度比例（0.10 ~ 0.90，默认 0.50）。
  final double noteAppearRate;

  /// 盘面垂直偏移比例（-0.10 ~ +0.10）。
  final double stageVerticalOffsetRatio;

  /// SLIDE 滑条轨道透明度（0.30 ~ 1.00）。
  final double slideTrackOpacity;

  /// 曲绘/背景可见不透明度（0.0 ~ 1.0）。
  final double backgroundOpacity;

  final SimaiMirrorMode mirrorMode;
  final int rotationSteps;
  final SimaiSlidePathStyle slidePathStyle;
  final SimaiBackgroundMode backgroundMode;
  final SimaiJudgementDisplayMode judgementDisplayMode;
  final bool displayBreakScore;
  final SimaiGameplayCenterDisplayMode centerDisplayMode;
  final SimaiGameplayCenterDisplayMode topRightDisplayMode;
  final SimaiNoteStyle noteStyle;
  final SimaiNoteStyle holdStyle;
  final SimaiNoteStyle slideStyle;
  final SimaiCustomNoteSkin customNoteSkin;
  final bool rotateSlideStar;
  final bool pinkSlideStar;
  final bool standardBreakSlide;
  final bool hideSlideTrack;
  final bool highlightExNotes;
  final bool showApproachLine;
  final bool showHitEffects;
  final SimaiHitEffectStyle hitEffectStyle;
  final SimaiTouchFeedbackLevel touchFeedbackLevel;
  final SimaiTouchZoneRadiusOffsets touchZoneRadiusOffsets;
  bool get showInputPartitions =>
      touchFeedbackLevel != SimaiTouchFeedbackLevel.off;
  final bool showTouchIndicators;
  final SimaiGameplayOrientation orientation;
  final SimaiHitErrorBarPosition hitErrorBarPosition;
  final SimaiTrackSkipMode trackSkipMode;
  final int trackSkipLife;
  final SimaiFailureAction failureAction;
  final int countdownSeconds;
  final SimaiPauseTriggerMode pauseTriggerMode;
  final SimaiTapJudgementPosition tapJudgementPosition;
  final SimaiTouchJudgementPosition touchJudgementPosition;
  final bool showHudProgressBar;
  final bool showHudSongInfo;
  final bool showHudStats;
  final bool modAllEx;
  final bool modAllBreak;
  final SimaiGameplayRandomMode randomMode;
  final SimaiJudgeStyle judgeStyle;
  final bool subdivideSlideJudgeGrade;

  int get activeModCount =>
      (modAllEx ? 1 : 0) +
      (modAllBreak ? 1 : 0) +
      (randomMode != SimaiGameplayRandomMode.off ? 1 : 0) +
      (judgeStyle != SimaiJudgeStyle.normal ? 1 : 0) +
      (subdivideSlideJudgeGrade ? 1 : 0);

  /// 统一与预览页一致的 TAP/HOLD 音符流速公式。
  double get approachTime => NoteMotion.approachTimeForSpeed(noteSpeed);

  /// 统一与预览页一致的 TOUCH 独立流速出现时长。
  double get touchApproachTime =>
      NoteMotion.touchApproachTimeForSpeed(touchSpeed);

  SimaiGameplaySettings normalized() {
    final speed = NoteMotion.normalizeSpeed(noteSpeed);
    final normalizedTouchSpeed = NoteMotion.normalizeSpeed(
      touchSpeed,
      fallback: speed,
    );
    final safeSlideTiming =
        NoteMotion.normalizeSlideDisplayTiming(slideDisplayTiming);
    final safePlaybackRate = ((playbackRate.isFinite ? playbackRate : 1.0)
                .clamp(0.5, 1.5) *
            20)
        .round() /
        20.0;
    final trimmedHitPath =
        customHitSoundPath != null && customHitSoundPath!.trim().isNotEmpty
            ? customHitSoundPath!.trim()
            : null;
    final normalizedCountdown = switch (countdownSeconds) {
      <= 1 => 1,
      >= 5 => 5,
      _ => 3,
    };
    return copyWith(
      noteSpeed: speed,
      touchSpeed: normalizedTouchSpeed,
      slideDisplayTiming: safeSlideTiming,
      playbackRate: safePlaybackRate,
      musicOffsetMs: musicOffsetMs.clamp(-2000, 2000),
      judgementOffsetMs: judgementOffsetMs.clamp(-500, 500),
      hitSoundOffsetMs: hitSoundOffsetMs.clamp(-200, 200),
      musicVolume: (musicVolume.isFinite ? musicVolume : 0.5)
          .clamp(0.0, 1.0)
          .toDouble(),
      hitSoundVolume: (hitSoundVolume.isFinite ? hitSoundVolume : simaiDefaultHitSoundVolume)
          .clamp(0.0, simaiMaxHitSoundVolume)
          .toDouble(),
      customHitSoundPath: trimmedHitPath,
      clearCustomHitSoundPath: trimmedHitPath == null,
      contactRadiusScale:
          (contactRadiusScale.isFinite ? contactRadiusScale : 1.0)
              .clamp(0.8, 1.6)
              .toDouble(),
      chartScale: (chartScale.isFinite ? chartScale : 0.86)
          .clamp(0.75, 0.95)
          .toDouble(),
      noteSizeScale: (noteSizeScale.isFinite ? noteSizeScale : 1.0)
          .clamp(0.8, 1.2)
          .toDouble(),
      tapScale: NoteMotion.normalizeTypeScale(tapScale),
      holdScale: NoteMotion.normalizeTypeScale(holdScale),
      touchScale: NoteMotion.normalizeTypeScale(touchScale),
      slideScale: NoteMotion.normalizeTypeScale(slideScale),
      noteAppearRate: NoteMotion.normalizeNoteAppearRate(noteAppearRate),
      rotationSteps: SimaiMirrorUtils.normalizeRotationSteps(rotationSteps),
      touchZoneRadiusOffsets: touchZoneRadiusOffsets.normalized(),
      stageVerticalOffsetRatio:
          (stageVerticalOffsetRatio.isFinite ? stageVerticalOffsetRatio : 0.0)
              .clamp(-0.10, 0.10)
              .toDouble(),
      slideTrackOpacity: (slideTrackOpacity.isFinite ? slideTrackOpacity : 1.0)
          .clamp(0.3, 1.0)
          .toDouble(),
      backgroundOpacity: (backgroundOpacity.isFinite ? backgroundOpacity : 0.35)
          .clamp(0.0, 1.0)
          .toDouble(),
      holdStyle: SimaiNoteStyle.normalizeForHold(holdStyle),
      slideStyle: SimaiNoteStyle.normalizeForSlide(slideStyle),
      trackSkipLife: trackSkipLife.clamp(1, 99),
      countdownSeconds: normalizedCountdown,
    );
  }

  SimaiGameplaySettings copyWith({
    double? noteSpeed,
    double? touchSpeed,
    double? slideDisplayTiming,
    double? playbackRate,
    int? musicOffsetMs,
    int? judgementOffsetMs,
    int? hitSoundOffsetMs,
    double? musicVolume,
    double? hitSoundVolume,
    bool? answerSoundEnabled,
    bool? hitSoundEnabled,
    bool? judgementSoundEnabled,
    SimaiJudgementSoundVolumes? judgementSoundVolumes,
    SimaiCustomJudgementSounds? customJudgementSounds,
    String? customHitSoundPath,
    bool clearCustomHitSoundPath = false,
    double? contactRadiusScale,
    double? chartScale,
    double? noteSizeScale,
    double? tapScale,
    double? holdScale,
    double? touchScale,
    double? slideScale,
    double? noteAppearRate,
    double? stageVerticalOffsetRatio,
    double? slideTrackOpacity,
    double? backgroundOpacity,
    SimaiMirrorMode? mirrorMode,
    int? rotationSteps,
    SimaiSlidePathStyle? slidePathStyle,
    SimaiBackgroundMode? backgroundMode,
    SimaiJudgementDisplayMode? judgementDisplayMode,
    bool? displayBreakScore,
    SimaiGameplayCenterDisplayMode? centerDisplayMode,
    SimaiGameplayCenterDisplayMode? topRightDisplayMode,
    SimaiNoteStyle? noteStyle,
    SimaiNoteStyle? holdStyle,
    SimaiNoteStyle? slideStyle,
    SimaiCustomNoteSkin? customNoteSkin,
    bool? rotateSlideStar,
    bool? pinkSlideStar,
    bool? standardBreakSlide,
    bool? hideSlideTrack,
    bool? highlightExNotes,
    bool? showApproachLine,
    bool? showHitEffects,
    SimaiHitEffectStyle? hitEffectStyle,
    SimaiTouchFeedbackLevel? touchFeedbackLevel,
    SimaiTouchZoneRadiusOffsets? touchZoneRadiusOffsets,
    bool? showTouchIndicators,
    SimaiGameplayOrientation? orientation,
    SimaiHitErrorBarPosition? hitErrorBarPosition,
    SimaiTrackSkipMode? trackSkipMode,
    int? trackSkipLife,
    SimaiFailureAction? failureAction,
    int? countdownSeconds,
    SimaiPauseTriggerMode? pauseTriggerMode,
    SimaiTapJudgementPosition? tapJudgementPosition,
    SimaiTouchJudgementPosition? touchJudgementPosition,
    bool? showHudProgressBar,
    bool? showHudSongInfo,
    bool? showHudStats,
    bool? modAllEx,
    bool? modAllBreak,
    SimaiGameplayRandomMode? randomMode,
    SimaiJudgeStyle? judgeStyle,
    bool? subdivideSlideJudgeGrade,
  }) {
    return SimaiGameplaySettings(
      noteSpeed: noteSpeed ?? this.noteSpeed,
      touchSpeed: touchSpeed ?? this.touchSpeed,
      slideDisplayTiming: slideDisplayTiming ?? this.slideDisplayTiming,
      playbackRate: playbackRate ?? this.playbackRate,
      musicOffsetMs: musicOffsetMs ?? this.musicOffsetMs,
      judgementOffsetMs: judgementOffsetMs ?? this.judgementOffsetMs,
      hitSoundOffsetMs: hitSoundOffsetMs ?? this.hitSoundOffsetMs,
      musicVolume: musicVolume ?? this.musicVolume,
      hitSoundVolume: hitSoundVolume ?? this.hitSoundVolume,
      answerSoundEnabled: answerSoundEnabled ?? this.answerSoundEnabled,
      hitSoundEnabled: hitSoundEnabled ?? this.hitSoundEnabled,
      judgementSoundEnabled:
          judgementSoundEnabled ?? this.judgementSoundEnabled,
      judgementSoundVolumes:
          judgementSoundVolumes ?? this.judgementSoundVolumes,
      customJudgementSounds:
          customJudgementSounds ?? this.customJudgementSounds,
      customHitSoundPath: clearCustomHitSoundPath
          ? null
          : (customHitSoundPath ?? this.customHitSoundPath),
      contactRadiusScale: contactRadiusScale ?? this.contactRadiusScale,
      chartScale: chartScale ?? this.chartScale,
      noteSizeScale: noteSizeScale ?? this.noteSizeScale,
      tapScale: tapScale ?? this.tapScale,
      holdScale: holdScale ?? this.holdScale,
      touchScale: touchScale ?? this.touchScale,
      slideScale: slideScale ?? this.slideScale,
      noteAppearRate: noteAppearRate ?? this.noteAppearRate,
      stageVerticalOffsetRatio:
          stageVerticalOffsetRatio ?? this.stageVerticalOffsetRatio,
      slideTrackOpacity: slideTrackOpacity ?? this.slideTrackOpacity,
      backgroundOpacity: backgroundOpacity ?? this.backgroundOpacity,
      mirrorMode: mirrorMode ?? this.mirrorMode,
      rotationSteps: rotationSteps ?? this.rotationSteps,
      slidePathStyle: slidePathStyle ?? this.slidePathStyle,
      backgroundMode: backgroundMode ?? this.backgroundMode,
      judgementDisplayMode: judgementDisplayMode ?? this.judgementDisplayMode,
      displayBreakScore: displayBreakScore ?? this.displayBreakScore,
      centerDisplayMode: centerDisplayMode ?? this.centerDisplayMode,
      topRightDisplayMode: topRightDisplayMode ?? this.topRightDisplayMode,
      noteStyle: noteStyle ?? this.noteStyle,
      holdStyle: SimaiNoteStyle.normalizeForHold(holdStyle ?? this.holdStyle),
      slideStyle: SimaiNoteStyle.normalizeForSlide(
        slideStyle ?? this.slideStyle,
      ),
      customNoteSkin: customNoteSkin ?? this.customNoteSkin,
      rotateSlideStar: rotateSlideStar ?? this.rotateSlideStar,
      pinkSlideStar: pinkSlideStar ?? this.pinkSlideStar,
      standardBreakSlide: standardBreakSlide ?? this.standardBreakSlide,
      hideSlideTrack: hideSlideTrack ?? this.hideSlideTrack,
      highlightExNotes: highlightExNotes ?? this.highlightExNotes,
      showApproachLine: showApproachLine ?? this.showApproachLine,
      showHitEffects: showHitEffects ?? this.showHitEffects,
      hitEffectStyle: hitEffectStyle ?? this.hitEffectStyle,
      touchFeedbackLevel: touchFeedbackLevel ?? this.touchFeedbackLevel,
      touchZoneRadiusOffsets:
          touchZoneRadiusOffsets ?? this.touchZoneRadiusOffsets,
      showTouchIndicators: showTouchIndicators ?? this.showTouchIndicators,
      orientation: orientation ?? this.orientation,
      hitErrorBarPosition: hitErrorBarPosition ?? this.hitErrorBarPosition,
      trackSkipMode: trackSkipMode ?? this.trackSkipMode,
      trackSkipLife: trackSkipLife ?? this.trackSkipLife,
      failureAction: failureAction ?? this.failureAction,
      countdownSeconds: countdownSeconds ?? this.countdownSeconds,
      pauseTriggerMode: pauseTriggerMode ?? this.pauseTriggerMode,
      tapJudgementPosition: tapJudgementPosition ?? this.tapJudgementPosition,
      touchJudgementPosition:
          touchJudgementPosition ?? this.touchJudgementPosition,
      showHudProgressBar: showHudProgressBar ?? this.showHudProgressBar,
      showHudSongInfo: showHudSongInfo ?? this.showHudSongInfo,
      showHudStats: showHudStats ?? this.showHudStats,
      modAllEx: modAllEx ?? this.modAllEx,
      modAllBreak: modAllBreak ?? this.modAllBreak,
      randomMode: randomMode ?? this.randomMode,
      judgeStyle: judgeStyle ?? this.judgeStyle,
      subdivideSlideJudgeGrade:
          subdivideSlideJudgeGrade ?? this.subdivideSlideJudgeGrade,
    );
  }

  Map<String, dynamic> toJson() {
    final safe = normalized();
    return <String, dynamic>{
      'noteSpeed': safe.noteSpeed,
      'touchSpeed': safe.touchSpeed,
      'slideDisplayTiming': safe.slideDisplayTiming,
      'playbackRate': safe.playbackRate,
      'musicOffsetMs': safe.musicOffsetMs,
      'judgementOffsetMs': safe.judgementOffsetMs,
      'hitSoundOffsetMs': safe.hitSoundOffsetMs,
      'musicVolume': safe.musicVolume,
      'hitSoundVolume': safe.hitSoundVolume,
      'answerSoundEnabled': safe.answerSoundEnabled,
      'hitSoundEnabled': safe.hitSoundEnabled,
      'judgementSoundEnabled': safe.judgementSoundEnabled,
      if (!safe.judgementSoundVolumes.isAllDefault)
        'judgementSoundVolumes': safe.judgementSoundVolumes.toJson(),
      if (safe.customJudgementSounds.isNotEmpty)
        'customJudgementSounds': safe.customJudgementSounds.toJson(),
      if (safe.customHitSoundPath != null)
        'customHitSoundPath': safe.customHitSoundPath,
      'contactRadiusScale': safe.contactRadiusScale,
      'chartScale': safe.chartScale,
      'noteSizeScale': safe.noteSizeScale,
      'tapScale': safe.tapScale,
      'holdScale': safe.holdScale,
      'touchScale': safe.touchScale,
      'slideScale': safe.slideScale,
      'noteAppearRate': safe.noteAppearRate,
      'stageVerticalOffsetRatio': safe.stageVerticalOffsetRatio,
      'slideTrackOpacity': safe.slideTrackOpacity,
      'backgroundOpacity': safe.backgroundOpacity,
      'mirrorMode': safe.mirrorMode.name,
      'rotationSteps': safe.rotationSteps,
      'slidePathStyle': safe.slidePathStyle.name,
      'backgroundMode': safe.backgroundMode.name,
      'judgementDisplayMode': safe.judgementDisplayMode.name,
      'displayBreakScore': safe.displayBreakScore,
      'centerDisplayMode': safe.centerDisplayMode.name,
      'topRightDisplayMode': safe.topRightDisplayMode.name,
      'noteStyle': safe.noteStyle.name,
      'holdStyle': safe.holdStyle.name,
      'slideStyle': safe.slideStyle.name,
      if (safe.customNoteSkin.isNotEmpty)
        'customNoteSkin': safe.customNoteSkin.toJson(),
      'rotateSlideStar': safe.rotateSlideStar,
      'pinkSlideStar': safe.pinkSlideStar,
      'standardBreakSlide': safe.standardBreakSlide,
      'hideSlideTrack': safe.hideSlideTrack,
      'highlightExNotes': safe.highlightExNotes,
      'showApproachLine': safe.showApproachLine,
      'showHitEffects': safe.showHitEffects,
      'hitEffectStyle': safe.hitEffectStyle.name,
      'touchFeedbackLevel': safe.touchFeedbackLevel.name,
      if (!safe.touchZoneRadiusOffsets.isZero)
        'touchZoneRadiusOffsets': safe.touchZoneRadiusOffsets.toJson(),
      'showInputPartitions': safe.showInputPartitions,
      'showTouchIndicators': safe.showTouchIndicators,
      'orientation': safe.orientation.name,
      'hitErrorBarPosition': safe.hitErrorBarPosition.name,
      'trackSkipMode': safe.trackSkipMode.name,
      'trackSkipLife': safe.trackSkipLife,
      'failureAction': safe.failureAction.name,
      'countdownSeconds': safe.countdownSeconds,
      'pauseTriggerMode': safe.pauseTriggerMode.name,
      'tapJudgementPosition': safe.tapJudgementPosition.name,
      'touchJudgementPosition': safe.touchJudgementPosition.name,
      'showHudProgressBar': safe.showHudProgressBar,
      'showHudSongInfo': safe.showHudSongInfo,
      'showHudStats': safe.showHudStats,
      'modAllEx': safe.modAllEx,
      'modAllBreak': safe.modAllBreak,
      'randomMode': safe.randomMode.name,
      'judgeStyle': safe.judgeStyle.name,
      'subdivideSlideJudgeGrade': safe.subdivideSlideJudgeGrade,
    };
  }

  factory SimaiGameplaySettings.fromJson(Map<String, dynamic> json) {
    const defaults = SimaiGameplaySettings();
    final parsedNoteSpeed = NoteMotion.parseSpeed(
      json['noteSpeed'],
      fallback: defaults.noteSpeed,
    );
    final parsedNoteStyle = SimaiNoteStyle.fromName(
      json['noteStyle'],
      fallback: defaults.noteStyle,
    );
    return SimaiGameplaySettings(
      noteSpeed: parsedNoteSpeed,
      touchSpeed: NoteMotion.parseSpeed(
        json['touchSpeed'],
        fallback: parsedNoteSpeed,
      ),
      slideDisplayTiming: NoteMotion.normalizeSlideDisplayTiming(
        json['slideDisplayTiming'] is num
            ? (json['slideDisplayTiming'] as num).toDouble()
            : defaults.slideDisplayTiming,
        fallback: defaults.slideDisplayTiming,
      ),
      playbackRate: _readDouble(json['playbackRate'], defaults.playbackRate),
      musicOffsetMs: _readInt(json['musicOffsetMs'], defaults.musicOffsetMs),
      judgementOffsetMs: _readInt(
        json['judgementOffsetMs'],
        defaults.judgementOffsetMs,
      ),
      hitSoundOffsetMs: _readInt(
        json['hitSoundOffsetMs'],
        defaults.hitSoundOffsetMs,
      ),
      musicVolume: _readDouble(json['musicVolume'], defaults.musicVolume),
      hitSoundVolume: _readDouble(
        json['hitSoundVolume'],
        defaults.hitSoundVolume,
      ),
      answerSoundEnabled: _readBool(
        json['answerSoundEnabled'],
        defaults.answerSoundEnabled,
      ),
      hitSoundEnabled: _readBool(
        json['hitSoundEnabled'],
        defaults.hitSoundEnabled,
      ),
      judgementSoundEnabled: _readBool(
        json['judgementSoundEnabled'],
        defaults.judgementSoundEnabled,
      ),
      judgementSoundVolumes: SimaiJudgementSoundVolumes.fromJson(
        json['judgementSoundVolumes'],
        legacyVolume: json['judgementSoundVolume'],
      ),
      customJudgementSounds: SimaiCustomJudgementSounds.fromJson(
        json['customJudgementSounds'],
      ),
      customHitSoundPath: _readOptionalString(json['customHitSoundPath']),
      contactRadiusScale: _readDouble(
        json['contactRadiusScale'],
        defaults.contactRadiusScale,
      ),
      chartScale: _readDouble(json['chartScale'], defaults.chartScale),
      noteSizeScale: _readDouble(json['noteSizeScale'], defaults.noteSizeScale),
      tapScale: _readDouble(json['tapScale'], defaults.tapScale),
      holdScale: _readDouble(json['holdScale'], defaults.holdScale),
      touchScale: _readDouble(json['touchScale'], defaults.touchScale),
      slideScale: _readDouble(json['slideScale'], defaults.slideScale),
      noteAppearRate: _readDouble(
        json['noteAppearRate'],
        defaults.noteAppearRate,
      ),
      stageVerticalOffsetRatio: _readDouble(
        json['stageVerticalOffsetRatio'],
        defaults.stageVerticalOffsetRatio,
      ),
      slideTrackOpacity: _readDouble(
        json['slideTrackOpacity'],
        defaults.slideTrackOpacity,
      ),
      backgroundOpacity: _readDouble(
        json['backgroundOpacity'],
        defaults.backgroundOpacity,
      ),
      mirrorMode: _readEnum(
        json['mirrorMode'],
        SimaiMirrorMode.values,
        defaults.mirrorMode,
      ),
      rotationSteps: _readInt(json['rotationSteps'], defaults.rotationSteps),
      slidePathStyle: SimaiSlidePathStyle.fromJson(json['slidePathStyle']),
      backgroundMode: json['backgroundMode'] is String
          ? SimaiBackgroundMode.fromName(
              json['backgroundMode'] as String,
              fallback: defaults.backgroundMode,
            )
          : _readEnum(
              json['backgroundMode'],
              SimaiBackgroundMode.values,
              defaults.backgroundMode,
            ),
      judgementDisplayMode: _readEnum(
        json['judgementDisplayMode'],
        SimaiJudgementDisplayMode.values,
        defaults.judgementDisplayMode,
      ),
      displayBreakScore: _readBool(
        json['displayBreakScore'],
        defaults.displayBreakScore,
      ),
      centerDisplayMode: SimaiGameplayCenterDisplayMode.fromNameOrLegacy(
        json['centerDisplayMode'],
        fallback: defaults.centerDisplayMode,
      ),
      topRightDisplayMode: SimaiGameplayCenterDisplayMode.fromNameOrLegacy(
        json['topRightDisplayMode'],
        fallback: defaults.topRightDisplayMode,
      ),
      noteStyle: parsedNoteStyle,
      holdStyle: SimaiNoteStyle.fromHoldName(
        json['holdStyle'],
        fallback: SimaiNoteStyle.normalizeForHold(parsedNoteStyle),
      ),
      slideStyle: SimaiNoteStyle.fromSlideName(
        json['slideStyle']?.toString(),
        fallback: SimaiNoteStyle.normalizeForSlide(parsedNoteStyle),
      ),
      customNoteSkin: SimaiCustomNoteSkin.fromJson(json['customNoteSkin']),
      rotateSlideStar: _readBool(
        json['rotateSlideStar'],
        defaults.rotateSlideStar,
      ),
      pinkSlideStar: _readBool(
        json['pinkSlideStar'],
        defaults.pinkSlideStar,
      ),
      standardBreakSlide: _readBool(
        json['standardBreakSlide'],
        defaults.standardBreakSlide,
      ),
      hideSlideTrack: _readBool(
        json['hideSlideTrack'],
        defaults.hideSlideTrack,
      ),
      highlightExNotes: _readBool(
        json['highlightExNotes'],
        defaults.highlightExNotes,
      ),
      showApproachLine: _readBool(
        json['showApproachLine'],
        defaults.showApproachLine,
      ),
      showHitEffects: _readBool(
        json['showHitEffects'],
        defaults.showHitEffects,
      ),
      hitEffectStyle: SimaiHitEffectStyle.fromName(
        json['hitEffectStyle'],
        fallback: defaults.hitEffectStyle,
      ),
      touchFeedbackLevel: json.containsKey('touchFeedbackLevel')
          ? _readEnum(
              json['touchFeedbackLevel'],
              SimaiTouchFeedbackLevel.values,
              defaults.touchFeedbackLevel,
            )
          : (_readBool(json['showInputPartitions'], false)
                ? SimaiTouchFeedbackLevel.all
                : SimaiTouchFeedbackLevel.off),
      touchZoneRadiusOffsets: SimaiTouchZoneRadiusOffsets.fromJson(
        json['touchZoneRadiusOffsets'],
      ),
      showTouchIndicators: _readBool(
        json['showTouchIndicators'],
        defaults.showTouchIndicators,
      ),
      orientation: _readEnum(
        json['orientation'],
        SimaiGameplayOrientation.values,
        defaults.orientation,
      ),
      hitErrorBarPosition: _readEnum(
        json['hitErrorBarPosition'],
        SimaiHitErrorBarPosition.values,
        defaults.hitErrorBarPosition,
      ),
      trackSkipMode: _readEnum(
        json['trackSkipMode'],
        SimaiTrackSkipMode.values,
        defaults.trackSkipMode,
      ),
      trackSkipLife: _readInt(json['trackSkipLife'], defaults.trackSkipLife),
      failureAction: _readEnum(
        json['failureAction'],
        SimaiFailureAction.values,
        defaults.failureAction,
      ),
      countdownSeconds: _readInt(
        json['countdownSeconds'],
        defaults.countdownSeconds,
      ),
      pauseTriggerMode: _readEnum(
        json['pauseTriggerMode'],
        SimaiPauseTriggerMode.values,
        defaults.pauseTriggerMode,
      ),
      tapJudgementPosition: _readEnum(
        json['tapJudgementPosition'],
        SimaiTapJudgementPosition.values,
        defaults.tapJudgementPosition,
      ),
      touchJudgementPosition: _readEnum(
        json['touchJudgementPosition'],
        SimaiTouchJudgementPosition.values,
        defaults.touchJudgementPosition,
      ),
      showHudProgressBar: _readBool(
        json['showHudProgressBar'],
        defaults.showHudProgressBar,
      ),
      showHudSongInfo: _readBool(
        json['showHudSongInfo'],
        defaults.showHudSongInfo,
      ),
      showHudStats: _readBool(json['showHudStats'], defaults.showHudStats),
      modAllEx: _readBool(json['modAllEx'], defaults.modAllEx),
      modAllBreak: _readBool(json['modAllBreak'], defaults.modAllBreak),
      randomMode: _readEnum(
        json['randomMode'],
        SimaiGameplayRandomMode.values,
        defaults.randomMode,
      ),
      judgeStyle: _readEnum(
        json['judgeStyle'],
        SimaiJudgeStyle.values,
        defaults.judgeStyle,
      ),
      subdivideSlideJudgeGrade: _readBool(
        json['subdivideSlideJudgeGrade'],
        defaults.subdivideSlideJudgeGrade,
      ),
    ).normalized();
  }

  static double _readDouble(Object? raw, double fallback) {
    if (raw is num && raw.isFinite) return raw.toDouble();
    return fallback;
  }

  static int _readInt(Object? raw, int fallback) {
    if (raw is int) return raw;
    if (raw is num && raw.isFinite) return raw.round();
    return fallback;
  }

  static bool _readBool(Object? raw, bool fallback) {
    if (raw is bool) return raw;
    return fallback;
  }

  static String? _readOptionalString(Object? raw) {
    if (raw is String) {
      final trimmed = raw.trim();
      return trimmed.isEmpty ? null : trimmed;
    }
    return null;
  }

  static T _readEnum<T extends Enum>(
    Object? raw,
    List<T> values,
    T fallback,
  ) {
    if (raw is String) {
      for (final value in values) {
        if (value.name == raw) return value;
      }
    } else if (raw is int && raw >= 0 && raw < values.length) {
      return values[raw];
    }
    return fallback;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SimaiGameplaySettings &&
          noteSpeed == other.noteSpeed &&
          touchSpeed == other.touchSpeed &&
          slideDisplayTiming == other.slideDisplayTiming &&
          playbackRate == other.playbackRate &&
          musicOffsetMs == other.musicOffsetMs &&
          judgementOffsetMs == other.judgementOffsetMs &&
          hitSoundOffsetMs == other.hitSoundOffsetMs &&
          musicVolume == other.musicVolume &&
          hitSoundVolume == other.hitSoundVolume &&
          answerSoundEnabled == other.answerSoundEnabled &&
          hitSoundEnabled == other.hitSoundEnabled &&
          judgementSoundEnabled == other.judgementSoundEnabled &&
          judgementSoundVolumes == other.judgementSoundVolumes &&
          customJudgementSounds == other.customJudgementSounds &&
          customHitSoundPath == other.customHitSoundPath &&
          contactRadiusScale == other.contactRadiusScale &&
          chartScale == other.chartScale &&
          noteSizeScale == other.noteSizeScale &&
          tapScale == other.tapScale &&
          holdScale == other.holdScale &&
          touchScale == other.touchScale &&
          slideScale == other.slideScale &&
          noteAppearRate == other.noteAppearRate &&
          stageVerticalOffsetRatio == other.stageVerticalOffsetRatio &&
          slideTrackOpacity == other.slideTrackOpacity &&
          backgroundOpacity == other.backgroundOpacity &&
          mirrorMode == other.mirrorMode &&
          rotationSteps == other.rotationSteps &&
          slidePathStyle == other.slidePathStyle &&
          backgroundMode == other.backgroundMode &&
          judgementDisplayMode == other.judgementDisplayMode &&
          displayBreakScore == other.displayBreakScore &&
          centerDisplayMode == other.centerDisplayMode &&
          topRightDisplayMode == other.topRightDisplayMode &&
          noteStyle == other.noteStyle &&
          holdStyle == other.holdStyle &&
          slideStyle == other.slideStyle &&
          customNoteSkin == other.customNoteSkin &&
          rotateSlideStar == other.rotateSlideStar &&
          pinkSlideStar == other.pinkSlideStar &&
          standardBreakSlide == other.standardBreakSlide &&
          hideSlideTrack == other.hideSlideTrack &&
          highlightExNotes == other.highlightExNotes &&
          showApproachLine == other.showApproachLine &&
          showHitEffects == other.showHitEffects &&
          hitEffectStyle == other.hitEffectStyle &&
          touchFeedbackLevel == other.touchFeedbackLevel &&
          touchZoneRadiusOffsets == other.touchZoneRadiusOffsets &&
          showTouchIndicators == other.showTouchIndicators &&
          orientation == other.orientation &&
          hitErrorBarPosition == other.hitErrorBarPosition &&
          trackSkipMode == other.trackSkipMode &&
          trackSkipLife == other.trackSkipLife &&
          failureAction == other.failureAction &&
          countdownSeconds == other.countdownSeconds &&
          pauseTriggerMode == other.pauseTriggerMode &&
          tapJudgementPosition == other.tapJudgementPosition &&
          touchJudgementPosition == other.touchJudgementPosition &&
          showHudProgressBar == other.showHudProgressBar &&
          showHudSongInfo == other.showHudSongInfo &&
          showHudStats == other.showHudStats &&
          modAllEx == other.modAllEx &&
          modAllBreak == other.modAllBreak &&
          randomMode == other.randomMode &&
          judgeStyle == other.judgeStyle &&
          subdivideSlideJudgeGrade == other.subdivideSlideJudgeGrade;

  @override
  int get hashCode => Object.hashAll([
    noteSpeed,
    touchSpeed,
    slideDisplayTiming,
    playbackRate,
    musicOffsetMs,
    judgementOffsetMs,
    hitSoundOffsetMs,
    musicVolume,
    hitSoundVolume,
    answerSoundEnabled,
    hitSoundEnabled,
    judgementSoundEnabled,
    judgementSoundVolumes,
    customJudgementSounds,
    customHitSoundPath,
    contactRadiusScale,
    chartScale,
    noteSizeScale,
    tapScale,
    holdScale,
    touchScale,
    slideScale,
    noteAppearRate,
    stageVerticalOffsetRatio,
    slideTrackOpacity,
    backgroundOpacity,
    mirrorMode,
    rotationSteps,
    slidePathStyle,
    backgroundMode,
    judgementDisplayMode,
    displayBreakScore,
    centerDisplayMode,
    topRightDisplayMode,
    noteStyle,
    holdStyle,
    slideStyle,
    customNoteSkin,
    rotateSlideStar,
    pinkSlideStar,
    standardBreakSlide,
    hideSlideTrack,
    highlightExNotes,
    showApproachLine,
    showHitEffects,
    hitEffectStyle,
    touchFeedbackLevel,
    touchZoneRadiusOffsets,
    showTouchIndicators,
    orientation,
    hitErrorBarPosition,
    trackSkipMode,
    trackSkipLife,
    failureAction,
    countdownSeconds,
    pauseTriggerMode,
    tapJudgementPosition,
    touchJudgementPosition,
    showHudProgressBar,
    showHudSongInfo,
    showHudStats,
    modAllEx,
    modAllBreak,
    randomMode,
    judgeStyle,
    subdivideSlideJudgeGrade,
  ]);
}

@immutable
class SimaiJudgementRecord {
  const SimaiJudgementRecord({
    required this.collectionIndex,
    required this.noteIndex,
    required this.slidePathIndex,
    required this.targetTime,
    required this.judgedTime,
    required this.offsetSeconds,
    required this.grade,
    required this.band,
    required this.timing,
    required this.scoringType,
    required this.isAuto,
    this.holdAdjusted = false,
    this.isGroupAssisted = false,
  });

  final int collectionIndex;
  final int noteIndex;
  final int? slidePathIndex;
  final double targetTime;
  final double judgedTime;
  final double offsetSeconds;
  final SimaiJudgeGrade grade;
  final SimaiJudgeBand? band;
  final SimaiJudgeTiming timing;
  final SimaiGameplayScoringType scoringType;
  final bool isAuto;
  final bool holdAdjusted;
  final bool isGroupAssisted;

  bool get isMiss => grade == SimaiJudgeGrade.miss;
}

@immutable
class SimaiGameplayResult {
  const SimaiGameplayResult({
    required this.settings,
    required this.judgements,
    required this.achievement,
    required this.dxScore,
    required this.totalDxScore,
    required this.maxCombo,
    required this.fastCount,
    required this.lateCount,
    required this.averageManualOffsetMs,
    required this.autoAssistCount,
    required this.clearType,
    required this.gradeCounts,
    required this.typeCounts,
  });

  final SimaiGameplaySettings settings;
  final List<SimaiJudgementRecord> judgements;
  final double achievement;
  final int dxScore;
  final int totalDxScore;
  final int maxCombo;
  final int fastCount;
  final int lateCount;
  final double averageManualOffsetMs;
  final int autoAssistCount;
  final SimaiGameplayClearType clearType;
  final Map<SimaiJudgeGrade, int> gradeCounts;
  final Map<SimaiGameplayScoringType, int> typeCounts;

  int get totalNoteCount => judgements.length;
  bool get isAutoAssisted => autoAssistCount > 0;
  int get touchGroupAssistCount =>
      judgements.where((record) => record.isGroupAssisted).length;

  int countForGrade(SimaiJudgeGrade grade) => gradeCounts[grade] ?? 0;

  int countForType(SimaiGameplayScoringType type) => typeCounts[type] ?? 0;
}

class SimaiGameplayChartSummary {
  const SimaiGameplayChartSummary({
    required this.totalScoringNotes,
    required this.manualNotes,
    required this.autoAssistNotes,
    required this.excludedNotes,
  });

  final int totalScoringNotes;
  final int manualNotes;
  final int autoAssistNotes;
  final int excludedNotes;
}

class SimaiTapJudgement {
  const SimaiTapJudgement({
    required this.grade,
    required this.band,
    required this.timing,
    required this.offsetSeconds,
  });

  final SimaiJudgeGrade grade;
  final SimaiJudgeBand band;
  final SimaiJudgeTiming timing;
  final double offsetSeconds;
}

class SimaiTapJudgementRules {
  static const double frameSeconds = 1 / 60;
  static const double maximumWindowSeconds = 9 * frameSeconds;

  const SimaiTapJudgementRules._();

  static SimaiTapJudgement? judge(
    double offsetSeconds, {
    bool isEx = false,
    SimaiJudgeStyle judgeStyle = SimaiJudgeStyle.normal,
  }) {
    if (!offsetSeconds.isFinite) return null;
    final absolute = offsetSeconds.abs();
    const epsilon = 1e-9;
    if (absolute > maximumWindowSeconds + epsilon) return null;

    if (isEx) {
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.criticalPerfect,
        band: SimaiJudgeBand.criticalPerfect,
        timing: SimaiJudgeTiming.none,
        offsetSeconds: offsetSeconds,
      );
    }

    final timing = offsetSeconds < -epsilon
        ? SimaiJudgeTiming.fast
        : offsetSeconds > epsilon
        ? SimaiJudgeTiming.late
        : SimaiJudgeTiming.none;

    final (cpF, p1F, p2F, g1F, g2F, g3F, goodF) = switch (judgeStyle) {
      SimaiJudgeStyle.normal => (1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 9.0),
      SimaiJudgeStyle.maji => (1.0, 1.5, 2.0, 2.75, 3.5, 4.0, 6.0),
      SimaiJudgeStyle.gachi => (0.5, 0.75, 1.0, 1.35, 1.7, 2.0, 4.0),
      SimaiJudgeStyle.gori => (0.5, 0.5, 0.5, 0.7, 0.85, 1.0, 2.0),
    };
    if (absolute > goodF * frameSeconds + epsilon) return null;

    if (absolute <= cpF * frameSeconds + epsilon) {
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.criticalPerfect,
        band: SimaiJudgeBand.criticalPerfect,
        timing: SimaiJudgeTiming.none,
        offsetSeconds: offsetSeconds,
      );
    }

    final (grade, band) = absolute <= p1F * frameSeconds + epsilon
        ? (SimaiJudgeGrade.perfect, SimaiJudgeBand.perfect1)
        : absolute <= p2F * frameSeconds + epsilon
        ? (SimaiJudgeGrade.perfect, SimaiJudgeBand.perfect2)
        : absolute <= g1F * frameSeconds + epsilon
        ? (SimaiJudgeGrade.great, SimaiJudgeBand.great1)
        : absolute <= g2F * frameSeconds + epsilon
        ? (SimaiJudgeGrade.great, SimaiJudgeBand.great2)
        : absolute <= g3F * frameSeconds + epsilon
        ? (SimaiJudgeGrade.great, SimaiJudgeBand.great3)
        : (SimaiJudgeGrade.good, SimaiJudgeBand.good);
    return SimaiTapJudgement(
      grade: grade,
      band: band,
      timing: timing,
      offsetSeconds: offsetSeconds,
    );
  }
}

class SimaiTouchJudgementRules {
  static const double earlyWindowSeconds =
      9 * SimaiTapJudgementRules.frameSeconds;
  static const double maximumLateWindowSeconds =
      18 * SimaiTapJudgementRules.frameSeconds;

  const SimaiTouchJudgementRules._();

  static SimaiTapJudgement? judge(
    double offsetSeconds, {
    SimaiJudgeStyle judgeStyle = SimaiJudgeStyle.normal,
  }) {
    if (!offsetSeconds.isFinite) return null;
    const epsilon = 1e-9;
    final scale = switch (judgeStyle) {
      SimaiJudgeStyle.normal => 1.0,
      SimaiJudgeStyle.maji => 0.75,
      SimaiJudgeStyle.gachi => 0.55,
      SimaiJudgeStyle.gori => 0.40,
    };
    final early = earlyWindowSeconds * scale;
    final lateMax = maximumLateWindowSeconds * scale;
    if (offsetSeconds < -early - epsilon ||
        offsetSeconds > lateMax + epsilon) {
      return null;
    }
    if (offsetSeconds <= 9 * SimaiTapJudgementRules.frameSeconds * scale + epsilon) {
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.criticalPerfect,
        band: SimaiJudgeBand.criticalPerfect,
        timing: SimaiJudgeTiming.none,
        offsetSeconds: offsetSeconds,
      );
    }
    if (offsetSeconds <= 12 * SimaiTapJudgementRules.frameSeconds * scale + epsilon) {
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.perfect,
        band: SimaiJudgeBand.perfect1,
        timing: SimaiJudgeTiming.late,
        offsetSeconds: offsetSeconds,
      );
    }
    if (offsetSeconds <= 15 * SimaiTapJudgementRules.frameSeconds * scale + epsilon) {
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.great,
        band: SimaiJudgeBand.great1,
        timing: SimaiJudgeTiming.late,
        offsetSeconds: offsetSeconds,
      );
    }
    return SimaiTapJudgement(
      grade: SimaiJudgeGrade.good,
      band: SimaiJudgeBand.good,
      timing: SimaiJudgeTiming.late,
      offsetSeconds: offsetSeconds,
    );
  }
}

class SimaiSlideJudgementRules {
  static const double maximumWindowSeconds =
      36 * SimaiTapJudgementRules.frameSeconds;

  const SimaiSlideJudgementRules._();

  static SimaiTapJudgement? judge(
    double offsetSeconds, {
    required double finalZoneDwellSeconds,
    SimaiJudgeStyle judgeStyle = SimaiJudgeStyle.normal,
    bool subdivideGrade = false,
  }) {
    if (!offsetSeconds.isFinite || !finalZoneDwellSeconds.isFinite) {
      return null;
    }
    const epsilon = 1e-9;
    if (offsetSeconds > maximumWindowSeconds + epsilon) return null;

    final scale = switch (judgeStyle) {
      SimaiJudgeStyle.normal => 1.0,
      SimaiJudgeStyle.maji => 0.75,
      SimaiJudgeStyle.gachi => 0.55,
      SimaiJudgeStyle.gori => 0.40,
    };
    final frame = SimaiTapJudgementRules.frameSeconds;
    final extensionFrames = max(0.0, finalZoneDwellSeconds / frame) / 4.0;
    final cpFrames = min(36.0, 14.0 + extensionFrames) * scale;
    final cpSeconds = cpFrames * frame;
    final timing = offsetSeconds < -epsilon
        ? SimaiJudgeTiming.fast
        : offsetSeconds > epsilon
        ? SimaiJudgeTiming.late
        : SimaiJudgeTiming.none;
    if (offsetSeconds.abs() <= cpSeconds + epsilon) {
      if (subdivideGrade && offsetSeconds.abs() > cpSeconds * 0.55 + epsilon) {
        return SimaiTapJudgement(
          grade: SimaiJudgeGrade.perfect,
          band: SimaiJudgeBand.perfect1,
          timing: timing,
          offsetSeconds: offsetSeconds,
        );
      }
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.criticalPerfect,
        band: SimaiJudgeBand.criticalPerfect,
        timing: SimaiJudgeTiming.none,
        offsetSeconds: offsetSeconds,
      );
    }

    if (offsetSeconds.abs() <= 26 * frame * scale + epsilon) {
      return SimaiTapJudgement(
        grade: SimaiJudgeGrade.great,
        band: SimaiJudgeBand.great1,
        timing: timing,
        offsetSeconds: offsetSeconds,
      );
    }
    return SimaiTapJudgement(
      grade: SimaiJudgeGrade.good,
      band: SimaiJudgeBand.good,
      timing: timing,
      offsetSeconds: offsetSeconds,
    );
  }
}

@immutable
class SimaiGameplaySlideInteractionGroup {
  SimaiGameplaySlideInteractionGroup({
    required Iterable<Location> sensors,
    required this.visualGroupId,
    this.blocksSkip = false,
  }) : sensors = List.unmodifiable(
         sensors.map((sensor) => Location(sensor.index, sensor.group)),
       );

  final List<Location> sensors;
  final int visualGroupId;
  final bool blocksSkip;
}

@immutable
class SimaiGameplaySlideInteractionBranch {
  const SimaiGameplaySlideInteractionBranch({required this.groups});

  final List<SimaiGameplaySlideInteractionGroup> groups;
}

@immutable
class SimaiGameplaySlideInteractionStage {
  const SimaiGameplaySlideInteractionStage({
    required this.branches,
    required this.isFan,
  });

  final List<SimaiGameplaySlideInteractionBranch> branches;
  final bool isFan;
}

@immutable
class SimaiGameplaySlideData {
  const SimaiGameplaySlideData({
    required this.stages,
    required this.judgementProgress,
    required this.arrowGroupIds,
    required this.fanLeftGroupIds,
    required this.fanCenterGroupIds,
    required this.fanRightGroupIds,
  });

  final List<SimaiGameplaySlideInteractionStage> stages;
  final double judgementProgress;
  final List<int> arrowGroupIds;
  final List<int> fanLeftGroupIds;
  final List<int> fanCenterGroupIds;
  final List<int> fanRightGroupIds;
}

/// 将平台触控事件时间戳映射到本地单调时钟。
///
/// 采用最近 64 次校准样本的滑动窗口最小值，并在 `allowCalibration == false`
/// （如 Android `ACTION_MOVE` 重采样事件）时跳过窗口更新，避免重采样污染锚点。
class SimaiGameplayEventClockMapper {
  static const int _windowSize = 64;

  final List<int> _offsetWindow = List<int>.filled(_windowSize, 0);
  int _windowCount = 0;
  int _windowCursor = 0;
  int? _minimumOffsetUs;

  Duration map({
    required Duration eventTimestamp,
    required Duration receiptTimestamp,
    bool allowCalibration = true,
  }) {
    final receiptUs = receiptTimestamp.inMicroseconds;
    final eventUs = eventTimestamp.inMicroseconds;
    if (eventUs <= 0) return receiptTimestamp;
    final observedOffset = receiptUs - eventUs;
    if (allowCalibration) {
      final replaced = _windowCount == _windowSize
          ? _offsetWindow[_windowCursor]
          : null;
      _offsetWindow[_windowCursor] = observedOffset;
      _windowCursor = (_windowCursor + 1) % _windowSize;
      if (_windowCount < _windowSize) {
        _windowCount++;
      }
      final previousMin = _minimumOffsetUs;
      if (previousMin == null || observedOffset <= previousMin) {
        _minimumOffsetUs = observedOffset;
      } else if (replaced != null && replaced == previousMin) {
        var recomputed = _offsetWindow[0];
        for (var i = 1; i < _windowCount; i++) {
          final sample = _offsetWindow[i];
          if (sample < recomputed) recomputed = sample;
        }
        _minimumOffsetUs = recomputed;
      }
    }
    final mappedUs = eventUs + (_minimumOffsetUs ?? observedOffset);
    return Duration(microseconds: mappedUs.clamp(0, receiptUs));
  }

  void reset() {
    _windowCount = 0;
    _windowCursor = 0;
    _minimumOffsetUs = null;
  }
}

class SimaiGameplayLaneMapper {
  const SimaiGameplayLaneMapper._();

  static const double minimumRadiusRatio = 0.72;
  static const double innerAOuterRadiusRatio = 1.20;
  static const double maximumRadiusRatio = 1.35;

  static SimaiGameplayLaneInput? inputAt({
    required Offset position,
    required Offset center,
    required double radius,
    required SimaiMirrorMode mirrorMode,
    double minimumRadiusRatio = SimaiGameplayLaneMapper.minimumRadiusRatio,
    double innerAOuterRadiusRatio =
        SimaiGameplayLaneMapper.innerAOuterRadiusRatio,
    double maximumRadiusRatio = SimaiGameplayLaneMapper.maximumRadiusRatio,
  }) {
    if (!radius.isFinite || radius <= 0) return null;
    final delta = position - center;
    final radialRatio = delta.distance / radius;
    if (radialRatio < minimumRadiusRatio || radialRatio > maximumRadiusRatio) {
      return null;
    }
    final visualLane =
        (((atan2(delta.dy, delta.dx) + 67.5 * pi / 180) / (pi / 4)).round() %
                8 +
            8) %
        8;
    return SimaiGameplayLaneInput(
      lane: _mirrorTapLane(visualLane, mirrorMode),
      source: radialRatio < innerAOuterRadiusRatio
          ? SimaiGameplayInputSource.innerA
          : SimaiGameplayInputSource.outerButton,
    );
  }

  static int? laneAt({
    required Offset position,
    required Offset center,
    required double radius,
    required SimaiMirrorMode mirrorMode,
    double minimumRadiusRatio = SimaiGameplayLaneMapper.minimumRadiusRatio,
    double maximumRadiusRatio = SimaiGameplayLaneMapper.maximumRadiusRatio,
  }) {
    return inputAt(
      position: position,
      center: center,
      radius: radius,
      mirrorMode: mirrorMode,
      minimumRadiusRatio: minimumRadiusRatio,
      maximumRadiusRatio: maximumRadiusRatio,
    )?.lane;
  }

  static int _mirrorTapLane(int lane, SimaiMirrorMode mode) {
    return SimaiMirrorUtils.mirrorTapLane(lane, mode);
  }
}

class _NormalizedGameplayInputRegion {
  _NormalizedGameplayInputRegion({
    required this.visualTarget,
    required this.polygon,
  }) : bounds = _computeBounds(polygon);

  final SimaiGameplayInputTarget visualTarget;
  final List<Offset> polygon;
  final Rect bounds;

  static Rect _computeBounds(List<Offset> polygon) {
    var left = double.infinity;
    var top = double.infinity;
    var right = double.negativeInfinity;
    var bottom = double.negativeInfinity;
    for (final point in polygon) {
      left = min(left, point.dx);
      top = min(top, point.dy);
      right = max(right, point.dx);
      bottom = max(bottom, point.dy);
    }
    return Rect.fromLTRB(left, top, right, bottom);
  }
}

class _FastSensorPolygon {
  _FastSensorPolygon({
    required this.visualBit,
    required this.group,
    required this.bonusRadius,
    required this.polygon,
  }) : left = _minX(polygon),
       top = _minY(polygon),
       right = _maxX(polygon),
       bottom = _maxY(polygon);

  final int visualBit;
  final NoteGroup group;
  final double bonusRadius;
  final List<Offset> polygon;
  final double left;
  final double top;
  final double right;
  final double bottom;

  static double _minX(List<Offset> poly) {
    var value = double.infinity;
    for (final p in poly) {
      if (p.dx < value) value = p.dx;
    }
    return value;
  }

  static double _minY(List<Offset> poly) {
    var value = double.infinity;
    for (final p in poly) {
      if (p.dy < value) value = p.dy;
    }
    return value;
  }

  static double _maxX(List<Offset> poly) {
    var value = double.negativeInfinity;
    for (final p in poly) {
      if (p.dx > value) value = p.dx;
    }
    return value;
  }

  static double _maxY(List<Offset> poly) {
    var value = double.negativeInfinity;
    for (final p in poly) {
      if (p.dy > value) value = p.dy;
    }
    return value;
  }
}

class _SensorRadialLayer {
  const _SensorRadialLayer({
    required this.minRadius,
    required this.maxRadius,
    required this.maxBonus,
    required this.polygons,
  });

  final double minRadius;
  final double maxRadius;
  final double maxBonus;
  final List<_FastSensorPolygon> polygons;
}

class SimaiGameplayInputMapper {
  static const double _radiusEpsilon = 1e-12;

  /// MajdataPlay 默认模拟触点半径（相对 4.8 单位判定圈）。
  static const double defaultContactRadiusRatio = 0.5 / 4.8;

  /// 移动端内圈传感器接触半径加成；B 区增加柔和宽容以改善手机窄内环 q/p 转圈断星。
  static const double bSensorContactRadiusBonusRatio = 0.12 / 4.8;
  static const double cSensorContactRadiusBonusRatio = 0.25 / 4.8;
  static const double dSensorContactRadiusBonusRatio = 0.20 / 4.8;
  static const double eSensorContactRadiusBonusRatio = 0.10 / 4.8;

  /// 内屏触摸面板外沿半径比例（5.4 / 4.8）。
  static const double touchPanelOuterRadiusRatio = 5.4 / 4.8;

  /// 兼容旧版输入 API 的内屏半径别名。
  static const double innerPlayfieldRadiusRatio = touchPanelOuterRadiusRatio;

  /// A/D 传感器外延区域的外沿半径比例。
  static const double sensorExtensionOuterRadiusRatio = 1.20;

  /// 兼容旧版 D 外延命名。
  static const double dExtensionOuterRadiusRatio =
      sensorExtensionOuterRadiusRatio;

  /// 外圈物理按键最外沿半径比例。
  static const double maximumRadiusRatio = 1.35;

  static const int sensorCount = 33;

  /// 41-bit 输入位掩码布局：低 33 位（0..32）为内屏传感器，高 8 位（33..40）为外圈按键。
  static const int sensorBitCount = 33;
  static const int outerLaneBitOffset = 33;

  static const double _dExtensionHalfAngle = 8.0 * pi / 180;
  static const double _aAndOuterHalfAngle = 14.5 * pi / 180;

  static final List<Offset> _sensorCenters = _buildSensorCenters();
  static final List<List<int>> _mirroredBitMasks = _buildMirroredBitMasks();
  static final List<_SensorRadialLayer> _innerRadialLayers =
      _buildInnerRadialLayers();
  static final List<_NormalizedGameplayInputRegion> _contactRegions =
      _buildContactRegions();

  // JudgeAreas.fbx is scaled by 0.021432761 in MajdataPlay while its imported
  // mesh hierarchy has a scale of 100. The gameplay judge line is 4.8 units.
  // Keeping the source mesh coordinates here makes the partition auditable
  // against MajdataPlay/ArtMaterials/JudgeAreas.blend.
  static const double _meshToChartRadius = 100 * 0.021432761 / 4.8;

  static const List<Offset> _aPolygon = <Offset>[
    Offset(1.430501, 0.410449),
    Offset(1.593672, 0.245906),
    Offset(2.463311, 0.363903),
    Offset(2.433419, 0.540234),
    Offset(2.313523, 0.923573),
    Offset(2.120256, 1.299280),
    Offset(2.004719, 1.478614),
    Offset(1.300943, 0.952039),
    Offset(1.300530, 0.727795),
    Offset(1.336207, 0.641237),
    Offset(1.371884, 0.554679),
    Offset(1.401192, 0.482564),
  ];

  static const List<Offset> _bPolygon = <Offset>[
    Offset(0.633842, 0.267105),
    Offset(0.877328, 0.021679),
    Offset(0.949844, 0.021679),
    Offset(1.038919, 0.021679),
    Offset(1.300919, 0.279573),
    Offset(1.213297, 0.490707),
    Offset(1.115504, 0.725222),
    Offset(1.073558, 0.725222),
    Offset(0.756555, 0.725222),
    Offset(0.633842, 0.600329),
    Offset(0.633842, 0.490707),
    Offset(0.633842, 0.376373),
  ];

  static const List<Offset> _cHalfPolygon = <Offset>[
    Offset(0.029968, -0.480311),
    Offset(0.200254, -0.480311),
    Offset(0.482047, -0.199425),
    Offset(0.482047, 0.200260),
    Offset(0.200254, 0.479532),
    Offset(0.029968, 0.479532),
  ];

  static const List<Offset> _dPolygon = <Offset>[
    Offset(1.635722, -0.197556),
    Offset(2.067223, -0.263554),
    Offset(2.475411, -0.315664),
    Offset(2.491906, 0.000249),
    Offset(2.471876, 0.320876),
    Offset(2.067223, 0.262140),
    Offset(1.635153, 0.199343),
    Offset(1.829966, 0.000122),
  ];

  static const List<Offset> _ePolygon = <Offset>[
    Offset(1.098899, 0.0),
    Offset(1.433727, -0.334828),
    Offset(1.768555, 0.0),
    Offset(1.433727, 0.334828),
  ];

  const SimaiGameplayInputMapper._();

  static SimaiGameplayInputTarget? targetAt({
    required Offset position,
    required Offset center,
    required double radius,
    required SimaiMirrorMode mirrorMode,
    int rotationSteps = 0,
  }) {
    if (!radius.isFinite || radius <= 0) return null;
    final delta = position - center;
    final radialRatio = delta.distance / radius;
    if (radialRatio > maximumRadiusRatio + _radiusEpsilon) return null;
    final normalized = delta / radius;
    if (radialRatio > sensorExtensionOuterRadiusRatio + _radiusEpsilon) {
      final visualTarget = _outerRingTargetAt(normalized);
      if (visualTarget is! SimaiGameplayOuterButtonTarget) return null;
      return SimaiGameplayOuterButtonTarget(
        SimaiMirrorUtils.inverseTransformTapLane(
          visualTarget.lane,
          mirrorMode,
          rotationSteps: rotationSteps,
        ),
      );
    }
    if (radialRatio > touchPanelOuterRadiusRatio + _radiusEpsilon) {
      final visualTarget = _outerRingTargetAt(normalized);
      return switch (visualTarget) {
        SimaiGameplayOuterButtonTarget(:final lane) =>
          SimaiGameplaySensorTarget(
            SimaiMirrorUtils.inverseTransformLocation(
              Location(lane, NoteGroup.aSensor),
              mirrorMode,
              rotationSteps: rotationSteps,
            ),
          ),
        SimaiGameplaySensorTarget(:final location) => SimaiGameplaySensorTarget(
          SimaiMirrorUtils.inverseTransformLocation(
            location,
            mirrorMode,
            rotationSteps: rotationSteps,
          ),
        ),
      };
    }

    final sensor = sensorForNormalizedPoint(normalized);
    if (sensor == null) return null;
    return SimaiGameplaySensorTarget(
      SimaiMirrorUtils.inverseTransformLocation(
        sensor,
        mirrorMode,
        rotationSteps: rotationSteps,
      ),
    );
  }

  /// 将单个内屏传感器索引（0..32）编码为位掩码。
  static int sensorBit(int sensorIndex) =>
      sensorIndex >= 0 && sensorIndex < sensorBitCount ? 1 << sensorIndex : 0;

  /// 将单个外圈按键轨道（0..7）编码为位掩码。
  static int outerLaneBit(int lane) =>
      lane >= 0 && lane < 8 ? 1 << (outerLaneBitOffset + lane) : 0;

  /// 将单个 [SimaiGameplayInputTarget] 编码为 41-bit 位掩码。
  static int maskForTarget(SimaiGameplayInputTarget target) => switch (target) {
    SimaiGameplayOuterButtonTarget(:final lane) => outerLaneBit(lane),
    SimaiGameplaySensorTarget(:final location) => sensorBit(
      sensorIndex(location),
    ),
  };

  /// 将目标集合编码为 41-bit 位掩码。
  static int maskForTargets(Iterable<SimaiGameplayInputTarget> targets) {
    var mask = 0;
    for (final target in targets) {
      mask |= maskForTarget(target);
    }
    return mask;
  }

  /// 零堆分配热路径：返回接触圆覆盖的全部输入分区的 41-bit 位掩码。
  ///
  /// 低 33 位（0..32）表示内屏 A/B/C/D/E 传感器，高 8 位（33..40）表示外圈 8 个物理按键。
  /// 外圈 24 个扩展与按键扇区采用 `(r, theta)` 极坐标 O(1) 解析求交，内屏 33 个多边形
  /// 按半径分为 C / B / E / A+D 四层剪枝检测。
  static int maskForContactCircle({
    required Offset position,
    required Offset center,
    required double radius,
    required double contactRadius,
    SimaiMirrorMode mirrorMode = SimaiMirrorMode.none,
    int rotationSteps = 0,
    SimaiTouchZoneRadiusOffsets zoneRadiusOffsets =
        SimaiTouchZoneRadiusOffsets.zero,
  }) {
    if (!radius.isFinite || radius <= 0 || !contactRadius.isFinite) {
      return 0;
    }
    final safeContactRadius = max(0.0, contactRadius);
    if (safeContactRadius <= _radiusEpsilon && zoneRadiusOffsets.isZero) {
      final target = targetAt(
        position: position,
        center: center,
        radius: radius,
        mirrorMode: mirrorMode,
        rotationSteps: rotationSteps,
      );
      return target == null ? 0 : maskForTarget(target);
    }

    final normalizedCenter = (position - center) / radius;
    final cx = normalizedCenter.dx;
    final cy = normalizedCenter.dy;
    final radialDist = sqrt(cx * cx + cy * cy);
    final normalizedRadius = safeContactRadius / radius;
    final rotMod = SimaiMirrorUtils.rotationModulo8(rotationSteps);
    final mirrorBits = _mirroredBitMasks[mirrorMode.index * 8 + rotMod];
    var mask = 0;

    // 1. 外圈 24 个扩展/外键环形扇区：极坐标 (r, theta) O(1) 解析求交。
    final aExtRadius = max(0.0, normalizedRadius + zoneRadiusOffsets.a);
    final dRadius = max(
      0.0,
      normalizedRadius +
          dSensorContactRadiusBonusRatio +
          zoneRadiusOffsets.d,
    );
    final maxOuterRadius = max(max(normalizedRadius, aExtRadius), dRadius);
    if (radialDist + maxOuterRadius >=
            touchPanelOuterRadiusRatio - _radiusEpsilon &&
        radialDist - maxOuterRadius <= maximumRadiusRatio + _radiusEpsilon) {
      final angle = atan2(cy, cx);

      // D 外延环（1.125R ~ 1.20R，半角 8°）
      if (radialDist + dRadius >= touchPanelOuterRadiusRatio - _radiusEpsilon &&
          radialDist - dRadius <=
              sensorExtensionOuterRadiusRatio + _radiusEpsilon) {
        final nearestD = _nearestIndex(angle, firstAngleDegrees: -90.0);
        if (dRadius >= touchPanelOuterRadiusRatio) {
          for (var i = 0; i < 8; i++) {
            final dCenter = (-90.0 + i * 45.0) * pi / 180;
            if (_circleIntersectsAnnularSector(
              radialDist,
              angle,
              dRadius,
              touchPanelOuterRadiusRatio,
              sensorExtensionOuterRadiusRatio,
              dCenter,
              _dExtensionHalfAngle,
            )) {
              mask |= mirrorBits[17 + i];
            }
          }
        } else {
          for (var offset = -1; offset <= 1; offset++) {
            final i = (nearestD + offset) & 7;
            final dCenter = (-90.0 + i * 45.0) * pi / 180;
            if (_circleIntersectsAnnularSector(
              radialDist,
              angle,
              dRadius,
              touchPanelOuterRadiusRatio,
              sensorExtensionOuterRadiusRatio,
              dCenter,
              _dExtensionHalfAngle,
            )) {
              mask |= mirrorBits[17 + i];
            }
          }
        }
      }

      // A 外延环（1.125R ~ 1.20R）与外圈物理按键环（1.20R ~ 1.35R），半角 14.5°
      final checkAExt =
          radialDist + aExtRadius >=
              touchPanelOuterRadiusRatio - _radiusEpsilon &&
          radialDist - aExtRadius <=
              sensorExtensionOuterRadiusRatio + _radiusEpsilon;
      final checkOuterBtn =
          radialDist + normalizedRadius >=
              sensorExtensionOuterRadiusRatio - _radiusEpsilon &&
          radialDist - normalizedRadius <= maximumRadiusRatio + _radiusEpsilon;
      if (checkAExt || checkOuterBtn) {
        final nearestA = _nearestIndex(angle, firstAngleDegrees: -67.5);
        if (max(normalizedRadius, aExtRadius) >= touchPanelOuterRadiusRatio) {
          for (var i = 0; i < 8; i++) {
            final aCenter = (-67.5 + i * 45.0) * pi / 180;
            if (checkAExt &&
                _circleIntersectsAnnularSector(
                  radialDist,
                  angle,
                  aExtRadius,
                  touchPanelOuterRadiusRatio,
                  sensorExtensionOuterRadiusRatio,
                  aCenter,
                  _aAndOuterHalfAngle,
                )) {
              mask |= mirrorBits[i];
            }
            if (checkOuterBtn &&
                _circleIntersectsAnnularSector(
                  radialDist,
                  angle,
                  normalizedRadius,
                  sensorExtensionOuterRadiusRatio,
                  maximumRadiusRatio,
                  aCenter,
                  _aAndOuterHalfAngle,
                )) {
              mask |= mirrorBits[outerLaneBitOffset + i];
            }
          }
        } else {
          for (var offset = -1; offset <= 1; offset++) {
            final i = (nearestA + offset) & 7;
            final aCenter = (-67.5 + i * 45.0) * pi / 180;
            if (checkAExt &&
                _circleIntersectsAnnularSector(
                  radialDist,
                  angle,
                  aExtRadius,
                  touchPanelOuterRadiusRatio,
                  sensorExtensionOuterRadiusRatio,
                  aCenter,
                  _aAndOuterHalfAngle,
                )) {
              mask |= mirrorBits[i];
            }
            if (checkOuterBtn &&
                _circleIntersectsAnnularSector(
                  radialDist,
                  angle,
                  normalizedRadius,
                  sensorExtensionOuterRadiusRatio,
                  maximumRadiusRatio,
                  aCenter,
                  _aAndOuterHalfAngle,
                )) {
              mask |= mirrorBits[outerLaneBitOffset + i];
            }
          }
        }
      }
    }

    // 2. 内屏 33 个多边形：按 C / B / E / A+D 四层半径范围剪枝。
    final maxExtraBonus = zoneRadiusOffsets.maxPositive;
    for (var layerIndex = 0; layerIndex < _innerRadialLayers.length; layerIndex++) {
      final layer = _innerRadialLayers[layerIndex];
      final maxReach = normalizedRadius + layer.maxBonus + maxExtraBonus;
      if (radialDist + maxReach < layer.minRadius - _radiusEpsilon ||
          radialDist - maxReach > layer.maxRadius + _radiusEpsilon) {
        continue;
      }
      final polygons = layer.polygons;
      for (var i = 0; i < polygons.length; i++) {
        final region = polygons[i];
        final mappedBit = mirrorBits[region.visualBit];
        if ((mask & mappedBit) != 0) continue;
        final regionRadius = max(
          0.0,
          normalizedRadius +
              region.bonusRadius +
              zoneRadiusOffsets.bonusForGroup(region.group),
        );
        if (cx + regionRadius < region.left ||
            cx - regionRadius > region.right ||
            cy + regionRadius < region.top ||
            cy - regionRadius > region.bottom) {
          continue;
        }
        if (_circleIntersectsPolygon(
          normalizedCenter,
          regionRadius,
          region.polygon,
        )) {
          mask |= mappedBit;
        }
      }
    }

    return mask;
  }

  /// 圆与环形扇区（极坐标解析）的精确相交判定。
  static bool _circleIntersectsAnnularSector(
    double r,
    double theta,
    double circleRadius,
    double innerRadius,
    double outerRadius,
    double centerAngle,
    double halfAngle,
  ) {
    if (r + circleRadius < innerRadius - _radiusEpsilon ||
        r - circleRadius > outerRadius + _radiusEpsilon) {
      return false;
    }
    final angularDiff = _angularDistance(theta, centerAngle);
    if (angularDiff <= halfAngle + _radiusEpsilon) {
      return true;
    }
    final phi = angularDiff - halfAngle;
    final u = r * cos(phi);
    final v = r * sin(phi);
    final clampedX = u < innerRadius
        ? innerRadius
        : (u > outerRadius ? outerRadius : u);
    final dx = u - clampedX;
    return dx * dx + v * v <= circleRadius * circleRadius + _radiusEpsilon;
  }

  /// Returns every input partition intersected by a circular touch contact.
  /// The returned set is deterministic and preserves visual partition order.
  static Set<SimaiGameplayInputTarget> targetsForContactCircle({
    required Offset position,
    required Offset center,
    required double radius,
    required double contactRadius,
    required SimaiMirrorMode mirrorMode,
    int rotationSteps = 0,
    SimaiTouchZoneRadiusOffsets zoneRadiusOffsets =
        SimaiTouchZoneRadiusOffsets.zero,
  }) {
    if (!radius.isFinite || radius <= 0 || !contactRadius.isFinite) {
      return <SimaiGameplayInputTarget>{};
    }
    final safeContactRadius = max(0.0, contactRadius);
    if (safeContactRadius <= _radiusEpsilon && zoneRadiusOffsets.isZero) {
      final target = targetAt(
        position: position,
        center: center,
        radius: radius,
        mirrorMode: mirrorMode,
        rotationSteps: rotationSteps,
      );
      return target == null
          ? <SimaiGameplayInputTarget>{}
          : <SimaiGameplayInputTarget>{target};
    }

    final normalizedCenter = (position - center) / radius;
    final normalizedRadius = safeContactRadius / radius;
    final result = <SimaiGameplayInputTarget>{};
    for (final region in _contactRegions) {
      final regionRadius = max(
        0.0,
        normalizedRadius +
            _contactRadiusBonusRatio(region.visualTarget, zoneRadiusOffsets),
      );
      final bounds = region.bounds;
      if (normalizedCenter.dx + regionRadius < bounds.left ||
          normalizedCenter.dx - regionRadius > bounds.right ||
          normalizedCenter.dy + regionRadius < bounds.top ||
          normalizedCenter.dy - regionRadius > bounds.bottom) {
        continue;
      }
      if (!_circleIntersectsPolygon(
        normalizedCenter,
        regionRadius,
        region.polygon,
      )) {
        continue;
      }
      result.add(
        _mirrorTarget(
          region.visualTarget,
          mirrorMode,
          rotationSteps: rotationSteps,
        ),
      );
    }
    return result;
  }

  static double _contactRadiusBonusRatio(
    SimaiGameplayInputTarget target,
    SimaiTouchZoneRadiusOffsets zoneRadiusOffsets,
  ) => switch (target) {
    SimaiGameplaySensorTarget(:final location) =>
      _sensorBonusForGroup(location.group) +
          zoneRadiusOffsets.bonusForGroup(location.group),
    SimaiGameplayOuterButtonTarget() => 0.0,
  };

  static double _sensorBonusForGroup(NoteGroup group) => switch (group) {
    NoteGroup.bSensor => bSensorContactRadiusBonusRatio,
    NoteGroup.cSensor => cSensorContactRadiusBonusRatio,
    NoteGroup.dSensor => dSensorContactRadiusBonusRatio,
    NoteGroup.eSensor => eSensorContactRadiusBonusRatio,
    NoteGroup.aSensor || NoteGroup.tap => 0.0,
  };

  static List<Offset> _buildSensorCenters() {
    final centers = List<Offset>.filled(sensorCount, Offset.zero);
    for (var i = 0; i < sensorCount; i++) {
      final location = sensorForIndex(i);
      if (location.group == NoteGroup.cSensor) {
        centers[i] = Offset.zero;
        continue;
      }
      final shifted =
          location.group == NoteGroup.aSensor ||
          location.group == NoteGroup.bSensor;
      final radialRatio = switch (location.group) {
        NoteGroup.aSensor => 4.0 / 4.8,
        NoteGroup.bSensor => 2.2 / 4.8,
        NoteGroup.dSensor => 4.1 / 4.8,
        NoteGroup.eSensor => 3.1 / 4.8,
        NoteGroup.cSensor => 0.0,
        NoteGroup.tap => 1.0,
      };
      final angleDegrees = (shifted ? -67.5 : -90.0) + location.index * 45.0;
      final angle = angleDegrees * pi / 180;
      centers[i] = Offset(radialRatio * cos(angle), radialRatio * sin(angle));
    }
    return List<Offset>.unmodifiable(centers);
  }

  static List<List<int>> _buildMirroredBitMasks() {
    final tables = <List<int>>[];
    for (final mode in SimaiMirrorMode.values) {
      for (var rotMod = 0; rotMod < 8; rotMod++) {
        final table = List<int>.filled(outerLaneBitOffset + 8, 0);
        for (var i = 0; i < sensorBitCount; i++) {
          final logical = SimaiMirrorUtils.inverseTransformLocation(
            sensorForIndex(i),
            mode,
            rotationSteps: rotMod > 4 ? rotMod - 8 : rotMod,
          );
          table[i] = 1 << sensorIndex(logical);
        }
        for (var lane = 0; lane < 8; lane++) {
          final logicalLane = SimaiMirrorUtils.inverseTransformTapLane(
            lane,
            mode,
            rotationSteps: rotMod > 4 ? rotMod - 8 : rotMod,
          );
          table[outerLaneBitOffset + lane] =
              1 << (outerLaneBitOffset + logicalLane);
        }
        tables.add(List<int>.unmodifiable(table));
      }
    }
    return List<List<int>>.unmodifiable(tables);
  }

  static List<_SensorRadialLayer> _buildInnerRadialLayers() {
    _SensorRadialLayer buildLayer(List<NoteGroup> groups) {
      final polygons = <_FastSensorPolygon>[];
      var minRadius = double.infinity;
      var maxRadius = 0.0;
      var maxBonus = 0.0;
      for (final group in groups) {
        final bonus = _sensorBonusForGroup(group);
        if (bonus > maxBonus) maxBonus = bonus;
        final count = group == NoteGroup.cSensor ? 1 : 8;
        for (var index = 0; index < count; index++) {
          final location = Location(index, group);
          final bit = sensorIndex(location);
          for (final polygon in normalizedSensorPolygons(location)) {
            polygons.add(
              _FastSensorPolygon(
                visualBit: bit,
                group: group,
                bonusRadius: bonus,
                polygon: polygon,
              ),
            );
            if (_containsPolygon(polygon, Offset.zero)) {
              minRadius = 0.0;
            }
            for (var pIndex = 0; pIndex < polygon.length; pIndex++) {
              final start = polygon[pIndex];
              final end = polygon[(pIndex + 1) % polygon.length];
              final vertexDist = start.distance;
              if (vertexDist > maxRadius) maxRadius = vertexDist;
              if (minRadius > 0.0) {
                final edgeDist = sqrt(
                  _distanceSquaredToSegment(Offset.zero, start, end),
                );
                if (edgeDist < minRadius) minRadius = edgeDist;
              }
            }
          }
        }
      }
      return _SensorRadialLayer(
        minRadius: minRadius.isFinite ? minRadius : 0.0,
        maxRadius: maxRadius,
        maxBonus: maxBonus,
        polygons: List<_FastSensorPolygon>.unmodifiable(polygons),
      );
    }

    return List<_SensorRadialLayer>.unmodifiable(<_SensorRadialLayer>[
      buildLayer(const <NoteGroup>[NoteGroup.cSensor]),
      buildLayer(const <NoteGroup>[NoteGroup.bSensor]),
      buildLayer(const <NoteGroup>[NoteGroup.eSensor]),
      buildLayer(const <NoteGroup>[NoteGroup.aSensor, NoteGroup.dSensor]),
    ]);
  }

  static SimaiGameplayInputTarget _outerRingTargetAt(Offset point) {
    final angle = atan2(point.dy, point.dx);
    final dIndex = _nearestIndex(angle, firstAngleDegrees: -90.0);
    final dCenter = (-90.0 + dIndex * 45.0) * pi / 180;
    if (_angularDistance(angle, dCenter) <= 8.0 * pi / 180 + 1e-12) {
      return SimaiGameplaySensorTarget(Location(dIndex, NoteGroup.dSensor));
    }
    final buttonIndex = _nearestIndex(angle, firstAngleDegrees: -67.5);
    return SimaiGameplayOuterButtonTarget(buttonIndex);
  }

  static List<_NormalizedGameplayInputRegion> _buildContactRegions() {
    final regions = <_NormalizedGameplayInputRegion>[];
    for (final location in allSensors()) {
      for (final polygon in normalizedSensorPolygons(location)) {
        regions.add(
          _NormalizedGameplayInputRegion(
            visualTarget: SimaiGameplaySensorTarget(location),
            polygon: polygon,
          ),
        );
      }
    }

    for (var index = 0; index < 8; index++) {
      final dCenter = (-90.0 + index * 45.0) * pi / 180;
      regions.add(
        _NormalizedGameplayInputRegion(
          visualTarget: SimaiGameplaySensorTarget(
            Location(index, NoteGroup.dSensor),
          ),
          polygon: _annularSectorPolygon(
            innerRadius: touchPanelOuterRadiusRatio,
            outerRadius: sensorExtensionOuterRadiusRatio,
            startAngle: dCenter - 8.0 * pi / 180,
            sweepAngle: 16.0 * pi / 180,
          ),
        ),
      );

      final aCenter = (-67.5 + index * 45.0) * pi / 180;
      regions.add(
        _NormalizedGameplayInputRegion(
          visualTarget: SimaiGameplaySensorTarget(
            Location(index, NoteGroup.aSensor),
          ),
          polygon: _annularSectorPolygon(
            innerRadius: touchPanelOuterRadiusRatio,
            outerRadius: sensorExtensionOuterRadiusRatio,
            startAngle: aCenter - 14.5 * pi / 180,
            sweepAngle: 29.0 * pi / 180,
          ),
        ),
      );
      regions.add(
        _NormalizedGameplayInputRegion(
          visualTarget: SimaiGameplayOuterButtonTarget(index),
          polygon: _annularSectorPolygon(
            innerRadius: sensorExtensionOuterRadiusRatio,
            outerRadius: maximumRadiusRatio,
            startAngle: aCenter - 14.5 * pi / 180,
            sweepAngle: 29.0 * pi / 180,
          ),
        ),
      );
    }
    return List<_NormalizedGameplayInputRegion>.unmodifiable(regions);
  }

  static List<Offset> _annularSectorPolygon({
    required double innerRadius,
    required double outerRadius,
    required double startAngle,
    required double sweepAngle,
  }) {
    const segmentCount = 12;
    final points = <Offset>[];
    for (var segment = 0; segment <= segmentCount; segment++) {
      final angle = startAngle + sweepAngle * segment / segmentCount;
      points.add(Offset(outerRadius * cos(angle), outerRadius * sin(angle)));
    }
    for (var segment = segmentCount; segment >= 0; segment--) {
      final angle = startAngle + sweepAngle * segment / segmentCount;
      points.add(Offset(innerRadius * cos(angle), innerRadius * sin(angle)));
    }
    return List<Offset>.unmodifiable(points);
  }

  static SimaiGameplayInputTarget _mirrorTarget(
    SimaiGameplayInputTarget target,
    SimaiMirrorMode mirrorMode, {
    int rotationSteps = 0,
  }) => switch (target) {
    SimaiGameplayOuterButtonTarget(:final lane) =>
      SimaiGameplayOuterButtonTarget(
        SimaiMirrorUtils.inverseTransformTapLane(
          lane,
          mirrorMode,
          rotationSteps: rotationSteps,
        ),
      ),
    SimaiGameplaySensorTarget(:final location) => SimaiGameplaySensorTarget(
      SimaiMirrorUtils.inverseTransformLocation(
        location,
        mirrorMode,
        rotationSteps: rotationSteps,
      ),
    ),
  };

  static bool _circleIntersectsPolygon(
    Offset circleCenter,
    double circleRadius,
    List<Offset> polygon,
  ) {
    if (_containsPolygon(polygon, circleCenter)) return true;
    final radiusSquared = circleRadius * circleRadius;
    for (var index = 0; index < polygon.length; index++) {
      final start = polygon[index];
      final end = polygon[(index + 1) % polygon.length];
      if ((start - circleCenter).distanceSquared <=
          radiusSquared + _radiusEpsilon) {
        return true;
      }
      if (_distanceSquaredToSegment(circleCenter, start, end) <=
          radiusSquared + _radiusEpsilon) {
        return true;
      }
    }
    return false;
  }

  static double _distanceSquaredToSegment(
    Offset point,
    Offset start,
    Offset end,
  ) {
    final edge = end - start;
    final lengthSquared = edge.distanceSquared;
    if (lengthSquared <= _radiusEpsilon) {
      return (point - start).distanceSquared;
    }
    final relative = point - start;
    final projection =
        (relative.dx * edge.dx + relative.dy * edge.dy) / lengthSquared;
    final clamped = projection.clamp(0.0, 1.0);
    final closest = start + edge * clamped;
    return (point - closest).distanceSquared;
  }

  static int _nearestIndex(double angle, {required double firstAngleDegrees}) {
    final index = ((angle - firstAngleDegrees * pi / 180) / (pi / 4)).round();
    return ((index % 8) + 8) % 8;
  }

  static double _angularDistance(double first, double second) {
    final difference = (first - second).abs() % (2 * pi);
    return min(difference, 2 * pi - difference);
  }

  static Iterable<Location> allSensors() sync* {
    for (final group in const <NoteGroup>[
      NoteGroup.aSensor,
      NoteGroup.bSensor,
    ]) {
      for (var index = 0; index < 8; index++) {
        yield Location(index, group);
      }
    }
    yield Location(0, NoteGroup.cSensor);
    for (final group in const <NoteGroup>[
      NoteGroup.dSensor,
      NoteGroup.eSensor,
    ]) {
      for (var index = 0; index < 8; index++) {
        yield Location(index, group);
      }
    }
  }

  static int sensorIndex(Location location) => switch (location.group) {
    NoteGroup.aSensor => location.index,
    NoteGroup.bSensor => 8 + location.index,
    NoteGroup.cSensor => 16,
    NoteGroup.dSensor => 17 + location.index,
    NoteGroup.eSensor => 25 + location.index,
    NoteGroup.tap => -1,
  };

  static Location sensorForIndex(int index) {
    if (index < 0 || index >= sensorCount) {
      throw RangeError.range(index, 0, sensorCount - 1, 'index');
    }
    if (index < 8) return Location(index, NoteGroup.aSensor);
    if (index < 16) return Location(index - 8, NoteGroup.bSensor);
    if (index == 16) return Location(0, NoteGroup.cSensor);
    if (index < 25) return Location(index - 17, NoteGroup.dSensor);
    return Location(index - 25, NoteGroup.eSensor);
  }

  static Offset normalizedSensorCenter(Location location) {
    final index = sensorIndex(location);
    if (index >= 0) return _sensorCenters[index];
    final angle = (-67.5 + location.index * 45.0) * pi / 180;
    return Offset(cos(angle), sin(angle));
  }

  /// Returns the exact visual polygons used by [sensorForNormalizedPoint], in
  /// chart-radius coordinates. C is represented by its two hardware halves
  /// plus the narrow logical bridge accepted by desktop pointer input.
  static List<List<Offset>> normalizedSensorPolygons(Location location) {
    List<Offset> transform(List<Offset> source, double rotation) => source
        .map((point) => _rotate(point, rotation) * _meshToChartRadius)
        .toList(growable: false);

    return switch (location.group) {
      NoteGroup.aSensor => <List<Offset>>[
        transform(_aPolygon, (location.index * 45.0 - 90.0) * pi / 180),
      ],
      NoteGroup.bSensor => <List<Offset>>[
        transform(_bPolygon, (location.index * 45.0 - 90.0) * pi / 180),
      ],
      NoteGroup.cSensor => <List<Offset>>[
        transform(_cHalfPolygon, 0),
        transform(
          _cHalfPolygon.map((point) => -point).toList(growable: false),
          0,
        ),
        transform(<Offset>[
          Offset(
            -_cHalfPolygon.first.dx,
            _cHalfPolygon.map((point) => point.dy).reduce(min),
          ),
          Offset(
            _cHalfPolygon.first.dx,
            _cHalfPolygon.map((point) => point.dy).reduce(min),
          ),
          Offset(
            _cHalfPolygon.first.dx,
            _cHalfPolygon.map((point) => point.dy).reduce(max),
          ),
          Offset(
            -_cHalfPolygon.first.dx,
            _cHalfPolygon.map((point) => point.dy).reduce(max),
          ),
        ], 0),
      ],
      NoteGroup.dSensor => <List<Offset>>[
        transform(_dPolygon, (location.index * 45.0 - 90.0) * pi / 180),
      ],
      NoteGroup.eSensor => <List<Offset>>[
        transform(_ePolygon, (location.index * 45.0 - 90.0) * pi / 180),
      ],
      NoteGroup.tap => const <List<Offset>>[],
    };
  }

  /// Returns the actual touch-panel partition containing [point]. Unlike
  /// [nearestSensorForNormalizedPoint], gaps between physical panels are not
  /// assigned to a sensor.
  static Location? sensorForNormalizedPoint(Offset point) {
    final raw = point / _meshToChartRadius;

    // C1 and C2 are distinct hardware panels but one logical Simai C sensor.
    // Fill their narrow separator so a point-like desktop pointer behaves like
    // a real touch contact instead of missing exactly at the screen centre.
    if (_containsPolygon(_cHalfPolygon, raw) ||
        _containsPolygon(_cHalfPolygon, -raw) ||
        (raw.dx.abs() <= _cHalfPolygon.first.dx &&
            raw.dy >= _cHalfPolygon.first.dy &&
            raw.dy <= _cHalfPolygon.last.dy)) {
      return Location(0, NoteGroup.cSensor);
    }

    final aIndex = _nearestIndex(
      atan2(point.dy, point.dx),
      firstAngleDegrees: -67.5,
    );
    final abRaw = _rotate(raw, (90.0 - aIndex * 45.0) * pi / 180);
    if (_containsPolygon(_aPolygon, abRaw)) {
      return Location(aIndex, NoteGroup.aSensor);
    }
    if (_containsPolygon(_bPolygon, abRaw)) {
      return Location(aIndex, NoteGroup.bSensor);
    }

    final deIndex = _nearestIndex(
      atan2(point.dy, point.dx),
      firstAngleDegrees: -90.0,
    );
    final deRaw = _rotate(raw, (90.0 - deIndex * 45.0) * pi / 180);
    if (_containsPolygon(_dPolygon, deRaw)) {
      return Location(deIndex, NoteGroup.dSensor);
    }
    if (_containsPolygon(_ePolygon, deRaw)) {
      return Location(deIndex, NoteGroup.eSensor);
    }
    return null;
  }

  static Offset _rotate(Offset point, double radians) {
    final cosine = cos(radians);
    final sine = sin(radians);
    return Offset(
      point.dx * cosine - point.dy * sine,
      point.dx * sine + point.dy * cosine,
    );
  }

  static bool _containsPolygon(List<Offset> polygon, Offset point) {
    var inside = false;
    for (
      var currentIndex = 0, previousIndex = polygon.length - 1;
      currentIndex < polygon.length;
      previousIndex = currentIndex++
    ) {
      final current = polygon[currentIndex];
      final previous = polygon[previousIndex];
      if (_isOnSegment(point, previous, current)) return true;
      final crosses =
          (current.dy > point.dy) != (previous.dy > point.dy) &&
          point.dx <
              (previous.dx - current.dx) *
                      (point.dy - current.dy) /
                      (previous.dy - current.dy) +
                  current.dx;
      if (crosses) inside = !inside;
    }
    return inside;
  }

  static bool _isOnSegment(Offset point, Offset start, Offset end) {
    const epsilon = 1e-9;
    final edgeX = end.dx - start.dx;
    final edgeY = end.dy - start.dy;
    final pointX = point.dx - start.dx;
    final pointY = point.dy - start.dy;
    final cross = edgeX * pointY - edgeY * pointX;
    if (cross.abs() > epsilon) return false;
    final dot = pointX * edgeX + pointY * edgeY;
    if (dot < -epsilon) return false;
    final squaredLength = edgeX * edgeX + edgeY * edgeY;
    return dot <= squaredLength + epsilon;
  }

  static Location nearestSensorForNormalizedPoint(Offset point) {
    var nearestIndex = 0;
    var nearestDistanceSquared = double.infinity;
    final px = point.dx;
    final py = point.dy;
    // 直接查预计算常量表，消除预计算阶段十几万次 cos/sin 重复调用。
    for (var i = 0; i < sensorCount; i++) {
      final center = _sensorCenters[i];
      final dx = px - center.dx;
      final dy = py - center.dy;
      final distanceSquared = dx * dx + dy * dy;
      if (distanceSquared < nearestDistanceSquared - 1e-12) {
        nearestIndex = i;
        nearestDistanceSquared = distanceSquared;
      }
    }
    return sensorForIndex(nearestIndex);
  }

  static Location mirrorLocation(Location location, SimaiMirrorMode mode) {
    return SimaiMirrorUtils.mirrorLocation(location, mode);
  }
}
