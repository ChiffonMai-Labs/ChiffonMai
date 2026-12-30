import 'dart:math';

/// 参考模型的入区时刻与 CP 中心不同。按相对键位和旋转方向计算各段。
class AreaTiming {
  final double length, first;
  final List<(int, double)> entries;
  AreaTiming(this.length, this.first, this.entries);
  factory AreaTiming.segment(String key, int lane, int d, int pivot) {
    int pad(int offset) => (lane + offset) % 8;
    final end = pad(d);
    if (key.startsWith('w')) return AreaTiming(960, .191789, []);
    if (key.startsWith('>') || key.startsWith('<')) {
      final sign = key.startsWith('>') ? 1 : -1;
      final n = d == 0 ? 8 : (d * sign) % 8;
      final first = .300655 / n;
      return AreaTiming(n * 120 * pi, first,
          [for (int i = 1; i <= n; i++) (pad(sign * i), i / n - first)]);
    }
    if (key.startsWith('p') || key.startsWith('q')) {
      final sign = key.startsWith('p') ? 1 : -1;
      final i = (sign * d) % 8;
      if (key[1] == key[0]) {
        const lengths = [
          1699.7058,
          1362.8601,
          1056.0571,
          2358.3442,
          2353.7951,
          2313.2346,
          2193.7536,
          1985.6381
        ];
        const first = [.1165, .1454, .1855, .0823, .0825, .0844, .0896, .0977];
        const times = [
          [.5255, .7315, .933315],
          [.6583, .916833],
          [.849092],
          [.3793, .5284, .933673],
          [.3815, .5292, .933545],
          [.3849, .5375, .933545],
          [.4063, .5672, .927354],
          [.4485, .6255, .7945, .942918]
        ];
        return AreaTiming(lengths[i], first[i], [
          for (final (j, t) in times[i].indexed)
            (j == times[i].length - 1 ? end : pad(sign * (2 - j)), t)
        ]);
      }
      const lengths = [
        1608.2652,
        1463.7455,
        1319.7286,
        1175.4604,
        1031.1922,
        2041.5727,
        1896.8016,
        1752.5334
      ];
      final first = const [
        .099093,
        .108876,
        .120758,
        .135579,
        .154547,
        .078061,
        .084019,
        .090935
      ][i];
      return AreaTiming(lengths[i], first, [(end, 1 - first)]);
    }
    if (key.startsWith('V')) {
      final sign = pivot == 2 ? 1 : -1;
      final a = AreaTiming.segment('-', lane, pivot, 0);
      final b = AreaTiming.segment('-', pad(pivot), (d - pivot) % 8, 0);
      final split = a.length / (a.length + b.length);
      return AreaTiming(a.length + b.length, a.first * split, [
        (pad(sign), .378 * split),
        (pad(pivot), .808211 * split),
        for (final (p, t) in b.entries) (p, split + (1 - split) * t)
      ]);
    }
    if (key.startsWith('-')) {
      if (d == 2 || d == 6) {
        return AreaTiming(
            678.8223, .191789, [(pad(d == 2 ? 1 : -1), .378), (end, .808211)]);
      }
      if (d == 3 || d == 5) {
        return AreaTiming(886.924, .179274, [(end, .820726)]);
      }
    }
    if (key.startsWith('s') || key.startsWith('z')) {
      return AreaTiming(1436.7411, .110923, [(end, .889077)]);
    }
    return AreaTiming(960, .2, [(end, .837061)]);
  }
}

// TOUCH 沿轨自动消除只按预期过区表判断，不能用手掌顺带碰到的相邻区域。
Iterable<(int, double)> innerPasses(
    String key, int lane, int d, int pivot) sync* {
  int b(int i) => 8 + (lane + i) % 8;
  int e(int i) => 25 + (lane + i) % 8;
  int rim(int i) => 17 + (lane + i) % 8;
  if (key.startsWith('w')) {
    yield (16, .4);
    yield (b(0), .191789);
    yield (b(4), .666);
    yield ((lane + 4) % 8, .823636);
    for (final s in [-1, 1]) {
      yield (e(s < 0 ? 0 : 1), .191789);
      yield (b(s), .31);
      yield (b(2 * s), .5);
      yield (b(3 * s), .618);
      yield (e(s < 0 ? 4 : 5), .75);
      yield ((lane + 3 * s) % 8, .823636);
      yield (rim(s < 0 ? 5 : 4), .823636);
    }
  } else if (key.startsWith('V')) {
    final second = (d - pivot) % 8;
    final weight = 678.8223 / AreaTiming.segment(key, lane, d, pivot).length;
    for (final (p, t) in innerPasses('-', lane, pivot, 0)) {
      yield (p, t * weight);
    }
    for (final (p, t) in innerPasses('-', lane + pivot, second, 0)) {
      yield (p, weight + t * (1 - weight));
    }
  } else if (key.startsWith('>') || key.startsWith('<')) {
    final sign = key.startsWith('>') ? 1 : -1, n = d == 0 ? 8 : sign * d % 8;
    for (var i = 0; i < n; i++) {
      yield (rim(sign * i + (sign > 0 ? 1 : 0)), (i + .300655) / n);
    }
  } else if (key.startsWith('p') || key.startsWith('q')) {
    final sign = key.startsWith('p') ? 1 : -1;
    final i = sign * d % 8;
    int side(int x) => x * sign + (sign < 0 ? 1 : 0);
    if (key[1] == key[0]) {
      const pass = [
        [.1165, .2215, .3732, .4542, .6535, .8535, .8535],
        [.1454, .2765, .4666, .5666, .8146],
        [.1855, .3566, .5964, .7312],
        [.0823, .1588, .2694, .3274, .4716, .6207, .6726, .7506, .8613],
        [.0825, .1605, .2705, .3278, .4725, .6238, .6739, .7518, .8572],
        [
          .0844,
          .1624,
          .2743,
          .3333,
          .4808,
          .6352,
          .6863,
          .7622,
          .7622,
          .8184,
          .8628,
          .8773
        ],
        [.0896, .1732, .2882, .3516, .5066, .6695, .7227, .7967, .8705],
        [.0977, .1888, .3195, .3883, .5605, .7354, .7354, .7945, .8712, .8712],
      ];
      final pads = [
        b(0),
        16,
        b(3 * sign),
        e(side(3)),
        rim(side(2)),
        if (i == 0 || i == 7) rim(side(1)),
        e(side(1)),
        b(0),
        if (i == 3 || i == 4) ...[16, b(i * sign)],
        if (i == 5) ...[b(-sign), 16, b(-2 * sign), b(-3 * sign), e(side(-2))],
        if (i == 6) ...[b(-sign), e(side(-1))],
        if (i == 7) ...[rim(side(0)), e(side(0))]
      ];
      for (final (j, t) in pass[i].indexed) {
        yield (pads[j], t);
      }
    } else {
      final a = AreaTiming.segment(key, lane, d, pivot);
      yield (e(side(0)), a.first);
      final count = i <= 4 ? 7 - i : 15 - i;
      final lead = 282.0 / a.length;
      yield (b(-sign), lead);
      final second = 443.46 / a.length;
      for (var j = 2; j <= count; j++) {
        yield (b(-j * sign), second + (1 - 2 * second) * (j - 2) / (count - 2));
      }
      yield (e(side(i + 1)), 1 - lead);
    }
  } else if (key.startsWith('s') || key.startsWith('z')) {
    final s = key.startsWith('s') ? -1 : 1;
    yield (e(s == 1 ? 1 : 0), .110923);
    yield (b(s), .196307);
    yield (b(2 * s), .308658);
    yield (16, .419819);
    yield (b(-2 * s), .606909);
    yield (b(-3 * s), .691342);
    yield (e(s == 1 ? 5 : 4), .803693);
  } else if (key.startsWith('-') && d != 4) {
    final s = d > 4 ? -1 : 1;
    final start = s == 1 ? 1 : 0;
    if (d == 2 || d == 6) {
      yield (rim(start), .191789);
      yield (e(start), .191789);
      yield (b(s), .378);
      yield (rim(start + s), .622);
      yield (e(start + s), .622);
    } else {
      yield (e(start), .179274);
      yield (b(s), .318);
      yield (b(2 * s), .5);
      yield (e(start + 2 * s), .682);
    }
  } else {
    yield (b(0), .2);
    yield (16, .38);
    yield (b(d), .66);
  }
}
