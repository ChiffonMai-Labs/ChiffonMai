import 'dart:async';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../entity/LivePortrait/LivePortraitModel.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/Community/CommunityAvatarStore.dart';
import '../../service/LivePortrait/LivePortraitStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../Awmc/AwmcCabinetPage.dart';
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
  /// 从「已有收藏品」等入口跳转时指定的搭档 ID，自动切换已安装包或定位远端下载项。
  final int? initialPartnerId;

  const LivePortraitPreviewPage({
    super.key,
    this.initialPartnerId,
  });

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
  String? _displayVoicePath;
  Timer? _subtitleHoldTimer;
  String _searchQuery = '';
  int _libraryTab = 0;
  bool _paused = false;
  bool _voiceEnabled = true;
  bool _homeCompanionEnabled = false;
  LivePortraitHomeStyle _homeStyle = LivePortraitHomeStyle.stageDrawer;
  LivePortraitHomePartnerMode _homePartnerMode =
      LivePortraitHomePartnerMode.manual;
  AwmcPartnerOwnershipState _ownership =
      const AwmcPartnerOwnershipState.empty();
  bool _onlyOwnedFilter = false;
  bool _handledInitialPartner = false;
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
    AwmcCabinetData.ownedItemsRevision.addListener(_onOwnershipChanged);
    AwmcCabinetData.cabinetAppearanceRevision
        .addListener(_onOwnershipChanged);
    CommunityAvatarStore.instance.addListener(_onOwnershipChanged);
    _init();
  }

  @override
  void dispose() {
    AwmcCabinetData.ownedItemsRevision.removeListener(_onOwnershipChanged);
    AwmcCabinetData.cabinetAppearanceRevision
        .removeListener(_onOwnershipChanged);
    CommunityAvatarStore.instance.removeListener(_onOwnershipChanged);
    _subtitleHoldTimer?.cancel();
    _searchController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onOwnershipChanged() {
    unawaited(_reloadOwnership());
  }

  Future<void> _reloadOwnership() async {
    final ownership = await AwmcCabinetData.loadPartnerOwnershipState();
    if (!mounted) return;
    setState(() {
      _ownership = ownership;
      if (!ownership.hasAnyData) _onlyOwnedFilter = false;
    });
  }

  void _handleVoiceChanged(String? path) {
    if (!mounted) return;
    _subtitleHoldTimer?.cancel();
    _subtitleHoldTimer = null;
    if (path != null && path.isNotEmpty) {
      if (_activeVoicePath != path || _displayVoicePath != path) {
        setState(() {
          _activeVoicePath = path;
          _displayVoicePath = path;
        });
      }
    } else {
      if (_activeVoicePath != null) {
        setState(() => _activeVoicePath = null);
      }
      if (_displayVoicePath != null) {
        _subtitleHoldTimer = Timer(const Duration(seconds: 3), () {
          if (mounted && _activeVoicePath == null) {
            setState(() => _displayVoicePath = null);
          }
        });
      }
    }
  }

  void _resetSubtitleState() {
    _subtitleHoldTimer?.cancel();
    _subtitleHoldTimer = null;
    _activeVoicePath = null;
    _displayVoicePath = null;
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
    final homeStyle = await LivePortraitStore.instance.loadHomeStyle();
    final homePartnerMode =
        await LivePortraitStore.instance.loadHomePartnerMode();
    final ownership = await AwmcCabinetData.loadPartnerOwnershipState();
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
      _homeStyle = homeStyle;
      _homePartnerMode = homePartnerMode;
      _ownership = ownership;
      _storageBytes = storageBytes;
      _initializing = false;
    });
    if (!_handledInitialPartner && widget.initialPartnerId != null) {
      final installedMatch = packs
          .where((e) => e.partnerId == widget.initialPartnerId)
          .firstOrNull;
      if (installedMatch != null) {
        _handledInitialPartner = true;
        unawaited(_selectPack(installedMatch.id));
      }
    }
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

  String _homeStyleLabel(BuildContext context, LivePortraitHomeStyle style) {
    final l10n = context.l10n;
    return switch (style) {
      LivePortraitHomeStyle.stageDrawer => l10n.livePortraitHomeStyleStageDrawer,
      LivePortraitHomeStyle.fullscreenHud =>
        l10n.livePortraitHomeStyleFullscreenHud,
      LivePortraitHomeStyle.heroHeader => l10n.livePortraitHomeStyleHeroHeader,
    };
  }

  String _homeStyleDesc(BuildContext context, LivePortraitHomeStyle style) {
    final l10n = context.l10n;
    return switch (style) {
      LivePortraitHomeStyle.stageDrawer =>
        l10n.livePortraitHomeStyleStageDrawerDesc,
      LivePortraitHomeStyle.fullscreenHud =>
        l10n.livePortraitHomeStyleFullscreenHudDesc,
      LivePortraitHomeStyle.heroHeader =>
        l10n.livePortraitHomeStyleHeroHeaderDesc,
    };
  }

  String _homePartnerModeLabel(
    BuildContext context,
    LivePortraitHomePartnerMode mode,
  ) {
    final l10n = context.l10n;
    return switch (mode) {
      LivePortraitHomePartnerMode.manual =>
        l10n.livePortraitHomePartnerModeManual,
      LivePortraitHomePartnerMode.followEquipped =>
        l10n.livePortraitHomePartnerModeFollow,
      LivePortraitHomePartnerMode.rotateOwned =>
        l10n.livePortraitHomePartnerModeRotate,
    };
  }

  String _homePartnerModeDesc(
    BuildContext context,
    LivePortraitHomePartnerMode mode,
  ) {
    final l10n = context.l10n;
    return switch (mode) {
      LivePortraitHomePartnerMode.manual =>
        l10n.livePortraitHomePartnerModeManualDesc,
      LivePortraitHomePartnerMode.followEquipped =>
        l10n.livePortraitHomePartnerModeFollowDesc,
      LivePortraitHomePartnerMode.rotateOwned =>
        l10n.livePortraitHomePartnerModeRotateDesc,
    };
  }

  Future<void> _selectHomePartnerMode(LivePortraitHomePartnerMode mode) async {
    if (mode == _homePartnerMode) return;
    setState(() => _homePartnerMode = mode);
    await LivePortraitStore.instance.saveHomePartnerMode(mode);
  }

  Future<void> _jumpToEquippedPartner(
    LivePortraitRemoteEntry entry,
    LivePortraitPackMeta? installed,
  ) async {
    final motionUpdate = installed != null && installed.version != entry.version;
    if (installed != null && !motionUpdate) {
      await _selectPack(installed.id);
      if (!mounted) return;
      AppToast.show(
        context.l10n.livePortraitEquippedSwitchedToast(entry.displayName),
        tone: AppToastTone.success,
      );
      return;
    }
    await _downloadRemote(entry);
  }

  Future<void> _openCabinetSync() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AwmcCabinetPage(initialItemsTab: true),
      ),
    );
    if (!mounted) return;
    await _reloadOwnership();
  }

  Future<void> _selectHomeStyle(LivePortraitHomeStyle style) async {
    if (style == _homeStyle) return;
    setState(() => _homeStyle = style);
    await LivePortraitStore.instance.saveHomeStyle(style);
    if (!mounted) return;
    AppToast.show(
      context.l10n.livePortraitHomeStyleChangedToast(
        _homeStyleLabel(context, style),
      ),
      tone: AppToastTone.success,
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
      _resetSubtitleState();
      setState(() {
        _selectedId = packId;
        _activeBundle = bundle;
        _activeClipName = bundle.model.defaultClip;
        _activeAction = bundle.model.semanticActionForClip(_activeClipName);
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
      final backfilled =
          await LivePortraitStore.instance.backfillPartnerIdsFromCatalog(entries);
      final refreshedPacks = backfilled
          ? await LivePortraitStore.instance.listInstalledPacks()
          : _installedPacks;
      if (!mounted || gen != _remoteGen) return;
      LivePortraitRemoteEntry? initialRemoteMatch;
      LivePortraitPackMeta? initialInstalledMatch;
      if (!_handledInitialPartner && widget.initialPartnerId != null) {
        _handledInitialPartner = true;
        initialInstalledMatch = refreshedPacks
            .where((e) => e.partnerId == widget.initialPartnerId)
            .firstOrNull;
        if (initialInstalledMatch == null) {
          initialRemoteMatch = entries
              .where((e) => e.partnerId == widget.initialPartnerId)
              .firstOrNull;
        }
      }
      setState(() {
        _remoteEntries = entries;
        if (backfilled) _installedPacks = refreshedPacks;
        if (initialRemoteMatch != null) {
          _libraryTab = 0;
          _searchQuery = initialRemoteMatch.displayName;
          _searchController.text = initialRemoteMatch.displayName;
        }
        _loadingRemote = false;
      });
      if (initialInstalledMatch != null) {
        unawaited(_selectPack(initialInstalledMatch.id));
      }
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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final installedById = {for (final m in _installedPacks) m.id: m};
    final remoteIds = {for (final e in _remoteEntries) e.id};
    final query = _searchQuery.trim().toLowerCase();
    final ownedRemoteCount = _ownership.hasAnyData
        ? _remoteEntries.where((e) => _ownership.isOwned(e.partnerId)).length
        : 0;
    final equippedRemoteEntry = _ownership.equippedPartnerId != null
        ? _remoteEntries
            .where((e) => e.partnerId == _ownership.equippedPartnerId)
            .firstOrNull
        : null;
    final baseRemote = _ownership.hasAnyData
        ? ([
            ..._remoteEntries,
          ]..sort((a, b) {
              int rank(LivePortraitRemoteEntry e) {
                if (_ownership.isEquipped(e.partnerId)) return 0;
                if (_ownership.isOwned(e.partnerId)) return 1;
                return 2;
              }
              return rank(a).compareTo(rank(b));
            }))
        : _remoteEntries;
    final filteredRemote = baseRemote
        .where((e) {
          if (_onlyOwnedFilter &&
              _ownership.hasAnyData &&
              !_ownership.isOwned(e.partnerId)) {
            return false;
          }
          if (query.isEmpty) return true;
          return e.displayName.toLowerCase().contains(query) ||
              e.id.toLowerCase().contains(query);
        })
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
                ownedRemoteCount: ownedRemoteCount,
                equippedEntry: equippedRemoteEntry,
                installedById: installedById,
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

  Widget _buildSubtitleBanner(
    BuildContext context,
    LivePortraitVoicePack? voicePack,
  ) {
    final transcript = voicePack?.transcriptFor(_displayVoicePath);
    final isPlaying = _activeVoicePath != null &&
        _activeVoicePath!.isNotEmpty &&
        _activeVoicePath == _displayVoicePath;
    final scheme = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
      curve: AppDesignTokens.emphasizedCurve,
      alignment: Alignment.topCenter,
      child: AnimatedSwitcher(
        duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
        child: transcript == null || !transcript.isNotEmpty
            ? const SizedBox.shrink()
            : Padding(
                key: ValueKey('stage_sub_$_displayVoicePath'),
                padding: const EdgeInsets.only(top: 10),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    border: Border.all(
                      color: isPlaying
                          ? scheme.primary.withValues(alpha: 0.48)
                          : scheme.outlineVariant.withValues(alpha: 0.65),
                      width: 0.8,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Icon(
                          isPlaying
                              ? Icons.graphic_eq_rounded
                              : Icons.chat_bubble_outline_rounded,
                          size: 16,
                          color: isPlaying
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (transcript.ja.isNotEmpty)
                              Text(
                                transcript.ja,
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  height: 1.35,
                                  color: scheme.onSurface,
                                ),
                              ),
                            if (transcript.zh.isNotEmpty) ...[
                              if (transcript.ja.isNotEmpty)
                                const SizedBox(height: 2),
                              Text(
                                transcript.zh,
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.35,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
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
    final installedMeta =
        _installedPacks.where((e) => e.id == _selectedId).firstOrNull;
    final remoteEntry =
        _remoteEntries.where((e) => e.id == _selectedId).firstOrNull;
    final hasRemoteUpdate = installedMeta != null &&
        remoteEntry != null &&
        (installedMeta.version != remoteEntry.version ||
            (remoteEntry.hasVoice &&
                installedMeta.voiceVersion != remoteEntry.voiceVersion));
    final isUpdatingThis =
        remoteEntry != null && _downloadProgress.containsKey(remoteEntry.id);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 纯净画布：移除遮挡角色头部的悬浮标签与图标，独立隔离重绘边界。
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
                onVoiceChanged: _handleVoiceChanged,
              ),
            ),
          ),
          _buildSubtitleBanner(context, voicePack),
          const SizedBox(height: 10),
          // 控制坞：三枚等宽操作按钮移出画布，大字号与多语言下等比缩放绝不截断。
          _buildControlDock(context),
          const SizedBox(height: 14),
          // 标题与语音库入口同行排布，移除多余来源与技术参数徽章。
          Row(
            children: [
              Expanded(
                child: Text(
                  model.displayName,
                  softWrap: true,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (hasRemoteUpdate) ...[
                const SizedBox(width: 8),
                LinkPill(
                  label: l10n.livePortraitUpdateButton,
                  emphasized: true,
                  onTap: isUpdatingThis
                      ? null
                      : () => _downloadRemote(remoteEntry),
                ),
              ],
              if (voicePack != null && voicePack.allCues.isNotEmpty) ...[
                const SizedBox(width: 8),
                LinkPill(
                  label: voiceCount > 0
                      ? '${l10n.livePortraitVoiceLibraryButton} · $voiceCount'
                      : l10n.livePortraitVoiceLibraryButton,
                  onTap: () => _openVoiceLibrary(context, voicePack),
                ),
              ],
            ],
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
                      // 切换动作时不触发语音，避免情绪与台词错配。
                      onTap: () => _controller.playSemanticAction(
                        semanticActions[i],
                        playVoice: false,
                      ),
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
                        playVoice: false,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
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
                AnimatedSize(
                  duration: AppDesignTokens.motion(
                    context,
                    AppDesignTokens.fastMotion,
                  ),
                  curve: AppDesignTokens.emphasizedCurve,
                  alignment: Alignment.topCenter,
                  child: !_homeCompanionEnabled
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Divider(
                                height: 0.75,
                                thickness: 0.75,
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.livePortraitHomeStyleTitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final style
                                      in LivePortraitHomeStyle.values)
                                    FilterPill(
                                      label: _homeStyleLabel(context, style),
                                      selected: _homeStyle == style,
                                      onTap: () => _selectHomeStyle(style),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _homeStyleDesc(context, _homeStyle),
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Divider(
                                height: 0.75,
                                thickness: 0.75,
                                color: scheme.outlineVariant
                                    .withValues(alpha: 0.5),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                l10n.livePortraitHomePartnerModeTitle,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final mode
                                      in LivePortraitHomePartnerMode.values)
                                    FilterPill(
                                      label: _homePartnerModeLabel(context, mode),
                                      selected: _homePartnerMode == mode,
                                      onTap: () => _selectHomePartnerMode(mode),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _homePartnerModeDesc(context, _homePartnerMode),
                                softWrap: true,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.35,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (_homePartnerMode ==
                                      LivePortraitHomePartnerMode
                                          .followEquipped &&
                                  _ownership.equippedPartnerId != null)
                                Builder(
                                  builder: (context) {
                                    final equippedEntry = _remoteEntries
                                        .where(
                                          (e) =>
                                              e.partnerId ==
                                              _ownership.equippedPartnerId,
                                        )
                                        .firstOrNull;
                                    final hasInstalled = _installedPacks.any(
                                      (m) =>
                                          m.partnerId ==
                                          _ownership.equippedPartnerId,
                                    );
                                    if (equippedEntry == null || hasInstalled) {
                                      return const SizedBox.shrink();
                                    }
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 8),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            l10n.livePortraitEquippedNotDownloadedHint(
                                              equippedEntry.displayName,
                                            ),
                                            softWrap: true,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              height: 1.35,
                                              color: AppColors.warningOrange(
                                                Theme.of(context).brightness,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          FilledButton.tonalIcon(
                                            onPressed: _downloadProgress
                                                    .containsKey(
                                                        equippedEntry.id)
                                                ? null
                                                : () => _downloadRemote(
                                                      equippedEntry,
                                                    ),
                                            style: FilledButton.styleFrom(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              splashFactory:
                                                  NoSplash.splashFactory,
                                            ),
                                            icon: const Icon(
                                              Icons.download_rounded,
                                              size: 16,
                                            ),
                                            label: Text(
                                              l10n.livePortraitDownloadEquippedButton,
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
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
    required int ownedRemoteCount,
    required LivePortraitRemoteEntry? equippedEntry,
    required Map<String, LivePortraitPackMeta> installedById,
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
          if (_ownership.hasAnyData)
            Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilterPill(
                  label: l10n.livePortraitFilterAll,
                  selected: !_onlyOwnedFilter,
                  onTap: () => setState(() => _onlyOwnedFilter = false),
                ),
                FilterPill(
                  label: l10n.livePortraitFilterOwned('$ownedRemoteCount'),
                  selected: _onlyOwnedFilter,
                  onTap: () => setState(() => _onlyOwnedFilter = true),
                ),
                if (equippedEntry != null)
                  OutlinedButton.icon(
                    onPressed: _downloadProgress.containsKey(equippedEntry.id)
                        ? null
                        : () => _jumpToEquippedPartner(
                              equippedEntry,
                              installedById[equippedEntry.id],
                            ),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      splashFactory: NoSplash.splashFactory,
                      side: BorderSide(
                        color: AppColors.warningOrange(
                          Theme.of(context).brightness,
                        ).withValues(alpha: 0.7),
                      ),
                      foregroundColor: AppColors.warningOrange(
                        Theme.of(context).brightness,
                      ),
                    ),
                    icon: const Icon(Icons.stars_rounded, size: 15),
                    label: Text(l10n.livePortraitUseEquippedAction),
                  ),
              ],
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.55),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.link_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.livePortraitSyncOwnedHint,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _openCabinetSync,
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      splashFactory: NoSplash.splashFactory,
                    ),
                    child: Text(l10n.livePortraitGoSyncOwned),
                  ),
                ],
              ),
            ),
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

  /// 紧凑单行搭档卡片：左侧缩略图 + 中间不截断名称/体积/徽章 + 右侧操作按钮，仅下载时紧贴显示进度条。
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
    final isEquipped = _ownership.isEquipped(entry.partnerId);
    final isOwned = _ownership.isOwned(entry.partnerId);
    final brightness = Theme.of(context).brightness;
    final equippedAccent = AppColors.warningOrange(brightness);
    final ownedAccent = AppColors.successGreen(brightness);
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
        : isEquipped
            ? Color.alphaBlend(
                equippedAccent.withValues(alpha: 0.08),
                AppSurfaces.card(context),
              )
            : AppSurfaces.card(context);

    final compactActionStyle = FilledButton.styleFrom(
      visualDensity: VisualDensity.compact,
      minimumSize: const Size(0, 34),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      splashFactory: NoSplash.splashFactory,
    );

    final body = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildPartnerThumb(
                context,
                entry,
                installed,
                selected: isSelected,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.displayName,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        height: 1.28,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      sizeLine,
                      softWrap: true,
                      style: AppTheme.number(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (isSelected ||
                        isEquipped ||
                        isOwned ||
                        voiceOnlyUpdate) ...[
                      const SizedBox(height: 5),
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
                          if (isEquipped)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: equippedAccent,
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusPill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.stars_rounded,
                                    size: 12,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    l10n.livePortraitEquippedBadge,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      height: 1.15,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else if (isOwned)
                            AppBadge(
                              text: l10n.livePortraitOwnedBadge,
                              background: ownedAccent.withValues(alpha: 0.16),
                              foreground: ownedAccent,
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
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (installed != null) ...[
                    IconButton(
                      tooltip: l10n.issueAuthorDelete,
                      onPressed: isDownloading
                          ? null
                          : () => _confirmDeletePack(installed),
                      style: IconButton.styleFrom(
                        backgroundColor: AppSurfaces.inset(context),
                        minimumSize: const Size(34, 34),
                        fixedSize: const Size(34, 34),
                        padding: EdgeInsets.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        splashFactory: NoSplash.splashFactory,
                        highlightColor: Colors.transparent,
                      ),
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 18,
                        color: scheme.error,
                      ),
                    ),
                    if (!isSelected || hasUpdate) const SizedBox(width: 6),
                  ],
                  if (installed != null && !hasUpdate) ...[
                    if (!isSelected)
                      FilledButton.tonal(
                        onPressed: isDownloading
                            ? null
                            : () => _selectPack(installed.id),
                        style: compactActionStyle,
                        child: Text(l10n.livePortraitUseButton),
                      ),
                  ] else
                    FilledButton.tonalIcon(
                      onPressed:
                          isDownloading ? null : () => _downloadRemote(entry),
                      style: compactActionStyle,
                      icon: Icon(
                        hasUpdate
                            ? Icons.system_update_alt_rounded
                            : Icons.download_rounded,
                        size: 16,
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
          // 仅下载中在主行下方紧贴展示进度条
          if (isDownloading) ...[
            const SizedBox(height: 10),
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
        ],
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
      side: isSelected
          ? BorderSide(color: scheme.primary, width: 1.5)
          : isEquipped
              ? BorderSide(
                  color: equippedAccent.withValues(alpha: 0.72),
                  width: 1.3,
                )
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
            splashFactory: NoSplash.splashFactory,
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
      width: 52,
      height: 52,
      color: AppSurfaces.inset(context),
      alignment: Alignment.center,
      child: Icon(
        Icons.person_outline_rounded,
        size: 24,
        color: scheme.onSurfaceVariant,
      ),
    );

    Widget image = placeholder;
    if (installed?.previewPath != null &&
        installed!.previewPath!.isNotEmpty) {
      image = Image.file(
        File(installed.previewPath!),
        width: 52,
        height: 52,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => placeholder,
      );
    } else if (entry.previewUrl != null && entry.previewUrl!.isNotEmpty) {
      image = CachedNetworkImage(
        imageUrl: entry.previewUrl!,
        width: 52,
        height: 52,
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
            width: 52,
            height: 52,
            child: image,
          ),
        ),
        if (selected)
          Positioned(
            right: -4,
            bottom: -4,
            child: Container(
              width: 19,
              height: 19,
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
                size: 11,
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
                      if (selected) ...[
                        const SizedBox(height: 6),
                        AppBadge(
                          text: l10n.livePortraitInUseBadge,
                          background: scheme.primary,
                          foreground: scheme.onPrimary,
                          numeric: false,
                          fontSize: 11,
                        ),
                      ],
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
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(height: 8),
                      _VoiceTranscriptTile(
                        index: i + 1,
                        transcript: widget.voicePack.transcriptFor(items[i].$2),
                        fallbackLabel: l.livePortraitVoiceCueItem(i + 1),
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

class _VoiceTranscriptTile extends StatelessWidget {
  final int index;
  final LivePortraitVoiceTranscript? transcript;
  final String fallbackLabel;
  final bool selected;
  final VoidCallback onTap;

  const _VoiceTranscriptTile({
    required this.index,
    required this.transcript,
    required this.fallbackLabel,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasText = transcript != null && transcript!.isNotEmpty;
    return Material(
      color: selected ? scheme.primaryContainer : AppSurfaces.inset(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        side: selected
            ? BorderSide(color: scheme.primary.withValues(alpha: 0.65), width: 1)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        hoverColor: Colors.transparent,
        focusColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            crossAxisAlignment:
                hasText ? CrossAxisAlignment.start : CrossAxisAlignment.center,
            children: [
              Padding(
                padding: EdgeInsets.only(top: hasText ? 2 : 0),
                child: Icon(
                  selected
                      ? Icons.graphic_eq_rounded
                      : Icons.play_arrow_rounded,
                  size: 18,
                  color: selected
                      ? scheme.onPrimaryContainer
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: EdgeInsets.only(top: hasText ? 2 : 0),
                child: Text(
                  '#$index',
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: hasText
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (transcript!.ja.isNotEmpty)
                            Text(
                              transcript!.ja,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                                color: selected
                                    ? scheme.onPrimaryContainer
                                    : scheme.onSurface,
                              ),
                            ),
                          if (transcript!.zh.isNotEmpty) ...[
                            if (transcript!.ja.isNotEmpty)
                              const SizedBox(height: 3),
                            Text(
                              transcript!.zh,
                              softWrap: true,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.35,
                                color: selected
                                    ? scheme.onPrimaryContainer
                                        .withValues(alpha: 0.85)
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      )
                    : Text(
                        fallbackLabel,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? scheme.onPrimaryContainer
                              : scheme.onSurface,
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
