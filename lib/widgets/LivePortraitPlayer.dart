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
  final String? voiceVersion;

  const LivePortraitBundle({
    required this.model,
    this.memoryImages,
    this.baseDirectoryPath,
    this.voicePack,
    this.voiceBaseDirectoryPath,
    this.voiceVersion,
  });

  bool get hasVoice => voicePack != null && voiceBaseDirectoryPath != null;

  /// 资源身份标识，用于判断切换立绘或更新语音包时是否需要重建缓存。
  String get identityKey =>
      '${model.id}|${baseDirectoryPath ?? "mem"}|${memoryImages?.length ?? 0}|${voiceBaseDirectoryPath ?? "novoice"}|${voiceVersion ?? ""}|${voicePack?.totalVoiceCount ?? 0}|${voicePack?.transcripts.length ?? 0}';
}

/// 播放器外部控制器，用于切换动作、语义互动、指定语音试听或暂停/恢复。
class LivePortraitController extends ChangeNotifier {
  String? _currentClipName;
  LivePortraitSemanticAction? _activeSemanticAction;
  bool _returnToDefaultWhenDone = false;
  bool _isPaused = false;
  int _commandRevision = 0;
  bool _commandPlayVoice = true;

  LivePortraitSemanticAction? _pendingSemanticAction;
  int _semanticRevision = 0;
  bool _semanticPlayVoice = true;

  String? _pendingVoicePath;
  bool _pendingVoiceAnimate = true;
  int _voiceRevision = 0;

  String? get currentClipName => _currentClipName;
  LivePortraitSemanticAction? get activeSemanticAction => _activeSemanticAction;
  bool get isPaused => _isPaused;
  int get commandRevision => _commandRevision;
  bool get commandPlayVoice => _commandPlayVoice;
  bool get returnToDefaultWhenDone => _returnToDefaultWhenDone;

  LivePortraitSemanticAction? get pendingSemanticAction =>
      _pendingSemanticAction;
  int get semanticRevision => _semanticRevision;
  bool get semanticPlayVoice => _semanticPlayVoice;

  String? get pendingVoicePath => _pendingVoicePath;
  bool get pendingVoiceAnimate => _pendingVoiceAnimate;
  int get voiceRevision => _voiceRevision;

  /// 请求播放指定原始动作；[returnToDefaultWhenDone] 为 true 时单次播完切回默认待机。
  void playClip(
    String name, {
    bool returnToDefaultWhenDone = false,
    bool playVoice = true,
  }) {
    _currentClipName = name;
    _returnToDefaultWhenDone = returnToDefaultWhenDone;
    _commandPlayVoice = playVoice;
    _commandRevision++;
    notifyListeners();
  }

  /// 触发面向玩家的语义动作（如 `fun` 自动衔接 Start → Loop → End 三段式机台动画）。
  void playSemanticAction(
    LivePortraitSemanticAction action, {
    bool playVoice = true,
  }) {
    _pendingSemanticAction = action;
    _semanticPlayVoice = playVoice;
    _semanticRevision++;
    notifyListeners();
  }

  /// 试听指定语音文件，并可选联动播放开心三段式动作（循环时长自适应语音长度）。
  void playVoiceFile(String relativeAudioPath, {bool animate = true}) {
    _pendingVoicePath = relativeAudioPath;
    _pendingVoiceAnimate = animate;
    _voiceRevision++;
    notifyListeners();
  }

  /// 触发一次随机互动动作（按完整语义动作抽取，绝不会单独抽到 0.17s 过渡帧）。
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

  /// 内部同步当前正在播放的动作名称与语义动作（避免额外递归命令）。
  void _syncActiveClip(
    String name, {
    required bool returnToDefault,
    LivePortraitSemanticAction? semanticAction,
  }) {
    if (_currentClipName == name &&
        _returnToDefaultWhenDone == returnToDefault &&
        _activeSemanticAction == semanticAction) {
      return;
    }
    _currentClipName = name;
    _returnToDefaultWhenDone = returnToDefault;
    _activeSemanticAction = semanticAction;
    notifyListeners();
  }
}

enum _ActionPhase { idle, welcome, funStart, funLoop, funEnd, sad, custom }

/// 纯自研 Flutter 动态立绘播放器（零 AGPL 依赖、零 Widget 树逐帧重建）。
class LivePortraitPlayer extends StatefulWidget {
  final LivePortraitBundle bundle;
  final LivePortraitController? controller;
  final bool interactive;
  final bool paused;
  final bool soundEnabled;
  final bool autoPlayWelcome;
  final BoxFit fit;
  final Alignment alignment;
  final ValueChanged<String>? onClipChanged;
  final ValueChanged<LivePortraitSemanticAction?>? onActionChanged;
  final ValueChanged<String?>? onVoiceChanged;

  const LivePortraitPlayer({
    super.key,
    required this.bundle,
    this.controller,
    this.interactive = true,
    this.paused = false,
    this.soundEnabled = true,
    this.autoPlayWelcome = false,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
    this.onClipChanged,
    this.onActionChanged,
    this.onVoiceChanged,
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
  _ActionPhase _phase = _ActionPhase.idle;
  bool _returnToDefault = false;
  int _loopRounds = 0;
  double _elapsedSeconds = 0.0;
  Duration? _lastTickElapsed;
  int _loadGen = 0;
  int _lastCommandRev = 0;
  int _lastSemanticRev = 0;
  int _lastVoiceRev = 0;
  int _lastRandomRev = 0;
  bool _appInForeground = true;
  bool _tickerModeEnabled = true;
  bool _reduceMotion = false;

  AudioPlayer? _audioPlayer;
  StreamSubscription<void>? _audioCompleteSub;
  Timer? _voiceSafetyTimer;
  int _audioGen = 0;
  bool _isVoicePlaying = false;
  String? _currentVoicePath;
  List<String> _voiceShuffleBag = <String>[];
  String? _lastPlayedVoice;
  String _voiceBagIdentity = '';

  LivePortraitModel get _model => widget.bundle.model;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    final ctrl = widget.controller;
    ctrl?.addListener(_onControllerChanged);
    _lastCommandRev = ctrl?.commandRevision ?? 0;
    _lastSemanticRev = ctrl?.semanticRevision ?? 0;
    _lastVoiceRev = ctrl?.voiceRevision ?? 0;
    _lastRandomRev = ctrl?.randomTriggerRevision ?? 0;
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
      final ctrl = widget.controller;
      ctrl?.addListener(_onControllerChanged);
      _lastCommandRev = ctrl?.commandRevision ?? 0;
      _lastSemanticRev = ctrl?.semanticRevision ?? 0;
      _lastVoiceRev = ctrl?.voiceRevision ?? 0;
      _lastRandomRev = ctrl?.randomTriggerRevision ?? 0;
    }
    if (oldWidget.soundEnabled && !widget.soundEnabled) {
      unawaited(_stopAudio());
    }
    if (oldWidget.bundle.identityKey != widget.bundle.identityKey) {
      unawaited(_stopAudio());
      _voiceShuffleBag = <String>[];
      _lastPlayedVoice = null;
      _voiceBagIdentity = '';
      _disposeImages(_images);
      _images = const {};
      _rebuildHierarchy();
      _selectInitialClip(allowAutoWelcome: widget.autoPlayWelcome);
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
    _voiceSafetyTimer?.cancel();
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

  String? _findClipByPrefix(String prefix) {
    final lower = prefix.toLowerCase();
    for (final clip in _model.clips) {
      if (clip.name.toLowerCase().startsWith(lower)) return clip.name;
    }
    return null;
  }

  LivePortraitSemanticAction? get _currentSemanticAction {
    return switch (_phase) {
      _ActionPhase.idle => LivePortraitSemanticAction.idle,
      _ActionPhase.welcome => LivePortraitSemanticAction.welcome,
      _ActionPhase.funStart ||
      _ActionPhase.funLoop ||
      _ActionPhase.funEnd =>
        LivePortraitSemanticAction.fun,
      _ActionPhase.sad => LivePortraitSemanticAction.sad,
      _ActionPhase.custom => _model.semanticActionForClip(_activeClipName),
    };
  }

  void _selectInitialClip({bool allowAutoWelcome = false}) {
    if (allowAutoWelcome &&
        !_reduceMotion &&
        _findClipByPrefix('navi_welcom') != null) {
      _startSemanticAction(
        LivePortraitSemanticAction.welcome,
        playVoice: true,
        returnToDefault: true,
      );
      return;
    }
    final requested = widget.controller?.currentClipName;
    if (requested != null && _model.clipByName(requested) != null) {
      _activeClipName = requested;
      _returnToDefault = widget.controller?.returnToDefaultWhenDone ?? false;
      _phase = switch (_model.semanticActionForClip(requested)) {
        LivePortraitSemanticAction.idle => _ActionPhase.idle,
        LivePortraitSemanticAction.welcome => _ActionPhase.welcome,
        LivePortraitSemanticAction.fun => _ActionPhase.funLoop,
        LivePortraitSemanticAction.sad => _ActionPhase.sad,
        null => _ActionPhase.custom,
      };
    } else {
      _activeClipName = _model.defaultClip;
      _returnToDefault = false;
      _phase = _ActionPhase.idle;
    }
    _loopRounds = 0;
    widget.controller?._syncActiveClip(
      _activeClipName,
      returnToDefault: _returnToDefault,
      semanticAction: _currentSemanticAction,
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
        final semantic = _model.semanticActionForClip(name);
        if (semantic == LivePortraitSemanticAction.fun) {
          _startSemanticAction(
            LivePortraitSemanticAction.fun,
            playVoice: ctrl.commandPlayVoice,
            returnToDefault: true,
          );
        } else {
          _activeClipName = name;
          _returnToDefault = ctrl.returnToDefaultWhenDone;
          _phase = switch (semantic) {
            LivePortraitSemanticAction.idle => _ActionPhase.idle,
            LivePortraitSemanticAction.welcome => _ActionPhase.welcome,
            LivePortraitSemanticAction.sad => _ActionPhase.sad,
            _ => _ActionPhase.custom,
          };
          _loopRounds = 0;
          _elapsedSeconds = 0.0;
          _lastTickElapsed = null;
          _notifyClipChanged();
          _frameNotifier.bump();
          if (ctrl.commandPlayVoice &&
              semantic != LivePortraitSemanticAction.idle) {
            unawaited(_playClipVoice(name));
          } else if (semantic == LivePortraitSemanticAction.idle) {
            // 主动切回待机时也不截断正在播放的语音。
          }
        }
      }
    }
    if (ctrl.semanticRevision != _lastSemanticRev) {
      _lastSemanticRev = ctrl.semanticRevision;
      final action = ctrl.pendingSemanticAction;
      if (action != null) {
        _startSemanticAction(
          action,
          playVoice: ctrl.semanticPlayVoice,
          returnToDefault: action != LivePortraitSemanticAction.idle,
        );
      }
    }
    if (ctrl.voiceRevision != _lastVoiceRev) {
      _lastVoiceRev = ctrl.voiceRevision;
      final voicePath = ctrl.pendingVoicePath;
      if (voicePath != null && voicePath.isNotEmpty) {
        if (ctrl.pendingVoiceAnimate) {
          _startSemanticAction(
            LivePortraitSemanticAction.fun,
            playVoice: false,
            returnToDefault: true,
          );
        }
        unawaited(_playSpecificVoice(voicePath));
      }
    }
    if (ctrl.randomTriggerRevision != _lastRandomRev) {
      _lastRandomRev = ctrl.randomTriggerRevision;
      _triggerRandomAction();
    }
    _syncTickerState();
  }

  /// 启动完整语义动作；`fun` 按官方机台顺序衔接 Start → Loop（自适应语音长度）→ End → Idle。
  /// [useRichVoicePool] 为 true 时统一从去重后的全量互动台词洗牌袋抽取，避免反复切回欢迎句或打断队列。
  void _startSemanticAction(
    LivePortraitSemanticAction action, {
    required bool playVoice,
    required bool returnToDefault,
    bool useRichVoicePool = false,
  }) {
    String? targetClip;
    _ActionPhase nextPhase;
    switch (action) {
      case LivePortraitSemanticAction.idle:
        targetClip = _model.defaultClip;
        nextPhase = _ActionPhase.idle;
      case LivePortraitSemanticAction.welcome:
        targetClip = _findClipByPrefix('navi_welcom') ?? _model.defaultClip;
        nextPhase = _ActionPhase.welcome;
      case LivePortraitSemanticAction.fun:
        final startClip = _model.clipByName('Navi_Fun_Start')?.name;
        final loopClip = _model.clipByName('Navi_Fun_Loop_01')?.name ??
            _findClipByPrefix('navi_fun');
        final endClip = _model.clipByName('Navi_Fun_End')?.name;
        if (startClip != null) {
          targetClip = startClip;
          nextPhase = _ActionPhase.funStart;
        } else if (loopClip != null) {
          targetClip = loopClip;
          nextPhase = _ActionPhase.funLoop;
        } else if (endClip != null) {
          targetClip = endClip;
          nextPhase = _ActionPhase.funEnd;
        } else {
          targetClip = _model.defaultClip;
          nextPhase = _ActionPhase.idle;
        }
      case LivePortraitSemanticAction.sad:
        targetClip = _model.clipByName('Navi_Sad_01')?.name ??
            _model.clipByName('Navi_Sad_02')?.name ??
            _findClipByPrefix('navi_sad') ??
            _model.defaultClip;
        nextPhase = _ActionPhase.sad;
    }

    if (targetClip.isEmpty) return;
    _activeClipName = targetClip;
    _phase = nextPhase;
    _returnToDefault = returnToDefault;
    _loopRounds = 0;
    _elapsedSeconds = 0.0;
    _lastTickElapsed = null;
    widget.controller?._syncActiveClip(
      _activeClipName,
      returnToDefault: _returnToDefault,
      semanticAction: _currentSemanticAction,
    );
    _notifyClipChanged();
    _frameNotifier.bump();

    if (playVoice && action != LivePortraitSemanticAction.idle) {
      if (useRichVoicePool) {
        unawaited(_playDistinctInteractionVoice());
      } else {
        final voiceKey = switch (action) {
          LivePortraitSemanticAction.welcome => 'Navi_Welcom',
          LivePortraitSemanticAction.sad => 'Navi_Sad_01',
          _ => 'Navi_Fun_Loop_01',
        };
        unawaited(_playClipVoice(voiceKey));
      }
    }
  }

  /// 点击立绘或点「互动」按钮：优先抽取开心/打招呼动作（避免随机抽到静默难过动作），
  /// 并统一使用全量去重台词洗牌袋，保证每次点击都说出不一样的话。
  void _triggerRandomAction() {
    final nonIdle = _model.availableSemanticActions
        .where((a) => a != LivePortraitSemanticAction.idle)
        .toList();
    final cheerful = nonIdle
        .where((a) => a != LivePortraitSemanticAction.sad)
        .toList();
    final available = cheerful.isNotEmpty ? cheerful : nonIdle;
    if (available.isEmpty) {
      final custom = _model.customClips;
      if (custom.isNotEmpty) {
        final pick = custom[_random.nextInt(custom.length)];
        _activeClipName = pick.name;
        _phase = _ActionPhase.custom;
        _returnToDefault = true;
        _loopRounds = 0;
        _elapsedSeconds = 0.0;
        _lastTickElapsed = null;
        widget.controller?._syncActiveClip(
          _activeClipName,
          returnToDefault: true,
          semanticAction: null,
        );
        _notifyClipChanged();
        _frameNotifier.bump();
        unawaited(_playDistinctInteractionVoice());
      } else {
        _startSemanticAction(
          LivePortraitSemanticAction.idle,
          playVoice: true,
          returnToDefault: false,
          useRichVoicePool: true,
        );
      }
      return;
    }

    final weighted = <LivePortraitSemanticAction>[];
    for (final action in available) {
      final count = switch (action) {
        LivePortraitSemanticAction.fun => 6,
        LivePortraitSemanticAction.welcome => 3,
        LivePortraitSemanticAction.sad => 1,
        LivePortraitSemanticAction.idle => 0,
      };
      for (var i = 0; i < count; i++) {
        weighted.add(action);
      }
    }
    final chosen = weighted[_random.nextInt(weighted.length)];
    _startSemanticAction(
      chosen,
      playVoice: true,
      returnToDefault: true,
      useRichVoicePool: true,
    );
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
    _audioCompleteSub?.cancel();
    _audioCompleteSub = player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      _voiceSafetyTimer?.cancel();
      _isVoicePlaying = false;
      _setCurrentVoicePath(null);
    });
    _audioPlayer = player;
    return player;
  }

  void _setCurrentVoicePath(String? path) {
    if (_currentVoicePath == path) return;
    _currentVoicePath = path;
    final cb = widget.onVoiceChanged;
    if (cb != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) cb(_currentVoicePath);
      });
    }
  }

  /// 洗牌抽取，确保连续点击能听遍全量语音而不连续重复同一句。
  String _pickNonRepeating(List<String> pool) {
    if (pool.length <= 1) return pool.first;
    final identity = '${widget.bundle.identityKey}|${pool.length}|${pool.first}';
    if (_voiceBagIdentity != identity || _voiceShuffleBag.isEmpty) {
      _voiceBagIdentity = identity;
      _voiceShuffleBag = List<String>.from(pool)..shuffle(_random);
      // 避免新一轮首句恰好撞上上一轮末句。
      if (_voiceShuffleBag.length > 1 &&
          _voiceShuffleBag.first == _lastPlayedVoice) {
        final swap = 1 + _random.nextInt(_voiceShuffleBag.length - 1);
        final tmp = _voiceShuffleBag[0];
        _voiceShuffleBag[0] = _voiceShuffleBag[swap];
        _voiceShuffleBag[swap] = tmp;
      }
    }
    final chosen = _voiceShuffleBag.removeAt(0);
    _lastPlayedVoice = chosen;
    return chosen;
  }

  Future<void> _playDistinctInteractionVoice() async {
    if (!widget.soundEnabled || !_appInForeground || !mounted) return;
    final pack = widget.bundle.voicePack;
    if (pack == null) return;
    final candidates = pack.distinctInteractionCandidates;
    if (candidates.isEmpty) return;

    final chosen = candidates.length == 1
        ? candidates.first
        : _pickNonRepeating(candidates);
    await _playSpecificVoice(chosen);
  }

  Future<void> _playClipVoice(String clipName) async {
    if (!widget.soundEnabled || !_appInForeground || !mounted) return;
    final pack = widget.bundle.voicePack;
    if (pack == null) return;
    final candidates = pack.candidatesForClip(clipName);
    if (candidates.isEmpty) return;

    final chosen = candidates.length == 1
        ? candidates.first
        : _pickNonRepeating(candidates);
    await _playSpecificVoice(chosen);
  }

  Future<void> _playSpecificVoice(String relativePath) async {
    if (!widget.soundEnabled || !_appInForeground || !mounted) return;
    final baseDir = widget.bundle.voiceBaseDirectoryPath;
    if (baseDir == null || baseDir.isEmpty) return;

    final gen = ++_audioGen;
    try {
      final safeRel = p.normalize(relativePath).replaceAll('\\', '/');
      if (safeRel.startsWith('..') || p.isAbsolute(safeRel)) return;
      final absPath = p.normalize(p.join(baseDir, safeRel));
      if (!p.isWithin(baseDir, absPath)) return;
      if (!await File(absPath).exists()) return;
      if (gen != _audioGen ||
          !mounted ||
          !widget.soundEnabled ||
          !_appInForeground) {
        return;
      }
      final player = await _ensureAudioPlayer();
      if (gen != _audioGen ||
          !mounted ||
          !widget.soundEnabled ||
          !_appInForeground) {
        return;
      }
      _voiceSafetyTimer?.cancel();
      await player.stop();
      _isVoicePlaying = true;
      _setCurrentVoicePath(safeRel);
      _voiceSafetyTimer = Timer(const Duration(seconds: 10), () {
        if (mounted && gen == _audioGen) {
          _isVoicePlaying = false;
          _setCurrentVoicePath(null);
        }
      });
      await player.play(DeviceFileSource(absPath));
    } catch (_) {
      if (gen == _audioGen) {
        _voiceSafetyTimer?.cancel();
        _isVoicePlaying = false;
        _setCurrentVoicePath(null);
      }
    }
  }

  Future<void> _stopAudio() async {
    _audioGen++;
    _voiceSafetyTimer?.cancel();
    _isVoicePlaying = false;
    _setCurrentVoicePath(null);
    final player = _audioPlayer;
    if (player == null) return;
    try {
      await player.stop();
    } catch (_) {}
  }

  void _disposeAudioPlayer() {
    _audioGen++;
    _voiceSafetyTimer?.cancel();
    _isVoicePlaying = false;
    _audioCompleteSub?.cancel();
    _audioCompleteSub = null;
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
    final clipCb = widget.onClipChanged;
    final actionCb = widget.onActionChanged;
    if (clipCb == null && actionCb == null) return;
    final clipSnapshot = _activeClipName;
    final actionSnapshot = _currentSemanticAction;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      clipCb?.call(clipSnapshot);
      actionCb?.call(actionSnapshot);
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

  void _returnToIdle() {
    // 切回默认待机时绝不停止 _audioPlayer，确保长语音完整播完！
    _activeClipName = _model.defaultClip;
    _phase = _ActionPhase.idle;
    _returnToDefault = false;
    _loopRounds = 0;
    _elapsedSeconds = 0.0;
    widget.controller?._syncActiveClip(
      _activeClipName,
      returnToDefault: false,
      semanticAction: LivePortraitSemanticAction.idle,
    );
    _notifyClipChanged();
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
      switch (_phase) {
        case _ActionPhase.funStart:
          final loopClip = _model.clipByName('Navi_Fun_Loop_01')?.name ??
              _findClipByPrefix('navi_fun');
          if (loopClip != null && loopClip != _activeClipName) {
            _activeClipName = loopClip;
            _phase = _ActionPhase.funLoop;
            _loopRounds = 0;
            _elapsedSeconds = 0.0;
            widget.controller?._syncActiveClip(
              _activeClipName,
              returnToDefault: true,
              semanticAction: LivePortraitSemanticAction.fun,
            );
            _notifyClipChanged();
          } else {
            _returnToIdle();
          }
        case _ActionPhase.funLoop:
          _loopRounds++;
          // 至少播满 1 轮，且只要语音仍在播放（上限 4 轮 ≈ 6s）就继续平滑循环，绝不提前中断动作。
          final shouldKeepLooping =
              _loopRounds < 1 || (_isVoicePlaying && _loopRounds < 4);
          if (shouldKeepLooping) {
            _elapsedSeconds = _elapsedSeconds % clip.duration;
          } else {
            final endClip = _model.clipByName('Navi_Fun_End')?.name;
            if (endClip != null) {
              _activeClipName = endClip;
              _phase = _ActionPhase.funEnd;
              _elapsedSeconds = 0.0;
              widget.controller?._syncActiveClip(
                _activeClipName,
                returnToDefault: true,
                semanticAction: LivePortraitSemanticAction.fun,
              );
              _notifyClipChanged();
            } else {
              _returnToIdle();
            }
          }
        case _ActionPhase.funEnd:
          _returnToIdle();
        case _ActionPhase.welcome:
          if (_returnToDefault && _model.defaultClip.isNotEmpty) {
            _returnToIdle();
          } else {
            _elapsedSeconds = clip.duration;
          }
        case _ActionPhase.sad:
          _loopRounds++;
          if (_returnToDefault &&
              !_isVoicePlaying &&
              _model.defaultClip.isNotEmpty) {
            _returnToIdle();
          } else if (_isVoicePlaying && _loopRounds < 3) {
            _elapsedSeconds = _elapsedSeconds % clip.duration;
          } else if (_returnToDefault && _model.defaultClip.isNotEmpty) {
            _returnToIdle();
          } else if (clip.loop) {
            _elapsedSeconds = _elapsedSeconds % clip.duration;
          } else {
            _elapsedSeconds = clip.duration;
          }
        case _ActionPhase.idle:
        case _ActionPhase.custom:
          if (_returnToDefault && _model.defaultClip.isNotEmpty) {
            _returnToIdle();
          } else if (clip.loop) {
            _elapsedSeconds = _elapsedSeconds % clip.duration;
          } else {
            _elapsedSeconds = clip.duration;
          }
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
          alignment: widget.alignment,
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
  final Alignment alignment;

  _LivePortraitPainter({
    required this.model,
    required this.images,
    required this.childrenByParent,
    required this.rootNodeIndices,
    required this.indexByNodeId,
    required this.activeClipName,
    required this.elapsedSeconds,
    required this.fit,
    required this.alignment,
    required Listenable repaint,
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final box = model.canvas;
    if (box.width <= 0 || box.height <= 0) return;

    final fitted = applyBoxFit(fit, Size(box.width, box.height), size);
    final scaleX = fitted.destination.width / fitted.source.width;
    final scaleY = fitted.destination.height / fitted.source.height;
    final scaledW = box.width * scaleX;
    final scaledH = box.height * scaleY;
    final offsetX =
        (size.width - scaledW) * (alignment.x + 1) / 2 - box.left * scaleX;
    final offsetY =
        (size.height - scaledH) * (alignment.y + 1) / 2 - box.top * scaleY;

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
      oldDelegate.model != model ||
      oldDelegate.fit != fit ||
      oldDelegate.alignment != alignment;
}
