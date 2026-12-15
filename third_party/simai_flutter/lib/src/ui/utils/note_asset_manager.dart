import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/cache.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../custom_note_skin.dart';
import '../note_geometry.dart';
import '../note_style.dart';
import '../rendering/astro_simple_star_painter.dart';
import '../simai_colors.dart';
import '../simai_visual_tokens.dart';
import 'custom_image_loader.dart';
import 'note_utils.dart';

class NoteBatchFrameMetrics {
  final int spriteCount;
  final int flushCount;

  const NoteBatchFrameMetrics({
    required this.spriteCount,
    required this.flushCount,
  });
}

/// 零堆分配的原生图集批处理槽位，直接向 `canvas.drawRawAtlas` 提交预分配类型数组。
class _ReusableSpriteBatch {
  _ReusableSpriteBatch(this.atlas);

  static const int _initialCapacity = 64;

  final ui.Image atlas;
  Float32List _transforms = Float32List(_initialCapacity * 4);
  Float32List _rects = Float32List(_initialCapacity * 4);
  Int32List _colors = Int32List(_initialCapacity);
  int _capacity = _initialCapacity;
  int used = 0;
  bool _hasColorModulation = false;

  void reset() {
    used = 0;
    _hasColorModulation = false;
  }

  void _ensureCapacity() {
    if (used < _capacity) return;
    final nextCapacity = _capacity * 2;
    final nextTransforms = Float32List(nextCapacity * 4);
    nextTransforms.setRange(0, _capacity * 4, _transforms);
    final nextRects = Float32List(nextCapacity * 4);
    nextRects.setRange(0, _capacity * 4, _rects);
    final nextColors = Int32List(nextCapacity);
    nextColors.setRange(0, _capacity, _colors);
    _transforms = nextTransforms;
    _rects = nextRects;
    _colors = nextColors;
    _capacity = nextCapacity;
  }

  void addRaw({
    required Rect source,
    required double x,
    required double y,
    required double scale,
    required double rotation,
    required int argbColor,
  }) {
    _ensureCapacity();

    // 旋转角为 0 时直接省去 sin/cos 计算。
    final double scos;
    final double ssin;
    if (rotation == 0.0) {
      scos = scale;
      ssin = 0.0;
    } else {
      scos = math.cos(rotation) * scale;
      ssin = math.sin(rotation) * scale;
    }
    final double anchorX = source.width * 0.5;
    final double anchorY = source.height * 0.5;
    final double tx = x - scos * anchorX + ssin * anchorY;
    final double ty = y - ssin * anchorX - scos * anchorY;

    final int base4 = used * 4;
    _transforms[base4] = scos;
    _transforms[base4 + 1] = ssin;
    _transforms[base4 + 2] = tx;
    _transforms[base4 + 3] = ty;

    _rects[base4] = source.left;
    _rects[base4 + 1] = source.top;
    _rects[base4 + 2] = source.right;
    _rects[base4 + 3] = source.bottom;

    _colors[used] = argbColor;
    if (argbColor != 0xFFFFFFFF) {
      _hasColorModulation = true;
    }
    used++;
  }

  bool render(Canvas canvas, Paint paint) {
    if (used == 0) return false;
    canvas.drawRawAtlas(
      atlas,
      Float32List.sublistView(_transforms, 0, used * 4),
      Float32List.sublistView(_rects, 0, used * 4),
      _hasColorModulation ? Int32List.sublistView(_colors, 0, used) : null,
      _hasColorModulation ? BlendMode.modulate : null,
      null,
      paint,
    );
    used = 0;
    _hasColorModulation = false;
    return true;
  }

  void clear() {
    used = 0;
    _hasColorModulation = false;
  }
}

class NoteAssetManager {
  NoteAssetManager({required this.images});

  final Images images;
  static const double _assetPixelRatio = 2.0;
  static const double _cellExtent = 128.0;
  static const int _atlasColumns = 6;

  /// 图集单格逻辑基准边长（noteScale = 1.0 时）。
  static const double cellExtent = _cellExtent;

  /// 打击特效预烘焙时的基准光环半径（留足外扩高斯柔光安全边距，避免跨格渗色）。
  static const double hitGlowBakedRadius = 26.0;

  /// 机台光效六边形冲击波预烘焙基准半径。
  static const double hitHexRingBakedRadius = 26.0;

  /// 机台光效八向星芒预烘焙基准半径。
  static const double hitStarburstBakedRadius = 30.0;

  /// 机台光效四角星屑粒子预烘焙基准半径。
  static const double hitSparkleBakedRadius = 22.0;

  /// 机台光效核心爆闪预烘焙基准半径。
  static const double hitCoreFlashBakedRadius = 24.0;

  /// 滑星箭头在图集内的烘焙倍率（2× 烘焙可提升任意角度旋转时的边缘锐度）。
  static const double slideArrowBakeScale = 2.0;

  /// Touch 中心圆点在图集内的烘焙半径。
  static const double touchCenterBakedRadius = 40.0;

  /// 6×6 图集槽位定义（0..34）。
  static const Map<String, int> _atlasSlots = <String, int>{
    'tap_normal': 0,
    'tap_each': 1,
    'tap_break': 2,
    'star_normal': 3,
    'star_each': 4,
    'star_break': 5,
    'star_tap_normal': 6,
    'star_tap_each': 7,
    'touch_normal': 8,
    'touch_each': 9,
    'touch_break': 10,
    'touch_multi': 11,
    'hit_glow': 12,
    'slide_arrow': 13,
    'touch_center': 14,
    'star_tap_break': 15,
    'slide_arrow_break': 16,
    'hit_hex_ring': 17,
    'hit_starburst': 18,
    'hit_sparkle': 19,
    'hit_core_flash': 20,
    'slide_arrow_each': 21,
    'star_double_normal': 22,
    'star_double_each': 23,
    'star_double_break': 24,
    'star_double_tap_normal': 25,
    'star_double_tap_each': 26,
    'star_double_tap_break': 27,
    'tap_ex': 28,
    'tap_break_ex': 29,
    'star_ex': 30,
    'star_double_ex': 31,
    'star_break_ex': 32,
    'star_double_break_ex': 33,
    'touch_center_each': 34,
  };

  static const Set<String> _exOverlayKeys = <String>{
    'tap_ex',
    'tap_break_ex',
    'star_ex',
    'star_double_ex',
    'star_break_ex',
    'star_double_break_ex',
  };

  static const List<String> _sharedTouchHoldPetalPaths = <String>[
    'notes/shared/UI_NOTES_Touch_Hold_04.png',
    'notes/shared/UI_NOTES_Touch_Hold_03.png',
    'notes/shared/UI_NOTES_Touch_Hold_02.png',
    'notes/shared/UI_NOTES_Touch_Hold_01.png',
  ];
  static const String _sharedTouchHoldProgressPath =
      'notes/shared/UI_NOTES_Touch_Hold_hold.png';
  static const String _sharedTouchHoldPointPath =
      'notes/shared/UI_NOTES_Touch_Hold_Point.png';
  static const String _sharedTouchEachPointPath =
      'notes/shared/UI_NOTES_Touch_Each_Point.png';

  static ({String dir, String suffix}) _tapSkinSpec(SimaiNoteStyle style) {
    return switch (style) {
      SimaiNoteStyle.simple => (dir: 'simple', suffix: '00'),
      SimaiNoteStyle.arcade => (dir: 'classic', suffix: '01'),
      SimaiNoteStyle.bear => (dir: 'bear', suffix: '02'),
      SimaiNoteStyle.bar => (dir: 'bar', suffix: '03'),
      SimaiNoteStyle.tapKun => (dir: 'tapkun', suffix: '04'),
    };
  }

  static ({String dir, String suffix}) _twoStyleSpec(SimaiNoteStyle style) {
    return style == SimaiNoteStyle.arcade
        ? (dir: 'classic', suffix: '01')
        : (dir: 'simple', suffix: '00');
  }

  static Map<String, String> _bundledAtlasPaths({
    required SimaiNoteStyle tapStyle,
    required SimaiNoteStyle slideStyle,
  }) {
    final tapSpec = _tapSkinSpec(tapStyle);
    final td = tapSpec.dir;
    final ts = tapSpec.suffix;
    final slideSpec = _twoStyleSpec(slideStyle);
    final sd = slideSpec.dir;
    final ss = slideSpec.suffix;
    return <String, String>{
      'tap_normal': 'notes/$td/Tap_$ts.png',
      'tap_each': 'notes/$td/Tap_Each_$ts.png',
      'tap_break': 'notes/$td/Break_$ts.png',
      'tap_ex': 'notes/$td/Tap_Ex_$ts.png',
      'tap_break_ex': 'notes/$td/Break_Ex_$ts.png',
      'star_normal': 'notes/$sd/Star_$ss.png',
      'star_each': 'notes/$sd/Star_Each_$ss.png',
      'star_break': 'notes/$sd/BreakStar_$ss.png',
      'star_tap_normal': 'notes/$sd/Star_Pink_$ss.png',
      'star_tap_each': 'notes/$sd/Star_Each_$ss.png',
      'star_tap_break': 'notes/$sd/BreakStar_$ss.png',
      'star_double_normal': 'notes/$sd/Star_Double_$ss.png',
      'star_double_each': 'notes/$sd/Star_Each_Double_$ss.png',
      'star_double_break': 'notes/$sd/BreakStar_Double_$ss.png',
      'star_double_tap_normal': 'notes/$sd/Star_Pink_Double_$ss.png',
      'star_double_tap_each': 'notes/$sd/Star_Each_Double_$ss.png',
      'star_double_tap_break': 'notes/$sd/BreakStar_Double_$ss.png',
      'star_ex': 'notes/$sd/Star_Ex_$ss.png',
      'star_double_ex': 'notes/$sd/Star_Ex_Double_$ss.png',
      'star_break_ex': 'notes/$sd/BreakStar_Ex_$ss.png',
      'star_double_break_ex': 'notes/$sd/BreakStar_Ex_Double_$ss.png',
      'slide_arrow': 'notes/$sd/Slide_$ss.png',
      'slide_arrow_each': 'notes/$sd/Slide_Each_$ss.png',
      'slide_arrow_break': 'notes/$sd/BreakSlide_$ss.png',
      'touch_normal': 'notes/shared/UI_NOTES_Touch_01.png',
      'touch_each': 'notes/shared/UI_NOTES_Touch_Each_01.png',
      'touch_multi': 'notes/shared/UI_NOTES_Touch_Each_01.png',
      'touch_center': 'notes/shared/UI_NOTES_Touch_Point.png',
      'touch_center_each': _sharedTouchEachPointPath,
    };
  }

  static List<String> _bundledHoldPaths(SimaiNoteStyle holdStyle) {
    final spec = _twoStyleSpec(holdStyle);
    final d = spec.dir;
    final s = spec.suffix;
    return <String>[
      'notes/$d/Hold_$s.png',
      'notes/$d/Hold_On_$s.png',
      'notes/$d/Hold_Each_$s.png',
      'notes/$d/Hold_Each_On_$s.png',
      'notes/$d/Hold_Ex_$s.png',
      'notes/$d/Miss_$s.png',
      'notes/$d/BreakHold_$s.png',
      'notes/$d/BreakHold_On_$s.png',
      'notes/$d/BreakHold_Ex_$s.png',
      'notes/$d/BreakHold_Miss_$s.png',
      'notes/shared/Hold_End.png',
      'notes/shared/Hold_Each_End.png',
      'notes/shared/BreakHold_End.png',
    ];
  }

  /// 根据目标光环半径换算 `'hit_glow'` 精灵绘制尺寸。
  static double hitGlowSpriteSize(double targetRadius) =>
      targetRadius * (_cellExtent / hitGlowBakedRadius);

  /// 根据目标半径换算 `'hit_hex_ring'` 精灵绘制尺寸。
  static double hitHexRingSpriteSize(double targetRadius) =>
      targetRadius * (_cellExtent / hitHexRingBakedRadius);

  /// 根据目标半径换算 `'hit_starburst'` 精灵绘制尺寸。
  static double hitStarburstSpriteSize(double targetRadius) =>
      targetRadius * (_cellExtent / hitStarburstBakedRadius);

  /// 根据目标半径换算 `'hit_sparkle'` 精灵绘制尺寸。
  static double hitSparkleSpriteSize(double targetRadius) =>
      targetRadius * (_cellExtent / hitSparkleBakedRadius);

  /// 根据目标半径换算 `'hit_core_flash'` 精灵绘制尺寸。
  static double hitCoreFlashSpriteSize(double targetRadius) =>
      targetRadius * (_cellExtent / hitCoreFlashBakedRadius);

  /// 根据目标箭头缩放倍率换算 `'slide_arrow'` 精灵绘制尺寸。
  static double slideArrowSpriteSize(double arrowScale) =>
      arrowScale * (_cellExtent / slideArrowBakeScale);

  /// 根据目标圆点半径换算 `'touch_center'` 精灵绘制尺寸。
  static double touchCenterSpriteSize(double targetRadius) =>
      targetRadius * (_cellExtent / touchCenterBakedRadius);

  final Paint _batchPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;
  final Paint _directPaint = Paint()
    ..filterQuality = FilterQuality.medium
    ..isAntiAlias = true;

  final Map<String, Rect> _regions = <String, Rect>{};
  final List<_ReusableSpriteBatch> _batchSlots = <_ReusableSpriteBatch>[];
  final Map<String, ui.Image> _bundledTextureCache = <String, ui.Image>{};
  ui.Image? _atlas;
  String? _atlasCacheKey;
  int? _lastPixelCell;
  SimaiNoteStyle? _lastNoteStyle;
  SimaiNoteStyle? _lastHoldStyle;
  SimaiNoteStyle? _lastSlideStyle;
  SimaiCustomNoteSkin _lastCustomSkin = SimaiCustomNoteSkin.empty;
  Set<String> _customActiveKeys = const <String>{};
  Set<String> _precoloredKeys = const <String>{};
  bool _usesBundledExSprites = false;
  int _atlasGeneration = 0;
  int _frameSpriteCount = 0;
  int _frameFlushCount = 0;
  int _activeBatchSlot = 0;
  bool _disposed = false;

  bool hasAsset(String key) => _atlas != null && _regions.containsKey(key);

  bool isCustomTexture(String key) => _customActiveKeys.contains(key);

  bool isPrecoloredTexture(String key) => _precoloredKeys.contains(key);

  bool get usesBundledExSprites => _usesBundledExSprites;

  ui.Image? holdBodyImage({
    required bool isBreak,
    required bool isEach,
    required bool isPressed,
    required bool isMissed,
  }) {
    final holdStyle = _lastHoldStyle;
    if (holdStyle == null) return null;
    final spec = _twoStyleSpec(holdStyle);
    final d = spec.dir;
    final s = spec.suffix;
    final String file;
    if (isMissed) {
      file = isBreak ? 'BreakHold_Miss_$s.png' : 'Miss_$s.png';
    } else if (isBreak) {
      file = isPressed ? 'BreakHold_On_$s.png' : 'BreakHold_$s.png';
    } else if (isEach) {
      file = isPressed ? 'Hold_Each_On_$s.png' : 'Hold_Each_$s.png';
    } else {
      file = isPressed ? 'Hold_On_$s.png' : 'Hold_$s.png';
    }
    return _bundledTextureCache['notes/$d/$file'];
  }

  ui.Image? holdExImage({required bool isBreak}) {
    final holdStyle = _lastHoldStyle;
    if (holdStyle == null) return null;
    final spec = _twoStyleSpec(holdStyle);
    final d = spec.dir;
    final s = spec.suffix;
    final file = isBreak ? 'BreakHold_Ex_$s.png' : 'Hold_Ex_$s.png';
    return _bundledTextureCache['notes/$d/$file'];
  }

  ui.Image? holdEndImage({required bool isBreak, required bool isEach}) {
    if (_lastHoldStyle == null) return null;
    if (isBreak) return _bundledTextureCache['notes/shared/BreakHold_End.png'];
    if (isEach) return _bundledTextureCache['notes/shared/Hold_Each_End.png'];
    return _bundledTextureCache['notes/shared/Hold_End.png'];
  }

  static const int holdGlowPadding = 14;

  double get holdCapHeightPx => 58.0;

  ui.Image? touchHoldPetalImage(int quadrantIndex) {
    if (_lastNoteStyle == null) return null;
    if (quadrantIndex < 0 ||
        quadrantIndex >= _sharedTouchHoldPetalPaths.length) {
      return null;
    }
    return _bundledTextureCache[_sharedTouchHoldPetalPaths[quadrantIndex]];
  }

  ui.Image? get touchHoldProgressImage {
    if (_lastNoteStyle == null) return null;
    return _bundledTextureCache[_sharedTouchHoldProgressPath];
  }

  ui.Image? touchHoldPointImage({required bool isEach}) {
    if (_lastNoteStyle == null) return null;
    return _bundledTextureCache[
      isEach ? _sharedTouchEachPointPath : _sharedTouchHoldPointPath
    ];
  }

  @visibleForTesting
  ui.Image? get debugAtlas => _atlas;

  @visibleForTesting
  Rect? debugRegion(String key) => _regions[key];

  void beginFrame() {
    // 正常渲染结束总会在 finally 中 flush；此处再次清零可避免异常中断帧残留脏数据。
    for (final slot in _batchSlots) {
      slot.reset();
    }
    _activeBatchSlot = 0;
    _frameSpriteCount = 0;
    _frameFlushCount = 0;
  }

  /// 合并可选染色与透明度为 `BlendMode.modulate` 调制色。
  static Color? _resolveModulationColor(Color? color, int alpha) {
    final clampedAlpha = alpha.clamp(0, 255).toInt();
    if (color == null) {
      return clampedAlpha >= 255
          ? null
          : Color.fromARGB(clampedAlpha, 255, 255, 255);
    }
    final effectiveAlpha = (color.a * clampedAlpha).round().clamp(0, 255);
    return color.withAlpha(effectiveAlpha);
  }

  /// 用整型位运算直接算出 `BlendMode.modulate` 的 ARGB 值，热路径零 Color 对象分配。
  static int _resolveModulationArgb(Color? color, int alpha) {
    final clampedAlpha = alpha.clamp(0, 255).toInt();
    if (color == null) {
      return clampedAlpha >= 255
          ? 0xFFFFFFFF
          : ((clampedAlpha & 0xFF) << 24) | 0x00FFFFFF;
    }
    final effectiveAlpha = (color.a * clampedAlpha).round().clamp(0, 255);
    return ((effectiveAlpha & 0xFF) << 24) | (color.toARGB32() & 0x00FFFFFF);
  }

  bool enqueueSprite({
    required String key,
    required Offset position,
    required double size,
    double rotation = 0.0,
    int alpha = 255,
    Color? color,
  }) {
    final source = _regions[key];
    final atlas = _atlas;
    if (atlas == null || source == null || size <= 0 || !size.isFinite) {
      return false;
    }

    _batchSlot(atlas).addRaw(
      source: source,
      x: position.dx,
      y: position.dy,
      scale: size / source.width,
      rotation: rotation,
      argbColor: _resolveModulationArgb(color, alpha),
    );
    _frameSpriteCount++;
    return true;
  }

  bool drawSprite(
    Canvas canvas, {
    required String key,
    required Offset position,
    required double size,
    double rotation = 0.0,
    int alpha = 255,
    Color? color,
  }) {
    if (kIsWeb) {
      return drawSpriteDirect(
        canvas,
        key: key,
        position: position,
        size: size,
        rotation: rotation,
        alpha: alpha,
        color: color,
      );
    }
    return enqueueSprite(
      key: key,
      position: position,
      size: size,
      rotation: rotation,
      alpha: alpha,
      color: color,
    );
  }

  bool drawSpriteDirect(
    Canvas canvas, {
    required String key,
    required Offset position,
    required double size,
    double rotation = 0.0,
    int alpha = 255,
    Color? color,
  }) {
    final atlas = _atlas;
    final source = _regions[key];
    if (atlas == null || source == null || size <= 0 || !size.isFinite) {
      return false;
    }
    flush(canvas);
    final modulation = _resolveModulationColor(color, alpha);
    if (color != null && modulation != null) {
      _directPaint
        ..color = const Color(0xFFFFFFFF)
        ..colorFilter = ColorFilter.mode(modulation, BlendMode.modulate);
    } else {
      _directPaint
        ..colorFilter = null
        ..color = modulation ?? const Color(0xFFFFFFFF);
    }
    if (rotation == 0.0) {
      canvas.drawImageRect(
        atlas,
        source,
        Rect.fromCenter(center: position, width: size, height: size),
        _directPaint,
      );
    } else {
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(rotation)
        ..drawImageRect(
          atlas,
          source,
          Rect.fromCenter(center: Offset.zero, width: size, height: size),
          _directPaint,
        )
        ..restore();
    }
    _frameSpriteCount++;
    return true;
  }

  void flush(Canvas canvas) {
    if (_activeBatchSlot >= _batchSlots.length) return;
    if (_batchSlots[_activeBatchSlot].render(canvas, _batchPaint)) {
      _frameFlushCount++;
      _activeBatchSlot++;
    }
  }

  _ReusableSpriteBatch _batchSlot(ui.Image atlas) {
    if (_activeBatchSlot == _batchSlots.length) {
      _batchSlots.add(_ReusableSpriteBatch(atlas));
    }
    return _batchSlots[_activeBatchSlot];
  }

  NoteBatchFrameMetrics endFrame() {
    return NoteBatchFrameMetrics(
      spriteCount: _frameSpriteCount,
      flushCount: _frameFlushCount,
    );
  }

  Future<ui.Image?> _loadBundledAsset(String assetSubPath) async {
    final cached = _bundledTextureCache[assetSubPath];
    if (cached != null) return cached;
    if (_disposed) return null;
    ui.Codec? codec;
    try {
      final data = await rootBundle.load(
        'packages/simai_flutter/assets/$assetSubPath',
      );
      if (_disposed) return null;
      codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      var image = frame.image;
      if (assetSubPath.contains('Hold_Ex_')) {
        // 长条按三段拉伸，提前为两端和侧边留出柔光范围。
        final source = image;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        final pad = holdGlowPadding.toDouble();
        final offset = Offset(pad, pad);
        final paint = Paint()
          ..imageFilter = ui.ImageFilter.blur(
            sigmaX: 5,
            sigmaY: 5,
            tileMode: TileMode.decal,
          );
        canvas.drawImage(source, offset, paint);
        paint.imageFilter = null;
        canvas.drawImage(source, offset, paint);
        final picture = recorder.endRecording();
        try {
          image = picture.toImageSync(
            source.width + holdGlowPadding * 2,
            source.height + holdGlowPadding * 2,
          );
        } finally {
          picture.dispose();
          source.dispose();
        }
      }
      if (_disposed) {
        image.dispose();
        return null;
      }
      final existing = _bundledTextureCache[assetSubPath];
      if (existing != null) {
        image.dispose();
        return existing;
      }
      _bundledTextureCache[assetSubPath] = image;
      return image;
    } catch (e) {
      debugPrint('[NoteAssetManager] 加载内置贴图 $assetSubPath 失败: $e');
      return null;
    } finally {
      codec?.dispose();
    }
  }

  Future<void> rebuild(
    double noteScale, {
    SimaiNoteStyle noteStyle = SimaiNoteStyle.simple,
    SimaiNoteStyle? holdStyle,
    SimaiNoteStyle? slideStyle,
    SimaiCustomNoteSkin customSkin = SimaiCustomNoteSkin.empty,
    VoidCallback? onBeforeAtlasSwap,
  }) async {
    if (_disposed) return;
    final safeScale = noteScale.isFinite && noteScale > 0 ? noteScale : 1.0;
    final effectiveHoldStyle = SimaiNoteStyle.normalizeForHold(
      holdStyle ?? SimaiNoteStyle.simple,
    );
    final effectiveSlideStyle = SimaiNoteStyle.normalizeForSlide(
      slideStyle ?? SimaiNoteStyle.simple,
    );
    final pixelCell = (_cellExtent * safeScale * _assetPixelRatio).ceil();
    // 尺寸与样式缓存守卫：单格像素尺寸、TAP/HOLD/SLIDE 样式和自定义纹理均未变化且图集有效时直接返回。
    if (pixelCell == _lastPixelCell &&
        noteStyle == _lastNoteStyle &&
        effectiveHoldStyle == _lastHoldStyle &&
        effectiveSlideStyle == _lastSlideStyle &&
        customSkin == _lastCustomSkin &&
        _atlas != null &&
        !_disposed) {
      return;
    }

    final Map<String, ui.Image> decodedCustomImages = <String, ui.Image>{};
    if (customSkin.isNotEmpty && !kIsWeb) {
      for (final entry in customSkin.texturePaths.entries) {
        if (!_atlasSlots.containsKey(entry.key)) continue;
        try {
          final decoded = await decodeCustomNoteImageFile(entry.value);
          if (decoded != null) {
            if (_disposed) {
              decoded.dispose();
              break;
            }
            decodedCustomImages[entry.key] = decoded;
          }
        } catch (e) {
          debugPrint('[NoteAssetManager] 加载自定义纹理 ${entry.key} 失败: $e');
        }
      }
    }

    final bundledAtlasPathMap = _bundledAtlasPaths(
      tapStyle: noteStyle,
      slideStyle: effectiveSlideStyle,
    );
    final bundledHoldPaths = _bundledHoldPaths(effectiveHoldStyle);
    final pathsToLoad = <String>{
      ...bundledAtlasPathMap.values,
      ...bundledHoldPaths,
      ..._sharedTouchHoldPetalPaths,
      _sharedTouchHoldProgressPath,
      _sharedTouchHoldPointPath,
      _sharedTouchEachPointPath,
    };
    if (pathsToLoad.isNotEmpty && !_disposed) {
      await Future.wait(pathsToLoad.map(_loadBundledAsset));
    }

    if (_disposed) {
      for (final img in decodedCustomImages.values) {
        img.dispose();
      }
      return;
    }

    final Map<String, ui.Image> bundledAtlasImages = <String, ui.Image>{};
    for (final entry in bundledAtlasPathMap.entries) {
      final img = _bundledTextureCache[entry.value];
      if (img != null) {
        bundledAtlasImages[entry.key] = img;
      }
    }

    final rows = (_atlasSlots.length / _atlasColumns).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(_assetPixelRatio, _assetPixelRatio);
    final logicalCell = pixelCell / _assetPixelRatio;
    final precoloredKeys = <String>{...decodedCustomImages.keys};
    final populatedKeys = <String>{};
    var bakedTapEx = false;
    var bakedStarEx = false;

    try {
      for (final entry in _atlasSlots.entries) {
        final slot = entry.value;
        final row = slot ~/ _atlasColumns;
        final column = slot % _atlasColumns;
        final center = Offset(
          (column + 0.5) * logicalCell,
          (row + 0.5) * logicalCell,
        );
        final cellRect = Rect.fromCenter(
          center: center,
          width: logicalCell,
          height: logicalCell,
        );
        // 逐格裁切，防止预烘焙阴影或高斯柔光跨格污染相邻精灵。
        canvas.save();
        canvas.clipRect(cellRect);
        final customImage = decodedCustomImages[entry.key];
        final bundledImage = customImage == null
            ? bundledAtlasImages[entry.key]
            : null;
        if (customImage != null) {
          _drawCustomAtlasImage(
            canvas,
            entry.key,
            customImage,
            center,
            safeScale,
            logicalCell,
          );
          populatedKeys.add(entry.key);
        } else if (bundledImage != null) {
          _drawBundledAtlasImage(
            canvas,
            entry.key,
            bundledImage,
            center,
            safeScale,
            logicalCell,
            tapStyle: noteStyle,
            slideStyle: effectiveSlideStyle,
          );
          populatedKeys.add(entry.key);
          if (_exOverlayKeys.contains(entry.key)) {
            if (entry.key == 'tap_ex') bakedTapEx = true;
            if (entry.key == 'star_ex') bakedStarEx = true;
          } else {
            precoloredKeys.add(entry.key);
          }
        } else {
          _drawAtlasEntry(
            canvas,
            entry.key,
            center,
            safeScale,
            noteStyle,
            slideStyle: effectiveSlideStyle,
          );
          if (!_exOverlayKeys.contains(entry.key) &&
              !entry.key.startsWith('star_double_') &&
              entry.key != 'touch_center_each') {
            populatedKeys.add(entry.key);
          }
        }
        canvas.restore();
      }

      final picture = recorder.endRecording();
      ui.Image image;
      try {
        image = await picture.toImage(
          pixelCell * _atlasColumns,
          pixelCell * rows,
        );
      } finally {
        picture.dispose();
      }

      if (_disposed) {
        image.dispose();
        return;
      }

      // 先让依赖旧图集的暂停态 Snapshot 失效，避免清掉 oldKey 后仍持有悬空图像引用。
      onBeforeAtlasSwap?.call();

      final newKey = 'simai-note-atlas-${++_atlasGeneration}';
      images.add(newKey, image);
      final oldKey = _atlasCacheKey;
      _atlasCacheKey = newKey;
      _atlas = image;
      _lastPixelCell = pixelCell;
      _lastNoteStyle = noteStyle;
      _lastHoldStyle = effectiveHoldStyle;
      _lastSlideStyle = effectiveSlideStyle;
      _lastCustomSkin = customSkin;
      _customActiveKeys = Set<String>.unmodifiable(decodedCustomImages.keys);
      _precoloredKeys = Set<String>.unmodifiable(precoloredKeys);
      _usesBundledExSprites = bakedTapEx && bakedStarEx;
      for (final slot in _batchSlots) {
        slot.clear();
      }
      _batchSlots.clear();
      _regions
        ..clear()
        ..addEntries(
          _atlasSlots.entries
              .where((entry) => populatedKeys.contains(entry.key))
              .map((entry) {
                final slot = entry.value;
                final row = slot ~/ _atlasColumns;
                final column = slot % _atlasColumns;
                return MapEntry(
                  entry.key,
                  Rect.fromLTWH(
                    column * pixelCell.toDouble(),
                    row * pixelCell.toDouble(),
                    pixelCell.toDouble(),
                    pixelCell.toDouble(),
                  ),
                );
              }),
        );
      if (oldKey != null) {
        images.clear(oldKey);
      }
    } finally {
      for (final img in decodedCustomImages.values) {
        img.dispose();
      }
    }
  }

  void _drawBundledAtlasImage(
    Canvas canvas,
    String key,
    ui.Image image,
    Offset center,
    double noteScale,
    double logicalCell, {
    required SimaiNoteStyle tapStyle,
    required SimaiNoteStyle slideStyle,
  }) {
    final bool simpleSlide = slideStyle != SimaiNoteStyle.arcade;
    final srcSize = Size(image.width.toDouble(), image.height.toDouble());
    final srcRect = Offset.zero & srcSize;
    final paint = Paint()
      ..filterQuality = FilterQuality.high
      ..isAntiAlias = true;

    if (key == 'touch_normal' ||
        key == 'touch_each' ||
        key == 'touch_multi') {
      const double scale = 0.72;
      final double w = srcSize.width * scale * noteScale;
      final double h = srcSize.height * scale * noteScale;
      canvas.save();
      canvas.translate(center.dx + 20.0 * noteScale, center.dy);
      canvas.rotate(math.pi / 2);
      canvas.drawImageRect(
        image,
        srcRect,
        Rect.fromCenter(center: Offset.zero, width: w, height: h),
        paint,
      );
      canvas.restore();
      return;
    }

    if (key == 'touch_center' || key == 'touch_center_each') {
      final double extent = (touchCenterBakedRadius * 2.0 * noteScale).clamp(
        1.0,
        logicalCell - 2.0,
      );
      canvas.drawImageRect(
        image,
        srcRect,
        Rect.fromCenter(center: center, width: extent, height: extent),
        paint,
      );
      return;
    }

    final double rotation;
    final double targetExtent;
    switch (key) {
        case 'tap_normal':
        case 'tap_each':
        case 'tap_break':
          rotation = 0.0;
          targetExtent = switch (tapStyle) {
            SimaiNoteStyle.simple => 89.4,
            SimaiNoteStyle.arcade => 86.3,
            SimaiNoteStyle.bear => 88.5,
            SimaiNoteStyle.bar => 116.0,
            SimaiNoteStyle.tapKun => 119.0,
          } * noteScale;
        case 'tap_ex':
        case 'tap_break_ex':
          rotation = 0.0;
          targetExtent = switch (tapStyle) {
            SimaiNoteStyle.simple => 92.3,
            SimaiNoteStyle.arcade => 90.6,
            SimaiNoteStyle.bear => 93.6,
            SimaiNoteStyle.bar => 120.7,
            SimaiNoteStyle.tapKun => 123.5,
          } * noteScale;
        case 'star_normal':
        case 'star_each':
        case 'star_break':
        case 'star_tap_normal':
        case 'star_tap_each':
        case 'star_tap_break':
        case 'star_double_normal':
        case 'star_double_each':
        case 'star_double_break':
        case 'star_double_tap_normal':
        case 'star_double_tap_each':
        case 'star_double_tap_break':
          rotation = math.pi / 2;
          targetExtent = 88.0 * noteScale;
        case 'star_ex':
        case 'star_double_ex':
        case 'star_break_ex':
        case 'star_double_break_ex':
          rotation = math.pi / 2;
          targetExtent = (simpleSlide ? 90.0 : 93.6) * noteScale;
        case 'slide_arrow':
        case 'slide_arrow_each':
        case 'slide_arrow_break':
          rotation = math.pi;
          targetExtent = 104.0 * noteScale;
        default:
          rotation = 0.0;
          targetExtent = NoteGeometry.tapStarHoldRadius * 2.15 * noteScale;
    }

    final clampedExtent = targetExtent.clamp(1.0, logicalCell - 2.0);
    final fitted = applyBoxFit(
      BoxFit.contain,
      srcSize,
      Size.square(clampedExtent),
    );
    final dstRect = Rect.fromCenter(
      center: Offset.zero,
      width: fitted.destination.width,
      height: fitted.destination.height,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    if (rotation != 0.0) {
      canvas.rotate(rotation);
    }
    if (_exOverlayKeys.contains(key)) {
      // 在图集生成时沿原贴图轮廓烘焙柔光，播放时仍只提交一次 EX 精灵。
      final sigma = math.min(3.8 * noteScale, (logicalCell - clampedExtent) / 5);
      paint.imageFilter = ui.ImageFilter.blur(
        sigmaX: sigma,
        sigmaY: sigma,
        tileMode: TileMode.decal,
      );
      canvas.drawImageRect(image, srcRect, dstRect.inflate(sigma * 0.65), paint);
      paint.imageFilter = null;
    }
    canvas.drawImageRect(image, srcRect, dstRect, paint);
    canvas.restore();
  }

  void _drawCustomAtlasImage(
    Canvas canvas,
    String key,
    ui.Image image,
    Offset center,
    double noteScale,
    double logicalCell,
  ) {
    final double targetExtent = switch (key) {
      'slide_arrow' || 'slide_arrow_each' || 'slide_arrow_break' =>
        90.0 * noteScale,
      'touch_center' => touchCenterBakedRadius * 2.0 * noteScale,
      'touch_normal' ||
      'touch_each' ||
      'touch_break' ||
      'touch_multi' => 82.0 * noteScale,
      _ => NoteGeometry.tapStarHoldRadius * 2.15 * noteScale,
    }.clamp(1.0, logicalCell - 4.0);

    final srcSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(
      BoxFit.contain,
      srcSize,
      Size.square(targetExtent),
    );
    final srcRect = Alignment.center.inscribe(
      fitted.source,
      Offset.zero & srcSize,
    );
    final dstRect = Rect.fromCenter(
      center: center,
      width: fitted.destination.width,
      height: fitted.destination.height,
    );
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()
        ..filterQuality = FilterQuality.high
        ..isAntiAlias = true,
    );
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _lastPixelCell = null;
    _lastNoteStyle = null;
    _lastHoldStyle = null;
    _lastSlideStyle = null;
    _lastCustomSkin = SimaiCustomNoteSkin.empty;
    _customActiveKeys = const <String>{};
    _precoloredKeys = const <String>{};
    _usesBundledExSprites = false;
    for (final img in _bundledTextureCache.values) {
      img.dispose();
    }
    _bundledTextureCache.clear();
    for (final slot in _batchSlots) {
      slot.clear();
    }
    _batchSlots.clear();
    _atlas = null;
    _regions.clear();
    final key = _atlasCacheKey;
    _atlasCacheKey = null;
    if (key != null) {
      images.clear(key);
    }
  }

  void _drawAtlasEntry(
    Canvas canvas,
    String key,
    Offset center,
    double noteScale,
    SimaiNoteStyle noteStyle, {
    SimaiNoteStyle slideStyle = SimaiNoteStyle.simple,
  }) {
    final bool arcade = noteStyle == SimaiNoteStyle.arcade;
    final bool bar = noteStyle == SimaiNoteStyle.bar;
    switch (key) {
      case 'tap_normal':
        if (arcade) {
          _drawArcadeTapBody(
            canvas,
            center,
            SimaiColors.tapNormal,
            SimaiVisualTokens.colorTapGradientStart,
            SimaiVisualTokens.colorTapGradientEnd,
            noteScale,
          );
        } else if (bar) {
          _drawBarTapBody(
            canvas,
            center,
            SimaiModernNoteColors.pinkLight,
            SimaiModernNoteColors.pinkMid,
            SimaiModernNoteColors.pinkDeep,
            noteScale,
          );
        } else {
          _drawSimpleTapBody(
            canvas,
            center,
            topColor: SimaiAstroSimpleColors.tapPinkTop,
            sideColor: SimaiAstroSimpleColors.tapPinkSide,
            bottomColor: SimaiAstroSimpleColors.tapPinkBottom,
            bevelColor: SimaiAstroSimpleColors.tapPinkBevel,
            rimTop: SimaiAstroSimpleColors.tapPinkRimTop,
            rimSide: SimaiAstroSimpleColors.tapPinkRimSide,
            rimBottom: SimaiAstroSimpleColors.tapPinkRimBottom,
            noteScale: noteScale,
          );
        }
        return;
      case 'tap_each':
        if (arcade) {
          _drawArcadeTapBody(
            canvas,
            center,
            SimaiColors.tapEach,
            SimaiVisualTokens.colorSimultaneousGradientStart,
            SimaiVisualTokens.colorSimultaneousGradientEnd,
            noteScale,
          );
        } else if (bar) {
          _drawBarTapBody(
            canvas,
            center,
            SimaiModernNoteColors.eachLight,
            SimaiModernNoteColors.eachMid,
            SimaiModernNoteColors.eachDeep,
            noteScale,
          );
        } else {
          _drawSimpleTapBody(
            canvas,
            center,
            topColor: SimaiAstroSimpleColors.tapEachTop,
            sideColor: SimaiAstroSimpleColors.tapEachSide,
            bottomColor: SimaiAstroSimpleColors.tapEachBottom,
            bevelColor: SimaiAstroSimpleColors.tapEachBevel,
            rimTop: SimaiAstroSimpleColors.tapEachRimTop,
            rimSide: SimaiAstroSimpleColors.tapEachRimSide,
            rimBottom: SimaiAstroSimpleColors.tapEachRimBottom,
            noteScale: noteScale,
          );
        }
        return;
      case 'tap_break':
        if (arcade) {
          _drawArcadeTapBody(
            canvas,
            center,
            SimaiColors.tapBreak,
            SimaiVisualTokens.colorBreakGradientStart,
            SimaiVisualTokens.colorBreakGradientEnd,
            noteScale,
          );
        } else if (bar) {
          _drawBarTapBody(
            canvas,
            center,
            SimaiModernNoteColors.breakLight,
            SimaiModernNoteColors.breakMid,
            SimaiModernNoteColors.breakDeep,
            noteScale,
          );
        } else {
          _drawSimpleTapBody(
            canvas,
            center,
            topColor: SimaiAstroSimpleColors.tapBreakTop,
            sideColor: SimaiAstroSimpleColors.tapBreakSide,
            bottomColor: SimaiAstroSimpleColors.tapBreakBottom,
            bevelColor: SimaiAstroSimpleColors.tapBreakBevel,
            rimTop: SimaiAstroSimpleColors.tapBreakRimTop,
            rimSide: SimaiAstroSimpleColors.tapBreakRimSide,
            rimBottom: SimaiAstroSimpleColors.tapBreakRimBottom,
            noteScale: noteScale,
          );
        }
        return;
      case 'star_normal':
        _drawStarEntry(canvas, center, SimaiColors.slideNormal, noteScale, slideStyle);
        return;
      case 'star_each':
        _drawStarEntry(canvas, center, SimaiColors.slideEach, noteScale, slideStyle);
        return;
      case 'star_break':
        _drawStarEntry(canvas, center, SimaiColors.slideBreak, noteScale, slideStyle);
        return;
      case 'star_tap_normal':
        _drawStarEntry(canvas, center, SimaiColors.tapNormal, noteScale, slideStyle);
        return;
      case 'star_tap_each':
        _drawStarEntry(canvas, center, SimaiColors.tapEach, noteScale, slideStyle);
        return;
      case 'star_tap_break':
        _drawStarEntry(canvas, center, SimaiColors.tapBreak, noteScale, slideStyle);
        return;
      // TOUCH 与 SLIDE 滑条箭头统一使用经典（机台）样式，不受音符样式设置影响。
      case 'touch_normal':
        _drawTouchPetalBody(
          canvas,
          center,
          SimaiVisualTokens.colorTouchCyan,
          255,
          noteScale,
          gradientStart: SimaiVisualTokens.colorTouchCyan,
          gradientEnd: SimaiVisualTokens.colorTouchBlue,
          bakeShadow: true,
          arcadeOutline: true,
        );
        return;
      case 'touch_each':
        _drawTouchPetalBody(
          canvas,
          center,
          const Color(0xFFFFFF00),
          255,
          noteScale,
          gradientStart: const Color(0xFFFFFF00),
          gradientEnd: SimaiVisualTokens.colorSimultaneousGold,
          bakeShadow: true,
          arcadeOutline: true,
        );
        return;
      case 'touch_break':
        _drawTouchPetalBody(
          canvas,
          center,
          SimaiColors.touchBreak,
          255,
          noteScale,
          gradientStart: SimaiVisualTokens.colorBreakGradientStart,
          gradientEnd: SimaiVisualTokens.colorBreakGradientEnd,
          bakeShadow: true,
          arcadeOutline: true,
        );
        return;
      case 'touch_multi':
        _drawTouchMultiPetalBody(
          canvas,
          center,
          noteScale,
          arcadeOutline: true,
        );
        return;
      case 'hit_glow':
        _drawHitGlowBody(canvas, center, noteScale);
        return;
      case 'hit_hex_ring':
        _drawHitHexRingBody(canvas, center, noteScale);
        return;
      case 'hit_starburst':
        _drawHitStarburstBody(canvas, center, noteScale);
        return;
      case 'hit_sparkle':
        _drawHitSparkleBody(canvas, center, noteScale);
        return;
      case 'hit_core_flash':
        _drawHitCoreFlashBody(canvas, center, noteScale);
        return;
      case 'slide_arrow':
        _drawArcadeSlideArrowBody(
          canvas,
          center,
          noteScale,
          isBreakDualColor: false,
        );
        return;
      case 'slide_arrow_break':
        _drawArcadeSlideArrowBody(
          canvas,
          center,
          noteScale,
          isBreakDualColor: true,
        );
        return;
      case 'touch_center':
        _drawTouchCenterBody(canvas, center, noteScale);
        return;
    }
  }

  void _drawStarEntry(
    Canvas canvas,
    Offset center,
    Color color,
    double noteScale,
    SimaiNoteStyle slideStyle,
  ) {
    if (slideStyle == SimaiNoteStyle.arcade) {
      _drawArcadeStarBody(canvas, center, color, noteScale);
    } else {
      _drawAstroSimpleStarBody(canvas, center, color, noteScale);
    }
  }

  // --- 图集离屏预烘焙绘制函数 ---

  /// 官方机台风格 Tap（借鉴 LXNS `NoteRenderer`：四象限方向渐变、黑白双描边、按比例中心点）。
  void _drawArcadeTapBody(
    Canvas canvas,
    Offset position,
    Color baseColor,
    Color gradStart,
    Color gradEnd,
    double noteScale,
  ) {
    final double outerRadius = NoteGeometry.tapStarHoldRadius * noteScale;
    final double innerRadius = outerRadius * SimaiVisualTokens.tapInnerRingRatio;
    final double strokeW = 2.0 * noteScale;
    final Color lightColor = Color.lerp(
      gradStart,
      Colors.white,
      SimaiVisualTokens.noteLightenRatio,
    )!;
    final double midR = (innerRadius + outerRadius) * 0.5;
    final Rect outerRect = Rect.fromCircle(
      center: position,
      radius: outerRadius,
    );
    final Rect innerRect = Rect.fromCircle(
      center: position,
      radius: innerRadius,
    );

    final Paint sectorPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (int i = 0; i < 4; i++) {
      final double sectorStart = i * (math.pi / 2);
      final double sectorEnd = sectorStart + (math.pi / 2);
      final Offset p0 =
          position +
          Offset(math.cos(sectorStart) * midR, math.sin(sectorStart) * midR);
      final Offset p1 =
          position +
          Offset(math.cos(sectorEnd) * midR, math.sin(sectorEnd) * midR);
      sectorPaint.shader = ui.Gradient.linear(p0, p1, [lightColor, gradEnd]);
      final Path sectorPath = Path()
        ..arcTo(outerRect, sectorStart, math.pi / 2, false)
        ..arcTo(innerRect, sectorEnd, -math.pi / 2, false)
        ..close();
      canvas.drawPath(sectorPath, sectorPaint);
    }

    final Paint blackStroke = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..isAntiAlias = true;
    canvas.drawCircle(position, outerRadius + strokeW, blackStroke);
    final double innerBlackR = innerRadius - strokeW;
    if (innerBlackR > 0) {
      canvas.drawCircle(position, innerBlackR, blackStroke);
    }

    final Paint whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..isAntiAlias = true;
    canvas.drawCircle(position, outerRadius, whiteStroke);
    canvas.drawCircle(position, innerRadius, whiteStroke);

    final Paint dotPaint = Paint()
      ..color = baseColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(position, outerRadius * 0.15, dotPaint);
  }

  /// 参考 AstroDX `Design/Sample Skin` 的简洁风格 Tap：
  /// 顶底高光与左右深色的宝石环面渐变、内外缘立体倒角阴影、外圈「白-彩-白」三层光环与纯净镂空中心。
  void _drawSimpleTapBody(
    Canvas canvas,
    Offset position, {
    required Color topColor,
    required Color sideColor,
    required Color bottomColor,
    required Color bevelColor,
    required Color rimTop,
    required Color rimSide,
    required Color rimBottom,
    required double noteScale,
  }) {
    final double outerRadius = NoteGeometry.tapStarHoldRadius * noteScale;
    final double innerWhiteR = outerRadius * 0.50;
    final double bodyInnerR = outerRadius * 0.525;
    final double bodyOuterR = outerRadius * 0.89;
    final double haloMidR = (bodyOuterR + outerRadius) * 0.5;
    final double haloBandW = outerRadius - bodyOuterR;
    final double innerStrokeW = outerRadius * 0.048;

    final Path shadowRing = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: position, radius: outerRadius))
      ..addOval(Rect.fromCircle(center: position, radius: innerWhiteR));

    // 预烘焙内外双向柔影，还原 AstroDX 浮雕通透感。
    canvas.drawPath(
      shadowRing,
      Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xBA000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3.6 * noteScale)
        ..isAntiAlias = true,
    );

    final Path bodyRing = Path()
      ..fillType = PathFillType.evenOdd
      ..addOval(Rect.fromCircle(center: position, radius: bodyOuterR))
      ..addOval(Rect.fromCircle(center: position, radius: bodyInnerR));

    // 角度扫掠宝石色：左右深饱和、顶底柔亮。
    canvas.drawPath(
      bodyRing,
      Paint()
        ..style = PaintingStyle.fill
        ..isAntiAlias = true
        ..shader = ui.Gradient.sweep(
          position,
          [sideColor, bottomColor, sideColor, topColor, sideColor],
          const [0.0, 0.25, 0.50, 0.75, 1.0],
        ),
    );

    // 内外缘圆管立体倒角阴影。
    canvas.drawPath(
      bodyRing,
      Paint()
        ..style = PaintingStyle.fill
        ..isAntiAlias = true
        ..shader = ui.Gradient.radial(
          position,
          bodyOuterR,
          [
            bevelColor.withAlpha(215),
            bevelColor.withAlpha(0),
            bevelColor.withAlpha(0),
            bevelColor.withAlpha(225),
          ],
          const [0.59, 0.70, 0.88, 1.0],
        ),
    );

    // 内孔纯净白描边。
    canvas.drawCircle(
      position,
      innerWhiteR,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = innerStrokeW
        ..isAntiAlias = true,
    );

    // 外环「白-彩-白」三层标志性边框：先铺满白环，再在正中压入彩色细线。
    canvas.drawCircle(
      position,
      haloMidR,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = haloBandW
        ..isAntiAlias = true,
    );
    canvas.drawCircle(
      position,
      haloMidR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = haloBandW * 0.34
        ..isAntiAlias = true
        ..shader = ui.Gradient.linear(
          position + Offset(0, -outerRadius),
          position + Offset(0, outerRadius),
          [rimTop, rimSide, rimBottom],
          const [0.0, 0.5, 1.0],
        ),
    );
  }

  /// 舞萌 DX「条形（バー）」风格 Tap：本地坐标 +X 为径向、±Y 为切向，旋转 drawAngle 后精准贴合判定环切线。
  void _drawBarTapBody(
    Canvas canvas,
    Offset position,
    Color lightColor,
    Color midColor,
    Color deepColor,
    double noteScale,
  ) {
    final double outerRadius = NoteGeometry.tapStarHoldRadius * noteScale;
    final double radialThickness = outerRadius * 0.66;
    final double tangentLength = outerRadius * 1.96;
    final double cornerR = radialThickness * 0.46;
    final double strokeW = 2.0 * noteScale;

    final RRect outerBar = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: position,
        width: radialThickness,
        height: tangentLength,
      ),
      Radius.circular(cornerR),
    );

    canvas.drawRRect(
      outerBar,
      Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0x70000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 2.5 * noteScale)
        ..isAntiAlias = true,
    );

    final Paint bodyPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..shader = ui.Gradient.linear(
        position + Offset(-radialThickness * 0.5, 0),
        position + Offset(radialThickness * 0.5, 0),
        [deepColor, lightColor, midColor, deepColor],
        const [0.0, 0.30, 0.70, 1.0],
      );
    canvas.drawRRect(outerBar, bodyPaint);

    // 中央高亮白条带，提升高速下落时的判定面清晰度。
    final RRect centerStripe = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: position,
        width: radialThickness * 0.24,
        height: tangentLength * 0.72,
      ),
      Radius.circular(radialThickness * 0.12),
    );
    canvas.drawRRect(
      centerStripe,
      Paint()
        ..style = PaintingStyle.fill
        ..color = Colors.white.withValues(alpha: 0.72)
        ..isAntiAlias = true,
    );

    canvas.drawRRect(
      outerBar.inflate(strokeW * 0.7),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW * 0.75
        ..color = const Color(0xCC000000)
        ..isAntiAlias = true,
    );
    canvas.drawRRect(
      outerBar,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeW
        ..color = Colors.white
        ..isAntiAlias = true,
    );
  }

  /// 官方机台风格五角星（借鉴 LXNS `SlideRenderer.drawStar`：0.55 内孔比例、黑底描边、白线与中心点）。
  void _drawArcadeStarBody(
    Canvas canvas,
    Offset position,
    Color color,
    double noteScale,
  ) {
    final double radius = NoteGeometry.tapStarHoldRadius * noteScale;
    const double innerHoleRatio = 0.55;
    final double strokeW = 2.0 * noteScale;
    final Path outerPath = NoteUtils.createStarPath(radius);
    final Path innerPath = NoteUtils.createStarPath(radius * innerHoleRatio);

    canvas.save();
    canvas.translate(position.dx, position.dy);

    final Paint blackStroke = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW * 3
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(outerPath, blackStroke);
    canvas.drawPath(innerPath, blackStroke);

    final Paint fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final Path combinedPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(outerPath, Offset.zero)
      ..addPath(innerPath, Offset.zero);
    canvas.drawPath(combinedPath, fillPaint);

    final Paint whiteStroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeW
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.drawPath(outerPath, whiteStroke);
    canvas.drawPath(innerPath, whiteStroke);

    canvas.drawCircle(Offset.zero, radius * 0.15, fillPaint);
    canvas.restore();
  }

  /// 参照 AstroDX `Design/Skinnable Elements 1.1_STAR*.ai` 的简洁风格五角星：
  /// 烘焙入图集时旋转 `+π/2` 朝右，与运行时滑星朝向约定保持一致。
  void _drawAstroSimpleStarBody(
    Canvas canvas,
    Offset position,
    Color color,
    double noteScale,
  ) {
    AstroSimpleStarPainter.paint(
      canvas,
      center: position,
      unitScale: AstroSimpleStarPainter.unitScaleForNoteScale(noteScale),
      variant: AstroSimpleStarPainter.variantForColor(color),
      rotation: math.pi / 2.0,
    );
  }

  void _drawTouchPetalBody(
    Canvas canvas,
    Offset center,
    Color color,
    int alpha,
    double noteScale, {
    Color? gradientStart,
    Color? gradientEnd,
    bool bakeShadow = false,
    bool arcadeOutline = false,
  }) {
    final double v = 40.0 * noteScale;
    final double cornerRadius = 8.0 * noteScale;
    final double innerCornerRadius = cornerRadius * 0.4;
    final double outlineWidth = (arcadeOutline ? 2.0 : 3.0) * noteScale;

    final Offset t = center + Offset(v, 0);
    final Offset l = center + Offset(0, -v);
    final Offset r = center + Offset(0, v);

    final Path outer = NoteUtils.roundedTrianglePath(t, l, r, cornerRadius);

    // 多押或街机风格 Touch 在图集构建期一次性预烘焙柔和外阴影，运行时不再逐帧调用 drawShadow。
    if (bakeShadow) {
      final Paint shadowPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0x80000000)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4.0 * noteScale)
        ..isAntiAlias = true;
      canvas.drawPath(outer, shadowPaint);
    }

    final Color g0 = gradientStart ?? color;
    final Color g1 = gradientEnd ?? Color.lerp(color, Colors.black, 0.35)!;

    final Paint fillPaint = Paint()
      ..style = PaintingStyle.fill
      ..isAntiAlias = true
      ..color = Colors.white.withAlpha(alpha)
      ..shader = ui.Gradient.linear(center, t, [g0, g1]);

    final Offset centroid = Offset(
      (t.dx + l.dx + r.dx) / 3,
      (t.dy + l.dy + r.dy) / 3,
    );
    final Offset innerTip = centroid + (t - centroid) * 0.4;
    final Offset innerLeft = centroid + (l - centroid) * 0.4;
    final Offset innerRight = centroid + (r - centroid) * 0.4;
    final Path inner = NoteUtils.roundedTrianglePath(
      innerTip,
      innerLeft,
      innerRight,
      innerCornerRadius,
    );

    if (arcadeOutline) {
      final Paint blackStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = outlineWidth * 3
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.black.withAlpha(alpha)
        ..isAntiAlias = true;
      canvas.drawPath(outer, blackStroke);
      canvas.drawPath(inner, blackStroke);
    }

    final Path fillPath = Path()
      ..fillType = PathFillType.evenOdd
      ..addPath(outer, Offset.zero)
      ..addPath(inner, Offset.zero);

    canvas.drawPath(fillPath, fillPaint);

    final Paint strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineWidth
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white.withAlpha(alpha)
      ..isAntiAlias = true;

    canvas.drawPath(outer, strokePaint);
    canvas.drawPath(inner, strokePaint);
  }

  /// 预烘焙黄色多押 Touch 花瓣（统一经典机台风格：柔和外阴影、黑底白描边与金黄渐变）。
  void _drawTouchMultiPetalBody(
    Canvas canvas,
    Offset center,
    double noteScale, {
    bool arcadeOutline = true,
  }) {
    _drawTouchPetalBody(
      canvas,
      center,
      const Color(0xFFFFFF00),
      255,
      noteScale,
      gradientStart: const Color(0xFFFFFF00),
      gradientEnd: const Color(0xFFFFD700),
      bakeShadow: true,
      arcadeOutline: arcadeOutline,
    );
  }

  /// 预烘焙白色径向柔光 + 亮环打击特效（高斯模糊仅在此处烘焙一次，运行时靠染色合批）。
  void _drawHitGlowBody(Canvas canvas, Offset center, double noteScale) {
    final double r = hitGlowBakedRadius * noteScale;
    final double glowStroke = r * 0.44;
    final double ringStroke = r * 0.22;
    final double highlightStroke = (r * 0.06).clamp(1.0, 4.0 * noteScale);

    final Paint glowPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = glowStroke
      ..color = Colors.white.withAlpha(115)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25);

    final Paint ringPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = ringStroke
      ..color = Colors.white.withAlpha(235);

    final Paint highlightPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = highlightStroke
      ..color = Colors.white.withAlpha(195);

    canvas.drawCircle(center, r, glowPaint);
    canvas.drawCircle(center, r, ringPaint);
    canvas.drawCircle(center, r - ringStroke * 0.32, highlightPaint);
  }

  /// 预烘焙纯白正六边形冲击波（外柔光 + 锐利主框 + 内细亮框）。
  void _drawHitHexRingBody(Canvas canvas, Offset center, double noteScale) {
    final double r = hitHexRingBakedRadius * noteScale;
    Path buildHex(double radius) {
      final path = Path();
      for (int i = 0; i < 6; i++) {
        final double angle = -math.pi / 2 + i * math.pi / 3;
        final Offset pt =
            center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      return path;
    }

    final Path outerHex = buildHex(r);
    final Path innerHex = buildHex(r * 0.86);

    final Paint glowPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.miter
      ..strokeWidth = r * 0.38
      ..color = Colors.white.withAlpha(110)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.22);

    final Paint ringPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.miter
      ..strokeWidth = r * 0.17
      ..color = Colors.white.withAlpha(240);

    final Paint highlightPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.miter
      ..strokeWidth = (r * 0.065).clamp(1.0, 3.5 * noteScale)
      ..color = Colors.white.withAlpha(210);

    canvas.drawPath(outerHex, glowPaint);
    canvas.drawPath(outerHex, ringPaint);
    canvas.drawPath(innerHex, highlightPaint);
  }

  /// 预烘焙纯白八向菱形星芒爆裂（4 主芒 + 4 次芒 + 中心辉光核）。
  void _drawHitStarburstBody(Canvas canvas, Offset center, double noteScale) {
    final double r = hitStarburstBakedRadius * noteScale;
    final Paint ambientPaint = Paint()
      ..isAntiAlias = true
      ..shader = ui.Gradient.radial(
        center,
        r * 0.62,
        [Colors.white.withAlpha(175), Colors.white.withAlpha(0)],
      );
    canvas.drawCircle(center, r * 0.62, ambientPaint);

    final Path raysPath = Path();
    void addRay(double angle, double tipLength, double waistWidth) {
      final double ca = math.cos(angle);
      final double sa = math.sin(angle);
      final double px = -sa;
      final double py = ca;
      final Offset tip = center + Offset(ca * tipLength, sa * tipLength);
      final Offset baseA = center + Offset(px * waistWidth, py * waistWidth);
      final Offset baseB = center - Offset(px * waistWidth, py * waistWidth);
      final Offset inner = center - Offset(ca * waistWidth, sa * waistWidth);
      raysPath
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(baseA.dx, baseA.dy)
        ..lineTo(inner.dx, inner.dy)
        ..lineTo(baseB.dx, baseB.dy)
        ..close();
    }

    for (int i = 0; i < 4; i++) {
      final double primaryAngle = i * math.pi / 2;
      addRay(primaryAngle, r * 1.18, r * 0.14);
      addRay(primaryAngle + math.pi / 4, r * 0.78, r * 0.10);
    }

    final Paint haloPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = Colors.white.withAlpha(125)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.12);

    final Paint fillPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = Colors.white.withAlpha(245);

    canvas.drawPath(raysPath, haloPaint);
    canvas.drawPath(raysPath, fillPaint);

    final double coreR = r * 0.24;
    final Path coreDiamond = Path()
      ..moveTo(center.dx, center.dy - coreR)
      ..lineTo(center.dx + coreR, center.dy)
      ..lineTo(center.dx, center.dy + coreR)
      ..lineTo(center.dx - coreR, center.dy)
      ..close();
    canvas.drawPath(
      coreDiamond,
      Paint()
        ..isAntiAlias = true
        ..color = Colors.white,
    );
  }

  /// 预烘焙纯白凹边四角星屑粒子。
  void _drawHitSparkleBody(Canvas canvas, Offset center, double noteScale) {
    final double r = hitSparkleBakedRadius * noteScale;
    final double c = r * 0.24;
    final Path starPath = Path()..moveTo(center.dx, center.dy - r);
    for (int i = 0; i < 4; i++) {
      final double cornerAngle = -math.pi / 2 + i * math.pi / 2 + math.pi / 4;
      final double nextTipAngle = -math.pi / 2 + (i + 1) * math.pi / 2;
      final Offset ctrl =
          center +
          Offset(math.cos(cornerAngle) * c, math.sin(cornerAngle) * c);
      final Offset nextTip =
          center +
          Offset(math.cos(nextTipAngle) * r, math.sin(nextTipAngle) * r);
      starPath.quadraticBezierTo(ctrl.dx, ctrl.dy, nextTip.dx, nextTip.dy);
    }
    starPath.close();

    final Paint haloPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = Colors.white.withAlpha(140)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.24);

    final Paint fillPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.fill
      ..color = Colors.white;

    canvas.drawPath(starPath, haloPaint);
    canvas.drawPath(starPath, fillPaint);
  }

  /// 预烘焙纯白瞬时核心爆闪与内亮环。
  void _drawHitCoreFlashBody(Canvas canvas, Offset center, double noteScale) {
    final double r = hitCoreFlashBakedRadius * noteScale;
    final Paint flashPaint = Paint()
      ..isAntiAlias = true
      ..shader = ui.Gradient.radial(
        center,
        r,
        [
          Colors.white,
          Colors.white.withAlpha(210),
          Colors.white.withAlpha(75),
          Colors.white.withAlpha(0),
        ],
        const [0.0, 0.35, 0.72, 1.0],
      );
    canvas.drawCircle(center, r, flashPaint);

    final Paint innerRingPaint = Paint()
      ..isAntiAlias = true
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.10
      ..color = Colors.white.withAlpha(220);
    canvas.drawCircle(center, r * 0.62, innerRingPaint);
  }

  /// 官方机台风格 V 形角平分线滑星箭头（借鉴 LXNS `SlideRenderer.buildArrowPaths`：带阴影、黑边与绝赞双色）。
  void _drawArcadeSlideArrowBody(
    Canvas canvas,
    Offset center,
    double noteScale, {
    required bool isBreakDualColor,
  }) {
    final s = noteScale * slideArrowBakeScale;
    const arrowHeight = 44.6;
    const arrowWidth = 12.2;
    const lineWidth = 16.6;
    const centerShiftX = 9.5;
    const shadowShift = 5.0;

    final x1 = (-arrowWidth / 2 + centerShiftX) * s;
    final y1 = (-arrowHeight / 2) * s;
    final x2 = (arrowWidth / 2 + centerShiftX) * s;
    const y2 = 0.0;
    final x3 = (-arrowWidth / 2 + centerShiftX) * s;
    final y3 = (arrowHeight / 2) * s;

    double hypot(double dx, double dy) => math.sqrt(dx * dx + dy * dy);
    final dx1 = x1 - x2;
    final dy1 = y1 - y2;
    final dx2 = x3 - x2;
    final dy2 = y3 - y2;
    final len1 = hypot(dx1, dy1);
    final len2 = hypot(dx2, dy2);
    if (len1 == 0 || len2 == 0) return;

    final cosAngle = ((dx1 * dx2 + dy1 * dy2) / (len1 * len2)).clamp(-1.0, 1.0);
    final sinHalf = math.sqrt((1.0 - cosAngle) / 2.0);
    if (sinHalf <= 0.001) return;

    final midX = (x1 + x3) * 0.5;
    final midY = (y1 + y3) * 0.5;
    final bLen = hypot(midX - x2, midY - y2);
    if (bLen == 0) return;
    final edgeLen = (lineWidth * s) / sinHalf;
    final bx = x2 + ((midX - x2) / bLen) * edgeLen;
    final by = y2 + ((midY - y2) / bLen) * edgeLen;
    final bx3 = bx + x3 - x2;
    final by3 = by + y3 - y2;
    final bx1 = bx + x1 - x2;
    final by1 = by + y1 - y2;

    final mainPath = Path()
      ..moveTo(x2, y2)
      ..lineTo(x3, y3)
      ..lineTo(bx3, by3)
      ..lineTo(bx, by)
      ..lineTo(bx1, by1)
      ..lineTo(x1, y1)
      ..close();

    canvas.save();
    canvas.translate(center.dx, center.dy);

    // 反向投影
    canvas.save();
    canvas.translate(-shadowShift * s, 0.0);
    canvas.drawPath(
      mainPath,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.fill
        ..color = const Color(0x66000000),
    );
    canvas.restore();

    if (isBreakDualColor) {
      // 绝赞滑星右橙左黄双色，先铺整箭橙色再覆盖左半明黄避免拼接缝。
      canvas.drawPath(
        mainPath,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.fill
          ..color = SimaiVisualTokens.colorSlideArrowRight,
      );
      final leftHalf = Path()
        ..moveTo(x2, y2)
        ..lineTo(bx, by)
        ..lineTo(bx3, by3)
        ..lineTo(x3, y3)
        ..close();
      canvas.drawPath(
        leftHalf,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.fill
          ..color = SimaiVisualTokens.colorSlideSimultaneous,
      );
    } else {
      // 常规与双押箭头的填充留纯白，运行时由 BlendMode.modulate 上青/黄色。
      canvas.drawPath(
        mainPath,
        Paint()
          ..isAntiAlias = true
          ..style = PaintingStyle.fill
          ..color = Colors.white,
      );
    }

    canvas.drawPath(
      mainPath,
      Paint()
        ..isAntiAlias = true
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * s
        ..strokeJoin = StrokeJoin.miter
        ..color = Colors.black,
    );
    canvas.restore();
  }

  /// 预烘焙白色 Touch 中心圆点（运行时按单/多押配色合批绘制外描边与内实心圆）。
  void _drawTouchCenterBody(Canvas canvas, Offset center, double noteScale) {
    final Paint paint = Paint()
      ..isAntiAlias = true
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, touchCenterBakedRadius * noteScale, paint);
  }
}
