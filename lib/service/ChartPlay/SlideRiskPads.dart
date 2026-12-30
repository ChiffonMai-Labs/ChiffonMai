import 'dart:math';

/// 采用 1080 坐标系。位序与播放器一致，A、B、C、D、E 共 33 区。
class RiskPads {
  static const singleHandRadius = 180.0;
  static int clearCount(int size) => (size * 51 + 99) ~/ 100;

  /// 只在同一相邻组内找能消组的单手落点。重复触区不能靠一次按下计多次。
  static bool canClearWithOneHand(List<int> ids) {
    final points = ids.toSet().map((id) => centers[id]).toList();
    final needed = clearCount(ids.length);
    if (points.length < needed) return false;
    if (needed == 1) return true;
    const r = singleHandRadius;
    bool covers(Point<double> center) =>
        points.where((p) => p.distanceTo(center) <= r + 1e-6).length >= needed;

    // 固定半径的覆盖圆可平移到两点同时落在圆周上，枚举弦两侧的圆心即可。
    for (var i = 0; i < points.length; i++) {
      for (var j = 0; j < i; j++) {
        final chord = points[i] - points[j];
        final d = chord.magnitude;
        if (d > 2 * r) continue;
        final mid = (points[i] + points[j]) * .5;
        final offset = Point(-chord.y, chord.x) * (sqrt(r * r - d * d / 4) / d);
        if (covers(mid + offset) || covers(mid - offset)) return true;
      }
    }
    return false;
  }

  static Point<double> polar(double lane, double radius) {
    final angle = (lane - 1.5) * pi / 4;
    // 与参考模型统一方向精度，避免大 TOUCH 组在相切边界多按一个区。
    double scale(double unit) => radius * ((unit * 1e6).round() / 1e6);
    return Point(scale(cos(angle)), scale(sin(angle)));
  }

  static final centers = <Point<double>>[
    for (final r in [410.0, 220.0])
      for (var i = 0; i < 8; i++) polar(i.toDouble(), r),
    const Point(0, 0),
    for (final r in [440.0, 310.0])
      for (var i = 0; i < 8; i++) polar(i - 0.5, r),
  ];
  static int contact(double x, double y, double hand) {
    var bits = 0;
    for (var i = 0; i < 33; i++) {
      final p = centers[i];
      final reach = hand +
          (i < 8
              ? 100
              : i < 16
                  ? 75
                  : i == 16
                      ? 105
                      : i < 25
                          ? 65
                          : 60);
      final dx = p.x - x, dy = p.y - y;
      if (dx * dx + dy * dy <= reach * reach) bits |= 1 << i;
    }
    return bits;
  }

  static bool adjacent(int a, int b) {
    if (a > b) return adjacent(b, a);
    if (a == 16 || b == 16) return a >= 8 && a < 16;
    final i = a < 16 ? a : a - 1, j = b < 16 ? b : b - 1;
    final pair = (i ~/ 8, j ~/ 8), d = (j - i) % 8;
    return switch (pair) {
      (1, 1) => d == 1 || d == 7,
      (0, 1) || (2, 3) => d == 0,
      (0, 2) || (0, 3) || (1, 3) => d <= 1,
      _ => false
    };
  }

  /// 相邻 TOUCH 由同一触点覆盖。用边界上两点或三点确定最小包围圆。
  static (Point<double>, double) circle(List<int> ids) {
    final points = ids.map((i) => centers[i]).toList();
    var center = points.first, r = 0.0;
    bool outside(Point<double> p) => p.distanceTo(center) > r + 1e-6;
    for (var i = 0; i < points.length; i++) {
      final a = points[i];
      if (!outside(a)) continue;
      center = a;
      r = 0;
      for (var j = 0; j < i; j++) {
        final b = points[j];
        if (!outside(b)) continue;
        center = (a + b) * 0.5;
        r = center.distanceTo(a);
        for (var k = 0; k < j; k++) {
          if (!outside(points[k])) continue;
          final u = b - a, v = points[k] - a;
          final det = 2 * (u.x * v.y - u.y * v.x);
          if (det.abs() < 1e-8) continue;
          final m = u.x * u.x + u.y * u.y, n = v.x * v.x + v.y * v.y;
          center =
              a + Point((m * v.y - n * u.y) / det, (n * u.x - m * v.x) / det);
          r = center.distanceTo(a);
        }
      }
    }
    return (center, r);
  }
}
