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
  String _searchQuery = '';
  bool _paused = false;
  bool _voiceEnabled = true;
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
      _voiceEnabled = voiceEnabled;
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
      child: _initializing || _activeBundle == null
          ? const Center(
              child: ExpressiveLoadingIndicator.contained(size: 46),
            )
          : ListView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                6,
                AppDesignTokens.gutter,
                24 + safeBottom,
              ),
              children: [
                _buildStageCard(context, _activeBundle!),
                const SizedBox(height: AppDesignTokens.cardGap),
                _buildRemoteCard(context),
                const SizedBox(height: AppDesignTokens.cardGap),
                _buildInstalledCard(context),
              ],
            ),
    );
  }

  Widget _buildStageCard(BuildContext context, LivePortraitBundle bundle) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final model = bundle.model;
    final selectedMeta =
        _installedPacks.where((e) => e.id == _selectedId).firstOrNull;
    final source = selectedMeta?.source ?? LivePortraitPackSource.builtinDemo;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 290,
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
                    onClipChanged: (name) {
                      if (mounted && _activeClipName != name) {
                        setState(() => _activeClipName = name);
                      }
                    },
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        tooltip: _voiceEnabled
                            ? l10n.livePortraitMute
                            : l10n.livePortraitUnmute,
                        onPressed: _toggleVoice,
                        icon: Icon(
                          _voiceEnabled
                              ? Icons.volume_up_rounded
                              : Icons.volume_off_rounded,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: l10n.livePortraitTriggerAction,
                        onPressed: _controller.triggerRandomInteraction,
                        icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: _paused
                            ? l10n.livePortraitResume
                            : l10n.livePortraitPause,
                        onPressed: () {
                          final next = !_paused;
                          setState(() => _paused = next);
                          _controller.setPaused(next);
                        },
                        icon: Icon(
                          _paused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                if (_activeClipName.isNotEmpty)
                  Positioned(
                    left: 10,
                    bottom: 10,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppSurfaces.card(context)
                              .withValues(alpha: 0.9),
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusPill,
                          ),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Text(
                          _activeClipName,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  model.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              AppBadge(
                text: bundle.hasVoice
                    ? l10n.livePortraitVoiceReady
                    : l10n.livePortraitVoiceMissing,
                background: bundle.hasVoice
                    ? scheme.secondaryContainer
                    : AppSurfaces.inset(context),
                foreground: bundle.hasVoice
                    ? scheme.onSecondaryContainer
                    : scheme.onSurfaceVariant,
                numeric: false,
                fontSize: 10.5,
              ),
              const SizedBox(width: 6),
              AppBadge(
                text: _sourceLabel(context, source),
                background: scheme.primaryContainer,
                foreground: scheme.onPrimaryContainer,
                numeric: false,
                fontSize: 10.5,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.livePortraitModelMeta(
              '${model.nodes.length}',
              '${model.clips.length}',
              selectedMeta == null
                  ? '—'
                  : _formatBytes(selectedMeta.totalSizeBytes),
            ),
            style: AppTheme.number(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (model.clips.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < model.clips.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    FilterPill(
                      label: model.clips[i].name,
                      selected: _activeClipName == model.clips[i].name,
                      onTap: () => _controller.playClip(
                        model.clips[i].name,
                        returnToDefaultWhenDone:
                            model.clips[i].name != model.defaultClip &&
                                !model.clips[i].loop,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            bundle.hasVoice
                ? l10n.livePortraitTapHintWithVoice
                : l10n.livePortraitTapHint,
            style: TextStyle(
              fontSize: 11.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRemoteCard(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final installedById = {for (final m in _installedPacks) m.id: m};
    final query = _searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _remoteEntries
        : _remoteEntries
            .where(
              (e) =>
                  e.displayName.toLowerCase().contains(query) ||
                  e.id.toLowerCase().contains(query),
            )
            .toList(growable: false);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        l10n.livePortraitPartnerPickerTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (_remoteEntries.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      AppBadge(
                        text: l10n.livePortraitPartnerCount(
                          '${_remoteEntries.length}',
                        ),
                        background: AppSurfaces.inset(context),
                        foreground: scheme.onSurfaceVariant,
                        numeric: false,
                        fontSize: 10.5,
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.flowRetry,
                onPressed: _loadingRemote ? null : _refreshRemoteCatalog,
                icon: _loadingRemote
                    ? const ExpressiveLoadingIndicator(size: 16)
                    : const Icon(Icons.refresh_rounded, size: 19),
              ),
              TextButton(
                onPressed: _configureCatalog,
                child: Text(l10n.livePortraitCatalogConfigButton),
              ),
            ],
          ),
          if (_remoteEntries.isNotEmpty) ...[
            const SizedBox(height: 6),
            TextField(
              controller: _searchController,
              onChanged: (value) => setState(() => _searchQuery = value),
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration().insetLabel(context).copyWith(
                    hintText: l10n.livePortraitSearchHint,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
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
          if (_remoteError != null) ...[
            const SizedBox(height: 8),
            EmptyState(
              error: _remoteError,
              actionLabel: l10n.flowRetry,
              onAction: _refreshRemoteCatalog,
            ),
          ] else if (_loadingRemote && _remoteEntries.isEmpty) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Center(child: ExpressiveLoadingIndicator(size: 24)),
            ),
          ] else if (_remoteEntries.isEmpty) ...[
            const SizedBox(height: 6),
            Text(
              l10n.livePortraitRemoteNoItems,
              style: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ] else if (filtered.isEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                l10n.livePortraitSearchEmpty,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ] else ...[
            const SizedBox(height: 10),
            for (var i = 0; i < filtered.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _buildPartnerRow(
                context,
                filtered[i],
                installedById[filtered[i].id],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildPartnerRow(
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

    final sizeLine = entry.hasVoice
        ? l10n.livePortraitMotionVoiceSize(
            _formatBytes(entry.sizeBytes),
            _formatBytes(entry.voiceSizeBytes),
          )
        : _formatBytes(entry.sizeBytes);

    return Material(
      color: isSelected
          ? scheme.primaryContainer.withValues(alpha: 0.36)
          : AppSurfaces.inset(context),
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        onTap: (installed != null && !hasUpdate && !isDownloading)
            ? () => _selectPack(installed.id)
            : null,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 9, 8, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  _buildPartnerThumb(context, entry, installed),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                entry.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            if (voiceOnlyUpdate) ...[
                              const SizedBox(width: 6),
                              AppBadge(
                                text: l10n.livePortraitVoiceUpdateHint,
                                background: scheme.tertiaryContainer,
                                foreground: scheme.onTertiaryContainer,
                                numeric: false,
                                fontSize: 10,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          sizeLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTheme.number(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (installed != null && !hasUpdate) ...[
                    if (isSelected)
                      AppBadge(
                        text: l10n.livePortraitInUseBadge,
                        background: scheme.primary,
                        foreground: scheme.onPrimary,
                        numeric: false,
                        fontSize: 11,
                      )
                    else
                      OutlinedButton(
                        onPressed: () => _selectPack(installed.id),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        child: Text(l10n.livePortraitUseButton),
                      ),
                    IconButton(
                      tooltip: l10n.issueAuthorDelete,
                      onPressed: isDownloading
                          ? null
                          : () => _confirmDeletePack(installed),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: scheme.error,
                      ),
                    ),
                  ] else ...[
                    FilledButton.tonal(
                      onPressed:
                          isDownloading ? null : () => _downloadRemote(entry),
                      style: FilledButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        hasUpdate
                            ? l10n.livePortraitUpdateButton
                            : l10n.livePortraitDownloadButton,
                      ),
                    ),
                    if (installed != null)
                      IconButton(
                        tooltip: l10n.issueAuthorDelete,
                        onPressed: isDownloading
                            ? null
                            : () => _confirmDeletePack(installed),
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                          color: scheme.error,
                        ),
                      ),
                  ],
                ],
              ),
              if (isDownloading) ...[
                const SizedBox(height: 8),
                SmoothLinearProgressIndicator(
                  value: progress,
                  minHeight: 5,
                  color: scheme.primary,
                  backgroundColor: AppSurfaces.track(context),
                  borderRadius: BorderRadius.circular(
                    AppDesignTokens.radiusPill,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPartnerThumb(
    BuildContext context,
    LivePortraitRemoteEntry entry,
    LivePortraitPackMeta? installed,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final placeholder = Container(
      width: 48,
      height: 48,
      color: AppSurfaces.card(context),
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        size: 22,
        color: scheme.onSurfaceVariant,
      ),
    );

    Widget image = placeholder;
    if (installed?.previewPath != null &&
        installed!.previewPath!.isNotEmpty) {
      image = Image.file(
        File(installed.previewPath!),
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else if (entry.previewUrl != null && entry.previewUrl!.isNotEmpty) {
      image = CachedNetworkImage(
        imageUrl: entry.previewUrl!,
        width: 48,
        height: 48,
        fit: BoxFit.cover,
        placeholder: (_, __) => placeholder,
        errorWidget: (_, __, ___) => placeholder,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 48,
        height: 48,
        child: image,
      ),
    );
  }

  Widget _buildInstalledCard(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final demoName =
        _demoBundle?.model.displayName ?? l10n.livePortraitSourceBuiltin;
    final remoteIds = {for (final e in _remoteEntries) e.id};
    final extraPacks = _installedPacks
        .where((m) => !remoteIds.contains(m.id))
        .toList(growable: false);

    Widget buildRow({
      required String id,
      required String title,
      required String subtitle,
      required LivePortraitPackSource source,
      VoidCallback? onDelete,
    }) {
      final selected = _selectedId == id;
      return PressScale(
        scale: 0.985,
        child: Material(
          color: selected
              ? scheme.primaryContainer.withValues(alpha: 0.36)
              : AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: () => _selectPack(id),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_off_rounded,
                    size: 19,
                    color: selected ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_sourceLabel(context, source)} · $subtitle',
                          style: AppTheme.number(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onDelete != null)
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
              ),
            ),
          ),
        ),
      );
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.livePortraitLocalSectionTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (_installedPacks.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.livePortraitStorageSummary(
                          '${_installedPacks.length}',
                          _formatBytes(_storageBytes),
                        ),
                        style: AppTheme.number(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              OutlinedButton.icon(
                onPressed: _importing ? null : _importZip,
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  side: BorderSide(color: scheme.outlineVariant),
                ),
                icon: const Icon(Icons.add_rounded, size: 16),
                label: Text(
                  l10n.livePortraitImportButton,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          buildRow(
            id: LivePortraitDemoFactory.demoPackId,
            title: demoName,
            subtitle: l10n.livePortraitProceduralBadge,
            source: LivePortraitPackSource.builtinDemo,
          ),
          for (final meta in extraPacks) ...[
            const SizedBox(height: 8),
            buildRow(
              id: meta.id,
              title: meta.displayName,
              subtitle:
                  'v${meta.version}${meta.totalSizeBytes > 0 ? ' · ${_formatBytes(meta.totalSizeBytes)}' : ''}',
              source: meta.source,
              onDelete: () => _confirmDeletePack(meta),
            ),
          ],
        ],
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
