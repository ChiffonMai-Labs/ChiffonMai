import '../structures/location.dart';
import '../structures/note_group.dart';
import '../structures/slide_type.dart';

enum SimaiMirrorMode {
  /// 无
  none,

  /// 左右反
  horizontal,

  /// 上下反
  vertical,

  /// 全反（左右反 + 上下反）
  full,
}

/// Majdata-compatible mirror and rotation transforms shared by playback,
/// gameplay input, slide precomputation and video export.
class SimaiMirrorUtils {
  const SimaiMirrorUtils._();

  /// 将 45° 步进旋转档位限制在 `-4 ~ +4` 之间。
  static int normalizeRotationSteps(int steps) {
    return steps.clamp(-4, 4);
  }

  /// 将旋转档位转换为顺时针模 8 偏移量（`0..7`）。
  static int rotationModulo8(int steps) {
    final normalized = normalizeRotationSteps(steps);
    return (normalized % 8 + 8) % 8;
  }

  static Location mirrorLocation(Location location, SimaiMirrorMode mode) {
    // 无镜像或中心 C 传感器位置不变，直接返回原对象，消除每帧每音符的无谓构造开销。
    if (mode == SimaiMirrorMode.none || location.group == NoteGroup.cSensor) {
      return location;
    }

    var index = location.index;
    final shifted =
        location.group == NoteGroup.tap ||
        location.group == NoteGroup.aSensor ||
        location.group == NoteGroup.bSensor;

    // A/B/Tap 与 8 个外键同轴，D/E 错开半个扇区，分别使用 Majdata 对应镜像表。
    if (mode == SimaiMirrorMode.horizontal || mode == SimaiMirrorMode.full) {
      index = shifted ? 7 - index : (8 - index) % 8;
    }
    if (mode == SimaiMirrorMode.vertical || mode == SimaiMirrorMode.full) {
      index = shifted
          ? const <int>[3, 2, 1, 0, 7, 6, 5, 4][index]
          : const <int>[4, 3, 2, 1, 0, 7, 6, 5][index];
    }
    return Location(index, location.group);
  }

  /// 先执行镜像变换，再按 45° 步进旋转（中心 C 传感器不受影响）。
  static Location transformLocation(
    Location location,
    SimaiMirrorMode mode, {
    int rotationSteps = 0,
  }) {
    final mirrored = mirrorLocation(location, mode);
    final rot = rotationModulo8(rotationSteps);
    if (rot == 0 || mirrored.group == NoteGroup.cSensor) {
      return mirrored;
    }
    return Location((mirrored.index + rot) % 8, mirrored.group);
  }

  /// [transformLocation] 的逆变换：先反向旋转，再执行镜像（镜像自身互逆）。
  static Location inverseTransformLocation(
    Location visualLocation,
    SimaiMirrorMode mode, {
    int rotationSteps = 0,
  }) {
    if (visualLocation.group == NoteGroup.cSensor) {
      return visualLocation;
    }
    final rot = rotationModulo8(rotationSteps);
    final unrotated = rot == 0
        ? visualLocation
        : Location((visualLocation.index - rot + 8) % 8, visualLocation.group);
    return mirrorLocation(unrotated, mode);
  }

  static int mirrorTapLane(int lane, SimaiMirrorMode mode) {
    if (mode == SimaiMirrorMode.none) return lane;
    var index = lane;
    if (mode == SimaiMirrorMode.horizontal || mode == SimaiMirrorMode.full) {
      index = 7 - index;
    }
    if (mode == SimaiMirrorMode.vertical || mode == SimaiMirrorMode.full) {
      index = const <int>[3, 2, 1, 0, 7, 6, 5, 4][index];
    }
    return index;
  }

  static int transformTapLane(
    int lane,
    SimaiMirrorMode mode, {
    int rotationSteps = 0,
  }) {
    final mirrored = mirrorTapLane(lane, mode);
    final rot = rotationModulo8(rotationSteps);
    return rot == 0 ? mirrored : (mirrored + rot) % 8;
  }

  static int inverseTransformTapLane(
    int visualLane,
    SimaiMirrorMode mode, {
    int rotationSteps = 0,
  }) {
    final rot = rotationModulo8(rotationSteps);
    final unrotated = rot == 0 ? visualLane : (visualLane - rot + 8) % 8;
    return mirrorTapLane(unrotated, mode);
  }

  static SlideType mirrorSlideType(SlideType type, SimaiMirrorMode mode) {
    // Two axis reflections preserve handedness; one axis reflection reverses
    // q/p, qq/pp, ring direction and s/z just like Majdata's text mirror.
    if (mode == SimaiMirrorMode.none || mode == SimaiMirrorMode.full) {
      return type;
    }
    return switch (type) {
      SlideType.ringCw => SlideType.ringCcw,
      SlideType.ringCcw => SlideType.ringCw,
      SlideType.curveCw => SlideType.curveCcw,
      SlideType.curveCcw => SlideType.curveCw,
      SlideType.edgeCurveCw => SlideType.edgeCurveCcw,
      SlideType.edgeCurveCcw => SlideType.edgeCurveCw,
      SlideType.zigZagS => SlideType.zigZagZ,
      SlideType.zigZagZ => SlideType.zigZagS,
      _ => type,
    };
  }
}
