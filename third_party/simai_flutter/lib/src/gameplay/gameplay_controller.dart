import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../structures/location.dart';
import '../structures/mai_chart.dart';
import '../structures/note.dart';
import '../structures/note_collection.dart';
import '../structures/note_group.dart';
import '../structures/note_styles.dart';
import '../structures/note_type.dart';
import '../structures/slide_path.dart';
import '../structures/slide_segment.dart';
import 'gameplay_models.dart';
import 'gameplay_session.dart';
import '../ui/simai_player.dart';

class SimaiGameplayController extends ChangeNotifier {
  SimaiGameplayController({
    required this.chart,
    this.audioAsset,
    this.audioFilePath,
    this.backgroundImageProvider,
    this.initialChartTime = 0.0,
    this.title,
    this.difficultyLabel,
    this.difficultyColor,
    this.chartTypeLabel,
    SimaiGameplaySettings settings = const SimaiGameplaySettings(),
  }) : assert(
         audioAsset == null || audioFilePath == null,
         'audioAsset and audioFilePath cannot both be set.',
       ),
       _settings = settings.normalized();

  final MaiChart chart;
  SimaiPlayerController? preview;
  double? _best;
  double? get best => _best;
  double? failedAt;
  String Function(BuildContext)? targetLabel;
  String Function(BuildContext, SimaiFailureAction)? actionLabel;
  int practiceRounds = 0;

  void setBest(double? value) {
    if (_best == value || _disposed) return;
    _best = value;
    notifyListeners();
  }

  // 只纳入片段内起手的音符，保留原始时间轴与变速点，尾部延长至长条、滑星结束。
  MaiChart _practiceChart(double start, double end) {
    final subset = MaiChart()..timingChanges = chart.timingChanges;
    subset.noteCollections = chart.noteCollections
        .where((group) => group.time >= start && group.time < end)
        .toList();
    subset.finishTiming = end;
    return subset;
  }

  final String? audioAsset;
  final String? audioFilePath;
  final ImageProvider? backgroundImageProvider;
  final double initialChartTime;
  final String? title;
  final String? difficultyLabel;
  final Color? difficultyColor;
  final String? chartTypeLabel;

  // 延迟到首次读取 chartSummary 时再构建统计，避免进预览页时提前构造废弃的 SimaiGameplaySession。
  SimaiGameplayChartSummary? _summary;
  SimaiGameplaySettings _settings;
  SimaiGameplaySession? _activeSession;
  SimaiGameplayResult? _lastResult;
  bool _disposed = false;

  SimaiGameplaySettings get settings => _settings;
  SimaiGameplayChartSummary get chartSummary => _summary ??=
      SimaiGameplaySession(chart: chart, settings: _settings).summary;
  SimaiGameplaySession? get activeSession => _activeSession;
  SimaiGameplayResult? get lastResult => _lastResult;

  void updateSettings(SimaiGameplaySettings value) {
    final normalized = value.normalized();
    if (_settings == normalized) return;
    _settings = normalized;
    notifyListeners();
  }

  SimaiGameplaySession startSession() {
    final range = preview?.loop;
    final double? practiceRate;
    if (range == null) {
      practiceRate = null;
    } else {
      final baseRate = preview!.loopBaseRate;
      practiceRate = preview!.progressive && baseRate < 1.0
          ? (baseRate + (practiceRounds ~/ 3) * 0.05).clamp(0.1, 1.0).toDouble()
          : baseRate;
    }
    final baseChart = range == null
        ? chart
        : _practiceChart(range.start, range.end);
    final effectiveChart = _applyGameplayMods(baseChart, _settings);
    final session = SimaiGameplaySession(
      chart: effectiveChart,
      settings: practiceRate == null
          ? _settings
          : _settings.copyWith(playbackRate: practiceRate),
    );
    if (range == null) _summary ??= session.summary;
    _activeSession = session;
    _lastResult = null;
    notifyListeners();
    return session;
  }

  /// 在不污染原始 [MaiChart] 的前提下应用 RANDOM / S-RANDOM / 全 EX / 全绝赞 Mod。
  MaiChart _applyGameplayMods(MaiChart source, SimaiGameplaySettings settings) {
    final needRandom = settings.randomMode != SimaiGameplayRandomMode.off;
    final needAllEx = settings.modAllEx;
    final needAllBreak = settings.modAllBreak;
    if (!needRandom && !needAllEx && !needAllBreak) {
      return source;
    }
    final rng = math.Random();
    final perm = List<int>.generate(8, (i) => i);
    if (settings.randomMode == SimaiGameplayRandomMode.random) {
      perm.shuffle(rng);
    }

    Location mapPerm(Location loc) {
      if (loc.group == NoteGroup.cSensor) return loc;
      return Location(perm[loc.index % 8], loc.group);
    }

    Location mapShift(Location loc, int shift) {
      if (loc.group == NoteGroup.cSensor) return loc;
      return Location((loc.index + shift) % 8, loc.group);
    }

    final cloned = MaiChart()
      ..timingChanges = source.timingChanges
      ..finishTiming = source.finishTiming;

    for (final col in source.noteCollections) {
      final nextCol = NoteCollection(col.time)..eachStyle = col.eachStyle;
      final availableTapLanes = List<int>.generate(8, (i) => i)..shuffle(rng);
      final usedTapLanes = <int>{};
      final slideShifts = <int, int>{};
      if (settings.randomMode == SimaiGameplayRandomMode.sRandom) {
        for (var i = 0; i < col.length; i++) {
          final note = col[i];
          if (note.slidePaths.isNotEmpty) {
            final shift = rng.nextInt(8);
            slideShifts[i] = shift;
            if (note.location.group == NoteGroup.tap) {
              usedTapLanes.add((note.location.index + shift) % 8);
            }
          }
        }
      }

      for (var i = 0; i < col.length; i++) {
        final note = col[i];
        Location nextLoc = note.location;
        int slideShift = 0;
        if (settings.randomMode == SimaiGameplayRandomMode.random) {
          nextLoc = mapPerm(note.location);
        } else if (settings.randomMode == SimaiGameplayRandomMode.sRandom) {
          if (note.slidePaths.isNotEmpty) {
            slideShift = slideShifts[i] ?? 0;
            nextLoc = mapShift(note.location, slideShift);
          } else if (note.location.group == NoteGroup.tap) {
            final lane = availableTapLanes.firstWhere(
              (l) => !usedTapLanes.contains(l),
              orElse: () => rng.nextInt(8),
            );
            usedTapLanes.add(lane);
            nextLoc = Location(lane, NoteGroup.tap);
          } else if (note.location.group != NoteGroup.cSensor) {
            nextLoc = mapShift(note.location, rng.nextInt(8));
          }
        }

        var nextStyles = note.styles;
        var nextType = note.type;
        if (needAllEx &&
            (nextType == NoteType.tap ||
                nextType == NoteType.hold ||
                nextType == NoteType.breakNote ||
                note.slidePaths.isNotEmpty) &&
            nextLoc.group == NoteGroup.tap) {
          nextStyles |= NoteStyles.ex;
        }
        if (needAllBreak) {
          if (nextLoc.group == NoteGroup.tap &&
              (nextType == NoteType.tap ||
                  nextType == NoteType.hold ||
                  nextType == NoteType.slide)) {
            if (nextType == NoteType.tap) {
              nextType = NoteType.breakNote;
            } else {
              nextStyles |= NoteStyles.breakHead;
            }
          }
          if (note.slidePaths.isNotEmpty) {
            nextStyles |= NoteStyles.breakHead;
          }
        }

        final nextNote = Note(nextCol)
          ..location = nextLoc
          ..styles = nextStyles
          ..appearance = note.appearance
          ..type = nextType
          ..length = note.length
          ..slideMorph = note.slideMorph;

        for (final sp in note.slidePaths) {
          final nextSegments = <SlideSegment>[];
          for (final seg in sp.segments) {
            final nextVertices = seg.vertices.map((v) {
              if (settings.randomMode == SimaiGameplayRandomMode.random) {
                return mapPerm(v);
              }
              if (settings.randomMode == SimaiGameplayRandomMode.sRandom) {
                return mapShift(v, slideShift);
              }
              return v;
            }).toList();
            nextSegments.add(
              SlideSegment(vertices: nextVertices)..slideType = seg.slideType,
            );
          }
          final nextStart = settings.randomMode == SimaiGameplayRandomMode.random
              ? mapPerm(sp.startLocation)
              : settings.randomMode == SimaiGameplayRandomMode.sRandom
              ? mapShift(sp.startLocation, slideShift)
              : sp.startLocation;
          nextNote.slidePaths.add(
            SlidePath(nextSegments)
              ..startLocation = nextStart
              ..delay = sp.delay
              ..duration = sp.duration
              ..type = needAllBreak ? NoteType.breakNote : sp.type,
          );
        }
        nextCol.addNote(nextNote);
      }
      cloned.noteCollections.add(nextCol);
    }
    return cloned;
  }

  void completeSession(SimaiGameplaySession session) {
    if (!identical(_activeSession, session)) return;
    _lastResult = session.buildResult();
    _activeSession = null;
    notifyListeners();
  }

  void abandonSession(SimaiGameplaySession session) {
    if (!identical(_activeSession, session)) return;
    _activeSession = null;
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _activeSession = null;
    super.dispose();
  }
}
