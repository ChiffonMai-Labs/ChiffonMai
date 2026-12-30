import 'dart:async';
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:simai_flutter/simai_flutter.dart';

import '../l10n/LocalizationsExtension.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/ChartBpmInfo.dart';

enum _NoteAccent { tap, touch, hold, star, breakNote, breakStar }

typedef _RhythmMark = ({double time, _NoteAccent accent, bool simultaneous});
typedef _BpmChangeMark = ({double time, double bpm, bool increased});
typedef _HoldSpan = ({
  double start,
  double end,
  bool isTouch,
  bool isBreak,
  int lane,
});
typedef _SlideSpan = ({
  double headTime,
  double moveStart,
  double end,
  bool isBreak,
  bool hasHead,
  int lane,
});

const Color _bpmIncreasedColor = Color(0xFFFF8A65);
const Color _bpmDecreasedColor = Color(0xFF64B5F6);
const Color _riskHighColor = Color(0xFFFF6B7A);
const Color _riskWarningColor = Color(0xFFFFB74D);
const Color _riskCautionColor = Color(0xFFFFD54F);
// 节拍器深色轨道专用音符与滑条配色（与主线/风险底带保持清晰区分）。
const Color _holdTapColor = Color(0xFFF06292);
const Color _holdTouchColor = Color(0xFF4DB6AC);
const Color _breakColor = Color(0xFFFF7043);
const Color _starColor = Color(0xFF4DD0E1);
const Color _eachStarColor = Color(0xFFFFD54F);
const Color _slideColor = Color(0xFF4DD0E1);

/// 节拍器轨道上的风险等级。
enum ChartRiskLevel { high, warning, caution }

/// 印在节拍器时间轴上的单个风险点或风险区间。
class ChartMetronomeRiskMark {
  const ChartMetronomeRiskMark({
    required this.time,
    required this.level,
    required this.tag,
    this.endTime,
  });

  final double time;
  final double? endTime;
  final ChartRiskLevel level;
  final String tag;
}

Color _riskColorOf(ChartRiskLevel level) => switch (level) {
      ChartRiskLevel.high => _riskHighColor,
      ChartRiskLevel.warning => _riskWarningColor,
      ChartRiskLevel.caution => _riskCautionColor,
    };

/// 同一时刻的音符共用一个标记。时间轴与谱面播放、BPM 区间使用同一份解析结果。
class _RhythmTimeline {
  _RhythmTimeline(MaiChart chart)
      : segments = ChartBpmInfo.timelineForChart(chart) {
    var beats = 0.0;
    for (final segment in segments) {
      _beatsAtStart.add(beats);
      beats += (segment.endSeconds - segment.startSeconds) * segment.bpm / 60;
    }
    final timingChanges = [...chart.timingChanges]
      ..sort((a, b) => a.time.compareTo(b.time));
    final parsedBpmChanges = <_BpmChangeMark>[];
    double? previousBpm;
    for (final change in timingChanges) {
      if (!change.time.isFinite ||
          !change.tempo.isFinite ||
          change.tempo <= 0) {
        continue;
      }
      if (previousBpm != null && (change.tempo - previousBpm).abs() > 0.0001) {
        parsedBpmChanges.add((
          time: change.time,
          bpm: change.tempo,
          increased: change.tempo > previousBpm,
        ));
      }
      previousBpm = change.tempo;
    }
    bpmChanges = parsedBpmChanges;
    final notesAtTime = <double, _RhythmMark>{};
    final rawHolds =
        <({double start, double end, bool isTouch, bool isBreak})>[];
    final rawSlides =
        <({double headTime, double moveStart, double end, bool isBreak, bool hasHead})>[];
    for (final collection in chart.noteCollections) {
      if (collection.isEmpty || !collection.time.isFinite) continue;
      final time = collection.time;
      final existing = notesAtTime[time];
      var accent = existing?.accent ?? _NoteAccent.tap;
      var hasVisibleHead = existing != null;
      var visibleHeadCount = 0;
      for (final note in collection) {
        if ((note.styles & NoteStyles.mine) != 0) continue;
        final isBreak = note.type == NoteType.breakNote ||
            (note.styles & NoteStyles.breakHead) != 0;
        final isTouch = note.location.group != NoteGroup.tap;
        // 录入 HOLD 持续条（含 TOUCH HOLD / BREAK HOLD）。
        final length = note.length;
        if (length != null && length.isFinite && length > 0.001) {
          rawHolds.add((
            start: time,
            end: time + length,
            isTouch: isTouch,
            isBreak: isBreak,
          ));
        }
        // 录入 SLIDE 等待延迟段与滑行持续条。
        final hasHead = note.type != NoteType.forceInvalidate;
        for (final path in note.slidePaths) {
          final dur = path.duration;
          if (!dur.isFinite || dur <= 0.001) continue;
          final delay = path.delay.isFinite && path.delay > 0 ? path.delay : 0.0;
          final moveStart = time + delay;
          rawSlides.add((
            headTime: time,
            moveStart: moveStart,
            end: moveStart + dur,
            isBreak: path.type == NoteType.breakNote,
            hasHead: hasHead,
          ));
        }
        // 无星星头的纯滑轨不记入拍点与节拍音。
        if (!hasHead) continue;
        visibleHeadCount++;
        final kind = _accentFor(note, isBreak: isBreak);
        if (!hasVisibleHead || kind.index > accent.index) {
          accent = kind;
          hasVisibleHead = true;
        }
      }
      if (visibleHeadCount > 0) {
        notesAtTime[time] = (
          time: time,
          accent: accent,
          simultaneous: existing != null || visibleHeadCount > 1,
        );
      }
    }
    rawHolds.sort((a, b) => a.start.compareTo(b.start));
    final holdLaneEnds = <double>[double.negativeInfinity, double.negativeInfinity];
    var maxHold = 0.0;
    final assignedHolds = <_HoldSpan>[];
    for (final h in rawHolds) {
      var lane = holdLaneEnds[0] <= h.start
          ? 0
          : holdLaneEnds[1] <= h.start
              ? 1
              : (holdLaneEnds[0] <= holdLaneEnds[1] ? 0 : 1);
      holdLaneEnds[lane] = h.end;
      final span = h.end - h.start;
      if (span > maxHold) maxHold = span;
      assignedHolds.add((
        start: h.start,
        end: h.end,
        isTouch: h.isTouch,
        isBreak: h.isBreak,
        lane: lane,
      ));
    }
    holds = assignedHolds;
    maxHoldSpan = maxHold;

    rawSlides.sort((a, b) => a.headTime.compareTo(b.headTime));
    final slideLaneEnds = <double>[double.negativeInfinity, double.negativeInfinity];
    var maxSlide = 0.0;
    final assignedSlides = <_SlideSpan>[];
    for (final s in rawSlides) {
      var lane = slideLaneEnds[0] <= s.headTime
          ? 0
          : slideLaneEnds[1] <= s.headTime
              ? 1
              : (slideLaneEnds[0] <= slideLaneEnds[1] ? 0 : 1);
      slideLaneEnds[lane] = s.end;
      final span = s.end - s.headTime;
      if (span > maxSlide) maxSlide = span;
      assignedSlides.add((
        headTime: s.headTime,
        moveStart: s.moveStart,
        end: s.end,
        isBreak: s.isBreak,
        hasHead: s.hasHead,
        lane: lane,
      ));
    }
    slides = assignedSlides;
    maxSlideSpan = maxSlide;

    marks = notesAtTime.values.toList()
      ..sort((a, b) => a.time.compareTo(b.time));
    final noteBeats = marks.map((mark) => _beatsAt(mark.time)).toList();
    labels = [
      for (var i = 0; i < noteBeats.length; i++)
        if (i + 1 < noteBeats.length)
          _subdivision(
            (noteBeats[i + 1] - noteBeats[i]) / 4,
            marks[i + 1].time - marks[i].time,
          )
        else
          null,
    ];
  }

  final List<ChartBpmSegment> segments;
  final List<double> _beatsAtStart = [];
  late final List<_BpmChangeMark> bpmChanges;
  late final List<_RhythmMark> marks;
  late final List<_HoldSpan> holds;
  late final double maxHoldSpan;
  late final List<_SlideSpan> slides;
  late final double maxSlideSpan;
  late final List<String?> labels;

  static _NoteAccent _accentFor(Note note, {required bool isBreak}) {
    final isStar = note.isStar;
    if (isBreak && isStar) return _NoteAccent.breakStar;
    if (isBreak) return _NoteAccent.breakNote;
    if (isStar) return _NoteAccent.star;
    if (note.length != null && note.length! > 0.001) return _NoteAccent.hold;
    return note.location.group == NoteGroup.tap
        ? _NoteAccent.tap
        : _NoteAccent.touch;
  }

  static String _subdivision(double wholeNotes, double seconds) {
    if (wholeNotes.isFinite && wholeNotes > 0) {
      // 用连分数还原时值，保留跨多格的节奏（例如 5/192）和高分度切分。
      var remainder = wholeNotes;
      var previousNumerator = 0;
      var numerator = 1;
      var previousDenominator = 1;
      var denominator = 0;
      while (remainder.isFinite) {
        final integer = remainder.floor();
        if (denominator > 0 &&
            integer > (4096 - previousDenominator) ~/ denominator) {
          break;
        }
        final nextDenominator = integer * denominator + previousDenominator;
        final nextNumerator = integer * numerator + previousNumerator;
        if (nextNumerator > 0 &&
            (wholeNotes - nextNumerator / nextDenominator).abs() < 1e-9) {
          if (nextNumerator == 1) return '$nextDenominator';
          final powerOfTwo = (nextDenominator & (nextDenominator - 1)) == 0;
          if (powerOfTwo && nextNumerator == 3 && nextDenominator >= 2) {
            return '${nextDenominator ~/ 2}.';
          }
          if (powerOfTwo && nextNumerator == 7 && nextDenominator >= 4) {
            return '${nextDenominator ~/ 4}..';
          }
          return '$nextNumerator/$nextDenominator';
        }
        previousNumerator = numerator;
        numerator = nextNumerator;
        previousDenominator = denominator;
        denominator = nextDenominator;
        remainder = 1 / (remainder - integer);
      }
    }
    return '${(seconds * 1000).toStringAsFixed(1)} ms';
  }

  int _segmentIndex(double time) {
    var low = 0;
    var high = segments.length;
    while (high - low > 1) {
      final mid = (low + high) ~/ 2;
      if (segments[mid].startSeconds <= time) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  double? bpmAt(double time) =>
      segments.isEmpty ? null : segments[_segmentIndex(time)].bpm;

  double _beatsAt(double time) {
    if (segments.isEmpty) return 0;
    final index = _segmentIndex(time);
    final segment = segments[index];
    return _beatsAtStart[index] +
        (time - segment.startSeconds) * segment.bpm / 60;
  }

  int firstAtOrAfter(double time) {
    var low = 0;
    var high = marks.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (marks[mid].time < time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int firstBpmChangeAtOrAfter(double time) {
    var low = 0;
    var high = bpmChanges.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (bpmChanges[mid].time < time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int firstHoldAtOrAfter(double time) {
    var low = 0;
    var high = holds.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (holds[mid].start < time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int firstSlideAtOrAfter(double time) {
    var low = 0;
    var high = slides.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (slides[mid].headTime < time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }
}

typedef _RhythmLabelLayout = ({List<TextPainter?> labels, double edgePadding});

class ChartPlayMetronome extends StatefulWidget {
  const ChartPlayMetronome({
    super.key,
    required this.controller,
    required this.enabled,
    required this.soundEnabled,
    required this.onEnabledChanged,
    required this.onSoundChanged,
    this.speed = 1.0,
    this.riskMarks = const [],
    this.onRiskTap,
  });

  final SimaiPlayerController controller;
  final bool enabled;
  final bool soundEnabled;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<bool> onSoundChanged;

  /// 节拍器轨道滚动流速倍率（合理范围 0.5 ~ 3.0，默认 1.0）。
  final double speed;

  /// 需要直接印在节奏轨道上的风险点（按 time 升序）。
  final List<ChartMetronomeRiskMark> riskMarks;

  /// 点击顶栏风险计数胶囊时的回调（例如打开风险分析报告页）。
  final VoidCallback? onRiskTap;

  @override
  State<ChartPlayMetronome> createState() => _ChartPlayMetronomeState();
}

class _ChartPlayMetronomeState extends State<ChartPlayMetronome>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  late _RhythmTimeline _timeline;
  late final _frames = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  );
  late final AnimationController _expandController;
  late final CurvedAnimation _expandCurve;
  final _clock = Stopwatch()..start();
  ModalRoute<dynamic>? _route;
  late ColorScheme _scheme;
  bool _foreground = true;
  bool _wasPlaying = false;
  double? _lastChartTime;
  int _lastSampleMicros = 0;
  double? _bpm;
  final _labels = <String, TextPainter>{};
  _RhythmLabelLayout? _labelLayout;
  double? _labelScale;
  TextStyle? _labelStyle;
  TextScaler? _labelScaler;
  List<TextPainter> _bpmLabels = const [];
  double? _bpmLabelPlaybackRate;
  TextScaler? _bpmLabelScaler;
  final _riskLabels = <String, TextPainter>{};
  TextScaler? _riskLabelScaler;
  double _maxRiskSpan = 0;

  Future<void>? _soundLoad;
  AudioPlayer? _audio;
  bool _soundUnavailable = false;
  bool _clickPending = false;

  bool get _canPlay =>
      mounted &&
      _foreground &&
      (_route?.isCurrent ?? true) &&
      widget.enabled &&
      widget.controller.isPlaying;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _expandController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.enabled ? 1.0 : 0.0,
    )..addStatusListener(_onExpandStatusChanged);
    _expandCurve = CurvedAnimation(
      parent: _expandController,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _timeline = _RhythmTimeline(widget.controller.chart);
    _recomputeMaxRiskSpan();
    if (widget.enabled) _listen(widget.controller);
  }

  void _onExpandStatusChanged(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.dismissed ||
        status == AnimationStatus.forward) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
    final theme = Theme.of(context);
    _scheme = theme.brightness == Brightness.dark
        ? theme.colorScheme
        : AppTheme.buildDarkColorScheme(seedColor: theme.colorScheme.primary);
    _syncFrames();
  }

  @override
  void didUpdateWidget(ChartPlayMetronome oldWidget) {
    super.didUpdateWidget(oldWidget);
    final controllerChanged = oldWidget.controller != widget.controller;
    if (controllerChanged || oldWidget.enabled != widget.enabled) {
      if (oldWidget.enabled) _unlisten(oldWidget.controller);
      if (controllerChanged) {
        _timeline = _RhythmTimeline(widget.controller.chart);
        _clearLabels();
        _clearBpmLabels();
      }
      if (widget.enabled) _listen(widget.controller);
      _syncFrames();
      if (oldWidget.enabled != widget.enabled) {
        final duration = AppDesignTokens.motion(
          context,
          const Duration(milliseconds: 240),
        );
        if (duration == Duration.zero) {
          _expandController.value = widget.enabled ? 1.0 : 0.0;
        } else {
          _expandController.duration = duration;
          _expandController.reverseDuration = AppDesignTokens.motion(
            context,
            const Duration(milliseconds: 220),
          );
          if (widget.enabled) {
            _expandController.forward();
          } else {
            _expandController.reverse();
          }
        }
      }
    }
    if (!identical(oldWidget.riskMarks, widget.riskMarks)) {
      _recomputeMaxRiskSpan();
    }
    if (widget.enabled &&
        widget.soundEnabled &&
        (!oldWidget.enabled || !oldWidget.soundEnabled)) {
      _prepareClick();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _wasPlaying = false;
    _lastChartTime = null;
    _syncFrames();
  }

  void _syncFrames() {
    if (_canPlay && _timeline.marks.isNotEmpty) {
      if (!_frames.isAnimating) _frames.repeat();
    } else if (_frames.isAnimating) {
      _frames.stop();
    }
  }

  void _listen(SimaiPlayerController controller) {
    _wasPlaying = false;
    _lastChartTime = null;
    final rawBpm = _timeline.bpmAt(controller.timeNotifier.value);
    _bpm = rawBpm == null ? null : rawBpm * controller.playbackRate;
    controller.timeNotifier.addListener(_updatePlayback);
    controller.addListener(_updatePlayback);
  }

  void _unlisten(SimaiPlayerController controller) {
    controller.timeNotifier.removeListener(_updatePlayback);
    controller.removeListener(_updatePlayback);
  }

  void _updatePlayback() {
    final controller = widget.controller;
    final time = controller.timeNotifier.value;
    if (!time.isFinite) return;
    final rawBpm = _timeline.bpmAt(time);
    final bpm = rawBpm == null ? null : rawBpm * controller.playbackRate;
    final now = _clock.elapsedMicroseconds;
    final previousTime = _lastChartTime;
    final playing = _canPlay;
    final elapsed = (now - _lastSampleMicros) / Duration.microsecondsPerSecond;
    // 定位时更新节奏轨，但不补播跳过的音符。允许播放器轮询有少量抖动。
    final continuous = previousTime != null &&
        time >= previousTime &&
        time - previousTime <= elapsed * controller.playbackRate + 0.065;
    if (playing &&
        widget.soundEnabled &&
        !_soundUnavailable &&
        _timeline.marks.isNotEmpty) {
      _prepareClick();
      if (!_wasPlaying || continuous) {
        // 高频音符在同一轮询内到达时，只播放最近的一声，避免拖动或卡顿后补响。
        final index = _timeline.firstAtOrAfter(time + 1e-7) - 1;
        if (index >= 0) {
          final mark = _timeline.marks[index];
          final crossed = _wasPlaying
              ? mark.time > previousTime! + 1e-7
              : time - mark.time <= 0.035;
          if (crossed) {
            unawaited(_playClick(
                mark.accent == _NoteAccent.breakNote ||
                    mark.accent == _NoteAccent.breakStar ||
                    mark.simultaneous));
          }
        }
      }
    }
    _wasPlaying = playing;
    _lastChartTime = time;
    _lastSampleMicros = now;
    _syncFrames();
    if (bpm != _bpm || controller.playbackRate != _bpmLabelPlaybackRate) {
      setState(() => _bpm = bpm);
    }
  }

  void _prepareClick() {
    _soundLoad ??= _loadClick();
  }

  Future<void> _loadClick() async {
    final player = AudioPlayer()..positionUpdater = null;
    try {
      await player.setAudioContext(AudioContext(
        android: const AudioContextAndroid(
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ));
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        await player.setPlayerMode(PlayerMode.lowLatency);
      }
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource('audio/chart_metronome.wav'));
      _audio = player;
    } catch (error) {
      debugPrint('[ChartPlay] 节拍音准备失败: $error');
      if (mounted) setState(() => _soundUnavailable = true);
      await _disposeAudio(player);
    }
  }

  Future<void> _playClick(bool accent) async {
    final audio = _audio;
    if (audio == null || _clickPending) return;
    _clickPending = true;
    try {
      await audio.stop();
      if (!_canPlay || !widget.soundEnabled) return;
      await audio.setVolume(accent ? 0.68 : 0.40);
      if (_canPlay && widget.soundEnabled) await audio.resume();
    } catch (error) {
      if (mounted) {
        debugPrint('[ChartPlay] 节拍音播放失败: $error');
        setState(() => _soundUnavailable = true);
      }
    } finally {
      _clickPending = false;
    }
  }

  Future<void> _disposeAudio(AudioPlayer player) async {
    try {
      await player.dispose();
    } catch (error) {
      debugPrint('[ChartPlay] 释放节拍音失败: $error');
    }
  }

  @override
  void dispose() {
    if (widget.enabled) _unlisten(widget.controller);
    WidgetsBinding.instance.removeObserver(this);
    _clock.stop();
    _frames.dispose();
    _expandCurve.dispose();
    _expandController.dispose();
    _clearLabels();
    _clearBpmLabels();
    _clearRiskLabels();
    unawaited(_soundLoad?.then<void>((_) async {
      final player = _audio;
      if (player != null) await _disposeAudio(player);
    }));
    super.dispose();
  }

  void _clearLabels() {
    for (final label in _labels.values) {
      label.dispose();
    }
    _labels.clear();
    _labelLayout = null;
    _labelScale = null;
  }

  void _clearBpmLabels() {
    for (final label in _bpmLabels) {
      label.dispose();
    }
    _bpmLabels = const [];
    _bpmLabelPlaybackRate = null;
    _bpmLabelScaler = null;
  }

  void _clearRiskLabels() {
    for (final label in _riskLabels.values) {
      label.dispose();
    }
    _riskLabels.clear();
    _riskLabelScaler = null;
  }

  void _recomputeMaxRiskSpan() {
    var maxSpan = 0.0;
    for (final mark in widget.riskMarks) {
      final end = mark.endTime;
      if (end != null && end > mark.time) {
        final span = end - mark.time;
        if (span > maxSpan) maxSpan = span;
      }
    }
    _maxRiskSpan = maxSpan;
  }

  Map<String, TextPainter> _ensureRiskLabels(TextScaler scaler) {
    if (_riskLabelScaler != scaler) {
      _clearRiskLabels();
      _riskLabelScaler = scaler;
    }
    for (final mark in widget.riskMarks) {
      final key = '${mark.level.index}|${mark.tag}';
      _riskLabels.putIfAbsent(
        key,
        () => TextPainter(
          text: TextSpan(
            text: mark.tag,
            style: AppTheme.font(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: _riskColorOf(mark.level),
            ),
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout(),
      );
    }
    return _riskLabels;
  }

  List<TextPainter> _ensureBpmLabels(double playbackRate, TextScaler scaler) {
    if (_bpmLabelPlaybackRate == playbackRate &&
        _bpmLabelScaler == scaler &&
        _bpmLabels.length == _timeline.bpmChanges.length) {
      return _bpmLabels;
    }
    _clearBpmLabels();
    _bpmLabelPlaybackRate = playbackRate;
    _bpmLabelScaler = scaler;
    if (_timeline.bpmChanges.isEmpty) return _bpmLabels;
    _bpmLabels = [
      for (final change in _timeline.bpmChanges)
        TextPainter(
          text: TextSpan(
            text:
                '${change.increased ? '▲' : '▼'}${_formatDisplayBpm(change.bpm * playbackRate)}',
            style: AppTheme.number(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: change.increased ? _bpmIncreasedColor : _bpmDecreasedColor,
            ),
          ),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout(),
    ];
    return _bpmLabels;
  }

  TextPainter _rhythmLabel(String text) => _labels.putIfAbsent(
        text,
        () => TextPainter(
          text: TextSpan(text: text, style: _labelStyle),
          textDirection: TextDirection.ltr,
          textScaler: _labelScaler!,
        )..layout(),
      );

  _RhythmLabelLayout _layoutLabels(double scale) {
    if (_labelScale == scale && _labelLayout != null) return _labelLayout!;
    final marks = _timeline.marks;
    final labels = List<TextPainter?>.filled(marks.length, null);
    var right = double.negativeInfinity;
    var lastCenter = double.negativeInfinity;
    String? lastSubdivision;
    var edgePadding = 9.0;
    // 在整张谱面上只排一次。数字跟随音符滚动，移出视口时自然裁切。
    for (var i = 0; i < marks.length; i++) {
      final subdivision = _timeline.labels[i];
      if (subdivision == null) continue;
      final center = marks[i].time * scale;
      // 连续相同的细分只间隔标注，变化处仍尽早显示。
      if (lastSubdivision == subdivision && center - lastCenter < 52) continue;
      final text = _rhythmLabel(subdivision);
      final halfWidth = text.width / 2;
      if (center - halfWidth < right + 5) continue;
      labels[i] = text;
      lastSubdivision = subdivision;
      lastCenter = center;
      right = center + halfWidth;
      edgePadding = math.max(edgePadding, halfWidth);
    }
    _labelScale = scale;
    return _labelLayout = (labels: labels, edgePadding: edgePadding);
  }

  static String _formatDisplayBpm(double bpm) {
    final rounded = (bpm * 10).roundToDouble() / 10.0;
    return (rounded - rounded.roundToDouble()).abs() < 1e-6
        ? rounded.round().toString()
        : rounded.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = _scheme;
    final available = _timeline.marks.isNotEmpty;
    final enabled = widget.enabled && available;
    final sound = widget.soundEnabled && !_soundUnavailable;
    final bpm = _bpm;
    final labelStyle = AppTheme.number(
      fontSize: 10,
      fontWeight: FontWeight.w600,
      color: scheme.onSurfaceVariant,
    );
    final labelScaler = MediaQuery.textScalerOf(context);
    if (labelStyle != _labelStyle || labelScaler != _labelScaler) {
      _clearLabels();
      _labelStyle = labelStyle;
      _labelScaler = labelScaler;
    }
    final bpmLabels = _ensureBpmLabels(
      widget.controller.playbackRate,
      labelScaler,
    );
    final riskMarks = widget.riskMarks;
    final riskLabels = riskMarks.isEmpty
        ? const <String, TextPainter>{}
        : _ensureRiskLabels(labelScaler);
    ChartRiskLevel? peakRisk;
    if (riskMarks.isNotEmpty) {
      peakRisk = ChartRiskLevel.caution;
      for (final mark in riskMarks) {
        if (mark.level.index < peakRisk!.index) {
          peakRisk = mark.level;
          if (peakRisk == ChartRiskLevel.high) break;
        }
      }
    }
    final buttonMotion = AppDesignTokens.motion(
      context,
      const Duration(milliseconds: 200),
    );
    final showExpanded = enabled || !_expandController.isDismissed;
    final rightControlsSlide = Tween<Offset>(
      begin: const Offset(0.08, 0),
      end: Offset.zero,
    ).animate(_expandCurve);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: AppDesignTokens.minTouchTarget,
          child: Row(children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Semantics(
                selected: enabled,
                child: AnimatedContainer(
                  duration: buttonMotion,
                  curve: Curves.easeOutCubic,
                  height: 32,
                  decoration: BoxDecoration(
                    color: enabled
                        ? scheme.primary.withValues(alpha: 0.11)
                        : Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: TextButton.icon(
                    onPressed: available
                        ? () => widget.onEnabledChanged(!enabled)
                        : null,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      minimumSize: const Size(0, 32),
                      backgroundColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      foregroundColor:
                          enabled ? scheme.primary : scheme.onSurfaceVariant,
                      textStyle: AppTheme.font(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
                      splashFactory: NoSplash.splashFactory,
                      overlayColor: Colors.transparent,
                    ),
                    icon: AnimatedSwitcher(
                      duration: buttonMotion,
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) =>
                          FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween<double>(begin: 0.78, end: 1.0)
                              .animate(animation),
                          child: child,
                        ),
                      ),
                      child: Icon(
                        enabled
                            ? Icons.graphic_eq_rounded
                            : Icons.timer_outlined,
                        key: ValueKey<bool>(enabled),
                        size: 18,
                      ),
                    ),
                    label: Text(l10n.chartMetronome),
                  ),
                ),
              ),
            ),
            if (showExpanded) ...[
              const SizedBox(width: 8),
              Expanded(
                child: IgnorePointer(
                  ignoring: !enabled,
                  child: FadeTransition(
                    opacity: _expandCurve,
                    child: SlideTransition(
                      position: rightControlsSlide,
                      child: Row(
                        children: [
                          if (peakRisk != null) ...[
                            Flexible(
                              fit: FlexFit.loose,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: Semantics(
                                  button: widget.onRiskTap != null,
                                  child: InkWell(
                                    onTap: widget.onRiskTap,
                                    borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusPill),
                                    splashFactory: NoSplash.splashFactory,
                                    highlightColor: Colors.transparent,
                                    hoverColor: Colors.transparent,
                                    focusColor: Colors.transparent,
                                    child: Container(
                                      height: 32,
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10),
                                      decoration: BoxDecoration(
                                        color: _riskColorOf(peakRisk)
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(
                                            AppDesignTokens.radiusPill),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          Container(
                                            width: 6.5,
                                            height: 6.5,
                                            decoration: BoxDecoration(
                                              color: _riskColorOf(peakRisk),
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: 5.5),
                                          Text(
                                            l10n.riskMetronomeCount(
                                                riskMarks.length),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              height: 1.0,
                                              color: _riskColorOf(peakRisk),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: bpm == null
                                ? const SizedBox.shrink()
                                : FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.baseline,
                                      textBaseline: TextBaseline.alphabetic,
                                      children: [
                                        Text('BPM',
                                            style: TextStyle(
                                              letterSpacing: 1.2,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w700,
                                              color: scheme.onSurfaceVariant,
                                            )),
                                        const SizedBox(width: 6),
                                        Text(_formatDisplayBpm(bpm),
                                            style: AppTheme.number(
                                              fontSize: 19,
                                              fontWeight: FontWeight.w700,
                                              color: scheme.onSurface,
                                            )),
                                      ],
                                    ),
                                  ),
                          ),
                          IconButton(
                            tooltip: _soundUnavailable
                                ? l10n.chartMetronomeSoundUnavailable
                                : l10n.chartMetronomeSound,
                            isSelected: sound,
                            onPressed: _soundUnavailable
                                ? null
                                : () =>
                                    widget.onSoundChanged(!widget.soundEnabled),
                            icon: Icon(Icons.volume_off_outlined,
                                size: 19, color: scheme.onSurfaceVariant),
                            selectedIcon: Icon(Icons.volume_up_outlined,
                                size: 19, color: scheme.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ]),
        ),
        if (showExpanded)
          ClipRect(
            child: SizeTransition(
              sizeFactor: _expandCurve,
              axisAlignment: -1.0,
              child: FadeTransition(
                opacity: _expandCurve,
                child: SizedBox(
                  width: double.infinity,
                  height: (riskMarks.isNotEmpty ? 86 : 78) +
                      labelScaler.scale(10) -
                      10,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _RhythmTrackPainter(
                        timeline: _timeline,
                        controller: widget.controller,
                        frames: _frames,
                        scheme: scheme,
                        layoutLabels: _layoutLabels,
                        bpmLabels: bpmLabels,
                        riskMarks: riskMarks,
                        riskLabels: riskLabels,
                        maxRiskSpan: _maxRiskSpan,
                        speed: widget.speed,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _RhythmTrackPainter extends CustomPainter {
  _RhythmTrackPainter({
    required this.timeline,
    required this.controller,
    required this.frames,
    required this.scheme,
    required this.layoutLabels,
    required this.bpmLabels,
    required this.riskMarks,
    required this.riskLabels,
    required this.maxRiskSpan,
    required this.speed,
  }) : super(repaint: Listenable.merge([frames, controller.timeNotifier]));

  final _RhythmTimeline timeline;
  final SimaiPlayerController controller;
  final AnimationController frames;
  final ColorScheme scheme;
  final _RhythmLabelLayout Function(double) layoutLabels;
  final List<TextPainter> bpmLabels;
  final List<ChartMetronomeRiskMark> riskMarks;
  final Map<String, TextPainter> riskLabels;
  final double maxRiskSpan;
  final double speed;

  // 复用静态画笔与路径实例，消除 120Hz 重绘时每帧新建对象的堆分配。
  final Paint _notePaint = Paint();
  final Paint _guidePaint = Paint()..strokeWidth = 1;
  final Paint _bpmLinePaint = Paint()..strokeWidth = 1.5;
  final Paint _riskPaint = Paint()..strokeWidth = 1.5;
  final Paint _riskFillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _holdFillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _holdStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1;
  final Paint _slideFillPaint = Paint()..style = PaintingStyle.fill;
  final Paint _slideStrokePaint = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.15
    ..strokeCap = StrokeCap.round;
  final Paint _headPaint = Paint()
    ..strokeWidth = 1.4
    ..style = PaintingStyle.stroke;
  final Path _starPath = Path();
  final Path _chevronPath = Path();

  void _buildStarPath(double cx, double cy, double outerR) {
    _starPath.reset();
    final innerR = outerR * 0.44;
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + i * math.pi / 5;
      final px = cx + r * math.cos(angle);
      final py = cy + r * math.sin(angle);
      if (i == 0) {
        _starPath.moveTo(px, py);
      } else {
        _starPath.lineTo(px, py);
      }
    }
    _starPath.close();
  }

  int _firstRiskAtOrAfter(double time) {
    var low = 0;
    var high = riskMarks.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (riskMarks[mid].time < time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  // 按真实变速区间绘制拍格。仅遍历可见部分，流速低时自动收起细分刻度。
  void _paintBeatGrid(Canvas canvas, Size size, double time, double headX,
      double scale, double topY, double majorBottomY) {
    final segments = timeline.segments;
    if (segments.isEmpty) return;
    final left = time - headX / scale;
    final right = time + (size.width - headX) / scale;
    for (var i = timeline._segmentIndex(left); i < segments.length; i++) {
      final segment = segments[i];
      if (segment.startSeconds > right) break;
      final beat = 60 / segment.bpm;
      final spacing = beat * scale;
      if (!spacing.isFinite || spacing < 3) continue;
      final divisions = spacing >= 44
          ? 4
          : spacing >= 22
              ? 2
              : 1;
      final firstBeat = timeline._beatsAtStart[i];
      final start = math.max(left, segment.startSeconds);
      final tick =
          ((firstBeat + (start - segment.startSeconds) / beat) * divisions)
              .ceil();
      for (var k = tick;; k++) {
        final at = segment.startSeconds + (k / divisions - firstBeat) * beat;
        if (at > right || at >= segment.endSeconds) break;
        final x = headX + (at - time) * scale;
        final major = k % divisions == 0;
        _guidePaint.color =
            scheme.onSurface.withValues(alpha: major ? .15 : .08);
        canvas.drawLine(
          Offset(x, topY),
          Offset(x, major ? majorBottomY : topY + 5.5),
          _guidePaint,
        );
      }
    }
  }

  final _occupiedTop = <(double, double)>[];

  bool _canPlaceTopLabel(double left, double right) {
    for (final (l, r) in _occupiedTop) {
      if (left < r + 4.0 && right > l - 4.0) return false;
    }
    _occupiedTop.add((left, right));
    return true;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = frames.isAnimating
        ? controller.chartTime
        : controller.timeNotifier.value;
    if (!time.isFinite || size.width < 32) return;
    final hasRisks = riskMarks.isNotEmpty;
    final noteY = hasRisks ? 40.0 : 35.0;
    final topBandY = hasRisks ? 16.0 : 3.0;
    final headX = math.min(36.0, size.width * 0.14);
    final safeSpeed = speed.isFinite ? speed.clamp(0.5, 3.0).toDouble() : 1.0;
    final scale = (size.width - headX) * safeSpeed / 2.1;
    final paint = _notePaint..style = PaintingStyle.fill;
    canvas.save();
    final rail =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10));
    canvas.clipRRect(rail);
    canvas.drawRRect(
        rail, paint..color = scheme.onSurface.withValues(alpha: .055));
    canvas.drawRect(Rect.fromLTWH(0, 0, headX, size.height),
        paint..color = scheme.primary.withValues(alpha: .09));
    _paintBeatGrid(canvas, size, time, headX, scale, topBandY, noteY + 20.0);

    // 风险区间底带绘在最下层，不遮挡 HOLD/SLIDE 滑条与音符圆点。
    final riskStart = hasRisks
        ? _firstRiskAtOrAfter(time - (headX + 80.0) / scale - maxRiskSpan)
        : 0;
    ChartRiskLevel? activeHeadRisk;
    if (hasRisks) {
      for (var i = riskStart; i < riskMarks.length; i++) {
        final mark = riskMarks[i];
        final x = headX + (mark.time - time) * scale;
        if (x > size.width + 8.0) break;
        final end = mark.endTime;
        final endX = end != null && end > mark.time
            ? headX + (end - time) * scale
            : x;
        if (endX < -8.0) continue;
        final nearHead = (x - headX).abs() < 8.0 ||
            (mark.time <= time && (end ?? mark.time) >= time);
        if (nearHead &&
            (activeHeadRisk == null ||
                mark.level.index < activeHeadRisk.index)) {
          activeHeadRisk = mark.level;
        }
        if (end != null && end > mark.time) {
          final bandLeft = math.max(0.0, x);
          final bandRight = math.min(size.width, endX);
          if (bandRight > bandLeft + 1.0) {
            final past = end < time;
            _riskFillPaint.color =
                _riskColorOf(mark.level).withValues(alpha: past ? 0.08 : 0.14);
            canvas.drawRRect(
              RRect.fromLTRBR(
                bandLeft,
                noteY - 9.0,
                bandRight,
                noteY + 9.0,
                const Radius.circular(6),
              ),
              _riskFillPaint,
            );
          }
        }
      }
    }

    final guide = _guidePaint..color = scheme.outlineVariant;
    canvas.drawLine(Offset(0, noteY), Offset(size.width, noteY), guide);

    // 第 2 层：HOLD 长按持续条带（位于主节拍线之上，支持重叠双轨）。
    if (timeline.holds.isNotEmpty) {
      final holdStart = timeline.firstHoldAtOrAfter(
        time - (headX + 16.0) / scale - timeline.maxHoldSpan,
      );
      for (var i = holdStart; i < timeline.holds.length; i++) {
        final h = timeline.holds[i];
        final xStart = headX + (h.start - time) * scale;
        if (xStart > size.width + 8.0) break;
        final xEnd = headX + (h.end - time) * scale;
        if (xEnd < -8.0) continue;
        final cy = h.lane == 0 ? noteY - 16.5 : noteY - 10.5;
        final past = h.end < time;
        final baseColor = h.isBreak
            ? _breakColor
            : (h.isTouch ? _holdTouchColor : _holdTapColor);
        // 起点垂线连向主线，表明此长按条属于哪个拍点。
        if (xStart >= -4.0 && xStart <= size.width + 4.0) {
          _holdStrokePaint.color = baseColor.withValues(alpha: past ? 0.18 : 0.42);
          canvas.drawLine(Offset(xStart, cy + 2.5), Offset(xStart, noteY), _holdStrokePaint);
        }
        final left = math.max(-6.0, xStart);
        final right = math.min(size.width + 6.0, math.max(xStart + 3.0, xEnd));
        final rect = RRect.fromLTRBR(
          left,
          cy - 2.5,
          right,
          cy + 2.5,
          const Radius.circular(2.5),
        );
        _holdFillPaint.color = baseColor.withValues(alpha: past ? 0.16 : 0.34);
        canvas.drawRRect(rect, _holdFillPaint);
        _holdStrokePaint.color = baseColor.withValues(alpha: past ? 0.32 : 0.85);
        canvas.drawRRect(rect, _holdStrokePaint);
        if (xEnd >= -4.0 && xEnd <= size.width + 4.0) {
          _holdFillPaint.color = baseColor.withValues(alpha: past ? 0.38 : 0.95);
          canvas.drawRRect(
            RRect.fromLTRBR(
              xEnd - 1.25,
              cy - 3.5,
              xEnd + 1.25,
              cy + 3.5,
              const Radius.circular(1.2),
            ),
            _holdFillPaint,
          );
        }
      }
    }

    // 第 4 层：SLIDE 滑条等待延迟线与滑行持续条（位于主节拍线之下，支持重叠双轨）。
    if (timeline.slides.isNotEmpty) {
      final slideStart = timeline.firstSlideAtOrAfter(
        time - (headX + 16.0) / scale - timeline.maxSlideSpan,
      );
      for (var i = slideStart; i < timeline.slides.length; i++) {
        final s = timeline.slides[i];
        final xHead = headX + (s.headTime - time) * scale;
        if (xHead > size.width + 8.0) break;
        final xEnd = headX + (s.end - time) * scale;
        if (xEnd < -8.0) continue;
        final xMove = headX + (s.moveStart - time) * scale;
        final cy = s.lane == 0 ? noteY + 12.0 : noteY + 18.5;
        final past = s.end < time;
        final baseColor = s.isBreak ? _breakColor : _slideColor;

        // 从星头引出虚线等待段，直观展示「拍完星头等多久才起滑」。
        if (s.hasHead && xHead >= -4.0 && xHead <= size.width + 4.0) {
          _slideStrokePaint.color =
              baseColor.withValues(alpha: past ? 0.16 : 0.38);
          canvas.drawLine(
            Offset(xHead, noteY + 2.0),
            Offset(xHead, cy),
            _slideStrokePaint,
          );
        }
        if (xMove > xHead + 3.0) {
          _slideStrokePaint.color =
              baseColor.withValues(alpha: past ? 0.20 : 0.54);
          var dx = math.max(-6.0, xHead);
          final dashEnd = math.min(size.width + 6.0, xMove);
          while (dx < dashEnd) {
            final segEnd = math.min(dx + 3.0, dashEnd);
            canvas.drawLine(
              Offset(dx, cy),
              Offset(segEnd, cy),
              _slideStrokePaint,
            );
            dx += 6.0;
          }
        }
        if (xMove >= -4.0 && xMove <= size.width + 4.0) {
          _slideFillPaint.color =
              baseColor.withValues(alpha: past ? 0.35 : 0.90);
          canvas.drawCircle(Offset(xMove, cy), 2.0, _slideFillPaint);
        }

        // 滑行持续段：半透明胶囊 + 描边 + 向右流动箭纹 + 终点竖帽。
        final barLeft = math.max(-6.0, xMove);
        final barRight = math.min(size.width + 6.0, math.max(xMove + 3.0, xEnd));
        if (barRight > barLeft) {
          final rect = RRect.fromLTRBR(
            barLeft,
            cy - 2.75,
            barRight,
            cy + 2.75,
            const Radius.circular(2.75),
          );
          _slideFillPaint.color =
              baseColor.withValues(alpha: past ? 0.14 : 0.28);
          canvas.drawRRect(rect, _slideFillPaint);
          _slideStrokePaint.color =
              baseColor.withValues(alpha: past ? 0.30 : 0.82);
          canvas.drawRRect(rect, _slideStrokePaint);

          // 内部方向箭纹（每隔 10px 绘制一个精致 ›，避免短条拥挤）。
          final innerStart = math.max(xMove + 5.0, 2.0);
          final innerEnd = math.min(xEnd - 4.0, size.width - 2.0);
          if (innerEnd - innerStart >= 6.0) {
            _slideStrokePaint.color =
                baseColor.withValues(alpha: past ? 0.28 : 0.88);
            for (var ax = innerStart; ax <= innerEnd; ax += 10.0) {
              _chevronPath.reset();
              _chevronPath.moveTo(ax - 1.8, cy - 1.7);
              _chevronPath.lineTo(ax + 0.8, cy);
              _chevronPath.lineTo(ax - 1.8, cy + 1.7);
              canvas.drawPath(_chevronPath, _slideStrokePaint);
            }
          }
        }
        if (xEnd >= -4.0 && xEnd <= size.width + 4.0) {
          _slideFillPaint.color =
              baseColor.withValues(alpha: past ? 0.38 : 0.96);
          canvas.drawRRect(
            RRect.fromLTRBR(
              xEnd - 1.25,
              cy - 3.6,
              xEnd + 1.25,
              cy + 3.6,
              const Radius.circular(1.2),
            ),
            _slideFillPaint,
          );
        }
      }
    }

    // 用区间表统一避让 BPM 与风险标签，避免右侧 BPM 标签阻塞左侧风险标签。
    _occupiedTop.clear();
    final bpmChanges = timeline.bpmChanges;
    if (bpmChanges.isNotEmpty) {
      final bpmStart = timeline.firstBpmChangeAtOrAfter(
        time - (headX + 80.0) / scale,
      );
      for (var i = bpmStart; i < bpmChanges.length; i++) {
        final change = bpmChanges[i];
        final x = headX + (change.time - time) * scale;
        if (x > size.width + 4.0) break;
        final past = change.time < time;
        final color =
            change.increased ? _bpmIncreasedColor : _bpmDecreasedColor;
        _bpmLinePaint.color = color.withValues(alpha: past ? 0.35 : 0.85);
        canvas.drawLine(
          Offset(x, 2.0),
          Offset(x, size.height - 17.0),
          _bpmLinePaint,
        );
        if (i < bpmLabels.length) {
          final label = bpmLabels[i];
          final dx = x + 3.0;
          if (dx + label.width > 0.0 &&
              _canPlaceTopLabel(dx, dx + label.width)) {
            label.paint(canvas, Offset(dx, hasRisks ? 3.5 : 1.0));
          }
        }
      }
    }
    final topLabels = <(TextPainter label, double dx, double dy, Color bg)>[];
    if (hasRisks) {
      for (var i = riskStart; i < riskMarks.length; i++) {
        final mark = riskMarks[i];
        final x = headX + (mark.time - time) * scale;
        if (x > size.width + 64.0) break;
        if (x < -64.0) continue;
        final past = mark.time < time;
        final color = _riskColorOf(mark.level);
        // 竖线止于底部细分数字上方，底部保留紧凑圆角锚点避免压字。
        if (x >= -8.0 && x <= size.width + 8.0) {
          _riskPaint.color = color.withValues(alpha: past ? 0.22 : 0.65);
          canvas.drawLine(
            Offset(x, 16.0),
            Offset(x, size.height - 18.0),
            _riskPaint,
          );
          _riskFillPaint.color = color.withValues(alpha: past ? 0.32 : 0.90);
          canvas.drawRRect(
            RRect.fromLTRBR(
              x - 4.0,
              size.height - 4.5,
              x + 4.0,
              size.height - 1.5,
              const Radius.circular(1.5),
            ),
            _riskFillPaint,
          );
        }
        final label = riskLabels['${mark.level.index}|${mark.tag}'];
        if (label != null) {
          final pillWidth = label.width + 8.0;
          // 使用真实物理横坐标配合外层裁切，让标签与竖线同步滑入滑出。
          final dx = x - pillWidth / 2;
          if (dx + pillWidth > 0.0 &&
              dx < size.width &&
              _canPlaceTopLabel(dx, dx + pillWidth)) {
            topLabels.add((
              label,
              dx,
              2.0,
              color.withValues(alpha: past ? 0.16 : 0.28),
            ));
          }
        }
      }
    }
    final marks = timeline.marks;
    final layout = layoutLabels(scale);
    final start = timeline.firstAtOrAfter(
      time - (headX + layout.edgePadding) / scale,
    );
    var hit = false;
    for (var i = start; i < marks.length; i++) {
      final mark = marks[i];
      final x = headX + (mark.time - time) * scale;
      if (x > size.width + layout.edgePadding) break;
      final nextGap = i + 1 < marks.length
          ? (marks[i + 1].time - mark.time) * scale
          : double.infinity;
      final previousGap =
          i > 0 ? (mark.time - marks[i - 1].time) * scale : double.infinity;
      final past = mark.time < time;
      final nearHead = (x - headX).abs() < 5;
      hit |= nearHead;
      final alpha = past && !nearHead ? 0.36 : 1.0;
      final radius = (math.min(nextGap, previousGap) * .34).clamp(1.8, 5.8);
      final center = Offset(x, noteY);

      switch (mark.accent) {
        case _NoteAccent.star:
        case _NoteAccent.breakStar:
          final isBreakStar = mark.accent == _NoteAccent.breakStar;
          final starR = isBreakStar
              ? radius.clamp(5.0, 7.6)
              : radius.clamp(4.4, 6.9);
          final fillColor = isBreakStar
              ? _breakColor
              : (mark.simultaneous ? _eachStarColor : _starColor);
          final strokeColor = isBreakStar
              ? _eachStarColor
              : (mark.simultaneous ? const Color(0xFFFFF8E1) : const Color(0xFFB2EBF2));
          _buildStarPath(x, noteY, starR);
          paint
            ..style = PaintingStyle.fill
            ..color = fillColor.withValues(alpha: alpha);
          canvas.drawPath(_starPath, paint);
          _holdStrokePaint.color = strokeColor.withValues(alpha: alpha * 0.85);
          canvas.drawPath(_starPath, _holdStrokePaint);
        case _NoteAccent.breakNote:
          paint
            ..style = PaintingStyle.fill
            ..color = _breakColor.withValues(alpha: alpha);
          if (mark.simultaneous && radius > 3) {
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2;
            canvas.drawCircle(center, radius + 2.2, paint);
            paint.style = PaintingStyle.fill;
          }
          canvas.save();
          canvas.translate(x, noteY);
          canvas.rotate(math.pi / 4);
          canvas.drawRect(
              Rect.fromCenter(
                center: Offset.zero,
                width: radius * 1.65,
                height: radius * 1.65,
              ),
              paint);
          canvas.restore();
        case _NoteAccent.hold:
          final holdColor = mark.simultaneous ? _eachStarColor : _holdTapColor;
          paint
            ..style = PaintingStyle.fill
            ..color = holdColor.withValues(alpha: alpha);
          canvas.drawCircle(center, radius, paint);
          paint.color = scheme.surfaceContainerLowest.withValues(alpha: alpha * 0.85);
          canvas.drawCircle(center, radius * 0.42, paint);
        case _NoteAccent.touch:
          final touchColor = _holdTouchColor;
          paint
            ..style = PaintingStyle.fill
            ..color = touchColor.withValues(alpha: alpha * 0.25);
          canvas.drawCircle(center, radius, paint);
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = touchColor.withValues(alpha: alpha);
          canvas.drawCircle(center, radius, paint);
          paint.style = PaintingStyle.fill;
        case _NoteAccent.tap:
          final tapColor = mark.simultaneous ? _eachStarColor : scheme.primary;
          paint
            ..style = PaintingStyle.fill
            ..color = tapColor.withValues(alpha: alpha);
          if (mark.simultaneous && radius > 3) {
            paint
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.2;
            canvas.drawCircle(center, radius + 2, paint);
            paint.style = PaintingStyle.fill;
          }
          canvas.drawCircle(center, radius, paint);
      }

      final text = layout.labels[i];
      if (text != null) {
        text.paint(
          canvas,
          Offset(x - text.width / 2, size.height - text.height - 6),
        );
      }
    }
    final headPaint = _headPaint..color = scheme.primary;
    final center = Offset(headX, noteY);
    if (activeHeadRisk != null) {
      canvas.drawCircle(
        center,
        15,
        paint..color = _riskColorOf(activeHeadRisk).withValues(alpha: .22),
      );
    }
    if (hit) {
      canvas.drawCircle(
          center, 13, paint..color = scheme.primary.withValues(alpha: .18));
    }
    final headTop = hasRisks ? 17.0 : 4.0;
    canvas.drawLine(Offset(headX, headTop), Offset(headX, noteY - 9), headPaint);
    canvas.drawLine(Offset(headX, noteY + 9), Offset(headX, noteY + 22), headPaint);
    canvas.drawCircle(center, 9, headPaint);
    canvas.drawRRect(
        RRect.fromLTRBR(headX - 3, headTop, headX + 3, headTop + 3,
            const Radius.circular(1)),
        paint..color = scheme.primary);
    // 顶部风险标签胶囊绘制在播放头之上，保证经过播放头时文字仍锐利可读。
    for (final (label, dx, dy, bg) in topLabels) {
      final pillWidth = label.width + 8.0;
      _riskFillPaint.color = scheme.surfaceContainerLowest.withValues(alpha: 0.75);
      canvas.drawRRect(
        RRect.fromLTRBR(dx, dy, dx + pillWidth, dy + label.height + 3.0,
            const Radius.circular(4)),
        _riskFillPaint,
      );
      _riskFillPaint.color = bg;
      canvas.drawRRect(
        RRect.fromLTRBR(dx, dy, dx + pillWidth, dy + label.height + 3.0,
            const Radius.circular(4)),
        _riskFillPaint,
      );
      label.paint(canvas, Offset(dx + 4.0, dy + 1.5));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RhythmTrackPainter oldDelegate) =>
      timeline != oldDelegate.timeline ||
      controller != oldDelegate.controller ||
      scheme != oldDelegate.scheme ||
      layoutLabels != oldDelegate.layoutLabels ||
      bpmLabels != oldDelegate.bpmLabels ||
      !identical(riskMarks, oldDelegate.riskMarks) ||
      riskLabels != oldDelegate.riskLabels ||
      speed != oldDelegate.speed;
}
