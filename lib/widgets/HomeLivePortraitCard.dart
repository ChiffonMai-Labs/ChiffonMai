import 'dart:async';

import 'package:flutter/material.dart';

import '../entity/LivePortrait/LivePortraitModel.dart';
import '../l10n/LocalizationsExtension.dart';
import '../page/System/LivePortraitPreviewPage.dart';
import '../service/AWMC/AwmcCabinetData.dart';
import '../service/LivePortrait/LivePortraitStore.dart';
import '../utils/AppDesignTokens.dart';
import 'AppUi.dart';
import 'ExpressiveLoadingIndicator.dart';
import 'LivePortraitDemoFactory.dart';
import 'LivePortraitPlayer.dart';
import 'MarqueeText.dart';

/// 首页看板搭档横向舞台卡（默认关闭，玩家在立绘预览页或系统设置中自愿开启）。
///
/// 左侧提供紧凑可交互舞台，右侧展示搭档名称、状态/语音提示气泡以及「互动 / 换搭档」操作。
class HomeLivePortraitCard extends StatefulWidget {
  const HomeLivePortraitCard({super.key});

  @override
  State<HomeLivePortraitCard> createState() => _HomeLivePortraitCardState();
}

class _HomeLivePortraitCardState extends State<HomeLivePortraitCard> {
  final LivePortraitController _controller = LivePortraitController();

  LivePortraitBundle? _bundle;
  String? _loadedSelectedId;
  int _loadedRevision = -1;
  bool _loading = true;
  int _loadGen = 0;
  LivePortraitSemanticAction? _activeAction = LivePortraitSemanticAction.idle;
  String? _activeVoicePath;

  @override
  void initState() {
    super.initState();
    LivePortraitStore.instance.companionNotifier
        .addListener(_onCompanionStateChanged);
    AwmcCabinetData.ownedItemsRevision.addListener(_onPartnerSourceChanged);
    AwmcCabinetData.cabinetAppearanceRevision
        .addListener(_onPartnerSourceChanged);
    unawaited(_ensureBundleLoaded(LivePortraitStore.instance.companionNotifier.value));
  }

  @override
  void dispose() {
    LivePortraitStore.instance.companionNotifier
        .removeListener(_onCompanionStateChanged);
    AwmcCabinetData.ownedItemsRevision.removeListener(_onPartnerSourceChanged);
    AwmcCabinetData.cabinetAppearanceRevision
        .removeListener(_onPartnerSourceChanged);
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
      debugPrint('[LivePortrait] 首页加载已选搭档失败，回退内置示例: $error');
    }
    resolved ??= await LivePortraitDemoFactory.build();
    if (!mounted || gen != _loadGen) return;
    setState(() {
      _bundle = resolved;
      _activeAction = LivePortraitSemanticAction.idle;
      _activeVoicePath = null;
      _loading = false;
    });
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
    final current =
        LivePortraitStore.instance.companionNotifier.value.voiceEnabled;
    await LivePortraitStore.instance.saveVoiceEnabled(!current);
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

  String _statusText(BuildContext context) {
    final l10n = context.l10n;
    if (_activeVoicePath != null && _activeVoicePath!.isNotEmpty) {
      return l10n.livePortraitHomeSpeaking;
    }
    final action = _activeAction;
    if (action != null && action != LivePortraitSemanticAction.idle) {
      return _semanticLabel(context, action);
    }
    return l10n.livePortraitHomeIdlePrompt;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final state = LivePortraitStore.instance.companionNotifier.value;
    final bundle = _bundle;
    final speaking = _activeVoicePath != null && _activeVoicePath!.isNotEmpty;
    final interacting =
        _activeAction != null && _activeAction != LivePortraitSemanticAction.idle;
    final activeHighlight = speaking || interacting;
    final motion =
        AppDesignTokens.motion(context, const Duration(milliseconds: 220));
    final name = bundle?.model.displayName ?? l10n.livePortraitTitle;

    return AppCard(
      radius: AppDesignTokens.radiusCard,
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 左侧紧凑互动舞台（柔和微渐变底 + 细描边）
          Container(
            width: 112,
            height: 124,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  scheme.primaryContainer.withValues(alpha: dark ? 0.24 : 0.42),
                  AppSurfaces.inset(context),
                ],
              ),
              border: Border.all(
                color: scheme.outlineVariant.withValues(alpha: 0.75),
                width: 0.75,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: _loading || bundle == null
                ? const Center(child: ExpressiveLoadingIndicator(size: 28))
                : RepaintBoundary(
                    child: LivePortraitPlayer(
                      bundle: bundle,
                      controller: _controller,
                      interactive: true,
                      soundEnabled: state.voiceEnabled,
                      autoPlayWelcome: false,
                      fit: BoxFit.contain,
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
          ),
          const SizedBox(width: 12),
          // 右侧搭档名称、状态气泡与操作按钮
          Expanded(
            child: SizedBox(
              height: 124,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: MarqueeText(
                          text: name,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _StageIconButton(
                        tooltip: state.voiceEnabled
                            ? l10n.livePortraitMute
                            : l10n.livePortraitUnmute,
                        icon: state.voiceEnabled
                            ? Icons.volume_up_rounded
                            : Icons.volume_off_rounded,
                        active: state.voiceEnabled,
                        onTap: _toggleVoice,
                      ),
                      const SizedBox(width: 4),
                      _StageIconButton(
                        tooltip: l10n.livePortraitTitle,
                        icon: Icons.tune_rounded,
                        active: false,
                        onTap: _openPreviewPage,
                      ),
                    ],
                  ),
                  // 互动状态气泡条
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: activeHighlight
                          ? scheme.primaryContainer.withValues(
                              alpha: dark ? 0.34 : 0.52,
                            )
                          : AppSurfaces.inset(context),
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusSmall,
                      ),
                      border: Border.all(
                        color: activeHighlight
                            ? scheme.primary.withValues(alpha: 0.35)
                            : scheme.outlineVariant.withValues(alpha: 0.75),
                        width: 0.75,
                      ),
                    ),
                    child: Row(
                      children: [
                        if (speaking)
                          Icon(
                            Icons.graphic_eq_rounded,
                            size: 14,
                            color: scheme.primary,
                          )
                        else
                          AnimatedContainer(
                            duration: motion,
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: interacting
                                  ? scheme.primary
                                  : scheme.outline.withValues(alpha: 0.7),
                            ),
                          ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: motion,
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            layoutBuilder: (current, previous) => Stack(
                              alignment: Alignment.centerLeft,
                              children: [...previous, if (current != null) current],
                            ),
                            child: Text(
                              _statusText(context),
                              key: ValueKey(_statusText(context)),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: activeHighlight
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: activeHighlight
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // 底部等高双操作按钮
                  Row(
                    children: [
                      Expanded(
                        child: _CompanionActionButton(
                          icon: Icons.auto_awesome_rounded,
                          label: l10n.livePortraitHomeInteractButton,
                          background: scheme.primaryContainer,
                          foreground: scheme.onPrimaryContainer,
                          onTap: bundle == null
                              ? null
                              : () => _controller.triggerRandomInteraction(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _CompanionActionButton(
                          icon: Icons.swap_horiz_rounded,
                          label: l10n.livePortraitHomeSwitchButton,
                          background: AppSurfaces.inset(context),
                          foreground: scheme.onSurface,
                          borderColor: scheme.outlineVariant,
                          onTap: _openPreviewPage,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StageIconButton extends StatelessWidget {
  const _StageIconButton({
    required this.tooltip,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: PressScale(
        scale: 0.92,
        child: Material(
          color: active
              ? scheme.primaryContainer.withValues(alpha: 0.65)
              : AppSurfaces.inset(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.7),
              width: 0.75,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            onTap: onTap,
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(
                icon,
                size: 16,
                color: active ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CompanionActionButton extends StatelessWidget {
  const _CompanionActionButton({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    this.borderColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color? borderColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final effectiveFg =
        onTap == null ? foreground.withValues(alpha: 0.45) : foreground;
    return PressScale(
      scale: 0.95,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
          side: borderColor == null
              ? BorderSide.none
              : BorderSide(color: borderColor!, width: 0.75),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          child: SizedBox(
            height: 36,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 15, color: effectiveFg),
                  const SizedBox(width: 4),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: effectiveFg,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
