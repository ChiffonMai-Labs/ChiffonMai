import 'dart:async';

import 'package:flutter/material.dart';

import '../entity/Home/FeatureModels.dart';
import '../entity/LivePortrait/LivePortraitModel.dart';
import '../l10n/FeatureLocalizations.dart';
import '../l10n/LocalizationsExtension.dart';
import '../page/System/LivePortraitPreviewPage.dart';
import '../service/AWMC/AwmcCabinetData.dart';
import '../service/Community/CommunityAvatarStore.dart';
import '../service/LivePortrait/LivePortraitStore.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppUi.dart';
import 'CommunityAvatar.dart';
import 'ExpressiveLoadingIndicator.dart';
import 'LivePortraitDemoFactory.dart';
import 'LivePortraitPlayer.dart';
import 'MarqueeText.dart';
import 'RefreshDataDialog.dart'
    show CurrentDataSourceNotifier, RefreshDataSource;

/// 看板搭档首页统一容器：支持三种可自由切换的首页布局（沉浸舞台 / 全屏大厅 / 英雄头图）。
///
/// 舞台背景仅使用轻透明主题渐变，避免盖住用户自定义壁纸（§22.7）；
/// 所有既有首页功能（Rating、数据源切换、同步/更新、搜索、收藏、公告、主题）均完整保留。
class HomeLivePortraitShell extends StatefulWidget {
  final LivePortraitHomeStyle style;
  final String nickname;
  final int best50TotalRA;
  final int best35TotalRA;
  final int best15TotalRA;
  final VoidCallback onSwitchDataSource;
  final Widget announcementButton;
  final Widget themeButton;
  final Widget statusBar;
  final Widget searchRow;
  final bool isSearching;
  final Widget? searchResults;
  final Widget? refreshProgress;
  final Widget? syncSummary;
  final Widget favoritesSection;
  final List<ButtonItem> favoriteQuickItems;
  final ValueChanged<ButtonItem> onQuickItemTap;
  final VoidCallback onOpenFavorites;
  final VoidCallback onOpenSearch;
  final Widget? initStatus;
  final double bottomInset;
  final Widget keyboardSpacer;

  const HomeLivePortraitShell({
    super.key,
    required this.style,
    required this.nickname,
    required this.best50TotalRA,
    required this.best35TotalRA,
    required this.best15TotalRA,
    required this.onSwitchDataSource,
    required this.announcementButton,
    required this.themeButton,
    required this.statusBar,
    required this.searchRow,
    required this.isSearching,
    required this.searchResults,
    required this.refreshProgress,
    required this.syncSummary,
    required this.favoritesSection,
    required this.favoriteQuickItems,
    required this.onQuickItemTap,
    required this.onOpenFavorites,
    required this.onOpenSearch,
    required this.initStatus,
    required this.bottomInset,
    required this.keyboardSpacer,
  });

  @override
  State<HomeLivePortraitShell> createState() => _HomeLivePortraitShellState();
}

class _HomeLivePortraitShellState extends State<HomeLivePortraitShell> {
  final LivePortraitController _controller = LivePortraitController();
  final DraggableScrollableController _sheetController =
      DraggableScrollableController();

  LivePortraitBundle? _bundle;
  String? _loadedSelectedId;
  int _loadedRevision = -1;
  bool _loading = true;
  int _loadGen = 0;

  LivePortraitSemanticAction? _activeAction = LivePortraitSemanticAction.idle;
  String? _activeVoicePath;
  String? _displayVoicePath;
  Timer? _subtitleHoldTimer;
  bool _hideUi = false;
  bool _hudSearchOpen = false;

  @override
  void initState() {
    super.initState();
    LivePortraitStore.instance.companionNotifier
        .addListener(_onCompanionStateChanged);
    AwmcCabinetData.ownedItemsRevision.addListener(_onPartnerSourceChanged);
    AwmcCabinetData.cabinetAppearanceRevision
        .addListener(_onPartnerSourceChanged);
    unawaited(
      _ensureBundleLoaded(LivePortraitStore.instance.companionNotifier.value),
    );
  }

  @override
  void didUpdateWidget(covariant HomeLivePortraitShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style && _hideUi) {
      _hideUi = false;
    }
    if (!oldWidget.isSearching && widget.isSearching) {
      if (widget.style == LivePortraitHomeStyle.stageDrawer &&
          _sheetController.isAttached) {
        unawaited(
          _sheetController.animateTo(
            0.92,
            duration:
                AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
            curve: AppDesignTokens.emphasizedCurve,
          ),
        );
      }
      if (widget.style == LivePortraitHomeStyle.fullscreenHud) {
        _hudSearchOpen = true;
      }
    }
  }

  @override
  void dispose() {
    LivePortraitStore.instance.companionNotifier
        .removeListener(_onCompanionStateChanged);
    AwmcCabinetData.ownedItemsRevision.removeListener(_onPartnerSourceChanged);
    AwmcCabinetData.cabinetAppearanceRevision
        .removeListener(_onPartnerSourceChanged);
    _subtitleHoldTimer?.cancel();
    _sheetController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onPartnerSourceChanged() {
    if (!mounted) return;
    final state = LivePortraitStore.instance.companionNotifier.value;
    if (state.homePartnerMode != LivePortraitHomePartnerMode.manual) {
      unawaited(_ensureBundleLoaded(state));
    }
  }

  void _onCompanionStateChanged() {
    if (!mounted) return;
    final state = LivePortraitStore.instance.companionNotifier.value;
    if (state.selectedId != _loadedSelectedId ||
        state.revision != _loadedRevision) {
      unawaited(_ensureBundleLoaded(state));
    } else {
      setState(() {});
    }
  }

  Future<void> _ensureBundleLoaded(LivePortraitCompanionState state) async {
    final gen = ++_loadGen;
    _loadedSelectedId = state.selectedId;
    _loadedRevision = state.revision;
    if (_bundle == null && mounted) {
      setState(() => _loading = true);
    }
    LivePortraitBundle? resolved;
    try {
      final meta = await LivePortraitStore.instance.resolveHomePack(state);
      if (meta != null) {
        resolved = await LivePortraitStore.instance.loadBundle(meta);
      }
    } catch (error) {
      debugPrint('[LivePortrait] 看板首页加载搭档失败，回退内置示例: $error');
    }
    resolved ??= await LivePortraitDemoFactory.build();
    if (!mounted || gen != _loadGen) return;
    _subtitleHoldTimer?.cancel();
    _subtitleHoldTimer = null;
    setState(() {
      _bundle = resolved;
      _activeAction = LivePortraitSemanticAction.idle;
      _activeVoicePath = null;
      _displayVoicePath = null;
      _loading = false;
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
        _subtitleHoldTimer = Timer(const Duration(milliseconds: 3200), () {
          if (mounted && _activeVoicePath == null) {
            setState(() => _displayVoicePath = null);
          }
        });
      }
    }
  }

  void _openPreviewPage() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LivePortraitPreviewPage(),
      ),
    );
  }

  Future<void> _toggleVoice() async {
    final cur = LivePortraitStore.instance.companionNotifier.value.voiceEnabled;
    await LivePortraitStore.instance.saveVoiceEnabled(!cur);
  }

  void _toggleHideUi() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _hideUi = !_hideUi;
      if (_hideUi) _hudSearchOpen = false;
    });
  }

  void _openFavoritesSheet() {
    FocusManager.instance.primaryFocus?.unfocus();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.62,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (_, scrollCtrl) => SingleChildScrollView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: widget.favoritesSection,
        ),
      ),
    );
  }

  String _statusText(BuildContext context) {
    final l10n = context.l10n;
    if (_activeVoicePath != null && _activeVoicePath!.isNotEmpty) {
      return l10n.livePortraitHomeSpeaking;
    }
    return switch (_activeAction) {
      LivePortraitSemanticAction.welcome => l10n.livePortraitActionWelcome,
      LivePortraitSemanticAction.fun => l10n.livePortraitActionFun,
      LivePortraitSemanticAction.sad => l10n.livePortraitActionSad,
      _ => l10n.livePortraitHomeIdlePrompt,
    };
  }

  String _displayTotal() =>
      widget.best50TotalRA == 0 ? '-' : '${widget.best50TotalRA}';
  String _displayB35() =>
      widget.best35TotalRA == 0 ? '-' : '${widget.best35TotalRA}';
  String _displayB15() =>
      widget.best15TotalRA == 0 ? '-' : '${widget.best15TotalRA}';

  Widget _buildPortraitCanvas({
    required BoxFit fit,
    required Alignment alignment,
  }) {
    final state = LivePortraitStore.instance.companionNotifier.value;
    final bundle = _bundle;
    if (_loading || bundle == null) {
      return const Center(child: ExpressiveLoadingIndicator(size: 30));
    }
    return RepaintBoundary(
      child: LivePortraitPlayer(
        bundle: bundle,
        controller: _controller,
        interactive: true,
        soundEnabled: state.voiceEnabled,
        autoPlayWelcome: false,
        fit: fit,
        alignment: alignment,
        onActionChanged: (action) {
          if (mounted && _activeAction != action) {
            setState(() => _activeAction = action);
          }
        },
        onVoiceChanged: _handleVoiceChanged,
      ),
    );
  }

  /// 一体式磨砂玩家胶囊：点击整体切换数据源，去除内嵌灰底胶囊使排版更干净协调。
  Widget _buildProfilePill(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final tier = AppColors.ratingTier(widget.best50TotalRA);
    final nick = widget.nickname.trim().isEmpty
        ? context.featureText('玩家')
        : widget.nickname;

    return ValueListenableBuilder<RefreshDataSource>(
      valueListenable: CurrentDataSourceNotifier.instance,
      builder: (context, source, _) {
        final sourceName = context.featureText(source.shortDisplayName);
        return Semantics(
          button: true,
          label: '$nick, ${context.l10n.homeSwitchSource(sourceName)}',
          excludeSemantics: true,
          child: PressScale(
            scale: 0.96,
            child: Material(
              color: AppSurfaces.card(context)
                  .withValues(alpha: dark ? 0.84 : 0.90),
              shape: StadiumBorder(
                side: BorderSide(
                  color: scheme.outlineVariant.withValues(alpha: 0.52),
                  width: 0.75,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: widget.onSwitchDataSource,
                splashFactory: NoSplash.splashFactory,
                highlightColor: Colors.transparent,
                hoverColor: Colors.transparent,
                focusColor: Colors.transparent,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(5, 5, 12, 5),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: widget.best50TotalRA > 0
                              ? SweepGradient(
                                  colors: [...tier.colors, tier.colors.first],
                                )
                              : null,
                          color: widget.best50TotalRA > 0
                              ? null
                              : scheme.outlineVariant,
                        ),
                        child: ClipOval(
                          child: ValueListenableBuilder<AvatarSyncState>(
                            valueListenable: CommunityAvatarStore.instance,
                            builder: (context, appearance, _) =>
                                CommunityAvatar(
                              avatarId: appearance.avatarId,
                              size: 30,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              nick,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                height: 1.2,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: scheme.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    sourceName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      height: 1.15,
                                      color: scheme.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.swap_horiz_rounded,
                                  size: 12.5,
                                  color: scheme.primary.withValues(alpha: 0.85),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _wrapHeaderAction(Widget child, {double size = 34}) => SizedBox(
        width: size,
        height: size,
        child: FittedBox(
          fit: BoxFit.contain,
          child: child,
        ),
      );

  Widget _buildFloatingButton(
    BuildContext context, {
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool active = false,
    double size = 34,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: PressScale(
        scale: 0.92,
        child: Material(
          color: active
              ? scheme.primaryContainer.withValues(alpha: dark ? 0.82 : 0.92)
              : AppSurfaces.card(context)
                  .withValues(alpha: dark ? 0.78 : 0.86),
          shape: CircleBorder(
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.5),
              width: 0.75,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                size: size * 0.5,
                color: active ? scheme.primary : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpeechBubble(
    BuildContext context, {
    double maxWidth = 240,
    int maxLinesPerLang = 3,
    bool hideWhenIdle = false,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final speaking = _activeVoicePath != null && _activeVoicePath!.isNotEmpty;
    final transcript = _bundle?.voicePack?.transcriptFor(_displayVoicePath);
    final hasTranscript = transcript != null && transcript.isNotEmpty;
    if (hideWhenIdle && !hasTranscript && !speaking) {
      return const SizedBox.shrink();
    }
    final text = _statusText(context);
    final isHighlighting = speaking || hasTranscript;

    return AnimatedSize(
      duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
      curve: AppDesignTokens.emphasizedCurve,
      alignment: Alignment.bottomLeft,
      child: PressScale(
        scale: 0.96,
        child: GestureDetector(
          onTap: _bundle == null ? null : _controller.triggerRandomInteraction,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: AnimatedSwitcher(
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
              child: hasTranscript
                  ? Container(
                      key: ValueKey('sub_$_displayVoicePath'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.card(context)
                            .withValues(alpha: dark ? 0.88 : 0.94),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: speaking
                              ? scheme.primary.withValues(alpha: 0.5)
                              : scheme.outlineVariant.withValues(alpha: 0.6),
                          width: 0.85,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Icon(
                              speaking
                                  ? Icons.graphic_eq_rounded
                                  : Icons.chat_bubble_outline_rounded,
                              size: 13,
                              color: speaking
                                  ? scheme.primary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (transcript.ja.isNotEmpty)
                                  Text(
                                    transcript.ja,
                                    maxLines: maxLinesPerLang,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      height: 1.3,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                if (transcript.zh.isNotEmpty) ...[
                                  if (transcript.ja.isNotEmpty)
                                    const SizedBox(height: 2),
                                  Text(
                                    transcript.zh,
                                    maxLines: maxLinesPerLang,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      height: 1.3,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  : Container(
                      key: ValueKey('idle_${speaking ? "s" : "i"}_$text'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.card(context)
                            .withValues(alpha: dark ? 0.86 : 0.92),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isHighlighting
                              ? scheme.primary.withValues(alpha: 0.45)
                              : scheme.outlineVariant.withValues(alpha: 0.55),
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            speaking
                                ? Icons.graphic_eq_rounded
                                : Icons.auto_awesome_rounded,
                            size: 13,
                            color: scheme.primary,
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: MarqueeText(
                              text: text,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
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

  Widget _buildCompactRatingCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tier = AppColors.ratingTier(widget.best50TotalRA);
    return AppCard(
      radius: AppDesignTokens.radiusCard,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(99),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: tier.colors,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DX RATING',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              Text(
                _displayTotal(),
                style: AppTheme.number(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.05,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
          const Spacer(),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'B35 ${_displayB35()}',
                style: AppTheme.number(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'B15 ${_displayB15()}',
                style: AppTheme.number(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStageGradient(BuildContext context, {Alignment end = Alignment.bottomCenter}) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: end,
          colors: [
            scheme.primaryContainer.withValues(alpha: dark ? 0.16 : 0.30),
            scheme.surface.withValues(alpha: dark ? 0.04 : 0.08),
            Colors.transparent,
          ],
          stops: const [0.0, 0.62, 1.0],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
      switchInCurve: AppDesignTokens.emphasizedCurve,
      child: KeyedSubtree(
        key: ValueKey(widget.style),
        child: switch (widget.style) {
          LivePortraitHomeStyle.stageDrawer => _buildStageDrawerLayout(context),
          LivePortraitHomeStyle.fullscreenHud =>
            _buildFullscreenHudLayout(context),
          LivePortraitHomeStyle.heroHeader => _buildHeroHeaderLayout(context),
        },
      ),
    );
  }

  /// 方案 A：沉浸舞台 + 上拉功能抽屉
  Widget _buildStageDrawerLayout(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final state = LivePortraitStore.instance.companionNotifier.value;
    final motion = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);

    return LayoutBuilder(
      builder: (context, constraints) {
        final stageHeight = _hideUi
            ? constraints.maxHeight
            : (constraints.maxHeight * 0.56).clamp(300.0, 520.0);
        return Stack(
          children: [
            // 上半大舞台：透明渐变不遮挡用户壁纸
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: stageHeight,
              child: Stack(
                children: [
                  Positioned.fill(child: _buildStageGradient(context)),
                  Positioned(
                    left: 8,
                    right: 8,
                    top: 52,
                    bottom: _hideUi ? widget.bottomInset + 16 : 12,
                    child: _buildPortraitCanvas(
                      fit: BoxFit.contain,
                      alignment: Alignment.bottomCenter,
                    ),
                  ),
                  Positioned(
                    left: 14,
                    right: 14,
                    bottom: _hideUi ? widget.bottomInset + 28 : 42,
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: _buildSpeechBubble(
                        context,
                        maxWidth: 270,
                        maxLinesPerLang: 3,
                        hideWhenIdle: _hideUi,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // 顶部悬浮栏：隐藏界面时仅保留右上角恢复按钮
            Positioned(
              left: 14,
              right: 14,
              top: 10,
              child: Row(
                children: [
                  if (!_hideUi) ...[
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: _buildProfilePill(context),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ] else
                    const Spacer(),
                  if (!_hideUi) ...[
                    _buildFloatingButton(
                      context,
                      icon: state.voiceEnabled
                          ? Icons.volume_up_rounded
                          : Icons.volume_off_rounded,
                      tooltip: state.voiceEnabled
                          ? l10n.livePortraitMute
                          : l10n.livePortraitUnmute,
                      active: state.voiceEnabled,
                      onTap: _toggleVoice,
                    ),
                    const SizedBox(width: 6),
                    _buildFloatingButton(
                      context,
                      icon: Icons.checkroom_outlined,
                      tooltip: l10n.livePortraitTitle,
                      onTap: _openPreviewPage,
                    ),
                    const SizedBox(width: 6),
                    _wrapHeaderAction(widget.announcementButton),
                    const SizedBox(width: 6),
                    _wrapHeaderAction(widget.themeButton),
                    const SizedBox(width: 6),
                  ],
                  _buildFloatingButton(
                    context,
                    icon: _hideUi
                        ? Icons.visibility_rounded
                        : Icons.visibility_outlined,
                    tooltip: _hideUi
                        ? l10n.livePortraitHomeShowUi
                        : l10n.livePortraitHomeHideUi,
                    active: _hideUi,
                    onTap: _toggleHideUi,
                  ),
                ],
              ),
            ),
            // 下半圆角上拉抽屉
            Positioned.fill(
              child: IgnorePointer(
                ignoring: _hideUi,
                child: AnimatedOpacity(
                  opacity: _hideUi ? 0 : 1,
                  duration: motion,
                  child: DraggableScrollableSheet(
                    controller: _sheetController,
                    initialChildSize: 0.48,
                    minChildSize: 0.42,
                    maxChildSize: 0.92,
                    snap: true,
                    snapSizes: const [0.48, 0.92],
                    builder: (context, scrollController) => Container(
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.96),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                        border: Border(
                          top: BorderSide(
                            color:
                                scheme.outlineVariant.withValues(alpha: 0.45),
                            width: 0.75,
                          ),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 18,
                            offset: const Offset(0, -4),
                          ),
                        ],
                      ),
                      child: ListView(
                        controller: scrollController,
                        padding: EdgeInsets.fromLTRB(
                          AppDesignTokens.gutter,
                          10,
                          AppDesignTokens.gutter,
                          24 + widget.bottomInset,
                        ),
                        children: [
                          Center(
                            child: Container(
                              width: 38,
                              height: 4,
                              decoration: BoxDecoration(
                                color: scheme.outlineVariant,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (!widget.isSearching) ...[
                            _buildCompactRatingCard(context),
                            if (widget.refreshProgress != null) ...[
                              const SizedBox(height: AppDesignTokens.cardGap),
                              widget.refreshProgress!,
                            ],
                            if (widget.syncSummary != null) widget.syncSummary!,
                            const SizedBox(height: AppDesignTokens.cardGap),
                            widget.statusBar,
                            const SizedBox(height: AppDesignTokens.cardGap),
                          ],
                          widget.searchRow,
                          if (widget.isSearching &&
                              widget.searchResults != null) ...[
                            const SizedBox(height: 14),
                            widget.searchResults!,
                          ] else ...[
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.keyboard_arrow_up_rounded,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  l10n.livePortraitHomeExpandFavoritesHint,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            widget.favoritesSection,
                            if (widget.initStatus != null) ...[
                              const SizedBox(height: 14),
                              widget.initStatus!,
                            ],
                          ],
                          widget.keyboardSpacer,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  /// 方案 B：全屏大厅 + 半透明 HUD
  Widget _buildFullscreenHudLayout(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final state = LivePortraitStore.instance.companionNotifier.value;
    final motion = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    final quickItems = widget.favoriteQuickItems.take(4).toList();
    final showSearchOverlay = _hudSearchOpen || widget.isSearching;

    return Stack(
      children: [
        // 轻透明氛围渐变
        Positioned.fill(child: _buildStageGradient(context)),
        // 近全屏立绘舞台
        Positioned(
          left: -12,
          right: -12,
          top: 40,
          bottom: _hideUi ? widget.bottomInset + 16 : widget.bottomInset + 236,
          child: _buildPortraitCanvas(
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
          ),
        ),
        // 底部轻雾托底（保证文字对比度同时不完全遮死壁纸）
        if (!_hideUi)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: widget.bottomInset + 220,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      scheme.surface.withValues(alpha: 0.0),
                      scheme.surface.withValues(alpha: dark ? 0.72 : 0.78),
                      scheme.surface.withValues(alpha: dark ? 0.90 : 0.92),
                    ],
                    stops: const [0.0, 0.42, 1.0],
                  ),
                ),
              ),
            ),
          ),
        // 左上角玩家胶囊
        if (!_hideUi)
          Positioned(
            left: 16,
            top: 12,
            right: 68,
            child: Align(
              alignment: Alignment.topLeft,
              child: _buildProfilePill(context),
            ),
          ),
        // 右上角竖排悬浮轻工具
        Positioned(
          right: 16,
          top: 12,
          child: Column(
            children: [
              _buildFloatingButton(
                context,
                icon: _hideUi
                    ? Icons.visibility_rounded
                    : Icons.visibility_outlined,
                tooltip: _hideUi
                    ? l10n.livePortraitHomeShowUi
                    : l10n.livePortraitHomeHideUi,
                active: _hideUi,
                size: 36,
                onTap: _toggleHideUi,
              ),
              if (!_hideUi) ...[
                const SizedBox(height: 8),
                _buildFloatingButton(
                  context,
                  icon: state.voiceEnabled
                      ? Icons.volume_up_rounded
                      : Icons.volume_off_rounded,
                  tooltip: state.voiceEnabled
                      ? l10n.livePortraitMute
                      : l10n.livePortraitUnmute,
                  active: state.voiceEnabled,
                  size: 36,
                  onTap: _toggleVoice,
                ),
                const SizedBox(height: 8),
                _buildFloatingButton(
                  context,
                  icon: Icons.checkroom_outlined,
                  tooltip: l10n.livePortraitTitle,
                  size: 36,
                  onTap: _openPreviewPage,
                ),
                const SizedBox(height: 8),
                _buildFloatingButton(
                  context,
                  icon: Icons.search_rounded,
                  tooltip: context.featureText('搜索'),
                  active: showSearchOverlay,
                  size: 36,
                  onTap: () {
                    setState(() => _hudSearchOpen = !_hudSearchOpen);
                    if (_hudSearchOpen) widget.onOpenSearch();
                  },
                ),
                const SizedBox(height: 8),
                _wrapHeaderAction(widget.announcementButton, size: 36),
                const SizedBox(height: 8),
                _wrapHeaderAction(widget.themeButton, size: 36),
              ],
            ],
          ),
        ),
        // 互动气泡（置于底部 HUD 上方，避免被 Rating 卡遮挡；纯净模式下仅在有台词时柔和展示）
        if (!showSearchOverlay)
          Positioned(
            left: 16,
            right: _hideUi ? 16 : 64,
            bottom:
                _hideUi ? widget.bottomInset + 28 : widget.bottomInset + 258,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: _buildSpeechBubble(
                context,
                maxWidth: 270,
                maxLinesPerLang: 3,
                hideWhenIdle: _hideUi,
              ),
            ),
          ),
        // 底部半透明 HUD
        Positioned(
          left: 16,
          right: 16,
          bottom: widget.bottomInset + 10,
          child: IgnorePointer(
            ignoring: _hideUi || showSearchOverlay,
            child: AnimatedOpacity(
              opacity: (_hideUi || showSearchOverlay) ? 0 : 1,
              duration: motion,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (widget.refreshProgress != null) ...[
                    widget.refreshProgress!,
                    const SizedBox(height: 8),
                  ],
                  _buildCompactRatingCard(context),
                  const SizedBox(height: 8),
                  widget.statusBar,
                  const SizedBox(height: 8),
                  // 4 枚快捷收藏 + 「全部常用」入口
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppSurfaces.card(context)
                          .withValues(alpha: dark ? 0.86 : 0.90),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.45),
                        width: 0.75,
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final item in quickItems)
                          Expanded(
                            child: _HudQuickIcon(
                              item: item,
                              onTap: () => widget.onQuickItemTap(item),
                            ),
                          ),
                        Expanded(
                          child: _HudMoreIcon(
                            label: context.featureText('常用'),
                            onTap: _openFavoritesSheet,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // 搜索浮层面板
        if (showSearchOverlay)
          Positioned(
            left: 14,
            right: 14,
            top: 64,
            bottom: widget.bottomInset + 16,
            child: Material(
              color: AppSurfaces.card(context).withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(24),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(child: widget.searchRow),
                        const SizedBox(width: 6),
                        IconButton(
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            setState(() => _hudSearchOpen = false);
                          },
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: SingleChildScrollView(
                        child: widget.searchResults ?? widget.favoritesSection,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 方案 C：顶部英雄立绘头图 + 叠层 Rating 卡（兼容原有竖滑流）
  Widget _buildHeroHeaderLayout(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final state = LivePortraitStore.instance.companionNotifier.value;
    final tier = AppColors.ratingTier(widget.best50TotalRA);
    final padX = AppDesignTokens.gutter + 4;

    return ListView(
      padding: EdgeInsets.fromLTRB(0, 0, 0, 24 + widget.bottomInset),
      children: [
        AnimatedSize(
          duration:
              AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
          curve: AppDesignTokens.emphasizedCurve,
          alignment: Alignment.topCenter,
          child: widget.isSearching
              ? const SizedBox(width: double.infinity, height: 12)
              : SizedBox(
                  height: 316,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: _buildStageGradient(
                          context,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                      // 右侧大尺寸半身特写立绘
                      Positioned(
                        right: -12,
                        top: 38,
                        bottom: 0,
                        width: 238,
                        child: _buildPortraitCanvas(
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                        ),
                      ),
                      // 底部柔和淡出融入列表
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        height: 44,
                        child: IgnorePointer(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  scheme.surface.withValues(alpha: 0.0),
                                  scheme.surface.withValues(alpha: 0.92),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      // 顶部导航行
                      Positioned(
                        left: 16,
                        right: 16,
                        top: 10,
                        child: Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: _buildProfilePill(context),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _buildFloatingButton(
                              context,
                              icon: state.voiceEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              tooltip: state.voiceEnabled
                                  ? l10n.livePortraitMute
                                  : l10n.livePortraitUnmute,
                              active: state.voiceEnabled,
                              onTap: _toggleVoice,
                            ),
                            const SizedBox(width: 6),
                            _buildFloatingButton(
                              context,
                              icon: Icons.checkroom_outlined,
                              tooltip: l10n.livePortraitTitle,
                              onTap: _openPreviewPage,
                            ),
                            const SizedBox(width: 6),
                            _wrapHeaderAction(widget.announcementButton),
                            const SizedBox(width: 6),
                            _wrapHeaderAction(widget.themeButton),
                          ],
                        ),
                      ),
                      // 左侧叠层 Rating 大数字与互动气泡
                      Positioned(
                        left: 18,
                        bottom: 20,
                        right: 156,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: tier.colors),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'DX RATING',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                _displayTotal(),
                                style: AppTheme.number(
                                  fontSize: 40,
                                  fontWeight: FontWeight.w900,
                                  height: 1.0,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppSurfaces.card(context)
                                    .withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'B35 ${_displayB35()}  ·  B15 ${_displayB15()}',
                                  style: AppTheme.number(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            _buildSpeechBubble(
                              context,
                              maxWidth: 186,
                              maxLinesPerLang: 2,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: padX),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.isSearching) ...[
                if (widget.refreshProgress != null) ...[
                  widget.refreshProgress!,
                  const SizedBox(height: AppDesignTokens.cardGap),
                ],
                if (widget.syncSummary != null) widget.syncSummary!,
                const SizedBox(height: AppDesignTokens.cardGap),
                widget.statusBar,
                const SizedBox(height: AppDesignTokens.cardGap),
              ],
              widget.searchRow,
              if (widget.isSearching && widget.searchResults != null) ...[
                const SizedBox(height: 16),
                widget.searchResults!,
              ] else ...[
                const SizedBox(height: 20),
                widget.favoritesSection,
                if (widget.initStatus != null) ...[
                  const SizedBox(height: 16),
                  widget.initStatus!,
                ],
              ],
              widget.keyboardSpacer,
            ],
          ),
        ),
      ],
    );
  }
}

class _HudQuickIcon extends StatelessWidget {
  final ButtonItem item;
  final VoidCallback onTap;

  const _HudQuickIcon({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tint = AppColors.featureTint(item.title, Theme.of(context).brightness);
    return PressScale(
      scale: 0.93,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: tint.background,
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(item.icon, size: 20, color: tint.foreground),
              ),
              const SizedBox(height: 4),
              Text(
                context.featureText(item.title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HudMoreIcon extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _HudMoreIcon({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.93,
      child: InkWell(
        onTap: onTap,
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius: BorderRadius.circular(13),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.apps_rounded,
                  size: 20,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
