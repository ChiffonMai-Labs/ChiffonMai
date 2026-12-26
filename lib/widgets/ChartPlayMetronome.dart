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

enum _NoteAccent { tap, touch, sustain, breakNote }

typedef _RhythmMark = ({double time, _NoteAccent accent, bool simultaneous});
typedef _BpmChangeMark = ({double time, double bpm, bool increased});

const Color _bpmIncreasedColor = Color(0xFFFF8A65);
const Color _bpmDecreasedColor = Color(0xFF64B5F6);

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
    for (final collection in chart.noteCollections) {
      if (collection.isEmpty || !collection.time.isFinite) continue;
      final time = collection.time;
      final existing = notesAtTime[time];
      var accent = existing?.accent ?? _NoteAccent.tap;
      for (final note in collection) {
        final kind = _accentFor(note);
        if (kind.index > accent.index) accent = kind;
      }
      notesAtTime[time] = (
        time: time,
        accent: accent,
        simultaneous: existing != null || collection.length > 1,
      );
    }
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
  late final List<String?> labels;

  static _NoteAccent _accentFor(Note note) {
    if (note.type == NoteType.breakNote ||
        (note.styles & NoteStyles.breakHead) != 0) {
      return _NoteAccent.breakNote;
    }
    if (note.length != null || note.slidePaths.isNotEmpty) {
      return _NoteAccent.sustain;
    }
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
  });

  final SimaiPlayerController controller;
  final bool enabled;
  final bool soundEnabled;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<bool> onSoundChanged;

  /// 节拍器轨道滚动流速倍率（合理范围 0.5 ~ 3.0，默认 1.0）。
  final double speed;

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
                mark.accent == _NoteAccent.breakNote || mark.simultaneous));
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
                      backgroundColor: Colors.transparent,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      foregroundColor:
                          enabled ? scheme.primary : scheme.onSurfaceVariant,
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
                        size: 19,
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
                  height: 58 + labelScaler.scale(10) - 10,
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _RhythmTrackPainter(
                        timeline: _timeline,
                        controller: widget.controller,
                        frames: _frames,
                        scheme: scheme,
                        layoutLabels: _layoutLabels,
                        bpmLabels: bpmLabels,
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
    required this.speed,
  }) : super(repaint: Listenable.merge([frames, controller.timeNotifier]));

  final _RhythmTimeline timeline;
  final SimaiPlayerController controller;
  final AnimationController frames;
  final ColorScheme scheme;
  final _RhythmLabelLayout Function(double) layoutLabels;
  final List<TextPainter> bpmLabels;
  final double speed;

  // 复用静态画笔实例，消除 120Hz 重绘时每帧新建 Paint 的堆分配。
  final Paint _notePaint = Paint();
  final Paint _guidePaint = Paint()..strokeWidth = 1;
  final Paint _bpmLinePaint = Paint()..strokeWidth = 1.5;
  final Paint _headPaint = Paint()
    ..strokeWidth = 1.4
    ..style = PaintingStyle.stroke;

  // 按真实变速区间绘制拍格。仅遍历可见部分，流速低时自动收起细分刻度。
  void _paintBeatGrid(
      Canvas canvas, Size size, double time, double headX, double scale) {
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
            scheme.onSurface.withValues(alpha: major ? .16 : .09);
        canvas.drawLine(Offset(x, 3), Offset(x, major ? 35 : 9), _guidePaint);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final time = frames.isAnimating
        ? controller.chartTime
        : controller.timeNotifier.value;
    if (!time.isFinite || size.width < 32) return;
    const noteY = 23.0;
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
    _paintBeatGrid(canvas, size, time, headX, scale);
    final guide = _guidePaint..color = scheme.outlineVariant;
    canvas.drawLine(const Offset(0, noteY), Offset(size.width, noteY), guide);
    final bpmChanges = timeline.bpmChanges;
    if (bpmChanges.isNotEmpty) {
      final bpmStart = timeline.firstBpmChangeAtOrAfter(
        time - (headX + 80.0) / scale,
      );
      var lastBpmLabelRight = double.negativeInfinity;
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
          Offset(x, size.height - 4.0),
          _bpmLinePaint,
        );
        if (i < bpmLabels.length) {
          final label = bpmLabels[i];
          final dx = x + 3.0;
          if (dx >= lastBpmLabelRight + 4.0 && dx + label.width > 0.0) {
            label.paint(canvas, Offset(dx, 1.0));
            lastBpmLabelRight = dx + label.width;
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
      final accent = switch (mark.accent) {
        _NoteAccent.tap => scheme.primary,
        _NoteAccent.touch => scheme.secondary,
        _NoteAccent.sustain => scheme.tertiary,
        _NoteAccent.breakNote => scheme.error,
      };
      final radius = (math.min(nextGap, previousGap) * .35).clamp(1.5, 6.0);
      final center = Offset(x, noteY);
      paint.color = accent.withValues(alpha: past && !nearHead ? .35 : 1);
      if (mark.simultaneous && radius > 3) {
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2;
        canvas.drawCircle(center, radius + 2, paint);
        paint.style = PaintingStyle.fill;
      }
      if (mark.accent == _NoteAccent.breakNote) {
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
      } else {
        canvas.drawCircle(center, radius, paint);
      }

      final text = layout.labels[i];
      if (text != null) {
        text.paint(
          canvas,
          Offset(x - text.width / 2, size.height - text.height - 7),
        );
      }
    }
    final headPaint = _headPaint..color = scheme.primary;
    final center = Offset(headX, noteY);
    if (hit) {
      canvas.drawCircle(
          center, 13, paint..color = scheme.primary.withValues(alpha: .18));
    }
    canvas.drawLine(Offset(headX, 0), Offset(headX, noteY - 9), headPaint);
    canvas.drawLine(Offset(headX, noteY + 9), Offset(headX, 37), headPaint);
    canvas.drawCircle(center, 9, headPaint);
    canvas.drawRRect(
        RRect.fromLTRBR(headX - 4, 0, headX + 4, 4, const Radius.circular(1)),
        paint..color = scheme.primary);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RhythmTrackPainter oldDelegate) =>
      timeline != oldDelegate.timeline ||
      controller != oldDelegate.controller ||
      scheme != oldDelegate.scheme ||
      layoutLabels != oldDelegate.layoutLabels ||
      bpmLabels != oldDelegate.bpmLabels ||
      speed != oldDelegate.speed;
}
