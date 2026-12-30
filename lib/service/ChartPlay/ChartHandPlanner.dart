part of 'ChartRiskJudge.dart';

enum MoveKind { normal, button, delay, bend, shift }

class HandStep {
  final int start, end, hand, ms;
  final String name, via;
  final MoveKind move;
  final List<(int, int)> points;
  const HandStep(this.start, this.end, this.hand, this.name, this.move, this.ms,
      this.via, this.points);
  List<Object> encode() => [
        start,
        end,
        hand,
        name,
        move.index,
        ms,
        via,
        [
          for (final p in points) [p.$1, p.$2]
        ]
      ];
  factory HandStep.decode(List v) => HandStep(
      v[0],
      v[1],
      v[2],
      v[3],
      MoveKind.values[v[4]],
      v[5],
      v[6],
      [for (final p in v[7]) (p[0] as int, p[1] as int)]);
}

class HandPlan {
  final List<HandStep> steps;
  final List<MuriEvent> remaining;
  const HandPlan(this.steps, this.remaining);
  List<Object> encode() => [
        steps.map((s) => s.encode()).toList(),
        remaining.map((e) => e.encode()).toList()
      ];
  factory HandPlan.decode(List v) => HandPlan(
      [for (final s in v[0]) HandStep.decode(s)],
      [for (final e in v[1]) MuriEvent.decode(e)]);
}

typedef _Move = ({Stroke stroke, MoveKind kind, int shift, String via});

class _Choice {
  final _Choice? parent;
  final Stroke? left, right;
  final int hand;
  final double score;
  const _Choice(this.parent, this.left, this.right, this.hand, this.score);
}

class _HandPlanner {
  final ChartRiskJudge judge;
  _HandPlanner(this.judge);

  // 允许同向重叠轨迹共用一只手，但整个重叠区间都必须满足合并条件。
  bool _free(Stroke? last, Stroke next) {
    if (last == null || last.end < next.start) return true;
    for (var t = next.start; t <= min(last.end, next.end); t++) {
      if (!next.joins(last, t)) return false;
    }
    return true;
  }

  double _cost(Stroke? last, Stroke next, int side) {
    final start = next.path.first;
    final prev = last?.path.last ?? Point<double>(side * 280, 200);
    final gap = last == null ? 90 : (next.start - last.end).clamp(1, 90);
    final distance = prev.distanceTo(start);
    return distance * distance / (gap + 4) + max(0.0, -side * start.x) * 1.8;
  }

  // 跨音符保留左右手占用、移动距离与交叉代价，按相同终态去重。
  List<int> _assign(List<Stroke> actions) {
    var paths = [const _Choice(null, null, null, 0, 0)];
    for (final a in actions) {
      final best = <(Stroke?, Stroke?), _Choice>{};
      for (final prev in paths) {
        final l = prev.left, r = prev.right;
        final left = _free(l, a), right = _free(r, a);
        void offer(int hand, double cost) {
          final x = hand & 1 == 0 || (l != null && l.end > a.end) ? l : a,
              y = hand & 2 == 0 || (r != null && r.end > a.end) ? r : a;
          final score = prev.score + cost;
          final key = (x, y);
          if ((best[key]?.score ?? double.infinity) > score) {
            best[key] = _Choice(prev, x, y, hand, score);
          }
        }

        if (a.hands == 2) {
          if (left && right) {
            offer(3, _cost(l, a, -1) + _cost(r, a, 1));
          } else {
            offer(0, 1e8);
          }
        } else {
          if (left) offer(1, _cost(l, a, -1));
          if (right) offer(2, _cost(r, a, 1));
          if (!left && !right) offer(0, 1e8);
        }
      }
      paths = (best.values.toList()..sort((a, b) => a.score.compareTo(b.score)))
          .take(12)
          .toList();
    }
    final result = <int>[];
    for (_Choice? path = paths.first;
        path != null && path.parent != null;
        path = path.parent) {
      result.add(path.hand);
    }
    return result.reversed.toList();
  }

  String _nearest(Point<double> p) {
    var id = 0;
    for (var i = 1; i < 33; i++) {
      if (p.distanceTo(RiskPads.centers[i]) <
          p.distanceTo(RiskPads.centers[id])) {
        id = i;
      }
    }
    if (id == 16) return 'C';
    final n = id > 16 ? id - 1 : id;
    return '${"ABDE"[n ~/ 8]}${n % 8 + 1}';
  }

  Iterable<_Move> _options(Stroke a, MuriEvent event) sync* {
    final m = a.motion;
    if (m is! RiskSlide) {
      if (m.outerButton && event.kind == MuriKind.slideTooFast) {
        final lane = RiskPads.centers.indexOf(a.path.first);
        if (lane >= 0 && lane < 8) {
          yield (
            stroke: Stroke(m, [RiskPads.polar(lane.toDouble(), 500)], a.radius,
                outer: lane),
            kind: MoveKind.button,
            shift: 0,
            via: ''
          );
        }
      }
      if (a.length == 3) {
        for (final offset
            in (m.outerButton ? [-2, 2] : [-3, 3, -6, 6, -12, 12])) {
          yield (
            stroke: Stroke(m, a.path, a.radius,
                start: a.start + offset, singleHandClear: a.singleHandClear),
            kind: MoveKind.shift,
            shift: offset,
            via: ''
          );
        }
      }
      return;
    }
    if (m.wifi || a.length < 6) return;
    final travel = (m.stop.ceil() - a.start).clamp(2, a.length);
    for (final delay in [3, 6, 9, 12, 18, 24, 30]) {
      if (delay * 6 > travel) break;
      final path = [
        for (int i = 0; i < a.length - delay; i++)
          a.pos(a.start + (i * travel / (travel - delay)).round())
      ];
      yield (
        stroke: Stroke(m, path, a.radius,
            start: a.start + delay, length: path.length),
        kind: MoveKind.delay,
        shift: delay,
        via: ''
      );
    }
    // 沿滑轨法线平滑绕开相邻区，保持固定起终点与时长。
    for (final offset in [55, -55, 100, -100, 145, -145]) {
      final path = <Point<double>>[];
      var length = 0.0, original = 0.0;
      for (var i = 0; i < a.length; i++) {
        final v = a.tangent(i + a.start);
        final w = sin(pi * min(1.0, i / (travel - 1)));
        final p = a.path[i] + Point(-v.y, v.x) * (w * w * offset);
        if (p.magnitude > 520) break;
        if (i > 0) {
          length += p.distanceTo(path.last);
          original += a.path[i].distanceTo(a.path[i - 1]);
        }
        path.add(p);
      }
      if (path.length != a.length || length > original * 1.25) continue;
      final route = <String>[];
      for (final p in path) {
        final label = _nearest(p);
        if (route.isEmpty || route.last != label) route.add(label);
      }
      yield (
        stroke: Stroke(m, path, a.radius),
        kind: MoveKind.bend,
        shift: 0,
        via: route.join(' → ')
      );
    }
  }

  // 新事件必须是旧事件的子集，保持同名同刻事件的数量。
  bool _improves(List<MuriEvent> before, List<MuriEvent> after) {
    if (after.length >= before.length) return false;
    final left = before.toList();
    for (final e in after) {
      final i = left.indexWhere((v) =>
          v.kind == e.kind &&
          v.tick == e.tick &&
          v.affected == e.affected &&
          v.star == e.star &&
          v.hands == e.hands);
      if (i < 0) return false;
      left.removeAt(i);
    }
    return true;
  }

  HandPlan solve(List<MuriEvent> initial) {
    var actions = judge.strokes.toList();
    var remaining = initial;
    final changes = <Stroke, _Move>{};
    var budget = 240;
    for (final event in initial) {
      if (!remaining.any((e) =>
          e.kind == event.kind &&
          e.tick == event.tick &&
          e.affected == event.affected)) {
        continue;
      }
      final tick = event.tick;
      final candidates = actions
          .where((a) =>
              !changes.containsKey(a) &&
              (a.start <= tick + 4 && a.end >= tick - 28 ||
                  a.motion is RiskSlide &&
                      (a.motion as RiskSlide).number == event.star))
          .toList();
      candidates.sort(
          (a, b) => (a.start - tick).abs().compareTo((b.start - tick).abs()));
      search:
      for (final a in candidates) {
        for (final move in _options(a, event)) {
          if (--budget < 0) break search;
          final trial = actions.toList()..[actions.indexOf(a)] = move.stroke;
          trial.sort((x, y) => x.start.compareTo(y.start));
          // 先快速排除局部无效方案。只有完整重放更优才更新手序。
          final start = min(tick - 360, a.start - 360);
          final end = max(tick + 360, a.end + 360);
          final local = judge.replay(trial, from: start, until: end);
          if (local.any((e) =>
              e.kind == event.kind &&
              e.tick == event.tick &&
              e.affected == event.affected)) {
            continue;
          }
          final checked = judge.replay(trial);
          if (!_improves(remaining, checked)) continue;
          final assignment = _assign(trial);
          if (assignment[trial.indexOf(move.stroke)] == 0 ||
              assignment.where((h) => h == 0).length >
                  _assign(actions).where((h) => h == 0).length) {
            continue;
          }
          changes[move.stroke] = move;
          actions = trial;
          remaining = checked;
          break search;
        }
      }
      if (budget <= 0) break;
    }
    final hands = _assign(actions);
    final steps = <HandStep>[];
    for (final (i, a) in actions.indexed) {
      final m = changes[a], motion = a.motion;
      final name = motion is RiskSlide
          ? '★${motion.number} ${motion.name}'
          : motion.name;
      final points = <(int, int)>[];
      if (m?.kind == MoveKind.bend) {
        for (int j = 0; j <= 24; j++) {
          final p = a.path[(j * (a.path.length - 1) / 24).round()];
          points.add((p.x.round(), p.y.round()));
        }
      }
      steps.add(HandStep(
          a.start,
          a.end,
          hands[i],
          name,
          m?.kind ?? MoveKind.normal,
          ((m?.shift ?? 0) * 1000 / riskHz).round(),
          m?.via ?? '',
          points));
    }
    return HandPlan(steps, remaining);
  }
}
