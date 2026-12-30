import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../entity/LivePortrait/LivePortraitModel.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/LivePortrait/LivePortraitStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppSwitch.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/LivePortraitDemoFactory.dart';
import '../../widgets/LivePortraitPlayer.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

/// 纯自研动态立绘预览与搭档按需下载页：支持服务端搭档动图+独立语音包按需下载、本机导入与程序化示例。
class LivePortraitPreviewPage extends StatefulWidget {
  const LivePortraitPreviewPage({super.key});

  @override
  State<LivePortraitPreviewPage> createState() =>
      _LivePortraitPreviewPageState();
}

class _LivePortraitPreviewPageState extends State<LivePortraitPreviewPage> {
  final LivePortraitController _controller = LivePortraitController();
  final TextEditingController _searchController = TextEditingController();

  bool _initializing = true;
  bool _importing = false;
  bool _loadingRemote = false;
  AppError? _remoteError;

  String _customCatalogUrl = '';
  String _catalogUrl = '';
  String _selectedId = LivePortraitDemoFactory.demoPackId;
  String _activeClipName = '';
  LivePortraitSemanticAction? _activeAction = LivePortraitSemanticAction.idle;
  String? _activeVoicePath;
  String _searchQuery = '';
  int _libraryTab = 0;
  bool _paused = false;
  bool _voiceEnabled = true;
  bool _homeCompanionEnabled = false;
  int _storageBytes = 0;

  LivePortraitBundle? _demoBundle;
  LivePortraitBundle? _activeBundle;
  List<LivePortraitPackMeta> _installedPacks = const [];
  List<LivePortraitRemoteEntry> _remoteEntries = const [];
  final Map<String, double?> _downloadProgress = {};

  int _selectGen = 0;
  int _remoteGen = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    final demo = await LivePortraitDemoFactory.build();
    final packs = await LivePortraitStore.instance.listInstalledPacks();
    final customCatalogUrl =
        await LivePortraitStore.instance.loadCustomCatalogUrl();
    final catalogUrl = await LivePortraitStore.instance.loadCatalogUrl();
    final savedSelectedId = await LivePortraitStore.instance.loadSelectedId();
    final voiceEnabled = await LivePortraitStore.instance.loadVoiceEnabled();
    final homeCompanionEnabled =
        await LivePortraitStore.instance.loadHomeCompanionEnabled();
    final storageBytes = await LivePortraitStore.instance.measureStorageBytes();
    if (!mounted) return;

    final targetPack =
        packs.where((e) => e.id == savedSelectedId).firstOrNull;
    LivePortraitBundle active = demo;
    var selectedId = LivePortraitDemoFactory.demoPackId;
    if (targetPack != null) {
      try {
        active = await LivePortraitStore.instance.loadBundle(targetPack);
        selectedId = targetPack.id;
      } catch (_) {
        // 已缓存包损坏时安全回退内置示例，不阻塞页面进入。
        active = demo;
        selectedId = LivePortraitDemoFactory.demoPackId;
      }
    }
    if (!mounted) return;
    setState(() {
      _demoBundle = demo;
      _installedPacks = packs;
      _customCatalogUrl = customCatalogUrl;
      _catalogUrl = catalogUrl;
      _activeBundle = active;
      _selectedId = selectedId;
      _activeClipName = active.model.defaultClip;
      _activeAction = active.model.semanticActionForClip(_activeClipName);
      _activeVoicePath = null;
      _voiceEnabled = voiceEnabled;
      _homeCompanionEnabled = homeCompanionEnabled;
      _storageBytes = storageBytes;
      _initializing = false;
    });
    if (catalogUrl.isNotEmpty) {
      unawaited(_refreshRemoteCatalog());
    }
  }

  Future<void> _reloadInstalledState() async {
    final packs = await LivePortraitStore.instance.listInstalledPacks();
    final storageBytes = await LivePortraitStore.instance.measureStorageBytes();
    if (!mounted) return;
    setState(() {
      _installedPacks = packs;
      _storageBytes = storageBytes;
    });
  }

  Future<void> _toggleVoice() async {
    final next = !_voiceEnabled;
    setState(() => _voiceEnabled = next);
    await LivePortraitStore.instance.saveVoiceEnabled(next);
  }

  Future<void> _toggleHomeCompanion(bool next) async {
    setState(() => _homeCompanionEnabled = next);
    await LivePortraitStore.instance.saveHomeCompanionEnabled(next);
    if (!mounted) return;
    final l10n = context.l10n;
    AppToast.show(
      next
          ? l10n.livePortraitHomeCompanionEnabledToast
          : l10n.livePortraitHomeCompanionDisabledToast,
      tone: next ? AppToastTone.success : AppToastTone.info,
    );
  }

  Future<void> _selectPack(String packId, {bool forceReload = false}) async {
    if (!forceReload && packId == _selectedId) return;
    final gen = ++_selectGen;
    try {
      LivePortraitBundle bundle;
      if (packId == LivePortraitDemoFactory.demoPackId) {
        bundle = _demoBundle ?? await LivePortraitDemoFactory.build();
      } else {
        final meta = _installedPacks.where((e) => e.id == packId).firstOrNull;
        if (meta == null) return;
        bundle = await LivePortraitStore.instance.loadBundle(meta);
      }
      if (!mounted || gen != _selectGen) return;
      _paused = false;
      _controller.setPaused(false);
      setState(() {
        _selectedId = packId;
        _activeBundle = bundle;
        _activeClipName = bundle.model.defaultClip;
        _activeAction = bundle.model.semanticActionForClip(_activeClipName);
        _activeVoicePath = null;
      });
      await LivePortraitStore.instance.saveSelectedId(
        packId == LivePortraitDemoFactory.demoPackId ? null : packId,
      );
    } catch (e, stack) {
      if (!mounted || gen != _selectGen) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '加载立绘包',
              ),
      );
    }
  }

  Future<void> _importZip() async {
    if (_importing) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _importing = true);
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['zip'],
      );
      final path = picked?.files.single.path;
      if (path == null || path.isEmpty || !mounted) return;
      final meta = await LivePortraitStore.instance.importZipFile(File(path));
      await _reloadInstalledState();
      if (!mounted) return;
      AppToast.show(
        context.l10n.livePortraitImportSuccess(meta.displayName),
        tone: AppToastTone.success,
      );
      await _selectPack(meta.id, forceReload: true);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '导入立绘包',
              ),
      );
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _configureCatalog() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final updated = await showDialog<String>(
      context: context,
      builder: (_) => _RemoteCatalogDialog(initialUrl: _customCatalogUrl),
    );
    if (!mounted || updated == null) return;
    try {
      await LivePortraitStore.instance.saveCatalogUrl(updated);
      final customUrl =
          await LivePortraitStore.instance.loadCustomCatalogUrl();
      final activeUrl = await LivePortraitStore.instance.loadCatalogUrl();
      if (!mounted) return;
      setState(() {
        _customCatalogUrl = customUrl;
        _catalogUrl = activeUrl;
        _remoteEntries = const [];
        _remoteError = null;
      });
      if (activeUrl.isNotEmpty) {
        await _refreshRemoteCatalog();
      }
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '保存立绘源地址',
              ),
      );
    }
  }

  Future<void> _refreshRemoteCatalog() async {
    if (_catalogUrl.isEmpty) return;
    final gen = ++_remoteGen;
    setState(() {
      _loadingRemote = true;
      _remoteError = null;
    });
    try {
      final entries =
          await LivePortraitStore.instance.fetchRemoteCatalog(_catalogUrl);
      if (!mounted || gen != _remoteGen) return;
      setState(() {
        _remoteEntries = entries;
        _loadingRemote = false;
      });
    } catch (e, stack) {
      if (!mounted || gen != _remoteGen) return;
      setState(() {
        _loadingRemote = false;
        _remoteError = e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '获取远端立绘目录',
              );
      });
    }
  }

  Future<void> _downloadRemote(LivePortraitRemoteEntry entry) async {
    if (_downloadProgress.containsKey(entry.id)) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _downloadProgress[entry.id] = 0);
    try {
      final meta = await LivePortraitStore.instance.downloadRemotePack(
        entry,
        onProgress: (value) {
          if (mounted) {
            setState(() => _downloadProgress[entry.id] = value);
          }
        },
      );
      await _reloadInstalledState();
      if (!mounted) return;
      setState(() => _downloadProgress.remove(entry.id));
      AppToast.show(
        context.l10n.livePortraitDownloadSuccess(meta.displayName),
        tone: AppToastTone.success,
      );
      await _selectPack(meta.id, forceReload: true);
    } catch (e, stack) {
      if (!mounted) return;
      setState(() => _downloadProgress.remove(entry.id));
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '下载立绘包',
              ),
      );
    }
  }

  Future<void> _confirmDeletePack(LivePortraitPackMeta meta) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.livePortraitDeleteTitle),
        content: Text(l10n.livePortraitDeleteConfirm(meta.displayName)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: Text(l10n.issueAuthorDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await LivePortraitStore.instance.deletePack(meta.id);
    await _reloadInstalledState();
    if (!mounted) return;
    if (_selectedId == meta.id) {
      await _selectPack(LivePortraitDemoFactory.demoPackId);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '—';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  String _sourceLabel(BuildContext context, LivePortraitPackSource source) {
    final l10n = context.l10n;
    return switch (source) {
      LivePortraitPackSource.builtinDemo => l10n.livePortraitSourceBuiltin,
      LivePortraitPackSource.localImport => l10n.livePortraitSourceLocal,
      LivePortraitPackSource.remoteCache => l10n.livePortraitSourceRemote,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final installedById = {for (final m in _installedPacks) m.id: m};
    final remoteIds = {for (final e in _remoteEntries) e.id};
    final query = _searchQuery.trim().toLowerCase();
    final filteredRemote = query.isEmpty
        ? _remoteEntries
        : _remoteEntries
            .where(
              (e) =>
                  e.displayName.toLowerCase().contains(query) ||
                  e.id.toLowerCase().contains(query),
            )
            .toList(growable: false);
    final extraPacks = _installedPacks
        .where((m) => !remoteIds.contains(m.id))
        .toList(growable: false);

    return BackgroundPageScaffold(
      title: l10n.livePortraitTitle,
      actions: [
        IconButton(
          tooltip: l10n.livePortraitImportButton,
          onPressed: _importing ? null : _importZip,
          icon: _importing
              ? const ExpressiveLoadingIndicator(size: 19)
              : const Icon(Icons.folder_zip_outlined),
        ),
        IconButton(
          tooltip: l10n.livePortraitCatalogConfigButton,
          onPressed: _configureCatalog,
          icon: const Icon(Icons.cloud_outlined),
        ),
      ],
      child: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              6,
              AppDesignTokens.gutter,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: _initializing || _activeBundle == null
                  ? _buildStageSkeleton(context)
                  : _buildStageCard(context, _activeBundle!),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              AppDesignTokens.cardGap,
              AppDesignTokens.gutter,
              10,
            ),
            sliver: SliverToBoxAdapter(
              child: _buildLibraryHeader(
                context,
                remoteCount: _remoteEntries.length,
                localCount: 1 + extraPacks.length,
              ),
            ),
          ),
          if (_initializing)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                0,
                AppDesignTokens.gutter,
                24 + safeBottom,
              ),
              sliver: SliverToBoxAdapter(
                child: _buildLibrarySkeleton(context),
              ),
            )
          else if (_libraryTab == 0)
            ..._buildRemoteSlivers(
              context,
              filtered: filteredRemote,
              installedById: installedById,
              safeBottom: safeBottom,
            )
          else
            ..._buildLocalSlivers(
              context,
              extraPacks: extraPacks,
              safeBottom: safeBottom,
            ),
        ],
      ),
    );
  }

  /// 初始化首帧的展示台框架占位（§22.16），避免整页空白与布局跳动。
  Widget _buildStageSkeleton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 300,
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.45),
              ),
            ),
            alignment: Alignment.center,
            child: const ExpressiveLoadingIndicator.contained(size: 46),
          ),
          const SizedBox(height: 12),
          Container(
            height: 48,
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 160,
              height: 18,
              decoration: BoxDecoration(
                color: AppSurfaces.track(context),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              width: 220,
              height: 12,
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLibrarySkeleton(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          for (var i = 0; i < 2; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 140,
                        height: 14,
                        decoration: BoxDecoration(
                          color: AppSurfaces.track(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        width: 190,
                        height: 12,
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  String _semanticLabel(
    BuildContext context,
    LivePortraitSemanticAction action,
  ) {
    final l10n = context.l10n;
    return switch (action) {
      LivePortraitSemanticAction.idle => l10n.livePortraitActionIdle,
      LivePortraitSemanticAction.welcome => l10n.livePortraitActionWelcome,
      LivePortraitSemanticAction.fun => l10n.livePortraitActionFun,
      LivePortraitSemanticAction.sad => l10n.livePortraitActionSad,
    };
  }

  /// 将原始动作名转换为面向玩家的可读标签（彻底消除 `Navi_*` 内部代号）。
  String _displayClipLabel(BuildContext context, LivePortraitModel model) {
    final semantic = _activeAction ?? model.semanticActionForClip(_activeClipName);
    if (semantic != null) return _semanticLabel(context, semantic);
    final raw = _activeClipName.trim();
    if (raw.isEmpty) return '';
    return raw
        .replaceFirst(RegExp(r'^Navi_', caseSensitive: false), '')
        .replaceAll('_', ' ')
        .trim();
  }

  void _openVoiceLibrary(BuildContext context, LivePortraitVoicePack voicePack) {
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppSurfaces.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _VoiceLibrarySheet(
        voicePack: voicePack,
        controller: _controller,
        initialPlayingPath: _activeVoicePath,
        onBeforePlay: () {
          if (!_voiceEnabled) {
            setState(() => _voiceEnabled = true);
            unawaited(LivePortraitStore.instance.saveVoiceEnabled(true));
          }
        },
      ),
    );
  }

  Widget _buildStageCard(BuildContext context, LivePortraitBundle bundle) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final model = bundle.model;
    final voicePack = bundle.voicePack;
    final voiceCount = voicePack?.totalVoiceCount ?? 0;
    final semanticActions = model.availableSemanticActions;
    final customClips = model.customClips;
    final clipLabel = _displayClipLabel(context, model);
    final selectedMeta =
        _installedPacks.where((e) => e.id == _selectedId).firstOrNull;
    final source = selectedMeta?.source ?? LivePortraitPackSource.builtinDemo;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 纯净画布：移除遮挡角色头部的右上角悬浮图标，独立隔离重绘边界。
          RepaintBoundary(
            child: Container(
              height: 300,
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: LivePortraitPlayer(
                      bundle: bundle,
                      controller: _controller,
                      paused: _paused,
                      soundEnabled: _voiceEnabled,
                      autoPlayWelcome: true,
                      onClipChanged: (name) {
                        if (mounted && _activeClipName != name) {
                          setState(() => _activeClipName = name);
                        }
                      },
                      onActionChanged: (action) {
                        if (mounted && _activeAction != action) {
                          setState(() => _activeAction = action);
                        }
                      },
                      onVoiceChanged: (path) {
                        if (mounted && _activeVoicePath != path) {
                          setState(() => _activeVoicePath = path);
                        }
                      },
                    ),
                  ),
                  if (clipLabel.isNotEmpty)
                    Positioned(
                      left: 10,
                      bottom: 10,
                      right: 10,
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppSurfaces.card(context)
                                  .withValues(alpha: 0.92),
                              borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusPill,
                              ),
                              border: Border.all(color: scheme.outlineVariant),
                            ),
                            child: Text(
                              clipLabel,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          // 控制坞：三枚等宽操作按钮移出画布，大字号与多语言下等比缩放绝不截断。
          _buildControlDock(context),
          const SizedBox(height: 14),
          // 标题独占整行、自然换行（§22.10）。
          Text(
            model.displayName,
            softWrap: true,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              height: 1.3,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppBadge(
                text: _sourceLabel(context, source),
                background: scheme.primaryContainer,
                foreground: scheme.onPrimaryContainer,
                numeric: false,
                fontSize: 11,
              ),
              AppBadge(
                text: bundle.hasVoice && voiceCount > 0
                    ? l10n.livePortraitVoiceCountBadge(voiceCount)
                    : (bundle.hasVoice
                        ? l10n.livePortraitVoiceReady
                        : l10n.livePortraitVoiceMissing),
                background: bundle.hasVoice
                    ? scheme.secondaryContainer
                    : AppSurfaces.inset(context),
                foreground: bundle.hasVoice
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
                numeric: false,
                fontSize: 11,
              ),
              if (voicePack != null && voicePack.allCues.isNotEmpty)
                LinkPill(
                  label: l10n.livePortraitVoiceLibraryButton,
                  onTap: () => _openVoiceLibrary(context, voicePack),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.livePortraitModelMeta(
              '${model.nodes.length}',
              '${semanticActions.length + customClips.length}',
              selectedMeta == null
                  ? '—'
                  : _formatBytes(selectedMeta.totalSizeBytes),
            ),
            softWrap: true,
            style: AppTheme.number(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (semanticActions.isNotEmpty || customClips.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < semanticActions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    FilterPill(
                      label: _semanticLabel(context, semanticActions[i]),
                      selected: _activeAction == semanticActions[i],
                      onTap: () =>
                          _controller.playSemanticAction(semanticActions[i]),
                    ),
                  ],
                  for (var i = 0; i < customClips.length; i++) ...[
                    if (semanticActions.isNotEmpty || i > 0)
                      const SizedBox(width: 6),
                    FilterPill(
                      label: customClips[i].name
                          .replaceFirst(
                              RegExp(r'^Navi_', caseSensitive: false), '')
                          .replaceAll('_', ' ')
                          .trim(),
                      selected: _activeAction == null &&
                          _activeClipName == customClips[i].name,
                      onTap: () => _controller.playClip(
                        customClips[i].name,
                        returnToDefaultWhenDone:
                            customClips[i].name != model.defaultClip &&
                                !customClips[i].loop,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            bundle.hasVoice
                ? l10n.livePortraitTapHintWithVoice
                : l10n.livePortraitTapHint,
            softWrap: true,
            style: TextStyle(
              fontSize: 12,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.75),
                width: 0.75,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.home_outlined,
                  size: 18,
                  color: _homeCompanionEnabled
                      ? scheme.primary
                      : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.livePortraitHomeCompanionTitle,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.livePortraitHomeCompanionSubtitle,
                        style: TextStyle(
                          fontSize: 11.5,
                          height: 1.35,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                AppSwitch(
                  value: _homeCompanionEnabled,
                  onChanged: _toggleHomeCompanion,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControlDock(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    Widget dockButton({
      required IconData icon,
      required String label,
      required bool active,
      required VoidCallback onTap,
    }) {
      final foreground = active ? scheme.primary : scheme.onSurfaceVariant;
      return Expanded(
        child: PressScale(
          scale: 0.95,
          child: Semantics(
            button: true,
            label: label,
            child: Material(
              color: active
                  ? scheme.primaryContainer.withValues(alpha: 0.55)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 9,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 20, color: foreground),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          softWrap: false,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Row(
        children: [
          dockButton(
            icon: _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            label: _paused ? l10n.livePortraitResume : l10n.livePortraitPause,
            active: !_paused,
            onTap: () {
              final next = !_paused;
              setState(() => _paused = next);
              _controller.setPaused(next);
            },
          ),
          const SizedBox(width: 4),
          dockButton(
            icon: Icons.auto_awesome_rounded,
            label: l10n.livePortraitTriggerAction,
            active: false,
            onTap: _controller.triggerRandomInteraction,
          ),
          const SizedBox(width: 4),
          dockButton(
            icon: _voiceEnabled
                ? Icons.volume_up_rounded
                : Icons.volume_off_rounded,
            label: _voiceEnabled ? l10n.livePortraitMute : l10n.livePortraitUnmute,
            active: _voiceEnabled,
            onTap: _toggleVoice,
          ),
        ],
      ),
    );
  }

  /// 搭档库切换栏 + 轻量工具条 + 常驻不回收搜索框（§22.13）。
  Widget _buildLibraryHeader(
    BuildContext context, {
    required int remoteCount,
    required int localCount,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isRemote = _libraryTab == 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedTabs(
          height: 46,
          inlineCaption: true,
          items: [
            SegmentedTabItem(
              l10n.livePortraitRemoteTitle,
              caption: remoteCount > 0 ? '$remoteCount' : null,
            ),
            SegmentedTabItem(
              l10n.livePortraitLocalSectionTitle,
              caption: '$localCount',
            ),
          ],
          selectedIndex: _libraryTab,
          onChanged: (index) {
            if (index == _libraryTab) return;
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _libraryTab = index);
          },
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              _installedPacks.isNotEmpty
                  ? l10n.livePortraitStorageSummary(
                      '${_installedPacks.length}',
                      _formatBytes(_storageBytes),
                    )
                  : (isRemote
                      ? l10n.livePortraitPartnerPickerTitle
                      : l10n.livePortraitLocalSectionTitle),
              softWrap: true,
              style: AppTheme.number(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (isRemote)
              TextButton.icon(
                onPressed: _loadingRemote ? null : _refreshRemoteCatalog,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: _loadingRemote
                    ? const ExpressiveLoadingIndicator(size: 15)
                    : const Icon(Icons.refresh_rounded, size: 17),
                label: Text(l10n.flowRefresh),
              )
            else
              OutlinedButton.icon(
                onPressed: _importing ? null : _importZip,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(l10n.livePortraitImportButton),
              ),
          ],
        ),
        if (isRemote && _remoteEntries.isNotEmpty) ...[
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration().insetLabel(context).copyWith(
                  hintText: l10n.livePortraitSearchHint,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 11,
                  ),
                  prefixIcon: const Icon(Icons.search_rounded, size: 19),
                  suffixIcon: _searchQuery.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildRemoteSlivers(
    BuildContext context, {
    required List<LivePortraitRemoteEntry> filtered,
    required Map<String, LivePortraitPackMeta> installedById,
    required double safeBottom,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottomPad = 24 + safeBottom;

    if (_remoteError != null) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            0,
            AppDesignTokens.gutter,
            bottomPad,
          ),
          sliver: SliverToBoxAdapter(
            child: AppCard(
              child: EmptyState(
                error: _remoteError,
                actionLabel: l10n.flowRetry,
                onAction: _refreshRemoteCatalog,
              ),
            ),
          ),
        ),
      ];
    }
    if (_loadingRemote && _remoteEntries.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            0,
            AppDesignTokens.gutter,
            bottomPad,
          ),
          sliver: SliverToBoxAdapter(
            child: _buildLibrarySkeleton(context),
          ),
        ),
      ];
    }
    if (_remoteEntries.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            0,
            AppDesignTokens.gutter,
            bottomPad,
          ),
          sliver: SliverToBoxAdapter(
            child: AppCard(
              child: Text(
                l10n.livePortraitRemoteNoItems,
                softWrap: true,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ),
      ];
    }
    if (filtered.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            0,
            AppDesignTokens.gutter,
            bottomPad,
          ),
          sliver: SliverToBoxAdapter(
            child: AppCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  l10n.livePortraitSearchEmpty,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          bottomPad,
        ),
        sliver: SliverList.builder(
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final entry = filtered[index];
            return Padding(
              padding: EdgeInsets.only(
                bottom: index == filtered.length - 1
                    ? 0
                    : AppDesignTokens.itemGap - 2,
              ),
              child: _buildPartnerCard(
                context,
                entry,
                installedById[entry.id],
              ),
            );
          },
        ),
      ),
    ];
  }

  /// 上下双层搭档卡片：上层文本独享整行宽自然换行，下层独立放进度与操作按钮。
  Widget _buildPartnerCard(
    BuildContext context,
    LivePortraitRemoteEntry entry,
    LivePortraitPackMeta? installed,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final progress = _downloadProgress[entry.id];
    final isDownloading = _downloadProgress.containsKey(entry.id);
    final isSelected = installed != null && _selectedId == installed.id;
    final motionUpdate = installed != null && installed.version != entry.version;
    final voiceUpdate = installed != null &&
        entry.hasVoice &&
        installed.voiceVersion != entry.voiceVersion;
    final hasUpdate = motionUpdate || voiceUpdate;
    final voiceOnlyUpdate = !motionUpdate && voiceUpdate;
    final canTapCard = installed != null && !hasUpdate && !isDownloading;

    final sizeLine = entry.hasVoice
        ? l10n.livePortraitMotionVoiceSize(
            _formatBytes(entry.sizeBytes),
            _formatBytes(entry.voiceSizeBytes),
          )
        : _formatBytes(entry.sizeBytes);

    final bgColor = isSelected
        ? Color.alphaBlend(
            scheme.primaryContainer.withValues(alpha: 0.28),
            AppSurfaces.card(context),
          )
        : AppSurfaces.card(context);

    final body = Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 上层：缩略图 + 完整换行名称 / 体积 / 状态徽章
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPartnerThumb(
                context,
                entry,
                installed,
                selected: isSelected,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.displayName,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.32,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      sizeLine,
                      softWrap: true,
                      style: AppTheme.number(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (isSelected || voiceOnlyUpdate) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          if (isSelected)
                            AppBadge(
                              text: l10n.livePortraitInUseBadge,
                              background: scheme.primary,
                              foreground: scheme.onPrimary,
                              numeric: false,
                              fontSize: 11,
                            ),
                          if (voiceOnlyUpdate)
                            AppBadge(
                              text: l10n.livePortraitVoiceUpdateHint,
                              background: scheme.tertiaryContainer,
                              foreground: scheme.onTertiaryContainer,
                              numeric: false,
                              fontSize: 11,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          // 下载进度条（独立一行，附等宽百分比）
          if (isDownloading) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: SmoothLinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    allowWavy: true,
                    color: scheme.primary,
                    backgroundColor: AppSurfaces.track(context),
                    borderRadius: BorderRadius.circular(
                      AppDesignTokens.radiusPill,
                    ),
                  ),
                ),
                if (progress != null) ...[
                  const SizedBox(width: 10),
                  Text(
                    '${(progress.clamp(0.0, 1.0) * 100).round()}%',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 12),
          // 下层：操作区独占整行，右对齐可换行，与标题彻底零冲突。
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (installed != null)
                IconButton(
                  tooltip: l10n.issueAuthorDelete,
                  onPressed: isDownloading
                      ? null
                      : () => _confirmDeletePack(installed),
                  style: IconButton.styleFrom(
                    backgroundColor: AppSurfaces.inset(context),
                  ),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: scheme.error,
                  ),
                ),
              if (installed != null && !hasUpdate) ...[
                if (!isSelected)
                  FilledButton.tonal(
                    onPressed:
                        isDownloading ? null : () => _selectPack(installed.id),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(l10n.livePortraitUseButton),
                  ),
              ] else
                FilledButton.tonalIcon(
                  onPressed:
                      isDownloading ? null : () => _downloadRemote(entry),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: Icon(
                    hasUpdate ? Icons.system_update_alt_rounded : Icons.download_rounded,
                    size: 17,
                  ),
                  label: Text(
                    hasUpdate
                        ? l10n.livePortraitUpdateButton
                        : l10n.livePortraitDownloadButton,
                  ),
                ),
            ],
          ),
        ],
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
      side: isSelected
          ? BorderSide(color: scheme.primary, width: 1.5)
          : BorderSide.none,
    );

    if (canTapCard) {
      return PressScale(
        scale: 0.985,
        child: Material(
          color: bgColor,
          clipBehavior: Clip.antiAlias,
          shape: shape,
          child: InkWell(
            onTap: () => _selectPack(installed.id),
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: body,
          ),
        ),
      );
    }

    return Material(
      color: bgColor,
      clipBehavior: Clip.antiAlias,
      shape: shape,
      child: body,
    );
  }

  Widget _buildPartnerThumb(
    BuildContext context,
    LivePortraitRemoteEntry entry,
    LivePortraitPackMeta? installed, {
    bool selected = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: 56,
      height: 56,
      color: AppSurfaces.inset(context),
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        size: 26,
        color: scheme.onSurfaceVariant,
      ),
    );

    Widget image = placeholder;
    if (installed?.previewPath != null &&
        installed!.previewPath!.isNotEmpty) {
      image = Image.file(
        File(installed.previewPath!),
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else if (entry.previewUrl != null && entry.previewUrl!.isNotEmpty) {
      image = CachedNetworkImage(
        imageUrl: entry.previewUrl!,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          child: SizedBox(
            width: 56,
            height: 56,
            child: image,
          ),
        ),
        if (selected)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppSurfaces.card(context),
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 12,
                color: scheme.onPrimary,
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildLocalSlivers(
    BuildContext context, {
    required List<LivePortraitPackMeta> extraPacks,
    required double safeBottom,
  }) {
    final l10n = context.l10n;
    final demoName =
        _demoBundle?.model.displayName ?? l10n.livePortraitSourceBuiltin;
    final total = 1 + extraPacks.length;

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          24 + safeBottom,
        ),
        sliver: SliverList.builder(
          itemCount: total,
          itemBuilder: (context, index) {
            final isLast = index == total - 1;
            if (index == 0) {
              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                child: _buildLocalPackCard(
                  context,
                  id: LivePortraitDemoFactory.demoPackId,
                  title: demoName,
                  subtitle: l10n.livePortraitProceduralBadge,
                  source: LivePortraitPackSource.builtinDemo,
                ),
              );
            }
            final meta = extraPacks[index - 1];
            return Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
              child: _buildLocalPackCard(
                context,
                id: meta.id,
                title: meta.displayName,
                subtitle:
                    'v${meta.version}${meta.totalSizeBytes > 0 ? ' · ${_formatBytes(meta.totalSizeBytes)}' : ''}',
                source: meta.source,
                onDelete: () => _confirmDeletePack(meta),
              ),
            );
          },
        ),
      ),
    ];
  }

  Widget _buildLocalPackCard(
    BuildContext context, {
    required String id,
    required String title,
    required String subtitle,
    required LivePortraitPackSource source,
    VoidCallback? onDelete,
  }) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final selected = _selectedId == id;
    final bgColor = selected
        ? Color.alphaBlend(
            scheme.primaryContainer.withValues(alpha: 0.28),
            AppSurfaces.card(context),
          )
        : AppSurfaces.card(context);

    return PressScale(
      scale: 0.985,
      child: Material(
        color: bgColor,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
          side: selected
              ? BorderSide(color: scheme.primary, width: 1.5)
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: () => _selectPack(id),
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 20,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.32,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          AppBadge(
                            text: _sourceLabel(context, source),
                            background: selected
                                ? scheme.primaryContainer
                                : AppSurfaces.inset(context),
                            foreground: selected
                                ? scheme.onPrimaryContainer
                                : scheme.onSurfaceVariant,
                            numeric: false,
                            fontSize: 11,
                          ),
                          if (selected)
                            AppBadge(
                              text: l10n.livePortraitInUseBadge,
                              background: scheme.primary,
                              foreground: scheme.onPrimary,
                              numeric: false,
                              fontSize: 11,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        softWrap: true,
                        style: AppTheme.number(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                if (onDelete != null) ...[
                  const SizedBox(width: 6),
                  IconButton(
                    tooltip: l10n.issueAuthorDelete,
                    onPressed: onDelete,
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: scheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 远端资源源地址配置对话框（控制器归属 State.dispose，遵守 §15）。
class _RemoteCatalogDialog extends StatefulWidget {
  final String initialUrl;

  const _RemoteCatalogDialog({required this.initialUrl});

  @override
  State<_RemoteCatalogDialog> createState() => _RemoteCatalogDialogState();
}

class _RemoteCatalogDialogState extends State<_RemoteCatalogDialog> {
  late final TextEditingController _urlController =
      TextEditingController(text: widget.initialUrl);
  String? _errorText;

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  void _confirm() {
    final trimmed = _urlController.text.trim();
    if (trimmed.isNotEmpty) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        setState(() => _errorText = context.l10n.livePortraitCatalogUrlError);
        return;
      }
    }
    Navigator.of(context).pop(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppAlertDialog(
      title: Text(l10n.livePortraitCatalogDialogTitle),
      subtitle: l10n.livePortraitCatalogResetHint,
      content: TextField(
        controller: _urlController,
        maxLines: 1,
        keyboardType: TextInputType.url,
        decoration: const InputDecoration().insetLabel(context).copyWith(
              labelText: 'HTTPS catalog.json',
              hintText: 'https://chiffonmai.cloud/api/assets/live-portraits/catalog.json',
              errorText: _errorText,
            ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.featureCancel),
        ),
        FilledButton(
          onPressed: _confirm,
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// 搭档全部语音分组试听抽屉：按官方语音编号区间归类，点击即同步播放语音与互动动作。
class _VoiceLibrarySheet extends StatefulWidget {
  final LivePortraitVoicePack voicePack;
  final LivePortraitController controller;
  final String? initialPlayingPath;
  final VoidCallback onBeforePlay;

  const _VoiceLibrarySheet({
    required this.voicePack,
    required this.controller,
    required this.initialPlayingPath,
    required this.onBeforePlay,
  });

  @override
  State<_VoiceLibrarySheet> createState() => _VoiceLibrarySheetState();
}

class _VoiceLibrarySheetState extends State<_VoiceLibrarySheet> {
  String? _selectedPath;

  @override
  void initState() {
    super.initState();
    _selectedPath = widget.initialPlayingPath;
  }

  int _cueNumber(String cueId) {
    final m = RegExp(r'(\d+)').firstMatch(cueId);
    return int.tryParse(m?.group(1) ?? '') ?? 999999;
  }

  List<(String, List<(String, String)>)> _grouped(BuildContext context) {
    final l = context.l10n;
    final greet = <(String, String)>[];
    final genre = <(String, String)>[];
    final gameplay = <(String, String)>[];
    final system = <(String, String)>[];

    for (final cue in widget.voicePack.allCues) {
      final num = _cueNumber(cue.cueId);
      for (final file in cue.files) {
        final pair = (cue.cueId, file);
        if (num >= 265) {
          greet.add(pair);
        } else if (num >= 80 && num <= 88) {
          genre.add(pair);
        } else if (num >= 113 && num <= 133) {
          gameplay.add(pair);
        } else {
          system.add(pair);
        }
      }
    }
    return [
      if (greet.isNotEmpty) (l.livePortraitVoiceGroupGreeting, greet),
      if (genre.isNotEmpty) (l.livePortraitVoiceGroupGenre, genre),
      if (gameplay.isNotEmpty) (l.livePortraitVoiceGroupGameplay, gameplay),
      if (system.isNotEmpty) (l.livePortraitVoiceGroupSystem, system),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final groups = _grouped(context);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.72,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.livePortraitVoiceSheetTitle,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              l.livePortraitVoiceSheetSubtitle,
              style: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final (groupTitle, items) in groups) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 8),
                      child: Row(
                        children: [
                          Text(
                            groupTitle,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${items.length}',
                            style: AppTheme.number(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (var i = 0; i < items.length; i++)
                          _VoiceChip(
                            label: l.livePortraitVoiceCueItem(
                              i + 1,
                              items[i].$1.replaceFirst('VO_000', ''),
                            ),
                            selected: _selectedPath == items[i].$2,
                            onTap: () {
                              widget.onBeforePlay();
                              setState(() => _selectedPath = items[i].$2);
                              widget.controller.playVoiceFile(
                                items[i].$2,
                                animate: true,
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _VoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : AppSurfaces.inset(context),
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.graphic_eq_rounded : Icons.play_arrow_rounded,
                size: 14,
                color: selected
                    ? scheme.onPrimaryContainer
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 4),
              Text(
                label,
                style: AppTheme.number(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
