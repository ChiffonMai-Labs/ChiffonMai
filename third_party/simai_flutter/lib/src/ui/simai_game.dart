import 'dart:async';
import 'dart:collection';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flame/cache.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_soloud/flutter_soloud.dart';
import '../../simai_flutter.dart';
import 'simai_colors.dart';
import 'components/chart_status_text_component.dart';
import 'components/chart_counter_overlay_component.dart';
import 'components/achievement_rate_component.dart';
import 'components/playback_judgement_component.dart';
import 'rendering/notes_batch_renderer.dart';
import 'utils/custom_file_probe.dart';
import 'utils/note_asset_manager.dart';
import 'rendering/precalc_data.dart';
import 'rendering/precalc_worker.dart';
import 'rendering/chart_runtime_index.dart';
import '../audio/judgement_sound_bank.dart';
import '../audio/soloud_audio_player.dart';
import 'gameplay/gameplay_hud_component.dart';
import 'gameplay/judgement_sprite_store.dart';
import 'note_geometry.dart';

typedef SimaiTextStyleResolver = TextStyle Function(TextStyle style);

/// 正解音/打击音的默认音量倍率（80%），配合峰值顶满 0 dBFS 的默认正解音保留混音余量。
const double simaiDefaultHitSoundVolume = 0.8;

/// 正解音/打击音的最大增益倍率（300%），便于在响度较高的 BGM 中清晰辨识节奏。
const double simaiMaxHitSoundVolume = 3.0;

@visibleForTesting
double hitSoundVoiceGain(int voiceCount, {double baseGain = 0.72}) {
  if (voiceCount <= 0) return 0.0;
  return baseGain / sqrt(voiceCount);
}

@visibleForTesting
bool shouldCompleteAtVisualEnd({required bool hasAudio}) => !hasAudio;

class SimaiGame extends FlameGame with KeyboardEvents {
  /// 默认背景可见不透明度（黑底之上，0.0 为纯黑，1.0 为原亮度）。
  static const double defaultBackgroundOpacity = 0.35;

  final MaiChart chart;
  final bool headlessExport;
  final bool Function()? headlessExportCancelled;
  final SimaiGameplaySession? gameplaySession;
  final TextStyle? displayFont;
  final SimaiTextStyleResolver? textStyleResolver;
  bool isPlaying;
  double chartTime = 0.0;
  double ringApproachTime;
  double touchApproachTime;
  double slideDisplayTiming;
  SimaiAutoPlayMode autoPlayMode;
  int autoPlaySeed;
  SimaiAutoPlayTimeline? _autoPlayTimeline;
  double playbackRate;
  double musicVolume;
  double _hitSoundOffset;
  double hitSoundVolume;
  bool _hitSoundEnabled;
  bool _gameplayAnswerSoundEnabled;
  bool _judgementSoundEnabled;
  SimaiJudgementSoundVolumes judgementSoundVolumes;
  SimaiBackgroundMode backgroundMode;
  double backgroundOpacity;
  SimaiMirrorMode mirrorMode;
  int rotationSteps;
  SimaiSlidePathStyle slidePathStyle;
  double noteAppearRate;
  double tapScale;
  double holdScale;
  double touchScale;
  double slideScale;
  bool displayBreakScore;
  bool rotateSlideStar;
  bool pinkSlideStar;
  bool standardBreakSlide;
  bool hideSlideTrack;
  double? practiceEnd;
  VoidCallback? onPracticeEnd;
  bool hideSlideHead = false;
  SimaiNoteMask noteMask = SimaiNoteMask.none;
  bool highlightExNotes;
  bool showApproachLine;
  bool showHitEffects;
  SimaiHitEffectStyle hitEffectStyle;
  bool showJudgementDisplay;
  SimaiJudgementDisplayMode judgementDisplayMode;
  bool showGameplayInputPartitions;
  SimaiTouchFeedbackLevel gameplayTouchFeedbackLevel;
  SimaiTouchZoneRadiusOffsets gameplayTouchZoneRadiusOffsets;
  bool showGameplayTouchIndicators;
  bool showAchievementRate;
  SimaiCenterDisplayMode centerDisplayMode;
  SimaiCenterDisplayMode topRightDisplayMode;
  SimaiNoteStyle noteStyle;
  SimaiNoteStyle holdStyle;
  SimaiNoteStyle slideStyle;
  SimaiCustomNoteSkin customNoteSkin;
  String? customHitSoundPath;
  SimaiCustomJudgementSounds customJudgementSounds;
  bool showCornerInfo;
  bool showFps;
  bool showDetailedPerformanceInfo;
  bool hasVideoBackground;
  final double chartRadiusRatio;
  final double noteSizeScale;
  final double stageVerticalOffsetRatio;
  final double slideTrackOpacity;
  final bool isPortraitGameplay;
  final SimaiHitErrorBarPosition hitErrorBarPosition;
  final double gameplayContactRadiusRatio;
  final double gameplayContactRadiusScale;
  VoidCallback? onPlaybackCompleted;
  ValueChanged<SimaiGameplayResult>? onGameplayCompleted;
  String? audioAsset;
  String? audioFilePath;
  ImageProvider? backgroundImageProvider;
  late final Stopwatch _monotonicClock;
  late final SoLoudAudioPlayer? _audioPlayer;
  double offset;
  StreamSubscription<SoLoudAudioClockSnapshot>? _clockSubscription;
  bool _audioClockAdvancing = false;
  bool _waitingForAudioStart = false;
  bool _audioLoaded = false;
  bool _isRemoved = false;
  bool _gameplayAudioCompleted = false;
  bool _gameplayCompletionSent = false;
  final SimaiGameplayEventClockMapper _eventClockMapper =
      SimaiGameplayEventClockMapper();
  int _chartAnchorClockUs = 0;
  double _chartAnchorTime = 0.0;
  // 以 41-bit 位掩码维护单指按压状态，触控热路径零集合分配。
  final Map<int, int> _gameplayPointerMasks = <int, int>{};
  final Map<int, int> _gameplayPointerCenterSensors = <int, int>{};
  final Map<int, Offset> _gameplayPointerContacts = <int, Offset>{};
  final Map<int, ({double visualTime, double judgeTime})>
  _gameplayPointerLastTimes = <int, ({double visualTime, double judgeTime})>{};
  bool _pendingSeekReset = false;
  bool _isSeeking = false;
  int _seekGeneration = 0;
  String _debugLastSeekReason = '';
  double _debugNextLogTime = 0.0;
  int _debugSeekCalls = 0;
  int _debugSeekResetsConsumed = 0;
  int _debugResizeCalls = 0;
  int _debugNotesAdded = 0;
  int _debugNotesRemoved = 0;
  int _debugAudioUpdates = 0;
  int _audioPositionUpdateCount = 0;
  int _debugAudioPosJumps = 0;
  int? _debugLastAudioPosMs;
  double _debugMaxAbsAudioError = 0.0;
  double _debugMaxAbsCorrection = 0.0;
  int _debugSfxPlayCalls = 0;
  int _debugSfxPoolPlays = 0;
  int _debugSfxFallbackPlays = 0;
  int _debugSfxPlayDrops = 0;
  int _debugFrameCount = 0;
  int _debugJank16Count = 0;
  int _debugJank32Count = 0;
  double _debugFrameTimeTotalMs = 0.0;
  double _debugMaxFrameTimeMs = 0.0;
  int _debugRenderCount = 0;
  double _debugRenderTimeTotalMs = 0.0;
  double _debugMaxRenderTimeMs = 0.0;
  int _debugVisibleCollections = 0;
  int _debugBatchedSprites = 0;
  int _debugBatchFlushes = 0;
  final List<double> _debugGameplayInputTimesMs = <double>[];
  double gameplayInputP95Ms = 0.0;
  double gameplayInputMaxMs = 0.0;
  final Stopwatch _cadenceClock = Stopwatch()..start();
  int _cadenceWindowStartUs = 0;
  int _cadenceLastRenderUs = 0;
  int _cadenceFrames = 0;
  int _cadenceFrozenFrames = 0;
  double? _cadenceLastChartTime;
  final List<double> _cadenceIntervalsMs = <double>[];
  final List<double> _cadenceMotionStepsMs = <double>[];
  double measuredFps = 0.0;
  double frameIntervalP95Ms = 0.0;
  double motionStepP95Ms = 0.0;
  double frozenFrameRatio = 0.0;
  int _debugPrecalcCompleted = 0;
  late final int _debugPrecalcTotal = chart.noteCollections.fold<int>(
    0,
    (total, collection) =>
        total +
        collection.fold<int>(0, (sum, note) => sum + note.slidePaths.length),
  );

  SoLoudAudioClockSnapshot? _audioClockSnapshot;
  bool isResourcesLoaded = false;

  PrecalcChartData precalcData = PrecalcChartData();
  late final ChartRuntimeIndex runtimeIndex = ChartRuntimeIndex.build(chart);
  late final double _contentDuration = computeChartContentEndTime(chart);
  late final double _visualDuration = _computeVisualDuration();

  static const double _hitSoundBaseOffsetSeconds = 0.0;
  static const double _sfxLookaheadSeconds = 0.080;
  static const double _sfxMaxLateSeconds = 0.045;
  List<int> _sfxEventTimesMs = const [];
  int _sfxEventIndex = 0;
  int _lastSfxCheckTimeMs = 0;
  List<_ScheduledJudgeSfxEvent> _judgeSfxEvents = const [];
  int _judgeSfxEventIndex = 0;
  int _lastJudgeSfxCheckTimeMs = 0;
  int _playedGameplayFeedbackCursor = 0;
  int _playedGameplaySlideStartCursor = 0;
  SimaiJudgementSoundBank? _judgeSoundBank;
  SoLoud get _soloud => SoLoud.instance;
  AudioSource? _sfxSource;
  int _sfxLoadGeneration = 0;
  final Queue<SoundHandle> _sfxVoices = Queue<SoundHandle>();
  // 预调度正解音与即时打击音分轨维护单通道句柄，避免按击即时音误停尚未起播的未来正解音。
  ({SoundHandle handle, Duration? scheduledAt})? _latestScheduledSfxVoice;
  SoundHandle? _latestImmediateSfxVoice;
  int _lastDaHitUs = -1000000;
  static const int _maxSfxVoices = 24;

  late final NoteAssetManager noteAssets;
  late final ({bool straight, bool circle, bool fan}) _chartSlideShapes =
      _scanChartSlideShapes(chart);
  late final SimaiJudgementSpriteStore judgementSprites =
      SimaiJudgementSpriteStore(onSpritesUpdated: _onJudgementSpritesUpdated);
  Future<void>? _judgementSpriteLoadTask;
  double noteScale = 1.0;
  double get tapNoteScale => noteScale * tapScale;
  double get holdNoteScale => noteScale * holdScale;
  double get touchNoteScale => noteScale * touchScale;
  double get slideNoteScale => noteScale * slideScale;
  double chartRadius = 0.0;
  Offset chartCenter = Offset.zero;
  Vector2? _lastGameSize;

  SimaiGame({
    required this.chart,
    this.headlessExport = false,
    this.headlessExportCancelled,
    this.gameplaySession,
    this.displayFont,
    this.textStyleResolver,
    this.isPlaying = false,
    this.ringApproachTime = NoteMotion.defaultApproachTime,
    this.touchApproachTime =
        NoteMotion.defaultApproachTime * NoteMotion.touchApproachMultiplier,
    double slideDisplayTiming = 0.0,
    this.autoPlayMode = SimaiAutoPlayMode.allCriticalPerfect,
    this.autoPlaySeed = 0,
    this.playbackRate = 1.0,
    this.musicVolume = 0.5,
    double hitSoundOffset = 0.0,
    double hitSoundVolume = simaiDefaultHitSoundVolume,
    bool hitSoundEnabled = true,
    bool gameplayAnswerSoundEnabled = true,
    bool judgementSoundEnabled = true,
    this.judgementSoundVolumes = SimaiJudgementSoundVolumes.defaults,
    this.backgroundMode = SimaiBackgroundMode.judgeLine,
    double backgroundOpacity = defaultBackgroundOpacity,
    this.mirrorMode = SimaiMirrorMode.none,
    int rotationSteps = 0,
    this.slidePathStyle = SimaiSlidePathStyle.classic,
    double noteAppearRate = NoteMotion.defaultNoteAppearRate,
    double tapScale = 1.0,
    double holdScale = 1.0,
    double touchScale = 1.0,
    double slideScale = 1.0,
    this.displayBreakScore = false,
    this.rotateSlideStar = true,
    this.pinkSlideStar = false,
    this.standardBreakSlide = false,
    this.hideSlideTrack = false,
    this.highlightExNotes = false,
    this.showApproachLine = true,
    this.showHitEffects = true,
    this.hitEffectStyle = SimaiHitEffectStyle.ring,
    this.showJudgementDisplay = false,
    this.judgementDisplayMode = SimaiJudgementDisplayMode.twoB,
    this.showGameplayInputPartitions = false,
    this.gameplayTouchFeedbackLevel = SimaiTouchFeedbackLevel.all,
    SimaiTouchZoneRadiusOffsets gameplayTouchZoneRadiusOffsets =
        SimaiTouchZoneRadiusOffsets.zero,
    this.showGameplayTouchIndicators = true,
    this.showAchievementRate = true,
    this.centerDisplayMode = SimaiCenterDisplayMode.achievementAdd,
    this.topRightDisplayMode = SimaiCenterDisplayMode.combo,
    this.noteStyle = SimaiNoteStyle.simple,
    SimaiNoteStyle? holdStyle,
    SimaiNoteStyle? slideStyle,
    this.customNoteSkin = SimaiCustomNoteSkin.empty,
    this.customHitSoundPath,
    this.customJudgementSounds = SimaiCustomJudgementSounds.empty,
    this.showCornerInfo = true,
    this.showFps = true,
    this.showDetailedPerformanceInfo = false,
    this.hasVideoBackground = false,
    this.chartRadiusRatio = 0.85,
    double noteSizeScale = 1.0,
    double stageVerticalOffsetRatio = 0.0,
    double slideTrackOpacity = 1.0,
    this.isPortraitGameplay = false,
    this.hitErrorBarPosition = SimaiHitErrorBarPosition.bottom,
    this.gameplayContactRadiusRatio =
        SimaiGameplayInputMapper.defaultContactRadiusRatio,
    this.gameplayContactRadiusScale = 1.0,
    this.onPlaybackCompleted,
    this.onGameplayCompleted,
    this.audioAsset,
    this.audioFilePath,
    this.backgroundImageProvider,
    double initialChartTime = 0.0,
    this.offset = 0.0,
  }) : rotationSteps = SimaiMirrorUtils.normalizeRotationSteps(rotationSteps),
       noteAppearRate = NoteMotion.normalizeNoteAppearRate(noteAppearRate),
       tapScale = NoteMotion.normalizeTypeScale(tapScale),
       holdScale = NoteMotion.normalizeTypeScale(holdScale),
       touchScale = NoteMotion.normalizeTypeScale(touchScale),
       slideScale = NoteMotion.normalizeTypeScale(slideScale),
       gameplayTouchZoneRadiusOffsets =
           gameplayTouchZoneRadiusOffsets.normalized(),
       slideDisplayTiming = NoteMotion.normalizeSlideDisplayTiming(
         slideDisplayTiming,
       ),
       holdStyle = SimaiNoteStyle.normalizeForHold(
         holdStyle ?? SimaiNoteStyle.simple,
       ),
       slideStyle = SimaiNoteStyle.normalizeForSlide(
         slideStyle ?? SimaiNoteStyle.simple,
       ),
       assert(
         audioAsset == null || audioFilePath == null,
         'audioAsset and audioFilePath cannot both be set.',
       ),
       assert(
         chartRadiusRatio > 0 && chartRadiusRatio <= 1,
         'chartRadiusRatio must be within (0, 1].',
       ),
       noteSizeScale = (noteSizeScale.isFinite ? noteSizeScale : 1.0)
           .clamp(0.8, 1.2)
           .toDouble(),
       stageVerticalOffsetRatio =
           (stageVerticalOffsetRatio.isFinite ? stageVerticalOffsetRatio : 0.0)
               .clamp(-0.10, 0.10)
               .toDouble(),
       slideTrackOpacity = (slideTrackOpacity.isFinite ? slideTrackOpacity : 1.0)
           .clamp(0.3, 1.0)
           .toDouble(),
       assert(
         gameplayContactRadiusRatio.isFinite && gameplayContactRadiusRatio >= 0,
         'gameplayContactRadiusRatio must be finite and non-negative.',
       ),
       assert(
         gameplayContactRadiusScale.isFinite && gameplayContactRadiusScale > 0,
         'gameplayContactRadiusScale must be finite and positive.',
       ),
       chartTime = initialChartTime,
       hitSoundVolume = (hitSoundVolume.isFinite ? hitSoundVolume : simaiDefaultHitSoundVolume)
           .clamp(0.0, simaiMaxHitSoundVolume)
           .toDouble(),
       backgroundOpacity =
           (backgroundOpacity.isFinite
                   ? backgroundOpacity
                   : defaultBackgroundOpacity)
               .clamp(0.0, 1.0)
               .toDouble(),
       _hitSoundOffset = hitSoundOffset.isFinite ? hitSoundOffset : 0.0,
       _hitSoundEnabled = hitSoundEnabled,
       _gameplayAnswerSoundEnabled = gameplayAnswerSoundEnabled,
       _judgementSoundEnabled = judgementSoundEnabled {
    _monotonicClock = Stopwatch()..start();
    _audioPlayer = headlessExport ? null : SoLoudAudioPlayer(clock: _monotonicClock);
    _chartAnchorClockUs = _monotonicClock.elapsedMicroseconds;
    _chartAnchorTime = chartTime;
    // This package can host more than one player at a time. Keep Flame's image
    // ownership local to this game instead of using the process-wide cache.
    images = Images(prefix: 'assets/');
    noteAssets = NoteAssetManager(images: images);
    if (headlessExport) {
      measuredFps = 60.0;
      frameIntervalP95Ms = 1000.0 / 60.0;
      motionStepP95Ms = 1000.0 / 60.0;
      frozenFrameRatio = 0.0;
    }
    if (!isPlaying) {
      pauseEngine();
    }
  }

  /// Flame 1.37.0 在未混入 KeyboardEvents 时会默认吞掉所有硬件按键事件，
  /// 显式放行以保留系统的音量键与返回键/返回手势。
  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) => KeyEventResult.ignored;

  bool get _hasAudio => audioAsset != null || audioFilePath != null;

  /// 预览态受 hitSoundEnabled 控制；游玩态受预调度正解音开关控制。
  bool get _shouldPlayScheduledSfx =>
      gameplaySession == null ? _hitSoundEnabled : _gameplayAnswerSoundEnabled;

  /// 移动端按物理接触半径兜底并结合用户灵敏度倍率，同步用于触控判定与触摸指示圆绘制。
  double get _effectiveGameplayContactRadius {
    if (chartRadius <= 0 || gameplayContactRadiusRatio <= 0) return 0.0;
    final maxRadius = chartRadius * 0.35;
    final minRadius = min(16.0, maxRadius);
    final baseRadius = max(chartRadius * 0.125, 22.0)
        .clamp(minRadius, maxRadius)
        .toDouble();
    return baseRadius * gameplayContactRadiusScale;
  }

  bool get hitSoundEnabled => _hitSoundEnabled;
  set hitSoundEnabled(bool value) {
    if (_hitSoundEnabled == value) return;
    _hitSoundEnabled = value;
    if (!value && !_shouldPlayScheduledSfx) {
      _stopSfxVoices();
    }
    _resyncSfxPosition();
  }

  bool get gameplayAnswerSoundEnabled => _gameplayAnswerSoundEnabled;
  set gameplayAnswerSoundEnabled(bool value) {
    if (_gameplayAnswerSoundEnabled == value) return;
    _gameplayAnswerSoundEnabled = value;
    if (!_shouldPlayScheduledSfx) {
      _stopSfxVoices();
    }
    _resyncSfxPosition();
  }

  double get hitSoundOffset => _hitSoundOffset;
  set hitSoundOffset(double value) {
    final safe = value.isFinite ? value : 0.0;
    if (_hitSoundOffset == safe) return;
    _hitSoundOffset = safe;
    _stopSfxVoices();
    _resyncSfxPosition();
    _judgeSoundBank?.stopVoices();
    _resyncJudgeSfxPosition();
  }

  bool get judgementSoundEnabled => _judgementSoundEnabled;
  set judgementSoundEnabled(bool value) {
    if (_judgementSoundEnabled == value) return;
    _judgementSoundEnabled = value;
    if (!value) {
      _judgeSoundBank?.stopVoices();
    } else if (!headlessExport && !_isRemoved) {
      unawaited(
        (_judgeSoundBank ??= SimaiJudgementSoundBank(
          soloud: _soloud,
          customSounds: customJudgementSounds,
        )).ensureLoaded(),
      );
      if (gameplaySession != null) {
        _playedGameplayFeedbackCursor = gameplaySession!.feedbackTotalCount;
        _playedGameplaySlideStartCursor =
            gameplaySession!.slideStartEventCount;
      } else {
        _resyncJudgeSfxPosition();
      }
    }
  }

  void setCustomJudgementSounds(SimaiCustomJudgementSounds sounds) {
    if (customJudgementSounds == sounds) return;
    customJudgementSounds = sounds;
    if (!headlessExport && !_isRemoved && _judgeSoundBank != null) {
      unawaited(_judgeSoundBank!.setCustomSounds(sounds));
    }
  }

  void setJudgementSoundVolumes(SimaiJudgementSoundVolumes volumes) {
    if (judgementSoundVolumes == volumes) return;
    judgementSoundVolumes = volumes;
  }

  TextStyle withDisplayFont(TextStyle style) {
    if (textStyleResolver != null) return textStyleResolver!(style);
    if (displayFont == null) return style;
    return style.copyWith(
      fontFamily: displayFont!.fontFamily,
      fontFamilyFallback: displayFont!.fontFamilyFallback,
    );
  }

  double get _effectiveHitSoundOffsetSeconds =>
      _hitSoundBaseOffsetSeconds + _hitSoundOffset;

  late final JudgeBackgroundComponent _backgroundComponent;
  late final NotesLayerComponent _notesComponent;
  ChartStatusTextComponent? _statusTextComponent;
  bool _backgroundReady = false;
  bool _notesReady = false;

  void refreshStatusText() => _statusTextComponent?.refreshNow();

  @override
  void onGameResize(Vector2 size) {
    // 尺寸未实质变化时直接跳过，避免无谓触发图集重建与子组件重算。
    if (_lastGameSize != null && (_lastGameSize! - size).length < 0.5) {
      return;
    }
    _lastGameSize = size.clone();
    if (gameplaySession == null) {
      chartCenter = Offset(size.x / 2, size.y / 2);
      chartRadius = min(size.x, size.y) / 2 * chartRadiusRatio;
      noteScale = chartRadius / 300.0;
    } else {
      final double topReserve = isPortraitGameplay ? 138.0 : 0.0;
      final double bottomReserve =
          hitErrorBarPosition == SimaiHitErrorBarPosition.bottom ? 24.0 : 0.0;
      final double availH = max(80.0, size.y - topReserve - bottomReserve);
      final double availW = size.x;
      // 三种误差条位置均尊重用户设置的盘面比例，仅保留必要边界约束。
      final double effectiveRatio =
          chartRadiusRatio.clamp(0.75, 0.97).toDouble();
      chartRadius = min(availW, availH) / 2 * effectiveRatio;
      double cy = topReserve + availH / 2 + stageVerticalOffsetRatio * size.y;
      final double minCy = topReserve + chartRadius + 4.0;
      final double maxCy = size.y - bottomReserve - chartRadius - 4.0;
      if (maxCy >= minCy) {
        cy = cy.clamp(minCy, maxCy).toDouble();
      }
      chartCenter = Offset(size.x / 2, cy);
      noteScale = (chartRadius / 300.0) * noteSizeScale;
    }
    super.onGameResize(size);

    // 异步重建与缩放比例/音符样式相关的图集
    _scheduleNoteAssetsRebuild();
  }

  Future<void> _scheduleNoteAssetsRebuild() {
    if (noteScale <= 0 || !noteScale.isFinite) return Future<void>.value();
    final int rebuildGeneration = ++_assetRebuildGeneration;
    final targetScale = noteScale;
    final targetStyle = noteStyle;
    final targetHoldStyle = holdStyle;
    final targetSlideStyle = slideStyle;
    final targetCustomSkin = customNoteSkin;
    final previousTask = _assetRebuildTask;
    // 同步登记完整 Future，避免调用方在 microtask 尚未运行前 await 到旧任务或 null。
    final task = () async {
      if (previousTask != null) {
        try {
          await previousTask;
        } catch (_) {}
      }
      if (_isRemoved || rebuildGeneration != _assetRebuildGeneration) return;
      await noteAssets.rebuild(
        targetScale,
        noteStyle: targetStyle,
        holdStyle: targetHoldStyle,
        slideStyle: targetSlideStyle,
        customSkin: targetCustomSkin,
        onBeforeAtlasSwap: () {
          if (_notesReady) {
            _notesComponent.invalidate();
          }
        },
      );
      if (_isRemoved || rebuildGeneration != _assetRebuildGeneration) return;
      invalidateNotes(resetWindow: true);
      if (!isPlaying && !headlessExport) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_isRemoved || rebuildGeneration != _assetRebuildGeneration) {
            return;
          }
          if (_notesReady) {
            _notesComponent.invalidate();
          }
          _requestPausedFrameIfAttached();
        });
      }
    }();
    _assetRebuildTask = task;
    return task;
  }

  Future<void> waitForNoteAssetsReady() =>
      _assetRebuildTask ?? Future<void>.value();

  void setNoteStyle(SimaiNoteStyle style) {
    if (noteStyle == style) return;
    noteStyle = style;
    unawaited(_scheduleNoteAssetsRebuild());
  }

  void setHoldStyle(SimaiNoteStyle style) {
    final normalized = SimaiNoteStyle.normalizeForHold(style);
    if (holdStyle == normalized) return;
    holdStyle = normalized;
    unawaited(_scheduleNoteAssetsRebuild());
  }

  /// 切换长条样式并等待资源加载与图集重建完成（供无头预览与视频导出同步使用）。
  Future<void> setHoldStyleAsync(SimaiNoteStyle style) async {
    final normalized = SimaiNoteStyle.normalizeForHold(style);
    if (holdStyle == normalized) {
      await _assetRebuildTask;
      return;
    }
    holdStyle = normalized;
    await _scheduleNoteAssetsRebuild();
  }

  void setSlideStyle(SimaiNoteStyle style) {
    final normalized = SimaiNoteStyle.normalizeForSlide(style);
    if (slideStyle == normalized) return;
    slideStyle = normalized;
    unawaited(_scheduleNoteAssetsRebuild());
  }

  /// 切换 SLIDE 头部样式并等待资源加载与图集重建完成（供无头预览与视频导出同步使用）。
  Future<void> setSlideStyleAsync(SimaiNoteStyle style) async {
    final normalized = SimaiNoteStyle.normalizeForSlide(style);
    if (slideStyle == normalized) {
      await _assetRebuildTask;
      return;
    }
    slideStyle = normalized;
    await _scheduleNoteAssetsRebuild();
  }

  void setHitEffectStyle(SimaiHitEffectStyle style) {
    if (hitEffectStyle == style) return;
    hitEffectStyle = style;
    invalidateNotes();
  }

  /// 切换打击特效样式（供无头预览与视频导出同步使用）。
  Future<void> setHitEffectStyleAsync(SimaiHitEffectStyle style) async {
    if (hitEffectStyle == style) {
      await _assetRebuildTask;
      return;
    }
    hitEffectStyle = style;
    invalidateNotes();
  }

  void _onJudgementSpritesUpdated() {
    if (!_isRemoved && !isPlaying && !headlessExport) {
      _requestPausedFrameIfAttached();
    }
  }

  static ({bool straight, bool circle, bool fan}) _scanChartSlideShapes(
    MaiChart chart,
  ) {
    bool straight = false;
    bool circle = false;
    bool fan = false;
    for (final collection in chart.noteCollections) {
      for (final note in collection) {
        for (final slidePath in note.slidePaths) {
          if (slidePath.segments.isEmpty) {
            straight = true;
            continue;
          }
          final lastType = slidePath.segments.last.slideType;
          switch (lastType) {
            case SlideType.fan:
              fan = true;
            case SlideType.ringCw:
            case SlideType.ringCcw:
              circle = true;
            default:
              straight = true;
          }
        }
      }
    }
    return (straight: straight, circle: circle, fan: fan);
  }

  /// 按当前开关与判定表示模式加载官方判定贴图，关闭时释放 GPU 纹理。
  Future<void> ensureJudgementSpritesLoaded() async {
    if (_isRemoved) return;
    final bool active = showJudgementDisplay || gameplaySession != null;
    if (!active) {
      judgementSprites.clear();
      return;
    }
    final mode = gameplaySession?.settings.judgementDisplayMode ??
        judgementDisplayMode;
    final task = judgementSprites.ensureLoadedFor(
      mode,
      hasStraightSlide: _chartSlideShapes.straight,
      hasCircleSlide: _chartSlideShapes.circle,
      hasFanSlide: _chartSlideShapes.fan,
    );
    _judgementSpriteLoadTask = task;
    await task;
    if (identical(_judgementSpriteLoadTask, task)) {
      _judgementSpriteLoadTask = null;
    }
    _onJudgementSpritesUpdated();
  }

  void setShowJudgementDisplay(bool value) {
    if (showJudgementDisplay == value) return;
    showJudgementDisplay = value;
    unawaited(ensureJudgementSpritesLoaded());
  }

  Future<void> setShowJudgementDisplayAsync(bool value) async {
    if (showJudgementDisplay == value) {
      await _judgementSpriteLoadTask;
      if (!value && gameplaySession == null) {
        judgementSprites.clear();
      }
      return;
    }
    showJudgementDisplay = value;
    await ensureJudgementSpritesLoaded();
  }

  void setJudgementDisplayMode(SimaiJudgementDisplayMode mode) {
    if (judgementDisplayMode == mode) return;
    judgementDisplayMode = mode;
    unawaited(ensureJudgementSpritesLoaded());
  }

  Future<void> setJudgementDisplayModeAsync(
    SimaiJudgementDisplayMode mode,
  ) async {
    if (judgementDisplayMode == mode) {
      await _judgementSpriteLoadTask;
      return;
    }
    judgementDisplayMode = mode;
    await ensureJudgementSpritesLoaded();
  }

  void setCustomNoteSkin(SimaiCustomNoteSkin skin) {
    if (customNoteSkin == skin) return;
    customNoteSkin = skin;
    unawaited(_scheduleNoteAssetsRebuild());
  }

  Future<void> setCustomNoteSkinAsync(SimaiCustomNoteSkin skin) async {
    if (customNoteSkin == skin) {
      await _assetRebuildTask;
      return;
    }
    customNoteSkin = skin;
    await _scheduleNoteAssetsRebuild();
  }

  void setCustomHitSoundPath(String? path) {
    final normalized = (path != null && path.trim().isNotEmpty)
        ? path.trim()
        : null;
    if (customHitSoundPath == normalized) return;
    customHitSoundPath = normalized;
    if (!headlessExport && !_isRemoved) {
      unawaited(_reloadHitSoundSource());
    }
  }

  /// 当前模拟游玩判定时间线（按需构建并缓存，供判定表示、击打特效与达成率共用）。
  SimaiAutoPlayTimeline get autoPlayTimeline =>
      _autoPlayTimeline ??= SimaiAutoPlayTimeline.build(
        chart,
        autoPlayMode,
        seed: autoPlaySeed,
      );

  void setSlideDisplayTiming(double value) {
    final normalized = NoteMotion.normalizeSlideDisplayTiming(value);
    if (slideDisplayTiming == normalized) return;
    slideDisplayTiming = normalized;
    invalidateNotes(resetWindow: true);
  }

  void setAutoPlayMode(SimaiAutoPlayMode mode) {
    if (autoPlayMode == mode) return;
    autoPlayMode = mode;
    _autoPlayTimeline = null;
    if (!headlessExport && gameplaySession == null) {
      _rebuildJudgeSfxEvents();
    }
    invalidateNotes();
  }

  /// 更新随机判定种子并重建模拟游玩判定时间线。
  void setAutoPlaySeed(int seed) {
    if (autoPlaySeed == seed) return;
    autoPlaySeed = seed;
    _autoPlayTimeline = null;
    if (!headlessExport && gameplaySession == null) {
      _rebuildJudgeSfxEvents();
    }
    invalidateNotes();
  }

  /// 切换音符样式并等待精灵图集重新烘焙完成（供无头预览与视频导出同步使用）。
  Future<void> setNoteStyleAsync(SimaiNoteStyle style) async {
    if (noteStyle == style) {
      await _assetRebuildTask;
      return;
    }
    noteStyle = style;
    await _scheduleNoteAssetsRebuild();
  }

  int _assetRebuildGeneration = 0;
  Future<void>? _assetRebuildTask;

  @override
  Future<void> onLoad() async {
    ui.Image? sensorImage;
    // 游玩态不显示底图 sensor.webp，跳过解码与显存占用。
    if (gameplaySession == null) {
      try {
        sensorImage = await images.load('sensor.webp', package: 'simai_flutter');
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Sensor image load failed: $e');
        }
      }
    }

    _backgroundComponent = JudgeBackgroundComponent(
      game: this,
      backgroundImageProvider: backgroundImageProvider,
      sensorImage: sensorImage,
    );
    _backgroundReady = true;
    _backgroundComponent.priority = -1;
    add(_backgroundComponent);
    if (backgroundMode.isThemedOutline) {
      unawaited(_backgroundComponent.ensureOutlineLoaded(backgroundMode));
    }

    _notesComponent = NotesLayerComponent(game: this);
    _notesReady = true;
    _notesComponent.priority = 1;
    add(_notesComponent);
    // Headless export advances by assigning an absolute chart time for every
    // frame while the game itself remains logically paused. A paused-layer
    // snapshot would therefore freeze the first rendered Note frame (often an
    // empty one) for the entire preview/export.
    _notesComponent.setSnapshotEnabled(!isPlaying && !headlessExport);

    if (!headlessExport) {
      final audioPlayer = _audioPlayer;
      if (audioPlayer != null) {
        _clockSubscription = audioPlayer.snapshots.listen((snapshot) {
          _debugAudioUpdates++;
          _audioPositionUpdateCount++;
          if (_isSeeking) return;
          final int ms = snapshot.position.inMilliseconds;

          final int? lastMs = _debugLastAudioPosMs;
          if (lastMs != null && (ms - lastMs).abs() > 500) {
            _debugAudioPosJumps++;
          }
          _debugLastAudioPosMs = ms;
          _audioClockSnapshot = snapshot;
          _audioClockAdvancing = snapshot.isAdvancing;
          if (snapshot.state == SoLoudAudioState.completed && isPlaying) {
            if (gameplaySession != null) {
              _gameplayAudioCompleted = true;
              _audioClockAdvancing = false;
              _audioClockSnapshot = null;
              _anchorChartClock();
            } else {
              setPlaying(false);
              onPlaybackCompleted?.call();
            }
          } else if (snapshot.state == SoLoudAudioState.error && isPlaying) {
            if (gameplaySession != null) {
              _gameplayAudioCompleted = true;
              _audioClockAdvancing = false;
              _audioClockSnapshot = null;
              _anchorChartClock();
            } else {
              setPlaying(false);
              onPlaybackCompleted?.call();
            }
          }
        });
      }

      await _reloadHitSoundSource();
      _rebuildSfxEventTimes();
      if (gameplaySession == null) {
        _rebuildJudgeSfxEvents();
      } else {
        _playedGameplayFeedbackCursor = gameplaySession!.feedbackTotalCount;
        _playedGameplaySlideStartCursor =
            gameplaySession!.slideStartEventCount;
      }
      if (_judgementSoundEnabled) {
        unawaited(
          (_judgeSoundBank ??= SimaiJudgementSoundBank(
            soloud: _soloud,
            customSounds: customJudgementSounds,
          )).ensureLoaded(),
        );
      }

      if (_hasAudio && audioPlayer != null) {
        try {
          if (audioFilePath != null) {
            await audioPlayer.loadFile(audioFilePath!);
          } else {
            await audioPlayer.loadAsset(audioAsset!);
          }
          _audioLoaded = true;
          await audioPlayer.setVolume(musicVolume);
          await audioPlayer.setRate(playbackRate);
          if (!_isRemoved && !isPlaying) {
            audioPlayer.prepareFirstBeat();
          }
          // 处于前奏区（chartTime < offset）时延后起播，防止开局前跳。
          if (isPlaying) {
            if (chartTime < offset) {
              _waitingForAudioStart = true;
            } else {
              _waitingForAudioStart = false;
              _startAudioPlayback(audioPlayer);
            }
          }
        } catch (e) {
          debugPrint("Error loading audio source: $e");
          // 音乐时钟不可用时必须报告加载失败，不能继续等待时钟推进。
          rethrow;
        }
      }
    }

    if (gameplaySession == null) {
      final achievementIndex = CriticalAchievementIndex.build(chart);
      final counterIndex = ChartCounterIndex.build(chart);
      add(
        AchievementRateComponent(
          achievementIndex,
          comboAt: counterIndex.comboAt,
        )..priority = 0,
      );
      _statusTextComponent = ChartStatusTextComponent();
      add(_statusTextComponent!);
      add(
        ChartCounterOverlayComponent(
          counterIndex,
          achievementIndex: achievementIndex,
        )..priority = 2,
      );
      add(PlaybackJudgementComponent()..priority = 3);
    } else {
      add(GameplayHudComponent(gameplaySession!)..priority = 3);
    }

    await _startPrecalculation();
    final session = gameplaySession;
    if (session != null && !session.isPrepared) {
      session.installSlideData(<String, SimaiGameplaySlideData>{
        for (final entry in precalcData.slides.entries)
          entry.key: entry.value.gameplay,
      });
    }
    // onGameResize schedules the scale-dependent image cache asynchronously.
    // Let that task register, then wait for it before exposing the first frame.
    await Future<void>.delayed(Duration.zero);
    await _assetRebuildTask;
    await ensureJudgementSpritesLoaded();
    if (_backgroundReady && backgroundMode.isThemedOutline) {
      await _backgroundComponent.ensureOutlineLoaded(backgroundMode);
    }
    isResourcesLoaded = true;
    invalidateNotes(resetWindow: true);
    if (!headlessExport) {
      _requestPausedFrame();
    }
  }

  /// Initializes this game without attaching a [GameWidget]. This is used by
  /// the video exporter so the existing Flame renderer remains the single
  /// source of truth for live playback and encoded frames.
  Future<void> prepareHeadlessExport(
    Vector2 exportSize, {
    double initialStepDelta = 1 / 60,
  }) async {
    if (!headlessExport) {
      throw StateError('prepareHeadlessExport requires headlessExport=true');
    }
    onGameResize(exportSize);
    // These lifecycle methods are public for Flame's embedding layer. Calling
    // them here gives headless export the same load/mount ordering as a widget.
    // ignore: invalid_use_of_internal_member
    await load();
    // ignore: invalid_use_of_internal_member
    mount();
    await ready();
    await _assetRebuildTask;
    await ensureJudgementSpritesLoaded();
    await _backgroundComponent.waitUntilResolved();
    updateExportTime(chartTime, resetWindow: true, dt: initialStepDelta);
  }

  void updateExportTime(
    double time, {
    bool resetWindow = false,
    double dt = 1 / 60,
  }) {
    if (!headlessExport) {
      throw StateError('updateExportTime requires headlessExport=true');
    }
    final safeDt = (dt.isFinite && dt > 0) ? dt : 1 / 60;
    measuredFps = 1.0 / safeDt;
    frameIntervalP95Ms = safeDt * 1000.0;
    motionStepP95Ms = safeDt * 1000.0;
    chartTime = time;
    if (resetWindow) {
      _pendingSeekReset = true;
      _notesComponent.invalidate(resetWindow: true);
    }
    super.update(safeDt);
  }

  void disposeHeadlessExport() {
    if (!headlessExport) return;
    // ignore: invalid_use_of_internal_member
    finalizeRemoval();
  }

  int _precalcGeneration = 0;
  Future<void>? _precalcTask;
  PrecalcCacheKey? _requestedPrecalcKey;
  final Map<PrecalcCacheKey, PrecalcChartData> _precalcCache = {};
  static const int _precalcCacheLimit = 4;

  PrecalcCacheKey get _currentPrecalcKey => (
    mirrorMode,
    SimaiMirrorUtils.normalizeRotationSteps(rotationSteps),
    slidePathStyle,
  );

  Future<void> _startPrecalculation({
    PrecalcCacheKey? targetKey,
    bool atomicSwap = false,
  }) async {
    final key = targetKey ?? _currentPrecalcKey;
    final (targetMode, targetRotation, targetStyle) = key;
    final generation = ++_precalcGeneration;
    final previousTask = _precalcTask;
    if (previousTask != null) {
      await previousTask;
      if (_precalculationCancelled(generation)) return;
    }

    final cached =
        _precalcCache[key] ??
        PrecalcChartCache.getCached(
          chart,
          targetMode,
          rotationSteps: targetRotation,
          slidePathStyle: targetStyle,
        );
    if (cached != null) {
      // 刷新本地 LRU 顺序并同步跨实例共享缓存，避免进游玩与重试重复预计算。
      _precalcCache
        ..remove(key)
        ..[key] = cached;
      PrecalcChartCache.putCached(
        chart,
        targetMode,
        cached,
        rotationSteps: targetRotation,
        slidePathStyle: targetStyle,
      );
      _debugPrecalcCompleted = cached.slides.length;
      if (atomicSwap) {
        _commitPrecalculation(key, cached);
      } else {
        precalcData = cached;
        invalidateNotes();
      }
      return;
    }

    final targetData = PrecalcChartData();
    if (!atomicSwap) precalcData = targetData;

    final task = progressivePrecalcOnMain(
      chart,
      targetMode,
      (message) {
        if (_precalculationCancelled(generation)) return;
        targetData.merge(message);
        _debugPrecalcCompleted = targetData.slides.length;
        // 运行时切换变换或滑条风格保持上一帧完整画面直到新数据就绪；首次加载维持渐进渲染。
        if (!atomicSwap) invalidateNotes();
      },
      () => _precalculationCancelled(generation),
      priorityTime: chartTime,
      rotationSteps: targetRotation,
      slidePathStyle: targetStyle,
    );
    _precalcTask = task;
    await task;
    if (_precalculationCancelled(generation)) return;
    _precalcCache[key] = targetData;
    PrecalcChartCache.putCached(
      chart,
      targetMode,
      targetData,
      rotationSteps: targetRotation,
      slidePathStyle: targetStyle,
    );
    while (_precalcCache.length > _precalcCacheLimit) {
      _precalcCache.remove(_precalcCache.keys.first);
    }
    _debugPrecalcCompleted = targetData.slides.length;
    if (atomicSwap) {
      _commitPrecalculation(key, targetData);
    }
  }

  bool _precalculationCancelled(int generation) =>
      generation != _precalcGeneration ||
      (headlessExport && (headlessExportCancelled?.call() ?? false));

  void _commitPrecalculation(
    PrecalcCacheKey targetKey,
    PrecalcChartData targetData,
  ) {
    if (_requestedPrecalcKey != null && _requestedPrecalcKey != targetKey) {
      return;
    }
    final (targetMode, targetRotation, targetStyle) = targetKey;
    mirrorMode = targetMode;
    rotationSteps = targetRotation;
    slidePathStyle = targetStyle;
    _requestedPrecalcKey = null;
    precalcData = targetData;
    _notesComponent.clearSlideCaches();
    if (_backgroundReady) {
      _backgroundComponent.requestBackgroundRedraw();
    }
    invalidateNotes(resetWindow: true);
  }

  @override
  void onRemove() {
    _isRemoved = true;
    _precalcGeneration++;
    _assetRebuildGeneration++;
    _waitingForAudioStart = false;
    _backgroundReady = false;
    _notesReady = false;
    noteAssets.dispose();
    judgementSprites.dispose();
    images.clearCache();
    _precalcCache.clear();
    _cadenceIntervalsMs.clear();
    _cadenceMotionStepsMs.clear();
    _sfxEventTimesMs = const [];
    _clockSubscription?.cancel();
    final audioPlayer = _audioPlayer;
    if (audioPlayer != null) {
      unawaited(audioPlayer.dispose());
    }
    final src = _sfxSource;
    _sfxSource = null;
    _stopSfxVoices();
    _judgeSoundBank?.dispose();
    _judgeSoundBank = null;
    if (src != null) {
      // 通过共享池归还引用计数，仅计数归零时真正销毁底层音频资源。
      unawaited(SoLoudSourcePool.release(src, _soloud));
    }
    super.onRemove();
  }

  void _startAudioPlayback(
    SoLoudAudioPlayer audioPlayer, {
    Duration? initialPosition,
  }) {
    if (!_audioLoaded || _isRemoved) return;
    final generation = _seekGeneration;
    if (initialPosition == null || initialPosition <= Duration.zero) {
      unawaited(
        audioPlayer.play().catchError((Object e) {
          debugPrint('Audio resume failed: $e');
        }),
      );
      return;
    }
    unawaited(() async {
      try {
        await audioPlayer.seek(initialPosition);
        if (_isRemoved || !isPlaying || generation != _seekGeneration) return;
        await audioPlayer.play();
      } catch (e) {
        debugPrint('Audio start failed: $e');
      }
    }());
  }

  void setPlaying(bool playing) {
    if (isPlaying == playing) return;
    isPlaying = playing;
    if (playing) {
      _anchorChartClock();
      if (_notesReady) {
        _notesComponent.setSnapshotEnabled(false);
      }
      resumeEngine();
      _resetCadenceWindow();
      _stopSfxVoices();
      _resyncSfxPosition();
      _judgeSoundBank?.stopVoices();
      if (gameplaySession == null) {
        _resyncJudgeSfxPosition();
      } else {
        _playedGameplayFeedbackCursor = gameplaySession!.feedbackTotalCount;
        _playedGameplaySlideStartCursor =
            gameplaySession!.slideStartEventCount;
      }
      final audioPlayer = _audioPlayer;
      if (_hasAudio && audioPlayer != null) {
        if (chartTime < offset) {
          // 前奏等待期（musicOffsetMs > 0）不立即起播，待 update(dt) 首次跨越 offset 时再播音。
          _waitingForAudioStart = true;
        } else {
          _waitingForAudioStart = false;
          _startAudioPlayback(audioPlayer);
        }
      }
    } else {
      _waitingForAudioStart = false;
      clearGameplayPointers();
      _stopSfxVoices();
      _resyncSfxPosition();
      _judgeSoundBank?.stopVoices();
      if (gameplaySession == null) {
        _resyncJudgeSfxPosition();
      } else {
        _playedGameplayFeedbackCursor = gameplaySession!.feedbackTotalCount;
        _playedGameplaySlideStartCursor =
            gameplaySession!.slideStartEventCount;
      }
      final audioPlayer = _audioPlayer;
      if (_hasAudio && audioPlayer != null) {
        audioPlayer.pause();
      }
      if (_notesReady) {
        _notesComponent.setSnapshotEnabled(!headlessExport);
      }
      pauseEngine();
    }
  }

  Future<void> setPlaybackRate(double rate) async {
    final safe = rate.isFinite ? rate : 1.0;
    final clamped = safe.clamp(0.1, 3.0).toDouble();
    if (playbackRate == clamped) return;
    _anchorChartClock();
    playbackRate = clamped;
    _stopSfxVoices();
    _resyncSfxPosition();
    _judgeSoundBank?.stopVoices();
    if (gameplaySession == null) {
      _resyncJudgeSfxPosition();
    }
    // 倍速变化时立刻刷新左上角 BPM 文案，并在暂停态补绘一帧。
    refreshStatusText();
    _requestPausedFrame();
    final audioPlayer = _audioPlayer;
    if (audioPlayer == null) return;
    try {
      await audioPlayer.setRate(clamped);
    } catch (e) {
      debugPrint("Audio setPlaybackRate failed: $e");
    }
  }

  Future<void> setMusicVolume(double volume) async {
    final safe = volume.isFinite ? volume : 0.8;
    final clamped = safe.clamp(0.0, 1.0).toDouble();
    if (musicVolume == clamped) return;
    musicVolume = clamped;
    final audioPlayer = _audioPlayer;
    if (audioPlayer == null) return;
    try {
      await audioPlayer.setVolume(clamped);
    } catch (e) {
      debugPrint("Audio setVolume failed: $e");
    }
  }

  void setHitSoundVolume(double volume) {
    final safe = volume.isFinite ? volume : simaiDefaultHitSoundVolume;
    final clamped = safe.clamp(0.0, simaiMaxHitSoundVolume).toDouble();
    if (hitSoundVolume == clamped) return;
    hitSoundVolume = clamped;
  }

  void setBackgroundMode(SimaiBackgroundMode mode) {
    if (backgroundMode == mode) return;
    backgroundMode = mode;
    if (_backgroundReady) {
      if (mode.isThemedOutline) {
        unawaited(_backgroundComponent.ensureOutlineLoaded(mode));
      }
      _backgroundComponent.requestBackgroundRedraw();
    }
    _requestPausedFrame();
  }

  /// 切换判定线样式并等待主题判定环贴图解码完成（供无头预览与视频导出同步使用）。
  Future<void> setBackgroundModeAsync(SimaiBackgroundMode mode) async {
    if (backgroundMode != mode) {
      backgroundMode = mode;
    }
    if (_backgroundReady) {
      if (mode.isThemedOutline) {
        await _backgroundComponent.ensureOutlineLoaded(mode);
      }
      _backgroundComponent.requestBackgroundRedraw();
    }
    _requestPausedFrame();
  }

  void setBackgroundOpacity(double value) {
    final safe = value.isFinite ? value : defaultBackgroundOpacity;
    final clamped = safe.clamp(0.0, 1.0).toDouble();
    if ((backgroundOpacity - clamped).abs() < 1e-6) return;
    backgroundOpacity = clamped;
    if (_backgroundReady) {
      _backgroundComponent.requestBackgroundRedraw();
    }
    _requestPausedFrame();
  }

  void setSlideTransform({
    SimaiMirrorMode? mirrorMode,
    int? rotationSteps,
    SimaiSlidePathStyle? slidePathStyle,
  }) {
    final current = _requestedPrecalcKey ?? _currentPrecalcKey;
    final next = (
      mirrorMode ?? current.$1,
      SimaiMirrorUtils.normalizeRotationSteps(rotationSteps ?? current.$2),
      slidePathStyle ?? current.$3,
    );
    if (current == next) return;
    _requestedPrecalcKey = next;
    unawaited(_startPrecalculation(targetKey: next, atomicSwap: true));
  }

  void setMirrorMode(SimaiMirrorMode mode) {
    setSlideTransform(mirrorMode: mode);
  }

  /// 切换镜像模式并等待预计算完成（供无头预览热同步使用）。
  Future<void> setMirrorModeAsync(SimaiMirrorMode mode) async {
    final current = _requestedPrecalcKey ?? _currentPrecalcKey;
    final next = (mode, current.$2, current.$3);
    if (current == next) {
      await _precalcTask;
      return;
    }
    _requestedPrecalcKey = next;
    await _startPrecalculation(targetKey: next, atomicSwap: true);
  }

  Future<void> setSlideTransformAsync({
    SimaiMirrorMode? mirrorMode,
    int? rotationSteps,
    SimaiSlidePathStyle? slidePathStyle,
  }) async {
    final current = _requestedPrecalcKey ?? _currentPrecalcKey;
    final next = (
      mirrorMode ?? current.$1,
      SimaiMirrorUtils.normalizeRotationSteps(rotationSteps ?? current.$2),
      slidePathStyle ?? current.$3,
    );
    if (current == next) {
      await _precalcTask;
      return;
    }
    _requestedPrecalcKey = next;
    await _startPrecalculation(targetKey: next, atomicSwap: true);
  }

  void setAudioAsset(String? asset) {
    if (audioAsset == asset) return;
    audioAsset = asset;
    final audioPlayer = _audioPlayer;
    if (audioPlayer == null) return;
    if (asset != null) {
      _audioLoaded = false;
      audioPlayer
          .loadAsset(asset)
          .then((_) {
            if (_isRemoved || audioAsset != asset) return;
            _audioLoaded = true;
            audioPlayer.setVolume(musicVolume);
            audioPlayer.setRate(playbackRate);
            if (isPlaying) {
              if (chartTime < offset) {
                _waitingForAudioStart = true;
              } else {
                _waitingForAudioStart = false;
                _startAudioPlayback(audioPlayer);
              }
            }
          })
          .catchError((e) {
            debugPrint("Error setting audio source: $e");
          });
    } else {
      _audioLoaded = false;
      _waitingForAudioStart = false;
      audioPlayer.stop();
    }
  }

  void setAudioFilePath(String? path) {
    if (audioFilePath == path) return;
    audioFilePath = path;
    final audioPlayer = _audioPlayer;
    if (audioPlayer == null) return;
    if (path != null) {
      audioAsset = null;
      _audioLoaded = false;
      audioPlayer
          .loadFile(path)
          .then((_) {
            if (_isRemoved || audioFilePath != path) return;
            _audioLoaded = true;
            audioPlayer.setVolume(musicVolume);
            audioPlayer.setRate(playbackRate);
            if (isPlaying) {
              if (chartTime < offset) {
                _waitingForAudioStart = true;
              } else {
                _waitingForAudioStart = false;
                _startAudioPlayback(audioPlayer);
              }
            }
          })
          .catchError((e) {
            debugPrint("Error setting audio file: $e");
          });
    } else if (audioAsset == null) {
      _audioLoaded = false;
      _waitingForAudioStart = false;
      audioPlayer.stop();
    }
  }

  Future<void> seek(double time, {bool syncAudio = true}) async {
    final int generation = ++_seekGeneration;
    double settledChartTime = time;
    _isSeeking = true;
    // 计算目标音频位置；保留 rawAudioPos 用于判断是否仍处于前奏负偏移区间。
    final double rawAudioPos = time - offset;
    final double audioPos = rawAudioPos < 0 ? 0.0 : rawAudioPos;

    chartTime = time;
    _pendingSeekReset = true;
    invalidateNotes(resetWindow: true);
    _debugSeekCalls++;
    _debugLastSeekReason = 'seek(syncAudio=$syncAudio)';
    _stopSfxVoices();
    _resyncSfxPosition();
    _judgeSoundBank?.stopVoices();
    if (gameplaySession == null) {
      _resyncJudgeSfxPosition();
    }

    final audioPlayer = _audioPlayer;
    if (syncAudio && _hasAudio && audioPlayer != null) {
      final int targetAudioUs = (audioPos * 1000000).round();
      final bool wasPlaying = isPlaying;
      try {
        // 拖动时间轴或跳转音符前先暂停音频，避免异步解码器状态覆盖目标时间。
        await audioPlayer.pause();
        if (_isRemoved || generation != _seekGeneration) return;
        await audioPlayer.seek(Duration(microseconds: targetAudioUs));

        if (generation != _seekGeneration) return;

        // 仅在播放中且处于音频正片区间时同步解码器位置；暂停态保持精确的谱面时间，
        // 防止 MP3 帧对齐导致时间回退到音符之前。
        final settled = audioPlayer.latestSnapshot;
        if (settled != null) {
          _audioClockSnapshot = settled;
          if (wasPlaying && isPlaying && rawAudioPos >= 0) {
            settledChartTime =
                settled.position.inMicroseconds / 1000000.0 + offset;
          }
        }
        // seek 期间若已被暂停或进入拖动，不再误恢复音频播放；
        // 若目标位于前奏等待期（rawAudioPos < 0），标记延后起播避免提前出声。
        if (wasPlaying && isPlaying) {
          if (rawAudioPos < 0) {
            _waitingForAudioStart = true;
          } else {
            _waitingForAudioStart = false;
            _startAudioPlayback(audioPlayer);
          }
        } else {
          _waitingForAudioStart = false;
        }
      } catch (e) {
        debugPrint("Seek failed: $e");
      }
    }

    // 异步 seek 期间后台回调可能继续到达，完成后重新锚定目标谱面时间与可见窗口。
    if (generation == _seekGeneration) {
      chartTime = settledChartTime;
      _anchorChartClock();
      _pendingSeekReset = true;
      invalidateNotes(resetWindow: true);
      _stopSfxVoices();
      _resyncSfxPosition();
      _judgeSoundBank?.stopVoices();
      if (gameplaySession == null) {
        _resyncJudgeSfxPosition();
      } else {
        _playedGameplayFeedbackCursor = gameplaySession!.feedbackTotalCount;
        _playedGameplaySlideStartCursor =
            gameplaySession!.slideStartEventCount;
      }
      _isSeeking = false;
    }
  }

  void invalidateNotes({bool resetWindow = false}) {
    if (!_notesReady) return;
    _notesComponent.invalidate(resetWindow: resetWindow);
    if (isResourcesLoaded) {
      _requestPausedFrame();
    }
  }

  @override
  void onAttach() {
    super.onAttach();
    if (!headlessExport && !isPlaying && paused) {
      // Flame 在 paused=true 时不会在 loaderFuture 或 _attachGame 期间调用 update(0)，
      // 导致 onLoad 中 add 的组件滞留在生命周期队列中未挂载（进入播放页时谱面区全黑）。
      // 待 GameRenderBox 完成 gameLoop 初始化后立刻步进一帧驱动挂载与首帧渲染。
      Future<void>.microtask(_requestPausedFrameIfAttached);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _requestPausedFrameIfAttached();
      });
    }
  }

  void _requestPausedFrameIfAttached() {
    if (_isRemoved || headlessExport || !isAttached) return;
    if (!isPlaying && paused) {
      _requestPausedFrame();
    }
  }

  void _requestPausedFrame({double stepTime = 1 / 30}) {
    if (headlessExport) return;
    if (!isPlaying) {
      if (paused) {
        stepEngine(stepTime: stepTime);
      }
      if (isAttached) {
        renderBox.markNeedsPaint();
      }
    }
  }

  double get totalDuration => _contentDuration;

  double get totalVisualDuration => _visualDuration;

  double _computeVisualDuration() {
    double maxTime = totalDuration;
    for (final collection in chart.noteCollections) {
      for (final note in collection) {
        if (note.location.group == NoteGroup.tap) continue;
        if ((note.styles & NoteStyles.fireworks) == 0) continue;

        final double eventTime =
            collection.time +
            ((note.type == NoteType.hold && (note.length ?? 0) > 0)
                ? (note.length ?? 0)
                : 0.0);
        final double visualEndTime =
            eventTime + NotesBatchRenderer.touchFireworksRippleDuration;
        if (visualEndTime > maxTime) {
          maxTime = visualEndTime;
        }
      }
    }
    return maxTime;
  }

  @override
  Color backgroundColor() =>
      hasVideoBackground ? Colors.transparent : const Color(0xFF000000);

  void setHasVideoBackground(bool value) {
    if (hasVideoBackground == value) return;
    hasVideoBackground = value;
    if (_backgroundReady) {
      _backgroundComponent.requestBackgroundRedraw();
    }
    _requestPausedFrame();
  }

  void setBackgroundImageProvider(ImageProvider? provider) {
    if (backgroundImageProvider == provider) return;
    backgroundImageProvider = provider;
    if (_backgroundReady) {
      _backgroundComponent.setBackgroundImageProvider(provider);
      _requestPausedFrame();
    }
  }

  double renderTime = 0.0;

  bool consumeSeekReset() {
    final v = _pendingSeekReset;
    _pendingSeekReset = false;
    if (v) _debugSeekResetsConsumed++;
    return v;
  }

  @override
  void update(double dt) {
    renderTime += dt;
    if (isPlaying) {
      if (_isSeeking) {
        super.update(0.0001);
        return;
      }
      if (kDebugMode || kProfileMode) {
        final frameMs = dt * 1000.0;
        _debugFrameCount++;
        _debugFrameTimeTotalMs += frameMs;
        if (frameMs > _debugMaxFrameTimeMs) _debugMaxFrameTimeMs = frameMs;
        if (frameMs > 16.7) _debugJank16Count++;
        if (frameMs > 33.3) _debugJank32Count++;
      }
      // 时钟推进逻辑：
      // 1. 音频前奏等待区（chartTime < offset）先按 dt 推进，首次跨越 offset 时再启动播音，避免开局前跳。
      // 2. 正片播放区间按音频单调快照推进。
      // 3. 无音频或音频结束后回落 dt 推进。
      if (_hasAudio && !_gameplayAudioCompleted && chartTime < offset) {
        chartTime += dt * playbackRate;
        if (chartTime >= offset && _waitingForAudioStart) {
          _waitingForAudioStart = false;
          final audioPlayer = _audioPlayer;
          if (audioPlayer != null) {
            final overshootUs = ((chartTime - offset) * 1000000).round();
            _startAudioPlayback(
              audioPlayer,
              initialPosition: overshootUs > 2000
                  ? Duration(microseconds: overshootUs)
                  : null,
            );
          }
        }
      } else if (_hasAudio && !_gameplayAudioCompleted && chartTime >= offset) {
        if (_waitingForAudioStart) {
          _waitingForAudioStart = false;
          final audioPlayer = _audioPlayer;
          if (audioPlayer != null) {
            final targetUs = ((chartTime - offset) * 1000000).round();
            _startAudioPlayback(
              audioPlayer,
              initialPosition: targetUs > 2000
                  ? Duration(microseconds: targetUs)
                  : null,
            );
          }
        }
        final snapshot = _audioClockSnapshot;
        if (snapshot == null || !_audioClockAdvancing) {
          // 音频尚未进入推进态（如加载、缓冲、seek 稳定期）时不让画面提前跑飞。
          if (snapshot != null && snapshot.state != SoLoudAudioState.ready) {
            chartTime = snapshot.position.inMicroseconds / 1000000.0 + offset;
          }
        } else {
          final position = snapshot.positionAt(
            _audioPlayer?.monotonicNow ?? _monotonicClock.elapsed,
          );
          final nextChartTime = position.inMicroseconds / 1000000.0 + offset;
          final double absError = (nextChartTime - chartTime).abs();
          chartTime = nextChartTime;
          if (absError > _debugMaxAbsAudioError) {
            _debugMaxAbsAudioError = absError;
          }
        }
      } else {
        // 无音频或游玩尾声补完区间
        chartTime += dt * playbackRate;
      }

      if (practiceEnd != null &&
          chartTime >= practiceEnd! &&
          onPracticeEnd != null) {
        chartTime = practiceEnd!;
        setPlaying(false);
        _anchorChartClock();
        onPracticeEnd!();
        return;
      }
      _anchorChartClock();
      final session = gameplaySession;
      if (session != null) {
        // 统一判定时钟（chartTime + 判定偏移）与视觉时钟（chartTime）。
        session.advanceTo(
          chartTime + session.judgementOffsetSeconds,
          displayTime: chartTime,
        );
        if (!headlessExport && _judgementSoundEnabled) {
          _drainGameplayJudgementSfx(session);
        }
      }

      final double duration = totalVisualDuration;
      if (session == null &&
          shouldCompleteAtVisualEnd(hasAudio: _hasAudio) &&
          duration > 0 &&
          chartTime >= duration) {
        chartTime = duration;
        setPlaying(false);
        onPlaybackCompleted?.call();
      } else if (session != null &&
          !_gameplayCompletionSent &&
          (!_hasAudio || _gameplayAudioCompleted) &&
          session.isReadyForResult(
            chartTime + session.judgementOffsetSeconds,
            displayTime: chartTime,
          )) {
        _gameplayCompletionSent = true;
        final result = session.buildResult();
        setPlaying(false);
        final callback = onGameplayCompleted;
        if (callback != null) {
          Future<void>.microtask(() => callback(result));
        }
      }

      // 仅播放中驱动组件更新；游玩态开启预调度正解音时同样调用 _updateSfx()。
      super.update(dt);
      if (_shouldPlayScheduledSfx) _updateSfx();
      if (!headlessExport && session == null && _judgementSoundEnabled) {
        _updateJudgementSfx();
      }

      if ((kDebugMode || kProfileMode) && renderTime >= _debugNextLogTime) {
        gameplayInputP95Ms = _percentile95(_debugGameplayInputTimesMs);
        final avgFrameMs = _debugFrameCount == 0
            ? 0.0
            : _debugFrameTimeTotalMs / _debugFrameCount;
        final avgRenderMs = _debugRenderCount == 0
            ? 0.0
            : _debugRenderTimeTotalMs / _debugRenderCount;
        debugPrint(
          'SimaiPerf: t=${chartTime.toStringAsFixed(3)} '
          'cadence(fps=${measuredFps.toStringAsFixed(1)} '
          'intervalP95=${frameIntervalP95Ms.toStringAsFixed(2)}ms '
          'motionP95=${motionStepP95Ms.toStringAsFixed(2)}ms '
          'frozen=${(frozenFrameRatio * 100).toStringAsFixed(1)}%) '
          'frame(avg=${avgFrameMs.toStringAsFixed(2)}ms max=${_debugMaxFrameTimeMs.toStringAsFixed(2)}ms '
          'jank16=$_debugJank16Count jank32=$_debugJank32Count n=$_debugFrameCount) '
          'render(avg=${avgRenderMs.toStringAsFixed(2)}ms max=${_debugMaxRenderTimeMs.toStringAsFixed(2)}ms '
          'visible=$_debugVisibleCollections n=$_debugRenderCount '
          'batchSprites=$_debugBatchedSprites batchFlushes=$_debugBatchFlushes) '
          'precalc=$_debugPrecalcCompleted/$_debugPrecalcTotal '
          'seekCalls=$_debugSeekCalls seekResets=$_debugSeekResetsConsumed '
          'resizes=$_debugResizeCalls '
          'notes(+$_debugNotesAdded -$_debugNotesRemoved) '
          'audioUpdates=$_debugAudioUpdates audioJumps=$_debugAudioPosJumps '
          'maxErr=${_debugMaxAbsAudioError.toStringAsFixed(4)} '
          'maxCorr=${_debugMaxAbsCorrection.toStringAsFixed(4)} '
          'lastSeek=$_debugLastSeekReason '
          'input(p95=${gameplayInputP95Ms.toStringAsFixed(3)}ms '
          'max=${gameplayInputMaxMs.toStringAsFixed(3)}ms) '
          'sfx(calls=$_debugSfxPlayCalls soloud=$_debugSfxPoolPlays fb=$_debugSfxFallbackPlays drops=$_debugSfxPlayDrops enabled=${_sfxSource != null})',
        );
        _debugNextLogTime = renderTime + 1.0;
        _debugNotesAdded = 0;
        _debugNotesRemoved = 0;
        _debugAudioUpdates = 0;
        _debugAudioPosJumps = 0;
        _debugResizeCalls = 0;
        _debugMaxAbsAudioError = 0.0;
        _debugMaxAbsCorrection = 0.0;
        _debugSfxPlayCalls = 0;
        _debugSfxPoolPlays = 0;
        _debugSfxFallbackPlays = 0;
        _debugSfxPlayDrops = 0;
        _debugFrameCount = 0;
        _debugJank16Count = 0;
        _debugJank32Count = 0;
        _debugFrameTimeTotalMs = 0.0;
        _debugMaxFrameTimeMs = 0.0;
        _debugRenderCount = 0;
        _debugRenderTimeTotalMs = 0.0;
        _debugMaxRenderTimeMs = 0.0;
        _debugBatchedSprites = 0;
        _debugBatchFlushes = 0;
        _debugGameplayInputTimesMs.clear();
        gameplayInputP95Ms = 0.0;
        gameplayInputMaxMs = 0.0;
      }
    } else {
      // Paused games normally do not tick. This branch is reached only through
      // Flame's stepEngine() when a seek or setting change needs one fresh
      // frame, so components can update directly from the new absolute time.
      super.update(dt);
    }
  }

  void recordRenderMetrics({
    required double elapsedMs,
    required int visibleCollections,
    required int batchedSprites,
    required int batchFlushes,
  }) {
    // Release 模式下未开启帧率或详细性能面板时跳过节拍统计，避免无谓的列表分配与排序。
    if (showFps || showDetailedPerformanceInfo || kDebugMode || kProfileMode) {
      _recordCadenceMetrics();
    }
    if (!kDebugMode && !kProfileMode) return;
    _debugRenderCount++;
    _debugRenderTimeTotalMs += elapsedMs;
    if (elapsedMs > _debugMaxRenderTimeMs) {
      _debugMaxRenderTimeMs = elapsedMs;
    }
    _debugVisibleCollections = visibleCollections;
    _debugBatchedSprites += batchedSprites;
    _debugBatchFlushes += batchFlushes;
  }

  void _anchorChartClock() {
    _chartAnchorTime = chartTime;
    _chartAnchorClockUs = _monotonicClock.elapsedMicroseconds;
  }

  ({double visualTime, double judgeTime}) _gameplayTimesForEvent(
    Duration eventTimestamp, {
    bool allowCalibration = true,
  }) {
    final session = gameplaySession;
    if (session == null) {
      return (visualTime: chartTime, judgeTime: chartTime);
    }
    final now = _audioPlayer?.monotonicNow ?? _monotonicClock.elapsed;
    final eventClock = _eventClockMapper.map(
      eventTimestamp: eventTimestamp,
      receiptTimestamp: now,
      allowCalibration: allowCalibration,
    );
    final eventClockUs = eventClock.inMicroseconds;

    double projected;
    final snapshot = _audioClockSnapshot;
    // 时钟分支与 update(dt) 保持严格一致：仅当音频处于正片且推进中才走音频快照外推。
    if (_hasAudio &&
        !_gameplayAudioCompleted &&
        chartTime >= offset &&
        snapshot != null &&
        snapshot.isAdvancing) {
      final position = snapshot.positionAt(eventClock);
      projected = position.inMicroseconds / 1000000.0 + offset;
    } else {
      projected =
          _chartAnchorTime +
          (eventClockUs - _chartAnchorClockUs) / 1000000.0 * playbackRate;
    }
    return (
      visualTime: projected,
      judgeTime: projected + session.judgementOffsetSeconds,
    );
  }

  double gameplayChartTimeForEvent(Duration eventTimestamp) =>
      _gameplayTimesForEvent(eventTimestamp).judgeTime;

  @visibleForTesting
  SimaiGameplayLaneInput? gameplayInputAt(Offset position) {
    if (gameplaySession == null || chartRadius <= 0) return null;
    return SimaiGameplayLaneMapper.inputAt(
      position: position,
      center: chartCenter,
      radius: chartRadius,
      mirrorMode: mirrorMode,
    );
  }

  @visibleForTesting
  int? gameplayLaneAt(Offset position) => gameplayInputAt(position)?.lane;

  @visibleForTesting
  SimaiGameplayInputTarget? gameplayTargetAt(Offset position) {
    if (gameplaySession == null || chartRadius <= 0) return null;
    return SimaiGameplayInputMapper.targetAt(
      position: position,
      center: chartCenter,
      radius: chartRadius,
      mirrorMode: mirrorMode,
      rotationSteps: rotationSteps,
    );
  }

  @visibleForTesting
  Set<SimaiGameplayInputTarget> gameplayTargetsAt(Offset position) {
    if (gameplaySession == null || chartRadius <= 0) {
      return <SimaiGameplayInputTarget>{};
    }
    return SimaiGameplayInputMapper.targetsForContactCircle(
      position: position,
      center: chartCenter,
      radius: chartRadius,
      contactRadius: _effectiveGameplayContactRadius,
      mirrorMode: mirrorMode,
      rotationSteps: rotationSteps,
      zoneRadiusOffsets: gameplayTouchZoneRadiusOffsets,
    );
  }

  int _gameplayMaskAt(Offset position) {
    if (gameplaySession == null || chartRadius <= 0) return 0;
    return SimaiGameplayInputMapper.maskForContactCircle(
      position: position,
      center: chartCenter,
      radius: chartRadius,
      contactRadius: _effectiveGameplayContactRadius,
      mirrorMode: mirrorMode,
      rotationSteps: rotationSteps,
      zoneRadiusOffsets: gameplayTouchZoneRadiusOffsets,
    );
  }

  bool handleGameplayPointerDown({
    required int pointerId,
    required Offset position,
    required Duration eventTimestamp,
  }) {
    final startedAtUs = _monotonicClock.elapsedMicroseconds;
    try {
      final session = gameplaySession;
      if (session == null || !isPlaying) return false;
      final times = _gameplayTimesForEvent(
        eventTimestamp,
        allowCalibration: true,
      );
      _gameplayPointerContacts[pointerId] = position;
      _gameplayPointerLastTimes[pointerId] = times;
      final judged = _applyGameplayPointerMask(
        session: session,
        pointerId: pointerId,
        mask: _gameplayMaskAt(position),
        position: position,
        judgeTime: times.judgeTime,
        visualTime: times.visualTime,
        allowOuterButtonHeadJudge: true,
      );
      if (judged && hitSoundEnabled) _playDaSound();
      if (!headlessExport && _judgementSoundEnabled) {
        _drainGameplayJudgementSfx(session);
      }
      return judged;
    } finally {
      _recordGameplayInputTime(startedAtUs);
    }
  }

  void handleGameplayPointerMove({
    required int pointerId,
    required Offset position,
    required Duration eventTimestamp,
  }) {
    final startedAtUs = _monotonicClock.elapsedMicroseconds;
    try {
      final session = gameplaySession;
      if (session == null || !isPlaying) return;
      // ACTION_MOVE 可能经过平台重采样，禁用时钟校准以避免污染事件时间戳锚点。
      final times = _gameplayTimesForEvent(
        eventTimestamp,
        allowCalibration: false,
      );
      final previousPosition = _gameplayPointerContacts[pointerId];
      final previousTimes = _gameplayPointerLastTimes[pointerId] ?? times;
      _gameplayPointerContacts[pointerId] = position;
      _gameplayPointerLastTimes[pointerId] = times;

      var judged = false;
      final step = _effectiveGameplayContactRadius * 0.6;
      if (previousPosition != null && step > 0) {
        final delta = position - previousPosition;
        final distance = delta.distance;
        if (distance > step) {
          // 沿帧间位移线段线性插值子步，彻底消除快滑与掉帧时的传感器漏检。
          final k = min(16, (distance / step).ceil());
          for (var i = 1; i <= k; i++) {
            final t = i / k;
            final samplePos = i == k ? position : previousPosition + delta * t;
            final sampleVisual = i == k
                ? times.visualTime
                : previousTimes.visualTime +
                      (times.visualTime - previousTimes.visualTime) * t;
            final sampleJudge = i == k
                ? times.judgeTime
                : previousTimes.judgeTime +
                      (times.judgeTime - previousTimes.judgeTime) * t;
            if (_applyGameplayPointerMask(
              session: session,
              pointerId: pointerId,
              mask: _gameplayMaskAt(samplePos),
              position: samplePos,
              judgeTime: sampleJudge,
              visualTime: sampleVisual,
              allowOuterButtonHeadJudge: false,
            )) {
              judged = true;
            }
          }
        } else {
          judged = _applyGameplayPointerMask(
            session: session,
            pointerId: pointerId,
            mask: _gameplayMaskAt(position),
            position: position,
            judgeTime: times.judgeTime,
            visualTime: times.visualTime,
            allowOuterButtonHeadJudge: false,
          );
        }
      } else {
        judged = _applyGameplayPointerMask(
          session: session,
          pointerId: pointerId,
          mask: _gameplayMaskAt(position),
          position: position,
          judgeTime: times.judgeTime,
          visualTime: times.visualTime,
          allowOuterButtonHeadJudge: false,
        );
      }
      if (judged && hitSoundEnabled) _playDaSound();
      if (!headlessExport && _judgementSoundEnabled) {
        _drainGameplayJudgementSfx(session);
      }
    } finally {
      _recordGameplayInputTime(startedAtUs);
    }
  }

  void handleGameplayPointerUp({
    required int pointerId,
    required Duration eventTimestamp,
  }) {
    final startedAtUs = _monotonicClock.elapsedMicroseconds;
    try {
      final session = gameplaySession;
      _gameplayPointerContacts.remove(pointerId);
      _gameplayPointerLastTimes.remove(pointerId);
      _gameplayPointerCenterSensors.remove(pointerId);
      if (session == null) return;
      final times = _gameplayTimesForEvent(
        eventTimestamp,
        allowCalibration: true,
      );
      final judged = _applyGameplayPointerMask(
        session: session,
        pointerId: pointerId,
        mask: 0,
        judgeTime: times.judgeTime,
        visualTime: times.visualTime,
        allowOuterButtonHeadJudge: false,
      );
      if (judged && hitSoundEnabled) _playDaSound();
      if (!headlessExport && _judgementSoundEnabled) {
        _drainGameplayJudgementSfx(session);
      }
    } finally {
      _recordGameplayInputTime(startedAtUs);
    }
  }

  bool _applyGameplayPointerMask({
    required SimaiGameplaySession session,
    required int pointerId,
    required int mask,
    required double judgeTime,
    required double visualTime,
    Offset? position,
    bool allowOuterButtonHeadJudge = true,
  }) {
    final previousMask = _gameplayPointerMasks[pointerId] ?? 0;
    var touchSweepMask = 0;
    final coveredRunSensors = mask & session.touchRunSensorMask;
    if (position != null && coveredRunSensors != 0) {
      final target = gameplayTargetAt(position);
      if (target is SimaiGameplaySensorTarget) {
        final centerSensor = SimaiGameplayInputMapper.maskForTarget(target);
        final previousCenter = _gameplayPointerCenterSensors[pointerId];
        _gameplayPointerCenterSensors[pointerId] = centerSensor;
        if (!allowOuterButtonHeadJudge && centerSensor != previousCenter) {
          // 指腹可能领先触点中心跨区，补发中心真正进入已覆盖传感器的触发。
          touchSweepMask = centerSensor & previousMask & coveredRunSensors;
        }
      }
    } else if (position != null && session.touchRunSensorMask != 0) {
      _gameplayPointerCenterSensors.remove(pointerId);
    }
    if (previousMask == mask && touchSweepMask == 0) return false;

    final releasedMask = previousMask & ~mask;
    final pressedMask = mask & ~previousMask;

    final judged = session.updatePointerMask(
      pointerId: pointerId,
      releasedMask: releasedMask,
      pressedMask: pressedMask,
      chartTime: judgeTime,
      displayTime: visualTime,
      allowOuterButtonHeadJudge: allowOuterButtonHeadJudge,
      touchSweepMask: touchSweepMask,
    );

    if (mask == 0) {
      _gameplayPointerMasks.remove(pointerId);
    } else {
      _gameplayPointerMasks[pointerId] = mask;
    }
    return judged;
  }

  void _recordGameplayInputTime(int startedAtUs) {
    if (!kDebugMode && !kProfileMode) return;
    final elapsedMs =
        (_monotonicClock.elapsedMicroseconds - startedAtUs) / 1000.0;
    _debugGameplayInputTimesMs.add(elapsedMs);
    if (elapsedMs > gameplayInputMaxMs) gameplayInputMaxMs = elapsedMs;
  }

  void clearGameplayPointers() {
    final session = gameplaySession;
    if (session == null) return;
    _gameplayPointerMasks.clear();
    _gameplayPointerCenterSensors.clear();
    _gameplayPointerContacts.clear();
    _gameplayPointerLastTimes.clear();
    if (!session.isPrepared) return;
    session.clearPointers(
      chartTime + session.judgementOffsetSeconds,
      displayTime: chartTime,
    );
  }

  int get audioPositionUpdateCount => _audioPositionUpdateCount;
  double? get latestAudioPositionSeconds {
    final snapshot = _audioClockSnapshot;
    if (snapshot == null) return null;
    final now = _audioPlayer?.monotonicNow ?? _monotonicClock.elapsed;
    return snapshot.positionAt(now).inMicroseconds / 1000000.0;
  }

  void _recordCadenceMetrics() {
    final nowUs = _cadenceClock.elapsedMicroseconds;
    if (_cadenceWindowStartUs == 0) _cadenceWindowStartUs = nowUs;

    if (_cadenceLastRenderUs != 0) {
      _cadenceIntervalsMs.add((nowUs - _cadenceLastRenderUs) / 1000.0);
    }
    _cadenceLastRenderUs = nowUs;
    _cadenceFrames++;

    final previousChartTime = _cadenceLastChartTime;
    if (previousChartTime != null) {
      final stepMs = (chartTime - previousChartTime).abs() * 1000.0;
      _cadenceMotionStepsMs.add(stepMs);
      if (stepMs < 0.05) _cadenceFrozenFrames++;
    }
    _cadenceLastChartTime = chartTime;

    final windowUs = nowUs - _cadenceWindowStartUs;
    if (windowUs < 1000000) return;

    measuredFps = _cadenceFrames * 1000000.0 / windowUs;
    frameIntervalP95Ms = _percentile95(_cadenceIntervalsMs);
    motionStepP95Ms = _percentile95(_cadenceMotionStepsMs);
    frozenFrameRatio = _cadenceMotionStepsMs.isEmpty
        ? 0.0
        : _cadenceFrozenFrames / _cadenceMotionStepsMs.length;

    _cadenceWindowStartUs = nowUs;
    _cadenceFrames = 0;
    _cadenceFrozenFrames = 0;
    _cadenceIntervalsMs.clear();
    _cadenceMotionStepsMs.clear();
  }

  void _resetCadenceWindow() {
    _cadenceWindowStartUs = _cadenceClock.elapsedMicroseconds;
    _cadenceLastRenderUs = 0;
    _cadenceFrames = 0;
    _cadenceFrozenFrames = 0;
    _cadenceLastChartTime = null;
    _cadenceIntervalsMs.clear();
    _cadenceMotionStepsMs.clear();
  }

  static double _percentile95(List<double> values) {
    if (values.isEmpty) return 0.0;
    final sorted = List<double>.of(values)..sort();
    final index = ((sorted.length - 1) * 0.95).round();
    return sorted[index];
  }

  void _updateSfx() {
    if (!_shouldPlayScheduledSfx || playbackRate <= 0) return;
    final src = _sfxSource;
    if (src == null || !_soloud.isInitialized) return;

    final rate = playbackRate;
    final effectiveOffset = _effectiveHitSoundOffsetSeconds;
    final horizonChartSec =
        chartTime + (_sfxLookaheadSeconds - effectiveOffset) * rate;
    final horizonMs = (horizonChartSec * 1000).round();
    if (horizonMs < _lastSfxCheckTimeMs - 150) {
      _stopSfxVoices();
      _resyncSfxPosition();
      _judgeSoundBank?.stopVoices();
      if (gameplaySession == null) {
        _resyncJudgeSfxPosition();
      } else {
        _playedGameplayFeedbackCursor = gameplaySession!.feedbackTotalCount;
        _playedGameplaySlideStartCursor =
            gameplaySession!.slideStartEventCount;
      }
    }
    _lastSfxCheckTimeMs = horizonMs;

    if (_sfxEventIndex >= _sfxEventTimesMs.length ||
        _sfxEventTimesMs[_sfxEventIndex] > horizonMs) {
      return;
    }

    Duration? engineNow;
    try {
      engineNow = _soloud.getEngineTime();
    } catch (_) {
      engineNow = null;
    }

    while (_sfxEventIndex < _sfxEventTimesMs.length &&
        _sfxEventTimesMs[_sfxEventIndex] <= horizonMs) {
      final eventMs = _sfxEventTimesMs[_sfxEventIndex];
      _sfxEventIndex++;
      _debugSfxPlayCalls++;

      final deltaRealSec =
          (eventMs / 1000.0 - chartTime) / rate + effectiveOffset;
      if (deltaRealSec < -_sfxMaxLateSeconds) {
        continue;
      }

      final scheduledAt = engineNow != null && deltaRealSec > 0.002
          ? engineNow + Duration(microseconds: (deltaRealSec * 1000000).round())
          : null;
      _playSfxVoice(
        src,
        gain: hitSoundVolume,
        scheduledAt: scheduledAt,
        isScheduledTrack: true,
      );
    }
  }

  void _playDaSound() {
    _debugSfxPlayCalls++;
    final src = _sfxSource;
    if (src == null) {
      _debugSfxPlayDrops++;
      return;
    }
    final nowUs = _monotonicClock.elapsedMicroseconds;
    if (nowUs - _lastDaHitUs < 1000) {
      return;
    }
    _lastDaHitUs = nowUs;
    _playSfxVoice(src, gain: hitSoundVolume, isScheduledTrack: false);
  }

  void _playSfxVoice(
    AudioSource src, {
    required double gain,
    Duration? scheduledAt,
    required bool isScheduledTrack,
  }) {
    if (gain <= 0.0) return;
    if (!identical(src, _sfxSource) || !_soloud.isInitialized) return;
    // 仅当活跃队列触及上限时剪枝一次，避免高频打击时的重复 FFI 校验。
    if (_sfxVoices.length >= _maxSfxVoices) {
      _pruneSfxVoices();
    }

    while (_sfxVoices.length >= _maxSfxVoices) {
      final oldest = _sfxVoices.removeFirst();
      if (_latestScheduledSfxVoice != null &&
          oldest == _latestScheduledSfxVoice!.handle &&
          _sfxVoices.isNotEmpty) {
        // 尽量保留尚未起播的未来预调度正解音，优先淘汰其他更早声道。
        final victim = _sfxVoices.removeFirst();
        _sfxVoices.addFirst(oldest);
        if (_soloud.getIsValidVoiceHandle(victim)) {
          unawaited(_soloud.stop(victim));
        }
        continue;
      }
      if (_soloud.getIsValidVoiceHandle(oldest)) {
        unawaited(_soloud.stop(oldest));
      }
    }

    // 预调度正解音与即时打击音各自保留单通道重播与尾音截断，互不误停。
    final scheduledPrev = isScheduledTrack ? _latestScheduledSfxVoice : null;
    final immediatePrev = !isScheduledTrack ? _latestImmediateSfxVoice : null;
    final bool hasScheduledPrev =
        scheduledPrev != null &&
        _soloud.getIsValidVoiceHandle(scheduledPrev.handle);
    final bool hasImmediatePrev =
        immediatePrev != null && _soloud.getIsValidVoiceHandle(immediatePrev);
    bool prevStoppedImmediately = false;
    if (isScheduledTrack && hasScheduledPrev) {
      if (scheduledAt != null) {
        if (scheduledPrev.scheduledAt != null &&
            scheduledAt <= scheduledPrev.scheduledAt!) {
          prevStoppedImmediately = true;
          unawaited(_soloud.stop(scheduledPrev.handle));
        } else {
          try {
            _soloud.stopScheduled(scheduledPrev.handle, scheduledAt);
          } catch (_) {
            prevStoppedImmediately = true;
            if (_soloud.getIsValidVoiceHandle(scheduledPrev.handle)) {
              unawaited(_soloud.stop(scheduledPrev.handle));
            }
          }
        }
      } else {
        prevStoppedImmediately = true;
        unawaited(_soloud.stop(scheduledPrev.handle));
      }
    } else if (!isScheduledTrack && hasImmediatePrev) {
      prevStoppedImmediately = true;
      unawaited(_soloud.stop(immediatePrev));
    }

    SoundHandle handle;
    Duration? effectiveScheduledAt = scheduledAt;
    try {
      if (scheduledAt != null) {
        handle = _soloud.playScheduled(src, scheduledAt, volume: gain);
      } else {
        handle = _soloud.play(src, volume: gain);
      }
    } catch (e) {
      if (scheduledAt != null) {
        if (isScheduledTrack && hasScheduledPrev && !prevStoppedImmediately) {
          if (_soloud.getIsValidVoiceHandle(scheduledPrev.handle)) {
            unawaited(_soloud.stop(scheduledPrev.handle));
          }
        }
        effectiveScheduledAt = null;
        try {
          handle = _soloud.play(src, volume: gain);
        } catch (fallbackError) {
          debugPrint('SFX: SoLoud play failed: $fallbackError');
          _debugSfxPlayDrops++;
          return;
        }
      } else {
        debugPrint('SFX: SoLoud play failed: $e');
        _debugSfxPlayDrops++;
        return;
      }
    }

    if (handle.isError || !identical(src, _sfxSource)) {
      if (!handle.isError && _soloud.getIsValidVoiceHandle(handle)) {
        unawaited(_soloud.stop(handle));
      }
      _debugSfxPlayDrops++;
      return;
    }

    if (isScheduledTrack) {
      _latestScheduledSfxVoice = (
        handle: handle,
        scheduledAt: effectiveScheduledAt,
      );
    } else {
      _latestImmediateSfxVoice = handle;
    }
    _sfxVoices.addLast(handle);
    _debugSfxPoolPlays++;
  }

  void _pruneSfxVoices() {
    _sfxVoices.removeWhere((handle) => !_soloud.getIsValidVoiceHandle(handle));
  }

  void _resyncSfxPosition() {
    final targetChartSec =
        chartTime - _effectiveHitSoundOffsetSeconds * playbackRate;
    final ms = (targetChartSec * 1000).round();
    _lastSfxCheckTimeMs = ms;
    _sfxEventIndex = _lowerBound(_sfxEventTimesMs, ms);
  }

  void _stopSfxVoices() {
    _latestScheduledSfxVoice = null;
    _latestImmediateSfxVoice = null;
    _lastDaHitUs = -1000000;
    if (_sfxVoices.isEmpty || headlessExport || !_soloud.isInitialized) {
      _sfxVoices.clear();
      return;
    }
    for (final handle in _sfxVoices) {
      if (_soloud.getIsValidVoiceHandle(handle)) {
        unawaited(_soloud.stop(handle));
      }
    }
    _sfxVoices.clear();
  }

  Future<void> _reloadHitSoundSource() async {
    final int generation = ++_sfxLoadGeneration;
    final customPath = customHitSoundPath?.trim();
    const assetPath = 'packages/simai_flutter/assets/answer.wav';
    try {
      await ensureSoLoudInitialized(_soloud);
      AudioSource? acquired;
      if (!kIsWeb &&
          customPath != null &&
          customPath.isNotEmpty &&
          customFileExists(customPath)) {
        try {
          acquired = await SoLoudSourcePool.acquireFile(customPath, _soloud);
        } catch (e) {
          debugPrint('SFX: SoLoud failed to acquire custom $customPath: $e');
        }
      }
      acquired ??= await SoLoudSourcePool.acquireAsset(assetPath, _soloud);
      if (_isRemoved || generation != _sfxLoadGeneration) {
        unawaited(SoLoudSourcePool.release(acquired, _soloud));
        return;
      }
      final previous = _sfxSource;
      if (!identical(previous, acquired)) {
        _stopSfxVoices();
        _sfxSource = acquired;
        if (previous != null) {
          unawaited(SoLoudSourcePool.release(previous, _soloud));
        }
      } else {
        unawaited(SoLoudSourcePool.release(acquired, _soloud));
      }
    } catch (e) {
      debugPrint('SFX: SoLoud load failed: $e');
    }
  }

  void _rebuildSfxEventTimes() {
    final set = <int>{};
    for (final collection in chart.noteCollections) {
      set.add((collection.time * 1000).round());
      for (final note in collection) {
        if (note.type == NoteType.hold) {
          final len = note.length ?? 0.0;
          if (len > 0) {
            set.add(((collection.time + len) * 1000).round());
          }
        }
      }
    }
    final list = set.toList()..sort();
    _sfxEventTimesMs = list;
    _resyncSfxPosition();
  }

  static int _lowerBound(List<int> a, int x) {
    int lo = 0;
    int hi = a.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (a[mid] < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  void _rebuildJudgeSfxEvents() {
    if (headlessExport || gameplaySession != null) {
      _judgeSfxEvents = const <_ScheduledJudgeSfxEvent>[];
      _judgeSfxEventIndex = 0;
      return;
    }
    _judgeSfxEvents = [
      for (final event in buildSimaiJudgementSoundEvents(
        chart: chart,
        autoPlayTimeline: autoPlayTimeline,
      ))
        _ScheduledJudgeSfxEvent(
          timeMs: (event.timeUs / 1000).round(),
          kind: event.kind,
          isHanabi: event.isHanabi,
        ),
    ];
    _resyncJudgeSfxPosition();
  }

  void _resyncJudgeSfxPosition() {
    final targetChartSec =
        chartTime - _effectiveHitSoundOffsetSeconds * playbackRate;
    final ms = (targetChartSec * 1000).round();
    _lastJudgeSfxCheckTimeMs = ms;
    _judgeSfxEventIndex = _lowerBoundJudgeEvents(_judgeSfxEvents, ms);
  }

  void _updateJudgementSfx() {
    if (!_judgementSoundEnabled || playbackRate <= 0 || headlessExport) return;
    final bank = _judgeSoundBank;
    if (bank == null || !bank.isReady) return;
    final rate = playbackRate;
    final effectiveOffset = _effectiveHitSoundOffsetSeconds;
    final horizonChartSec =
        chartTime + (_sfxLookaheadSeconds - effectiveOffset) * rate;
    final horizonMs = (horizonChartSec * 1000).round();
    if (horizonMs < _lastJudgeSfxCheckTimeMs - 150) {
      bank.stopVoices();
      _resyncJudgeSfxPosition();
    }
    _lastJudgeSfxCheckTimeMs = horizonMs;

    if (_judgeSfxEventIndex >= _judgeSfxEvents.length ||
        _judgeSfxEvents[_judgeSfxEventIndex].timeMs > horizonMs) {
      return;
    }

    Duration? engineNow;
    try {
      engineNow = _soloud.getEngineTime();
    } catch (_) {
      engineNow = null;
    }

    while (_judgeSfxEventIndex < _judgeSfxEvents.length &&
        _judgeSfxEvents[_judgeSfxEventIndex].timeMs <= horizonMs) {
      final event = _judgeSfxEvents[_judgeSfxEventIndex];
      _judgeSfxEventIndex++;

      final deltaRealSec =
          (event.timeMs / 1000.0 - chartTime) / rate + effectiveOffset;
      if (deltaRealSec < -_sfxMaxLateSeconds) {
        continue;
      }

      final scheduledAt = engineNow != null && deltaRealSec > 0.002
          ? engineNow + Duration(microseconds: (deltaRealSec * 1000000).round())
          : null;
      final kindVolume = judgementSoundVolumes.volumeFor(event.kind);
      if (kindVolume > 0) {
        bank.playScheduled(
          event.kind,
          volume: kindVolume,
          scheduledAt: scheduledAt,
        );
      }
      if (event.isHanabi) {
        final hanabiVolume = judgementSoundVolumes.volumeFor(
          SimaiJudgementSoundKind.hanabi,
        );
        if (hanabiVolume > 0) {
          bank.playScheduled(
            SimaiJudgementSoundKind.hanabi,
            volume: hanabiVolume,
            scheduledAt: scheduledAt,
          );
        }
      }
    }
  }

  void _drainGameplayJudgementSfx(SimaiGameplaySession session) {
    if (!_judgementSoundEnabled || headlessExport) return;
    final bank = _judgeSoundBank;
    final int slideCount = session.slideStartEventCount;
    final int feedbackCount = session.feedbackTotalCount;
    if (_playedGameplaySlideStartCursor > slideCount) {
      _playedGameplaySlideStartCursor = slideCount;
    }
    if (_playedGameplayFeedbackCursor > feedbackCount) {
      _playedGameplayFeedbackCursor = feedbackCount;
    }
    if (bank == null || !bank.isReady) {
      _playedGameplaySlideStartCursor = slideCount;
      _playedGameplayFeedbackCursor = feedbackCount;
      return;
    }
    final int nowUs = _monotonicClock.elapsedMicroseconds;
    final playedKinds = <SimaiJudgementSoundKind>{};
    void triggerKind(SimaiJudgementSoundKind kind) {
      if (!playedKinds.add(kind)) return;
      final kindVolume = judgementSoundVolumes.volumeFor(kind);
      if (kindVolume > 0) {
        bank.playImmediate(kind, volume: kindVolume, nowUs: nowUs);
      }
    }
    if (_playedGameplaySlideStartCursor < slideCount) {
      _playedGameplaySlideStartCursor = slideCount;
      triggerKind(SimaiJudgementSoundKind.slide);
    }
    while (_playedGameplayFeedbackCursor < feedbackCount) {
      final record = session.feedbackAtAbsolute(_playedGameplayFeedbackCursor++);
      if (record == null || record.isAuto) continue;
      if (record.collectionIndex < 0 ||
          record.collectionIndex >= chart.noteCollections.length) {
        continue;
      }
      final col = chart.noteCollections[record.collectionIndex];
      if (record.noteIndex < 0 || record.noteIndex >= col.length) continue;
      final note = col[record.noteIndex];
      if (isSimaiBreakHold(record, note) &&
          !identical(
            record,
            session.headFeedbackFor(record.collectionIndex, record.noteIndex),
          )) {
        continue;
      }
      final kind = resolveSimaiJudgementSoundKind(record: record, note: note);
      if (kind != null) {
        triggerKind(kind);
      }
      if (shouldPlaySimaiHanabiSound(record: record, note: note)) {
        triggerKind(SimaiJudgementSoundKind.hanabi);
      }
    }
  }

  static int _lowerBoundJudgeEvents(List<_ScheduledJudgeSfxEvent> list, int x) {
    int lo = 0;
    int hi = list.length;
    while (lo < hi) {
      final mid = (lo + hi) >> 1;
      if (list[mid].timeMs < x) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }
}

class _ScheduledJudgeSfxEvent {
  const _ScheduledJudgeSfxEvent({
    required this.timeMs,
    required this.kind,
    required this.isHanabi,
  });

  final int timeMs;
  final SimaiJudgementSoundKind kind;
  final bool isHanabi;
}

class _GameplayInputVisualRegion {
  const _GameplayInputVisualRegion({
    required this.target,
    required this.path,
    required this.isOuterButton,
  });

  final SimaiGameplayInputTarget target;
  final Path path;
  final bool isOuterButton;
}

class JudgeBackgroundComponent extends PositionComponent {
  final SimaiGame game;

  ui.Picture? _backgroundPicture;
  ui.Picture? _idlePartitionsPicture;
  ui.Image? _backgroundImage;
  ui.Image? _bakedBgImage;
  ui.Image? _bakedOutlineImage;
  double _bakedBgOpacity = -1.0;
  SimaiBackgroundMode? _bakedBgMode;
  bool _bakedHasVideoBg = false;
  SimaiMirrorMode? _bakedPartitionsMirrorMode;
  int? _bakedPartitionsRotationSteps;
  SimaiTouchFeedbackLevel? _bakedTouchFeedbackLevel;
  bool _bakedShowPartitions = false;
  ImageStream? _backgroundStream;
  ImageStreamListener? _backgroundStreamListener;
  Completer<void>? _backgroundResolutionCompleter;
  final Map<SimaiBackgroundMode, ui.Image> _outlineCache =
      <SimaiBackgroundMode, ui.Image>{};
  Future<void>? _outlineLoadTask;
  bool _removed = false;
  final ui.Image? _sensorImage;
  Vector2? _lastSize;
  List<_GameplayInputVisualRegion> _gameplayInputRegions = const [];
  final Paint _sensorIdleFill = Paint()
    ..color = const Color(0x1239D8FF)
    ..style = PaintingStyle.fill;
  final Paint _sensorPressedFill = Paint()
    ..color = const Color(0x8839D8FF)
    ..style = PaintingStyle.fill;
  final Paint _sensorIdleStroke = Paint()
    ..color = const Color(0x7039D8FF)
    ..style = PaintingStyle.stroke;
  final Paint _sensorPressedStroke = Paint()
    ..color = const Color(0xFF9BEEFF)
    ..style = PaintingStyle.stroke;
  final Paint _buttonIdleFill = Paint()
    ..color = const Color(0x14FFD166)
    ..style = PaintingStyle.fill;
  final Paint _buttonPressedFill = Paint()
    ..color = const Color(0x88FFB300)
    ..style = PaintingStyle.fill;
  final Paint _buttonIdleStroke = Paint()
    ..color = const Color(0x70FFD166)
    ..style = PaintingStyle.stroke;
  final Paint _buttonPressedStroke = Paint()
    ..color = const Color(0xFFFFD166)
    ..style = PaintingStyle.stroke;
  final Paint _contactFill = Paint()
    ..color = const Color(0x20FFFFFF)
    ..style = PaintingStyle.fill;
  final Paint _contactStroke = Paint()
    ..color = const Color(0xA0FFFFFF)
    ..style = PaintingStyle.stroke;

  static final ColorFilter _sensorFilter = ColorFilter.matrix(const <double>[
    1,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    1,
    1,
    1,
    0,
    0,
  ]);

  JudgeBackgroundComponent({
    required this.game,
    required ui.Image? sensorImage,
    this.backgroundImageProvider,
  }) : _sensorImage = sensorImage;

  ImageProvider? backgroundImageProvider;

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (_lastSize != null && (_lastSize! - size).length < 0.5) {
      return;
    }
    _lastSize = size.clone();
    this.size = size;
    game._debugResizeCalls++;
    _renderBackground();
    _rebuildGameplayInputRegions();
    _resolveBackgroundImage(force: true);
  }

  @override
  void onRemove() {
    _removed = true;
    _stopListeningBackgroundStream();
    _backgroundPicture?.dispose();
    _backgroundPicture = null;
    _idlePartitionsPicture?.dispose();
    _idlePartitionsPicture = null;
    for (final img in _outlineCache.values) {
      img.dispose();
    }
    _outlineCache.clear();
    super.onRemove();
  }

  void setBackgroundImageProvider(ImageProvider? provider) {
    if (backgroundImageProvider == provider) return;
    backgroundImageProvider = provider;
    _resolveBackgroundImage(force: true);
  }

  void _stopListeningBackgroundStream() {
    final listener = _backgroundStreamListener;
    final stream = _backgroundStream;
    if (listener != null && stream != null) {
      stream.removeListener(listener);
    }
    _backgroundStreamListener = null;
    _backgroundStream = null;
  }

  void _resolveBackgroundImage({required bool force}) {
    final provider = backgroundImageProvider;
    if (!force && provider == null) return;

    _stopListeningBackgroundStream();
    _backgroundImage = null;
    _renderBackground();
    _backgroundResolutionCompleter = Completer<void>();
    if (provider == null) {
      _backgroundResolutionCompleter!.complete();
      return;
    }

    final double devicePixelRatio =
        ui.PlatformDispatcher.instance.views.first.devicePixelRatio;
    final config = ImageConfiguration(
      size: Size(size.x, size.y),
      devicePixelRatio: devicePixelRatio,
    );

    final stream = provider.resolve(config);
    _backgroundStream = stream;
    _backgroundStreamListener = ImageStreamListener(
      (info, _) {
        _backgroundImage = info.image;
        _renderBackground();
        final completer = _backgroundResolutionCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
        game._requestPausedFrame();
      },
      onError: (error, stackTrace) {
        final completer = _backgroundResolutionCompleter;
        if (completer != null && !completer.isCompleted) {
          completer.complete();
        }
        if (kDebugMode) {
          debugPrint('Background image resolve failed: $error');
        }
      },
    );
    stream.addListener(_backgroundStreamListener!);
  }

  Future<void> ensureOutlineLoaded(SimaiBackgroundMode mode) async {
    final fileName = mode.outlineAssetFile;
    if (fileName == null || _removed) return;
    if (_outlineCache.containsKey(mode)) return;
    final task = () async {
      ui.Codec? codec;
      try {
        final data = await rootBundle.load(
          'packages/simai_flutter/assets/outlines/$fileName',
        );
        if (_removed) return;
        codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        final image = frame.image;
        if (_removed) {
          image.dispose();
          return;
        }
        final existing = _outlineCache[mode];
        if (existing != null) {
          image.dispose();
        } else {
          _outlineCache[mode] = image;
        }
        if (game.backgroundMode == mode) {
          _renderBackground();
          game._requestPausedFrame();
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Outline image load failed ($fileName): $e');
        }
      } finally {
        codec?.dispose();
      }
    }();
    _outlineLoadTask = task;
    await task;
  }

  Future<void> waitUntilResolved() async {
    await _backgroundResolutionCompleter?.future;
    await _outlineLoadTask;
  }

  /// 将静态曲绘（带圆裁剪与透明度）、传感器底图及判定环统一烘焙进 Picture，消除每帧 clipPath。
  void _renderBackground() {
    if (size.x <= 0 || size.y <= 0) return;
    final center = game.chartCenter != Offset.zero
        ? game.chartCenter
        : Offset(size.x / 2, size.y / 2);
    final radius = game.chartRadius > 0
        ? game.chartRadius
        : min(size.x, size.y) / 2 * game.chartRadiusRatio;
    final rect = Rect.fromCircle(center: center, radius: radius * 1.05);
    final clipPath = Path()..addOval(rect);

    final bgImage = game.hasVideoBackground ? null : _backgroundImage;
    final opacity = game.backgroundOpacity.clamp(0.0, 1.0).toDouble();
    final sensorImage = _sensorImage;
    final mode = game.backgroundMode;
    final showBg = bgImage != null && opacity > 0.0;
    final showSensor =
        sensorImage != null &&
        mode == SimaiBackgroundMode.judgeZone &&
        game.gameplaySession == null;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    if (showBg || showSensor) {
      canvas.save();
      canvas.clipPath(clipPath);

      if (showBg) {
        paintImage(
          canvas: canvas,
          rect: rect,
          image: bgImage,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          opacity: opacity,
        );
      }

      if (showSensor) {
        paintImage(
          canvas: canvas,
          rect: rect,
          image: sensorImage,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
          colorFilter: _sensorFilter,
        );
      }

      canvas.restore();
    }

    ui.Image? activeOutlineImage;
    if (mode.isThemedOutline) {
      activeOutlineImage = _outlineCache[mode];
      if (activeOutlineImage != null) {
        const double outlineScaleRatio = 540.0 / 474.0;
        final outlineRect = Rect.fromCircle(
          center: center,
          radius: radius * outlineScaleRatio,
        );
        canvas.drawImageRect(
          activeOutlineImage,
          Rect.fromLTWH(
            0.0,
            0.0,
            activeOutlineImage.width.toDouble(),
            activeOutlineImage.height.toDouble(),
          ),
          outlineRect,
          Paint()
            ..filterQuality = FilterQuality.medium
            ..isAntiAlias = true,
        );
      } else {
        unawaited(ensureOutlineLoaded(mode));
        _drawJudgeLine(canvas, center, radius, drawRing: true);
      }
    } else if (mode != SimaiBackgroundMode.none) {
      final bool drawRing = mode != SimaiBackgroundMode.dots;
      _drawJudgeLine(canvas, center, radius, drawRing: drawRing);
    }

    _backgroundPicture?.dispose();
    _backgroundPicture = recorder.endRecording();
    _bakedBgImage = bgImage;
    _bakedOutlineImage = activeOutlineImage;
    _bakedBgOpacity = opacity;
    _bakedBgMode = mode;
    _bakedHasVideoBg = game.hasVideoBackground;
  }

  void requestBackgroundRedraw() {
    _renderBackground();
  }

  @override
  void render(Canvas canvas) {
    final bgImage = game.hasVideoBackground ? null : _backgroundImage;
    final opacity = game.backgroundOpacity.clamp(0.0, 1.0).toDouble();
    final mode = game.backgroundMode;
    final outlineImage = mode.isThemedOutline ? _outlineCache[mode] : null;
    if (_backgroundPicture == null ||
        !identical(_bakedBgImage, bgImage) ||
        !identical(_bakedOutlineImage, outlineImage) ||
        (_bakedBgOpacity - opacity).abs() > 1e-6 ||
        _bakedBgMode != mode ||
        _bakedHasVideoBg != game.hasVideoBackground) {
      _renderBackground();
    }

    if (_backgroundPicture != null) {
      canvas.drawPicture(_backgroundPicture!);
    }

    _renderGameplayInputRegions(canvas);
  }

  void _rebuildGameplayInputRegions() {
    _idlePartitionsPicture?.dispose();
    _idlePartitionsPicture = null;
    if (game.gameplaySession == null) {
      _gameplayInputRegions = const [];
      _bakedShowPartitions = false;
      return;
    }
    final center = game.chartCenter != Offset.zero
        ? game.chartCenter
        : Offset(size.x / 2, size.y / 2);
    final radius = game.chartRadius > 0
        ? game.chartRadius
        : min(size.x, size.y) / 2 * game.chartRadiusRatio;
    final strokeWidth = max(
      1.0,
      1.8 * radius / NoteGeometry.referenceChartRadius,
    );
    _sensorIdleStroke.strokeWidth = strokeWidth;
    _buttonIdleStroke.strokeWidth = strokeWidth;
    _sensorPressedStroke.strokeWidth = strokeWidth * 1.8;
    _buttonPressedStroke.strokeWidth = strokeWidth * 1.8;
    _contactStroke.strokeWidth = strokeWidth;
    final feedbackLevel = game.gameplayTouchFeedbackLevel;
    if (!game.showGameplayInputPartitions ||
        feedbackLevel == SimaiTouchFeedbackLevel.off) {
      _gameplayInputRegions = const [];
      _bakedShowPartitions = false;
      return;
    }
    final showOuter = feedbackLevel != SimaiTouchFeedbackLevel.innerOnly;
    final showInner = feedbackLevel != SimaiTouchFeedbackLevel.outerOnly;
    final regions = <_GameplayInputVisualRegion>[];

    if (showInner) {
      for (final location in SimaiGameplayInputMapper.allSensors()) {
        final target = SimaiGameplaySensorTarget(
          SimaiMirrorUtils.inverseTransformLocation(
            location,
            game.mirrorMode,
            rotationSteps: game.rotationSteps,
          ),
        );
        for (final polygon in SimaiGameplayInputMapper.normalizedSensorPolygons(
          location,
        )) {
          regions.add(
            _GameplayInputVisualRegion(
              target: target,
              path: Path()
                ..addPolygon(
                  polygon
                      .map((point) => center + point * radius)
                      .toList(growable: false),
                  true,
                ),
              isOuterButton: false,
            ),
          );
        }
      }
    }

    const outerInnerRatio = SimaiGameplayInputMapper.touchPanelOuterRadiusRatio;
    const buttonOuterRatio = SimaiGameplayInputMapper.maximumRadiusRatio;
    const sensorOuterRatio =
        SimaiGameplayInputMapper.sensorExtensionOuterRadiusRatio;
    for (var index = 0; index < 8; index++) {
      final dCenter = (-90.0 + index * 45.0) * pi / 180;
      if (showInner) {
        regions.add(
          _GameplayInputVisualRegion(
            target: SimaiGameplaySensorTarget(
              SimaiMirrorUtils.inverseTransformLocation(
                Location(index, NoteGroup.dSensor),
                game.mirrorMode,
                rotationSteps: game.rotationSteps,
              ),
            ),
            path: _annularSectorPath(
              center: center,
              innerRadius: radius * outerInnerRatio,
              outerRadius: radius * sensorOuterRatio,
              startAngle: dCenter - 8.0 * pi / 180,
              sweepAngle: 16.0 * pi / 180,
            ),
            isOuterButton: false,
          ),
        );
      }

      final buttonCenter = (-67.5 + index * 45.0) * pi / 180;
      if (showInner) {
        regions.add(
          _GameplayInputVisualRegion(
            target: SimaiGameplaySensorTarget(
              SimaiMirrorUtils.inverseTransformLocation(
                Location(index, NoteGroup.aSensor),
                game.mirrorMode,
                rotationSteps: game.rotationSteps,
              ),
            ),
            path: _annularSectorPath(
              center: center,
              innerRadius: radius * outerInnerRatio,
              outerRadius: radius * sensorOuterRatio,
              startAngle: buttonCenter - 14.5 * pi / 180,
              sweepAngle: 29.0 * pi / 180,
            ),
            isOuterButton: false,
          ),
        );
      }
      if (showOuter) {
        regions.add(
          _GameplayInputVisualRegion(
            target: SimaiGameplayOuterButtonTarget(
              SimaiMirrorUtils.inverseTransformTapLane(
                index,
                game.mirrorMode,
                rotationSteps: game.rotationSteps,
              ),
            ),
            path: _annularSectorPath(
              center: center,
              innerRadius: radius * sensorOuterRatio,
              outerRadius: radius * buttonOuterRatio,
              startAngle: buttonCenter - 14.5 * pi / 180,
              sweepAngle: 29.0 * pi / 180,
            ),
            isOuterButton: true,
          ),
        );
      }
    }
    _gameplayInputRegions = regions;

    // 将全部未按下分区预录进静态 Picture，运行时每帧仅重绘当前按下的活跃区。
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    for (final region in regions) {
      final fillPaint = region.isOuterButton
          ? _buttonIdleFill
          : _sensorIdleFill;
      final strokePaint = region.isOuterButton
          ? _buttonIdleStroke
          : _sensorIdleStroke;
      canvas.drawPath(region.path, fillPaint);
      canvas.drawPath(region.path, strokePaint);
    }
    _idlePartitionsPicture = recorder.endRecording();
    _bakedPartitionsMirrorMode = game.mirrorMode;
    _bakedPartitionsRotationSteps = game.rotationSteps;
    _bakedTouchFeedbackLevel = feedbackLevel;
    _bakedShowPartitions = true;
  }

  void _renderGameplayInputRegions(Canvas canvas) {
    final session = game.gameplaySession;
    if (session == null) return;

    if (game.showGameplayInputPartitions &&
        game.gameplayTouchFeedbackLevel != SimaiTouchFeedbackLevel.off) {
      if (!_bakedShowPartitions ||
          _bakedPartitionsMirrorMode != game.mirrorMode ||
          _bakedPartitionsRotationSteps != game.rotationSteps ||
          _bakedTouchFeedbackLevel != game.gameplayTouchFeedbackLevel ||
          _idlePartitionsPicture == null) {
        _rebuildGameplayInputRegions();
      }
      final idlePicture = _idlePartitionsPicture;
      if (idlePicture != null) {
        canvas.drawPicture(idlePicture);
      }
      for (final region in _gameplayInputRegions) {
        final pressed = switch (region.target) {
          SimaiGameplayOuterButtonTarget(:final lane) => session.isInputPressed(
            lane,
            SimaiGameplayInputSource.outerButton,
          ),
          SimaiGameplaySensorTarget(:final location) => session.isSensorPressed(
            location,
          ),
        };
        if (!pressed) continue;
        final fillPaint = region.isOuterButton
            ? _buttonPressedFill
            : _sensorPressedFill;
        final strokePaint = region.isOuterButton
            ? _buttonPressedStroke
            : _sensorPressedStroke;

        canvas.drawPath(region.path, fillPaint);
        canvas.drawPath(region.path, strokePaint);
      }
    }

    if (!game.showGameplayTouchIndicators) return;
    final contactRadius = game._effectiveGameplayContactRadius;
    if (contactRadius <= 0) return;
    for (final position in game._gameplayPointerContacts.values) {
      canvas.drawCircle(position, contactRadius, _contactFill);
      canvas.drawCircle(position, contactRadius, _contactStroke);
    }
  }

  static Path _annularSectorPath({
    required Offset center,
    required double innerRadius,
    required double outerRadius,
    required double startAngle,
    required double sweepAngle,
  }) {
    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    final endAngle = startAngle + sweepAngle;
    return Path()
      ..moveTo(
        center.dx + innerRadius * cos(startAngle),
        center.dy + innerRadius * sin(startAngle),
      )
      ..lineTo(
        center.dx + outerRadius * cos(startAngle),
        center.dy + outerRadius * sin(startAngle),
      )
      ..arcTo(outerRect, startAngle, sweepAngle, false)
      ..lineTo(
        center.dx + innerRadius * cos(endAngle),
        center.dy + innerRadius * sin(endAngle),
      )
      ..arcTo(innerRect, endAngle, -sweepAngle, false)
      ..close();
  }

  void _drawJudgeLine(
    Canvas canvas,
    Offset center,
    double radius, {
    bool drawRing = true,
  }) {
    final double scale = radius / 300.0;

    if (drawRing) {
      final paint = Paint()
        ..color = SimaiColors.judgeLine.withAlpha(100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0 * scale;
      canvas.drawCircle(center, radius, paint);
    }

    final dotPaint = Paint()
      ..color = SimaiColors.judgeLine
      ..style = PaintingStyle.fill;

    for (int i = 0; i < 8; i++) {
      double angle = (-67.5 + i * 45) * pi / 180;
      double dx = center.dx + radius * cos(angle);
      double dy = center.dy + radius * sin(angle);
      canvas.drawCircle(Offset(dx, dy), 8.0 * scale, dotPaint);
    }
  }
}

class NotesLayerComponent extends PositionComponent with Snapshot {
  final SimaiGame game;

  int _visibleStartIndex = 0;
  int _visibleEndIndex = 0;
  Vector2? _lastSize;
  final Stopwatch _renderStopwatch = Stopwatch();

  NotesLayerComponent({required this.game}) {
    renderSnapshot = false;
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (_lastSize != null && (_lastSize! - size).length < 0.5) {
      return;
    }
    _lastSize = size.clone();
    this.size = size;
    invalidate();
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (!game.isResourcesLoaded) return;
    _syncVisibleWindow();
  }

  @override
  void render(Canvas canvas) {
    if (!game.isResourcesLoaded) return;

    final trackMetrics =
        game.isPlaying &&
        (game.showFps ||
            game.showDetailedPerformanceInfo ||
            kDebugMode ||
            kProfileMode);
    if (trackMetrics) {
      _renderStopwatch
        ..reset()
        ..start();
    }

    final batchMetrics = NotesBatchRenderer.renderVisibleNotes(
      canvas,
      game: game,
      visibleStartIndex: _visibleStartIndex,
      visibleEndIndex: _visibleEndIndex,
      runtimeIndex: game.runtimeIndex,
    );

    if (trackMetrics) {
      _renderStopwatch.stop();
      game.recordRenderMetrics(
        elapsedMs: _renderStopwatch.elapsedMicroseconds / 1000.0,
        visibleCollections: _visibleEndIndex - _visibleStartIndex,
        batchedSprites: batchMetrics.spriteCount,
        batchFlushes: batchMetrics.flushCount,
      );
    }
  }

  void clearSlideCaches() => invalidate();

  void setSnapshotEnabled(bool enabled) {
    if (renderSnapshot == enabled) return;
    _disposeSnapshot();
    renderSnapshot = enabled;
  }

  void invalidate({bool resetWindow = false}) {
    if (resetWindow) _resetVisibleNotes();
    _disposeSnapshot();
  }

  void _disposeSnapshot() {
    if (hasSnapshot) {
      snapshot.dispose();
    }
    clearSnapshot();
  }

  void _resetVisibleNotes() {
    _visibleStartIndex = game.runtimeIndex.firstPotentiallyVisible(
      game.chartTime,
      tailPadding: game.gameplaySession == null ? 0.5 : 1.0,
    );
  }

  void _syncVisibleWindow() {
    if (game.consumeSeekReset()) {
      if (kDebugMode) {
        debugPrint(
          'NotesLayerComponent dbg: resetVisibleNotes t=${game.chartTime.toStringAsFixed(3)} reason=${game._debugLastSeekReason}',
        );
      }
      _resetVisibleNotes();
    }

    final endTimes = game.runtimeIndex.collectionEndTimes;
    final tailPadding = game.gameplaySession == null ? 0.5 : 1.0;
    while (_visibleStartIndex < endTimes.length) {
      if (endTimes[_visibleStartIndex] < game.chartTime - tailPadding) {
        _visibleStartIndex++;
      } else {
        break;
      }
    }

    final slideTrackApproach = NoteMotion.slideTrackApproachTime(
      ringApproachTime: game.ringApproachTime,
      slideDisplayTiming: game.slideDisplayTiming,
    );
    final maxApproachTime = max(
      max(game.ringApproachTime, game.touchApproachTime),
      slideTrackApproach,
    );
    _visibleEndIndex = game.runtimeIndex.visibleEnd(
      game.chart,
      game.chartTime + maxApproachTime,
    );
    if (_visibleStartIndex > _visibleEndIndex) {
      _visibleStartIndex = _visibleEndIndex;
    }
  }

  @override
  void onRemove() {
    _disposeSnapshot();
    super.onRemove();
  }
}

enum SimaiNoteMask { none, inner, outer }
