import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:path/path.dart' as p;

import '../entity/LivePortrait/LivePortraitModel.dart';

/// 动态立绘资源束：既支持内存字节（示例模型），也支持磁盘目录加载及可选语音包。
class LivePortraitBundle {
  final LivePortraitModel model;
  final Map<String, Uint8List>? memoryImages;
  final String? baseDirectoryPath;
  final LivePortraitVoicePack? voicePack;
  final String? voiceBaseDirectoryPath;

  const LivePortraitBundle({
    required this.model,
    this.memoryImages,
    this.baseDirectoryPath,
    this.voicePack,
    this.voiceBaseDirectoryPath,
  });

  bool get hasVoice => voicePack != null && voiceBaseDirectoryPath != null;

  /// 资源身份标识，用于判断切换立绘或更新语音包时是否需要重建缓存。
  String get identityKey =>
      '${model.id}|${baseDirectoryPath ?? "mem"}|${memoryImages?.length ?? 0}|${voiceBaseDirectoryPath ?? "novoice"}';
}

/// 播放器外部控制器，用于切换动作、随机互动或暂停/恢复。
class LivePortraitController extends ChangeNotifier {
  String? _currentClipName;
  bool _returnToDefaultWhenDone = false;
  bool _isPaused = false;
  int _commandRevision = 0;

  String? get currentClipName => _currentClipName;
  bool get isPaused => _isPaused;
  int get commandRevision => _commandRevision;
  bool get returnToDefaultWhenDone => _returnToDefaultWhenDone;

  /// 请求播放指定动作；[returnToDefaultWhenDone] 为 true 时单次播完切回默认待机。
  void playClip(String name, {bool returnToDefaultWhenDone = false}) {
    _currentClipName = name;
    _returnToDefaultWhenDone = returnToDefaultWhenDone;
    _commandRevision++;
    notifyListeners();
  }

  /// 触发一次随机互动动作（内部依据当前模型动作列表选取）。
  int _randomTriggerRevision = 0;
  int get randomTriggerRevision => _randomTriggerRevision;

  void triggerRandomInteraction() {
    _randomTriggerRevision++;
    notifyListeners();
  }

  /// 暂停或恢复播放。
  void setPaused(bool paused) {
    if (_isPaused == paused) return;
    _isPaused = paused;
    notifyListeners();
  }

  /// 内部同步当前正在播放的动作名称（避免额外递归命令）。
  void _syncActiveClip(String name, {required bool returnToDefault}) {
    if (_currentClipName == name &&
        _returnToDefaultWhenDone == returnToDefault) {
      return;
    }
    _currentClipName = name;
    _returnToDefaultWhenDone = returnToDefault;
    notifyListeners();
  }
}

/// 纯自研 Flutter 动态立绘播放器（零 AGPL 依赖、零 Widget 树逐帧重建）。
class LivePortraitPlayer extends StatefulWidget {
  final LivePortraitBundle bundle;
  final LivePortraitController? controller;
  final bool interactive;
  final bool paused;
  final bool soundEnabled;
  final BoxFit fit;
  final ValueChanged<String>? onClipChanged;

  const LivePortraitPlayer({
    super.key,
    required this.bundle,
    this.controller,
    this.interactive = true,
    this.paused = false,
    this.soundEnabled = true,
    this.fit = BoxFit.contain,
    this.onClipChanged,
  });

  @override
  State<LivePortraitPlayer> createState() => _LivePortraitPlayerState();
}

class _LivePortraitPlayerState extends State<LivePortraitPlayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final math.Random _random = math.Random();
  final _frameNotifier = _PortraitFrameNotifier();

  late final Ticker _ticker;
  Map<String, ui.Image> _images = const {};
  Map<int, List<int>> _childrenByParent = const {};
  List<int> _rootNodeIndices = const [];
  Map<int, int> _indexByNodeId = const {};

  String _activeClipName = '';
  bool _returnToDefault = false;
  double _elapsedSeconds = 0.0;
  Duration? _lastTickElapsed;
  int _loadGen = 0;
  int _lastCommandRev = 0;
  int _lastRandomRev = 0;
  bool _appInForeground = true;
  bool _tickerModeEnabled = true;
  bool _reduceMotion = false;
  AudioPlayer? _audioPlayer;
  int _audioGen = 0;

  LivePortraitModel get _model => widget.bundle.model;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    widget.controller?.addListener(_onControllerChanged);
    _lastCommandRev = widget.controller?.commandRevision ?? 0;
    _lastRandomRev = widget.controller?.randomTriggerRevision ?? 0;
    _rebuildHierarchy();
    _selectInitialClip();
    unawaited(_loadTextures());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickerModeEnabled = TickerMode.valuesOf(context).enabled;
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _syncTickerState();
  }

  @override
  void didUpdateWidget(covariant LivePortraitPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller?.removeListener(_onControllerChanged);
      widget.controller?.addListener(_onControllerChanged);
      _lastCommandRev = widget.controller?.commandRevision ?? 0;
      _lastRandomRev = widget.controller?.randomTriggerRevision ?? 0;
    }
    if (oldWidget.soundEnabled && !widget.soundEnabled) {
      unawaited(_stopAudio());
    }
    if (oldWidget.bundle.identityKey != widget.bundle.identityKey) {
      unawaited(_stopAudio());
      _disposeImages(_images);
      _images = const {};
      _rebuildHierarchy();
      _selectInitialClip();
      _elapsedSeconds = 0.0;
      unawaited(_loadTextures());
    }
    _syncTickerState();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appInForeground = state == AppLifecycleState.resumed;
    if (!_appInForeground) {
      unawaited(_stopAudio());
    }
    _syncTickerState();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.controller?.removeListener(_onControllerChanged);
    _ticker.dispose();
    _disposeAudioPlayer();
    _disposeImages(_images);
    _images = const {};
    _frameNotifier.dispose();
    super.dispose();
  }

  void _disposeImages(Map<String, ui.Image> images) {
    for (final image in images.values) {
      image.dispose();
    }
  }

  void _rebuildHierarchy() {
    final nodes = _model.nodes;
    final indexMap = <int, int>{};
    final children = <int, List<int>>{};
    final roots = <int>[];
    for (var i = 0; i < nodes.length; i++) {
      indexMap[nodes[i].id] = i;
    }
    for (var i = 0; i < nodes.length; i++) {
      final parentId = nodes[i].parent;
      final parentIdx = indexMap[parentId];
      if (parentIdx == null) {
        roots.add(i);
      } else {
        (children[parentIdx] ??= <int>[]).add(i);
      }
    }
    _indexByNodeId = indexMap;
    _childrenByParent = children;
    _rootNodeIndices = roots;
  }

  void _selectInitialClip() {
    final requested = widget.controller?.currentClipName;
    if (requested != null && _model.clipByName(requested) != null) {
      _activeClipName = requested;
      _returnToDefault = widget.controller?.returnToDefaultWhenDone ?? false;
    } else {
      _activeClipName = _model.defaultClip;
      _returnToDefault = false;
    }
    widget.controller?._syncActiveClip(
      _activeClipName,
      returnToDefault: _returnToDefault,
    );
    _notifyClipChanged();
    _frameNotifier.bump();
  }

  void _onControllerChanged() {
    final ctrl = widget.controller;
    if (ctrl == null || !mounted) return;
    if (ctrl.commandRevision != _lastCommandRev) {
      _lastCommandRev = ctrl.commandRevision;
      final name = ctrl.currentClipName;
      if (name != null && _model.clipByName(name) != null) {
        _activeClipName = name;
        _returnToDefault = ctrl.returnToDefaultWhenDone;
        _elapsedSeconds = 0.0;
        _lastTickElapsed = null;
        _notifyClipChanged();
        _frameNotifier.bump();
        unawaited(_playClipVoice(name));
      }
    }
    if (ctrl.randomTriggerRevision != _lastRandomRev) {
      _lastRandomRev = ctrl.randomTriggerRevision;
      _triggerRandomAction();
    }
    _syncTickerState();
  }

  void _triggerRandomAction() {
    final actions = _model.actionClips;
    if (actions.isEmpty) {
      // 无独立互动动作时重播默认动作，仍提供即时反馈。
      if (_model.defaultClip.isEmpty) return;
      _activeClipName = _model.defaultClip;
      _returnToDefault = false;
    } else {
      final pick = actions[_random.nextInt(actions.length)];
      _activeClipName = pick.name;
      _returnToDefault = true;
    }
    _elapsedSeconds = 0.0;
    _lastTickElapsed = null;
    widget.controller?._syncActiveClip(
      _activeClipName,
      returnToDefault: _returnToDefault,
    );
    _notifyClipChanged();
    _frameNotifier.bump();
    unawaited(_playClipVoice(_activeClipName));
  }

  Future<AudioPlayer> _ensureAudioPlayer() async {
    final existing = _audioPlayer;
    if (existing != null) return existing;
    final player = AudioPlayer()..positionUpdater = null;
    await player.setAudioContext(
      AudioContext(
        android: const AudioContextAndroid(
          usageType: AndroidUsageType.game,
          audioFocus: AndroidAudioFocus.none,
        ),
        iOS: AudioContextIOS(
          options: const {AVAudioSessionOptions.mixWithOthers},
        ),
      ),
    );
    await player.setPlayerMode(PlayerMode.mediaPlayer);
    await player.setReleaseMode(ReleaseMode.stop);
    _audioPlayer = player;
    return player;
  }

  Future<void> _playClipVoice(String clipName) async {
    if (!widget.soundEnabled || !_appInForeground || !mounted) return;
    final pack = widget.bundle.voicePack;
    final baseDir = widget.bundle.voiceBaseDirectoryPath;
    if (pack == null || baseDir == null || baseDir.isEmpty) return;

    final candidates = pack.candidatesForClip(clipName);
    if (candidates.isEmpty) return;

    final gen = ++_audioGen;
    try {
      final existingPaths = <String>[];
      for (final rel in candidates) {
        final safeRel = p.normalize(rel).replaceAll('\\', '/');
        if (safeRel.startsWith('..') || p.isAbsolute(safeRel)) continue;
        final absPath = p.normalize(p.join(baseDir, safeRel));
        if (!p.isWithin(baseDir, absPath)) continue;
        if (await File(absPath).exists()) {
          existingPaths.add(absPath);
        }
      }
      if (existingPaths.isEmpty ||
          gen != _audioGen ||
          !mounted ||
          !widget.soundEnabled ||
          !_appInForeground) {
        return;
      }
      final chosen = existingPaths[_random.nextInt(existingPaths.length)];
      final player = await _ensureAudioPlayer();
      if (gen != _audioGen ||
          !mounted ||
          !widget.soundEnabled ||
          !_appInForeground) {
        return;
      }
      await player.stop();
      await player.play(DeviceFileSource(chosen));
    } catch (_) {
      // 音频播放失败静默降级，绝不中断动画渲染。
    }
  }

  Future<void> _stopAudio() async {
    _audioGen++;
    final player = _audioPlayer;
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
  }

  void _disposeAudioPlayer() {
    _audioGen++;
    final player = _audioPlayer;
    _audioPlayer = null;
    if (player == null) return;
    unawaited(
      player.stop().catchError((_) {}).whenComplete(() {
        unawaited(player.dispose().catchError((_) {}));
      }),
    );
  }

  void _notifyClipChanged() {
    final cb = widget.onClipChanged;
    if (cb == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) cb(_activeClipName);
    });
  }

  bool get _shouldAnimate =>
      _appInForeground &&
      _tickerModeEnabled &&
      !_reduceMotion &&
      !widget.paused &&
      !(widget.controller?.isPaused ?? false) &&
      _model.clips.isNotEmpty;

  void _syncTickerState() {
    if (_shouldAnimate) {
      if (!_ticker.isActive) {
        _lastTickElapsed = null;
        _ticker.start();
      }
    } else {
      if (_ticker.isActive) _ticker.stop();
      _lastTickElapsed = null;
      if (_reduceMotion) {
        _elapsedSeconds = 0.0;
      }
      _frameNotifier.bump();
    }
  }

  void _onTick(Duration elapsed) {
    if (_lastTickElapsed == null) {
      _lastTickElapsed = elapsed;
      return;
    }
    final dt = (elapsed - _lastTickElapsed!).inMicroseconds / 1000000.0;
    _lastTickElapsed = elapsed;
    if (dt <= 0 || dt > 0.25) return;

    final clip = _model.clipByName(_activeClipName);
    if (clip == null || clip.duration <= 0) {
      _frameNotifier.bump();
      return;
    }
    _elapsedSeconds += dt;
    if (_elapsedSeconds >= clip.duration) {
      if (_returnToDefault && _model.defaultClip.isNotEmpty) {
        _activeClipName = _model.defaultClip;
        _returnToDefault = false;
        _elapsedSeconds = 0.0;
        widget.controller?._syncActiveClip(
          _activeClipName,
          returnToDefault: false,
        );
        _notifyClipChanged();
      } else if (clip.loop) {
        _elapsedSeconds = _elapsedSeconds % clip.duration;
      } else {
        _elapsedSeconds = clip.duration;
      }
    }
    _frameNotifier.bump();
  }

  Future<void> _loadTextures() async {
    final gen = ++_loadGen;
    final bundle = widget.bundle;
    final paths = bundle.model.allImagePaths;
    final decoded = <String, ui.Image>{};
    try {
      for (final relPath in paths) {
        Uint8List? bytes;
        final mem = bundle.memoryImages;
        if (mem != null && mem.containsKey(relPath)) {
          bytes = mem[relPath];
        } else if (bundle.baseDirectoryPath != null) {
          final safeRel = p.normalize(relPath).replaceAll('\\', '/');
          if (safeRel.startsWith('..') || p.isAbsolute(safeRel)) continue;
          final file = File(p.join(bundle.baseDirectoryPath!, safeRel));
          if (await file.exists()) {
            bytes = await file.readAsBytes();
          }
        }
        if (bytes == null || bytes.isEmpty) continue;
        final codec = await ui.instantiateImageCodec(bytes);
        try {
          final frame = await codec.getNextFrame();
          if (gen != _loadGen || !mounted) {
            frame.image.dispose();
            _disposeImages(decoded);
            return;
          }
          decoded[relPath] = frame.image;
        } finally {
          codec.dispose();
        }
      }
    } catch (_) {
      // 单张或部分贴图解码失败时保留其余有效图层，不使播放器崩溃。
    }
    if (gen != _loadGen || !mounted) {
      _disposeImages(decoded);
      return;
    }
    final previous = _images;
    _images = decoded;
    _disposeImages(previous);
    _frameNotifier.bump();
    _syncTickerState();
  }

  @override
  Widget build(BuildContext context) {
    final canvas = RepaintBoundary(
      child: CustomPaint(
        painter: _LivePortraitPainter(
          model: _model,
          images: () => _images,
          childrenByParent: _childrenByParent,
          rootNodeIndices: _rootNodeIndices,
          indexByNodeId: _indexByNodeId,
          activeClipName: () => _activeClipName,
          elapsedSeconds: () => _elapsedSeconds,
          fit: widget.fit,
          repaint: _frameNotifier,
        ),
        child: const SizedBox.expand(),
      ),
    );
    if (!widget.interactive) return canvas;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _triggerRandomAction,
      child: canvas,
    );
  }
}

class _PortraitFrameNotifier extends ChangeNotifier {
  void bump() => notifyListeners();
}

class _NodePose {
  double x = 0;
  double y = 0;
  double rotDeg = 0;
  double sx = 1;
  double sy = 1;
  double w = 0;
  double h = 0;
  bool visible = true;
  double opacity = 1;
  double r = 1;
  double g = 1;
  double b = 1;
  int variantIndex = 0;
}

class _LivePortraitPainter extends CustomPainter {
  final LivePortraitModel model;
  final Map<String, ui.Image> Function() images;
  final Map<int, List<int>> childrenByParent;
  final List<int> rootNodeIndices;
  final Map<int, int> indexByNodeId;
  final String Function() activeClipName;
  final double Function() elapsedSeconds;
  final BoxFit fit;

  _LivePortraitPainter({
    required this.model,
    required this.images,
    required this.childrenByParent,
    required this.rootNodeIndices,
    required this.indexByNodeId,
    required this.activeClipName,
    required this.elapsedSeconds,
    required this.fit,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final box = model.canvas;
    if (box.width <= 0 || box.height <= 0) return;

    final fitted = applyBoxFit(fit, Size(box.width, box.height), size);
    final dstSize = fitted.destination;
    final scaleX = dstSize.width / box.width;
    final scaleY = dstSize.height / box.height;
    final offsetX = (size.width - dstSize.width) / 2 - box.left * scaleX;
    final offsetY = (size.height - dstSize.height) / 2 - box.top * scaleY;

    final nodes = model.nodes;
    final poses = List<_NodePose>.generate(nodes.length, (i) {
      final n = nodes[i];
      return _NodePose()
        ..x = n.x
        ..y = n.y
        ..rotDeg = n.rotDeg
        ..sx = n.sx
        ..sy = n.sy
        ..w = n.w
        ..h = n.h
        ..visible = n.visible
        ..opacity = n.opacity
        ..r = n.r
        ..g = n.g
        ..b = n.b
        ..variantIndex = n.variantIndex;
    });

    final clip = model.clipByName(activeClipName());
    final t = elapsedSeconds();
    if (clip != null) {
      for (final track in clip.tracks) {
        final idx = indexByNodeId[track.nodeId];
        if (idx == null) continue;
        final val = track.evaluate(t);
        final pose = poses[idx];
        switch (track.prop) {
          case LivePortraitTrackProp.x:
            pose.x = val;
          case LivePortraitTrackProp.y:
            pose.y = val;
          case LivePortraitTrackProp.rotDeg:
            pose.rotDeg = val;
          case LivePortraitTrackProp.sx:
            pose.sx = val;
          case LivePortraitTrackProp.sy:
            pose.sy = val;
          case LivePortraitTrackProp.w:
            pose.w = val;
          case LivePortraitTrackProp.h:
            pose.h = val;
          case LivePortraitTrackProp.visible:
            pose.visible = val >= 0.5;
          case LivePortraitTrackProp.opacity:
            pose.opacity = val.clamp(0.0, 1.0);
          case LivePortraitTrackProp.r:
            pose.r = val.clamp(0.0, 1.0);
          case LivePortraitTrackProp.g:
            pose.g = val.clamp(0.0, 1.0);
          case LivePortraitTrackProp.b:
            pose.b = val.clamp(0.0, 1.0);
          case LivePortraitTrackProp.variantIndex:
            pose.variantIndex = val.round();
        }
      }
    }

    final textureMap = images();
    final paint = Paint()..filterQuality = FilterQuality.medium;

    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(offsetX, offsetY);
    canvas.scale(scaleX, scaleY);

    void drawSubtree(int index, double parentAlpha) {
      final node = nodes[index];
      final pose = poses[index];
      final alpha = parentAlpha * pose.opacity;
      if (!pose.visible || alpha <= 0.001) return;

      canvas.save();
      canvas.translate(pose.x, pose.y);
      if (pose.rotDeg.abs() > 0.0001) {
        canvas.rotate(pose.rotDeg * math.pi / 180.0);
      }
      if ((pose.sx - 1.0).abs() > 0.0001 || (pose.sy - 1.0).abs() > 0.0001) {
        canvas.scale(pose.sx, pose.sy);
      }

      String? imageKey;
      if (node.variants.isNotEmpty) {
        final safeIdx = pose.variantIndex.clamp(0, node.variants.length - 1);
        imageKey = node.variants[safeIdx];
      } else {
        imageKey = node.image;
      }

      if (imageKey != null && pose.w > 0 && pose.h > 0) {
        final img = textureMap[imageKey];
        if (img != null) {
          final src = Rect.fromLTWH(
            0,
            0,
            img.width.toDouble(),
            img.height.toDouble(),
          );
          var dst = Rect.fromLTWH(
            -pose.w * node.px,
            -pose.h * node.py,
            pose.w,
            pose.h,
          );
          if (node.keepAspect && img.width > 0 && img.height > 0) {
            final imgRatio = img.width / img.height;
            final dstRatio = dst.width / dst.height;
            if (imgRatio > dstRatio) {
              final fittedH = dst.width / imgRatio;
              final dy = (dst.height - fittedH) * 0.5;
              dst = Rect.fromLTWH(dst.left, dst.top + dy, dst.width, fittedH);
            } else {
              final fittedW = dst.height * imgRatio;
              final dx = (dst.width - fittedW) * 0.5;
              dst = Rect.fromLTWH(dst.left + dx, dst.top, fittedW, dst.height);
            }
          }
          paint
            ..blendMode = node.blend == LivePortraitBlendMode.add
                ? BlendMode.plus
                : BlendMode.srcOver
            ..colorFilter = ColorFilter.mode(
              Color.fromARGB(
                (alpha * 255).round().clamp(0, 255),
                (pose.r * 255).round().clamp(0, 255),
                (pose.g * 255).round().clamp(0, 255),
                (pose.b * 255).round().clamp(0, 255),
              ),
              BlendMode.modulate,
            );
          canvas.drawImageRect(img, src, dst, paint);
        }
      }

      final childIndices = childrenByParent[index];
      if (childIndices != null) {
        for (final childIdx in childIndices) {
          drawSubtree(childIdx, alpha);
        }
      }
      canvas.restore();
    }

    for (final rootIdx in rootNodeIndices) {
      drawSubtree(rootIdx, 1.0);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _LivePortraitPainter oldDelegate) =>
      oldDelegate.model != model || oldDelegate.fit != fit;
}
