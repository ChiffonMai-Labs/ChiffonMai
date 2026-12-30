import 'dart:math';

/// 时间单位为 1/180 秒。核心只处理数值，不依赖 Flutter、音频或网络。
const riskHz = 180;
typedef RiskGroup = ({int mask, bool blocked});
typedef RiskStage = List<List<RiskGroup>>;

class RiskMotion {
  final int start;
  final String name;
  final bool outerButton;
  final List<List<int>> samples;
  RiskMotion(this.start, this.name, this.samples, {this.outerButton = false});
  int get end => start + samples.first.length - 1;
  int at(int tick, int radius) {
    final i = tick - start;
    return i < 0 || i >= samples[radius].length ? 0 : samples[radius][i];
  }
}

class RiskSlide extends RiskMotion {
  final List<RiskStage> stages;
  final double target, stop;
  final int activation;
  final bool wifi;
  final List<(int, int)> tails;
  double get window => min(108, 42 + (stop - target) / 4);
  int get cutoff => (target - (wifi ? window : max(window, 51))).ceil();
  final int number;
  RiskSlide(super.start, super.name, super.samples, this.stages, this.target,
      this.number, this.activation, this.stop, this.wifi, this.tails);
}

class SlideFinding {
  final int number, start, end, at, severity, earlyMs, failures, trials;
  final String path, cause;
  final bool tryButton;
  final int delayMs;
  // 默认完成时刻距最早允许时刻的 tick 数。负数表示提前，空值表示未完成。
  final int? baseline;
  final int windowMs;
  final List<(int, int)> tails;
  bool get early => baseline != null && baseline! < 0;
  bool get warning => early && severity == 1;
  bool get primary => early || tails.isNotEmpty;
  final List<String> route;
  const SlideFinding(
      this.number,
      this.start,
      this.end,
      this.at,
      this.severity,
      this.earlyMs,
      this.failures,
      this.trials,
      this.path,
      this.cause,
      this.tryButton,
      this.delayMs,
      this.baseline,
      this.windowMs,
      this.tails,
      this.route);
  List<Object?> encode() => [
        number,
        start,
        end,
        at,
        severity,
        earlyMs,
        failures,
        trials,
        path,
        cause,
        tryButton,
        delayMs,
        baseline,
        windowMs,
        [
          for (final t in tails) [t.$1, t.$2]
        ],
        route
      ];
  factory SlideFinding.decode(List v) => SlideFinding(
      v[0],
      v[1],
      v[2],
      v[3],
      v[4],
      v[5],
      v[6],
      v[7],
      v[8],
      v[9],
      v[10],
      v[11],
      v[12],
      v[13],
      [for (final t in v[14]) (t[0] as int, t[1] as int)],
      List<String>.from(v[15]));
}

/// 每个分支独立推进。按下再离开或跳至下一组都可消区，终点只需进入。
class _Cursor {
  int index = 0;
  int pressed = 0;
  final List<String>? trace;
  _Cursor(this.trace);
  static String label(int bit) {
    final i = bit.bitLength - 1;
    if (i == 16) return 'C';
    final id = i > 16 ? i - 1 : i;
    return '${"ABDE"[id ~/ 8]}${id % 8 + 1}';
  }

  bool step(List<RiskGroup> groups, int mask, int released) {
    while (index < groups.length) {
      final g = groups[index];
      if (pressed != 0 && pressed & mask == 0) {
        pressed = 0;
        index++;
        continue;
      }
      if (pressed == 0 && g.mask & mask != 0) {
        final bits = g.mask & mask;
        pressed = bits & -bits;
        trace?.add(label(pressed));
        if (index == groups.length - 1) return true;
      }
      // 不可跳过的区一旦按下就可前进。刚松开的区只参与跳区。
      if (index + 1 == groups.length || (pressed == 0 && g.blocked)) {
        return false;
      }
      final next = groups[index + 1].mask & (mask | released);
      if (next == 0) return false;
      if (pressed == 0) trace?.add('…');
      index++;
      pressed = next & -next;
      trace?.add(label(pressed));
      if (index == groups.length - 1) return true;
    }
    return true;
  }
}

class SlideProgress {
  final List<RiskStage> stages;
  int stage = 0;
  late List<_Cursor> _branches;
  final List<String>? trace;
  SlideProgress(this.stages, this.trace) {
    _reset();
  }
  void _reset() {
    _branches = [for (final _ in stages[stage]) _Cursor(trace)];
  }

  bool feed(int mask, int released) {
    while (stage < stages.length) {
      var done = true;
      for (var i = 0; i < _branches.length; i++) {
        final b = _branches[i], g = stages[stage][i];
        if (b.step(g, mask, released)) {
          b.index = g.length;
        } else {
          done = false;
        }
      }
      if (!done) return false;
      if (++stage == stages.length) return true;
      _reset();
    }
    return true;
  }
}

/// 主判定使用标准手径和实际时刻。其他八组只估算时机和手径变化的影响。
SlideFinding analyzeStar(RiskSlide s, List<RiskMotion> nearby) {
  final window = s.window, cutoff = s.cutoff;
  final first = s.activation;
  final candidates = nearby
      .where((a) => a != s && a.start <= s.stop + 111 && a.end >= first - 4)
      .toList();
  int? finish(int r, int shift, List<RiskMotion> others,
      {RiskMotion? omit, int delay = 0, List<String>? trace}) {
    final state = SlideProgress(s.stages, trace);
    int contacts(int t) {
      // 晚起滑时沿原轨迹匀速追赶，终点时刻保持不变。
      final sample = delay == 0 || t < s.start + delay
          ? t - delay
          : s.start +
              ((t - s.start - delay) *
                      (s.stop.ceil() - s.start) /
                      (s.stop.ceil() - s.start - delay))
                  .round();
      int mask = s.at(sample, r);
      for (final other in others) {
        if (!identical(omit, other)) mask |= other.at(t - shift, r);
      }
      return mask;
    }

    var prev = contacts(first - 1);
    for (int t = first; t <= s.stop + 108; t++) {
      final mask = contacts(t);
      if (state.feed(mask, prev & ~mask)) return t;
      prev = mask;
    }
    return null;
  }

  final route = <String>[];
  final normal = finish(1, 0, candidates, trace: s.wifi ? null : route);
  final early = normal != null && normal < cutoff;
  final warning = (window * 1000 / riskHz).round() >= (s.wifi ? 335 : 500);
  var trials = 0, failures = 0, earliest = s.target.ceil();
  var radius = 1, delta = 0;
  for (final r in [1, 0, 2]) {
    for (final shift in [0, -3, 3]) {
      final hit = r == 1 && shift == 0 ? normal : finish(r, shift, candidates);
      if (hit == null || hit > s.target + window) continue;
      trials++;
      if (hit >= cutoff) continue;
      failures++;
      if (hit < earliest) {
        earliest = hit;
        if (!early) {
          radius = r;
          delta = shift;
        }
      }
    }
  }
  String cause = '';
  var button = false;
  if (failures > 0) {
    // 反事实复算：只移除一个触点，确认能否避免提前完成。
    final choices = candidates.toList()
      ..sort((a, b) => b.start.compareTo(a.start));
    for (final a in choices) {
      final result = finish(radius, delta, candidates, omit: a);
      if (result == null || result < cutoff || result > s.target + window) {
        continue;
      }
      cause = a.name;
      button = a.outerButton &&
          trials == 9 &&
          [0, 1, 2].every((r) => [0, -3, 3].every((shift) {
                final t = finish(r, shift, candidates, omit: a);
                return t != null && t >= cutoff && t <= s.target + window;
              }));
      if (button) break;
    }
  }
  // 只检查当前星星，最多提速 20%。三档半径单独划和叠加触点都需通过。
  bool works(int delay) {
    bool ok(int? t) => t != null && t >= cutoff && t <= s.target + window;
    for (var r = 0; r < 3; r++) {
      if (!ok(finish(r, 0, const [], delay: delay))) return false;
      for (final shift in [0, -3, 3]) {
        if (!ok(finish(r, shift, candidates, delay: delay))) {
          return false;
        }
      }
    }
    return true;
  }

  var delayMs = 0;
  if (failures > 0 && trials == 9) {
    for (final delay in [3, 6, 9, 12, 15, 18, 24, 30]) {
      if (delay * 6 > s.stop.ceil() - s.start) break;
      if (works(delay)) {
        delayMs = (delay * 1000 / riskHz).round();
        break;
      }
    }
  }
  final severity = normal == null || normal > s.target + window
      ? -1
      : early
          ? (warning ? 1 : 3)
          : failures >= 6
              ? 2
              : failures > 0
                  ? 1
                  : 0;
  return SlideFinding(
      s.number,
      s.activation + 15,
      s.stop.round(),
      normal ?? s.target.round(),
      severity,
      failures == 0 ? 0 : ((s.target - earliest) * 1000 / riskHz).round(),
      failures,
      trials,
      s.name,
      cause,
      button,
      delayMs,
      normal == null ? null : normal - cutoff,
      (window * 1000 / riskHz).round(),
      s.tails,
      early ? route : const []);
}

List<SlideFinding> analyzeMotions(List<RiskMotion> input) {
  final actions = input.toList()..sort((a, b) => a.start.compareTo(b.start));
  final active = <RiskMotion>[];
  final output = <SlideFinding>[];
  var i = 0;
  for (final s in (actions.whereType<RiskSlide>().toList()
    ..sort((a, b) => a.activation.compareTo(b.activation)))) {
    while (i < actions.length && actions[i].start <= s.stop + 111) {
      active.add(actions[i++]);
    }
    active.removeWhere((a) => a.end < s.activation - 4);
    output.add(analyzeStar(s, active));
  }
  return output..sort((a, b) => a.at.compareTo(b.at));
}
