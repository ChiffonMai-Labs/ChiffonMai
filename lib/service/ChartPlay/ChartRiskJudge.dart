import 'dart:math';
import 'SlideRiskCore.dart';
import 'SlideRiskPads.dart';
part 'ChartHandPlanner.dart';

enum MuriKind {
  slideTooFast,
  slideHeadTap,
  tapOnSlide,
  multiTouch,
  overlap;

  String get wire => name[0].toUpperCase() + name.substring(1);
}

class MuriEvent {
  final MuriKind kind;
  final int tick;
  final String affected, source;
  final bool predicted;
  final int hands;
  final double delta;
  final int star;
  const MuriEvent(this.kind, this.tick, this.affected, this.source,
      {this.predicted = false, this.hands = 0, this.delta = 0, this.star = 0});
  List<Object> encode() =>
      [kind.wire, tick, affected, source, predicted, hands, delta, star];
  factory MuriEvent.decode(List v) => MuriEvent(
      MuriKind.values.firstWhere((k) => k.wire == v[0]), v[1], v[2], v[3],
      predicted: v[4], hands: v[5], delta: v[6], star: v[7]);
}

class ChartRiskReport {
  final List<SlideFinding> stars;
  final List<MuriEvent> events;
  final HandPlan plan;
  const ChartRiskReport(this.stars, this.events,
      [this.plan = const HandPlan([], [])]);
  List<Object> encode() => [
        stars.map((s) => s.encode()).toList(),
        events.map((e) => e.encode()).toList(),
        plan.encode()
      ];
  factory ChartRiskReport.decode(List v) => ChartRiskReport(
      [for (final s in v[0]) SlideFinding.decode(s)],
      [for (final e in v[1]) MuriEvent.decode(e)],
      HandPlan.decode(v[2]));
}

class PadNote {
  final int pad;
  final double time, release;
  final bool touch;
  final String label;
  final int group;
  PadNote(this.pad, this.time, this.release, this.touch, this.label,
      {this.group = -1});
  bool get hold => release > time;
}

class SlideAreas {
  final RiskSlide slide;
  final int lane, end;
  final double shoot, first;
  final List<(int, double)> entries;
  SlideAreas(
      this.slide, this.lane, this.end, this.shoot, this.first, this.entries);
}

/// 每条物理触迹使用一个触点。Wi-Fi 的两条触迹共享谱面音符编号。
class Stroke {
  final RiskMotion motion;
  final List<Point<double>> path;
  final double radius;
  final int start;
  final int length;
  final int? outer;
  // 只调整手数，保留整组接触半径供滑轨和按键回放使用。
  final bool singleHandClear;
  Stroke(this.motion, this.path, this.radius,
      {int? start, int? length, this.outer, this.singleHandClear = false})
      : start = start ?? motion.start,
        length = length ?? motion.samples[1].length;
  int get end => start + length - 1;
  int get hands =>
      radius > RiskPads.singleHandRadius && !singleHandClear ? 2 : 1;
  Point<double> pos(int t) => path[(t - start).clamp(0, path.length - 1)];
  Point<double> tangent(int t) {
    var v = pos(t + 1) - pos(t - 1);
    for (var i = 2; i <= 4 && v.magnitude < 1e-6; i++) {
      v = pos(t) - pos(t - i);
    }
    return v.magnitude < 1e-6 ? v : v * (1 / v.magnitude);
  }

  bool joins(Stroke other, int t) {
    if (motion is! RiskSlide ||
        other.motion is! RiskSlide ||
        (motion as RiskSlide).wifi != (other.motion as RiskSlide).wifi ||
        pos(t).distanceTo(other.pos(t)) >= 20) {
      return false;
    }
    final dir = tangent(t);
    return dir.magnitude > .01 && dir.distanceTo(other.tangent(t)) < .052354;
  }

  int mask(int t) {
    if (outer != null) return 0;
    final p = pos(t);
    return RiskPads.contact(p.x, p.y, radius);
  }
}

class ChartRiskJudge {
  final List<PadNote> notes = [];
  final List<SlideAreas> slides = [];
  final List<Stroke> strokes = [];
  final Map<int, Map<int, RiskSlide>> pulses = {};
  void prepare() {
    notes.sort((a, b) => a.time.compareTo(b.time));
    strokes.sort((a, b) => a.start.compareTo(b.start));
    final endings = List.generate(8, (_) => <double>[]);
    for (final a in slides) {
      if (!a.slide.wifi) endings[a.end].add(a.slide.stop);
    }
    // 同向一笔画可能从另一条轨迹中途接入或离开。交接处不追加松手与外键动作。
    final tracks = <RiskSlide, Stroke>{
      for (final a in strokes)
        if (a.motion is RiskSlide && !(a.motion as RiskSlide).wifi)
          a.motion as RiskSlide: a
    };
    final joined = <RiskSlide>{};
    for (final a in slides) {
      final current = tracks[a.slide];
      if (current == null) continue;
      final tail = a.slide.stop.ceil() - 1;
      for (final b in slides) {
        final other = tracks[b.slide];
        if (other == null || a == b) continue;
        bool inside(int t) => t > b.shoot + b.first && t < b.slide.target;
        if (inside(current.start) && current.joins(other, current.start)) {
          joined.add(a.slide);
        }
        if (inside(tail) && current.end > tail && current.joins(other, tail)) {
          strokes[strokes.indexOf(current)] = Stroke(a.slide,
              current.path.sublist(0, tail - current.start + 1), current.radius,
              length: tail - current.start + 1);
          break;
        }
      }
    }
    for (final a in slides) {
      if (joined.contains(a.slide)) continue;
      if (endings[a.lane].any((v) => (v - a.shoot).abs() < .9999)) continue;
      final t = (a.shoot + min(9.0, a.first)).floor() + 1;
      (pulses[t] ??= {})[a.lane] = a.slide;
    }
  }

  List<MuriEvent> predict() {
    final out = <MuriEvent>[];
    final pads = List.generate(33, (_) => <PadNote>[]);
    for (final n in notes) {
      final prev = pads[n.pad];
      prev.removeWhere((p) => p.release + 6 < n.time);
      for (final p in prev) {
        final (a, b) = p.hold && !n.hold ? (n, p) : (p, n);
        out.add(MuriEvent(MuriKind.overlap, a.time.round(), a.label, b.label,
            predicted: true));
      }
      prev.add(n);
    }
    final taps = notes.where((n) => !n.touch).toList();
    for (final a in slides) {
      final s = a.slide;
      for (final n in taps) {
        if (n.time < a.shoot + .9999) continue;
        if (n.time > s.stop + 36) break;
        void emit(MuriKind kind, double when) =>
            out.add(MuriEvent(kind, n.time.round(), n.label, s.name,
                predicted: true, delta: when - n.time, star: s.number));
        if (n.pad == a.lane && n.time <= a.shoot + 36) {
          emit(MuriKind.slideHeadTap, a.shoot);
        }
        if (s.wifi) {
          if ([0, 1, 7].contains((n.pad - a.end) % 8) &&
              n.time >= s.target - 9 &&
              n.time <= max(s.target + 36, s.stop + 9)) {
            emit(MuriKind.tapOnSlide, s.target);
          }
        } else {
          for (final (pad, time) in a.entries) {
            if (n.pad == pad && n.time >= time - 9 && n.time <= time + 36) {
              emit(MuriKind.tapOnSlide, time);
            }
          }
          if (n.pad == a.end &&
              n.time > s.target + 36 &&
              n.time <= s.stop + 9) {
            emit(MuriKind.tapOnSlide, s.target);
          }
        }
      }
    }
    return out;
  }

  /// 同一 tick 先合并轨迹，再派发新按下事件，每次按下仅由最早可判的音符消费。
  List<MuriEvent> replay(List<Stroke> actions, {int? from, int? until}) {
    final out = <MuriEvent>[];
    if (notes.isEmpty && actions.isEmpty) return out;
    final watch = <RiskSlide, SlideProgress>{};
    final queue = slides
        .map((a) => a.slide)
        .where((s) => from == null || s.activation >= from)
        .toList()
      ..sort((a, b) => a.activation.compareTo(b.activation));
    var slideIndex = 0;
    final pending = List.generate(33, (_) => <PadNote>[]);
    final active = <Stroke>[];
    final groups = <int, List<PadNote>>{};
    final done = <PadNote>{};
    final seen = <String>{};
    final ids = <RiskMotion, int>{};
    final first = from ??
        min(notes.isEmpty ? 0 : notes.first.time.floor() - 28,
            actions.isEmpty ? 0 : actions.first.start);
    final last = until ??
        109 +
            max(notes.fold(0, (int m, n) => max(m, n.release.ceil() + 28)),
                actions.fold(0, (int m, a) => max(m, a.end)));
    var next = 0, index = 0, prev = 0;
    if (last - first > riskHz * 3600) throw const FormatException();
    while (next < notes.length && notes[next].time < first - 27) {
      next++;
    }
    final shifted = <int, Map<int, RiskSlide>>{};
    final delays = {
      for (final a in actions)
        if (a.motion is RiskSlide && a.motion.start != a.start)
          a.motion: a.start - a.motion.start
    };
    for (final pair in pulses.entries) {
      for (final p in pair.value.entries) {
        (shifted[pair.key + (delays[p.value] ?? 0)] ??= {})[p.key] = p.value;
      }
    }
    for (var t = first; t <= last; t++) {
      while (next < notes.length && notes[next].time <= t + 27) {
        final n = notes[next++];
        pending[n.pad].add(n);
        if (n.group >= 0) (groups[n.group] ??= []).add(n);
      }
      active.removeWhere((a) => a.end < t);
      while (index < actions.length && actions[index].start <= t) {
        final a = actions[index++];
        if (a.end >= t) active.add(a);
      }
      final contacts = <Stroke>[];
      var mask = 0, hands = 0;
      for (final a in active) {
        if (contacts.any((b) => a.joins(b, t))) continue;
        contacts.add(a);
        hands += a.hands;
        mask |= a.mask(t);
      }
      if (hands > 2) {
        final set = contacts.map((a) => a.motion).toSet();
        final key =
            (set.map((a) => ids.putIfAbsent(a, () => ids.length)).toList()
                  ..sort())
                .join(',');
        if (seen.add(key)) {
          out.add(MuriEvent(
              MuriKind.multiTouch, t, set.map((a) => a.name).join(' + '), '',
              hands: hands));
        }
      }
      while (slideIndex < queue.length && queue[slideIndex].activation <= t) {
        final s = queue[slideIndex++];
        watch[s] = SlideProgress(s.stages, null);
      }
      watch.removeWhere((s, progress) {
        final finished = progress.feed(mask, prev & ~mask);
        if (!finished && t <= s.stop + 108) return false;
        if (!finished || t < s.cutoff || t > s.target + s.window) {
          out.add(
              MuriEvent(MuriKind.slideTooFast, t, s.name, '', star: s.number));
        }
        return true;
      });
      final down = mask & ~prev;
      prev = mask;
      for (var pad = 0; pad < 33; pad++) {
        final q = pending[pad];
        if (q.isEmpty) continue;
        final bit = 1 << pad;
        final extra = shifted[t]?[pad];
        final outer =
            contacts.where((c) => c.outer == pad && c.start == t).firstOrNull;
        final physical = down & bit != 0;
        if (physical || extra != null || outer != null) {
          final n = q.removeAt(0);
          done.add(n);
          if ((t - n.time).abs() > (n.touch ? 27 : 3) && n.group < 0) {
            final source = physical
                ? contacts.lastWhere((a) => a.mask(t) & bit != 0).motion
                : outer?.motion ?? extra!;
            final kind = t >= n.time
                ? MuriKind.overlap
                : !physical && outer == null
                    ? MuriKind.slideHeadTap
                    : MuriKind.tapOnSlide;
            out.add(MuriEvent(
                kind, n.hold ? n.release.floor() + 1 : t, n.label, source.name,
                delta: t - n.time,
                star: source is RiskSlide ? source.number : 0));
          }
        }
        while (q.isNotEmpty && t > q.first.time + 27) {
          final n = q.removeAt(0);
          done.add(n);
          if (n.group < 0 && (!n.hold || n.release.floor() + 1 >= t)) {
            out.add(MuriEvent(MuriKind.overlap,
                n.hold ? n.release.floor() + 1 : t, n.label, ''));
          }
        }
      }
      groups.removeWhere((_, group) {
        if (group.where(done.contains).length < RiskPads.clearCount(group.length)) {
          return false;
        }
        for (final n in group) {
          pending[n.pad].remove(n);
        }
        return true;
      });
    }
    return out;
  }

  ChartRiskReport check(List<SlideFinding> stars) {
    prepare();
    final events = [
      ...predict(),
      ...replay(strokes),
    ]..sort((a, b) => a.tick.compareTo(b.tick));
    return ChartRiskReport(stars, events,
        _HandPlanner(this).solve(events.where((e) => !e.predicted).toList()));
  }
}
