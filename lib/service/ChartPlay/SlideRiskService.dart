import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'ChartRiskJudge.dart';
import 'ChartRiskTiming.dart';
import 'SlideRiskPads.dart';
import 'SlideTailTimings.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:simai_flutter/simai_flutter.dart';
// 播放器内部的分片几何预计算，与实际播放使用同一份路径和跳区保护。
// ignore: implementation_imports
import 'package:simai_flutter/src/ui/rendering/precalc_worker.dart';
// ignore: implementation_imports
import 'package:simai_flutter/src/ui/rendering/precalc_data.dart';
import '../../utils/JsonIsolate.dart';
import 'SlideRiskCore.dart';

class SlideRiskService {
  static Future<File?> _file(String text) async {
    try {
      final dir = await getTemporaryDirectory();
      final digest = sha256.convert(utf8.encode(text.trim())).toString();
      return File('${dir.path}/slide_risk_v13_$digest.json');
    } catch (_) {
      return null;
    }
  }

  static Future<ChartRiskReport?> cached(String text) async {
    final file = await _file(text);
    if (file == null) return null;
    try {
      if (!await file.exists()) return null;
      final entries = await decodeJsonInBackground(await file.readAsString());
      return ChartRiskReport.decode(entries as List);
    } catch (_) {
      return null;
    }
  }

  static Future<List<SlideFinding>> analyze(
          String text, bool Function() cancelled,
          {MaiChart? parsed}) async =>
      (await report(text, cancelled, parsed: parsed)).stars;

  static Future<ChartRiskReport> report(String text, bool Function() cancelled,
      {MaiChart? parsed}) async {
    final previous = await cached(text);
    if (previous != null) return previous;
    if (cancelled()) return const ChartRiskReport([], []);
    final chart = parsed ?? await compute<String, MaiChart>(_parse, text);
    if (chart.noteCollections.isEmpty) throw const FormatException();
    final geometry = <String, PrecalcSlideData>{};
    await progressivePrecalcOnMain(chart, SimaiMirrorMode.none,
        (chunk) => geometry.addAll(chunk.slides), cancelled);
    if (cancelled()) return const ChartRiskReport([], []);
    final result = await compute(_simulate, (chart, geometry));
    final cache = await _file(text);
    if (!cancelled() && cache != null) {
      try {
        final raw = await encodeJsonInBackground(result.encode());
        await cache.writeAsString(raw, flush: true);
      } catch (_) {/* 缓存失败不影响本次查看。 */}
    }
    return result;
  }

  static MaiChart _parse(String text) => SimaiConvert.deserialize(text);

  static ChartRiskReport _simulate(
      (MaiChart, Map<String, PrecalcSlideData>) input) {
    final (chart, geometry) = input;
    final motions = <RiskMotion>[];
    final judge = ChartRiskJudge();
    final shots = List.generate(8, (_) => <double>[]);
    final taps = List.generate(8, (_) => <double>[]);
    double tick(double t) => (t * riskHz * 1e7).round() / 1e7;
    for (final col in chart.noteCollections) {
      for (final n in col) {
        if (n.styles & NoteStyles.mine != 0) continue;
        if (n.location.group == NoteGroup.tap &&
            n.type != NoteType.forceInvalidate) {
          taps[n.location.index].add(tick(col.time));
        }
        for (final p in n.slidePaths) {
          shots[n.location.index].add(tick(col.time + p.delay));
        }
      }
    }
    bool paired(int lane, double t) =>
        shots[lane].any((v) => (v - t).abs() < 0.9999);
    var number = 0, budget = 0;
    final touches = <(double, List<int>)>[];
    final tapCounts = <int, int>{};
    final entries = List.generate(33, (_) => <double>[]);
    const scales = [0.7, 1.0, 1.35];
    void press(int head, int length, List<int> ids, String name, bool tap) {
      if (length <= 0) return;
      budget += length;
      if (budget > 2000000) throw const FormatException();
      final (p, r) = RiskPads.circle(ids);
      motions.add(RiskMotion(
          head,
          name,
          [
            for (final f in scales)
              List.filled(length,
                  RiskPads.contact(p.x, p.y, (ids.length == 1 ? 60 : r) * f))
          ],
          outerButton: tap));
      // 多触区动作只来自相邻短 TOUCH，长按和独立触点始终各自占手。
      final singleHandClear = r > RiskPads.singleHandRadius &&
          tapCounts[head] == 1 &&
          RiskPads.canClearWithOneHand(ids);
      judge.strokes.add(Stroke(motions.last, [p], ids.length == 1 ? 60 : r,
          singleHandClear: singleHandClear));
    }

    for (final (ci, col) in chart.noteCollections.indexed) {
      final head = tick(col.time).ceil();
      final group = <int>[];
      for (var ni = 0; ni < col.length; ni++) {
        final n = col[ni];
        if (n.styles & NoteStyles.mine != 0) continue;
        final lane = n.location.index;
        if (n.type != NoteType.forceInvalidate) {
          final tap = n.location.group == NoteGroup.tap;
          final hold = (n.length ?? 0) > 0;
          if (tap && !hold && n.slidePaths.isEmpty) {
            tapCounts[head] = (tapCounts[head] ?? 0) + 1;
          }
          final release = tick(col.time + (n.length ?? 0));
          if (tap || hold) {
            judge.notes.add(PadNote(
                tap ? lane : SimaiGameplayInputMapper.sensorIndex(n.location),
                tick(col.time),
                release,
                !tap,
                '${tap ? (hold ? "HOLD" : "TAP") : "TOUCH HOLD"} ${n.location}'));
          }
          if (!tap && !hold) {
            group.add(SimaiGameplayInputMapper.sensorIndex(n.location));
          } else {
            final length =
                release.ceil() - head + (tap && paired(lane, release) ? 0 : 3);
            press(
                head,
                length,
                [tap ? lane : SimaiGameplayInputMapper.sensorIndex(n.location)],
                '${tap ? (hold ? "HOLD" : "TAP") : "TOUCH HOLD"} ${n.location}',
                tap);
          }
        }
        for (final (si, path) in n.slidePaths.indexed) {
          final data = geometry['${ci}_${ni}_$si']!;
          final shoot = tick(col.time + path.delay),
              stop = tick(col.time + path.delay + path.duration);
          final start = shoot.ceil(), duration = stop - shoot;
          if (duration <= 0 ||
              duration > 120 * riskHz ||
              path.delay < 0 ||
              path.delay > 120) {
            throw const FormatException();
          }
          final segment = path.segments.last;
          final end = segment.vertices.last.index;
          final wifi = segment.slideType == SlideType.fan;
          final count =
              stop.ceil() - start + (wifi || paired(end, stop) ? 0 : 3);
          budget += count;
          if (count <= 0 || budget > 2000000) throw const FormatException();
          final tracks = [
            if (data.starX != null) (data.starX!, data.starY!),
          ];
          final from = RiskPads.polar(lane.toDouble(), 480);
          final zigzag = path.segments.length == 1 &&
              (segment.slideType == SlideType.zigZagS ||
                  segment.slideType == SlideType.zigZagZ);
          final turn = RiskPads.polar(
              lane + (segment.slideType == SlideType.zigZagS ? -2.0 : 2.0),
              480 * 0.41421356237);
          final trajectories =
              List.generate(wifi ? 2 : 1, (_) => <Point<double>>[]);
          final samples = [
            for (final f in scales)
              List<int>.generate(count, (i) {
                final t = ((start + i - shoot) / duration).clamp(0.0, 1.0);
                var mask = 0;
                if (wifi) {
                  // 两只手划向扇形两侧的 D 区，判定仍需三个分支都完成。
                  for (final side in [-0.5, 0.5]) {
                    final p =
                        from * (1 - t) + RiskPads.polar(end + side, 480) * t;
                    if (f == 1) trajectories[side < 0 ? 0 : 1].add(p);
                    mask |= RiskPads.contact(p.x, p.y, 100 * f);
                  }
                } else if (zigzag) {
                  // S/Z 转折点由外圈弦线与过圆心的垂线相交得到，避免视觉轨迹圆角改变过区时刻。
                  final half = t <= 0.5 ? t : 1 - t;
                  final leg = from.distanceTo(turn);
                  final distance = half * 2 * (leg + turn.magnitude);
                  final point = distance <= leg
                      ? from + (turn - from) * (distance / leg)
                      : turn * (1 - (distance - leg) / turn.magnitude);
                  final direction = t <= 0.5 ? 1.0 : -1.0;
                  if (f == 1) trajectories.first.add(point * direction);
                  mask |= RiskPads.contact(
                      point.x * direction, point.y * direction, 60 * f);
                } else {
                  for (final (x, y) in tracks) {
                    final k = t * (x.length - 1), a = k.floor(), b = k.ceil();
                    final px = (x[a] + (x[b] - x[a]) * (k - a)) * 1.6,
                        py = (y[a] + (y[b] - y[a]) * (k - a)) * 1.6;
                    if (f == 1) trajectories.first.add(Point(px, py));
                    mask |= RiskPads.contact(px, py, 60 * f);
                  }
                }
                return mask;
              })
          ];
          final stages = <RiskStage>[];
          for (final stage in data.gameplay.stages) {
            final branches = <List<RiskGroup>>[];
            for (final branch in stage.branches) {
              final groups = <RiskGroup>[];
              for (final (i, g) in branch.groups.indexed) {
                var mask = g.sensors.fold<int>(
                    0,
                    (m, l) =>
                        m | (1 << SimaiGameplayInputMapper.sensorIndex(l)));
                if (wifi &&
                    mask & (1 << (end + 8)) != 0 &&
                    i == branch.groups.length - 1) {
                  mask &= 0xffff;
                }
                final v = segment.slideType == SlideType.edgeFold &&
                    path.segments.length == 1;
                final blocked = !wifi &&
                    (v
                        ? i == 1 || (i == 3 && (end - lane) % 8 == 4)
                        : branch.groups.length <= 3 &&
                            i == branch.groups.length - 2);
                groups.add((mask: mask, blocked: blocked));
              }
              if (groups.isEmpty) throw const FormatException();
              branches.add(groups);
            }
            if (branches.isEmpty) throw const FormatException();
            stages.add(branches);
          }
          if (stages.isEmpty) throw const FormatException();
          final d = (end - lane) % 8;
          final pivot = (segment.vertices.first.index - lane) % 8;
          final (key, ratio) = _timing(segment.slideType, d, pivot);
          final single = path.segments.length == 1;
          final parts = <AreaTiming>[];
          var origin = lane, tailRatio = ratio;
          for (final part in path.segments) {
            final delta = (part.vertices.last.index - origin) % 8,
                mid = (part.vertices.first.index - origin) % 8;
            final timing = _timing(part.slideType, delta, mid);
            parts.add(AreaTiming.segment(timing.$1, origin, delta, mid));
            origin = part.vertices.last.index;
            tailRatio = timing.$2;
          }
          final unit = duration /
              parts.fold<double>(0, (sum, part) => sum + part.length);
          final target = stop - (1 - tailRatio) * parts.last.length * unit;
          final passes = <(int, double)>[];
          var cursor = shoot;
          for (final (j, part) in parts.indexed) {
            final seg = path.segments[j];
            final base =
                j == 0 ? lane : path.segments[j - 1].vertices.last.index;
            final rel = (seg.vertices.last.index - base) % 8,
                bend = (seg.vertices.first.index - base) % 8;
            final symbol = _timing(seg.slideType, rel, bend).$1;
            for (final (p, f) in innerPasses(symbol, base, rel, bend)) {
              entries[p].add(cursor + part.length * unit * f);
            }
            final len = part.length * unit;
            for (final (pad, f) in part.entries) {
              passes.add((pad, cursor + len * f));
              entries[pad].add(cursor + len * f);
            }
            cursor += len;
          }
          final tails = <(int, int)>[];
          if (single) {
            for (final (offset, fraction)
                in tailEntries[key] ?? const <(int, double)>[]) {
              final sensor = (lane + offset) % 8,
                  enter = shoot + duration * fraction;
              for (final tap in taps[sensor]) {
                final gap = tap - enter;
                if (gap > 0 && gap < 27) {
                  tails.add((sensor + 1, (gap * 1000 / riskHz).floor()));
                }
              }
            }
          }
          motions.add(RiskSlide(
              start,
              '${n.location} → ${segment.vertices.last}',
              samples,
              stages,
              target,
              ++number,
              head - 15,
              stop,
              wifi,
              tails));
          final slide = motions.last as RiskSlide;
          judge.slides.add(SlideAreas(slide, lane, end, shoot,
              parts.first.first * parts.first.length * unit, passes));
          for (final track in trajectories) {
            if (track.isEmpty) throw const FormatException();
            judge.strokes.add(Stroke(slide, track, wifi ? 100 : 60));
          }
        }
      }
      while (group.isNotEmpty) {
        final ids = [group.removeAt(0)];
        for (var i = 0; i < ids.length; i++) {
          final near =
              group.where((v) => RiskPads.adjacent(ids[i], v)).toList();
          group.removeWhere((v) => RiskPads.adjacent(ids[i], v));
          ids.addAll(near);
        }
        for (final id in ids) {
          judge.notes.add(PadNote(id, tick(col.time), tick(col.time), true,
              'TOUCH ${SimaiGameplayInputMapper.sensorForIndex(id)}',
              group: ids.length > 1 ? touches.length : -1));
        }
        touches.add((tick(col.time), ids));
      }
    }
    for (final (head, ids) in touches) {
      if (ids.every((id) =>
          entries[id].any((t) => (head - t).abs() < 24) ||
          (id < 8 &&
              shots[id].any((t) => head - t > -.9999 && head - t < 24)))) {
        continue;
      }
      press(
          head.ceil(),
          3,
          ids,
          'TOUCH ${ids.map(SimaiGameplayInputMapper.sensorForIndex).join("/")}',
          false);
    }
    return judge.check(analyzeMotions(motions));
  }

  // 以单段匀速划的参考判定时刻校准。相反方向通过键位镜像换算。
  static (String, double) _timing(SlideType type, int d, int pivot) {
    const p = [
      0.907851,
      0.8979164,
      0.8753204,
      0.8564138,
      0.8307483,
      0.924818,
      0.9183338,
      0.9160235
    ];
    const pp = [
      0.9265547,
      0.9127873,
      0.8490862,
      0.9302408,
      0.9302408,
      0.9289335,
      0.9189446,
      0.9397278
    ];
    const across = 0.837129614;
    return switch (type) {
      SlideType.straightLine => (
          '-$d',
          switch (d) { 2 || 6 => 0.8080471, 3 || 5 => 0.8207122, _ => across }
        ),
      SlideType.fold => ('v$d', across),
      SlideType.fan => ('w$d', across),
      SlideType.zigZagS => ('s$d', 0.894535),
      SlideType.zigZagZ => ('z$d', 0.894535),
      SlideType.ringCw => ('>$d', 1 - 0.465255 / (d == 0 ? 8 : d)),
      SlideType.ringCcw => ('<$d', 1 - 0.465255 / (8 - d)),
      SlideType.curveCcw => ('p$d', p[d]),
      SlideType.curveCw => ('q$d', p[-d % 8]),
      SlideType.edgeCurveCcw => ('pp$d', pp[d]),
      SlideType.edgeCurveCw => ('qq$d', pp[-d % 8]),
      SlideType.edgeFold => (
          'V$pivot$d',
          switch (d) {
            1 || 7 => 0.905182,
            2 || 6 => 0.904542,
            3 || 5 => 0.898243,
            _ => 0.904024
          }
        ),
    };
  }
}
