import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../audio/judgement_sound_bank.dart';
import '../audio/soloud_audio_player.dart';
import '../gameplay/gameplay_models.dart';
import '../ui/auto_play_mode.dart';
import '../ui/center_display_mode.dart';
import '../ui/components/simai_expressive_loading_indicator.dart';
import '../ui/components/simai_judgement_sound_volumes_panel.dart';
import '../ui/hit_effect_style.dart';
import '../ui/note_motion.dart';
import '../ui/note_style.dart';
import '../ui/simai_game.dart';
import '../ui/simai_player.dart';
import '../ui/simai_player_controls.dart';
import '../ui/utils/custom_file_probe.dart';
import 'video_export_models.dart';
import 'video_export_timeline.dart';
import 'video_exporter.dart';
import 'video_frame_renderer.dart';

/// A dedicated workspace for configuring, previewing, and monitoring exports.
///
/// Before an export starts, the page shows configuration and WYSIWYG preview
/// tabs. Once a task starts (or an existing [task] is supplied), those tabs are
/// replaced by a progress view. The route returns a [SimaiVideoExportResult]
/// after a successful export and returns null when it is closed while an export
/// is still running. Closing this page never cancels the task.
class SimaiVideoExportPage extends StatefulWidget {
  final SimaiPlayerController controller;
  final SimaiVideoMetadata metadata;
  final SimaiVideoExportOptions initialOptions;
  final SimaiVideoExportSettings? initialSettings;
  final ValueChanged<SimaiVideoExportSettings>? onSettingsChanged;
  final Future<String?> Function()? resolveAudioFilePath;
  final Future<String?> Function()? checkCachedPvFilePath;
  final SimaiVideoExportPvDownloader? downloadPvFilePath;
  final Widget Function(
    BuildContext context,
    String pvVideoPath,
    ValueListenable<double> timeListenable,
    bool isPlaying,
  )?
  pvPreviewBuilder;
  final bool initialUsePvBackground;
  final String? initialPvVideoPath;
  final SimaiVideoExportTask? task;
  final ValueChanged<SimaiVideoExportResult>? onVideoExported;

  /// 返回 null 表示已获授权，否则返回由宿主提供的权限提示。
  final Future<String?> Function()? requestGalleryPermission;

  final TextStyle? displayFont;
  final SimaiTextStyleResolver? textStyleResolver;
  final Future<void> Function()? prepareFonts;
  final SimaiCustomSettingBuilder? customNoteSkinSettingBuilder;
  final SimaiCustomSettingBuilder? customHitSoundSettingBuilder;
  final SimaiCustomSettingBuilder? customJudgementSoundSettingBuilder;
  final SimaiSwitchBuilder? switchBuilder;

  const SimaiVideoExportPage({
    super.key,
    required this.controller,
    required this.metadata,
    this.initialOptions = const SimaiVideoExportOptions(),
    this.initialSettings,
    this.onSettingsChanged,
    this.resolveAudioFilePath,
    this.checkCachedPvFilePath,
    this.downloadPvFilePath,
    this.pvPreviewBuilder,
    this.initialUsePvBackground = false,
    this.initialPvVideoPath,
    this.task,
    this.onVideoExported,
    this.requestGalleryPermission,
    this.displayFont,
    this.textStyleResolver,
    this.prepareFonts,
    this.customNoteSkinSettingBuilder,
    this.customHitSoundSettingBuilder,
    this.customJudgementSoundSettingBuilder,
    this.switchBuilder,
  });

  @override
  State<SimaiVideoExportPage> createState() => _SimaiVideoExportPageState();
}

class _SimaiVideoExportPageState extends State<SimaiVideoExportPage>
    with TickerProviderStateMixin {
  late final TabController _tabController;
  late final Ticker _previewTicker;
  late SimaiVideoQuality _quality;
  late SimaiVideoFrameRate _frameRate;
  late SimaiVideoCodec _codec;
  late bool _showHeader;
  late bool _includeMusic;
  late final bool _wasPlaying;
  late final Future<void> _pauseSourceFuture;

  final Map<(SimaiVideoQuality, SimaiVideoFrameRate, SimaiVideoCodec, bool), bool>
  _specSupport = {};
  int _supportCheckGeneration = 0;

  Size get _previewRenderSize =>
      _showHeader ? const Size(600, 720) : const Size(600, 600);
  SimaiPlayerController? _configurationController;
  SimaiPlayerController? _previewController;
  SimaiVideoFrameRenderer? _previewRenderer;
  SoLoudAudioPlayer? _previewMusicPlayer;
  String? _loadedPreviewMusicFile;
  String? _loadedPreviewMusicAsset;
  bool _previewMusicReady = false;
  bool _previewAudioPlayActive = false;
  AudioSource? _previewHitSource;
  String? _loadedPreviewHitPath;
  int _previewHitLoadGeneration = 0;
  final List<SoundHandle> _previewHitVoices = <SoundHandle>[];
  List<int> _previewHitEventsUs = const <int>[];
  int _previewHitIndex = 0;
  SimaiJudgementSoundBank? _previewJudgeSoundBank;
  SimaiCustomJudgementSounds? _loadedPreviewJudgeSounds;
  List<SimaiScheduledJudgeSfxEvent> _previewJudgeEvents =
      const <SimaiScheduledJudgeSfxEvent>[];
  int _previewJudgeIndex = 0;
  bool _resolvingAudio = false;
  Future<String?>? _audioResolveFuture;
  ui.Image? _previewImage;
  Object? _previewError;
  double _previewTime = 0;
  double _previewDuration = 0;
  final ValueNotifier<double> _previewTimeNotifier = ValueNotifier<double>(0.0);
  final ValueNotifier<double> _previewPvTimeNotifier = ValueNotifier<double>(
    0.0,
  );
  bool _usePvBackground = false;
  String? _pvVideoPath;
  bool _resolvingPv = false;
  double? _pvDownloadProgress;
  String? _pvDownloadStatus;
  int _pvResolveGeneration = 0;
  Duration? _lastTickElapsed;
  double? _queuedPreviewTime;
  bool _queuedResetWindow = false;
  bool _previewReady = false;
  bool _previewPlaying = false;
  bool _renderingPreview = false;
  Future<void>? _previewPrepareTask;
  Completer<void>? _previewRenderIdle;
  Timer? _previewRebuildTimer;
  Future<void> _previewRebuildChain = Future<void>.value();
  Future<void> _previewSyncChain = Future<void>.value();
  int _previewSettingsGeneration = 0;
  bool _loadingSupport = true;
  Object? _supportError;
  SimaiVideoExportTask? _task;
  SimaiVideoExportProgress? _taskProgress;
  SimaiVideoExportResult? _taskResult;
  Object? _taskError;
  StreamSubscription<SimaiVideoExportProgress>? _taskSubscription;
  Timer? _elapsedTimer;
  bool _startingExport = false;
  bool _savingToGallery = false;
  bool _sharingVideo = false;
  bool _savedToGallery = false;
  bool _shareSheetOpened = false;
  bool _localFileDeleted = false;
  bool _visualSectionExpanded = false;
  bool _audioSectionExpanded = false;
  bool _disposed = false;

  // 与宿主 B 方案一致的表面层级辅助色（纯 ThemeData 派生，不依赖宿主包）。
  Color _cardColor(ThemeData theme) => theme.brightness == Brightness.dark
      ? theme.colorScheme.surfaceContainer
      : theme.colorScheme.surfaceContainerLowest;

  Color _insetColor(ThemeData theme) => theme.brightness == Brightness.dark
      ? theme.colorScheme.surfaceContainerHigh
      : theme.colorScheme.surfaceContainer;

  Color _trackColor(ThemeData theme) => theme.brightness == Brightness.dark
      ? theme.colorScheme.surfaceContainerHighest
      : theme.colorScheme.surfaceContainerHigh;

  bool get _hasAudioSource {
    final settings = _settingsController;
    return (settings.audioFilePath != null &&
            settings.audioFilePath!.isNotEmpty) ||
        (settings.audioAsset != null && settings.audioAsset!.isNotEmpty);
  }

  bool get _audioEnabled => _includeMusic && _hasAudioSource;

  bool _isSpecSupported(
    SimaiVideoQuality quality,
    SimaiVideoFrameRate frameRate, [
    SimaiVideoCodec? codec,
  ]) => _specSupport[(quality, frameRate, codec ?? _codec, _showHeader)] == true;

  bool _isQualitySupported(SimaiVideoQuality quality) => SimaiVideoFrameRate
      .values
      .any((frameRate) => _isSpecSupported(quality, frameRate));

  bool _isFrameRateSupportedOnDevice(SimaiVideoFrameRate rate) =>
      SimaiVideoQuality.values.any(
        (q) => SimaiVideoCodec.values.any((c) => _isSpecSupported(q, rate, c)),
      );

  /// 按当前设备硬件能力筛选可选的导出帧率档位（保底保留 60fps 与当前选中项）。
  List<SimaiVideoFrameRate> get _visibleFrameRates {
    if (_loadingSupport) {
      return [
        for (final rate in SimaiVideoFrameRate.values)
          if (rate == SimaiVideoFrameRate.fps60 ||
              rate == SimaiVideoFrameRate.fps120 ||
              rate == _frameRate)
            rate,
      ];
    }
    return [
      for (final rate in SimaiVideoFrameRate.values)
        if (_isFrameRateSupportedOnDevice(rate) ||
            rate == SimaiVideoFrameRate.fps60 ||
            rate == _frameRate)
          rate,
    ];
  }

  /// 为指定分辨率和编码寻找不超过 [preferred] 的最高受支持帧率。
  SimaiVideoFrameRate _bestFallbackFrameRate(
    SimaiVideoQuality quality,
    SimaiVideoCodec codec,
    SimaiVideoFrameRate preferred,
  ) {
    if (_isSpecSupported(quality, preferred, codec)) return preferred;
    for (final rate in SimaiVideoFrameRate.values.reversed) {
      if (rate.fps <= preferred.fps && _isSpecSupported(quality, rate, codec)) {
        return rate;
      }
    }
    for (final rate in SimaiVideoFrameRate.values) {
      if (_isSpecSupported(quality, rate, codec)) return rate;
    }
    return SimaiVideoFrameRate.fps60;
  }

  bool get _selectedQualitySupported =>
      _isSpecSupported(_quality, _frameRate, _codec);

  SimaiPlayerController get _settingsController =>
      _configurationController ?? widget.controller;

  SimaiVideoExportOptions get _selectedOptions {
    final settings = _settingsController;
    final useMusic = _includeMusic && _hasAudioSource;
    final selectedAudioMode = !useMusic
        ? SimaiVideoAudioMode.silent
        : (settings.hitSoundEnabled || settings.judgementSoundEnabled)
        ? SimaiVideoAudioMode.musicAndHitSounds
        : SimaiVideoAudioMode.musicOnly;
    return widget.initialOptions.copyWith(
      quality: _quality,
      frameRate: _frameRate,
      codec: _codec,
      showHeader: _showHeader,
      audioMode: selectedAudioMode,
      hitSoundEnabled: useMusic && settings.hitSoundEnabled,
      judgementSoundEnabled: useMusic && settings.judgementSoundEnabled,
      showCornerInfo: settings.showCornerInfo,
      showDetailedPerformanceInfo: settings.showDetailedPerformanceInfo,
      pvVideoPath: _usePvBackground ? _pvVideoPath : null,
      clearPvVideoPath: !_usePvBackground || _pvVideoPath == null,
      saveToGallery: true,
    );
  }

  int get _estimatedFileSizeBytes =>
      SimaiVideoExporter.instance.estimateFileSizeBytes(
        controller: _settingsController,
        options: _selectedOptions,
      );

  @override
  void initState() {
    super.initState();
    SimaiVideoExporter.instance.registerExportPageOpened();
    final activeTask =
        widget.task ??
        SimaiVideoExporter.instance.activeTask ??
        SimaiVideoExporter.instance.lastCompletedTask;
    final initialSettings = widget.initialSettings;
    _quality =
        activeTask?.options.quality ??
        initialSettings?.quality ??
        widget.initialOptions.quality;
    _frameRate =
        activeTask?.options.frameRate ??
        initialSettings?.frameRate ??
        widget.initialOptions.frameRate;
    _codec =
        activeTask?.options.codec ??
        initialSettings?.codec ??
        widget.initialOptions.codec;
    _showHeader =
        activeTask?.options.showHeader ??
        initialSettings?.showHeader ??
        widget.initialOptions.showHeader;
    _includeMusic = activeTask != null
        ? activeTask.options.audioMode != SimaiVideoAudioMode.silent
        : initialSettings?.includeMusic ??
              (widget.initialOptions.audioMode != SimaiVideoAudioMode.silent);
    // 接管进行中/已完成任务时沿用任务内的 PV 配置；新建导出时与选择难度对话框中的「使用 PV」开关保持一致。
    final activeTaskPvPath = activeTask?.options.pvVideoPath;
    bool needResolveInitialPv = false;
    if (activeTask != null) {
      if (activeTaskPvPath != null && activeTaskPvPath.isNotEmpty) {
        _usePvBackground = true;
        _pvVideoPath = activeTaskPvPath;
      }
    } else if (widget.initialUsePvBackground) {
      final initialPath = widget.initialPvVideoPath;
      if (initialPath != null && initialPath.isNotEmpty) {
        _usePvBackground = true;
        _pvVideoPath = initialPath;
      } else if (widget.checkCachedPvFilePath != null) {
        _usePvBackground = true;
        needResolveInitialPv = true;
      }
    }
    if (activeTask == null) {
      final configuration = createSimaiVideoExportControllerSnapshot(
        widget.controller,
      );
      if (initialSettings != null) {
        initialSettings.applyTo(configuration);
      } else {
        configuration.hitSoundEnabled =
            _includeMusic &&
            (widget.initialOptions.hitSoundEnabled ??
                widget.controller.hitSoundEnabled);
        configuration.judgementSoundEnabled =
            _includeMusic &&
            (widget.initialOptions.judgementSoundEnabled ??
                widget.controller.judgementSoundEnabled);
        configuration.showCornerInfo =
            widget.initialOptions.showCornerInfo ??
            widget.controller.showCornerInfo;
        configuration.showDetailedPerformanceInfo =
            widget.initialOptions.showDetailedPerformanceInfo ??
            widget.controller.showDetailedPerformanceInfo;
      }
      _configurationController = configuration;
    }
    _syncPreviewPvTime();
    _wasPlaying = widget.controller.isPlaying;
    _pauseSourceFuture = _wasPlaying
        ? widget.controller.pause()
        : Future<void>.value();
    _tabController = TabController(length: 2, vsync: this)
      ..addListener(_handleTabChanged);
    _previewTicker = createTicker(_handlePreviewTick);
    if (activeTask != null) {
      _loadingSupport = false;
      _attachTask(activeTask);
    } else {
      unawaited(_loadQualitySupport());
      _startPreviewPreparation();
      if (needResolveInitialPv) {
        unawaited(_resolveInitialPvBackground());
      }
      if (_includeMusic && !_hasAudioSource) {
        unawaited(_ensureMusicResolved(notifyOnMissing: false));
      } else if (_includeMusic) {
        unawaited(_preparePreviewAudio());
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    SimaiVideoExporter.instance.registerExportPageClosed();
    _tabController
      ..removeListener(_handleTabChanged)
      ..dispose();
    _previewTicker.dispose();
    _previewSettingsGeneration++;
    _previewRebuildTimer?.cancel();
    _taskSubscription?.cancel();
    _elapsedTimer?.cancel();
    _queuedPreviewTime = null;
    _queuedResetWindow = false;
    _previewImage?.dispose();
    _previewImage = null;
    _previewTimeNotifier.dispose();
    _previewPvTimeNotifier.dispose();
    unawaited(_disposePreviewAudio());
    unawaited(_disposePreviewResourcesWhenIdle());
    _configurationController?.dispose();
    _configurationController = null;
    if (_wasPlaying) {
      unawaited(_restoreSourcePlayback());
    }
    super.dispose();
  }

  Future<void> _loadQualitySupport() async {
    final generation = ++_supportCheckGeneration;
    // 一次检查有信息栏和无信息栏的实际尺寸，切换时直接使用对应结果。
    final specs =
        <(SimaiVideoQuality, SimaiVideoFrameRate, SimaiVideoCodec, bool)>[
          for (final showHeader in [_showHeader, !_showHeader])
            for (final codec in SimaiVideoCodec.values)
              for (final quality in SimaiVideoQuality.values)
                for (final frameRate in SimaiVideoFrameRate.values)
                  (quality, frameRate, codec, showHeader),
        ];
    late final List<bool> support;
    try {
      support = await Future.wait(
        specs.map(
          (spec) => SimaiVideoExporter.instance.isSupported(
            quality: spec.$1,
            frameRate: spec.$2,
            codec: spec.$3,
            showHeader: spec.$4,
          ),
        ),
      );
    } catch (error) {
      if (!mounted || generation != _supportCheckGeneration) return;
      setState(() {
        _supportError = error;
        _loadingSupport = false;
      });
      return;
    }
    if (!mounted || generation != _supportCheckGeneration) return;
    setState(() {
      _specSupport.clear();
      for (var index = 0; index < specs.length; index++) {
        _specSupport[specs[index]] = support[index];
      }
      _selectSupportedQuality();
      _loadingSupport = false;
    });
  }

  void _selectSupportedQuality() {
    if (_selectedQualitySupported) return;
    // 优先保留当前画面规格与编码器，再回落到另一编码器或其它画面规格。
    const fallbackRate = SimaiVideoFrameRate.fps60;
    if (_isSpecSupported(_quality, fallbackRate, _codec)) {
      _frameRate = fallbackRate;
      return;
    }
    final otherCodec = _codec == SimaiVideoCodec.hevc
        ? SimaiVideoCodec.h264
        : SimaiVideoCodec.hevc;
    if (_isSpecSupported(_quality, _frameRate, otherCodec)) {
      _codec = otherCodec;
      return;
    }
    for (final quality in SimaiVideoQuality.values) {
      if (_isSpecSupported(quality, fallbackRate, _codec)) {
        _quality = quality;
        _frameRate = fallbackRate;
        return;
      }
    }
    for (final entry in _specSupport.entries) {
      final (quality, frameRate, codec, showHeader) = entry.key;
      if (showHeader != _showHeader || !entry.value) continue;
      _quality = quality;
      _frameRate = frameRate;
      _codec = codec;
      return;
    }
  }

  Future<void> _resolveInitialPvBackground() async {
    if (_disposed || !_usePvBackground || _pvVideoPath != null) return;
    if (mounted) setState(() => _resolvingPv = true);
    try {
      final path = await widget.checkCachedPvFilePath?.call();
      if (_disposed || !mounted || !_usePvBackground) return;
      if (path != null && path.isNotEmpty) {
        setState(() => _pvVideoPath = path);
        _syncPreviewPvTime();
        _schedulePreviewRebuild();
      } else {
        // 选择难度对话框虽开启了使用 PV，但本地未缓存可用 PV（如该曲无 PV），自动关闭避免空跑。
        setState(() {
          _usePvBackground = false;
          _pvVideoPath = null;
        });
      }
    } finally {
      if (mounted) setState(() => _resolvingPv = false);
    }
  }

  Future<void> _preparePreview() async {
    try {
      await _pauseSourceFuture;
      if (_disposed) return;
      if (mounted) {
        setState(() {
          _previewError = null;
          _previewReady = false;
        });
      }
      final previewController = createSimaiVideoExportControllerSnapshot(
        _settingsController,
      );
      final renderer = SimaiVideoFrameRenderer(
        controller: previewController,
        metadata: widget.metadata,
        quality: SimaiVideoQuality.hd720,
        initialFrameRate: _frameRate,
        outputSize: _previewRenderSize,
        displayFont: widget.displayFont,
        textStyleResolver: widget.textStyleResolver,
        prepareFonts: widget.prepareFonts,
        transparentContentBackground:
            _usePvBackground && (_pvVideoPath?.isNotEmpty ?? false),
        showHeader: _showHeader,
      );
      _previewController = previewController;
      _previewRenderer = renderer;
      await renderer.prepare();
      if (_disposed) return;
      // 准备期间用户可能又改了显示选项或帧率，立刻对齐一次最新快照再出首帧。
      await renderer.syncVisualSettings(
        _settingsController,
        frameRate: _frameRate,
      );
      if (_disposed) return;
      _previewDuration = renderer.visualDuration;
      if (_previewTime > _previewDuration) {
        _previewTime = _previewDuration;
      }
      _previewTimeNotifier.value = _previewTime;
      _syncPreviewPvTime();
      _previewReady = true;
      _queuePreviewFrame(resetWindow: true);
      if (mounted) setState(() {});
    } catch (error) {
      if (!mounted) return;
      setState(() => _previewError = error);
    } finally {
      _previewPrepareTask = null;
    }
  }

  void _startPreviewPreparation() {
    if (_disposed || _previewPrepareTask != null) return;
    _previewPrepareTask = _preparePreview();
  }

  void _handleTabChanged() {
    if (_tabController.index != 1 && _previewPlaying) {
      _setPreviewPlaying(false);
    }
    if (_tabController.index == 1 && _previewReady && !_disposed) {
      // 切回预览页时确保最新帧率与可视设置已落到预览画布。
      _syncPreviewVisualSettingsNow();
    }
  }

  void _syncPreviewPvTime() {
    final settings = _settingsController;
    _previewPvTimeNotifier.value =
        (_previewTime - settings.effectiveMusicOffsetSeconds) -
        (settings.pvOffsetMs / 1000.0);
  }

  void _handlePreviewTick(Duration elapsed) {
    if (!_previewPlaying || !_previewReady) return;
    final previous = _lastTickElapsed;
    _lastTickElapsed = elapsed;
    if (previous == null) return;
    final delta = (elapsed - previous).inMicroseconds / 1000000.0;
    if (!delta.isFinite || delta <= 0) return;
    _previewTime += delta;
    if (_previewDuration > 0 && _previewTime >= _previewDuration) {
      _previewTime = _previewDuration;
      _previewTimeNotifier.value = _previewTime;
      _syncPreviewPvTime();
      _setPreviewPlaying(false);
    } else {
      _previewTimeNotifier.value = _previewTime;
      _syncPreviewPvTime();
      _advancePreviewAudio();
    }
    _queuePreviewFrame();
  }

  void _setPreviewPlaying(bool value) {
    if (!_previewReady || _previewPlaying == value) return;
    if (value &&
        _previewDuration > 0 &&
        _previewTime >= _previewDuration - 1e-6) {
      _previewTime = 0;
      _previewTimeNotifier.value = 0;
      _syncPreviewPvTime();
      _queuePreviewFrame(resetWindow: true);
    }
    setState(() => _previewPlaying = value);
    _lastTickElapsed = null;
    if (value) {
      _previewTicker.start();
      unawaited(_startPreviewAudioPlayback());
    } else {
      _previewTicker.stop();
      unawaited(_pausePreviewAudioPlayback());
    }
  }

  Future<void> _seekPreview(double time, {bool syncAudio = true}) async {
    if (!_previewReady || _disposed) return;
    final total = _previewDuration > 0 ? _previewDuration : 0.0;
    final clamped = time.isFinite ? time.clamp(0.0, total).toDouble() : 0.0;
    _previewTime = clamped;
    _previewTimeNotifier.value = clamped;
    _syncPreviewPvTime();
    final targetUs = (clamped * 1000000).round();
    _previewHitIndex = _lowerBoundHitEvent(targetUs);
    _previewJudgeIndex = _lowerBoundJudgeEvent(targetUs);
    _queuePreviewFrame(resetWindow: true);
    if (!syncAudio || !_includeMusic || !_previewMusicReady) return;
    final musicSeconds =
        clamped - _settingsController.effectiveMusicOffsetSeconds;
    if (_previewPlaying) {
      if (musicSeconds >= 0) {
        _previewAudioPlayActive = true;
        await _seekAndPlayPreviewMusic(musicSeconds);
      } else {
        _previewAudioPlayActive = false;
        await _seekPreviewMusic(0);
      }
    } else {
      _previewAudioPlayActive = false;
      await _seekPreviewMusic(math.max(0.0, musicSeconds));
    }
  }

  void _restartPreview() {
    if (!_previewReady) return;
    _setPreviewPlaying(false);
    unawaited(_seekPreview(0.0, syncAudio: true));
  }

  void _previousPreviewMeasure() {
    if (!_previewReady) return;
    final target = _settingsController.computePreviousMeasureTime(_previewTime);
    unawaited(_seekPreview(target, syncAudio: true));
  }

  void _nextPreviewMeasure() {
    if (!_previewReady) return;
    final target = _settingsController.computeNextMeasureTime(_previewTime);
    unawaited(_seekPreview(target, syncAudio: true));
  }

  void _queuePreviewFrame({bool resetWindow = false}) {
    if (!_previewReady || _disposed) return;
    _queuedPreviewTime = _previewTime;
    _queuedResetWindow = _queuedResetWindow || resetWindow;
    if (!_renderingPreview) unawaited(_drainPreviewFrames());
  }

  Future<void> _drainPreviewFrames() async {
    final renderer = _previewRenderer;
    if (renderer == null) return;
    _renderingPreview = true;
    final renderIdle = Completer<void>();
    _previewRenderIdle = renderIdle;
    try {
      while (!_disposed && _queuedPreviewTime != null) {
        final frameTime = _queuedPreviewTime!;
        final resetWindow = _queuedResetWindow;
        _queuedPreviewTime = null;
        _queuedResetWindow = false;
        final image = await renderer.renderImageFrame(
          frameTime,
          resetWindow: resetWindow,
          stepDelta: 1.0 / _frameRate.fps,
        );
        if (!mounted) {
          image.dispose();
          return;
        }
        final previous = _previewImage;
        setState(() {
          _previewImage = image;
          _previewError = null;
        });
        if (previous != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            previous.dispose();
          });
        }
      }
    } catch (error) {
      if (mounted) setState(() => _previewError = error);
    } finally {
      _renderingPreview = false;
      if (!renderIdle.isCompleted) renderIdle.complete();
      if (!_disposed && _queuedPreviewTime != null) {
        unawaited(_drainPreviewFrames());
      }
    }
  }

  Future<void> _releasePreview() async {
    _setPreviewPlaying(false);
    _queuedPreviewTime = null;
    _queuedResetWindow = false;
    final prepareTask = _previewPrepareTask;
    if (prepareTask != null) await prepareTask;
    await _previewSyncChain;
    final renderIdle = _previewRenderIdle;
    if (renderIdle != null && !renderIdle.isCompleted) {
      await renderIdle.future;
    }
    final image = _previewImage;
    _previewImage = null;
    if (mounted) {
      setState(() {});
    }
    if (image != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        image.dispose();
      });
    }
    _previewRenderer?.dispose();
    _previewRenderer = null;
    _previewController?.dispose();
    _previewController = null;
    _previewReady = false;
  }

  Future<void> _disposePreviewResourcesWhenIdle() async {
    try {
      final prepareTask = _previewPrepareTask;
      if (prepareTask != null) await prepareTask;
      final renderIdle = _previewRenderIdle;
      if (renderIdle != null && !renderIdle.isCompleted) {
        await renderIdle.future;
      }
    } finally {
      _previewRenderer?.dispose();
      _previewRenderer = null;
      _previewController?.dispose();
      _previewController = null;
    }
  }

  Future<void> _restoreSourcePlayback() async {
    try {
      await _pauseSourceFuture;
      await widget.controller.play();
    } catch (_) {
      // The hosting player may already be disposed while its route is closing.
    }
  }

  void _notifySettingsChanged() {
    final callback = widget.onSettingsChanged;
    if (callback == null || _task != null) return;
    callback(
      SimaiVideoExportSettings.capture(
        _settingsController,
        quality: _quality,
        frameRate: _frameRate,
        codec: _codec,
        showHeader: _showHeader,
        includeMusic: _includeMusic,
      ),
    );
  }

  void _setShowHeader(bool value) {
    if (_showHeader == value) return;
    final retrySupport = _supportError != null;
    setState(() {
      _showHeader = value;
      if (retrySupport) {
        _loadingSupport = true;
        _supportError = null;
      } else if (!_loadingSupport) {
        _selectSupportedQuality();
      }
    });
    _notifySettingsChanged();
    if (retrySupport) unawaited(_loadQualitySupport());
    _schedulePreviewRebuild();
  }

  void _rebuildPreviewHitEvents() {
    final controller = _settingsController;
    _previewHitEventsUs = buildSimaiHitSoundEventTimesUs(
      controller.chart,
      userOffsetMs: controller.hitSoundOffsetMs,
    );
    _previewHitIndex = _lowerBoundHitEvent((_previewTime * 1000000).round());
  }

  void _rebuildPreviewJudgeEvents() {
    final controller = _settingsController;
    _previewJudgeEvents = buildSimaiJudgementSoundEvents(
      chart: controller.chart,
      autoPlayTimeline: controller.autoPlayTimeline,
      userOffsetMs: controller.hitSoundOffsetMs,
    );
    _previewJudgeIndex = _lowerBoundJudgeEvent(
      (_previewTime * 1000000).round(),
    );
  }

  Future<String?> _ensureMusicResolved({required bool notifyOnMissing}) async {
    if (_hasAudioSource) {
      unawaited(_preparePreviewAudio());
      return _settingsController.audioFilePath;
    }
    final resolver = widget.resolveAudioFilePath;
    if (resolver == null) {
      if (mounted && _includeMusic) {
        setState(() => _includeMusic = false);
        _notifySettingsChanged();
        if (notifyOnMissing) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('未找到可用音源，已切换为静音导出')),
          );
        }
      }
      return null;
    }
    final existingFuture = _audioResolveFuture;
    if (existingFuture != null) return existingFuture;
    if (mounted) setState(() => _resolvingAudio = true);
    final task = () async {
      try {
        final path = await resolver();
        if (_disposed) return null;
        if (path != null && path.isNotEmpty) {
          final cfg = _configurationController;
          if (cfg != null) {
            cfg.audioAsset = null;
            cfg.audioFilePath = path;
          }
          if (mounted) setState(() {});
          _notifySettingsChanged();
          if (_includeMusic) {
            await _preparePreviewAudio();
          }
          return path;
        }
        if (mounted && _includeMusic) {
          setState(() => _includeMusic = false);
          _notifySettingsChanged();
          if (notifyOnMissing) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('未找到可用音源，已切换为静音导出')),
            );
          }
        }
        return null;
      } catch (e) {
        debugPrint('[VideoExport] 加载音源失败: $e');
        if (mounted && _includeMusic) {
          setState(() => _includeMusic = false);
          _notifySettingsChanged();
          if (notifyOnMissing) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('未找到可用音源，已切换为静音导出')),
            );
          }
        }
        return null;
      } finally {
        _audioResolveFuture = null;
        if (mounted) setState(() => _resolvingAudio = false);
      }
    }();
    _audioResolveFuture = task;
    return task;
  }

  Future<void> _preparePreviewAudio() async {
    if (_disposed || !_includeMusic || _task != null) return;
    final settings = _settingsController;
    final filePath = settings.audioFilePath;
    final asset = settings.audioAsset;
    if ((filePath == null || filePath.isEmpty) &&
        (asset == null || asset.isEmpty)) {
      return;
    }
    _rebuildPreviewHitEvents();
    _rebuildPreviewJudgeEvents();
    if (settings.hitSoundEnabled) {
      unawaited(_preparePreviewHitSound());
    }
    if (settings.judgementSoundEnabled) {
      unawaited(_preparePreviewJudgeSoundBank());
    }
    final alreadyLoaded =
        _previewMusicReady &&
        _loadedPreviewMusicFile == filePath &&
        _loadedPreviewMusicAsset == asset;
    if (alreadyLoaded) {
      unawaited(_previewMusicPlayer?.setVolume(settings.musicVolume));
      return;
    }

    _previewMusicReady = false;
    _previewAudioPlayActive = false;
    _loadedPreviewMusicFile = filePath;
    _loadedPreviewMusicAsset = asset;
    final player = _previewMusicPlayer ??= SoLoudAudioPlayer();
    try {
      await _pauseSourceFuture;
      if (_disposed ||
          !_includeMusic ||
          _loadedPreviewMusicFile != filePath ||
          _loadedPreviewMusicAsset != asset) {
        return;
      }
      if (filePath != null && filePath.isNotEmpty) {
        await player.loadFile(filePath);
      } else {
        await player.loadAsset(asset!);
      }
      if (_disposed ||
          !_includeMusic ||
          _loadedPreviewMusicFile != filePath ||
          _loadedPreviewMusicAsset != asset) {
        return;
      }
      _previewMusicReady = true;
      await player.setRate(1.0);
      await player.setVolume(settings.musicVolume);
      if (_previewPlaying && _tabController.index == 1) {
        unawaited(_startPreviewAudioPlayback());
      }
    } catch (e) {
      debugPrint('[VideoExportPreview] 预览音乐加载失败: $e');
      _previewMusicReady = false;
    }
  }

  Future<void> _preparePreviewHitSound() async {
    if (_disposed) return;
    final desiredPath = _settingsController.customHitSoundPath?.trim();
    final normalizedPath =
        (desiredPath != null && desiredPath.isNotEmpty) ? desiredPath : null;
    if (_previewHitSource != null && _loadedPreviewHitPath == normalizedPath) {
      return;
    }
    final generation = ++_previewHitLoadGeneration;
    _loadedPreviewHitPath = normalizedPath;
    try {
      await ensureSoLoudInitialized(SoLoud.instance);
      if (_disposed || generation != _previewHitLoadGeneration) return;
      const assetPath = 'packages/simai_flutter/assets/answer.wav';
      AudioSource? src;
      if (!kIsWeb &&
          normalizedPath != null &&
          customFileExists(normalizedPath)) {
        try {
          src = await SoLoudSourcePool.acquireFile(
            normalizedPath,
            SoLoud.instance,
          );
        } catch (e) {
          debugPrint('[VideoExportPreview] 自定义正解音加载失败，回退默认: $e');
        }
      }
      src ??= await SoLoudSourcePool.acquireAsset(assetPath, SoLoud.instance);
      if (_disposed || generation != _previewHitLoadGeneration) {
        unawaited(SoLoudSourcePool.release(src, SoLoud.instance));
        return;
      }
      final previous = _previewHitSource;
      if (!identical(previous, src)) {
        _stopPreviewHitVoices();
        _previewHitSource = src;
        if (previous != null) {
          unawaited(SoLoudSourcePool.release(previous, SoLoud.instance));
        }
      } else {
        unawaited(SoLoudSourcePool.release(src, SoLoud.instance));
      }
    } catch (e) {
      debugPrint('[VideoExportPreview] 预览正解音加载失败: $e');
    }
  }

  Future<void> _preparePreviewJudgeSoundBank() async {
    if (_disposed) return;
    final customSounds = _settingsController.customJudgementSounds;
    final existing = _previewJudgeSoundBank;
    if (existing != null && _loadedPreviewJudgeSounds == customSounds) {
      await existing.ensureLoaded();
      return;
    }
    _loadedPreviewJudgeSounds = customSounds;
    if (existing == null) {
      final bank = SimaiJudgementSoundBank(customSounds: customSounds);
      _previewJudgeSoundBank = bank;
      await bank.ensureLoaded();
    } else {
      await existing.setCustomSounds(customSounds);
    }
  }

  Future<void> _startPreviewAudioPlayback() async {
    if (_disposed || !_includeMusic || !_previewPlaying) return;
    _rebuildPreviewHitEvents();
    _rebuildPreviewJudgeEvents();
    if (_settingsController.hitSoundEnabled && _previewHitSource == null) {
      unawaited(_preparePreviewHitSound());
    }
    if (_settingsController.judgementSoundEnabled) {
      unawaited(_preparePreviewJudgeSoundBank());
    }
    if (!_previewMusicReady) {
      unawaited(_preparePreviewAudio());
      return;
    }
    final musicSeconds =
        _previewTime - _settingsController.effectiveMusicOffsetSeconds;
    if (musicSeconds >= 0) {
      _previewAudioPlayActive = true;
      await _seekAndPlayPreviewMusic(musicSeconds);
    } else {
      _previewAudioPlayActive = false;
      await _seekPreviewMusic(0);
    }
  }

  Future<void> _seekAndPlayPreviewMusic(double musicSeconds) async {
    final player = _previewMusicPlayer;
    if (player == null || !_previewMusicReady || _disposed) return;
    try {
      final pos = Duration(
        microseconds: math.max(0, (musicSeconds * 1000000).round()),
      );
      await player.seek(pos);
      if (_disposed || !_previewPlaying || !_includeMusic) return;
      await player.setVolume(_settingsController.musicVolume);
      await player.play();
    } catch (e) {
      debugPrint('[VideoExportPreview] 预览音乐播放失败: $e');
    }
  }

  Future<void> _seekPreviewMusic(double musicSeconds) async {
    final player = _previewMusicPlayer;
    if (player == null || !_previewMusicReady || _disposed) return;
    try {
      final pos = Duration(
        microseconds: math.max(0, (musicSeconds * 1000000).round()),
      );
      await player.pause();
      await player.seek(pos);
    } catch (_) {}
  }

  Future<void> _pausePreviewAudioPlayback() async {
    _previewAudioPlayActive = false;
    _stopPreviewHitVoices();
    _previewJudgeSoundBank?.stopVoices();
    final player = _previewMusicPlayer;
    if (player == null || !_previewMusicReady) return;
    try {
      await player.pause();
    } catch (_) {}
  }

  void _advancePreviewAudio() {
    if (!_includeMusic || !_previewPlaying) return;
    final musicSeconds =
        _previewTime - _settingsController.effectiveMusicOffsetSeconds;
    if (_previewMusicReady && musicSeconds >= 0 && !_previewAudioPlayActive) {
      _previewAudioPlayActive = true;
      unawaited(_seekAndPlayPreviewMusic(musicSeconds));
    }
    if (_settingsController.hitSoundEnabled &&
        _previewHitSource != null &&
        _previewHitEventsUs.isNotEmpty) {
      final nowUs = (_previewTime * 1000000).round();
      var triggered = 0;
      while (_previewHitIndex < _previewHitEventsUs.length &&
          _previewHitEventsUs[_previewHitIndex] <= nowUs) {
        final deltaUs = nowUs - _previewHitEventsUs[_previewHitIndex];
        _previewHitIndex++;
        if (deltaUs <= 60000) {
          triggered++;
        }
      }
      if (triggered > 0) {
        _playPreviewHitVoice(triggered);
      }
    }
    if (_settingsController.judgementSoundEnabled &&
        _previewJudgeEvents.isNotEmpty) {
      final bank = _previewJudgeSoundBank;
      if (bank != null && bank.isReady) {
        final nowUs = (_previewTime * 1000000).round();
        final volumes = _settingsController.judgementSoundVolumes;
        while (_previewJudgeIndex < _previewJudgeEvents.length &&
            _previewJudgeEvents[_previewJudgeIndex].timeUs <= nowUs) {
          final event = _previewJudgeEvents[_previewJudgeIndex];
          _previewJudgeIndex++;
          if (nowUs - event.timeUs <= 60000) {
            final vol = volumes.volumeFor(event.kind);
            if (vol > 0) {
              bank.playImmediate(event.kind, volume: vol, nowUs: nowUs);
            }
            if (event.isHanabi) {
              final hanabiVol = volumes.volumeFor(
                SimaiJudgementSoundKind.hanabi,
              );
              if (hanabiVol > 0) {
                bank.playImmediate(
                  SimaiJudgementSoundKind.hanabi,
                  volume: hanabiVol,
                  nowUs: nowUs,
                );
              }
            }
          }
        }
      }
    }
  }

  void _playPreviewHitVoice(int voiceCount) {
    final src = _previewHitSource;
    if (src == null || !SoLoud.instance.isInitialized || _disposed) return;
    _previewHitVoices.removeWhere(
      (handle) => !SoLoud.instance.getIsValidVoiceHandle(handle),
    );
    final baseGain = _settingsController.hitSoundVolume.clamp(
      0.0,
      simaiMaxHitSoundVolume,
    );
    final gain = baseGain / math.sqrt(voiceCount);
    if (gain <= 0) return;
    try {
      final handle = SoLoud.instance.play(src, volume: gain);
      if (!handle.isError) {
        _previewHitVoices.add(handle);
      }
    } catch (_) {}
  }

  void _stopPreviewHitVoices() {
    if (_previewHitVoices.isEmpty || !SoLoud.instance.isInitialized) {
      _previewHitVoices.clear();
      return;
    }
    for (final handle in _previewHitVoices) {
      if (SoLoud.instance.getIsValidVoiceHandle(handle)) {
        unawaited(SoLoud.instance.stop(handle));
      }
    }
    _previewHitVoices.clear();
  }

  Future<void> _disposePreviewAudio() async {
    _previewAudioPlayActive = false;
    _previewMusicReady = false;
    _stopPreviewHitVoices();
    final player = _previewMusicPlayer;
    _previewMusicPlayer = null;
    if (player != null) {
      try {
        await player.dispose();
      } catch (_) {}
    }
    final src = _previewHitSource;
    _previewHitSource = null;
    if (src != null) {
      unawaited(SoLoudSourcePool.release(src, SoLoud.instance));
    }
    _previewJudgeSoundBank?.dispose();
    _previewJudgeSoundBank = null;
    _loadedPreviewJudgeSounds = null;
  }

  int _lowerBoundHitEvent(int targetUs) {
    final list = _previewHitEventsUs;
    var low = 0;
    var high = list.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (list[mid] < targetUs) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int _lowerBoundJudgeEvent(int targetUs) {
    final list = _previewJudgeEvents;
    var low = 0;
    var high = list.length;
    while (low < high) {
      final mid = (low + high) >> 1;
      if (list[mid].timeUs < targetUs) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    return low;
  }

  void _syncPreviewVisualSettingsNow({bool resetWindow = true}) {
    if (_disposed || _task != null) return;
    _previewSyncChain = _previewSyncChain.then((_) async {
      if (_disposed || _task != null) return;
      final prepareTask = _previewPrepareTask;
      if (prepareTask != null) await prepareTask;
      if (_disposed || _task != null) return;
      final renderer = _previewRenderer;
      if (renderer == null || !_previewReady) return;
      await renderer.syncVisualSettings(
        _settingsController,
        frameRate: _frameRate,
      );
      if (_disposed || _task != null) return;
      _queuePreviewFrame(resetWindow: resetWindow);
    });
  }

  void _updateVisualSetting(
    void Function(SimaiPlayerController controller) update, {
    bool rebuildPreview = false,
  }) {
    final controller = _configurationController;
    if (controller == null) return;
    final prevAutoPlayMode = controller.autoPlayMode;
    final prevAutoPlaySeed = controller.autoPlaySeed;
    update(controller);
    setState(() {});
    _notifySettingsChanged();
    if (controller.autoPlayMode != prevAutoPlayMode ||
        controller.autoPlaySeed != prevAutoPlaySeed) {
      _rebuildPreviewJudgeEvents();
    }
    if (rebuildPreview) {
      _schedulePreviewRebuild();
    } else {
      _syncPreviewVisualSettingsNow();
    }
  }

  void _updateAudioSetting(
    void Function(SimaiPlayerController controller) update,
  ) {
    final controller = _configurationController;
    if (controller == null) return;
    update(controller);
    setState(() {});
    _notifySettingsChanged();
    _rebuildPreviewHitEvents();
    _rebuildPreviewJudgeEvents();
    _syncPreviewPvTime();
    unawaited(_previewMusicPlayer?.setVolume(controller.musicVolume));
    if (controller.hitSoundEnabled && _includeMusic) {
      unawaited(_preparePreviewHitSound());
    }
    if (controller.judgementSoundEnabled && _includeMusic) {
      unawaited(_preparePreviewJudgeSoundBank());
    }
  }

  Future<void> _setUsePvBackground(bool value) async {
    if (_disposed) return;
    if (!value) {
      final wasActive = _usePvBackground || _pvVideoPath != null;
      final wasResolving = _resolvingPv;
      _pvResolveGeneration++;
      if (!wasActive && !wasResolving) return;
      setState(() {
        _resolvingPv = false;
        _pvDownloadProgress = null;
        _pvDownloadStatus = null;
        _usePvBackground = false;
        _pvVideoPath = null;
      });
      if (wasActive) {
        _schedulePreviewRebuild();
      }
      return;
    }
    if (_resolvingPv) return;
    final generation = ++_pvResolveGeneration;
    setState(() {
      _resolvingPv = true;
      _pvDownloadProgress = null;
      _pvDownloadStatus = '正在检查 PV…';
    });
    try {
      String? path = await widget.checkCachedPvFilePath?.call();
      if (_disposed || !mounted || generation != _pvResolveGeneration) return;
      if (path == null || path.isEmpty) {
        path = await widget.downloadPvFilePath?.call(
          context,
          onProgress: ({double? progress, String? status}) {
            if (_disposed || !mounted || generation != _pvResolveGeneration) {
              return;
            }
            setState(() {
              _pvDownloadProgress = progress;
              if (status != null) {
                _pvDownloadStatus = status;
              }
            });
          },
        );
        if (_disposed || !mounted || generation != _pvResolveGeneration) return;
      }
      if (path != null && path.isNotEmpty) {
        setState(() {
          _usePvBackground = true;
          _pvVideoPath = path;
        });
        _syncPreviewPvTime();
        _schedulePreviewRebuild();
      } else {
        setState(() {
          _usePvBackground = false;
          _pvVideoPath = null;
        });
      }
    } finally {
      if (mounted && generation == _pvResolveGeneration) {
        setState(() {
          _resolvingPv = false;
          _pvDownloadProgress = null;
          _pvDownloadStatus = null;
        });
      }
    }
  }

  void _setIncludeMusic(bool value) {
    if (_includeMusic == value) return;
    setState(() => _includeMusic = value);
    _notifySettingsChanged();
    if (!value) {
      unawaited(_pausePreviewAudioPlayback());
      return;
    }
    if (_hasAudioSource) {
      unawaited(_preparePreviewAudio());
    } else {
      unawaited(_ensureMusicResolved(notifyOnMissing: true));
    }
  }

  void _setShowCornerInfo(bool value) {
    final controller = _configurationController;
    if (controller == null) return;
    controller.showCornerInfo = value;
    setState(() {});
    _notifySettingsChanged();
    _previewController?.showCornerInfo = value;
    _previewRenderer?.updateShowCornerInfo(value);
    _queuePreviewFrame();
  }

  void _setShowDetailedPerformanceInfo(bool value) {
    final controller = _configurationController;
    if (controller == null) return;
    controller.showDetailedPerformanceInfo = value;
    setState(() {});
    _notifySettingsChanged();
    _previewController?.showDetailedPerformanceInfo = value;
    _previewRenderer?.updateShowDetailedPerformanceInfo(value);
    _queuePreviewFrame();
  }

  void _schedulePreviewRebuild() {
    if (_disposed || _task != null) return;
    final generation = ++_previewSettingsGeneration;
    _previewRebuildTimer?.cancel();
    _previewRebuildTimer = Timer(const Duration(milliseconds: 180), () {
      _previewRebuildChain = _previewRebuildChain.then((_) async {
        if (_disposed || _task != null) return;
        if (generation != _previewSettingsGeneration) return;
        await _releasePreview();
        if (_disposed || _task != null) return;
        if (generation != _previewSettingsGeneration) return;
        _startPreviewPreparation();
      });
    });
  }

  void _attachTask(
    SimaiVideoExportTask task, {
    bool notifyOnCompletion = false,
  }) {
    _taskSubscription?.cancel();
    _elapsedTimer?.cancel();
    _task = task;
    _taskProgress = task.currentProgress;
    _taskResult = task.completedResult;
    _taskError = task.terminalError;
    if (_taskResult?.savedToGallery == true) {
      _savedToGallery = true;
      _localFileDeleted = true;
    }
    _taskSubscription = task.progress.listen((progress) {
      if (!mounted || !identical(_task, task)) return;
      setState(() => _taskProgress = progress);
    });
    _elapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && identical(_task, task) && task.isRunning) {
        setState(() {});
      }
    });
    final completionCallback = notifyOnCompletion
        ? widget.onVideoExported
        : null;
    unawaited(
      task.result.then(
        (result) {
          completionCallback?.call(result);
          if (!mounted || !identical(_task, task)) return;
          _elapsedTimer?.cancel();
          setState(() {
            _taskResult = result;
            _taskError = null;
            _taskProgress = task.currentProgress;
            if (result.savedToGallery) {
              _savedToGallery = true;
              _localFileDeleted = true;
            }
          });
        },
        onError: (Object error, StackTrace stackTrace) {
          if (!mounted || !identical(_task, task)) return;
          _elapsedTimer?.cancel();
          setState(() {
            _taskError = error;
            _taskProgress = task.currentProgress;
          });
        },
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _confirmCancelExport() async {
    final task = _task;
    if (task == null || !task.isRunning || task.isCancelling) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('确认取消导出？'),
        content: const Text('当前进度无法恢复，已生成的临时文件会被清理。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('继续导出'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('取消导出'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {});
    await task.cancel();
    if (mounted) setState(() {});
  }

  void _closeProgressView() {
    SimaiVideoExporter.instance.clearLastCompletedTask(_task);
    Navigator.of(context).pop(_taskResult);
  }

  Future<void> _saveCompletedVideoToGallery() async {
    final result = _taskResult ?? _task?.completedResult;
    if (result == null ||
        _savingToGallery ||
        _sharingVideo ||
        _localFileDeleted) {
      return;
    }
    setState(() => _savingToGallery = true);
    try {
      final requestPermission = widget.requestGalleryPermission;
      if (requestPermission != null) {
        final permissionMessage = await requestPermission();
        if (!mounted) return;
        if (permissionMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(permissionMessage)),
          );
          return;
        }
      }
      await SimaiVideoExporter.instance.saveToGallery(result);
      SimaiVideoExporter.instance.clearLastCompletedTask(_task);
      if (!mounted) return;
      setState(() {
        _savedToGallery = true;
        _localFileDeleted = true;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('视频已保存到相册，本地导出文件已删除')));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('保存到相册失败：$error')));
    } finally {
      if (mounted) setState(() => _savingToGallery = false);
    }
  }

  bool _canShareResult(SimaiVideoExportResult? result) {
    if (result == null) return false;
    if (result.savedToGallery) {
      return result.galleryUri != null &&
          result.galleryUri!.startsWith('content://');
    }
    return !_localFileDeleted;
  }

  Future<void> _shareCompletedVideo() async {
    final task = _task;
    final result = _taskResult ?? task?.completedResult;
    if (result == null ||
        _sharingVideo ||
        _savingToGallery ||
        !_canShareResult(result)) {
      return;
    }
    setState(() => _sharingVideo = true);
    try {
      final shared = await SimaiVideoExporter.instance.share(
        result,
        text: task?.metadata.title,
      );
      if (!mounted || !shared) return;
      setState(() {
        _shareSheetOpened = true;
        if (!result.savedToGallery) {
          _localFileDeleted = true;
        }
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('分享视频时出错：$error')));
    } finally {
      if (mounted) setState(() => _sharingVideo = false);
    }
  }

  Future<void> _startExport() async {
    if (_task != null ||
        _startingExport ||
        _loadingSupport ||
        _resolvingAudio ||
        _resolvingPv ||
        !_selectedQualitySupported) {
      return;
    }
    setState(() => _startingExport = true);
    try {
      final requestPermission = widget.requestGalleryPermission;
      final permissionMessage = requestPermission == null
          ? null
          : await requestPermission();
      if (!mounted || _task != null) return;
      _notifySettingsChanged();
      _previewSettingsGeneration++;
      _previewRebuildTimer?.cancel();
      await _previewRebuildChain;
      await _pausePreviewAudioPlayback();
      await _disposePreviewAudio();
      await _releasePreview();
      if (!mounted) return;
      final task = SimaiVideoExporter.instance.export(
        controller: _settingsController,
        metadata: widget.metadata,
        options: permissionMessage == null
            ? _selectedOptions
            : _selectedOptions.copyWith(saveToGallery: false),
        displayFont: widget.displayFont,
        textStyleResolver: widget.textStyleResolver,
        prepareFonts: widget.prepareFonts,
      );
      _attachTask(task, notifyOnCompletion: true);
    } on SimaiVideoExportException catch (error) {
      if (error.code == 'busy') {
        final activeTask = SimaiVideoExporter.instance.activeTask;
        if (activeTask != null) {
          _attachTask(activeTask);
          return;
        }
      }
      _startPreviewPreparation();
      if (_includeMusic) unawaited(_preparePreviewAudio());
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('无法开始导出：$error')));
      }
    } finally {
      if (mounted) setState(() => _startingExport = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final task = _task;
    final displayMetadata = task?.metadata ?? widget.metadata;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Column(
        children: [
          // B 方案圆角返回顶栏
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  if (canPop) ...[
                    SizedBox(
                      width: 40,
                      height: 40,
                      child: IconButton(
                        tooltip: '返回',
                        padding: EdgeInsets.zero,
                        iconSize: 20,
                        style: IconButton.styleFrom(
                          backgroundColor: _cardColor(theme),
                          foregroundColor: scheme.onSurface,
                          minimumSize: const Size(40, 40),
                          shape: const CircleBorder(),
                          splashFactory: NoSplash.splashFactory,
                          overlayColor: Colors.transparent,
                        ),
                        onPressed: () => Navigator.of(context).maybePop(),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '视频导出',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: scheme.onSurface,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          displayMetadata.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (task == null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: AnimatedBuilder(
                animation: _tabController.animation ?? _tabController,
                builder: (context, _) {
                  final dark = theme.brightness == Brightness.dark;
                  final position =
                      (_tabController.animation?.value ??
                              _tabController.index.toDouble())
                          .clamp(0.0, 1.0);
                  final activeThumbColor = dark
                      ? scheme.secondaryContainer
                      : _cardColor(theme);
                  final activeTextColor = dark
                      ? scheme.onSecondaryContainer
                      : scheme.onSurface;
                  return RepaintBoundary(
                    child: Container(
                      height: 42,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _trackColor(theme),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final segmentWidth = constraints.maxWidth / 2;
                          return Stack(
                            children: [
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: segmentWidth,
                                child: Transform.translate(
                                  offset: Offset(position * segmentWidth, 0),
                                  child: RepaintBoundary(
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        color: activeThumbColor,
                                        borderRadius: BorderRadius.circular(12),
                                        boxShadow: [
                                          BoxShadow(
                                            color: scheme.shadow.withValues(
                                              alpha: dark ? 0.14 : 0.08,
                                            ),
                                            blurRadius: 4,
                                            offset: const Offset(0, 1),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  for (final entry in const [
                                    (0, '选项'),
                                    (1, '预览'),
                                  ])
                                    Expanded(
                                      child: Semantics(
                                        selected: position.round() == entry.$1,
                                        button: true,
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            onTap: () {
                                              if (_tabController.index !=
                                                  entry.$1) {
                                                _tabController.animateTo(
                                                  entry.$1,
                                                );
                                              }
                                            },
                                            splashFactory:
                                                NoSplash.splashFactory,
                                            highlightColor: Colors.transparent,
                                            hoverColor: Colors.transparent,
                                            child: Center(
                                              child: Text(
                                                entry.$2,
                                                style: theme
                                                    .textTheme
                                                    .labelLarge
                                                    ?.copyWith(
                                                      fontWeight:
                                                          position.round() ==
                                                              entry.$1
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      color: Color.lerp(
                                                        scheme.onSurfaceVariant,
                                                        activeTextColor,
                                                        (1.0 -
                                                                (position -
                                                                        entry
                                                                            .$1)
                                                                    .abs())
                                                            .clamp(0.0, 1.0),
                                                      ),
                                                    ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
          Expanded(
            child: task == null
                ? TabBarView(
                    controller: _tabController,
                    children: [
                      _buildOptionsTab(theme),
                      _buildPreviewTab(theme),
                    ],
                  )
                : _buildProgressView(theme, task),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(theme),
    );
  }

  Widget _buildBottomBar(ThemeData theme) {
    final task = _task;
    final scheme = theme.colorScheme;
    late final VoidCallback? onPressed;
    late final Widget icon;
    late final String label;
    String? summaryText;
    ButtonStyle? style;
    final baseShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    if (task == null) {
      onPressed =
          _startingExport ||
              _loadingSupport ||
              _resolvingAudio ||
              _resolvingPv ||
              !_selectedQualitySupported
          ? null
          : _startExport;
      icon = const Icon(Icons.file_upload_outlined, size: 19);
      label = _loadingSupport
          ? '正在检查编码器…'
          : _supportError != null
          ? '无法检测硬件编码器'
          : _selectedQualitySupported
          ? '开始导出'
          : '当前设备不支持所选规格';
      summaryText = _selectedQualitySupported && !_loadingSupport
          ? '${_quality.labelFor(showHeader: _showHeader)} · ${_frameRate.label} · 约 ${_formatBytes(_estimatedFileSizeBytes)}'
          : null;
      style = FilledButton.styleFrom(shape: baseShape);
    } else if (task.isRunning) {
      onPressed = task.isCancelling ? null : _confirmCancelExport;
      icon = task.isCancelling
          ? const SimaiExpressiveLoadingIndicator(size: 20)
          : const Icon(Icons.close_rounded, size: 20);
      label = task.isCancelling ? '正在取消…' : '取消导出';
      style = FilledButton.styleFrom(
        shape: baseShape,
        backgroundColor: scheme.error,
        foregroundColor: scheme.onError,
      );
    } else {
      onPressed = _closeProgressView;
      icon = Icon(
        _taskResult != null
            ? Icons.check_circle_outline_rounded
            : Icons.close_rounded,
        size: 20,
      );
      label = _taskResult != null ? '完成' : '关闭';
      style = FilledButton.styleFrom(shape: baseShape);
    }
    return Material(
      color: _cardColor(theme),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (summaryText != null) ...[
                Row(
                  children: [
                    Text(
                      '预估输出',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        summaryText,
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton.icon(
                  style: style,
                  onPressed: onPressed,
                  icon: icon,
                  label: Text(
                    label,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProgressView(ThemeData theme, SimaiVideoExportTask task) {
    final progress = _taskProgress ?? task.currentProgress;
    final result = _taskResult ?? task.completedResult;
    final error = _taskError ?? task.terminalError;
    final elapsed = DateTime.now().difference(task.startedAt);
    final percent = (progress.overallFraction * 100).clamp(0.0, 100.0);
    final displayedSize =
        result?.fileSizeBytes ??
        progress.estimatedFileSizeBytes ??
        task.estimatedFileSizeBytes ??
        0;
    final phaseLabel = task.isCancelling
        ? '正在取消导出…'
        : switch (progress.phase) {
            SimaiVideoExportPhase.preparing => '正在准备渲染资源',
            SimaiVideoExportPhase.rendering => '正在渲染并编码视频',
            SimaiVideoExportPhase.mixingAudio => '正在混合音乐和正解音',
            SimaiVideoExportPhase.muxing => '正在封装 MP4',
            SimaiVideoExportPhase.completed => '导出完成',
            SimaiVideoExportPhase.cancelled => '导出已取消',
            SimaiVideoExportPhase.failed => '导出失败',
          };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
      children: [
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        phaseLabel,
                        maxLines: 1,
                        softWrap: false,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${percent.toStringAsFixed(1)}%',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              LinearProgressIndicator(
                value: progress.overallFraction.clamp(0.0, 1.0),
                minHeight: 10,
                borderRadius: BorderRadius.circular(999),
              ),
              if (progress.totalFrames > 0) ...[
                const SizedBox(height: 12),
                Text(
                  '${progress.completedFrames} / ${progress.totalFrames} 帧',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.65,
          children: [
            _ProgressMetric(
              label: '已用时间',
              value: _formatDuration(elapsed),
              icon: Icons.timer_outlined,
            ),
            _ProgressMetric(
              label: '预计剩余',
              value: result != null
                  ? '0 秒'
                  : progress.estimatedRemaining == null
                  ? '计算中'
                  : _formatDuration(progress.estimatedRemaining!),
              icon: Icons.hourglass_bottom,
            ),
            _ProgressMetric(
              label: result != null ? '文件大小' : '预估大小',
              value: _formatBytes(displayedSize),
              icon: Icons.data_usage_outlined,
            ),
            _ProgressMetric(
              label: '输出规格',
              value:
                  '${task.options.quality == SimaiVideoQuality.hd720 ? '720p' : '1080p'} · ${task.options.frameRate.label}',
              icon: Icons.high_quality_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (result != null) ...[
          _buildCompletedActions(theme, result),
          const SizedBox(height: 16),
        ],
        if (task.isRunning)
          const _ProgressNotice(
            icon: Icons.open_in_new,
            text: '可以切到后台或退出此页面，导出会通过通知栏持续进行。再次点击导出或通知栏即可回到这里。',
          ),
        if (result != null)
          _ProgressNotice(
            icon: Icons.check_circle_outline,
            text: result.savedToGallery
                ? '视频已直接保存到系统相册，未保留缓存文件。'
                : _localFileDeleted
                ? _savedToGallery
                      ? '视频已保存到相册，本地导出文件已自动删除。'
                      : '系统分享面板已打开，本地导出文件已自动删除。'
                : '视频已保存到：${result.path}',
            color: theme.colorScheme.primary,
          ),
        if (error != null && error is SimaiVideoExportCancelledException)
          const _ProgressNotice(
            icon: Icons.cancel_outlined,
            text: '导出已取消，临时文件已清理。',
          ),
        if (error != null && error is! SimaiVideoExportCancelledException)
          _ProgressNotice(
            icon: Icons.error_outline,
            text: '导出失败：$error',
            color: theme.colorScheme.error,
          ),
      ],
    );
  }

  Widget _buildCompletedActions(ThemeData theme, SimaiVideoExportResult result) {
    Widget actionProgressIndicator() => SimaiExpressiveLoadingIndicator(
      size: 18,
      color: theme.colorScheme.primary,
    );
    final saved = result.savedToGallery || _savedToGallery;
    final canShare = _canShareResult(result);

    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed:
                _savingToGallery || _sharingVideo || saved || _localFileDeleted
                ? null
                : _saveCompletedVideoToGallery,
            icon: _savingToGallery
                ? actionProgressIndicator()
                : Icon(
                    saved
                        ? Icons.check_circle_outline
                        : Icons.photo_library_outlined,
                  ),
            label: Text(saved ? '已保存到相册' : '保存到相册'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: _sharingVideo || _savingToGallery || !canShare
                ? null
                : _shareCompletedVideo,
            icon: _sharingVideo
                ? actionProgressIndicator()
                : Icon(
                    _shareSheetOpened
                        ? Icons.check_circle_outline
                        : Icons.ios_share_outlined,
                  ),
            label: Text(
              !_shareSheetOpened
                  ? '分享'
                  : defaultTargetPlatform == TargetPlatform.iOS
                  ? '已分享'
                  : '已打开分享',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOptionsTab(ThemeData theme) {
    final controller = _settingsController;
    final visibleFrameRates = _visibleFrameRates;
    final compactFpsLabels = visibleFrameRates.length >= 4;
    final unsupportedVisibleRates = _loadingSupport
        ? const <SimaiVideoFrameRate>[]
        : [
            for (final rate in visibleFrameRates)
              if (!_isSpecSupported(_quality, rate, _codec)) rate,
          ];
    final scheme = theme.colorScheme;
    final hasPvOption =
        widget.checkCachedPvFilePath != null ||
        widget.downloadPvFilePath != null;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      children: [
        // 主卡片 1：导出规格与高频开关（一屏完成常规导出）
        _buildCard(
          theme,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        _buildSpecBadge(
                          theme,
                          _quality.labelFor(showHeader: _showHeader),
                          accent: true,
                        ),
                        _buildSpecBadge(theme, _frameRate.label),
                        _buildSpecBadge(theme, _codec.shortLabel),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '约 ${_formatBytes(_estimatedFileSizeBytes)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 14),
            _buildSegmentedSetting<SimaiVideoQuality>(
              theme,
              label: '画面规格',
              icon: Icons.high_quality_outlined,
              value: _quality,
              segments: SimaiVideoQuality.values
                  .map(
                    (quality) => ButtonSegment(
                      value: quality,
                      label: Text(
                        quality == SimaiVideoQuality.hd720 ? '720p' : '1080p',
                      ),
                      enabled: _loadingSupport || _isQualitySupported(quality),
                    ),
                  )
                  .toList(growable: false),
              onChanged: _loadingSupport
                  ? null
                  : (quality) {
                      setState(() {
                        _quality = quality;
                        _frameRate = _bestFallbackFrameRate(
                          _quality,
                          _codec,
                          _frameRate,
                        );
                      });
                      _notifySettingsChanged();
                    },
            ),
            const SizedBox(height: 14),
            _buildSegmentedSetting<SimaiVideoFrameRate>(
              theme,
              label: compactFpsLabels ? '导出帧率 (fps)' : '导出帧率',
              icon: Icons.speed_outlined,
              value: _frameRate,
              segments: visibleFrameRates
                  .map(
                    (rate) => ButtonSegment(
                      value: rate,
                      label: Text(
                        compactFpsLabels ? rate.shortLabel : rate.label,
                      ),
                      enabled:
                          _loadingSupport || _isSpecSupported(_quality, rate),
                    ),
                  )
                  .toList(growable: false),
              onChanged: _loadingSupport
                  ? null
                  : (rate) {
                      setState(() => _frameRate = rate);
                      _notifySettingsChanged();
                      _syncPreviewVisualSettingsNow(resetWindow: false);
                    },
            ),
            const SizedBox(height: 14),
            _buildSegmentedSetting<SimaiVideoCodec>(
              theme,
              label: '视频编码',
              icon: Icons.video_settings_outlined,
              value: _codec,
              segments: SimaiVideoCodec.values
                  .map(
                    (codec) => ButtonSegment(
                      value: codec,
                      label: Text(codec.shortLabel),
                      enabled:
                          _loadingSupport ||
                          _isSpecSupported(_quality, _frameRate, codec),
                    ),
                  )
                  .toList(growable: false),
              onChanged: _loadingSupport
                  ? null
                  : (codec) {
                      setState(() => _codec = codec);
                      _notifySettingsChanged();
                    },
            ),
            if (unsupportedVisibleRates.isNotEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: _insetColor(theme),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '当前设备硬件编码器不支持所选规格的 ${unsupportedVisibleRates.map((r) => r.label).join('、')}',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
            const SizedBox(height: 6),
            _buildSwitchSetting(
              theme,
              label: '顶部曲目信息栏',
              icon: Icons.view_agenda_outlined,
              value: _showHeader,
              onChanged: _setShowHeader,
            ),
            if (hasPvOption) _buildPvBackgroundSetting(theme),
            _buildSwitchSetting(
              theme,
              label: '背景音乐（音源）',
              icon: Icons.library_music_outlined,
              value: _includeMusic,
              enabled: !_resolvingAudio,
              onChanged: _setIncludeMusic,
            ),
          ],
        ),
        const SizedBox(height: 12),
        // 折叠卡片 2：画面与谱面样式
        _buildCollapsibleCard(
          theme,
          title: '画面与谱面样式',
          subtitle: '默认沿用播放器 · 镜像 / 流速 / 特效 / 模拟',
          expanded: _visualSectionExpanded,
          onToggle: () => setState(
            () => _visualSectionExpanded = !_visualSectionExpanded,
          ),
          children: [
        _buildSegmentedSetting<SimaiMirrorMode>(
          theme,
          label: '镜像',
          icon: Icons.flip,
          value: controller.mirrorMode,
          segments: const [
            ButtonSegment(value: SimaiMirrorMode.none, label: Text('无')),
            ButtonSegment(value: SimaiMirrorMode.horizontal, label: Text('左右')),
            ButtonSegment(value: SimaiMirrorMode.vertical, label: Text('上下')),
            ButtonSegment(value: SimaiMirrorMode.full, label: Text('全反')),
          ],
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.mirrorMode = value,
          ),
        ),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.style_outlined,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Text('TAP 样式', style: theme.textTheme.bodyLarge),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final style in SimaiNoteStyle.tapValues)
                    ChoiceChip(
                      label: Text(style.shortLabel),
                      selected: controller.noteStyle == style,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => _updateVisualSetting(
                        (controller) => controller.noteStyle = style,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _buildSegmentedSetting<SimaiNoteStyle>(
          theme,
          label: 'HOLD 样式',
          icon: Icons.hexagon_outlined,
          value: SimaiNoteStyle.normalizeForHold(controller.holdStyle),
          segments: SimaiNoteStyle.holdValues
              .map(
                (style) => ButtonSegment<SimaiNoteStyle>(
                  value: style,
                  label: Text(style.shortLabel),
                ),
              )
              .toList(growable: false),
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.holdStyle = value,
          ),
        ),
        const SizedBox(height: 16),
        _buildSegmentedSetting<SimaiNoteStyle>(
          theme,
          label: 'SLIDE 头部 TAP 样式',
          icon: Icons.star_outline,
          value: SimaiNoteStyle.normalizeForSlide(controller.slideStyle),
          segments: SimaiNoteStyle.slideValues
              .map(
                (style) => ButtonSegment<SimaiNoteStyle>(
                  value: style,
                  label: Text(style.shortLabel),
                ),
              )
              .toList(growable: false),
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.slideStyle = value,
          ),
        ),
        if (widget.customNoteSkinSettingBuilder != null) ...[
          const SizedBox(height: 12),
          widget.customNoteSkinSettingBuilder!(
            context,
            controller,
            () => _updateVisualSetting((_) {}),
          ),
        ],
        const SizedBox(height: 16),
        _buildDropdownSetting<SimaiBackgroundMode>(
          theme,
          label: '判定线',
          icon: Icons.blur_on,
          value: controller.backgroundMode,
          items: [
            for (final mode in SimaiBackgroundMode.values)
              DropdownMenuItem<SimaiBackgroundMode>(
                value: mode,
                child: Text(mode.label),
              ),
          ],
          onChanged: (value) {
            if (value == null) return;
            _updateVisualSetting(
              (controller) => controller.backgroundMode = value,
            );
          },
        ),
        _buildSliderSetting(
          theme,
          label: '背景透明度',
          icon: Icons.opacity,
          value: controller.backgroundOpacity,
          min: 0.0,
          max: 1.0,
          divisions: 100,
          valueSuffix: '${(controller.backgroundOpacity * 100).round()}%',
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.backgroundOpacity = value,
          ),
        ),
        _buildSliderSetting(
          theme,
          label: 'TAP/HOLD 流速',
          icon: Icons.speed,
          value: controller.speed,
          min: NoteMotion.minSpeed,
          max: NoteMotion.sonicSpeedValue,
          divisions: NoteMotion.speedSliderDivisions,
          valueSuffix: NoteMotion.formatSpeedLabel(controller.speed),
          onChanged: (value) =>
              _updateVisualSetting((controller) => controller.speed = value),
        ),
        _buildSliderSetting(
          theme,
          label: 'TOUCH 流速',
          icon: Icons.touch_app_outlined,
          value: controller.touchSpeed,
          min: NoteMotion.minSpeed,
          max: NoteMotion.sonicSpeedValue,
          divisions: NoteMotion.speedSliderDivisions,
          valueSuffix: NoteMotion.formatSpeedLabel(controller.touchSpeed),
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.touchSpeed = value,
          ),
        ),
        _buildSliderSetting(
          theme,
          label: 'SLIDE 显示时机',
          icon: Icons.schedule,
          value: controller.slideDisplayTiming,
          min: NoteMotion.minSlideDisplayTiming,
          max: NoteMotion.maxSlideDisplayTiming,
          divisions: NoteMotion.slideDisplayTimingDivisions,
          valueSuffix: NoteMotion.formatSlideDisplayTiming(
            controller.slideDisplayTiming,
          ),
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.slideDisplayTiming = value,
          ),
        ),
        const SizedBox(height: 16),
        _buildSwitchSetting(
          theme,
          label: '星星旋转',
          icon: Icons.rotate_right,
          value: controller.rotateSlideStar,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.rotateSlideStar = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '粉色星星头',
          icon: Icons.star,
          value: controller.pinkSlideStar,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.pinkSlideStar = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '绝赞星星使用普通配色',
          subtitle: '开启后，绝赞 SLIDE 头部与滑条改为普通蓝/黄配色，不显示绝赞橙红色',
          icon: Icons.star_border,
          value: controller.standardBreakSlide,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.standardBreakSlide = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '隐藏 SLIDE 滑条',
          subtitle: '开启后隐藏 SLIDE 的滑条轨道与运动中的星星，仅保留作为 TAP 的星星头，便于攻克星星段',
          icon: Icons.visibility_off_outlined,
          value: controller.hideSlideTrack,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.hideSlideTrack = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '引导线',
          icon: Icons.timeline,
          value: controller.showApproachLine,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.showApproachLine = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '打击特效',
          icon: Icons.auto_awesome,
          value: controller.showHitEffects,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.showHitEffects = value,
          ),
        ),
        if (controller.showHitEffects)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.flare,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '打击特效样式',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<SimaiHitEffectStyle>(
                      value: controller.hitEffectStyle,
                      isExpanded: true,
                      itemHeight: null,
                      borderRadius: BorderRadius.circular(12),
                      selectedItemBuilder: (context) =>
                          SimaiHitEffectStyle.values
                              .map(
                                (style) => ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: kMinInteractiveDimension,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(style.label),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                      items: SimaiHitEffectStyle.values
                          .map(
                            (style) =>
                                DropdownMenuItem<SimaiHitEffectStyle>(
                                  value: style,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          style.label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          style.description,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        _updateVisualSetting(
                          (controller) => controller.hitEffectStyle = value,
                        );
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: Text(
                    controller.hitEffectStyle.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        _buildSwitchSetting(
          theme,
          label: '判定表示',
          icon: Icons.fact_check_outlined,
          value: controller.showJudgementDisplay,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.showJudgementDisplay = value,
          ),
        ),
        if (controller.showJudgementDisplay)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.tune,
                        size: 20,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '判定表示类型',
                          style: theme.textTheme.bodyLarge,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<SimaiJudgementDisplayMode>(
                      value: controller.judgementDisplayMode,
                      isExpanded: true,
                      itemHeight: null,
                      borderRadius: BorderRadius.circular(12),
                      selectedItemBuilder: (context) =>
                          SimaiJudgementDisplayMode.values
                              .map(
                                (mode) => ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minHeight: kMinInteractiveDimension,
                                  ),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(mode.label),
                                  ),
                                ),
                              )
                              .toList(growable: false),
                      items: SimaiJudgementDisplayMode.values
                          .map(
                            (mode) =>
                                DropdownMenuItem<SimaiJudgementDisplayMode>(
                                  value: mode,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 6,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          mode.label,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          mode.description,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                                color: theme
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                          )
                          .toList(growable: false),
                      onChanged: (value) {
                        if (value == null) return;
                        _updateVisualSetting(
                          (controller) =>
                              controller.judgementDisplayMode = value,
                        );
                      },
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                  child: Text(
                    controller.judgementDisplayMode.description,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.smart_toy_outlined,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '模拟游玩方式',
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.colorScheme.outlineVariant),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<SimaiAutoPlayMode>(
                    value: controller.autoPlayMode,
                    isExpanded: true,
                    itemHeight: null,
                    borderRadius: BorderRadius.circular(12),
                    selectedItemBuilder: (context) => SimaiAutoPlayMode.values
                        .map(
                          (mode) => ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: kMinInteractiveDimension,
                            ),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(mode.label),
                            ),
                          ),
                        )
                        .toList(growable: false),
                    items: SimaiAutoPlayMode.values
                        .map(
                          (mode) => DropdownMenuItem<SimaiAutoPlayMode>(
                            value: mode,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    mode.label,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    mode.description,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      if (value == null) return;
                      _updateVisualSetting(
                        (controller) => controller.autoPlayMode = value,
                      );
                    },
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 0),
                child: Text(
                  controller.autoPlayMode.description,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
              ),
              if (controller.autoPlayMode.hasRandomDetails) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        controller.autoPlayTimeline.summaryLabel,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface,
                          fontWeight: FontWeight.w600,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: () => _updateVisualSetting(
                            (controller) => controller.randomizeAutoPlaySeed(),
                          ),
                          icon: const Icon(Icons.shuffle_rounded, size: 16),
                          label: const Text('重新随机判定'),
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        _buildDropdownSetting<SimaiCenterDisplayMode>(
          theme,
          label: '中央显示',
          icon: Icons.swap_vert,
          value: controller.centerDisplayMode,
          items: SimaiCenterDisplayMode.values
              .map(
                (mode) => DropdownMenuItem<SimaiCenterDisplayMode>(
                  value: mode,
                  child: Text(mode.label),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value == null) return;
            _updateVisualSetting(
              (controller) => controller.centerDisplayMode = value,
            );
          },
        ),
        _buildDropdownSetting<SimaiCenterDisplayMode>(
          theme,
          label: '右上角显示',
          icon: Icons.north_east_rounded,
          value: controller.topRightDisplayMode,
          items: SimaiCenterDisplayMode.values
              .map(
                (mode) => DropdownMenuItem<SimaiCenterDisplayMode>(
                  value: mode,
                  child: Text(mode.label),
                ),
              )
              .toList(growable: false),
          onChanged: (value) {
            if (value == null) return;
            _updateVisualSetting(
              (controller) => controller.topRightDisplayMode = value,
            );
          },
        ),
        _buildSwitchSetting(
          theme,
          label: '显示达成率',
          icon: Icons.percent,
          value: controller.showAchievementRate,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.showAchievementRate = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '高亮保护套',
          icon: Icons.brightness_high,
          value: controller.highlightExNotes,
          onChanged: (value) => _updateVisualSetting(
            (controller) => controller.highlightExNotes = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '四角信息',
          icon: Icons.dashboard_customize_outlined,
          value: controller.showCornerInfo,
          onChanged: _setShowCornerInfo,
        ),
        _buildSwitchSetting(
          theme,
          label: '详细性能信息',
          icon: Icons.monitor_heart_outlined,
          value: controller.showDetailedPerformanceInfo,
          onChanged: _setShowDetailedPerformanceInfo,
        ),
          ],
        ),
        const SizedBox(height: 12),
        // 折叠卡片 3：音频与同步偏移
        _buildCollapsibleCard(
          theme,
          title: '音频与同步偏移',
          subtitle: '默认沿用播放器 · 正解音 / 音量 / 偏移',
          expanded: _audioSectionExpanded,
          onToggle: () => setState(
            () => _audioSectionExpanded = !_audioSectionExpanded,
          ),
          children: [
        _buildSwitchSetting(
          theme,
          label: '正解音播放',
          icon: Icons.music_note,
          value: _audioEnabled && controller.hitSoundEnabled,
          enabled: _audioEnabled,
          onChanged: (value) => _updateAudioSetting(
            (controller) => controller.hitSoundEnabled = value,
          ),
        ),
        if (widget.customHitSoundSettingBuilder != null)
          widget.customHitSoundSettingBuilder!(
            context,
            controller,
            () => _updateAudioSetting((_) {}),
          ),
        _buildSliderSetting(
          theme,
          label: '音乐音量',
          icon: Icons.volume_up,
          value: controller.musicVolume,
          min: 0,
          max: 1,
          divisions: 100,
          enabled: _audioEnabled,
          valueSuffix: '${(controller.musicVolume * 100).toInt()}%',
          onChanged: (value) => _updateAudioSetting(
            (controller) => controller.musicVolume = value,
          ),
        ),
        _buildSliderSetting(
          theme,
          label: '正解音音量',
          icon: Icons.graphic_eq,
          value: controller.hitSoundVolume.clamp(
            0.0,
            simaiMaxHitSoundVolume,
          ),
          min: 0,
          max: simaiMaxHitSoundVolume,
          divisions: 60,
          enabled: _audioEnabled && controller.hitSoundEnabled,
          valueSuffix: '${(controller.hitSoundVolume * 100).round()}%',
          onChanged: (value) => _updateAudioSetting(
            (controller) => controller.hitSoundVolume = value,
          ),
        ),
        _buildSwitchSetting(
          theme,
          label: '判定音效（绝赞 / EX / 档位）',
          icon: Icons.surround_sound_outlined,
          value: _audioEnabled && controller.judgementSoundEnabled,
          enabled: _audioEnabled,
          onChanged: (value) => _updateAudioSetting(
            (controller) => controller.judgementSoundEnabled = value,
          ),
        ),
        if (_audioEnabled && controller.judgementSoundEnabled) ...[
          SimaiJudgementSoundVolumesPanel(
            volumes: controller.judgementSoundVolumes,
            customSounds: controller.customJudgementSounds,
            onVolumeChanged: (kind, volume) => _updateAudioSetting(
              (controller) => controller.setJudgementSoundVolume(kind, volume),
            ),
            onResetAll: () => _updateAudioSetting(
              (controller) => controller.judgementSoundVolumes =
                  SimaiJudgementSoundVolumes.defaults,
            ),
          ),
          if (widget.customJudgementSoundSettingBuilder != null)
            widget.customJudgementSoundSettingBuilder!(
              context,
              controller,
              () => _updateAudioSetting((_) {}),
            ),
        ],
        _buildSliderSetting(
          theme,
          label: '音乐偏移',
          icon: Icons.audiotrack,
          value: controller.musicOffsetMs.toDouble(),
          min: -2000,
          max: 2000,
          divisions: 400,
          enabled: _audioEnabled,
          valueSuffix: '${controller.musicOffsetMs}ms',
          onChanged: (value) => _updateAudioSetting(
            (controller) => controller.musicOffsetMs = value.toInt(),
          ),
        ),
        _buildSliderSetting(
          theme,
          label: '正解音偏移',
          icon: Icons.timer,
          value: controller.hitSoundOffsetMs.toDouble(),
          min: -200,
          max: 200,
          divisions: 40,
          enabled:
              _audioEnabled &&
              (controller.hitSoundEnabled || controller.judgementSoundEnabled),
          valueSuffix: '${controller.hitSoundOffsetMs}ms',
          onChanged: (value) => _updateAudioSetting(
            (controller) => controller.hitSoundOffsetMs = value.toInt(),
          ),
        ),
        if (_usePvBackground) ...[
          _buildSliderSetting(
            theme,
            label: 'PV 延迟',
            icon: Icons.ondemand_video_outlined,
            value: controller.pvOffsetMs.toDouble(),
            min: -2000,
            max: 2000,
            divisions: 400,
            valueSuffix:
                '${controller.pvOffsetMs > 0 ? '+' : ''}${controller.pvOffsetMs}ms',
            onChanged: (value) {
              _updateVisualSetting(
                (controller) => controller.pvOffsetMs = value.round(),
                rebuildPreview: false,
              );
              _syncPreviewPvTime();
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final delta in const [-50, -10, 0, 10, 50])
                  _buildOffsetQuickChip(
                    theme,
                    label: delta == 0
                        ? '0ms'
                        : '${delta > 0 ? '+' : ''}${delta}ms',
                    selected: delta == 0 && controller.pvOffsetMs == 0,
                    onTap: () {
                      _updateVisualSetting(
                        (controller) => controller.pvOffsetMs = delta == 0
                            ? 0
                            : (controller.pvOffsetMs + delta)
                                  .clamp(-2000, 2000),
                        rebuildPreview: false,
                      );
                      _syncPreviewPvTime();
                    },
                  ),
              ],
            ),
          ),
        ],
          ],
        ),
        const SizedBox(height: 12),
        const _ExportNotice(),
      ],
    );
  }

  Widget _buildSpecBadge(
    ThemeData theme,
    String text, {
    bool accent = false,
  }) {
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: accent
            ? scheme.primary.withValues(alpha: 0.14)
            : _insetColor(theme),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: accent ? scheme.primary : scheme.onSurface,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _buildCard(
    ThemeData theme, {
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        color: _cardColor(theme),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _buildCollapsibleCard(
    ThemeData theme, {
    required String title,
    required String subtitle,
    required bool expanded,
    required VoidCallback onToggle,
    required List<Widget> children,
  }) {
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: _cardColor(theme),
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onToggle,
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              hoverColor: Colors.transparent,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: theme.textTheme.titleSmall?.copyWith(
                              color: scheme.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: expanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Icon(
                        Icons.expand_more_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedCrossFade(
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Divider(
                  height: 1,
                  indent: 16,
                  endIndent: 16,
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
                const SizedBox(height: 12),
                ...children,
                const SizedBox(height: 10),
              ],
            ),
            crossFadeState: expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 200),
          ),
        ],
      ),
    );
  }

  Widget _buildSegmentedSetting<T>(
    ThemeData theme, {
    required String label,
    required IconData icon,
    required T value,
    required List<ButtonSegment<T>> segments,
    required ValueChanged<T>? onChanged,
  }) {
    if (segments.isEmpty) {
      return const SizedBox.shrink();
    }
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final selectedIndex = segments.indexWhere((s) => s.value == value);
    final activeThumbColor = dark
        ? scheme.secondaryContainer
        : _cardColor(theme);
    final activeTextColor = dark ? scheme.onSecondaryContainer : scheme.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(icon, size: 20, color: scheme.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(child: Text(label, style: theme.textTheme.bodyLarge)),
              ],
            ),
          ),
          RepaintBoundary(
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: _trackColor(theme),
                borderRadius: BorderRadius.circular(14),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final duration = MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 240);
                  final segmentWidth = constraints.maxWidth / segments.length;
                  final maxIndex = (segments.length - 1).toDouble();
                  return Stack(
                    children: [
                      if (selectedIndex >= 0)
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: segmentWidth,
                          child: TweenAnimationBuilder<double>(
                            tween: Tween<double>(end: selectedIndex.toDouble()),
                            duration: duration,
                            curve: Curves.easeOutCubic,
                            child: RepaintBoundary(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: activeThumbColor,
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: scheme.shadow.withValues(
                                        alpha: dark ? 0.14 : 0.08,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            builder: (context, pos, child) =>
                                Transform.translate(
                                  offset: Offset(
                                    pos.clamp(0.0, maxIndex) * segmentWidth,
                                    0,
                                  ),
                                  child: child,
                                ),
                          ),
                        ),
                      Row(
                        children: [
                          for (final segment in segments)
                            Expanded(
                              child: Opacity(
                                opacity: segment.enabled ? 1.0 : 0.42,
                                child: Semantics(
                                  selected: segment.value == value,
                                  button: true,
                                  child: Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(10),
                                      onTap: onChanged != null && segment.enabled
                                          ? () {
                                              if (segment.value != value) {
                                                onChanged(segment.value);
                                              }
                                            }
                                          : null,
                                      splashFactory: NoSplash.splashFactory,
                                      highlightColor: Colors.transparent,
                                      hoverColor: Colors.transparent,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 7,
                                        ),
                                        child: TweenAnimationBuilder<Color?>(
                                          tween: ColorTween(
                                            end: segment.value == value
                                                ? activeTextColor
                                                : scheme.onSurfaceVariant,
                                          ),
                                          duration: duration,
                                          curve: Curves.easeOutCubic,
                                          builder: (context, color, _) =>
                                              DefaultTextStyle.merge(
                                                maxLines: 1,
                                                textAlign: TextAlign.center,
                                                style: theme
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      color:
                                                          color ??
                                                          (segment.value ==
                                                                  value
                                                              ? activeTextColor
                                                              : scheme
                                                                    .onSurfaceVariant),
                                                      fontWeight:
                                                          segment.value == value
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                      fontFeatures: const [
                                                        FontFeature.tabularFigures(),
                                                      ],
                                                    ),
                                                child: FittedBox(
                                                  fit: BoxFit.scaleDown,
                                                  child:
                                                      segment.label ??
                                                      const SizedBox.shrink(),
                                                ),
                                              ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownSetting<T>(
    ThemeData theme, {
    required String label,
    required IconData icon,
    required T value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
    DropdownButtonBuilder? selectedItemBuilder,
    double? itemHeight = kMinInteractiveDimension,
  }) {
    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
      title: Text(label, style: theme.textTheme.bodyLarge),
      trailing: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          items: items,
          selectedItemBuilder: selectedItemBuilder,
          itemHeight: itemHeight,
          onChanged: onChanged,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    );
  }

  Widget _buildPvBackgroundSetting(ThemeData theme) {
    final progress = _pvDownloadProgress;
    return ListTile(
      leading: Icon(
        Icons.ondemand_video_outlined,
        color: theme.colorScheme.onSurfaceVariant,
      ),
      title: Text('使用 PV 作为背景', style: theme.textTheme.bodyLarge),
      subtitle: _resolvingPv
          ? Text(
              _pvDownloadStatus ?? '正在准备 PV…',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.primary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            )
          : null,
      trailing: _resolvingPv
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 30,
                  height: 30,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 2.8,
                        backgroundColor: theme.colorScheme.outlineVariant
                            .withValues(alpha: 0.45),
                      ),
                      if (progress != null)
                        Text(
                          '${(progress * 100).round()}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: '取消',
                  visualDensity: VisualDensity.compact,
                  iconSize: 18,
                  onPressed: () => unawaited(_setUsePvBackground(false)),
                  icon: Icon(
                    Icons.close_rounded,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            )
          : (widget.switchBuilder != null
              ? widget.switchBuilder!(
                  context,
                  _usePvBackground,
                  (value) => unawaited(_setUsePvBackground(value)),
                )
              : Switch(
                  value: _usePvBackground,
                  onChanged: (value) => unawaited(_setUsePvBackground(value)),
                )),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    );
  }

  Widget _buildSwitchSetting(
    ThemeData theme, {
    required String label,
    String? subtitle,
    required IconData icon,
    required bool value,
    required ValueChanged<bool> onChanged,
    bool enabled = true,
  }) {
    final effectiveChanged = enabled ? onChanged : null;
    return ListTile(
      enabled: enabled,
      leading: Icon(icon, color: theme.colorScheme.onSurfaceVariant),
      title: Text(label, style: theme.textTheme.bodyLarge),
      subtitle: subtitle != null
          ? Text(
              subtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            )
          : null,
      trailing: widget.switchBuilder != null
          ? widget.switchBuilder!(context, value, effectiveChanged)
          : Switch(value: value, onChanged: effectiveChanged),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    );
  }

  Widget _buildOffsetQuickChip(
    ThemeData theme, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = theme.colorScheme;
    return Material(
      color: selected
          ? colorScheme.primaryContainer
          : colorScheme.onSurface.withValues(alpha: 0.08),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? colorScheme.primary : colorScheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: selected
                  ? colorScheme.onPrimaryContainer
                  : colorScheme.onSurfaceVariant,
              fontWeight: selected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSliderSetting(
    ThemeData theme, {
    required String label,
    required IconData icon,
    required double value,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    String? valueSuffix,
    bool enabled = true,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: enabled
                      ? theme.colorScheme.onSurfaceVariant
                      : theme.disabledColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: enabled ? null : theme.disabledColor,
                    ),
                  ),
                ),
                if (valueSuffix != null)
                  Text(
                    valueSuffix,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: enabled
                          ? theme.colorScheme.primary
                          : theme.disabledColor,
                      fontWeight: FontWeight.bold,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
              ],
            ),
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: divisions,
            onChanged: enabled ? onChanged : null,
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewTab(ThemeData theme) {
    final aspectRatio = SimaiVideoLayout.aspectRatioFor(
      showHeader: _showHeader,
    );
    final designHeight = SimaiVideoLayout.designHeightFor(
      showHeader: _showHeader,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = math.max(160.0, constraints.maxHeight - 176);
        final previewWidth = math.min(
          math.max(120.0, constraints.maxWidth - 32),
          availableHeight * aspectRatio,
        );
        final previewHeight =
            previewWidth * designHeight / SimaiVideoLayout.designWidth;
        final previewSize = Size(previewWidth, previewHeight);
        final totalDuration = _previewDuration > 0
            ? _previewDuration
            : (_settingsController.chartInfo.totalDuration > 0
                  ? _settingsController.chartInfo.totalDuration
                  : 1.0);
        return Column(
          children: [
            Expanded(
              child: Center(
                child: Container(
                  width: previewWidth,
                  height: previewHeight,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.colorScheme.outlineVariant),
                    boxShadow: [
                      BoxShadow(
                        color: theme.colorScheme.shadow.withValues(alpha: 0.35),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _buildPreviewCanvas(previewSize),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Container(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF101319),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.09),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SimaiDensityTimeline(
                      chart: _settingsController.chart,
                      totalDuration: totalDuration,
                      timeListenable: _previewTimeNotifier,
                      isPlaying: _previewPlaying,
                      onSeek: (time, {bool syncAudio = true}) =>
                          _seekPreview(time, syncAudio: syncAudio),
                      onPause: () => _setPreviewPlaying(false),
                      onPlay: () => _setPreviewPlaying(true),
                      height: 74,
                      playbackRate: 1.0,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        IconButton(
                          tooltip: '重新开始',
                          visualDensity: VisualDensity.compact,
                          color: Colors.white70,
                          onPressed: _previewReady ? _restartPreview : null,
                          icon: const Icon(Icons.replay_rounded, size: 20),
                        ),
                        IconButton(
                          tooltip: '上一小节',
                          visualDensity: VisualDensity.compact,
                          color: Colors.white70,
                          onPressed: _previewReady
                              ? _previousPreviewMeasure
                              : null,
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            size: 22,
                          ),
                        ),
                        IconButton.filled(
                          tooltip: _previewPlaying ? '暂停' : '播放',
                          style: IconButton.styleFrom(
                            backgroundColor: theme.colorScheme.primary,
                            foregroundColor: theme.colorScheme.onPrimary,
                            padding: const EdgeInsets.all(8),
                            minimumSize: const Size(40, 40),
                            splashFactory: NoSplash.splashFactory,
                            overlayColor: Colors.transparent,
                          ),
                          onPressed: _previewReady
                              ? () => _setPreviewPlaying(!_previewPlaying)
                              : null,
                          icon: Icon(
                            _previewPlaying
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            size: 22,
                          ),
                        ),
                        IconButton(
                          tooltip: '下一小节',
                          visualDensity: VisualDensity.compact,
                          color: Colors.white70,
                          onPressed: _previewReady ? _nextPreviewMeasure : null,
                          icon: const Icon(Icons.skip_next_rounded, size: 22),
                        ),
                        const Spacer(),
                        ValueListenableBuilder<double>(
                          valueListenable: _previewTimeNotifier,
                          builder: (context, time, _) {
                            return Text(
                              '${_formatTime(time)} / '
                              '${_formatTime(_previewDuration)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: Colors.white70,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildPreviewCanvas(Size previewSize) {
    final error = _previewError;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            '预览生成失败\n$error',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );
    }
    final image = _previewImage;
    if (image == null) {
      return const Center(
        child: SimaiExpressiveLoadingIndicator.contained(size: 48),
      );
    }
    final pvPath = _pvVideoPath;
    final showPv =
        _usePvBackground &&
        pvPath != null &&
        pvPath.isNotEmpty &&
        widget.pvPreviewBuilder != null;
    if (!showPv) {
      return RawImage(
        image: image,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
    }
    final layout = SimaiVideoLayout.forSize(
      previewSize,
      showHeader: _showHeader,
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fromRect(
          rect: layout.pvCircleRect,
          child: ClipOval(
            child: widget.pvPreviewBuilder!(
              context,
              pvPath,
              _previewPvTimeNotifier,
              _previewPlaying && _tabController.index == 1,
            ),
          ),
        ),
        RawImage(
          image: image,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
        ),
      ],
    );
  }

  static String _formatTime(double seconds) {
    final totalSeconds = seconds.isFinite
        ? seconds.clamp(0.0, double.infinity).floor()
        : 0;
    final minutes = totalSeconds ~/ 60;
    final remainder = totalSeconds % 60;
    return '$minutes:${remainder.toString().padLeft(2, '0')}';
  }

  static String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds.clamp(0, 359999);
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds ~/ 60) % 60;
    final seconds = totalSeconds % 60;
    if (hours > 0) {
      return '$hours 小时 ${minutes.toString().padLeft(2, '0')} 分';
    }
    if (minutes > 0) {
      return '$minutes 分 ${seconds.toString().padLeft(2, '0')} 秒';
    }
    return '$seconds 秒';
  }

  static String _formatBytes(int bytes) {
    if (bytes <= 0) return '—';
    final megabytes = bytes / (1024 * 1024);
    if (megabytes < 1024) return '${megabytes.toStringAsFixed(1)} MB';
    return '${(megabytes / 1024).toStringAsFixed(2)} GB';
  }
}

class _ExportNotice extends StatelessWidget {
  const _ExportNotice();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 18, color: color),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            '此页使用独立的配置副本，改动会自动记住且不影响播放器。预览与成片读取同一份配置，固定按 1× 时间轴输出。',
            style: TextStyle(color: color, height: 1.4),
          ),
        ),
      ],
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _ProgressMetric({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(icon, size: 17, color: theme.colorScheme.onSurfaceVariant),
                const SizedBox(width: 7),
                Text(
                  label,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressNotice extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color? color;

  const _ProgressNotice({required this.icon, required this.text, this.color});

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: effectiveColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: effectiveColor, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
