import 'dart:async';
import 'dart:math' as math;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../simai_flutter.dart';
import 'chart_timing_mapper.dart';
import 'components/simai_expressive_loading_indicator.dart';
import 'simai_game.dart';
import 'fullscreen_utils.dart';
import 'rendering/chart_runtime_index.dart';
import '../internal/syntactic_analysis/serializer.dart';

export 'simai_mirror.dart' show SimaiMirrorMode;
export 'slide_path_style.dart' show SimaiSlidePathStyle;

class SimaiChartInfo {
  final double totalDuration;
  final int noteCollectionCount;
  final int noteCount;
  final int timingChangeCount;

  const SimaiChartInfo({
    required this.totalDuration,
    required this.noteCollectionCount,
    required this.noteCount,
    required this.timingChangeCount,
  });
}

enum SimaiBackgroundMode {
  /// 无
  none('无', '无', null),

  /// 判定点
  dots('判定点', '点', null),

  /// 判定线 (判定点 + 判定环)
  judgeLine('判定线', '线', null),

  /// 判定区 (判定点 + 判定环 + 传感分区)
  judgeZone('判定区', '区', null),

  /// maimai（初代）
  maimai('maimai', 'maimai', 'Outline_04.webp'),

  /// maimai GreeN
  green('GreeN', 'GreeN', 'Outline_05.webp'),

  /// maimai ORANGE
  orange('ORANGE', 'ORANGE', 'Outline_06.webp'),

  /// maimai PiNK
  pink('PiNK', 'PiNK', 'Outline_07.webp'),

  /// maimai MURASAKi
  murasaki('MURASAKi', 'MURASAKi', 'Outline_08.webp'),

  /// maimai MiLK
  milk('MiLK', 'MiLK', 'Outline_09.webp'),

  /// maimai FiNALE
  finale('FiNALE', 'FiNALE', 'Outline_10.webp'),

  /// maimai DX
  dx('DX', 'DX', 'Outline_11.webp'),

  /// maimai DX Splash
  splash('Splash', 'Splash', 'Outline_12.webp'),

  /// maimai DX UNiVERSE
  universe('UNiVERSE', 'UNiVERSE', 'Outline_13.webp'),

  /// maimai DX FESTiVAL
  festival('FESTiVAL', 'FESTiVAL', 'Outline_14.webp'),

  /// maimai DX BUDDiES
  buddies('BUDDiES', 'BUDDiES', 'Outline_15.webp'),

  /// maimai DX PRiSM
  prism('PRiSM', 'PRiSM', 'Outline_16.webp'),

  /// maimai DX CiRCLE
  circle('CiRCLE', 'CiRCLE', 'Outline_17.webp');

  const SimaiBackgroundMode(this.label, this.shortLabel, this.outlineAssetFile);

  final String label;
  final String shortLabel;
  final String? outlineAssetFile;

  bool get isThemedOutline => outlineAssetFile != null;

  static SimaiBackgroundMode fromName(
    Object? raw, {
    SimaiBackgroundMode fallback = SimaiBackgroundMode.judgeLine,
  }) {
    if (raw is SimaiBackgroundMode) return raw;
    if (raw is String) {
      for (final value in values) {
        if (value.name == raw) return value;
      }
    } else if (raw is int && raw >= 0 && raw < values.length) {
      return values[raw];
    }
    return fallback;
  }
}

class SimaiPlayerController extends ChangeNotifier {
  static const double defaultBackgroundOpacity =
      SimaiGame.defaultBackgroundOpacity;

  final MaiChart chart;
  String? audioAsset;
  String? audioFilePath;
  ImageProvider? backgroundImageProvider;
  final double initialChartTime;
  String? title;

  VoidCallback? onToggleFullScreen;

  SimaiGame? _game;
  Timer? _pollTimer;

  double _speed = 8.0;
  double _touchSpeed = 8.0;
  double _slideDisplayTiming = 0.0;
  SimaiAutoPlayMode _autoPlayMode = SimaiAutoPlayMode.allCriticalPerfect;
  int _autoPlaySeed = 0;
  SimaiAutoPlayTimeline? _cachedAutoPlayTimeline;
  static final math.Random _autoPlayRandom = math.Random();
  bool _isPlaying = false;
  double _playbackRate = 1.0;
  double _musicVolume = 0.5;
  double _hitSoundVolume = simaiDefaultHitSoundVolume;
  int _musicOffsetMs = 0;
  int _hitSoundOffsetMs = 0;
  int _pvOffsetMs = 0;
  bool _hitSoundEnabled = true;
  bool _judgementSoundEnabled = true;
  SimaiJudgementSoundVolumes _judgementSoundVolumes =
      SimaiJudgementSoundVolumes.defaults;
  bool _isFullScreen = false;
  SimaiBackgroundMode _backgroundMode = SimaiBackgroundMode.judgeLine;
  double _backgroundOpacity = SimaiGame.defaultBackgroundOpacity;
  SimaiMirrorMode _mirrorMode = SimaiMirrorMode.none;
  int _rotationSteps = 0;
  SimaiSlidePathStyle _slidePathStyle = SimaiSlidePathStyle.classic;
  double _noteAppearRate = NoteMotion.defaultNoteAppearRate;
  double _tapScale = 1.0;
  double _holdScale = 1.0;
  double _touchScale = 1.0;
  double _slideScale = 1.0;
  bool _rotateSlideStar = true;
  bool _pinkSlideStar = false;
  bool _standardBreakSlide = false;
  bool _hideSlideTrack = false;
  bool _highlightExNotes = false;
  bool _showApproachLine = true;
  bool _showHitEffects = true;
  SimaiHitEffectStyle _hitEffectStyle = SimaiHitEffectStyle.ring;
  bool _showJudgementDisplay = false;
  SimaiJudgementDisplayMode _judgementDisplayMode =
      SimaiJudgementDisplayMode.twoB;
  bool _showAchievementRate = true;
  SimaiCenterDisplayMode _centerDisplayMode =
      SimaiCenterDisplayMode.achievementAdd;
  SimaiCenterDisplayMode _topRightDisplayMode = SimaiCenterDisplayMode.combo;
  SimaiNoteStyle _noteStyle = SimaiNoteStyle.simple;
  SimaiNoteStyle _holdStyle = SimaiNoteStyle.simple;
  SimaiNoteStyle _slideStyle = SimaiNoteStyle.simple;
  SimaiCustomNoteSkin _customNoteSkin = SimaiCustomNoteSkin.empty;
  String? _customHitSoundPath;
  SimaiCustomJudgementSounds _customJudgementSounds =
      SimaiCustomJudgementSounds.empty;
  bool _showCornerInfo = true;
  bool _showDetailedPerformanceInfo = false;

  double _chartTimeSnapshot = 0.0;
  int _seekGeneration = 0;
  double _totalDurationSnapshot = 0.0;
  late final int _noteCountSnapshot;
  late final List<double> _noteTimes = _buildNoteTimes(chart);
  bool _isDisposed = false;
  bool get disposed => _isDisposed;
  bool _gameplaySuspended = false;

  final ValueNotifier<double> timeNotifier = ValueNotifier<double>(0.0);

  SimaiPlayerController({
    required this.chart,
    this.audioAsset,
    this.audioFilePath,
    this.backgroundImageProvider,
    this.initialChartTime = 0.0,
  }) : assert(
         audioAsset == null || audioFilePath == null,
         'audioAsset and audioFilePath cannot both be set.',
       ) {
    _totalDurationSnapshot = _computeTotalDuration(chart);
    _noteCountSnapshot = chart.noteCollections.fold<int>(
      0,
      (count, collection) => count + collection.length,
    );
    timeNotifier.value = initialChartTime;
  }

  double get speed => _speed;
  double get touchSpeed => _touchSpeed;
  double get slideDisplayTiming => _slideDisplayTiming;
  SimaiAutoPlayMode get autoPlayMode => _autoPlayMode;
  int get autoPlaySeed => _autoPlaySeed;

  /// 当前模拟游玩判定时间线，供设置面板展示预计达成率与判定分布。
  SimaiAutoPlayTimeline get autoPlayTimeline {
    final game = _game;
    if (game != null &&
        game.autoPlayMode == _autoPlayMode &&
        game.autoPlaySeed == _autoPlaySeed) {
      return _cachedAutoPlayTimeline = game.autoPlayTimeline;
    }
    final cached = _cachedAutoPlayTimeline;
    if (cached != null &&
        cached.mode == _autoPlayMode &&
        cached.seed == _autoPlaySeed) {
      return cached;
    }
    return _cachedAutoPlayTimeline = SimaiAutoPlayTimeline.build(
      chart,
      _autoPlayMode,
      seed: _autoPlaySeed,
    );
  }

  bool get isPlaying => _isPlaying;
  double get playbackRate => _playbackRate;
  double get musicVolume => _musicVolume;
  double get hitSoundVolume => _hitSoundVolume;
  int get musicOffsetMs => _musicOffsetMs;
  int get hitSoundOffsetMs => _hitSoundOffsetMs;
  int get pvOffsetMs => _pvOffsetMs;
  bool get hitSoundEnabled => _hitSoundEnabled;
  bool get judgementSoundEnabled => _judgementSoundEnabled;
  SimaiJudgementSoundVolumes get judgementSoundVolumes =>
      _judgementSoundVolumes;
  bool get isFullScreen => _isFullScreen;
  SimaiBackgroundMode get backgroundMode => _backgroundMode;
  double get backgroundOpacity => _backgroundOpacity;
  SimaiMirrorMode get mirrorMode => _mirrorMode;
  int get rotationSteps => _rotationSteps;
  SimaiSlidePathStyle get slidePathStyle => _slidePathStyle;
  double get noteAppearRate => _noteAppearRate;
  double get tapScale => _tapScale;
  double get holdScale => _holdScale;
  double get touchScale => _touchScale;
  double get slideScale => _slideScale;
  bool get rotateSlideStar => _rotateSlideStar;
  bool get pinkSlideStar => _pinkSlideStar;
  bool get standardBreakSlide => _standardBreakSlide;
  bool get hideSlideTrack => _hideSlideTrack;
  bool get highlightExNotes => _highlightExNotes;
  bool get showApproachLine => _showApproachLine;
  bool get showHitEffects => _showHitEffects;
  SimaiHitEffectStyle get hitEffectStyle => _hitEffectStyle;
  bool get showJudgementDisplay => _showJudgementDisplay;
  SimaiJudgementDisplayMode get judgementDisplayMode => _judgementDisplayMode;
  bool get showAchievementRate => _showAchievementRate;
  SimaiCenterDisplayMode get centerDisplayMode => _centerDisplayMode;
  SimaiCenterDisplayMode get topRightDisplayMode => _topRightDisplayMode;
  SimaiNoteStyle get noteStyle => _noteStyle;
  SimaiNoteStyle get holdStyle => _holdStyle;
  SimaiNoteStyle get slideStyle => _slideStyle;
  SimaiCustomNoteSkin get customNoteSkin => _customNoteSkin;
  String? get customHitSoundPath => _customHitSoundPath;
  SimaiCustomJudgementSounds get customJudgementSounds =>
      _customJudgementSounds;
  bool get showCornerInfo => _showCornerInfo;
  bool get showDetailedPerformanceInfo => _showDetailedPerformanceInfo;

  double get chartTime => _game?.chartTime ?? _chartTimeSnapshot;

  @visibleForTesting
  int get debugAudioPositionUpdateCount => _game?.audioPositionUpdateCount ?? 0;

  @visibleForTesting
  double? get debugAudioPositionSeconds => _game?.latestAudioPositionSeconds;

  SimaiChartInfo get chartInfo {
    final total = _game?.totalDuration ?? _totalDurationSnapshot;
    return SimaiChartInfo(
      totalDuration: total,
      noteCollectionCount: chart.noteCollections.length,
      noteCount: _noteCountSnapshot,
      timingChangeCount: chart.timingChanges.length,
    );
  }

  double get approachTime {
    return NoteMotion.approachTimeForSpeed(_speed);
  }

  double get touchApproachTime =>
      NoteMotion.touchApproachTimeForSpeed(_touchSpeed);

  // 单谱修正与全局偏好始终分开，切歌和导出都不能反写全局值。
  int _chartOffsetMs = 0;
  double _chartVolumeDelta = 0;
  int get chartOffsetMs => _chartOffsetMs;
  double get chartVolumeDelta => _chartVolumeDelta;
  double get effectiveMusicVolume =>
      (_musicVolume + _chartVolumeDelta).clamp(0.0, 1.0).toDouble();
  double mvWait = 0;
  double mvSeek = 0;

  double pvTimeAt(double time) {
    final elapsed =
        time - effectiveMusicOffsetSeconds - pvOffsetMs / 1000 - mvWait;
    return elapsed < 0 ? elapsed : elapsed + mvSeek;
  }

  void setChartAudio(int correction, double volumeDelta) {
    final changed = correction != _chartOffsetMs;
    if (!changed && volumeDelta == _chartVolumeDelta) return;
    _chartOffsetMs = correction;
    _chartVolumeDelta = volumeDelta;
    _applyToGame(resyncAudio: changed);
    notifyListeners();
  }

  bool hideSlideHead = false;
  SimaiNoteMask noteMask = SimaiNoteMask.none;
  void setReadingAids({
    required bool head,
    required bool track,
    required SimaiNoteMask mask,
  }) {
    hideSlideHead = head;
    _hideSlideTrack = track && !head;
    noteMask = mask;
    _applyToGame();
    notifyListeners();
  }

  // 练习区间以谱面原始秒数表示，变速只影响推进速度。
  ({double start, double end})? _loop;
  ({double start, double end})? get loop => _loop;
  bool progressive = false;
  bool leadIn = false;
  double get loopEntry {
    final start = _loop?.start ?? 0;
    if (!leadIn || chart.timingChanges.isEmpty) return start;
    return ChartTimingMapper.timeAtBeats(
      chart,
      ChartTimingMapper.beatsAtTime(chart, start) - 2,
    );
  }

  int rounds = 0;
  double? _savedRate;
  double? _loopBaseRate;
  double get preferredRate => _savedRate ?? playbackRate;
  double get loopBaseRate => _loopBaseRate ?? playbackRate;
  bool _rewinding = false;

  void clearLoop() {
    _loop = null;
    _loopBaseRate = null;
    _game?.practiceEnd = null;
    rounds = 0;
    final saved = _savedRate;
    _savedRate = null;
    if (saved != null) {
      playbackRate = saved;
    }
    notifyListeners();
  }

  Future<void> startLoop(
    double start,
    double end,
    double rate,
    bool accelerate, {
    bool twoBeats = false,
  }) async {
    if (!start.isFinite ||
        !end.isFinite ||
        start < 0 ||
        end <= start ||
        end > chartInfo.totalDuration) {
      return;
    }
    final quantizedRate = (rate.clamp(0.1, 3.0) * 20).round() / 20.0;
    _savedRate ??= playbackRate;
    _loop = (start: start, end: end);
    _loopBaseRate = quantizedRate;
    _game?.practiceEnd = end;
    progressive = accelerate;
    leadIn = twoBeats;
    rounds = 0;
    playbackRate = quantizedRate;
    notifyListeners();
    final generation = _seekGeneration + 1;
    await seek(loopEntry);
    if (!_isDisposed &&
        _loop != null &&
        generation == _seekGeneration &&
        !_gameplaySuspended) {
      await play();
    }
  }

  Future<void> _rewindLoop() async {
    final range = _loop;
    if (range == null || _rewinding || !_isPlaying || _gameplaySuspended) {
      return;
    }
    _rewinding = true;
    try {
      rounds++;
      if (progressive && rounds % 3 == 0 && _playbackRate < 1.0) {
        final next = math.min(1.0, _playbackRate + 0.05);
        _playbackRate = (next * 20).round() / 20.0;
      }
      notifyListeners();
      final generation = _seekGeneration + 1;
      await seek(loopEntry);
      if (!_isDisposed &&
          _loop != null &&
          generation == _seekGeneration &&
          _isPlaying &&
          !_gameplaySuspended) {
        _applyToGame();
      }
    } finally {
      _rewinding = false;
    }
  }

  double get effectiveMusicOffsetSeconds {
    return initialChartTime + (_musicOffsetMs + _chartOffsetMs) / 1000.0;
  }

  set speed(double value) {
    final quantized = NoteMotion.normalizeSpeed(value);
    if (_speed == quantized) return;
    _speed = quantized;
    _applyToGame();
    notifyListeners();
  }

  set touchSpeed(double value) {
    final quantized = NoteMotion.normalizeSpeed(value);
    if (_touchSpeed == quantized) return;
    _touchSpeed = quantized;
    _applyToGame();
    notifyListeners();
  }

  set slideDisplayTiming(double value) {
    final quantized = NoteMotion.normalizeSlideDisplayTiming(value);
    if (_slideDisplayTiming == quantized) return;
    _slideDisplayTiming = quantized;
    _applyToGame();
    notifyListeners();
  }

  set autoPlayMode(SimaiAutoPlayMode value) {
    if (_autoPlayMode == value) return;
    _autoPlayMode = value;
    _cachedAutoPlayTimeline = null;
    _applyToGame();
    notifyListeners();
  }

  set autoPlaySeed(int value) {
    if (_autoPlaySeed == value) return;
    _autoPlaySeed = value;
    _cachedAutoPlayTimeline = null;
    _applyToGame();
    notifyListeners();
  }

  /// 生成新的随机判定种子，立即重抽各音符模拟判定细节。
  void randomizeAutoPlaySeed() {
    var next = _autoPlayRandom.nextInt(0x7FFFFFFF);
    if (next == _autoPlaySeed) {
      next = (next + 1) & 0x7FFFFFFF;
    }
    autoPlaySeed = next;
  }

  set playbackRate(double value) {
    final safeValue = value.isFinite ? value : 1.0;
    final clamped = safeValue.clamp(0.1, 3.0).toDouble();
    final quantized = (clamped * 20).round() / 20.0;
    if (_playbackRate == quantized) return;
    _playbackRate = quantized;
    if (_loop != null) {
      _loopBaseRate = quantized;
    }
    _applyToGame();
    notifyListeners();
  }

  set musicVolume(double value) {
    final safeValue = value.isFinite ? value : 0.8;
    final clamped = safeValue.clamp(0.0, 1.0).toDouble();
    if (_musicVolume == clamped) return;
    _musicVolume = clamped;
    _applyToGame();
    notifyListeners();
  }

  set hitSoundVolume(double value) {
    final safeValue = value.isFinite ? value : simaiDefaultHitSoundVolume;
    final clamped = safeValue.clamp(0.0, simaiMaxHitSoundVolume).toDouble();
    if (_hitSoundVolume == clamped) return;
    _hitSoundVolume = clamped;
    _applyToGame();
    notifyListeners();
  }

  set musicOffsetMs(int value) {
    final clamped = value.clamp(-2000, 2000);
    if (_musicOffsetMs == clamped) return;
    _musicOffsetMs = clamped;
    _applyToGame(resyncAudio: true);
    notifyListeners();
  }

  set hitSoundOffsetMs(int value) {
    final clamped = value.clamp(-200, 200);
    if (_hitSoundOffsetMs == clamped) return;
    _hitSoundOffsetMs = clamped;
    _applyToGame();
    notifyListeners();
  }

  set pvOffsetMs(int value) {
    final clamped = value.clamp(-2000, 2000);
    if (_pvOffsetMs == clamped) return;
    _pvOffsetMs = clamped;
    notifyListeners();
  }

  set hitSoundEnabled(bool value) {
    if (_hitSoundEnabled == value) return;
    _hitSoundEnabled = value;
    _applyToGame();
    notifyListeners();
  }

  set judgementSoundEnabled(bool value) {
    if (_judgementSoundEnabled == value) return;
    _judgementSoundEnabled = value;
    _applyToGame();
    notifyListeners();
  }

  set judgementSoundVolumes(SimaiJudgementSoundVolumes value) {
    if (_judgementSoundVolumes == value) return;
    _judgementSoundVolumes = value;
    _applyToGame();
    notifyListeners();
  }

  void setJudgementSoundVolume(
    SimaiJudgementSoundKind kind,
    double volume,
  ) {
    judgementSoundVolumes = _judgementSoundVolumes.withVolume(kind, volume);
  }

  set isFullScreen(bool value) {
    if (_isFullScreen == value) return;
    _isFullScreen = value;
    notifyListeners();
  }

  set backgroundMode(SimaiBackgroundMode value) {
    if (_backgroundMode == value) return;
    _backgroundMode = value;
    _applyToGame();
    notifyListeners();
  }

  set backgroundOpacity(double value) {
    final safeValue = value.isFinite
        ? value
        : SimaiGame.defaultBackgroundOpacity;
    final clamped = safeValue.clamp(0.0, 1.0).toDouble();
    final quantized = (clamped * 100).round() / 100.0;
    if (_backgroundOpacity == quantized) return;
    _backgroundOpacity = quantized;
    _applyToGame();
    notifyListeners();
  }

  set mirrorMode(SimaiMirrorMode value) {
    if (_mirrorMode == value) return;
    _mirrorMode = value;
    _applyToGame();
    notifyListeners();
  }

  set rotationSteps(int value) {
    final normalized = SimaiMirrorUtils.normalizeRotationSteps(value);
    if (_rotationSteps == normalized) return;
    _rotationSteps = normalized;
    _applyToGame();
    notifyListeners();
  }

  set slidePathStyle(SimaiSlidePathStyle value) {
    if (_slidePathStyle == value) return;
    _slidePathStyle = value;
    _applyToGame();
    notifyListeners();
  }

  set noteAppearRate(double value) {
    final normalized = NoteMotion.normalizeNoteAppearRate(value);
    if (_noteAppearRate == normalized) return;
    _noteAppearRate = normalized;
    _applyToGame();
    notifyListeners();
  }

  set tapScale(double value) {
    final normalized = NoteMotion.normalizeTypeScale(value);
    if (_tapScale == normalized) return;
    _tapScale = normalized;
    _applyToGame();
    notifyListeners();
  }

  set holdScale(double value) {
    final normalized = NoteMotion.normalizeTypeScale(value);
    if (_holdScale == normalized) return;
    _holdScale = normalized;
    _applyToGame();
    notifyListeners();
  }

  set touchScale(double value) {
    final normalized = NoteMotion.normalizeTypeScale(value);
    if (_touchScale == normalized) return;
    _touchScale = normalized;
    _applyToGame();
    notifyListeners();
  }

  set slideScale(double value) {
    final normalized = NoteMotion.normalizeTypeScale(value);
    if (_slideScale == normalized) return;
    _slideScale = normalized;
    _applyToGame();
    notifyListeners();
  }

  void resetTypeScales() {
    if (_tapScale == 1.0 &&
        _holdScale == 1.0 &&
        _touchScale == 1.0 &&
        _slideScale == 1.0) {
      return;
    }
    _tapScale = 1.0;
    _holdScale = 1.0;
    _touchScale = 1.0;
    _slideScale = 1.0;
    _applyToGame();
    notifyListeners();
  }

  set rotateSlideStar(bool value) {
    if (_rotateSlideStar == value) return;
    _rotateSlideStar = value;
    _applyToGame();
    notifyListeners();
  }

  set pinkSlideStar(bool value) {
    if (_pinkSlideStar == value) return;
    _pinkSlideStar = value;
    _applyToGame();
    notifyListeners();
  }

  set standardBreakSlide(bool value) {
    if (_standardBreakSlide == value) return;
    _standardBreakSlide = value;
    _applyToGame();
    notifyListeners();
  }

  set hideSlideTrack(bool value) {
    if (_hideSlideTrack == value) return;
    _hideSlideTrack = value;
    if (value) hideSlideHead = false;
    _applyToGame();
    notifyListeners();
  }

  set highlightExNotes(bool value) {
    if (_highlightExNotes == value) return;
    _highlightExNotes = value;
    _applyToGame();
    notifyListeners();
  }

  set showApproachLine(bool value) {
    if (_showApproachLine == value) return;
    _showApproachLine = value;
    _applyToGame();
    notifyListeners();
  }

  set showHitEffects(bool value) {
    if (_showHitEffects == value) return;
    _showHitEffects = value;
    _applyToGame();
    notifyListeners();
  }

  set hitEffectStyle(SimaiHitEffectStyle value) {
    if (_hitEffectStyle == value) return;
    _hitEffectStyle = value;
    _applyToGame();
    notifyListeners();
  }

  set showJudgementDisplay(bool value) {
    if (_showJudgementDisplay == value) return;
    _showJudgementDisplay = value;
    _applyToGame();
    notifyListeners();
  }

  set judgementDisplayMode(SimaiJudgementDisplayMode value) {
    if (_judgementDisplayMode == value) return;
    _judgementDisplayMode = value;
    _applyToGame();
    notifyListeners();
  }

  set showAchievementRate(bool value) {
    if (_showAchievementRate == value) return;
    _showAchievementRate = value;
    _applyToGame();
    notifyListeners();
  }

  set centerDisplayMode(SimaiCenterDisplayMode value) {
    if (_centerDisplayMode == value) return;
    _centerDisplayMode = value;
    _applyToGame();
    notifyListeners();
  }

  set topRightDisplayMode(SimaiCenterDisplayMode value) {
    if (_topRightDisplayMode == value) return;
    _topRightDisplayMode = value;
    _applyToGame();
    notifyListeners();
  }

  set noteStyle(SimaiNoteStyle value) {
    if (_noteStyle == value) return;
    _noteStyle = value;
    _applyToGame();
    notifyListeners();
  }

  set holdStyle(SimaiNoteStyle value) {
    final normalized = SimaiNoteStyle.normalizeForHold(value);
    if (_holdStyle == normalized) return;
    _holdStyle = normalized;
    _applyToGame();
    notifyListeners();
  }

  set slideStyle(SimaiNoteStyle value) {
    final normalized = SimaiNoteStyle.normalizeForSlide(value);
    if (_slideStyle == normalized) return;
    _slideStyle = normalized;
    _applyToGame();
    notifyListeners();
  }

  set customNoteSkin(SimaiCustomNoteSkin value) {
    if (_customNoteSkin == value) return;
    _customNoteSkin = value;
    _applyToGame();
    notifyListeners();
  }

  set customHitSoundPath(String? value) {
    final normalized = (value != null && value.trim().isNotEmpty)
        ? value.trim()
        : null;
    if (_customHitSoundPath == normalized) return;
    _customHitSoundPath = normalized;
    _applyToGame();
    notifyListeners();
  }

  set customJudgementSounds(SimaiCustomJudgementSounds value) {
    if (_customJudgementSounds == value) return;
    _customJudgementSounds = value;
    _applyToGame();
    notifyListeners();
  }

  set showCornerInfo(bool value) {
    if (_showCornerInfo == value) return;
    _showCornerInfo = value;
    _applyToGame();
    notifyListeners();
  }

  set showDetailedPerformanceInfo(bool value) {
    if (_showDetailedPerformanceInfo == value) return;
    _showDetailedPerformanceInfo = value;
    _applyToGame();
    notifyListeners();
  }

  double get totalDurationSnapshot => _totalDurationSnapshot;

  Future<void> play() async {
    if (_isPlaying) return;
    final total = chartInfo.totalDuration;
    if (_loop case final range?
        when chartTime < loopEntry || chartTime >= range.end) {
      await seek(loopEntry);
    } else if (total > 0 && chartTime >= total - 1e-4) {
      await seek(0.0, syncAudio: true);
    }
    if (_isDisposed || _gameplaySuspended) return;
    _isPlaying = true;
    _applyToGame();
    notifyListeners();
  }

  Future<void> pause() async {
    if (!_isPlaying) return;
    _isPlaying = false;
    _applyToGame();
    notifyListeners();
  }

  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  Future<void> seek(double time, {bool syncAudio = true}) async {
    final int generation = ++_seekGeneration;
    final total = chartInfo.totalDuration;
    final clamped = time.isFinite
        ? time.clamp(0.0, total > 0 ? total : double.infinity).toDouble()
        : 0.0;
    final game = _game;
    if (game == null) {
      _chartTimeSnapshot = clamped;
      timeNotifier.value = clamped;
      notifyListeners();
      return;
    }
    // 先启动 game.seek 同步写入 game.chartTime，再通知 timeNotifier，
    // 确保监听器在回调内读到最新的 chartTime。
    final seekFuture = game.seek(clamped, syncAudio: syncAudio);
    _chartTimeSnapshot = clamped;
    timeNotifier.value = clamped;
    await seekFuture;
    if (_isDisposed || generation != _seekGeneration) return;
    _chartTimeSnapshot = game.chartTime;
    timeNotifier.value = game.chartTime;
    // 仅时间变化不触发 notifyListeners，避免引起整页重建。
  }

  Future<void> previousMeasure() async {
    final target = computePreviousMeasureTime(chartTime);
    await seek(target, syncAudio: true);
  }

  Future<void> nextMeasure() async {
    final target = computeNextMeasureTime(chartTime);
    await seek(target, syncAudio: true);
  }

  Future<void> replayMeasure() async {
    final target = computeCurrentMeasureStartTime(chartTime);
    await seek(target, syncAudio: true);
  }

  Future<void> previousNote() async {
    final target = computePreviousNoteTime(chartTime);
    await seek(target, syncAudio: true);
  }

  Future<void> nextNote() async {
    final target = computeNextNoteTime(chartTime);
    await seek(target, syncAudio: true);
  }

  double computePreviousMeasureTime(double time) {
    return _computeMeasureTime(time, forward: false);
  }

  double computeNextMeasureTime(double time) {
    return _computeMeasureTime(time, forward: true);
  }

  double computeCurrentMeasureStartTime(double time) {
    final t = time.isFinite ? time : 0.0;
    if (chart.timingChanges.isEmpty) return t;
    final beats = ChartTimingMapper.beatsAtTime(chart, t < 0 ? 0.0 : t);
    final targetBeats = (beats / 4.0).floorToDouble() * 4.0;
    final boundaryTime = ChartTimingMapper.timeAtBeats(chart, targetBeats);
    return boundaryTime < 0 ? 0.0 : boundaryTime;
  }

  static List<double> _buildNoteTimes(MaiChart chart) {
    final raw = <double>[
      for (final collection in chart.noteCollections)
        if (collection.isNotEmpty && collection.time.isFinite) collection.time,
    ]..sort();
    final unique = <double>[];
    for (final t in raw) {
      if (unique.isEmpty || (t - unique.last) > 1e-5) {
        unique.add(t);
      }
    }
    return unique;
  }

  double computePreviousNoteTime(double time) {
    if (_noteTimes.isEmpty) return time;
    final double tolerance = _isPlaying ? 0.08 : 1e-4;

    int lo = 0;
    int hi = _noteTimes.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (_noteTimes[mid] < time - tolerance) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }

    if (hi < 0) return 0.0;
    return _noteTimes[hi];
  }

  double computeNextNoteTime(double time) {
    if (_noteTimes.isEmpty) return time;
    const double epsilon = 1e-4;

    int lo = 0;
    int hi = _noteTimes.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (_noteTimes[mid] <= time + epsilon) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }

    if (lo >= _noteTimes.length) return time;
    return _noteTimes[lo];
  }

  /// 挂起或恢复预览轮询定时器，避免游玩期间底层预览页持续 32ms 空转。
  void setGameplaySuspended(bool suspended) {
    if (_gameplaySuspended == suspended) return;
    _gameplaySuspended = suspended;
    if (suspended) {
      _pollTimer?.cancel();
      _pollTimer = null;
    } else if (!_isDisposed && _game != null) {
      final t = _game!.chartTime;
      if ((_chartTimeSnapshot - t).abs() >= 0.0001) {
        _chartTimeSnapshot = t;
        timeNotifier.value = t;
      }
      _startPollTimer();
    }
  }

  void _startPollTimer() {
    if (_isDisposed || _gameplaySuspended || _game == null) return;
    _pollTimer ??= Timer.periodic(const Duration(milliseconds: 32), (_) {
      final g = _game;
      if (g == null) return;
      final t = g.chartTime;
      if ((_chartTimeSnapshot - t).abs() < 0.0001) return;
      _chartTimeSnapshot = t;
      timeNotifier.value = t;
    });
  }

  void _attachGame(SimaiGame game) {
    if (identical(_game, game)) return;
    _pollTimer?.cancel();
    _pollTimer = null;
    _game = game;
    game.onPlaybackCompleted = _handlePlaybackCompleted;
    game.onPracticeEnd = _rewindLoop;
    _applyToGame();
    _totalDurationSnapshot = game.totalDuration;
    _chartTimeSnapshot = game.chartTime;
    timeNotifier.value = game.chartTime;
    _startPollTimer();
    // 使用微任务通知监听者，避免在子组件 initState 或 didUpdateWidget 中触发 setState during build。
    Future.microtask(() => notifyListeners());
  }

  void _detachGame(SimaiGame game) {
    if (!identical(_game, game)) return;
    game.onPlaybackCompleted = null;
    game.onPracticeEnd = null;
    _pollTimer?.cancel();
    _pollTimer = null;
    _game = null;
  }

  void _handlePlaybackCompleted() {
    if (!_isPlaying) return;
    if (_loop != null && chartTime > _loop!.start && !_gameplaySuspended) {
      scheduleMicrotask(_rewindLoop);
      return;
    }
    _isPlaying = false;
    final game = _game;
    if (game != null) {
      _chartTimeSnapshot = game.chartTime;
      timeNotifier.value = game.chartTime;
    }
    notifyListeners();
  }

  Future<void> waitForNoteAssetsReady() =>
      _game?.waitForNoteAssetsReady() ?? Future<void>.value();

  void _applyToGame({bool resyncAudio = false}) {
    final game = _game;
    if (game == null) return;
    final approach = approachTime;
    game.ringApproachTime = approach;
    game.touchApproachTime = touchApproachTime;
    game.setSlideDisplayTiming(_slideDisplayTiming);
    game.setAutoPlayMode(_autoPlayMode);
    game.setAutoPlaySeed(_autoPlaySeed);
    game.offset = effectiveMusicOffsetSeconds;
    game.hitSoundOffset = _hitSoundOffsetMs / 1000.0;
    game.hitSoundEnabled = _hitSoundEnabled;
    game.judgementSoundEnabled = _judgementSoundEnabled;
    game.setJudgementSoundVolumes(_judgementSoundVolumes);
    game.setPlaying(_isPlaying);
    game.setAudioAsset(audioAsset);
    game.setAudioFilePath(audioFilePath);
    game.setBackgroundImageProvider(backgroundImageProvider);
    game.setPlaybackRate(_playbackRate);
    game.setMusicVolume(effectiveMusicVolume);
    game.setHitSoundVolume(_hitSoundVolume);
    game.setBackgroundMode(_backgroundMode);
    game.setBackgroundOpacity(_backgroundOpacity);
    game.setSlideTransform(
      mirrorMode: _mirrorMode,
      rotationSteps: _rotationSteps,
      slidePathStyle: _slidePathStyle,
    );
    game.noteAppearRate = _noteAppearRate;
    game.tapScale = _tapScale;
    game.holdScale = _holdScale;
    game.touchScale = _touchScale;
    game.slideScale = _slideScale;
    game.rotateSlideStar = _rotateSlideStar;
    game.pinkSlideStar = _pinkSlideStar;
    game.standardBreakSlide = _standardBreakSlide;
    game.hideSlideTrack = _hideSlideTrack;
    game.practiceEnd = _loop?.end;
    game.hideSlideHead = hideSlideHead;
    game.noteMask = noteMask;
    game.highlightExNotes = _highlightExNotes;
    game.showApproachLine = _showApproachLine;
    game.showHitEffects = _showHitEffects;
    game.setShowJudgementDisplay(_showJudgementDisplay);
    game.setJudgementDisplayMode(_judgementDisplayMode);
    game.showAchievementRate = _showAchievementRate;
    game.centerDisplayMode = _centerDisplayMode;
    game.topRightDisplayMode = _topRightDisplayMode;
    final bool assetRebuildPending =
        game.noteStyle != _noteStyle ||
        game.holdStyle != _holdStyle ||
        game.slideStyle != _slideStyle ||
        game.customNoteSkin != _customNoteSkin;
    game.setHitEffectStyle(_hitEffectStyle);
    game.setNoteStyle(_noteStyle);
    game.setHoldStyle(_holdStyle);
    game.setSlideStyle(_slideStyle);
    game.setCustomNoteSkin(_customNoteSkin);
    game.setCustomHitSoundPath(_customHitSoundPath);
    game.setCustomJudgementSounds(_customJudgementSounds);
    game.showCornerInfo = _showCornerInfo;
    game.showDetailedPerformanceInfo = _showDetailedPerformanceInfo;
    if (!assetRebuildPending) {
      game.invalidateNotes();
    }
    if (resyncAudio) {
      game.seek(game.chartTime, syncAudio: true);
    }
  }

  double _computeMeasureTime(double time, {required bool forward}) {
    final t = time.isFinite ? time : 0.0;
    if (chart.timingChanges.isEmpty) {
      return t;
    }
    final epsilon = 1e-6;
    final clampedTime = t < 0 ? 0.0 : t;

    if (forward) {
      final beats = ChartTimingMapper.beatsAtTime(chart, clampedTime);
      double boundaryBeats = (beats / 4.0).floorToDouble() * 4.0 + 4.0;
      double boundaryTime = ChartTimingMapper.timeAtBeats(chart, boundaryBeats);
      if (boundaryTime <= clampedTime + epsilon) {
        boundaryBeats += 4.0;
        boundaryTime = ChartTimingMapper.timeAtBeats(chart, boundaryBeats);
      }
      return boundaryTime;
    } else {
      const double tolerance = 0.2;
      final beats = ChartTimingMapper.beatsAtTime(
        chart,
        (clampedTime - tolerance).clamp(0.0, double.infinity),
      );
      final targetBeats = (beats / 4.0).floorToDouble() * 4.0;
      final boundaryTime = ChartTimingMapper.timeAtBeats(chart, targetBeats);
      return boundaryTime < 0 ? 0.0 : boundaryTime;
    }
  }

  static double _computeTotalDuration(MaiChart chart) {
    return computeChartContentEndTime(chart);
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _seekGeneration++;
    _game?.onPracticeEnd = null;
    _isPlaying = false;
    _applyToGame();
    _pollTimer?.cancel();
    _pollTimer = null;
    _game = null;
    timeNotifier.dispose();
    super.dispose();
  }
}

class SimaiPlayer extends StatefulWidget {
  final SimaiPlayerController controller;
  final VoidCallback? onReady;
  final ValueChanged<Object>? onError;
  final TextStyle? displayFont;
  final SimaiTextStyleResolver? textStyleResolver;
  final Widget? backgroundVideo;

  const SimaiPlayer({
    super.key,
    required this.controller,
    this.onReady,
    this.onError,
    this.displayFont,
    this.textStyleResolver,
    this.backgroundVideo,
  });

  @override
  State<SimaiPlayer> createState() => _SimaiPlayerState();
}

class _SimaiPlayerState extends State<SimaiPlayer> {
  // 禁止 GameWidget 抢占焦点，避免 Flame 1.37.0 吞掉系统音量键与返回键。
  late final FocusNode _gameFocusNode = FocusNode(
    canRequestFocus: false,
    skipTraversal: true,
  );
  late SimaiGame _game;
  bool _showSourceOverlay = false;
  bool _loadErrorReported = false;
  int _loadGeneration = 0;

  void toggleSourceOverlay() {
    setState(() => _showSourceOverlay = !_showSourceOverlay);
  }

  @override
  void initState() {
    super.initState();
    _initializeGame();
  }

  void _initializeGame() {
    _loadErrorReported = false;
    final loadGeneration = ++_loadGeneration;
    final controller = widget.controller;
    _game = SimaiGame(
      chart: controller.chart,
      isPlaying: controller.isPlaying,
      ringApproachTime: controller.approachTime,
      touchApproachTime: controller.touchApproachTime,
      slideDisplayTiming: controller.slideDisplayTiming,
      autoPlayMode: controller.autoPlayMode,
      autoPlaySeed: controller.autoPlaySeed,
      playbackRate: controller.playbackRate,
      musicVolume: controller.effectiveMusicVolume,
      hitSoundVolume: controller.hitSoundVolume,
      hitSoundOffset: controller.hitSoundOffsetMs / 1000.0,
      hitSoundEnabled: controller.hitSoundEnabled,
      judgementSoundEnabled: controller.judgementSoundEnabled,
      judgementSoundVolumes: controller.judgementSoundVolumes,
      backgroundMode: controller.backgroundMode,
      backgroundOpacity: controller.backgroundOpacity,
      mirrorMode: controller.mirrorMode,
      rotateSlideStar: controller.rotateSlideStar,
      pinkSlideStar: controller.pinkSlideStar,
      standardBreakSlide: controller.standardBreakSlide,
      hideSlideTrack: controller.hideSlideTrack,
      highlightExNotes: controller.highlightExNotes,
      showApproachLine: controller.showApproachLine,
      showHitEffects: controller.showHitEffects,
      hitEffectStyle: controller.hitEffectStyle,
      showJudgementDisplay: controller.showJudgementDisplay,
      judgementDisplayMode: controller.judgementDisplayMode,
      showAchievementRate: controller.showAchievementRate,
      centerDisplayMode: controller.centerDisplayMode,
      topRightDisplayMode: controller.topRightDisplayMode,
      noteStyle: controller.noteStyle,
      holdStyle: controller.holdStyle,
      slideStyle: controller.slideStyle,
      customNoteSkin: controller.customNoteSkin,
      customHitSoundPath: controller.customHitSoundPath,
      customJudgementSounds: controller.customJudgementSounds,
      showCornerInfo: controller.showCornerInfo,
      showDetailedPerformanceInfo: controller.showDetailedPerformanceInfo,
      hasVideoBackground: widget.backgroundVideo != null,
      initialChartTime: controller.initialChartTime,
      offset: controller.effectiveMusicOffsetSeconds,
      audioAsset: controller.audioAsset,
      audioFilePath: controller.audioFilePath,
      backgroundImageProvider: controller.backgroundImageProvider,
      displayFont: widget.displayFont,
      textStyleResolver: widget.textStyleResolver,
    );
    controller._attachGame(_game);
    unawaited(
      _game.loaded.then(
        (_) async {
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || loadGeneration != _loadGeneration) return;
          widget.onReady?.call();
        },
        onError: (Object error, StackTrace stackTrace) {
          // 加载错误由 GameWidget 的 errorBuilder 显示。
          debugPrint('Simai player load failed: $error');
          if (!mounted || loadGeneration != _loadGeneration) return;
          widget.onError?.call(error);
        },
      ),
    );
  }

  @override
  void didUpdateWidget(SimaiPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(widget.controller, oldWidget.controller)) {
      oldWidget.controller._detachGame(_game);
      _initializeGame();
    } else if ((widget.backgroundVideo != null) !=
        (oldWidget.backgroundVideo != null)) {
      _game.setHasVideoBackground(widget.backgroundVideo != null);
    }
  }

  @override
  void dispose() {
    widget.controller._detachGame(_game);
    _gameFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: Colors.black),
        if (widget.backgroundVideo != null)
          LayoutBuilder(
            builder: (context, constraints) {
              final diameter =
                  math.min(constraints.maxWidth, constraints.maxHeight) *
                  _game.chartRadiusRatio *
                  1.05;
              return Center(
                child: SizedBox.square(
                  dimension: diameter,
                  child: ClipOval(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        widget.backgroundVideo!,
                        // 用纯色遮罩调节视频背景亮度，避免 Opacity 触发离屏 saveLayer。
                        ListenableBuilder(
                          listenable: widget.controller,
                          builder: (context, _) {
                            final opacity = widget.controller.backgroundOpacity
                                .clamp(0.0, 1.0)
                                .toDouble();
                            if (opacity >= 1.0) {
                              return const SizedBox.shrink();
                            }
                            return ColoredBox(
                              color: Colors.black.withValues(
                                alpha: (1.0 - opacity)
                                    .clamp(0.0, 1.0)
                                    .toDouble(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        GameWidget(
          game: _game,
          focusNode: _gameFocusNode,
          autofocus: false,
          errorBuilder: (context, error) {
            // Flame 的 loaded 只在成功时完成，失败必须从加载器入口上报。
            if (!_loadErrorReported) {
              _loadErrorReported = true;
              final generation = _loadGeneration;
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || generation != _loadGeneration) return;
                widget.onError?.call(error);
              });
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  '谱面预览加载失败，请退出后重试。\n$error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            );
          },
        ),
        if (_showSourceOverlay)
          _SimaiSourceOverlay(
            controller: widget.controller,
            onClose: () => setState(() => _showSourceOverlay = false),
          ),
      ],
    );
  }
}

class _SourceMeasure {
  final int measure;
  final double time;
  final List<_SourceToken> tokens;

  const _SourceMeasure({
    required this.measure,
    required this.time,
    required this.tokens,
  });

  String get source => tokens.map((token) => token.text).join(',');
}

class _SourceToken {
  final double time;
  final String text;

  const _SourceToken({required this.time, required this.text});
}

class _SimaiSourceOverlay extends StatefulWidget {
  final SimaiPlayerController controller;
  final VoidCallback onClose;

  const _SimaiSourceOverlay({required this.controller, required this.onClose});

  @override
  State<_SimaiSourceOverlay> createState() => _SimaiSourceOverlayState();
}

class _SimaiSourceOverlayState extends State<_SimaiSourceOverlay> {
  late final List<_SourceMeasure> _measures = _buildMeasures();
  late final ScrollController _scrollController;
  late final List<GlobalKey> _measureKeys;
  int _lastCurrentIndex = -1;
  bool _userControllingScroll = false;
  int _jumpGeneration = 0;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _measureKeys = List.generate(_measures.length, (_) => GlobalKey());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  List<_SourceMeasure> _buildMeasures() {
    final chart = widget.controller.chart;
    final grouped = <int, List<_SourceToken>>{};
    for (int i = 0; i < chart.noteCollections.length; i++) {
      final collection = chart.noteCollections[i];
      if (collection.isEmpty) continue;
      final measure =
          (ChartTimingMapper.beatsAtTime(chart, collection.time) / 4).floor();
      String text;
      final source = chart.sourceNoteStatements;
      if (source != null && i < source.length) {
        text = source[i].replaceAll(RegExp(r'\s+'), ' ').trim();
      } else {
        final writer = StringBuffer();
        Serializer.serializeNoteCollection(collection, writer);
        text = writer.toString();
      }
      grouped
          .putIfAbsent(measure, () => [])
          .add(_SourceToken(time: collection.time, text: text));
    }
    return grouped.entries.map((entry) {
      entry.value.sort((a, b) => a.time.compareTo(b.time));
      return _SourceMeasure(
        measure: entry.key,
        time: ChartTimingMapper.timeAtBeats(chart, entry.key * 4.0),
        tokens: List.unmodifiable(entry.value),
      );
    }).toList()..sort((a, b) => a.time.compareTo(b.time));
  }

  int _currentMeasureIndex(double time) {
    if (_measures.isEmpty) return 0;
    int lo = 0;
    int hi = _measures.length - 1;
    while (lo <= hi) {
      final mid = (lo + hi) >> 1;
      if (_measures[mid].time <= time + 1e-7) {
        lo = mid + 1;
      } else {
        hi = mid - 1;
      }
    }
    return hi.clamp(0, _measures.length - 1);
  }

  void _followCurrent(int index) {
    if (index == _lastCurrentIndex) return;
    _lastCurrentIndex = index;
    if (_userControllingScroll) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final targetContext = _measureKeys[index].currentContext;
      if (targetContext == null) return;
      Scrollable.ensureVisible(
        targetContext,
        alignment: 0.45,
        duration: const Duration(milliseconds: 320),
        curve: Curves.easeOutCubic,
      );
    });
  }

  /// 一键跳回当前正在播放的小节；若目标小节已滚出 ListView 视口，
  /// 先按比例估算跳入附近区域，再在帧后最多收敛 3 次直到精准对齐。
  void _jumpToCurrentMeasure() {
    if (!mounted || _measures.isEmpty || !_scrollController.hasClients) return;
    final currentIndex = _currentMeasureIndex(
      widget.controller.timeNotifier.value,
    );
    _userControllingScroll = false;
    _lastCurrentIndex = currentIndex;
    final int generation = ++_jumpGeneration;

    final targetContext = _measureKeys[currentIndex].currentContext;
    if (targetContext != null) {
      unawaited(
        Scrollable.ensureVisible(
          targetContext,
          alignment: 0.45,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        ),
      );
      return;
    }

    final position = _scrollController.position;
    if (!position.hasContentDimensions) return;
    final totalExtent = position.maxScrollExtent + position.viewportDimension;
    final estimatedOffset =
        (((currentIndex + 0.5) / _measures.length) * totalExtent -
                position.viewportDimension * 0.45)
            .clamp(position.minScrollExtent, position.maxScrollExtent)
            .toDouble();
    _scrollController.jumpTo(estimatedOffset);
    _convergeJumpToMeasure(generation, 3);
  }

  void _convergeJumpToMeasure(int generation, int remainingAttempts) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          generation != _jumpGeneration ||
          _userControllingScroll ||
          !_scrollController.hasClients ||
          _measures.isEmpty) {
        return;
      }
      final targetIndex = _currentMeasureIndex(
        widget.controller.timeNotifier.value,
      );
      _lastCurrentIndex = targetIndex;

      final targetContext = _measureKeys[targetIndex].currentContext;
      if (targetContext != null) {
        unawaited(
          Scrollable.ensureVisible(
            targetContext,
            alignment: 0.45,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
          ),
        );
        return;
      }
      if (remainingAttempts <= 0) return;

      final position = _scrollController.position;
      if (!position.hasContentDimensions) return;

      // 扫描当前已挂载小节的下标区间与平均高度，沿目标方向步进逼近。
      int? minMounted;
      int? maxMounted;
      double mountedHeightSum = 0.0;
      int mountedCount = 0;
      for (int i = 0; i < _measureKeys.length; i++) {
        final box =
            _measureKeys[i].currentContext?.findRenderObject() as RenderBox?;
        if (box == null || !box.attached || !box.hasSize) continue;
        minMounted ??= i;
        maxMounted = i;
        mountedHeightSum += box.size.height;
        mountedCount++;
      }

      double nextOffset;
      if (minMounted != null && maxMounted != null) {
        if (targetIndex >= minMounted && targetIndex <= maxMounted) {
          return;
        }
        final double avgItemHeight = mountedCount > 0
            ? (mountedHeightSum / mountedCount).clamp(32.0, 600.0).toDouble()
            : 80.0;
        final double midMounted = (minMounted + maxMounted) / 2.0;
        final double indexDelta = targetIndex - midMounted;
        final double rawStep = indexDelta * avgItemHeight;
        final double minStep = position.viewportDimension * 0.5;
        final double step = rawStep.abs() < minStep
            ? (indexDelta < 0 ? -minStep : minStep)
            : rawStep;
        nextOffset = position.pixels + step;
      } else {
        final totalExtent =
            position.maxScrollExtent + position.viewportDimension;
        nextOffset =
            ((targetIndex + 0.5) / _measures.length) * totalExtent -
            position.viewportDimension * 0.45;
      }

      final clampedOffset = nextOffset
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if ((clampedOffset - position.pixels).abs() < 1.0) return;
      _scrollController.jumpTo(clampedOffset);
      _convergeJumpToMeasure(generation, remainingAttempts - 1);
    });
  }

  void _snapToNearestMeasure() {
    if (!mounted || _measures.isEmpty) return;
    final overlayBox = context.findRenderObject() as RenderBox?;
    if (overlayBox == null) return;
    final overlayCenter = overlayBox
        .localToGlobal(Offset(0, overlayBox.size.height / 2))
        .dy;
    int? nearestIndex;
    double nearestDistance = double.infinity;
    for (int i = 0; i < _measureKeys.length; i++) {
      final box =
          _measureKeys[i].currentContext?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) continue;
      final center = box.localToGlobal(Offset(0, box.size.height / 2)).dy;
      final distance = (center - overlayCenter).abs();
      if (distance < nearestDistance) {
        nearestDistance = distance;
        nearestIndex = i;
      }
    }
    if (nearestIndex == null) return;
    if (nearestDistance < 1.0) return;
    final targetContext = _measureKeys[nearestIndex].currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      alignment: 0.5,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.9),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onClose,
        child: SafeArea(
          child: _measures.isEmpty
              ? const Center(
                  child: Text(
                    'No source mapping',
                    style: TextStyle(color: Colors.white70),
                  ),
                )
              : ValueListenableBuilder<double>(
                  valueListenable: widget.controller.timeNotifier,
                  builder: (context, time, _) {
                    final currentIndex = _currentMeasureIndex(time);
                    _followCurrent(currentIndex);
                    return Stack(
                      children: [
                        NotificationListener<ScrollNotification>(
                          onNotification: (notification) {
                            if (notification is ScrollStartNotification &&
                                notification.dragDetails != null) {
                              _userControllingScroll = true;
                              _jumpGeneration++;
                            } else if (notification is ScrollEndNotification) {
                              final wasUserControlled = _userControllingScroll;
                              _userControllingScroll = false;
                              if (wasUserControlled) _snapToNearestMeasure();
                            }
                            return false;
                          },
                          child: ListView.builder(
                            controller: _scrollController,
                            physics: const ClampingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(0, 24, 0, 76),
                            itemCount: _measures.length,
                            itemBuilder: (context, index) => KeyedSubtree(
                              key: _measureKeys[index],
                              child: _buildMeasure(
                                context,
                                _measures[index],
                                time,
                                index == currentIndex,
                              ),
                            ),
                          ),
                        ),
                        // 悬浮定位按钮：外层拦截点击避免冒泡触发背景关闭浮层。
                        Positioned(
                          right: 14,
                          bottom: 14,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {},
                            child: FilledButton.tonalIcon(
                              onPressed: _jumpToCurrentMeasure,
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(
                                  0xFF1F2937,
                                ).withValues(alpha: 0.94),
                                foregroundColor: const Color(0xFFFFD54F),
                                side: BorderSide(
                                  color: const Color(
                                    0xFFFFD54F,
                                  ).withValues(alpha: 0.55),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: const StadiumBorder(),
                                elevation: 4,
                                shadowColor: Colors.black87,
                                splashFactory: NoSplash.splashFactory,
                              ),
                              icon: const Icon(
                                Icons.my_location_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                '跳转到当前',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildMeasure(
    BuildContext context,
    _SourceMeasure measure,
    double time,
    bool current,
  ) {
    int activeToken = 0;
    for (int i = 1; i < measure.tokens.length; i++) {
      if (measure.tokens[i].time <= time + 1e-7) activeToken = i;
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onClose,
      onLongPress: () async {
        final messenger = ScaffoldMessenger.maybeOf(context);
        await Clipboard.setData(ClipboardData(text: measure.source));
        if (!mounted) return;
        messenger?.showSnackBar(
          SnackBar(
            content: Text('已复制 M${measure.measure + 1}'),
            duration: const Duration(seconds: 1),
          ),
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: current
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: current ? Border.all(color: Colors.white38, width: 1) : null,
        ),
        child: Row(
          children: [
            SizedBox(
              width: 66,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _formatOverlayTime(measure.time),
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'M${measure.measure + 1}',
                    style: TextStyle(
                      color: current ? Colors.white : Colors.white60,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (int i = 0; i < measure.tokens.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 3,
                        vertical: 2,
                      ),
                      decoration: current && i == activeToken
                          ? BoxDecoration(
                              color: const Color(0xFFFFD54F),
                              borderRadius: BorderRadius.circular(3),
                            )
                          : null,
                      child: Text(
                        '${measure.tokens[i].text}${i == measure.tokens.length - 1 ? '' : ','}',
                        style: TextStyle(
                          color: current && i == activeToken
                              ? Colors.black
                              : current
                              ? Colors.white
                              : Colors.white54,
                          fontSize: 12,
                          fontWeight: current && i == activeToken
                              ? FontWeight.bold
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: '从此处播放',
              onPressed: () async {
                await widget.controller.seek(measure.time, syncAudio: true);
                widget.controller.play();
              },
              icon: const Icon(Icons.play_arrow, color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatOverlayTime(double seconds) {
    final value = seconds.clamp(0.0, double.infinity).round();
    return '${value ~/ 60}:${(value % 60).toString().padLeft(2, '0')}';
  }
}

typedef SimaiCustomSettingBuilder = Widget Function(
  BuildContext context,
  SimaiPlayerController controller,
  VoidCallback onChanged,
);

typedef SimaiSwitchBuilder = Widget Function(
  BuildContext context,
  bool value,
  ValueChanged<bool>? onChanged,
);

class SimaiPlayerPage extends StatefulWidget {
  final SimaiPlayerController controller;
  final SimaiGameplayController? gameplayController;
  final String? title;
  /// 竖屏预览标题栏扩展，不改变游玩和导出使用的曲名。
  final Widget? previewTitle;
  /// 预览首帧就绪后触发（不阻塞加载）。
  final VoidCallback? onPreviewReady;
  final Widget Function(ButtonStyle style)? notesAction;
  final Widget Function(ButtonStyle style)? practiceAction;
  /// 合并后的竖屏顶栏「谱面工具」入口，传入时替换 notes / practice / 源码三枚独立按钮。
  final Widget Function(ButtonStyle style, VoidCallback toggleSourceOverlay)?
      toolsAction;
  final VoidCallback? onBack;
  final bool disposeController;
  final SimaiVideoMetadata? videoExportMetadata;
  final SimaiVideoExportOptions videoExportOptions;
  final SimaiVideoExportSettings? videoExportSettings;
  final ValueChanged<SimaiVideoExportSettings>? onVideoExportSettingsChanged;
  final Future<String?> Function()? resolveVideoExportAudio;
  final Future<String?> Function()? checkCachedPvFilePath;
  final SimaiVideoExportPvDownloader? downloadPvFilePath;
  final Widget Function(
    BuildContext context,
    String pvVideoPath,
    ValueListenable<double> timeListenable,
    bool isPlaying,
  )?
  pvPreviewBuilder;
  final ValueChanged<SimaiVideoExportResult>? onVideoExported;
  final Future<String?> Function()? requestGalleryPermission;
  final Widget? beforeTimeline;
  final Widget? extraDisplaySettings;
  final SimaiCustomSettingBuilder? customNoteSkinSettingBuilder;
  final SimaiCustomSettingBuilder? customHitSoundSettingBuilder;
  final SimaiCustomSettingBuilder? customJudgementSoundSettingBuilder;
  final TextStyle? displayFont;
  final SimaiTextStyleResolver? textStyleResolver;
  final Future<void> Function()? prepareFonts;
  final SimaiSwitchBuilder? switchBuilder;
  final Widget? backgroundVideo;
  final bool hasPvBackground;
  final bool initialExportUsePvBackground;
  final String? initialExportPvVideoPath;
  final Future<void> Function()? onEnterGameplay;
  final Future<void> Function()? onExitGameplay;

  const SimaiPlayerPage({
    super.key,
    required this.controller,
    this.gameplayController,
    this.title,
    this.previewTitle,
    this.onPreviewReady,
    this.notesAction,
    this.practiceAction,
    this.toolsAction,
    this.onBack,
    this.disposeController = true,
    this.videoExportMetadata,
    this.videoExportOptions = const SimaiVideoExportOptions(),
    this.videoExportSettings,
    this.onVideoExportSettingsChanged,
    this.resolveVideoExportAudio,
    this.checkCachedPvFilePath,
    this.downloadPvFilePath,
    this.pvPreviewBuilder,
    this.onVideoExported,
    this.requestGalleryPermission,
    this.beforeTimeline,
    this.extraDisplaySettings,
    this.customNoteSkinSettingBuilder,
    this.customHitSoundSettingBuilder,
    this.customJudgementSoundSettingBuilder,
    this.displayFont,
    this.textStyleResolver,
    this.prepareFonts,
    this.switchBuilder,
    this.backgroundVideo,
    this.hasPvBackground = false,
    this.initialExportUsePvBackground = false,
    this.initialExportPvVideoPath,
    this.onEnterGameplay,
    this.onExitGameplay,
  });

  @override
  State<SimaiPlayerPage> createState() => _SimaiPlayerPageState();
}

class _SimaiPlayerPageState extends State<SimaiPlayerPage> {
  bool _isLoading = true;
  Object? _loadError;
  bool _showControls = true;
  Timer? _hideTimer;
  bool _isFullScreen = false;
  bool _isLocked = false;
  bool _isManualExit = false;
  Orientation? _observedOrientation;
  bool _isHorizontalSeeking = false;
  bool _wasPlayingBeforeHorizontalSeek = false;
  double _horizontalSeekStartTime = 0.0;
  double _horizontalSeekDragPx = 0.0;
  double? _horizontalSeekTargetTime;
  bool _videoExportAvailable = false;
  bool _videoExportSupportChecking = false;
  bool _videoExportInProgress = false;
  bool _drawerVisualExpanded = true;
  bool _drawerAudioExpanded = true;
  bool _drawerTypeScalesExpanded = false;
  int _videoSupportGeneration = 0;
  SimaiGameplayController? _ownedGameplayController;
  late final GlobalKey<_SimaiPlayerState> _playerKey;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final PageStorageBucket _settingsDrawerStorageBucket = PageStorageBucket();

  @override
  void initState() {
    super.initState();
    _playerKey = GlobalKey<_SimaiPlayerState>();
    widget.controller.onToggleFullScreen = _toggleFullScreen;
    widget.controller.addListener(_onControllerChanged);
    _startHideTimer();
    _checkVideoExportSupport();
  }

  @override
  void didUpdateWidget(SimaiPlayerPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.controller != oldWidget.controller) {
      _disposeOwnedGameplayController();
      oldWidget.controller.removeListener(_onControllerChanged);
      oldWidget.controller.onToggleFullScreen = null;
      widget.controller.addListener(_onControllerChanged);
      widget.controller.onToggleFullScreen = _toggleFullScreen;
      _isLoading = true;
    }
    if (widget.gameplayController != oldWidget.gameplayController) {
      _disposeOwnedGameplayController();
    }
    if (widget.videoExportMetadata != oldWidget.videoExportMetadata) {
      _checkVideoExportSupport();
    }
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _disposeOwnedGameplayController();
    widget.controller.removeListener(_onControllerChanged);
    widget.controller.onToggleFullScreen = null;
    if (_isFullScreen) {
      widget.controller.isFullScreen = false;
      unawaited(FullScreenUtils.exitFullScreen());
    }
    if (widget.disposeController) {
      widget.controller.dispose();
    }
    super.dispose();
  }

  void _disposeOwnedGameplayController() {
    _ownedGameplayController?.dispose();
    _ownedGameplayController = null;
  }

  SimaiGameplayController _resolveGameplayController() {
    final supplied = widget.gameplayController;
    if (supplied != null) return supplied;
    return _ownedGameplayController ??= SimaiGameplayController(
      chart: widget.controller.chart,
      audioAsset: widget.controller.audioAsset,
      audioFilePath: widget.controller.audioFilePath,
      backgroundImageProvider: widget.controller.backgroundImageProvider,
      initialChartTime: widget.controller.initialChartTime,
      title: widget.title ?? widget.controller.title,
      settings: SimaiGameplaySettings(
        noteSpeed: widget.controller.speed,
        touchSpeed: widget.controller.touchSpeed,
        slideDisplayTiming: widget.controller.slideDisplayTiming,
        musicOffsetMs: widget.controller.musicOffsetMs,
        hitSoundOffsetMs: widget.controller.hitSoundOffsetMs,
        musicVolume: widget.controller.musicVolume,
        hitSoundVolume: widget.controller.hitSoundVolume,
        judgementSoundEnabled: widget.controller.judgementSoundEnabled,
        judgementSoundVolumes: widget.controller.judgementSoundVolumes,
        customJudgementSounds: widget.controller.customJudgementSounds,
        customHitSoundPath: widget.controller.customHitSoundPath,
        mirrorMode: widget.controller.mirrorMode,
        backgroundMode: widget.controller.backgroundMode,
        backgroundOpacity: widget.controller.backgroundOpacity,
        centerDisplayMode: SimaiGameplayCenterDisplayMode.fromNameOrLegacy(
          widget.controller.centerDisplayMode.name,
        ),
        topRightDisplayMode: SimaiGameplayCenterDisplayMode.fromNameOrLegacy(
          widget.controller.topRightDisplayMode.name,
        ),
        noteStyle: widget.controller.noteStyle,
        holdStyle: widget.controller.holdStyle,
        slideStyle: widget.controller.slideStyle,
        customNoteSkin: widget.controller.customNoteSkin,
        rotateSlideStar: widget.controller.rotateSlideStar,
        pinkSlideStar: widget.controller.pinkSlideStar,
        standardBreakSlide: widget.controller.standardBreakSlide,
        hideSlideTrack: widget.controller.hideSlideTrack,
        highlightExNotes: widget.controller.highlightExNotes,
        judgementDisplayMode: widget.controller.judgementDisplayMode,
        showApproachLine: widget.controller.showApproachLine,
        showHitEffects: widget.controller.showHitEffects,
        hitEffectStyle: widget.controller.hitEffectStyle,
      ),
    );
  }

  void _onControllerChanged() {
    setState(() {});
  }

  void _onPlayerReady() {
    if (!mounted || !_isLoading) return;
    setState(() => _isLoading = false);
    _startHideTimer();
    widget.onPreviewReady?.call();
  }

  Future<void> _checkVideoExportSupport() async {
    final generation = ++_videoSupportGeneration;
    if (widget.videoExportMetadata == null) {
      if (mounted && (_videoExportAvailable || _videoExportSupportChecking)) {
        setState(() {
          _videoExportAvailable = false;
          _videoExportSupportChecking = false;
        });
      }
      return;
    }
    if (mounted) {
      setState(() => _videoExportSupportChecking = true);
    }
    final exporter = SimaiVideoExporter.instance;
    final supported720 = await exporter.isSupported(
      quality: SimaiVideoQuality.hd720,
    );
    bool supported = supported720;
    if (!supported) {
      supported = await exporter.isSupported(
        quality: SimaiVideoQuality.fullHd1080,
      );
    }
    if (!mounted || generation != _videoSupportGeneration) return;
    setState(() {
      _videoExportAvailable = supported;
      _videoExportSupportChecking = false;
    });
  }

  Future<void> _startVideoExport() async {
    if (_videoExportInProgress) return;
    final metadata = widget.videoExportMetadata;
    if (metadata == null) return;
    final onVideoExported = widget.onVideoExported;
    setState(() => _videoExportInProgress = true);
    try {
      await Navigator.of(context).push<SimaiVideoExportResult>(
        MaterialPageRoute(
          builder: (context) => SimaiVideoExportPage(
            controller: widget.controller,
            metadata: metadata,
            initialOptions: widget.videoExportOptions,
            initialSettings: widget.videoExportSettings,
            onSettingsChanged: widget.onVideoExportSettingsChanged,
            resolveAudioFilePath: widget.resolveVideoExportAudio,
            checkCachedPvFilePath: widget.checkCachedPvFilePath,
            downloadPvFilePath: widget.downloadPvFilePath,
            pvPreviewBuilder: widget.pvPreviewBuilder,
            initialUsePvBackground: widget.initialExportUsePvBackground,
            initialPvVideoPath: widget.initialExportPvVideoPath,
            customNoteSkinSettingBuilder: widget.customNoteSkinSettingBuilder,
            customHitSoundSettingBuilder: widget.customHitSoundSettingBuilder,
            customJudgementSoundSettingBuilder:
                widget.customJudgementSoundSettingBuilder,
            switchBuilder: widget.switchBuilder,
            task:
                SimaiVideoExporter.instance.activeTask ??
                SimaiVideoExporter.instance.lastCompletedTask,
            displayFont: widget.displayFont,
            textStyleResolver: widget.textStyleResolver,
            prepareFonts: widget.prepareFonts,
            requestGalleryPermission: widget.requestGalleryPermission,
            onVideoExported: (result) {
              if (onVideoExported != null) {
                onVideoExported(result);
                return;
              }
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    result.savedToGallery
                        ? '视频已直接保存到系统相册'
                        : '视频已导出：${result.path}',
                  ),
                ),
              );
            },
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _videoExportInProgress = false);
    }
  }

  Future<void> _openVideoExportFromDrawer(BuildContext drawerContext) async {
    Navigator.of(drawerContext).pop();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await _startVideoExport();
  }

  Future<void> _openGameplayFromDrawer(BuildContext drawerContext) async {
    final gameplayController = _resolveGameplayController()
      ..preview = widget.controller
      ..practiceRounds = 0
      ..failedAt = null;
    Navigator.of(drawerContext).pop();
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    await widget.controller.pause();
    if (!mounted) return;
    // 进入游玩流程前挂起预览轮询，退出后在 finally 中恢复。
    widget.controller.setGameplaySuspended(true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) => SimaiGameplayFlowPage(
            controller: gameplayController,
            disposeController: false,
            onEnterGameplay: widget.onEnterGameplay,
            onExitGameplay: widget.onExitGameplay,
          ),
        ),
      );
    } finally {
      if (mounted) widget.controller.setGameplaySuspended(false);
    }
    if (!mounted) return;
    final failed = gameplayController.failedAt;
    if (failed != null) {
      final ctrl = widget.controller;
      await ctrl.startLoop(
        math.max(0, failed - 5),
        math.min(ctrl.chartInfo.totalDuration, failed + 10),
        math.min(1, gameplayController.settings.playbackRate),
        false,
      );
    }
  }

  void _startHideTimer() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && widget.controller.isPlaying) {
        setState(() {
          _showControls = false;
        });
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideTimer();
    }
  }

  void _toggleLock() {
    setState(() {
      _isLocked = !_isLocked;
      _showControls = true;
    });
    _startHideTimer();
  }

  void _startHorizontalSeek(DragStartDetails details) {
    if (_isLocked || _isLoading) return;
    final total = widget.controller.chartInfo.totalDuration;
    if (total <= 0 || !total.isFinite) return;
    _hideTimer?.cancel();
    final current = widget.controller.chartTime.clamp(0.0, total).toDouble();
    final wasPlaying = widget.controller.isPlaying;
    setState(() {
      _isHorizontalSeeking = true;
      _wasPlayingBeforeHorizontalSeek = wasPlaying;
      _horizontalSeekStartTime = current;
      _horizontalSeekDragPx = 0.0;
      _horizontalSeekTargetTime = current;
    });
    if (wasPlaying) {
      unawaited(widget.controller.pause());
    }
  }

  void _updateHorizontalSeek(DragUpdateDetails details) {
    if (!_isHorizontalSeeking) return;
    final total = widget.controller.chartInfo.totalDuration;
    if (total <= 0 || !total.isFinite) return;
    _horizontalSeekDragPx += details.primaryDelta ?? 0.0;
    final width = MediaQuery.sizeOf(context).width.clamp(1.0, 10000.0);
    final target =
        (_horizontalSeekStartTime + total * _horizontalSeekDragPx / width)
            .clamp(0.0, total)
            .toDouble();
    setState(() => _horizontalSeekTargetTime = target);
    unawaited(widget.controller.seek(target, syncAudio: false));
  }

  Future<void> _finishHorizontalSeek() async {
    if (!_isHorizontalSeeking) return;
    final target = _horizontalSeekTargetTime;
    final shouldResume = _wasPlayingBeforeHorizontalSeek;
    setState(() {
      _isHorizontalSeeking = false;
      _wasPlayingBeforeHorizontalSeek = false;
      _horizontalSeekTargetTime = null;
    });
    if (target != null) {
      await widget.controller.seek(target, syncAudio: true);
    }
    if (mounted && shouldResume && !_isHorizontalSeeking) {
      await widget.controller.play();
    }
    if (mounted && _showControls) {
      _startHideTimer();
    }
  }

  static String _formatSeekSeconds(double seconds) {
    final safe = seconds.isFinite ? math.max(0, seconds.round()) : 0;
    final mins = safe ~/ 60;
    final secs = safe % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  static String _formatSeekDelta(double deltaSeconds) {
    final sign = deltaSeconds >= 0 ? '+' : '';
    return '$sign${deltaSeconds.toStringAsFixed(1)}s';
  }

  void _toggleFullScreen() {
    if (_isFullScreen) {
      _exitFullScreenFromControls();
    } else {
      _enterFullScreen();
    }
  }

  Future<void> _enterFullScreen({bool fromDeviceRotation = false}) async {
    setState(() {
      _isFullScreen = true;
      _showControls = true;
      _isManualExit = false;
    });
    widget.controller.isFullScreen = true;
    // 设备已经转到横屏时只切换播放器布局，避免另行锁住横屏方向。
    await FullScreenUtils.enterFullScreen(
      requestLandscape: !fromDeviceRotation,
    );
    if (mounted && _isFullScreen) _startHideTimer();
  }

  void _exitFullScreenFromControls() {
    _isManualExit = true;
    unawaited(_exitFullScreen());
  }

  Future<void> _exitFullScreen() async {
    setState(() {
      _isFullScreen = false;
      _isLocked = false;
    });
    widget.controller.isFullScreen = false;
    await FullScreenUtils.exitFullScreen();
  }

  Widget _buildSettingsDrawer(BuildContext context) {
    final controller = widget.controller;
    final hostTheme = Theme.of(context);
    final colorScheme = hostTheme.brightness == Brightness.dark
        ? hostTheme.colorScheme
        : ColorScheme.fromSeed(
            seedColor: hostTheme.colorScheme.primary,
            brightness: Brightness.dark,
          );

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        colorScheme: colorScheme,
        switchTheme: hostTheme.switchTheme,
        splashFactory: NoSplash.splashFactory,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        textTheme: hostTheme.textTheme.apply(
          bodyColor: colorScheme.onSurface,
          displayColor: colorScheme.onSurface,
        ),
      ),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final colorScheme = theme.colorScheme;

          return Drawer(
            width: 312,
            backgroundColor: const Color(0xFF0C0E12),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 精简头部：标题 + 曲名 + 关闭小圆钮
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '播放设置',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              if (controller.title != null &&
                                  controller.title!.trim().isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  controller.title!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 34,
                          height: 34,
                          child: IconButton(
                            tooltip: '关闭',
                            padding: EdgeInsets.zero,
                            iconSize: 18,
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white.withValues(
                                alpha: 0.08,
                              ),
                              foregroundColor: colorScheme.onSurface,
                              minimumSize: const Size(34, 34),
                              shape: const CircleBorder(),
                              splashFactory: NoSplash.splashFactory,
                              overlayColor: Colors.transparent,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageStorage(
                      bucket: _settingsDrawerStorageBucket,
                      child: ListView(
                        key: const PageStorageKey<String>(
                          'simai_settings_drawer_list',
                        ),
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
                        children: [
                          // 双列快捷功能卡
                          Row(
                            children: [
                              Expanded(
                                child: _buildDrawerActionCard(
                                  context,
                                  leading: const Icon(
                                    Icons.sports_esports_rounded,
                                    size: 18,
                                  ),
                                  title: '谱面游玩',
                                  subtitle: widget.gameplayController == null
                                      ? '开始挑战'
                                      : '游玩与设置',
                                  onTap: () => _openGameplayFromDrawer(context),
                                ),
                              ),
                              if (widget.videoExportMetadata != null) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildDrawerActionCard(
                                    context,
                                    leading: _videoExportInProgress
                                        ? const SimaiExpressiveLoadingIndicator(
                                            size: 18,
                                          )
                                        : const Icon(
                                            Icons.videocam_outlined,
                                            size: 18,
                                          ),
                                    title: '视频导出',
                                    subtitle: _videoExportSupportChecking
                                        ? '正在检查设备'
                                        : _videoExportAvailable
                                        ? '预览与导出'
                                        : '当前暂不支持',
                                    onTap:
                                        _videoExportAvailable &&
                                            !_videoExportInProgress
                                        ? () => _openVideoExportFromDrawer(
                                            context,
                                          )
                                        : null,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          // 分组 1：速度与倍速（最常用置顶）
                          _buildDrawerCard(
                            context,
                            title: '速度与倍速',
                            badge: '最常用',
                            children: [
                              _buildSliderSetting(
                                context,
                                label: 'TAP/HOLD 流速',
                                icon: Icons.speed_rounded,
                                value: controller.speed,
                                min: NoteMotion.minSpeed,
                                max: NoteMotion.sonicSpeedValue,
                                divisions: NoteMotion.speedSliderDivisions,
                                onChanged: (v) => controller.speed = v,
                                valueSuffix: NoteMotion.formatSpeedLabel(
                                  controller.speed,
                                ),
                              ),
                              _buildSliderSetting(
                                context,
                                label: 'TOUCH 流速',
                                icon: Icons.touch_app_outlined,
                                value: controller.touchSpeed,
                                min: NoteMotion.minSpeed,
                                max: NoteMotion.sonicSpeedValue,
                                divisions: NoteMotion.speedSliderDivisions,
                                onChanged: (v) => controller.touchSpeed = v,
                                valueSuffix: NoteMotion.formatSpeedLabel(
                                  controller.touchSpeed,
                                ),
                              ),
                              _buildSliderSetting(
                                context,
                                label: 'SLIDE 显示时机',
                                icon: Icons.schedule_rounded,
                                value: controller.slideDisplayTiming,
                                min: NoteMotion.minSlideDisplayTiming,
                                max: NoteMotion.maxSlideDisplayTiming,
                                divisions:
                                    NoteMotion.slideDisplayTimingDivisions,
                                onChanged: (v) =>
                                    controller.slideDisplayTiming = v,
                                valueSuffix:
                                    NoteMotion.formatSlideDisplayTiming(
                                      controller.slideDisplayTiming,
                                    ),
                              ),
                              _buildSliderSetting(
                                context,
                                label: '音符出现距离',
                                icon: Icons.zoom_out_map_rounded,
                                value: controller.noteAppearRate,
                                min: NoteMotion.minNoteAppearRate,
                                max: NoteMotion.maxNoteAppearRate,
                                divisions: NoteMotion.noteAppearRateDivisions,
                                onChanged: (v) => controller.noteAppearRate = v,
                                valueSuffix:
                                    '${(controller.noteAppearRate * 100).round()}%',
                              ),
                              _buildSliderSetting(
                                context,
                                label: '播放倍速',
                                icon: Icons.slow_motion_video_rounded,
                                value: controller.playbackRate.clamp(0.1, 3.0),
                                min: 0.1,
                                max: 3.0,
                                divisions: 58,
                                onChanged: (v) => controller.playbackRate = v,
                                valueSuffix:
                                    '${controller.playbackRate.toStringAsFixed(2)}x',
                              ),
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  8,
                                ),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (final rate in const [
                                      0.5,
                                      0.75,
                                      1.0,
                                      1.5,
                                      2.0,
                                      3.0,
                                    ])
                                      _buildPlaybackRateChip(
                                        context,
                                        rate: rate,
                                        selected:
                                            (controller.playbackRate - rate)
                                                .abs() <
                                            0.001,
                                        onTap: () =>
                                            controller.playbackRate = rate,
                                      ),
                                  ],
                                ),
                              ),
                              if (widget.extraDisplaySettings != null) ...[
                                Divider(
                                  height: 16,
                                  indent: 16,
                                  endIndent: 16,
                                  color: Colors.white.withValues(alpha: 0.07),
                                ),
                                widget.extraDisplaySettings!,
                              ],
                            ],
                          ),
                          const SizedBox(height: 10),
                          // 分组 2：音符与外观
                          _buildDrawerCard(
                            context,
                            title: '音符与外观',
                            children: [
                              _buildSegmentedSetting<SimaiMirrorMode>(
                                context,
                                label: '镜像',
                                icon: Icons.flip_rounded,
                                value: controller.mirrorMode,
                                segments: const [
                                  ButtonSegment(
                                    value: SimaiMirrorMode.none,
                                    label: Text('无'),
                                  ),
                                  ButtonSegment(
                                    value: SimaiMirrorMode.horizontal,
                                    label: Text('左右'),
                                  ),
                                  ButtonSegment(
                                    value: SimaiMirrorMode.vertical,
                                    label: Text('上下'),
                                  ),
                                  ButtonSegment(
                                    value: SimaiMirrorMode.full,
                                    label: Text('全反'),
                                  ),
                                ],
                                onChanged: (v) => controller.mirrorMode = v,
                              ),
                              const SizedBox(height: 12),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.rotate_right_rounded,
                                      size: 20,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '盘面旋转',
                                        style: theme.textTheme.bodyLarge,
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '-45°',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: controller.rotationSteps <= -4
                                          ? null
                                          : () => controller.rotationSteps =
                                                controller.rotationSteps - 1,
                                      icon: const Icon(
                                        Icons.remove_circle_outline_rounded,
                                        size: 20,
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: controller.rotationSteps == 0
                                          ? null
                                          : () => controller.rotationSteps = 0,
                                      child: SizedBox(
                                        width: 54,
                                        child: Text(
                                          '${controller.rotationSteps > 0 ? '+' : ''}${controller.rotationSteps * 45}°',
                                          textAlign: TextAlign.center,
                                          style: theme.textTheme.labelLarge
                                              ?.copyWith(
                                                color:
                                                    controller.rotationSteps ==
                                                        0
                                                    ? colorScheme
                                                          .onSurfaceVariant
                                                    : colorScheme.primary,
                                                fontWeight: FontWeight.w700,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: '+45°',
                                      visualDensity: VisualDensity.compact,
                                      onPressed: controller.rotationSteps >= 4
                                          ? null
                                          : () => controller.rotationSteps =
                                                controller.rotationSteps + 1,
                                      icon: const Icon(
                                        Icons.add_circle_outline_rounded,
                                        size: 20,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              _buildSegmentedSetting<SimaiSlidePathStyle>(
                                context,
                                label: '多段滑条箭头风格',
                                icon: Icons.linear_scale_rounded,
                                value: controller.slidePathStyle,
                                segments: const [
                                  ButtonSegment(
                                    value: SimaiSlidePathStyle.classic,
                                    label: Text('经典'),
                                  ),
                                  ButtonSegment(
                                    value: SimaiSlidePathStyle.medium,
                                    label: Text('补全'),
                                  ),
                                  ButtonSegment(
                                    value: SimaiSlidePathStyle.perfect,
                                    label: Text('均匀'),
                                  ),
                                ],
                                onChanged: (v) => controller.slidePathStyle = v,
                              ),
                              const SizedBox(height: 8),
                              ListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                leading: Icon(
                                  Icons.tune_rounded,
                                  size: 20,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                                title: Text(
                                  '分音符独立缩放',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (controller.tapScale != 1.0 ||
                                        controller.holdScale != 1.0 ||
                                        controller.touchScale != 1.0 ||
                                        controller.slideScale != 1.0)
                                      TextButton(
                                        onPressed: controller.resetTypeScales,
                                        child: const Text('重置'),
                                      ),
                                    Icon(
                                      _drawerTypeScalesExpanded
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                    ),
                                  ],
                                ),
                                onTap: () => setState(
                                  () => _drawerTypeScalesExpanded =
                                      !_drawerTypeScalesExpanded,
                                ),
                              ),
                              AnimatedSize(
                                duration: const Duration(milliseconds: 180),
                                alignment: Alignment.topCenter,
                                child: !_drawerTypeScalesExpanded
                                    ? const SizedBox.shrink()
                                    : Column(
                                        children: [
                                          _buildSliderSetting(
                                            context,
                                            label: 'TAP 缩放',
                                            icon: Icons.circle_outlined,
                                            value: controller.tapScale,
                                            min: NoteMotion.minTypeScale,
                                            max: NoteMotion.maxTypeScale,
                                            divisions:
                                                NoteMotion.typeScaleDivisions,
                                            onChanged: (v) =>
                                                controller.tapScale = v,
                                            valueSuffix:
                                                '${(controller.tapScale * 100).round()}%',
                                          ),
                                          _buildSliderSetting(
                                            context,
                                            label: 'HOLD 缩放',
                                            icon: Icons.view_stream_rounded,
                                            value: controller.holdScale,
                                            min: NoteMotion.minTypeScale,
                                            max: NoteMotion.maxTypeScale,
                                            divisions:
                                                NoteMotion.typeScaleDivisions,
                                            onChanged: (v) =>
                                                controller.holdScale = v,
                                            valueSuffix:
                                                '${(controller.holdScale * 100).round()}%',
                                          ),
                                          _buildSliderSetting(
                                            context,
                                            label: 'TOUCH 缩放',
                                            icon: Icons.touch_app_rounded,
                                            value: controller.touchScale,
                                            min: NoteMotion.minTypeScale,
                                            max: NoteMotion.maxTypeScale,
                                            divisions:
                                                NoteMotion.typeScaleDivisions,
                                            onChanged: (v) =>
                                                controller.touchScale = v,
                                            valueSuffix:
                                                '${(controller.touchScale * 100).round()}%',
                                          ),
                                          _buildSliderSetting(
                                            context,
                                            label: 'SLIDE 缩放',
                                            icon: Icons.star_outline_rounded,
                                            value: controller.slideScale,
                                            min: NoteMotion.minTypeScale,
                                            max: NoteMotion.maxTypeScale,
                                            divisions:
                                                NoteMotion.typeScaleDivisions,
                                            onChanged: (v) =>
                                                controller.slideScale = v,
                                            valueSuffix:
                                                '${(controller.slideScale * 100).round()}%',
                                          ),
                                        ],
                                      ),
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Row(
                                        children: [
                                          Icon(
                                            Icons.style_outlined,
                                            size: 20,
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 12),
                                          Text(
                                            'TAP 样式',
                                            style: theme.textTheme.bodyLarge,
                                          ),
                                        ],
                                      ),
                                    ),
                                    Wrap(
                                      spacing: 6,
                                      runSpacing: 6,
                                      children: [
                                        for (final style
                                            in SimaiNoteStyle.tapValues)
                                          _buildDrawerPillChip(
                                            context,
                                            label: style.shortLabel,
                                            selected:
                                                controller.noteStyle == style,
                                            onTap: () =>
                                                controller.noteStyle = style,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),
                              _buildSegmentedSetting<SimaiNoteStyle>(
                                context,
                                label: 'HOLD 样式',
                                icon: Icons.hexagon_outlined,
                                value: SimaiNoteStyle.normalizeForHold(
                                  controller.holdStyle,
                                ),
                                segments: [
                                  for (final style in SimaiNoteStyle.holdValues)
                                    ButtonSegment<SimaiNoteStyle>(
                                      value: style,
                                      label: Text(style.shortLabel),
                                    ),
                                ],
                                onChanged: (v) => controller.holdStyle = v,
                              ),
                              const SizedBox(height: 14),
                              _buildSegmentedSetting<SimaiNoteStyle>(
                                context,
                                label: 'SLIDE 头部 TAP 样式',
                                icon: Icons.star_outline_rounded,
                                value: SimaiNoteStyle.normalizeForSlide(
                                  controller.slideStyle,
                                ),
                                segments: [
                                  for (final style
                                      in SimaiNoteStyle.slideValues)
                                    ButtonSegment<SimaiNoteStyle>(
                                      value: style,
                                      label: Text(style.shortLabel),
                                    ),
                                ],
                                onChanged: (v) => controller.slideStyle = v,
                              ),
                              if (widget.customNoteSkinSettingBuilder !=
                                  null) ...[
                                const SizedBox(height: 10),
                                widget.customNoteSkinSettingBuilder!(
                                  context,
                                  controller,
                                  () {},
                                ),
                              ],
                              const SizedBox(height: 12),
                              _buildDropdownSetting<SimaiBackgroundMode>(
                                context,
                                label: '判定线',
                                icon: Icons.blur_on_rounded,
                                value: controller.backgroundMode,
                                items: [
                                  for (final mode in SimaiBackgroundMode.values)
                                    DropdownMenuItem<SimaiBackgroundMode>(
                                      value: mode,
                                      child: Text(mode.label),
                                    ),
                                ],
                                onChanged: (v) => controller.backgroundMode = v,
                              ),
                              const SizedBox(height: 4),
                              _buildSliderSetting(
                                context,
                                label: '背景透明度',
                                icon: Icons.opacity_rounded,
                                value: controller.backgroundOpacity,
                                min: 0.0,
                                max: 1.0,
                                divisions: 100,
                                onChanged: (v) =>
                                    controller.backgroundOpacity = v,
                                valueSuffix:
                                    '${(controller.backgroundOpacity * 100).round()}%',
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // 折叠分组 3：画面与模拟
                          _buildDrawerCollapsibleCard(
                            context,
                            title: '画面与模拟',
                            subtitle: '星星 · 特效 · 判定 · 模拟游玩',
                            expanded: _drawerVisualExpanded,
                            onToggle: () => setState(
                              () => _drawerVisualExpanded =
                                  !_drawerVisualExpanded,
                            ),
                            children: [
                              _buildSwitchSetting(
                                context,
                                label: '星星旋转',
                                icon: Icons.rotate_right_rounded,
                                value: controller.rotateSlideStar,
                                onChanged: (v) =>
                                    controller.rotateSlideStar = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '粉色星星头',
                                icon: Icons.star_rounded,
                                value: controller.pinkSlideStar,
                                onChanged: (v) => controller.pinkSlideStar = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '绝赞星星使用普通配色',
                                subtitle: '开启后，绝赞 SLIDE 头部与滑条改为普通蓝/黄配色，不显示绝赞橙红色',
                                icon: Icons.star_border_rounded,
                                value: controller.standardBreakSlide,
                                onChanged: (v) =>
                                    controller.standardBreakSlide = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '隐藏 SLIDE 滑条',
                                subtitle:
                                    '开启后隐藏 SLIDE 的滑条轨道与运动中的星星，仅保留作为 TAP 的星星头，便于攻克星星段',
                                icon: Icons.visibility_off_outlined,
                                value: controller.hideSlideTrack,
                                onChanged: (v) => controller.hideSlideTrack = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '引导线',
                                icon: Icons.timeline_rounded,
                                value: controller.showApproachLine,
                                onChanged: (v) =>
                                    controller.showApproachLine = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '打击特效',
                                icon: Icons.auto_awesome_rounded,
                                value: controller.showHitEffects,
                                onChanged: (v) => controller.showHitEffects = v,
                              ),
                              if (controller.showHitEffects)
                                _buildDropdownSetting<SimaiHitEffectStyle>(
                                  context,
                                  label: '打击特效样式',
                                  icon: Icons.flare_rounded,
                                  value: controller.hitEffectStyle,
                                  helperText:
                                      controller.hitEffectStyle.description,
                                  itemHeight: null,
                                  selectedItemBuilder: (context) => [
                                    for (final style
                                        in SimaiHitEffectStyle.values)
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: kMinInteractiveDimension,
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(style.label),
                                        ),
                                      ),
                                  ],
                                  items: [
                                    for (final style
                                        in SimaiHitEffectStyle.values)
                                      DropdownMenuItem<SimaiHitEffectStyle>(
                                        value: style,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6.0,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                style.label,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                style.description,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) =>
                                      controller.hitEffectStyle = v,
                                ),
                              _buildSwitchSetting(
                                context,
                                label: '判定表示',
                                icon: Icons.fact_check_outlined,
                                value: controller.showJudgementDisplay,
                                onChanged: (v) =>
                                    controller.showJudgementDisplay = v,
                              ),
                              if (controller.showJudgementDisplay)
                                _buildDropdownSetting<
                                  SimaiJudgementDisplayMode
                                >(
                                  context,
                                  label: '判定表示类型',
                                  icon: Icons.tune_rounded,
                                  value: controller.judgementDisplayMode,
                                  helperText: controller
                                      .judgementDisplayMode
                                      .description,
                                  itemHeight: null,
                                  selectedItemBuilder: (context) => [
                                    for (final mode
                                        in SimaiJudgementDisplayMode.values)
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          minHeight: kMinInteractiveDimension,
                                        ),
                                        child: Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(mode.label),
                                        ),
                                      ),
                                  ],
                                  items: [
                                    for (final mode
                                        in SimaiJudgementDisplayMode.values)
                                      DropdownMenuItem<
                                        SimaiJudgementDisplayMode
                                      >(
                                        value: mode,
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 6.0,
                                          ),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                mode.label,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                mode.description,
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(
                                                      color: colorScheme
                                                          .onSurfaceVariant,
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) =>
                                      controller.judgementDisplayMode = v,
                                ),
                              const SizedBox(height: 6),
                              _buildDropdownSetting<SimaiAutoPlayMode>(
                                context,
                                label: '模拟游玩方式',
                                icon: Icons.smart_toy_outlined,
                                value: controller.autoPlayMode,
                                helperText: controller.autoPlayMode.description,
                                itemHeight: null,
                                selectedItemBuilder: (context) => [
                                  for (final mode in SimaiAutoPlayMode.values)
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: kMinInteractiveDimension,
                                      ),
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(mode.label),
                                      ),
                                    ),
                                ],
                                items: [
                                  for (final mode in SimaiAutoPlayMode.values)
                                    DropdownMenuItem<SimaiAutoPlayMode>(
                                      value: mode,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 6.0,
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              mode.label,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              mode.description,
                                              style: theme.textTheme.bodySmall
                                                  ?.copyWith(
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                  ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                ],
                                onChanged: (v) => controller.autoPlayMode = v,
                              ),
                              if (controller.autoPlayMode.hasRandomDetails) ...[
                                const SizedBox(height: 8),
                                _buildAutoPlayRandomPanel(context),
                              ],
                              const SizedBox(height: 8),
                              _buildDropdownSetting<SimaiCenterDisplayMode>(
                                context,
                                label: '中央显示',
                                icon: Icons.swap_vert_rounded,
                                value: controller.centerDisplayMode,
                                items: [
                                  for (final mode
                                      in SimaiCenterDisplayMode.values)
                                    DropdownMenuItem<SimaiCenterDisplayMode>(
                                      value: mode,
                                      child: Text(mode.label),
                                    ),
                                ],
                                onChanged: (v) =>
                                    controller.centerDisplayMode = v,
                              ),
                              _buildDropdownSetting<SimaiCenterDisplayMode>(
                                context,
                                label: '右上角显示',
                                icon: Icons.north_east_rounded,
                                value: controller.topRightDisplayMode,
                                items: [
                                  for (final mode
                                      in SimaiCenterDisplayMode.values)
                                    DropdownMenuItem<SimaiCenterDisplayMode>(
                                      value: mode,
                                      child: Text(mode.label),
                                    ),
                                ],
                                onChanged: (v) =>
                                    controller.topRightDisplayMode = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '显示达成率',
                                icon: Icons.percent_rounded,
                                value: controller.showAchievementRate,
                                onChanged: (v) =>
                                    controller.showAchievementRate = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '高亮保护套',
                                icon: Icons.brightness_high_rounded,
                                value: controller.highlightExNotes,
                                onChanged: (v) =>
                                    controller.highlightExNotes = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '四角信息',
                                icon: Icons.dashboard_customize_outlined,
                                value: controller.showCornerInfo,
                                onChanged: (v) => controller.showCornerInfo = v,
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '详细性能信息',
                                icon: Icons.monitor_heart_outlined,
                                value: controller.showDetailedPerformanceInfo,
                                onChanged: (v) =>
                                    controller.showDetailedPerformanceInfo = v,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          // 折叠分组 4：音频与偏移
                          _buildDrawerCollapsibleCard(
                            context,
                            title: '音频与偏移',
                            subtitle: '正解音 · 音量 · 偏移微调',
                            expanded: _drawerAudioExpanded,
                            onToggle: () => setState(
                              () =>
                                  _drawerAudioExpanded = !_drawerAudioExpanded,
                            ),
                            children: [
                              _buildSwitchSetting(
                                context,
                                label: '正解音播放',
                                icon: Icons.music_note_rounded,
                                value: controller.hitSoundEnabled,
                                onChanged: (v) =>
                                    controller.hitSoundEnabled = v,
                              ),
                              if (widget.customHitSoundSettingBuilder != null)
                                widget.customHitSoundSettingBuilder!(
                                  context,
                                  controller,
                                  () {},
                                ),
                              _buildSliderSetting(
                                context,
                                label: '音乐音量',
                                icon: Icons.volume_up_rounded,
                                value: controller.musicVolume,
                                min: 0.0,
                                max: 1.0,
                                divisions: 100,
                                onChanged: (v) => controller.musicVolume = v,
                                valueSuffix:
                                    '${(controller.musicVolume * 100).toInt()}%',
                              ),
                              _buildSliderSetting(
                                context,
                                label: '正解音音量',
                                icon: Icons.graphic_eq_rounded,
                                value: controller.hitSoundVolume.clamp(
                                  0.0,
                                  simaiMaxHitSoundVolume,
                                ),
                                min: 0.0,
                                max: simaiMaxHitSoundVolume,
                                divisions: 60,
                                onChanged: (v) => controller.hitSoundVolume = v,
                                valueSuffix:
                                    '${(controller.hitSoundVolume * 100).round()}%',
                              ),
                              _buildSwitchSetting(
                                context,
                                label: '判定音效（绝赞 / EX / 档位）',
                                icon: Icons.surround_sound_outlined,
                                value: controller.judgementSoundEnabled,
                                onChanged: (v) =>
                                    controller.judgementSoundEnabled = v,
                              ),
                              if (controller.judgementSoundEnabled) ...[
                                SimaiJudgementSoundVolumesPanel(
                                  volumes: controller.judgementSoundVolumes,
                                  customSounds:
                                      controller.customJudgementSounds,
                                  onVolumeChanged:
                                      controller.setJudgementSoundVolume,
                                  onResetAll: () =>
                                      controller.judgementSoundVolumes =
                                          SimaiJudgementSoundVolumes.defaults,
                                ),
                                if (widget.customJudgementSoundSettingBuilder !=
                                    null)
                                  widget.customJudgementSoundSettingBuilder!(
                                    context,
                                    controller,
                                    () {},
                                  ),
                              ],
                              _buildSliderSetting(
                                context,
                                label: '音乐偏移',
                                icon: Icons.audiotrack_rounded,
                                value: controller.musicOffsetMs.toDouble(),
                                min: -2000,
                                max: 2000,
                                divisions: 400,
                                onChanged: (v) =>
                                    controller.musicOffsetMs = v.toInt(),
                                valueSuffix: '${controller.musicOffsetMs}ms',
                              ),
                              _buildSliderSetting(
                                context,
                                label: '正解音偏移',
                                icon: Icons.timer_rounded,
                                value: controller.hitSoundOffsetMs.toDouble(),
                                min: -200,
                                max: 200,
                                divisions: 40,
                                onChanged: (v) =>
                                    controller.hitSoundOffsetMs = v.toInt(),
                                valueSuffix: '${controller.hitSoundOffsetMs}ms',
                              ),
                              if (widget.hasPvBackground) ...[
                                _buildSliderSetting(
                                  context,
                                  label: 'PV 延迟',
                                  icon: Icons.ondemand_video_outlined,
                                  value: controller.pvOffsetMs.toDouble(),
                                  min: -2000,
                                  max: 2000,
                                  divisions: 400,
                                  onChanged: (v) =>
                                      controller.pvOffsetMs = v.round(),
                                  valueSuffix:
                                      '${controller.pvOffsetMs > 0 ? '+' : ''}${controller.pvOffsetMs}ms',
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    0,
                                    16,
                                    6,
                                  ),
                                  child: Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: [
                                      for (final delta in const [
                                        -50,
                                        -10,
                                        0,
                                        10,
                                        50,
                                      ])
                                        _buildOffsetQuickChip(
                                          context,
                                          label: delta == 0
                                              ? '0ms'
                                              : '${delta > 0 ? '+' : ''}${delta}ms',
                                          selected:
                                              delta == 0 &&
                                              controller.pvOffsetMs == 0,
                                          onTap: () => controller.pvOffsetMs =
                                              delta == 0
                                              ? 0
                                              : (controller.pvOffsetMs + delta)
                                                    .clamp(-2000, 2000),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// 构建抽屉顶部的双列快捷功能卡片。
  Widget _buildDrawerActionCard(
    BuildContext context, {
    required Widget leading,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1.0 : 0.48,
      child: Material(
        color: Colors.white.withValues(alpha: 0.055),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.08)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: IconTheme(
                    data: IconThemeData(color: scheme.primary, size: 18),
                    child: leading,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 构建统一的暗色分组卡片，内部控件统一对齐 horizontal: 16。
  Widget _buildDrawerCard(
    BuildContext context, {
    required String title,
    String? badge,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (badge != null)
                  Text(
                    badge,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontSize: 11,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          ...children,
        ],
      ),
    );
  }

  /// 构建可展开/收起的暗色分组卡片。
  Widget _buildDrawerCollapsibleCard(
    BuildContext context, {
    required String title,
    required String subtitle,
    required bool expanded,
    required VoidCallback onToggle,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(
                  height: 1,
                  color: Colors.white.withValues(alpha: 0.07),
                ),
                const SizedBox(height: 6),
                ...children,
                const SizedBox(height: 8),
              ],
            ),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }

  /// 构建“随机判定明细 + 重新随机判定”区域，仅在含随机判定的模拟模式下展示。
  Widget _buildAutoPlayRandomPanel(BuildContext context) {
    final controller = widget.controller;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: scheme.onSurface.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              controller.autoPlayTimeline.summaryLabel,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurface,
                fontWeight: FontWeight.w600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: controller.randomizeAutoPlaySeed,
                icon: const Icon(Icons.shuffle_rounded, size: 16),
                label: const Text('重新随机判定'),
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentedSetting<T>(
    BuildContext context, {
    required String label,
    required IconData icon,
    required T value,
    required List<ButtonSegment<T>> segments,
    required ValueChanged<T> onChanged,
  }) {
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
    final selectedIndex = segments.indexWhere((s) => s.value == value);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              ],
            ),
          ),
          RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.40),
                borderRadius: BorderRadius.circular(12),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final segmentWidth = constraints.maxWidth / segments.length;
                  final maxIndex = (segments.length - 1).toDouble();
                  return Stack(
                    children: [
                      if (selectedIndex >= 0)
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: segmentWidth,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: selectedIndex.toDouble()),
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            child: RepaintBoundary(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.22,
                                  ),
                                  borderRadius: BorderRadius.circular(9),
                                  border: Border.all(
                                    color: colorScheme.primary.withValues(
                                      alpha: 0.24,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            builder: (context, pos, child) =>
                                Transform.translate(
                                  offset: Offset(
                                    pos.clamp(0.0, maxIndex) * segmentWidth,
                                    0,
                                  ),
                                  child: child,
                                ),
                          ),
                        ),
                      Row(
                        children: [
                          for (final segment in segments)
                            Expanded(
                              child: Semantics(
                                selected: segment.value == value,
                                button: true,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(9),
                                    onTap: segment.enabled
                                        ? () {
                                            if (segment.value != value) {
                                              onChanged(segment.value);
                                            }
                                          }
                                        : null,
                                    splashFactory: NoSplash.splashFactory,
                                    highlightColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 7,
                                      ),
                                      child: TweenAnimationBuilder<Color?>(
                                        tween: ColorTween(
                                          end: segment.value == value
                                              ? colorScheme.primary
                                              : colorScheme.onSurfaceVariant,
                                        ),
                                        duration: duration,
                                        curve: Curves.easeOutCubic,
                                        builder: (context, color, _) =>
                                            DefaultTextStyle.merge(
                                              maxLines: 1,
                                              textAlign: TextAlign.center,
                                              style: theme.textTheme.labelMedium
                                                  ?.copyWith(
                                                    color:
                                                        color ??
                                                        (segment.value == value
                                                            ? colorScheme
                                                                  .primary
                                                            : colorScheme
                                                                  .onSurfaceVariant),
                                                    fontWeight:
                                                        segment.value == value
                                                        ? FontWeight.w700
                                                        : FontWeight.w500,
                                                  ),
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child:
                                                    segment.label ??
                                                    const SizedBox.shrink(),
                                              ),
                                            ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 构建侧边栏下拉选择项（用于选项较多的模式切换，避免分段按钮横向溢出）。
  Widget _buildDropdownSetting<T>(
    BuildContext context, {
    required String label,
    required IconData icon,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T> onChanged,
    String? helperText,
    DropdownButtonBuilder? selectedItemBuilder,
    double? itemHeight = kMinInteractiveDimension,
    EdgeInsetsGeometry padding = const EdgeInsets.symmetric(
      horizontal: 16.0,
      vertical: 4.0,
    ),
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            decoration: BoxDecoration(
              color: colorScheme.onSurface.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<T>(
                value: value,
                isExpanded: true,
                itemHeight: itemHeight,
                selectedItemBuilder: selectedItemBuilder,
                dropdownColor: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
                items: items,
                onChanged: (selected) {
                  if (selected != null) {
                    onChanged(selected);
                  }
                },
              ),
            ),
          ),
          if (helperText != null && helperText.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6.0, left: 4.0, right: 4.0),
              child: Text(
                helperText,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSwitchSetting(
    BuildContext context, {
    required String label,
    String? subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ListTile(
      leading: Icon(icon, color: colorScheme.onSurfaceVariant),
      title: Text(label, style: theme.textTheme.bodyLarge),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      trailing:
          widget.switchBuilder?.call(context, value, onChanged) ??
          Switch(value: value, onChanged: onChanged),
      onTap: () => onChanged(!value),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    );
  }

  Widget _buildSliderSetting(
    BuildContext context, {
    required String label,
    required IconData icon,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    String? valueSuffix,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
                if (valueSuffix != null)
                  Text(
                    valueSuffix,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerPillChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Material(
      color: selected
          ? colorScheme.primary.withValues(alpha: 0.20)
          : Colors.white.withValues(alpha: 0.06),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOffsetQuickChip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => _buildDrawerPillChip(
    context,
    label: label,
    selected: selected,
    onTap: onTap,
  );

  Widget _buildPlaybackRateChip(
    BuildContext context, {
    required double rate,
    required bool selected,
    required VoidCallback onTap,
  }) => _buildDrawerPillChip(
    context,
    label: '${rate}x',
    selected: selected,
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final isCurrentRoute = ModalRoute.of(context)?.isCurrent == true;
    final orientation = MediaQuery.of(context).orientation;
    final canRotate = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    final isLandscape = canRotate && orientation == Orientation.landscape;
    // 平板（iPad / Android 平板）或大屏窗口可能忽略竖屏请求而保持横向，
    // 手动退出全屏后均应立即恢复普通播放器和正常返回键。
    final showPortraitControls = _isManualExit;
    final interceptBackToPortrait =
        _isFullScreen || (isLandscape && !showPortraitControls);

    // 手动进入全屏时，等系统完成旋转；同一竖屏尺寸的重建不能撤销这次切换。
    // 仅当前页面位于路由栈顶时响应横竖屏切换，杜绝横屏游玩期间底层预览页误入全屏。
    if (!_isLoading &&
        isCurrentRoute &&
        canRotate &&
        _observedOrientation != orientation) {
      _observedOrientation = orientation;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted ||
            _observedOrientation != orientation ||
            ModalRoute.of(context)?.isCurrent != true) {
          return;
        }
        if (orientation == Orientation.landscape &&
            !_isFullScreen &&
            !_isManualExit) {
          _enterFullScreen(fromDeviceRotation: true);
        } else if (orientation == Orientation.portrait) {
          if (_isFullScreen) {
            _exitFullScreen();
          }
          if (_isManualExit) {
            setState(() {
              _isManualExit = false;
            });
          }
        }
      });
    }

    final player = SimaiPlayer(
      key: _playerKey,
      controller: widget.controller,
      displayFont: widget.displayFont,
      textStyleResolver: widget.textStyleResolver,
      backgroundVideo: widget.backgroundVideo,
      onReady: _onPlayerReady,
      onError: (error) {
        if (!mounted) return;
        setState(() => _loadError = error);
      },
    );

    Widget body;
    PreferredSizeWidget? appBar;

    if (_isLoading) {
      appBar = AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed:
              widget.onBack ?? () => Navigator.of(context).maybePop<void>(),
        ),
      );
      body = Stack(
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: true,
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: AspectRatio(aspectRatio: 1.0, child: player),
                  ),
                ),
                SimaiPlayerControls(controller: widget.controller),
              ],
            ),
          ),
          ColoredBox(
            color: Colors.black,
            child: Center(
              child: _loadError == null
                  ? const SimaiExpressiveLoadingIndicator.contained(size: 48)
                  : Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        '谱面预览加载失败，请退出后重试。\n$_loadError',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white),
                      ),
                    ),
            ),
          ),
        ],
      );
    } else if (!_isFullScreen) {
      final barButtonStyle = IconButton.styleFrom(
        backgroundColor: Colors.white.withValues(alpha: 0.08),
        foregroundColor: Colors.white,
        minimumSize: const Size(38, 38),
        padding: EdgeInsets.zero,
        shape: const CircleBorder(),
        splashFactory: NoSplash.splashFactory,
        overlayColor: Colors.transparent,
      );
      appBar = AppBar(
        title: widget.previewTitle ??
            Text(widget.title ?? widget.controller.title ?? ''),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        leadingWidth: 54,
        titleSpacing: 4,
        leading: Navigator.canPop(context) || widget.onBack != null
            ? Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Center(
                  child: SizedBox(
                    width: 38,
                    height: 38,
                    child: IconButton(
                      tooltip: '返回',
                      style: barButtonStyle,
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        size: 18,
                      ),
                      onPressed:
                          widget.onBack ?? () => Navigator.of(context).pop(),
                    ),
                  ),
                ),
              )
            : null,
        actions: [
          if (widget.toolsAction != null) ...[
            Center(
              child: widget.toolsAction!(
                barButtonStyle,
                () => _playerKey.currentState?.toggleSourceOverlay(),
              ),
            ),
            const SizedBox(width: 8),
          ] else ...[
            if (widget.notesAction != null) ...[
              Center(child: widget.notesAction!(barButtonStyle)),
              const SizedBox(width: 8),
            ],
            if (widget.practiceAction != null) ...[
              Center(child: widget.practiceAction!(barButtonStyle)),
              const SizedBox(width: 8),
            ],
            Center(
              child: SizedBox(
                width: 38,
                height: 38,
                child: IconButton(
                  tooltip: 'Simai 源码',
                  style: barButtonStyle,
                  icon: const Icon(Icons.code_rounded, size: 20),
                  onPressed: () =>
                      _playerKey.currentState?.toggleSourceOverlay(),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Builder(
            builder: (context) => Center(
              child: SizedBox(
                width: 38,
                height: 38,
                child: IconButton(
                  tooltip: '播放设置',
                  style: barButtonStyle,
                  icon: const Icon(Icons.tune_rounded, size: 20),
                  onPressed: () => Scaffold.of(context).openEndDrawer(),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
        ],
      );

      body = Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1.0,
                child: RepaintBoundary(child: player),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: RepaintBoundary(
              child: SimaiPlayerControls(
                controller: widget.controller,
                beforeTimeline: widget.beforeTimeline,
              ),
            ),
          ),
        ],
      );
    } else {
      body = MouseRegion(
        onHover: (_) {
          if (!_showControls) {
            setState(() {
              _showControls = true;
            });
          }
          _startHideTimer();
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggleControls,
          onHorizontalDragStart: _isLocked ? null : _startHorizontalSeek,
          onHorizontalDragUpdate: _isLocked ? null : _updateHorizontalSeek,
          onHorizontalDragEnd: _isLocked
              ? null
              : (_) => unawaited(_finishHorizontalSeek()),
          onHorizontalDragCancel: _isLocked
              ? null
              : () => unawaited(_finishHorizontalSeek()),
          child: Stack(
            children: [
              Center(
                child: AspectRatio(
                  aspectRatio: 1.0,
                  child: RepaintBoundary(child: player),
                ),
              ),
              if (_isHorizontalSeeking && _horizontalSeekTargetTime != null)
                Center(
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.76),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Builder(
                        builder: (context) {
                          final total = widget.controller.chartInfo.totalDuration;
                          final target = _horizontalSeekTargetTime!;
                          final ratio = total > 0
                              ? (target / total).clamp(0.0, 1.0).toDouble()
                              : 0.0;
                          final delta = target - _horizontalSeekStartTime;
                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${_formatSeekSeconds(target)} / ${_formatSeekSeconds(total)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatSeekDelta(delta),
                                style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: 148,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: ratio,
                                    minHeight: 3,
                                    backgroundColor: Colors.white24,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      Theme.of(context).colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              // Top Bar
              IgnorePointer(
                ignoring: !_showControls || _isLocked,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 300),
                  opacity: (_showControls && !_isLocked) ? 1.0 : 0.0,
                  child: Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.7),
                          Colors.transparent,
                        ],
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
                        child: Row(
                          children: [
                            if (_isFullScreen ||
                                (canRotate &&
                                    orientation == Orientation.landscape) ||
                                Navigator.canPop(context) ||
                                widget.onBack != null)
                              IconButton(
                                tooltip: '退出全屏',
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: Colors.white,
                                ),
                                onPressed: _exitFullScreenFromControls,
                              ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.title ?? widget.controller.title ?? '',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Simai 源码',
                              icon: const Icon(
                                Icons.lyrics_outlined,
                                color: Colors.white,
                              ),
                              onPressed: () => _playerKey.currentState
                                  ?.toggleSourceOverlay(),
                            ),
                            Builder(
                              builder: (context) => IconButton(
                                icon: const Icon(
                                  Icons.settings,
                                  color: Colors.white,
                                ),
                                onPressed: () {
                                  Scaffold.of(context).openEndDrawer();
                                  _hideTimer
                                      ?.cancel(); // Don't hide while drawer is open
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Bottom Bar
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  ignoring: !_showControls || _isLocked,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 300),
                    opacity: (_showControls && !_isLocked) ? 1.0 : 0.0,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.7),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.only(top: 16, bottom: 8),
                          child: RepaintBoundary(
                            child: SimaiPlayerControls(
                              controller: widget.controller,
                              beforeTimeline: widget.beforeTimeline,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Lock Button
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                child: SafeArea(
                  left: false,
                  top: false,
                  bottom: false,
                  child: Center(
                    child: IgnorePointer(
                      ignoring: !_showControls,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 300),
                        opacity: _showControls ? 1.0 : 0.0,
                        child: Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: IconButton(
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.black.withValues(
                                alpha: 0.5,
                              ),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.all(12),
                            ),
                            icon: Icon(
                              _isLocked ? Icons.lock : Icons.lock_open,
                            ),
                            onPressed: _toggleLock,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: !interceptBackToPortrait,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_scaffoldKey.currentState?.isEndDrawerOpen ?? false) {
          _scaffoldKey.currentState?.closeEndDrawer();
          return;
        }
        if (interceptBackToPortrait) _exitFullScreenFromControls();
      },
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          if (_isFullScreen)
            const SingleActivator(LogicalKeyboardKey.escape):
                _exitFullScreenFromControls,
        },
        child: Focus(
          autofocus: !canRotate,
          child: Scaffold(
            key: _scaffoldKey,
            resizeToAvoidBottomInset: widget.previewTitle == null,
            backgroundColor: Colors.black,
            appBar: appBar,
            endDrawer: _isLoading ? null : _buildSettingsDrawer(context),
            body: body,
          ),
        ),
      ),
    );
  }
}
