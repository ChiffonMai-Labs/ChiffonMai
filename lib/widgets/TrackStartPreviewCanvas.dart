import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../service/Collection/SubMonitorPresetStore.dart';
import '../service/Collection/TrackStartPresetStore.dart';
import '../service/System/AppFontService.dart';
import '../utils/CoverUtil.dart';

// 复用副屏底板上的英文难度标。按各自底色选取反差最大的通道，
// 仅取亮字，避免将副屏箭头和底纹一起带入主屏。
const _difficultyMarks = {
  SubMonitorChartDifficulty.basic: (
    src: Rect.fromLTWH(16, 40, 150, 45), channel: 0, edge: 172.0,
    glow: Color(0xFF237E0B),
  ),
  SubMonitorChartDifficulty.advanced: (
    src: Rect.fromLTWH(15, 40, 269, 45), channel: 2, edge: 148.0,
    glow: Color(0xFFB36000),
  ),
  SubMonitorChartDifficulty.expert: (
    src: Rect.fromLTWH(17, 40, 184, 45), channel: 1, edge: 171.0,
    glow: Color(0xFFB31236),
  ),
  SubMonitorChartDifficulty.master: (
    src: Rect.fromLTWH(17, 40, 198, 45), channel: 1, edge: 165.0,
    glow: Color(0xFF601489),
  ),
};

String _difficultyAsset(SubMonitorChartDifficulty diff) =>
    diff != SubMonitorChartDifficulty.utage
        ? 'assets/submonitor/UI_UPE_MBase_${diff.assetPrefix}.webp'
        : 'assets/trackstart/UI_TST_Diff_${diff.assetPrefix}_EN.png';

final _marksByPath = {
  for (final entry in _difficultyMarks.entries)
    _difficultyAsset(entry.key): entry.value,
};

/// 加载并缓存主屏 Track Start 渲染所需的所有官方贴图、曲绘与动态图。
class TrackStartAssetCache {
  TrackStartAssetCache._();
  static final TrackStartAssetCache instance = TrackStartAssetCache._();

  static String memCacheKey(String slot, Uint8List bytes) =>
      'ts_mem:$slot:${bytes.length}:${identityHashCode(bytes)}';

  final Map<String, ui.Image> _cache = {};
  final Map<String, Future<ui.Image?>> _inFlight = {};

  ui.Image? getSync(String key) => _cache[key];

  // Re:MASTER 的紫色渐变和白边都在底板里，沿白边外沿裁取，保留字内原色。
  void _drawReMasterMark(Canvas canvas, ui.Image source) {
    canvas.translate(-14, -38);
    final outline = Path()
      ..moveTo(17, 45)
      ..quadraticBezierTo(17, 41, 21, 41)
      ..lineTo(33, 41)
      ..quadraticBezierTo(47, 41, 50, 56)
      ..quadraticBezierTo(63, 44, 76, 57)
      ..quadraticBezierTo(77, 49, 92, 52)
      ..lineTo(92, 45)
      ..quadraticBezierTo(92, 41, 96, 41)
      ..lineTo(130, 41)
      ..quadraticBezierTo(134, 41, 134, 45)
      ..lineTo(134, 66)
      ..lineTo(142, 42)
      ..lineTo(160, 42)
      ..lineTo(166, 59)
      ..quadraticBezierTo(168, 34, 196, 43)
      ..lineTo(200, 41)
      ..lineTo(272, 41)
      ..quadraticBezierTo(295, 43, 285, 65)
      ..lineTo(291, 80)
      ..quadraticBezierTo(291, 84, 287, 84)
      ..lineTo(229, 84)
      ..lineTo(226, 81)
      ..lineTo(226, 57)
      ..lineTo(221, 57)
      ..lineTo(221, 81)
      ..lineTo(218, 84)
      ..lineTo(207, 84)
      ..lineTo(204, 81)
      ..lineTo(204, 57)
      ..lineTo(196, 57)
      ..quadraticBezierTo(209, 87, 178, 84)
      ..lineTo(157, 84)
      ..lineTo(153, 76)
      ..lineTo(149, 76)
      ..lineTo(145, 84)
      ..lineTo(80, 84)
      ..lineTo(76, 78)
      ..quadraticBezierTo(63, 89, 52, 81)
      ..lineTo(48, 84)
      ..lineTo(20, 84)
      ..lineTo(17, 81)
      ..close();
    canvas.drawPath(
      outline,
      Paint()
        ..color = const Color(0xB07420B9)
        ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 2.0),
    );
    canvas.clipPath(outline);
    canvas.drawImage(source, Offset.zero, Paint());
  }

  // 先按原尺寸取字，再随画布缩放。避免小尺寸预览先采样底色而丢失笔画。
  Future<ui.Image> _prepareAsset(String path, ui.Image source) async {
    final mark = _marksByPath[path];
    if (mark == null &&
        path != _difficultyAsset(SubMonitorChartDifficulty.remaster)) {
      return source;
    }

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final dst = Offset.zero & (mark?.src.size ?? const Size(280, 49));
    if (mark == null) {
      _drawReMasterMark(canvas, source);
    } else {
      _drawLightMark(canvas, source, mark, dst);
    }
    final picture = recorder.endRecording();
    try {
      return await picture.toImage(dst.width.toInt(), dst.height.toInt());
    } finally {
      picture.dispose();
      source.dispose();
    }
  }

  void _drawLightMark(
    Canvas canvas,
    ui.Image source,
    ({Rect src, int channel, double edge, Color glow}) mark,
    Rect dst,
  ) {
    // 将亮度转为字形透明度。先绘制同形的柔边，再绘制白字。
    void drawMark(Color color, {bool glow = false}) {
      final filter = ColorFilter.matrix([
        0, 0, 0, 0, color.r * 255,
        0, 0, 0, 0, color.g * 255,
        0, 0, 0, 0, color.b * 255,
        for (var c = 0; c < 3; c++) c == mark.channel ? 6 : 0,
        0, -6 * mark.edge,
      ]);
      final paint = Paint()
        ..filterQuality = FilterQuality.none
        ..colorFilter = filter;
      if (glow) {
        paint.imageFilter = ui.ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5);
      }
      canvas.drawImageRect(source, mark.src, dst, paint);
    }

    drawMark(mark.glow, glow: true);
    drawMark(Colors.white);
  }

  Future<ui.Image?> loadAsset(String assetPath) {
    final existing = _cache[assetPath];
    if (existing != null) return Future<ui.Image?>.value(existing);
    return _inFlight.putIfAbsent(assetPath, () async {
      try {
        final data = await rootBundle.load(assetPath);
        final img = await _decodeBytes(data.buffer.asUint8List());
        if (img == null) return null;
        return _cache[assetPath] = await _prepareAsset(assetPath, img);
      } catch (e) {
        debugPrint('TrackStart asset load failed ($assetPath): $e');
        return null;
      } finally {
        _inFlight.remove(assetPath);
      }
    });
  }

  Future<ui.Image?> loadProvider(String cacheKey, ImageProvider provider) {
    final existing = _cache[cacheKey];
    if (existing != null) return Future<ui.Image?>.value(existing);
    return _inFlight.putIfAbsent(cacheKey, () async {
      final completer = Completer<ui.Image?>();
      final stream = provider.resolve(ImageConfiguration.empty);
      late ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          stream.removeListener(listener);
          _cache[cacheKey] = info.image;
          if (!completer.isCompleted) completer.complete(info.image);
        },
        onError: (err, _) {
          stream.removeListener(listener);
          debugPrint('TrackStart image load failed ($cacheKey): $err');
          if (!completer.isCompleted) completer.complete(null);
        },
      );
      stream.addListener(listener);
      try {
        return await completer.future.timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            stream.removeListener(listener);
            return null;
          },
        );
      } finally {
        _inFlight.remove(cacheKey);
      }
    });
  }

  Future<ui.Image?> loadMemory(String cacheKey, Uint8List bytes) {
    final existing = _cache[cacheKey];
    if (existing != null) return Future<ui.Image?>.value(existing);
    return _inFlight.putIfAbsent(cacheKey, () async {
      final img = await _decodeBytes(bytes);
      if (img != null) {
        _cache[cacheKey] = img;
      }
      _inFlight.remove(cacheKey);
      return img;
    });
  }

  static Future<ui.Image?> _decodeBytes(Uint8List bytes) async {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, completer.complete);
    return completer.future;
  }

  static String? mascotAssetPath(TrackStartMascot mascot) => switch (mascot) {
        TrackStartMascot.derakkumaWalk =>
          'assets/trackstart/mascot_derakkuma_walk.png',
        TrackStartMascot.derakkumaStar =>
          'assets/trackstart/UI_CMN_BG_kuma.png',
        TrackStartMascot.derakkumaFront => 'assets/trackstart/derakkuma.webp',
        TrackStartMascot.happychan =>
          'assets/trackstart/UI_MSS_MBase_RANDOM_happychan_01.png',
        TrackStartMascot.none => null,
      };

  static Set<String> requiredAssets(TrackStartConfig config) {
    final isCn = config.uiLanguage == SubMonitorUiLanguage.cn;
    final effectiveDiff = config.chartType == SubMonitorChartType.utage
        ? SubMonitorChartDifficulty.utage
        : config.difficulty;
    final p = effectiveDiff.assetPrefix;

    final paths = <String>{
      'assets/trackstart/UI_TST_MBase_Bar.png',
      'assets/trackstart/UI_TST_MBase_Box_01.png',
      'assets/trackstart/UI_TST_MBase_Box_02.png',
      'assets/trackstart/UI_TST_MBase_$p.png',
      'assets/trackstart/UI_TST_MBase_LV_$p.png',
      if (effectiveDiff != SubMonitorChartDifficulty.utage)
        'assets/trackstart/UI_TST_MBase_${p}_Tab.png',
      'assets/trackstart/UI_MSS_DXScore_Star_01.png',
      'assets/trackstart/UI_MSS_DXScore_Star_02.png',
      'assets/trackstart/UI_MSS_DXScore_Star_03.png',
      'assets/trackstart/UI_MSS_MBase_Icon_Blank.png',
      'assets/submonitor/UI_CMN_Num_26p.png',
      'assets/trackstart/UI_TST_Text_Track_EN.png',
      'assets/trackstart/UI_TST_Text_Track_Slash.png',
      if (config.clearBadge.assetPath != null) config.clearBadge.assetPath!,
      if (config.syncBadge.assetPath != null) config.syncBadge.assetPath!,
      if (config.showScore) 'assets/gamrank/${config.rankAssetKey}.png',
      'assets/submonitor/UI_CMN_MusicLevel_${p}_14.png',
      if (isCn) ...[
        'assets/trackstart/UI_TST_Text_01.png',
        'assets/trackstart/UI_MSS_MBase_Text_DXscore.png',
        'assets/trackstart/UI_MSS_MBase_Text_NotesDesigner.png',
      ] else ...[
        _difficultyAsset(effectiveDiff),
        'assets/trackstart/UI_TST_Text_DXScore_EN.png',
        'assets/trackstart/UI_TST_Text_NotesDesigner_EN.png',
      ],
      if (config.chartType == SubMonitorChartType.utage) ...[
        'assets/submonitor/UI_TST_Infoicon_Utage.png',
        if (config.isUtageBuddy)
          isCn
              ? 'assets/submonitor/UI_TST_Infoicon_Utage_2P_CN.png'
              : 'assets/submonitor/UI_TST_Infoicon_Utage_2P.png',
      ] else if (config.chartType == SubMonitorChartType.deluxe)
        (isCn
            ? 'assets/trackstart/UI_TST_Infoicon_DeluxeMode.png'
            : 'assets/submonitor/UI_UPE_Infoicon_DeluxeMode.png')
      else
        (isCn
            ? 'assets/trackstart/UI_TST_Infoicon_StandardMode.png'
            : 'assets/submonitor/UI_UPE_Infoicon_StandardMode.png'),
      if (config.isLong) ...[
        'assets/submonitor/UI_CMN_Long_base_big.png',
        'assets/submonitor/UI_CMN_Long_text_big.png',
      ],
    };

    final lvTokens = _parseTrackLevelTokens(config.levelLabel, effectiveDiff);
    for (final d in lvTokens.digits) {
      paths.add('assets/submonitor/UI_CMN_MusicLevel_${p}_$d.png');
    }
    if (lvTokens.hasPlus) {
      paths.add('assets/submonitor/UI_CMN_MusicLevel_${p}_10.png');
    }
    if (lvTokens.hasQuestion) {
      paths.add('assets/submonitor/UI_CMN_MusicLevel_UTG_Question.png');
    }

    switch (config.theme) {
      case TrackStartTheme.deluxe:
        paths.addAll(const [
          'assets/trackstart/UI_TST_BG_Pat_01.png',
          'assets/trackstart/UI_CMN_BG_Cloud_main01.webp',
          'assets/trackstart/UI_CMN_BG_Cloud_main02.webp',
        ]);
        break;
      case TrackStartTheme.festival:
        paths.addAll(const [
          'assets/trackstart/UI_TST_BG_Pat_01.png',
          'assets/trackstart/UI_CMN_BG_MirrorBall_01.webp',
          'assets/trackstart/UI_CMN_BG_MirrorBall_Face_01.webp',
        ]);
        break;
      case TrackStartTheme.buddies:
        paths.addAll(const [
          'assets/trackstart/UI_RunBG_02.webp',
          'assets/trackstart/UI_CMN_BG_Cloud_main01.webp',
          'assets/trackstart/UI_CMN_BG_Cloud_main02.webp',
        ]);
        break;
      case TrackStartTheme.prism:
        paths.addAll(const [
          'assets/trackstart/Aurora_Base.webp',
          'assets/trackstart/UI_CMN_BG_Star_01.png',
          'assets/trackstart/UI_CMN_BG_Star_02.png',
        ]);
        break;
      case TrackStartTheme.universe:
        paths.addAll(const [
          'assets/trackstart/UI_CMN_BG_moon.webp',
          'assets/trackstart/UI_CMN_BG_niji.webp',
          'assets/trackstart/UI_CMN_BG_Star_01.png',
          'assets/trackstart/UI_CMN_BG_Star_02.png',
        ]);
        break;
      case TrackStartTheme.splash:
        paths.addAll(const [
          'assets/trackstart/UI_CMN_BG_Cloud_main01.webp',
          'assets/trackstart/UI_CMN_BG_Cloud_main02.webp',
        ]);
        break;
      case TrackStartTheme.utage:
        paths.addAll(const [
          'assets/trackstart/UI_UTG_BG_Base.webp',
          'assets/trackstart/UI_UTG_BG_Object_stage.webp',
        ]);
        break;
    }

    final mPath = mascotAssetPath(config.mascot);
    if (mPath != null) paths.add(mPath);

    return paths;
  }

  Future<void> preloadAll(
    TrackStartConfig config, {
    Uint8List? jacketBytes,
  }) async {
    final futures = <Future<ui.Image?>>[
      for (final p in requiredAssets(config)) loadAsset(p),
    ];

    if (jacketBytes != null) {
      futures.add(
        loadMemory(memCacheKey('jacket:${config.songId}', jacketBytes), jacketBytes),
      );
    } else if (config.songId != null && config.songId!.isNotEmpty) {
      final sid = config.songId!;
      futures.add(
        CoverUtil.resolveCoverProvider(sid).then(
          (provider) => loadProvider('jacket:$sid', provider),
        ),
      );
    }

    await Future.wait(futures);
  }
}

class TrackStartPreviewCanvas extends StatefulWidget {
  const TrackStartPreviewCanvas({
    super.key,
    required this.config,
    this.jacketBytes,
    this.borderRadius,
    this.fontFamily,
    this.maruFontFamily,
  });

  static double canvasWidthFor(TrackStartFrameAspect aspect) =>
      aspect == TrackStartFrameAspect.widescreen16x9 ? 1920.0 : 1080.0;

  static const double canvasHeight = 1080.0;

  /// 离屏渲染主屏 Track Start 为 PNG 字节流（纯圆模式保留 Alpha 透明通道）。
  static Future<Uint8List?> renderToPngBytes(
    TrackStartConfig config, {
    Uint8List? jacketBytes,
    String? fontFamily,
    String? maruFontFamily,
  }) async {
    final cache = TrackStartAssetCache.instance;
    await cache.preloadAll(config, jacketBytes: jacketBytes);

    final assets = <String, ui.Image?>{
      for (final p in TrackStartAssetCache.requiredAssets(config))
        p: cache.getSync(p),
    };
    ui.Image? jacket;
    if (jacketBytes != null) {
      jacket = cache.getSync(
        TrackStartAssetCache.memCacheKey('jacket:${config.songId}', jacketBytes),
      );
    } else if (config.songId != null && config.songId!.isNotEmpty) {
      jacket = cache.getSync('jacket:${config.songId}');
    }

    final width = canvasWidthFor(config.frameAspect);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(
      recorder,
      Rect.fromLTWH(0, 0, width, canvasHeight),
    );
    _TrackStartPainter(
      config: config,
      assets: assets,
      jacket: jacket,
      fontFamily: fontFamily,
      maruFontFamily: maruFontFamily,
    ).paint(canvas, Size(width, canvasHeight));

    final picture = recorder.endRecording();
    final image = await picture.toImage(width.round(), canvasHeight.round());
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  }

  final TrackStartConfig config;
  final Uint8List? jacketBytes;
  final BorderRadius? borderRadius;
  final String? fontFamily;
  final String? maruFontFamily;

  @override
  State<TrackStartPreviewCanvas> createState() =>
      _TrackStartPreviewCanvasState();
}

class _TrackStartPreviewCanvasState extends State<TrackStartPreviewCanvas> {
  int _loadGen = 0;
  ui.Image? _lastJacket;

  @override
  void initState() {
    super.initState();
    unawaited(_syncAssets());
  }

  @override
  void didUpdateWidget(covariant TrackStartPreviewCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config ||
        oldWidget.jacketBytes != widget.jacketBytes) {
      unawaited(_syncAssets());
    }
  }

  Future<void> _syncAssets() async {
    final gen = ++_loadGen;
    final cache = TrackStartAssetCache.instance;
    final cfg = widget.config;

    final pending = <Future<ui.Image?>>[
      for (final p in TrackStartAssetCache.requiredAssets(cfg))
        if (cache.getSync(p) == null) cache.loadAsset(p),
    ];

    if (pending.isNotEmpty) {
      await Future.wait(pending);
      if (mounted && gen == _loadGen) setState(() {});
    }

    if (widget.jacketBytes != null) {
      final key = TrackStartAssetCache.memCacheKey(
        'jacket:${cfg.songId}',
        widget.jacketBytes!,
      );
      if (cache.getSync(key) == null) {
        final img = await cache.loadMemory(key, widget.jacketBytes!);
        if (img != null && mounted && gen == _loadGen) {
          setState(() => _lastJacket = img);
        }
      }
    } else if (cfg.songId != null && cfg.songId!.isNotEmpty) {
      final sid = cfg.songId!;
      final cached = cache.getSync('jacket:$sid');
      if (cached != null) {
        _lastJacket = cached;
      } else {
        final provider = await CoverUtil.resolveCoverProvider(sid);
        final img = await cache.loadProvider('jacket:$sid', provider);
        if (img != null && mounted && gen == _loadGen) {
          setState(() => _lastJacket = img);
        }
      }
    } else {
      _lastJacket = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final cfg = widget.config;
    final cache = TrackStartAssetCache.instance;
    final width = TrackStartPreviewCanvas.canvasWidthFor(cfg.frameAspect);
    final aspect = width / TrackStartPreviewCanvas.canvasHeight;

    final assets = <String, ui.Image?>{
      for (final p in TrackStartAssetCache.requiredAssets(cfg))
        p: cache.getSync(p),
    };

    ui.Image? jacket;
    if (widget.jacketBytes != null) {
      jacket = cache.getSync(
            TrackStartAssetCache.memCacheKey(
              'jacket:${cfg.songId}',
              widget.jacketBytes!,
            ),
          ) ??
          _lastJacket;
    } else if (cfg.songId != null && cfg.songId!.isNotEmpty) {
      jacket = cache.getSync('jacket:${cfg.songId}') ?? _lastJacket;
    }

    Widget paintBox = AspectRatio(
      aspectRatio: aspect,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: width,
          height: TrackStartPreviewCanvas.canvasHeight,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: _TrackStartPainter(
                config: cfg,
                assets: assets,
                jacket: jacket,
                fontFamily: widget.fontFamily,
                maruFontFamily: widget.maruFontFamily,
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.borderRadius != null) {
      paintBox = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: paintBox,
      );
    }
    return paintBox;
  }
}

class _TrackStartPainter extends CustomPainter {
  _TrackStartPainter({
    required this.config,
    required this.assets,
    this.jacket,
    this.fontFamily,
    this.maruFontFamily,
  });

  final TrackStartConfig config;
  final Map<String, ui.Image?> assets;
  final ui.Image? jacket;
  final String? fontFamily;
  final String? maruFontFamily;

  TextStyle _rodinStyle({
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w700,
    double? letterSpacing,
    double? height,
    List<Shadow>? shadows,
  }) {
    final hasCustom = fontFamily != null;
    final effective = fontFamily ?? AppFontService.primaryFamily;
    // 单字重自定义字体若传 w800 会触发 Skia 合成伪粗体导致笔画偏胖，仅在回退 App 字体时加粗。
    final resolvedWeight = hasCustom
        ? FontWeight.w400
        : ((fontWeight == FontWeight.w600 || fontWeight == FontWeight.w700)
            ? FontWeight.w800
            : fontWeight);
    return TextStyle(
      fontFamily: effective,
      fontFamilyFallback: const [
        'FOT-NewRodin Pro EB',
        'FOT-NewRodin Pro B',
        AppFontService.cjkFamily,
        'Noto Sans CJK SC',
        'Roboto',
      ],
      color: color,
      fontSize: fontSize,
      fontWeight: resolvedWeight,
      letterSpacing: letterSpacing,
      height: height,
      shadows: shadows,
    );
  }

  TextStyle _maruStyle({
    required Color color,
    required double fontSize,
    FontWeight fontWeight = FontWeight.w400,
    double? letterSpacing,
    double? height,
    List<Shadow>? shadows,
  }) {
    final hasCustom = maruFontFamily != null || fontFamily != null;
    final effective =
        maruFontFamily ?? fontFamily ?? AppFontService.primaryFamily;
    return TextStyle(
      fontFamily: effective,
      fontFamilyFallback: const [
        'SEGA_MaruGothicDB',
        'FOT-NewRodin Pro B',
        AppFontService.cjkFamily,
        'Noto Sans CJK SC',
        'Roboto',
      ],
      color: color,
      fontSize: fontSize,
      fontWeight: hasCustom ? FontWeight.w400 : fontWeight,
      letterSpacing: letterSpacing,
      height: height,
      shadows: shadows,
    );
  }

  void _paintScaledText(
    Canvas canvas, {
    required String text,
    required TextStyle style,
    required double anchorX,
    required double centerY,
    TextAlign align = TextAlign.center,
    double scaleX = 1.0,
    double? maxWidth,
    double minScaleX = 0.62,
    double minFontSize = 10.0,
    String? ellipsis,
  }) {
    var fs = style.fontSize ?? 16.0;
    var sx = scaleX;
    TextPainter makePainter(double size, {double? layoutMaxWidth}) {
      return TextPainter(
        text: TextSpan(text: text, style: style.copyWith(fontSize: size)),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: layoutMaxWidth != null ? ellipsis : null,
      )..layout(
          maxWidth: layoutMaxWidth ?? double.infinity,
        );
    }

    var painter = makePainter(fs);
    if (maxWidth != null && painter.width * sx > maxWidth) {
      final neededSx = maxWidth / math.max(1.0, painter.width);
      if (neededSx >= minScaleX) {
        sx = neededSx;
      } else {
        sx = minScaleX;
        while (painter.width * sx > maxWidth && fs > minFontSize) {
          fs = math.max(minFontSize, fs - 0.8);
          painter.dispose();
          painter = makePainter(fs);
        }
        if (painter.width * sx > maxWidth) {
          painter.dispose();
          painter = makePainter(fs, layoutMaxWidth: maxWidth / sx);
        }
      }
    }

    final visualW = painter.width * sx;
    final drawLeft = switch (align) {
      TextAlign.left => anchorX,
      TextAlign.right => anchorX - visualW,
      _ => anchorX - visualW / 2,
    };

    canvas.save();
    canvas.translate(drawLeft, centerY - painter.height / 2);
    if ((sx - 1.0).abs() > 0.001) {
      canvas.scale(sx, 1.0);
    }
    painter.paint(canvas, Offset.zero);
    painter.dispose();
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (config.frameAspect != TrackStartFrameAspect.circleTransparent) {
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, h),
        Paint()..color = Colors.black,
      );
    }

    final circleLeft = (w - 1080.0) / 2.0;
    final circleRect = Rect.fromLTWH(circleLeft, 0, 1080.0, 1080.0);

    canvas.save();
    canvas.clipPath(Path()..addOval(circleRect));
    canvas.translate(circleLeft, 0);

    // 1. 多版本主题背景（相对 1080×1080 圆屏坐标）
    _drawThemeBackground(canvas);

    // 2. 顶部 TRACK 胶囊
    _drawTrackBanner(canvas);

    // 3. 中央竖版乐曲卡片
    _drawSongCard(canvas);

    // 4. 底部小角色（位于卡片底边与前景波浪交界处）
    _drawBottomMascot(canvas);

    canvas.restore();
  }

  void _drawThemeBackground(Canvas canvas) {
    switch (config.theme) {
      case TrackStartTheme.deluxe:
        _drawDeluxeTheme(canvas);
        break;
      case TrackStartTheme.festival:
        _drawFestivalTheme(canvas);
        break;
      case TrackStartTheme.buddies:
        _drawBuddiesTheme(canvas);
        break;
      case TrackStartTheme.prism:
        _drawPrismTheme(canvas);
        break;
      case TrackStartTheme.universe:
        _drawUniverseTheme(canvas);
        break;
      case TrackStartTheme.splash:
        _drawSplashTheme(canvas);
        break;
      case TrackStartTheme.utage:
        _drawUtageTheme(canvas);
        break;
    }
  }

  void _drawVerticalStripes(
    Canvas canvas, {
    required Color lightColor,
    required Color stripeColor,
    double pitch = 52.0,
    double stripeWidth = 26.0,
  }) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1080),
      Paint()..color = lightColor,
    );
    final pat = assets['assets/trackstart/UI_TST_BG_Pat_01.png'];
    if (pat != null &&
        (config.theme == TrackStartTheme.festival ||
            config.theme == TrackStartTheme.deluxe)) {
      final p = Paint()..filterQuality = FilterQuality.high;
      // UI_TST_BG_Pat_01 (76x8) 为官方条纹砖，等比平铺为垂直柔和条纹
      final tileW = 76.0;
      for (var x = -22.0; x < 1100.0; x += tileW) {
        canvas.drawImageRect(
          pat,
          Rect.fromLTWH(0, 0, pat.width.toDouble(), pat.height.toDouble()),
          Rect.fromLTWH(x, 0, tileW, 1080),
          p,
        );
      }
      return;
    }
    final paint = Paint()..color = stripeColor;
    for (var x = 0.0; x < 1080.0; x += pitch) {
      canvas.drawRect(Rect.fromLTWH(x, 0, stripeWidth, 1080), paint);
    }
  }

  void _drawDeluxeTheme(Canvas canvas) {
    // 1) 官方蓝白竖条纹底
    _drawVerticalStripes(
      canvas,
      lightColor: const Color(0xFFCFF0FF),
      stripeColor: const Color(0xFFAFE5FF),
    );

    // 2) 左侧彩虹弧 + 薄荷绿热气球
    const rainbowColors = [
      Color(0xFFFF6B7A),
      Color(0xFFFFAE52),
      Color(0xFFFFEA5C),
      Color(0xFF7DE26B),
      Color(0xFF56C9FF),
      Color(0xFF9C7DFF),
    ];
    for (var i = 0; i < rainbowColors.length; i++) {
      final r = 216.0 - i * 11.0;
      final rect = Rect.fromCircle(center: const Offset(115, 815), radius: r);
      canvas.drawArc(
        rect,
        math.pi * 1.02,
        math.pi * 0.72,
        false,
        Paint()
          ..color = rainbowColors[i].withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 11.5
          ..strokeCap = StrokeCap.butt,
      );
    }

    // 左侧浅薄荷绿热气球
    canvas.drawLine(
      const Offset(80, 742),
      const Offset(85, 762),
      Paint()
        ..color = const Color(0xFF7D9DB3)
        ..strokeWidth = 2.0,
    );
    canvas.drawLine(
      const Offset(102, 742),
      const Offset(97, 762),
      Paint()
        ..color = const Color(0xFF7D9DB3)
        ..strokeWidth = 2.0,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(83, 760, 16, 14),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFD6B48F),
    );
    canvas.drawOval(
      const Rect.fromLTWH(64, 686, 54, 60),
      Paint()..color = const Color(0xFF9DE6C5),
    );
    canvas.drawOval(
      const Rect.fromLTWH(78, 686, 26, 60),
      Paint()..color = const Color(0xFFBDF2DA),
    );

    // 左右云朵
    final c1 = assets['assets/trackstart/UI_CMN_BG_Cloud_main01.webp'];
    final c2 = assets['assets/trackstart/UI_CMN_BG_Cloud_main02.webp'];
    final cloudPaint = Paint()
      ..filterQuality = FilterQuality.high
      ..color = Colors.white.withValues(alpha: 0.92);
    if (c1 != null) {
      canvas.drawImageRect(
        c1,
        Rect.fromLTWH(0, 0, c1.width.toDouble(), c1.height.toDouble()),
        const Rect.fromLTWH(10, 628, 225, 108),
        cloudPaint,
      );
    }
    if (c2 != null) {
      canvas.drawImageRect(
        c2,
        Rect.fromLTWH(0, 0, c2.width.toDouble(), c2.height.toDouble()),
        const Rect.fromLTWH(800, 632, 235, 110),
        cloudPaint,
      );
    }

    // 左侧甜点小岛装饰
    canvas.drawOval(
      const Rect.fromLTWH(130, 748, 128, 42),
      Paint()..color = const Color(0xFFFFD1DD),
    );
    canvas.drawCircle(
      const Offset(172, 746),
      18,
      Paint()..color = const Color(0xFFFFF4FB),
    );
    canvas.drawCircle(
      const Offset(212, 742),
      22,
      Paint()..color = const Color(0xFFB3E8FF),
    );

    // 3) 右侧白色 maimai 机台造型与小岛
    const cabBody = Rect.fromLTWH(772, 578, 198, 206);
    canvas.drawRRect(
      RRect.fromRectAndRadius(cabBody, const Radius.circular(32)),
      Paint()..color = const Color(0xFFF3F8FF),
    );
    canvas.drawCircle(
      const Offset(862, 696),
      56,
      Paint()..color = const Color(0xFFD6E6FA),
    );
    canvas.drawCircle(
      const Offset(862, 696),
      44,
      Paint()..color = const Color(0xFF8AB5F0),
    );
    canvas.drawCircle(
      const Offset(830, 616),
      6,
      Paint()..color = const Color(0xFF4F6C99),
    );
    canvas.drawCircle(
      const Offset(894, 616),
      6,
      Paint()..color = const Color(0xFF4F6C99),
    );
    final mouthPath = Path()
      ..moveTo(844, 628)
      ..quadraticBezierTo(853, 638, 862, 628)
      ..quadraticBezierTo(871, 638, 880, 628);
    canvas.drawPath(
      mouthPath,
      Paint()
        ..color = const Color(0xFF4F6C99)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawOval(
      const Rect.fromLTWH(688, 728, 124, 48),
      Paint()..color = const Color(0xFFB8ECFF),
    );
    canvas.drawOval(
      const Rect.fromLTWH(718, 694, 72, 46),
      Paint()..color = const Color(0xFFE4F8FF),
    );

    // 4) 底部三层前景（杏粉岸滩 -> 亮青绿海面 -> 深蓝扇贝波浪）
    final beachPath = Path()..moveTo(0, 1080)..lineTo(0, 792);
    for (var x = 0.0; x <= 1080.0; x += 8.0) {
      final y = 788.0 + math.sin(x * 0.008) * 16.0 + math.cos(x * 0.017) * 5.0;
      beachPath.lineTo(x, y);
    }
    beachPath..lineTo(1080, 1080)..close();
    canvas.drawPath(
      beachPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 770),
          const Offset(0, 915),
          const [Color(0xFFFFD8C6), Color(0xFFFFC1AD)],
        ),
    );
    for (final (pos, r, c) in const [
      (Offset(145, 830), 8.0, Color(0x66FFFFFF)),
      (Offset(265, 845), 11.0, Color(0x558AE6FF)),
      (Offset(382, 824), 7.0, Color(0x66FFFFFF)),
      (Offset(710, 834), 10.0, Color(0x558AE6FF)),
      (Offset(845, 848), 9.0, Color(0x66FFFFFF)),
      (Offset(950, 826), 8.0, Color(0x55FFE694)),
    ]) {
      canvas.drawCircle(pos, r, Paint()..color = c);
    }

    // 亮青绿海面（y ≈ 892..964）
    final seaPath = Path()..moveTo(0, 1080)..lineTo(0, 896);
    for (var x = 0.0; x <= 1080.0; x += 6.0) {
      final y = 894.0 + math.sin(x * 0.022) * 9.0 + math.sin(x * 0.055) * 3.5;
      seaPath.lineTo(x, y);
    }
    seaPath..lineTo(1080, 1080)..close();
    canvas.drawPath(
      seaPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 875),
          const Offset(0, 970),
          const [Color(0xFF1CE8D6), Color(0xFF0EC7B9)],
        ),
    );
    final ringPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2;
    for (final (pos, r) in const [
      (Offset(162, 922), 7.5),
      (Offset(286, 940), 6.0),
      (Offset(412, 916), 8.5),
      (Offset(500, 920), 6.5),
      (Offset(648, 908), 8.5),
      (Offset(786, 932), 6.5),
      (Offset(918, 918), 7.5),
    ]) {
      canvas.drawCircle(pos, r, ringPaint);
    }

    // 深钴蓝扇贝底浪（y ≈ 960..1080）
    final deepPath = Path()..moveTo(0, 1080)..lineTo(0, 964);
    for (var x = 0.0; x <= 1080.0; x += 4.0) {
      final scallop = (math.sin(x * (math.pi / 26.0)).abs()) * -9.0;
      deepPath.lineTo(x, 966.0 + scallop);
    }
    deepPath..lineTo(1080, 1080)..close();
    canvas.drawPath(
      deepPath,
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 954),
          const Offset(0, 1080),
          const [Color(0xFF4152DB), Color(0xFF2B3AB8)],
        ),
    );
  }

  void _drawFestivalTheme(Canvas canvas) {
    // 1) 蓝白竖条纹底
    _drawVerticalStripes(
      canvas,
      lightColor: const Color(0xFFE7F7FF),
      stripeColor: const Color(0xFFC2EBFF),
    );

    // 2) 中下部霓虹均衡器光柱（复刻参考图左侧蓝紫/青色光柱与右侧粉紫/青色光柱）
    const leftBars = [
      (x: 158.0, w: 18.0, h: 170.0, c: Color(0x5575D6FF)),
      (x: 184.0, w: 18.0, h: 215.0, c: Color(0x6684D9FF)),
      (x: 210.0, w: 18.0, h: 255.0, c: Color(0x669E8CFF)),
      (x: 236.0, w: 18.0, h: 205.0, c: Color(0x55BF7BFF)),
      (x: 262.0, w: 18.0, h: 150.0, c: Color(0x557CE2FF)),
      (x: 288.0, w: 18.0, h: 120.0, c: Color(0x4485E8FF)),
    ];
    const rightBars = [
      (x: 774.0, w: 18.0, h: 135.0, c: Color(0x556DE8FF)),
      (x: 800.0, w: 18.0, h: 195.0, c: Color(0x666CD8FF)),
      (x: 826.0, w: 18.0, h: 245.0, c: Color(0x667CF2B8)),
      (x: 852.0, w: 18.0, h: 265.0, c: Color(0x66FF8BD2)),
      (x: 878.0, w: 18.0, h: 210.0, c: Color(0x669CE6FF)),
      (x: 904.0, w: 18.0, h: 155.0, c: Color(0x5584C8FF)),
    ];
    for (final b in [...leftBars, ...rightBars]) {
      final top = 805.0 - b.h;
      final rect = Rect.fromLTWH(b.x, top, b.w, b.h + 25);
      final paint = Paint()
        ..shader = ui.Gradient.linear(
          Offset(b.x, top),
          Offset(b.x, 820.0),
          [Colors.transparent, b.c, b.c],
          const [0.0, 0.35, 1.0],
        );
      canvas.drawRect(rect, paint);
    }

    // 3) 左侧迪斯科行星球 (MirrorBall + Face + 橙黄土星光环)
    final ball = assets['assets/trackstart/UI_CMN_BG_MirrorBall_01.webp'];
    final face = assets['assets/trackstart/UI_CMN_BG_MirrorBall_Face_01.webp'];
    if (ball != null) {
      const ballCenter = Offset(132, 686);
      const ballRadius = 104.0;
      final ballRect = Rect.fromCircle(center: ballCenter, radius: ballRadius);
      // 后半圈橙环
      _drawMirrorBallRing(canvas, ballCenter, backHalf: true);
      canvas.drawImageRect(
        ball,
        Rect.fromLTWH(0, 0, ball.width.toDouble(), ball.height.toDouble()),
        ballRect,
        Paint()..filterQuality = FilterQuality.high,
      );
      if (face != null) {
        final fw = ballRadius * 1.12;
        final fh = fw * (face.height / face.width);
        canvas.drawImageRect(
          face,
          Rect.fromLTWH(0, 0, face.width.toDouble(), face.height.toDouble()),
          Rect.fromCenter(
            center: Offset(ballCenter.dx, ballCenter.dy + 2),
            width: fw,
            height: fh,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      // 前半圈橙环
      _drawMirrorBallRing(canvas, ballCenter, backHalf: false);
    }

    // 4) 左右舞台音箱与灯光桁架（矢量还原参考图 FESTiVAL 舞台道具）
    _drawFestivalStageProps(canvas);

    // 5) 底部双层波浪（橙底黄珠浪 + 深蓝底波浪）
    _drawDottedStageWave(
      canvas,
      waveTopY: 825,
      waveAmplitude: 18,
      waveColor: const Color(0xFFFFAC38),
      beadColor: const Color(0xFFFFE55C),
      dotColor: const Color(0x66FFFFFF),
      deepBaseY: 942,
      deepBaseColor: const Color(0xFF2834A6),
      deepHighlightColor: const Color(0xFF3E52D4),
    );
  }

  void _drawMirrorBallRing(
    Canvas canvas,
    Offset center, {
    required bool backHalf,
  }) {
    canvas.save();
    canvas.translate(center.dx, center.dy + 4);
    canvas.rotate(-0.24);
    final oval = const Rect.fromLTWH(-186, -42, 372, 84);
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 22
      ..shader = ui.Gradient.linear(
        const Offset(-180, 0),
        const Offset(180, 0),
        const [Color(0xFFFFCA3A), Color(0xFFFF7A1A), Color(0xFFFFD84D)],
        const [0.0, 0.5, 1.0],
      );
    final startAngle = backHalf ? math.pi : 0.0;
    canvas.drawArc(oval, startAngle, math.pi, false, ringPaint);
    canvas.restore();
  }

  void _drawFestivalStageProps(Canvas canvas) {
    // 左侧小蓝音箱 & 中小粉音箱
    void drawSpeaker(
      Rect body,
      Color mainColor,
      Color darkEdge,
      List<(double, Color)> cones, {
      double tilt = 0,
    }) {
      canvas.save();
      canvas.translate(body.center.dx, body.center.dy);
      canvas.rotate(tilt);
      final local = Rect.fromCenter(
        center: Offset.zero,
        width: body.width,
        height: body.height,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(local.shift(const Offset(5, 3)), const Radius.circular(8)),
        Paint()..color = darkEdge,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(local, const Radius.circular(8)),
        Paint()..color = mainColor,
      );
      for (final (yRatio, ringColor) in cones) {
        final c = Offset(0, local.top + local.height * yRatio);
        final r = local.width * 0.34;
        canvas.drawCircle(c, r, Paint()..color = Colors.white);
        canvas.drawCircle(c, r * 0.72, Paint()..color = ringColor);
        canvas.drawCircle(c, r * 0.32, Paint()..color = darkEdge);
      }
      canvas.restore();
    }

    drawSpeaker(
      const Rect.fromLTWH(160, 742, 62, 118),
      const Color(0xFF2884E6),
      const Color(0xFF144B96),
      const [(0.30, Color(0xFFFF9636)), (0.72, Color(0xFFFF9636))],
    );
    drawSpeaker(
      const Rect.fromLTWH(316, 772, 48, 86),
      const Color(0xFFE03F86),
      const Color(0xFF961A52),
      const [(0.34, Color(0xFFFFC145)), (0.74, Color(0xFFFFC145))],
      tilt: -0.05,
    );

    // 右侧灯光桁架塔与彩色射灯
    void drawTrussTower(double x, double topY, double bottomY) {
      final p = Paint()
        ..color = const Color(0xFFE86A33)
        ..strokeWidth = 3.2
        ..style = PaintingStyle.stroke;
      const w = 28.0;
      canvas.drawLine(Offset(x, topY), Offset(x, bottomY), p);
      canvas.drawLine(Offset(x + w, topY), Offset(x + w, bottomY), p);
      for (var y = topY; y < bottomY - 22; y += 26) {
        canvas.drawLine(Offset(x, y), Offset(x + w, y + 26), p);
        canvas.drawLine(Offset(x + w, y), Offset(x, y + 26), p);
      }
      // 顶部射灯小圆
      final lights = [
        (Offset(x - 10, topY + 12), const Color(0xFF42D6FF)),
        (Offset(x + w / 2, topY + 4), const Color(0xFFFFE14D)),
        (Offset(x + w + 10, topY + 18), const Color(0xFFFF6EB4)),
      ];
      for (final (pos, c) in lights) {
        canvas.drawCircle(pos, 7, Paint()..color = c);
        canvas.drawCircle(
          pos,
          7,
          Paint()
            ..color = Colors.white.withValues(alpha: 0.7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }

    drawTrussTower(756, 706, 845);
    drawTrussTower(828, 676, 845);
    drawSpeaker(
      const Rect.fromLTWH(890, 712, 82, 146),
      const Color(0xFFE23C84),
      const Color(0xFF8C1B4E),
      const [
        (0.24, Color(0xFFFFC44D)),
        (0.54, Color(0xFF56C9FF)),
        (0.82, Color(0xFFFFC44D)),
      ],
      tilt: 0.04,
    );
  }

  void _drawDottedStageWave(
    Canvas canvas, {
    required double waveTopY,
    required double waveAmplitude,
    required Color waveColor,
    required Color beadColor,
    required Color dotColor,
    required double deepBaseY,
    required Color deepBaseColor,
    required Color deepHighlightColor,
  }) {
    // 顶部波浪形暖色层 + 黄色圆珠滚边
    final upperPath = Path()..moveTo(0, 1080)..lineTo(0, waveTopY);
    const freq = 2.0 * math.pi / 180.0;
    for (var x = 0.0; x <= 1080.0; x += 6.0) {
      final y = waveTopY + math.sin(x * freq) * waveAmplitude;
      upperPath.lineTo(x, y);
    }
    upperPath..lineTo(1080, 1080)..close();
    canvas.drawPath(upperPath, Paint()..color = waveColor);

    final beadPaint = Paint()..color = beadColor;
    for (var x = 14.0; x <= 1070.0; x += 26.0) {
      final y = waveTopY + math.sin(x * freq) * waveAmplitude;
      canvas.drawCircle(Offset(x, y), 13.5, beadPaint);
    }
    // 补色让波浪内部一体融合并加高光圆点
    canvas.drawPath(upperPath, Paint()..color = waveColor);
    final innerDot = Paint()..color = dotColor;
    for (var row = 0; row < 3; row++) {
      final offsetX = (row % 2) * 32.0;
      for (var x = offsetX; x <= 1080.0; x += 64.0) {
        final baseY = waveTopY + 34.0 + row * 32.0 + math.sin(x * freq) * 8.0;
        if (baseY < deepBaseY + 12) {
          canvas.drawCircle(Offset(x, baseY), 6.5, innerDot);
        }
      }
    }

    // 最底层深蓝扇贝波浪
    final deepPath = Path()..moveTo(0, 1080)..lineTo(0, deepBaseY);
    for (var x = 0.0; x <= 1080.0; x += 4.0) {
      final scallop = (math.sin(x * (math.pi / 26.0)).abs()) * -10.0;
      deepPath.lineTo(x, deepBaseY + scallop);
    }
    deepPath..lineTo(1080, 1080)..close();
    canvas.drawPath(
      deepPath,
      Paint()
        ..shader = ui.Gradient.linear(
          Offset(0, deepBaseY - 10),
          const Offset(0, 1080),
          [deepHighlightColor, deepBaseColor],
        ),
    );
  }

  void _drawBuddiesTheme(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1080),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 1080),
          const [Color(0xFF5DC7FF), Color(0xFFC4EEFF), Color(0xFFFFF4D8)],
          const [0.0, 0.55, 1.0],
        ),
    );
    _drawClouds(canvas, alpha: 0.9);
    final runBg = assets['assets/trackstart/UI_RunBG_02.webp'];
    if (runBg != null) {
      final aspect = runBg.width / runBg.height;
      final w = 1080.0;
      final h = w / aspect;
      canvas.drawImageRect(
        runBg,
        Rect.fromLTWH(0, 0, runBg.width.toDouble(), runBg.height.toDouble()),
        Rect.fromLTWH(0, 825 - h + 30, w, h),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    _drawDottedStageWave(
      canvas,
      waveTopY: 822,
      waveAmplitude: 16,
      waveColor: const Color(0xFFFF962E),
      beadColor: const Color(0xFFFFDD6B),
      dotColor: const Color(0x55FFFFFF),
      deepBaseY: 942,
      deepBaseColor: const Color(0xFF1A845B),
      deepHighlightColor: const Color(0xFF28B07B),
    );
  }

  void _drawPrismTheme(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1080),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(1080, 1080),
          const [Color(0xFFC7E9FF), Color(0xFFE7DCFF), Color(0xFFFFE5F7)],
          const [0.0, 0.5, 1.0],
        ),
    );
    final aurora = assets['assets/trackstart/Aurora_Base.webp'];
    if (aurora != null) {
      canvas.drawImageRect(
        aurora,
        Rect.fromLTWH(0, 0, aurora.width.toDouble(), aurora.height.toDouble()),
        const Rect.fromLTWH(-60, -20, 1200, 760),
        Paint()
          ..filterQuality = FilterQuality.high
          ..color = Colors.white.withValues(alpha: 0.72),
      );
    }
    // 透亮几何棱镜斜向折射光带
    final beamPaint = Paint()..color = Colors.white.withValues(alpha: 0.28);
    for (final (x0, w) in const [(80.0, 95.0), (240.0, 52.0), (740.0, 84.0), (880.0, 48.0)]) {
      final path = Path()
        ..moveTo(x0, 0)
        ..lineTo(x0 + w, 0)
        ..lineTo(x0 + w - 260, 1080)
        ..lineTo(x0 - 260, 1080)
        ..close();
      canvas.drawPath(path, beamPaint);
    }
    _drawStars(canvas, alpha: 0.85);
    _drawDottedStageWave(
      canvas,
      waveTopY: 825,
      waveAmplitude: 16,
      waveColor: const Color(0xFF9AC8FF),
      beadColor: const Color(0xFFFFFFFF),
      dotColor: const Color(0x66FFFFFF),
      deepBaseY: 942,
      deepBaseColor: const Color(0xFF5D53BA),
      deepHighlightColor: const Color(0xFF837AE3),
    );
  }

  void _drawUniverseTheme(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1080),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 1080),
          const [Color(0xFF14184D), Color(0xFF2B287A), Color(0xFF5340AD)],
          const [0.0, 0.5, 1.0],
        ),
    );
    final niji = assets['assets/trackstart/UI_CMN_BG_niji.webp'];
    if (niji != null) {
      canvas.drawImageRect(
        niji,
        Rect.fromLTWH(0, 0, niji.width.toDouble(), niji.height.toDouble()),
        const Rect.fromLTWH(60, 210, 960, 460),
        Paint()
          ..filterQuality = FilterQuality.high
          ..color = Colors.white.withValues(alpha: 0.78),
      );
    }
    final moon = assets['assets/trackstart/UI_CMN_BG_moon.webp'];
    if (moon != null) {
      canvas.drawImageRect(
        moon,
        Rect.fromLTWH(0, 0, moon.width.toDouble(), moon.height.toDouble()),
        const Rect.fromLTWH(105, 195, 195, 195),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    _drawStars(canvas, alpha: 0.95);
    _drawDottedStageWave(
      canvas,
      waveTopY: 825,
      waveAmplitude: 16,
      waveColor: const Color(0xFF6A52D1),
      beadColor: const Color(0xFFA9B8FF),
      dotColor: const Color(0x44FFFFFF),
      deepBaseY: 942,
      deepBaseColor: const Color(0xFF1D1D66),
      deepHighlightColor: const Color(0xFF343599),
    );
  }

  void _drawSplashTheme(Canvas canvas) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 1080, 1080),
      Paint()
        ..shader = ui.Gradient.linear(
          const Offset(0, 0),
          const Offset(0, 1080),
          const [Color(0xFF2DB6FF), Color(0xFF8BE2FF), Color(0xFFE0FAFF)],
          const [0.0, 0.55, 1.0],
        ),
    );
    _drawVerticalStripes(
      canvas,
      lightColor: Colors.transparent,
      stripeColor: Colors.white.withValues(alpha: 0.16),
      pitch: 64,
      stripeWidth: 30,
    );
    _drawClouds(canvas, alpha: 0.95);
    _drawDottedStageWave(
      canvas,
      waveTopY: 824,
      waveAmplitude: 20,
      waveColor: const Color(0xFF28B5F4),
      beadColor: const Color(0xFFFFFFFF),
      dotColor: const Color(0x55FFFFFF),
      deepBaseY: 942,
      deepBaseColor: const Color(0xFF0E68B8),
      deepHighlightColor: const Color(0xFF1B8BE0),
    );
  }

  void _drawUtageTheme(Canvas canvas) {
    final bg = assets['assets/trackstart/UI_UTG_BG_Base.webp'];
    if (bg != null) {
      _drawImageCover(canvas, bg, const Rect.fromLTWH(0, 0, 1080, 1080));
    } else {
      canvas.drawRect(
        const Rect.fromLTWH(0, 0, 1080, 1080),
        Paint()..color = const Color(0xFF42104F),
      );
    }
    final stage = assets['assets/trackstart/UI_UTG_BG_Object_stage.webp'];
    if (stage != null) {
      final h = 1080.0 * (stage.height / stage.width);
      canvas.drawImageRect(
        stage,
        Rect.fromLTWH(0, 0, stage.width.toDouble(), stage.height.toDouble()),
        Rect.fromLTWH(0, 1080 - h, 1080, h),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    _drawDottedStageWave(
      canvas,
      waveTopY: 830,
      waveAmplitude: 16,
      waveColor: const Color(0xFFD63CB8),
      beadColor: const Color(0xFFFFD859),
      dotColor: const Color(0x55FFFFFF),
      deepBaseY: 944,
      deepBaseColor: const Color(0xFF4C116E),
      deepHighlightColor: const Color(0xFF7B21AB),
    );
  }

  void _drawClouds(Canvas canvas, {required double alpha}) {
    final c1 = assets['assets/trackstart/UI_CMN_BG_Cloud_main01.webp'];
    final c2 = assets['assets/trackstart/UI_CMN_BG_Cloud_main02.webp'];
    final p = Paint()
      ..filterQuality = FilterQuality.high
      ..color = Colors.white.withValues(alpha: alpha);
    if (c1 != null) {
      canvas.drawImageRect(
        c1,
        Rect.fromLTWH(0, 0, c1.width.toDouble(), c1.height.toDouble()),
        const Rect.fromLTWH(30, 210, 320, 150),
        p,
      );
    }
    if (c2 != null) {
      canvas.drawImageRect(
        c2,
        Rect.fromLTWH(0, 0, c2.width.toDouble(), c2.height.toDouble()),
        const Rect.fromLTWH(735, 250, 310, 145),
        p,
      );
    }
  }

  void _drawStars(Canvas canvas, {required double alpha}) {
    final s1 = assets['assets/trackstart/UI_CMN_BG_Star_01.png'];
    final s2 = assets['assets/trackstart/UI_CMN_BG_Star_02.png'];
    final p = Paint()
      ..filterQuality = FilterQuality.high
      ..color = Colors.white.withValues(alpha: alpha);
    const placements = [
      (Offset(145, 290), 54.0, true),
      (Offset(250, 510), 40.0, false),
      (Offset(880, 260), 58.0, true),
      (Offset(815, 480), 44.0, false),
      (Offset(165, 650), 48.0, false),
      (Offset(910, 665), 52.0, true),
    ];
    for (final (pos, sz, useFirst) in placements) {
      final img = useFirst ? (s1 ?? s2) : (s2 ?? s1);
      if (img == null) continue;
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
        Rect.fromCenter(center: pos, width: sz, height: sz),
        p,
      );
    }
  }

  // UI_CMN_Num_26p.png (136×160, 4×4 网格 34×40 格) 各字符在格内的实测墨迹边界
  static const Map<String, ({int col, int row, double l, double r, double t, double b})>
      _num26pInkMap = {
    '0': (col: 0, row: 0, l: 6, r: 27, t: 5, b: 34),
    '1': (col: 1, row: 0, l: 8, r: 22, t: 6, b: 33),
    '2': (col: 2, row: 0, l: 7, r: 27, t: 5, b: 33),
    '3': (col: 3, row: 0, l: 5, r: 26, t: 6, b: 34),
    '4': (col: 0, row: 1, l: 6, r: 28, t: 6, b: 34),
    '5': (col: 1, row: 1, l: 6, r: 27, t: 6, b: 34),
    '6': (col: 2, row: 1, l: 6, r: 27, t: 6, b: 34),
    '7': (col: 3, row: 1, l: 7, r: 27, t: 6, b: 33),
    '8': (col: 0, row: 2, l: 6, r: 28, t: 5, b: 34),
    '9': (col: 1, row: 2, l: 6, r: 27, t: 6, b: 34),
    '+': (col: 2, row: 2, l: 8, r: 28, t: 11, b: 30),
    '-': (col: 3, row: 2, l: 10, r: 24, t: 18, b: 24),
    ',': (col: 0, row: 3, l: 13, r: 21, t: 17, b: 32),
    '.': (col: 1, row: 3, l: 14, r: 22, t: 18, b: 26),
    '%': (col: 2, row: 3, l: 5, r: 29, t: 9, b: 31),
  };

  Rect _numberSource(String ch) {
    final g = _num26pInkMap[ch]!;
    return Rect.fromLTRB(
      g.col * 34 + g.l,
      g.row * 40 + g.t,
      g.col * 34 + g.r,
      g.row * 40 + g.b,
    );
  }

  void _drawTrackBanner(Canvas canvas) {
    // 实测外部出力 1080 圆屏坐标：x=[350..730], y=[105..150], cy=127.5
    const pillRect = Rect.fromLTWH(348, 104, 384, 47);
    final rrect = RRect.fromRectAndRadius(pillRect, const Radius.circular(23.5));
    canvas.drawRRect(
      rrect.inflate(1.5),
      Paint()
        ..color = const Color(0x40FFFFFF)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    canvas.drawRRect(rrect, Paint()..color = const Color(0xDAFFFFFF));

    final isCn = config.uiLanguage == SubMonitorUiLanguage.cn;
    const textColor = Color(0xFF12375A);
    final isFree = config.trackMode == SubMonitorTrackDisplayMode.free;
    final nStr = '${config.trackNumber.clamp(1, 9)}';
    final totStr = '${config.trackTotal.clamp(1, 9)}';
    final cy = pillRect.center.dy + 1;

    final cnLabel = assets['assets/trackstart/UI_TST_Text_01.png'];
    final enLabel = assets['assets/trackstart/UI_TST_Text_Track_EN.png'];
    final slashImg = assets['assets/trackstart/UI_TST_Text_Track_Slash.png'];

    final ui.Image? labelImg = isCn ? cnLabel : enLabel;
    final labelH = isCn ? 30.0 : 29.5;
    final double labelW =
        labelImg != null ? labelH * (labelImg.width / labelImg.height) : 120.0;

    const numH = 29.5;
    const denomH = 21.5;
    const slashH = 22.5;
    final nSrc = _numberSource(nStr);
    final totSrc = _numberSource(totStr);
    final nW = nSrc.width * numH / 28;
    final slashW = (!isFree && slashImg != null)
        ? slashH * (slashImg.width / slashImg.height)
        : 0.0;
    final totW = totSrc.width * denomH / 28;
    final gap = isCn ? (isFree ? 28.0 : 24.0) : (isFree ? 40.0 : 34.0);
    final numBlockW = isFree ? nW : (nW + 5.0 + slashW + 5.0 + totW);
    final totalW = labelW + gap + numBlockW;
    final startX = pillRect.center.dx - totalW / 2 - (isCn ? 0 : 3);

    if (labelImg != null) {
      canvas.drawImageRect(
        labelImg,
        Rect.fromLTWH(
          0,
          0,
          labelImg.width.toDouble(),
          labelImg.height.toDouble(),
        ),
        Rect.fromLTWH(startX, cy - labelH / 2, labelW, labelH),
        Paint()
          ..filterQuality = FilterQuality.high
          ..colorFilter = isCn
              ? null
              : const ColorFilter.mode(textColor, BlendMode.modulate),
      );
    }

    final sheet = assets['assets/submonitor/UI_CMN_Num_26p.png'];
    if (sheet == null) return;
    final paint = Paint()
      ..filterQuality = FilterQuality.high
      ..colorFilter = const ColorFilter.mode(textColor, BlendMode.srcIn);
    final numStartX = startX + labelW + gap;
    final baselineY = cy + numH / 2;
    canvas.drawImageRect(
      sheet,
      nSrc,
      Rect.fromLTWH(numStartX, baselineY - numH, nW, numH),
      paint,
    );
    if (isFree) return;

    // 常规模式下，分母和分子共用底线。
    if (slashImg != null) {
      canvas.drawImageRect(
        slashImg,
        Rect.fromLTWH(0, 0, slashImg.width.toDouble(), slashImg.height.toDouble()),
        Rect.fromLTWH(numStartX + nW + 5, baselineY - slashH - 1.5, slashW, slashH),
        paint,
      );
    }
    canvas.drawImageRect(
      sheet,
      totSrc,
      Rect.fromLTWH(numStartX + nW + 10 + slashW, baselineY - denomH, totW, denomH),
      paint,
    );
  }

  void _drawSongCard(Canvas canvas) {
    final isCn = config.uiLanguage == SubMonitorUiLanguage.cn;
    final effectiveDiff = config.chartType == SubMonitorChartType.utage
        ? SubMonitorChartDifficulty.utage
        : config.difficulty;
    final p = effectiveDiff.assetPrefix;
    final isUtage = effectiveDiff == SubMonitorChartDifficulty.utage;

    // 原生 394×616 尺寸居中于圆形主屏中轴（样图实测 top=216.0，使耳标顶=154、白底顶=716、卡底=828）
    const cardScale = 1.0;
    const cardW = 394.0 * cardScale;
    const cardX = (1080.0 - cardW) / 2.0;
    const cardY = 216.0;

    canvas.save();
    canvas.translate(cardX, cardY);
    canvas.scale(cardScale);

    // 卡片投影
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(2, 6, 390, 610),
        const Radius.circular(22),
      ),
      Paint()
        ..color = const Color(0x3D0D1F44)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
    );

    // 1) 主卡底板（UTG 底板 412×634 外扩 ±9px 以保持内部 394×616 内容对齐）
    final mBase = assets['assets/trackstart/UI_TST_MBase_$p.png'];
    if (mBase != null) {
      final dst = isUtage
          ? const Rect.fromLTWH(-9, -9, 412, 634)
          : const Rect.fromLTWH(0, 0, 394, 616);
      canvas.drawImageRect(
        mBase,
        Rect.fromLTWH(0, 0, mBase.width.toDouble(), mBase.height.toDouble()),
        dst,
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // 2) 顶部耳标 + ST/DX/宴/LONG 徽标（非宴谱时 Tab 精准对齐于 y = -62）
    if (!isUtage) {
      final tab = assets['assets/trackstart/UI_TST_MBase_${p}_Tab.png'];
      if (tab != null) {
        canvas.drawImageRect(
          tab,
          Rect.fromLTWH(0, 0, tab.width.toDouble(), tab.height.toDouble()),
          const Rect.fromLTWH(0, -62, 394, 92),
          Paint()..filterQuality = FilterQuality.high,
        );
      }

      final modeIconPath = config.chartType == SubMonitorChartType.deluxe
          ? (isCn
              ? 'assets/trackstart/UI_TST_Infoicon_DeluxeMode.png'
              : 'assets/submonitor/UI_UPE_Infoicon_DeluxeMode.png')
          : (isCn
              ? 'assets/trackstart/UI_TST_Infoicon_StandardMode.png'
              : 'assets/submonitor/UI_UPE_Infoicon_StandardMode.png');
      final modeIcon = assets[modeIconPath];
      if (!isCn && config.chartType == SubMonitorChartType.deluxe) {
        // 英文/官机 DX：纯白无灰边圆角胶囊 + 裁出彩色「でらっくす」文字填满耳标
        const earPillRect = Rect.fromLTWH(10, -53, 181, 43);
        final earRRect = RRect.fromRectAndRadius(
          earPillRect,
          const Radius.circular(21.5),
        );
        canvas.drawRRect(earRRect, Paint()..color = const Color(0xFFFFFFFF));
        if (modeIcon != null) {
          // UI_UPE_Infoicon_DeluxeMode.png (117×32) 彩色字体紧贴边界 [12..104, 6..23]
          const src = Rect.fromLTWH(11, 5, 95, 20);
          final aspect = src.width / src.height;
          const targetW = 136.0;
          canvas.drawImageRect(
            modeIcon,
            src,
            Rect.fromCenter(
              center: const Offset(99.5, -31.0),
              width: targetW,
              height: targetW / aspect,
            ),
            Paint()..filterQuality = FilterQuality.high,
          );
        }
      } else if (modeIcon != null) {
        final aspect = modeIcon.width / modeIcon.height;
        const targetW = 180.0;
        final mh = math.min(45.0, targetW / aspect);
        final mw = mh * aspect;
        canvas.drawImageRect(
          modeIcon,
          Rect.fromLTWH(
            0,
            0,
            modeIcon.width.toDouble(),
            modeIcon.height.toDouble(),
          ),
          Rect.fromCenter(
            center: const Offset(99.0, -31.5),
            width: mw,
            height: mh,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }

      if (config.isLong) {
        _drawLongBadge(canvas, const Offset(374, -26));
      }
    } else {
      // 宴会场模式：左上悬浮宴会场分类牌 + 可选 2P + 可选 LONG
      final utgBadge = assets['assets/submonitor/UI_TST_Infoicon_Utage.png'];
      const utgRect = Rect.fromLTWH(10, -48, 134, 36);
      if (utgBadge != null) {
        canvas.drawImageRect(
          utgBadge,
          Rect.fromLTWH(
            0,
            0,
            utgBadge.width.toDouble(),
            utgBadge.height.toDouble(),
          ),
          utgRect,
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      final kanji = config.utageKanji.trim().isEmpty
          ? '宴'
          : config.utageKanji.trim();
      final kanjiPainter = TextPainter(
        text: TextSpan(
          text: kanji,
          style: _rodinStyle(
            color: Colors.white,
            fontSize: kanji.runes.length > 1 ? 17 : 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout(maxWidth: 100);
      kanjiPainter.paint(
        canvas,
        Offset(
          utgRect.center.dx - kanjiPainter.width / 2,
          utgRect.center.dy - kanjiPainter.height / 2 - 0.5,
        ),
      );

      if (config.isUtageBuddy) {
        final buddy = assets[isCn
            ? 'assets/submonitor/UI_TST_Infoicon_Utage_2P_CN.png'
            : 'assets/submonitor/UI_TST_Infoicon_Utage_2P.png'];
        if (buddy != null) {
          canvas.drawImageRect(
            buddy,
            Rect.fromLTWH(
              0,
              0,
              buddy.width.toDouble(),
              buddy.height.toDouble(),
            ),
            const Rect.fromLTWH(142, -48, 134, 36),
            Paint()..filterQuality = FilterQuality.high,
          );
        }
      }
      if (config.isLong) {
        _drawLongBadge(canvas, const Offset(382, -30));
      }
    }

    // 3) 中央 320×320 曲绘框（UTG 内框 offset -9 后落在 (37, 31)，常规卡居中为 (37, 30)）
    final jacketRect = isUtage
        ? const Rect.fromLTWH(37, 31, 320, 320)
        : const Rect.fromLTWH(37, 30, 320, 320);
    if (jacket != null) {
      _drawImageCover(canvas, jacket!, jacketRect);
    } else {
      canvas.drawRect(jacketRect, Paint()..color = const Color(0xFF1F273B));
      final noCover = TextPainter(
        text: TextSpan(
          text: 'NO COVER',
          style: _rodinStyle(
            color: Colors.white54,
            fontSize: 22,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      noCover.paint(
        canvas,
        Offset(
          jacketRect.center.dx - noCover.width / 2,
          jacketRect.center.dy - noCover.height / 2,
        ),
      );
    }
    canvas.drawRect(
      jacketRect,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // 3.5) EN/JP 模式用对应纯色底盖住国服底图内置的中文难度字，改绘纯正日/英难度字
    if (!isCn) {
      _drawIntlDifficultyLabel(canvas, effectiveDiff);
    }

    // 4) 右下角圆弧 LV 标 + 等级数字
    final lvBg = assets['assets/trackstart/UI_TST_MBase_LV_$p.png'];
    if (lvBg != null) {
      canvas.drawImageRect(
        lvBg,
        Rect.fromLTWH(0, 0, lvBg.width.toDouble(), lvBg.height.toDouble()),
        const Rect.fromLTWH(219, 301, 173, 106),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    _drawCardLevel(canvas, effectiveDiff);

    // 5) 深蓝信息栏（上曲名 y=409..458，下曲师 y=459..498）
    final titleText = config.songTitle.trim().isEmpty
        ? 'Untitled'
        : config.songTitle.trim();
    _paintScaledText(
      canvas,
      text: titleText,
      style: _rodinStyle(
        color: Colors.white,
        fontSize: 20.0,
        fontWeight: FontWeight.w800,
        height: 1.0,
      ),
      anchorX: 197.0,
      centerY: 436,
      scaleX: 1.0,
      maxWidth: 356.0,
      minScaleX: 0.68,
      minFontSize: 13.0,
      ellipsis: '…',
    );
    final artistText = config.artist.trim().isEmpty ? '-' : config.artist.trim();
    _paintScaledText(
      canvas,
      text: artistText,
      style: _maruStyle(
        color: const Color(0xFFEDF4FF),
        fontSize: 18.2,
        fontWeight: FontWeight.w400,
        height: 1.0,
      ),
      anchorX: 197.0,
      centerY: 478.0,
      scaleX: 1.0,
      maxWidth: 376.0,
      minScaleX: 0.70,
      minFontSize: 11.0,
      ellipsis: '…',
    );

    // 6) 白色底部成绩区
    _drawFooterScoreArea(canvas, isCn);

    canvas.restore();
  }

  void _drawLongBadge(Canvas canvas, Offset rightCenter) {
    final longBase = assets['assets/submonitor/UI_CMN_Long_base_big.png'];
    final longText = assets['assets/submonitor/UI_CMN_Long_text_big.png'];
    if (longBase == null) return;
    const h = 28.0;
    final w = h * (longBase.width / longBase.height);
    final rect = Rect.fromLTWH(rightCenter.dx - w, rightCenter.dy - h / 2, w, h);
    canvas.drawImageRect(
      longBase,
      Rect.fromLTWH(0, 0, longBase.width.toDouble(), longBase.height.toDouble()),
      rect,
      Paint()..filterQuality = FilterQuality.high,
    );
    if (longText != null) {
      canvas.drawImageRect(
        longText,
        Rect.fromLTWH(0, 0, longText.width.toDouble(), longText.height.toDouble()),
        rect,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
  }

  void _drawIntlDifficultyLabel(Canvas canvas, SubMonitorChartDifficulty diff) {
    final bgColor = switch (diff) {
      SubMonitorChartDifficulty.basic => const Color(0xFF45C124),
      SubMonitorChartDifficulty.advanced => const Color(0xFFFFBA01),
      SubMonitorChartDifficulty.expert => const Color(0xFFFF5A66),
      SubMonitorChartDifficulty.master => const Color(0xFF9F51DC),
      SubMonitorChartDifficulty.remaster => const Color(0xFFE6E6E6),
      SubMonitorChartDifficulty.utage => const Color(0xFFFF65BF),
    };
    final tex = assets[_difficultyAsset(diff)];
    // 缺少单独的难度贴图时，保留底板自带的双语标识。
    if (tex == null) return;
    if (diff == SubMonitorChartDifficulty.utage) {
      canvas.drawRect(
        const Rect.fromLTWH(10, 352, 236, 53),
        Paint()..color = bgColor,
      );
    } else {
      canvas.drawRect(
        const Rect.fromLTWH(8, 352, 246, 53),
        Paint()..color = bgColor,
      );
    }

    final extracted = diff != SubMonitorChartDifficulty.utage;
    final w = tex.width * (extracted ? 0.79 : 0.455);
    canvas.drawImageRect(
      tex,
      Rect.fromLTWH(0, 0, tex.width.toDouble(), tex.height.toDouble()),
      Rect.fromCenter(
        center: const Offset(126, 378),
        width: w,
        height: tex.height * (extracted ? 0.79 : 0.525),
      ),
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  void _drawCardLevel(Canvas canvas, SubMonitorChartDifficulty diff) {
    final p = diff.assetPrefix;
    final parsed = _parseTrackLevelTokens(config.levelLabel, diff);
    final lvIcon = assets['assets/submonitor/UI_CMN_MusicLevel_${p}_14.png'];
    final plusImg = assets['assets/submonitor/UI_CMN_MusicLevel_${p}_10.png'];
    final qImg = assets['assets/submonitor/UI_CMN_MusicLevel_UTG_Question.png'];

    // 圆弧底板内框实测 x=[255..391], y=[338..406]；对齐实机 geom_14 与 sos_13+
    final hasSuffix = parsed.hasPlus || parsed.hasQuestion;
    final bool isTwoPlus = parsed.digits.length >= 2 && hasSuffix;
    final baseScale = isTwoPlus ? 0.95 : 0.98;
    final lvScale = isTwoPlus ? 0.84 : 0.88;
    final centerX = isTwoPlus ? 319.0 : 311.5;
    const bottomBaselineY = 397.0;

    // 48×60 精灵全部 10 个数字的实测不透明左右边界
    (double left, double right) digitBounds(String d) => switch (d) {
          '0' => (3.0, 42.0),
          '1' => (6.0, 33.0),
          '2' => (5.0, 42.0),
          '3' => (2.0, 41.0),
          '4' => (2.0, 43.0),
          '5' => (3.0, 42.0),
          '6' => (3.0, 42.0),
          '7' => (5.0, 42.0),
          '8' => (3.0, 43.0),
          '9' => (3.0, 42.0),
          _ => (3.0, 42.0),
        };

    final lvOpaqueW = 38.0 * lvScale; // [5..43]
    // 首位 1 的上挑笔画与 LV 之间另有透明留白，按可见字形收紧间距。
    final startsWithOne = parsed.digits.isNotEmpty && parsed.digits.first == '1';
    final lvGap = (startsWithOne ? -2.5 : 1.5) * baseScale;
    final digitGap = -3.0 * baseScale;
    final digitScaleX = baseScale * 0.94;

    var contentW = lvOpaqueW;
    if (parsed.digits.isNotEmpty) {
      contentW += lvGap;
      for (var i = 0; i < parsed.digits.length; i++) {
        final (l, r) = digitBounds(parsed.digits[i]);
        contentW += (r - l) * digitScaleX;
        if (i > 0) contentW += digitGap;
      }
    }
    if (parsed.hasPlus && plusImg != null) {
      contentW += 25.0 * baseScale * 0.84 - 5.0 * baseScale;
    } else if (parsed.hasQuestion && qImg != null) {
      final qs = parsed.digits.isEmpty ? baseScale : baseScale * 0.78;
      contentW += 36.0 * qs;
    }

    var curX = centerX - contentW / 2;

    if (lvIcon != null) {
      final w = lvIcon.width * lvScale;
      final h = lvIcon.height * lvScale;
      canvas.drawImageRect(
        lvIcon,
        Rect.fromLTWH(0, 0, lvIcon.width.toDouble(), lvIcon.height.toDouble()),
        Rect.fromLTWH(
          curX - 5.0 * lvScale,
          bottomBaselineY - 55.5 * lvScale,
          w,
          h,
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    curX += lvOpaqueW + lvGap;

    for (var i = 0; i < parsed.digits.length; i++) {
      final d = parsed.digits[i];
      final (l, r) = digitBounds(d);
      final dImg = assets['assets/submonitor/UI_CMN_MusicLevel_${p}_$d.png'];
      if (dImg != null) {
        final w = dImg.width * digitScaleX;
        final h = dImg.height * baseScale;
        canvas.drawImageRect(
          dImg,
          Rect.fromLTWH(0, 0, dImg.width.toDouble(), dImg.height.toDouble()),
          Rect.fromLTWH(
            curX - l * digitScaleX,
            bottomBaselineY - 55.5 * baseScale,
            w,
            h,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      curX += (r - l) * digitScaleX + digitGap;
    }

    if (parsed.hasPlus && plusImg != null) {
      final ps = baseScale * 0.84;
      canvas.drawImageRect(
        plusImg,
        Rect.fromLTWH(0, 0, plusImg.width.toDouble(), plusImg.height.toDouble()),
        Rect.fromLTWH(
          curX - digitGap - 5.0 * baseScale - 11.0 * ps,
          bottomBaselineY - 59.0 * baseScale,
          plusImg.width * ps,
          plusImg.height * ps,
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
    } else if (parsed.hasQuestion && qImg != null) {
      final qs = parsed.digits.isEmpty ? baseScale : baseScale * 0.78;
      canvas.drawImageRect(
        qImg,
        Rect.fromLTWH(0, 0, qImg.width.toDouble(), qImg.height.toDouble()),
        Rect.fromLTWH(
          curX - 4.0 * qs,
          bottomBaselineY - 53.0 * qs,
          qImg.width * qs,
          qImg.height * qs,
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
  }

  // 机台字体尚未就绪时，保留固定字位的数字贴图。
  void _drawScoreSprites(
    Canvas canvas,
    String text, {
    required Rect box,
    required Color color,
    bool dx = false,
  }) {
    final sheet = assets['assets/submonitor/UI_CMN_Num_26p.png'];
    if (sheet == null) return;
    final slash = assets['assets/trackstart/UI_TST_Text_Track_Slash.png'];
    final split = text.indexOf('/');
    double advance(int i) => switch (text[i]) {
      '.' => 6,
      '%' => 21,
      '/' => 12,
      _ => dx ? (i < split ? 12 : 11) : 16.5,
    };
    var width = 0.0;
    for (var i = 0; i < text.length; i++) {
      width += advance(i);
    }
    final scale = math.min(1.0, box.width / width);
    final paint = Paint()
      ..filterQuality = FilterQuality.high
      ..colorFilter = ColorFilter.mode(color, BlendMode.srcIn);
    canvas.save();
    canvas.translate(dx ? box.right - width * scale : box.center.dx - width * scale / 2,
        box.center.dy);
    canvas.scale(scale, 1);
    var x = 0.0;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      final step = advance(i);
      final cx = x + step / 2;
      x += step;
      if (ch == '/') {
        if (slash != null) {
          canvas.drawImageRect(
            slash,
            Rect.fromLTWH(0, 0, slash.width.toDouble(), slash.height.toDouble()),
            Rect.fromCenter(center: Offset(cx, 0), width: 7, height: 16),
            paint,
          );
        }
        continue;
      }
      final src = _numberSource(ch);
      final height = dx ? (i < split ? 15.5 : 14.0) : 17.0;
      final dst = switch (ch) {
        '.' => Rect.fromCenter(center: Offset(cx, 6.5), width: 4, height: 4),
        '%' => Rect.fromCenter(center: Offset(cx + 1, 0), width: 18, height: 17),
        '-' => Rect.fromCenter(center: Offset(cx, 0), width: step * 0.68, height: 3),
        _ => Rect.fromCenter(
          center: Offset(cx, dx && i > split ? 0.75 : 0),
          width: (step - 1.5) * src.width / 22,
          height: height,
        ),
      };
      canvas.drawImageRect(sheet, src, dst, paint);
    }
    canvas.restore();
  }

  void _drawFooterScoreArea(Canvas canvas, bool isCn) {
    final box01 = assets['assets/trackstart/UI_TST_MBase_Box_01.png'];
    final box02 = assets['assets/trackstart/UI_TST_MBase_Box_02.png'];

    // UI_TST_MBase_Box_01 (24×24) 四边各有 2px 透明边距，center 设为 [9,9..15,15]
    void drawBluePill(Rect dst) {
      if (box01 != null) {
        canvas.drawImageNine(
          box01,
          const Rect.fromLTRB(9, 9, 15, 15),
          dst,
          Paint()..filterQuality = FilterQuality.high,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(dst.deflate(2), const Radius.circular(6)),
          Paint()..color = const Color(0xFF225192),
        );
      }
    }

    // UI_TST_MBase_Box_02 (39×31) 原生高度 1:1 水平 3-slice，保留顶部融合区与第 7 行凹弧
    void drawTray3Slice(Rect dst) {
      if (box02 != null) {
        final iw = box02.width.toDouble();
        final ih = box02.height.toDouble();
        const leftCap = 16.0;
        const rightCap = 11.0;
        final midSrcW = iw - leftCap - rightCap;
        final midDstW = dst.width - leftCap - rightCap;
        final paint = Paint()..filterQuality = FilterQuality.high;
        canvas.drawImageRect(
          box02,
          Rect.fromLTWH(0, 0, leftCap, ih),
          Rect.fromLTWH(dst.left, dst.top, leftCap, dst.height),
          paint,
        );
        if (midDstW > 0 && midSrcW > 0) {
          canvas.drawImageRect(
            box02,
            Rect.fromLTWH(leftCap, 0, midSrcW, ih),
            Rect.fromLTWH(dst.left + leftCap, dst.top, midDstW, dst.height),
            paint,
          );
        }
        canvas.drawImageRect(
          box02,
          Rect.fromLTWH(iw - rightCap, 0, rightCap, ih),
          Rect.fromLTWH(dst.right - rightCap, dst.top, rightCap, dst.height),
          paint,
        );
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(dst.deflate(2), const Radius.circular(6)),
          Paint()..color = const Color(0xFF225192),
        );
      }
    }

    // 两个框的可见边距对称，直接从框中心定位，避免再叠加字体基线偏移。
    const achRect = Rect.fromLTWH(11, 504, 161, 31);
    const rankRect = Rect.fromLTWH(172, 504, 84, 31);
    drawBluePill(achRect);
    final score = config.showScore
        ? (config.achievement * 10000).round().clamp(0, 9999999)
        : 0;
    final fraction = (score % 10000).toString().padLeft(4, '0');
    final achievement = config.showScore ? '${score ~/ 10000}.$fraction%' : '---.----%';
    final scoreColor = config.showScore ? const Color(0xFFFFEC46) : Colors.white;
    if (fontFamily != null) {
      _paintScaledText(
        canvas,
        text: achievement,
        style: _rodinStyle(
          color: scoreColor,
          fontSize: 19,
          letterSpacing: 1.0,
          height: 1,
        ),
        anchorX: achRect.center.dx,
        // NewRodin 数字的可见中心比行框中心高约 3 像素。
        centerY: achRect.center.dy + 3,
        maxWidth: achRect.width - 18,
      );
    } else {
      _drawScoreSprites(
        canvas,
        achievement,
        box: achRect.deflate(8),
        color: scoreColor,
      );
    }

    drawBluePill(rankRect);
    if (config.showScore) {
      final rankImg = assets['assets/gamrank/${config.rankAssetKey}.png'];
      if (rankImg != null) {
        // 各评级图底部均有两行额外留白，保留描边和阴影。
        final src = Rect.fromLTWH(
          0, 0, rankImg.width.toDouble(), rankImg.height - 2.0,
        );
        const targetH = 22.0;
        final srcAspect = src.width / src.height;
        final rw = math.min(72.0, targetH * srcAspect);
        final drawH = rw / srcAspect;
        canvas.drawImageRect(
          rankImg,
          src,
          Rect.fromCenter(
            center: rankRect.center,
            width: rw,
            height: drawH,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }

    const dxRect = Rect.fromLTWH(11, 535, 246, 30);
    final row2CenterY = dxRect.center.dy;
    drawBluePill(dxRect);

    // L 型右下星星托盘先于文本绘制：5 星占满宽度，星数降低时自左向右收回，0 星完全不显示背景区域
    final litStars = config.showScore ? config.effectiveDxStars.clamp(0, 5) : 0;
    if (config.showScore && litStars > 0) {
      const starSz = 21.0;
      const starStep = 18.5;
      const rightMostCenterX = 243.5;
      const starCenterY = 572.5;
      const trayRight = 257.0;
      // 星星保持右对齐，只向左延伸托盘，给第一颗星留出圆角空间。
      final trayWidth = 15.0 + litStars * starStep;
      final starTrayRect = Rect.fromLTWH(
        trayRight - trayWidth,
        556.0,
        trayWidth,
        31.0,
      );
      drawTray3Slice(starTrayRect);

      final starAsset = litStars >= 5
          ? 'assets/trackstart/UI_MSS_DXScore_Star_03.png'
          : litStars >= 3
              ? 'assets/trackstart/UI_MSS_DXScore_Star_02.png'
              : 'assets/trackstart/UI_MSS_DXScore_Star_01.png';
      final litImg = assets[starAsset];
      if (litImg != null) {
        // 星星在托盘内右对齐：最右星锚定在 243.5，其余星依次向左排布
        for (var i = 0; i < litStars; i++) {
          final cx = rightMostCenterX - (litStars - 1 - i) * starStep;
          canvas.drawImageRect(
            litImg,
            Rect.fromLTWH(0, 0, litImg.width.toDouble(), litImg.height.toDouble()),
            Rect.fromCenter(
              center: Offset(cx, starCenterY),
              width: starSz,
              height: starSz,
            ),
            Paint()..filterQuality = FilterQuality.high,
          );
        }
      }
    }

    final dxLabelImg = assets[isCn
        ? 'assets/trackstart/UI_MSS_MBase_Text_DXscore.png'
        : 'assets/trackstart/UI_TST_Text_DXScore_EN.png'];
    if (dxLabelImg != null) {
      if (isCn) {
        canvas.drawImageRect(
          dxLabelImg,
          // 中文贴图左右各含 20 像素透明边距，按实际字形设置大小。
          const Rect.fromLTWH(20, 0, 48, 16),
          Rect.fromLTWH(24, row2CenterY - 11.5, 63, 21),
          Paint()..filterQuality = FilterQuality.high,
        );
      } else {
        final rawW = dxLabelImg.width * 0.52;
        final rawH = dxLabelImg.height * 0.55;
        canvas.drawImageRect(
          dxLabelImg,
          Rect.fromLTWH(
            0,
            0,
            dxLabelImg.width.toDouble(),
            dxLabelImg.height.toDouble(),
          ),
          Rect.fromLTWH(21.5, row2CenterY - rawH / 2, rawW, rawH),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }

    final dxValue = config.showScore ? config.dxScore.toString() : '----';
    const dxColor = Color(0xFFF0F7FF);
    final dxBox = Rect.fromLTWH(137, dxRect.top + 1, 112, dxRect.height);
    if (maruFontFamily != null || fontFamily != null) {
      // 当前分和斜杠用大字，满分用小字，两段共用基线并整体右对齐。
      final scoreLine = TextPainter(
        text: TextSpan(
          style: _maruStyle(color: dxColor, fontSize: 19, height: 1),
          children: [
            TextSpan(text: '$dxValue/'),
            TextSpan(
              text: ' ${config.maxDxScore}',
              style: const TextStyle(fontSize: 16),
            ),
          ],
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
      )..layout();
      final scale = math.min(1.0, dxBox.width / scoreLine.width);
      canvas.save();
      canvas.translate(dxBox.right, dxBox.center.dy - 1.5 - scoreLine.height / 2);
      canvas.scale(scale, 1);
      scoreLine.paint(canvas, Offset(-scoreLine.width, 0));
      canvas.restore();
      scoreLine.dispose();
    } else {
      _drawScoreSprites(
        canvas,
        '$dxValue/${config.maxDxScore}',
        box: dxBox,
        color: dxColor,
        dx: true,
      );
    }

    // ④ 左下 NOTES DESIGNER + 谱师名
    final ndLabelImg = assets[isCn
        ? 'assets/trackstart/UI_MSS_MBase_Text_NotesDesigner.png'
        : 'assets/trackstart/UI_TST_Text_NotesDesigner_EN.png'];
    if (ndLabelImg != null) {
      if (isCn) {
        canvas.drawImageRect(
          ndLabelImg,
          Rect.fromLTWH(
            0,
            0,
            ndLabelImg.width.toDouble(),
            ndLabelImg.height.toDouble(),
          ),
          const Rect.fromLTWH(13, 565, 132, 22),
          Paint()..filterQuality = FilterQuality.high,
        );
      } else {
        final rawW = ndLabelImg.width / 2.0;
        final rawH = ndLabelImg.height * 0.55;
        canvas.drawImageRect(
          ndLabelImg,
          Rect.fromLTWH(
            0,
            0,
            ndLabelImg.width.toDouble(),
            ndLabelImg.height.toDouble(),
          ),
          Rect.fromLTWH(16.0, 576.0 - rawH / 2, rawW, rawH),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }

    final charterStr =
        config.charter.trim().isEmpty ? '-' : config.charter.trim();
    _paintScaledText(
      canvas,
      text: charterStr,
      style: _maruStyle(
        color: const Color(0xFF6A7583),
        fontSize: 18.0,
        fontWeight: FontWeight.w400,
        height: 1.0,
      ),
      anchorX: 15.0,
      centerY: 595.0,
      align: TextAlign.left,
      scaleX: 1.0,
      maxWidth: 236.0,
      minScaleX: 0.65,
      minFontSize: 11.0,
      ellipsis: '…',
    );

    // ⑤ 右侧两枚圆形徽章 + 底部右对齐 BPM
    final blankBadge = assets['assets/trackstart/UI_MSS_MBase_Icon_Blank.png'];
    final clearImg = config.showScore && config.clearBadge.assetPath != null
        ? assets[config.clearBadge.assetPath!]
        : null;
    final syncImg = config.showScore && config.syncBadge.assetPath != null
        ? assets[config.syncBadge.assetPath!]
        : null;

    void drawRoundBadge(ui.Image? badge, Offset center) {
      if (badge != null) {
        // 80×80 圆形徽章含外圈装饰翅，绘制为 76×76 使双枚并行时不撞边
        final dst = Rect.fromCenter(center: center, width: 76, height: 76);
        canvas.drawImageRect(
          badge,
          Rect.fromLTWH(0, 0, badge.width.toDouble(), badge.height.toDouble()),
          dst,
          Paint()..filterQuality = FilterQuality.high,
        );
      } else if (blankBadge != null) {
        final dst = Rect.fromCenter(center: center, width: 67, height: 67);
        canvas.drawImageRect(
          blankBadge,
          Rect.fromLTWH(
            0,
            0,
            blankBadge.width.toDouble(),
            blankBadge.height.toDouble(),
          ),
          dst,
          Paint()..filterQuality = FilterQuality.high,
        );
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: center, width: 63, height: 63),
          Paint()..color = const Color(0xFFE6E8EC),
        );
      }
    }

    drawRoundBadge(clearImg, const Offset(291.5, 538.0));
    drawRoundBadge(syncImg, const Offset(355.5, 538.0));

    final bpm = config.bpmText.trim();
    // 仅补齐整数，保留变速区间和手动输入的小数。
    final bpmStr = bpm.isEmpty
        ? '-'
        : RegExp(r'^\d{1,2}$').hasMatch(bpm)
            ? bpm.padLeft(3, '0')
            : bpm;
    _paintScaledText(
      canvas,
      text: 'BPM $bpmStr',
      style: _maruStyle(
        color: const Color(0xFF545C66),
        fontSize: 18.0,
        fontWeight: FontWeight.w400,
        height: 1.0,
      ),
      anchorX: 370.0,
      centerY: 593.5,
      align: TextAlign.right,
      scaleX: 0.98,
      maxWidth: 115.0,
      minScaleX: 0.65,
      minFontSize: 12.0,
      ellipsis: '…',
    );
  }

  void _drawBottomMascot(Canvas canvas) {
    final mPath = TrackStartAssetCache.mascotAssetPath(config.mascot);
    if (mPath == null) return;
    final img = assets[mPath];
    if (img == null) return;

    final Rect dst;
    switch (config.mascot) {
      case TrackStartMascot.derakkumaWalk:
        final h = 148.0;
        final w = h * (img.width / img.height);
        dst = Rect.fromLTWH(540 - w / 2, 854, w, h);
        break;
      case TrackStartMascot.derakkumaStar:
        final h = 196.0;
        final w = h * (img.width / img.height);
        dst = Rect.fromLTWH(540 - w / 2, 834, w, h);
        break;
      case TrackStartMascot.derakkumaFront:
        final h = 178.0;
        final w = h * (img.width / img.height);
        dst = Rect.fromLTWH(540 - w / 2, 844, w, h);
        break;
      case TrackStartMascot.happychan:
        final w = 228.0;
        final h = w * (img.height / img.width);
        dst = Rect.fromLTWH(540 - w / 2, 915 - h / 2, w, h);
        break;
      case TrackStartMascot.none:
        return;
    }

    if (config.mascot != TrackStartMascot.derakkumaWalk) {
      // 脚底贴地椭圆阴影
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(dst.center.dx, dst.bottom - 6),
          width: dst.width * 0.62,
          height: 18,
        ),
        Paint()
          ..color = const Color(0x380D1B44)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }

    // 走路小白熊身后的卷曲电源线与插头尾巴
    if (config.mascot == TrackStartMascot.derakkumaWalk) {
      final tailStart = Offset(dst.right - 4, dst.bottom - 20);
      final cordPaint = Paint()
        ..color = const Color(0xFF1A1F2B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final cord = Path()
        ..moveTo(tailStart.dx, tailStart.dy)
        ..cubicTo(
          tailStart.dx + 14,
          tailStart.dy + 4,
          tailStart.dx + 22,
          tailStart.dy - 10,
          tailStart.dx + 14,
          tailStart.dy - 14,
        )
        ..cubicTo(
          tailStart.dx + 6,
          tailStart.dy - 16,
          tailStart.dx + 12,
          tailStart.dy + 5,
          tailStart.dx + 32,
          tailStart.dy - 2,
        );
      canvas.drawPath(cord, cordPaint);

      // 小插头
      final plugCenter = Offset(tailStart.dx + 36, tailStart.dy - 6);
      canvas.save();
      canvas.translate(plugCenter.dx, plugCenter.dy);
      canvas.rotate(-0.4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(-6, -5, 11, 10),
          const Radius.circular(2.5),
        ),
        Paint()..color = const Color(0xFF2B3240),
      );
      canvas.drawLine(
        const Offset(5, -2.5),
        const Offset(10, -2.5),
        Paint()
          ..color = const Color(0xFFB5C0D0)
          ..strokeWidth = 1.8,
      );
      canvas.drawLine(
        const Offset(5, 2.5),
        const Offset(10, 2.5),
        Paint()
          ..color = const Color(0xFFB5C0D0)
          ..strokeWidth = 1.8,
      );
      canvas.restore();
    }

    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  void _drawImageCover(Canvas canvas, ui.Image image, Rect dst) {
    final srcW = image.width.toDouble();
    final srcH = image.height.toDouble();
    final srcAspect = srcW / srcH;
    final dstAspect = dst.width / dst.height;

    Rect src;
    if (srcAspect > dstAspect) {
      final usedW = srcH * dstAspect;
      src = Rect.fromLTWH((srcW - usedW) / 2, 0, usedW, srcH);
    } else {
      final usedH = srcW / dstAspect;
      src = Rect.fromLTWH(0, (srcH - usedH) / 2, srcW, usedH);
    }
    canvas.drawImageRect(
      image,
      src,
      dst,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  @override
  bool shouldRepaint(covariant _TrackStartPainter oldDelegate) {
    return oldDelegate.config != config ||
        oldDelegate.jacket != jacket ||
        oldDelegate.fontFamily != fontFamily ||
        oldDelegate.maruFontFamily != maruFontFamily ||
        !mapEquals(oldDelegate.assets, assets);
  }
}

({List<String> digits, bool hasPlus, bool hasQuestion}) _parseTrackLevelTokens(
  String raw,
  SubMonitorChartDifficulty diff,
) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return (
      digits: diff == SubMonitorChartDifficulty.utage ? const [] : const ['1', '4'],
      hasPlus: diff != SubMonitorChartDifficulty.utage,
      hasQuestion: diff == SubMonitorChartDifficulty.utage,
    );
  }
  if (trimmed.contains('?')) {
    final digits = RegExp(r'\d')
        .allMatches(trimmed)
        .map((m) => m.group(0)!)
        .toList();
    return (digits: digits, hasPlus: false, hasQuestion: true);
  }
  var hasPlus = trimmed.endsWith('+');
  final asDouble = double.tryParse(trimmed);
  late String intStr;
  if (asDouble != null && trimmed.contains('.')) {
    final floored = asDouble.floor();
    intStr = floored.toString();
    final tenths = ((asDouble - floored) * 10).round();
    if (tenths >= 6) hasPlus = true;
  } else {
    intStr = trimmed.replaceAll(RegExp(r'\D'), '');
    if (intStr.isEmpty) intStr = '13';
  }
  return (digits: intStr.split(''), hasPlus: hasPlus, hasQuestion: false);
}
