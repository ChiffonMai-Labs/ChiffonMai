import 'package:flutter/material.dart';
import 'package:simai_flutter/simai_flutter.dart';

import '../l10n/LocalizationsExtension.dart';
import '../service/ChartPlay/ChartPracticeStore.dart';
import '../service/ChartPlay/ChartRiskJudge.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/SlideRiskFormatter.dart';
import 'AppUi.dart';
import 'ChartPlayMetronome.dart' show ChartRiskLevel;
import 'ChartPracticeSheet.dart';
import 'ChartTimedNotes.dart';
import 'MarqueeText.dart';

/// 解析谱面播放器工具面板使用的深色主题：
/// 当前已处于深色/纯黑模式时直接沿用；浅色模式下基于用户主题色派生深色主题，
/// 与播放器纯黑视觉保持一致。
ThemeData resolveChartPlayerDarkTheme(BuildContext context) {
  final current = Theme.of(context);
  if (current.brightness == Brightness.dark) return current;
  return AppTheme.withGlobalFonts(
    AppTheme.darkTheme(seedColor: current.colorScheme.primary),
  );
}

/// 谱面播放页竖屏顶栏合并入口「谱面工具」：点击弹出圆角 2×2 磁贴面板（强制深色）。
class ChartPlayToolsAction extends StatelessWidget {
  const ChartPlayToolsAction({
    super.key,
    required this.style,
    required this.controller,
    required this.songTitle,
    required this.canInteract,
    required this.onToggleSourceOverlay,
    this.notesController,
    this.practiceStore,
    this.hasPv = false,
    this.onPracticeChanged,
    this.hasRisk = false,
    this.riskReport,
    this.peakRisk,
    this.onOpenRisk,
  });

  final ButtonStyle style;
  final SimaiPlayerController controller;
  final String songTitle;
  final bool Function() canInteract;
  final VoidCallback onToggleSourceOverlay;
  final ChartTimedNotesController? notesController;
  final ChartPracticeStore? practiceStore;
  final bool hasPv;
  final VoidCallback? onPracticeChanged;
  final bool hasRisk;
  final ChartRiskReport? riskReport;
  final ChartRiskLevel? peakRisk;
  final VoidCallback? onOpenRisk;

  Color? _indicatorDotColor() {
    if (notesController?.active != null) return Colors.amberAccent;
    return switch (peakRisk) {
      ChartRiskLevel.high => const Color(0xFFFF6B7A),
      ChartRiskLevel.warning => const Color(0xFFFFB74D),
      ChartRiskLevel.caution => const Color(0xFFFFD54F),
      null => null,
    };
  }

  void _openSheet(BuildContext context) {
    if (!canInteract()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final outerContext = context;
    final darkTheme = resolveChartPlayerDarkTheme(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: darkTheme.colorScheme.surfaceContainer,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => Theme(
        data: darkTheme,
        child: _ChartToolsSheet(
          songTitle: songTitle,
          controller: controller,
          notesController: notesController,
          practiceStore: practiceStore,
          hasPv: hasPv,
          hasRisk: hasRisk,
          riskReport: riskReport,
          peakRisk: peakRisk,
          onSelect: (action) {
            Navigator.pop(sheetCtx);
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!outerContext.mounted || !canInteract()) return;
              action(outerContext);
            });
          },
          onPracticeChanged: onPracticeChanged,
          onOpenRisk: onOpenRisk,
          onToggleSourceOverlay: onToggleSourceOverlay,
          canInteract: canInteract,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final darkTheme = resolveChartPlayerDarkTheme(context);
    final listened = notesController == null
        ? controller
        : Listenable.merge([controller, notesController!]);
    return Theme(
      data: darkTheme,
      child: Builder(
        builder: (darkContext) => ListenableBuilder(
          listenable: listened,
          builder: (context, _) {
            final looping = controller.loop != null;
            final dotColor = looping ? null : _indicatorDotColor();
            return SizedBox.square(
              dimension: 38,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    style: style,
                    tooltip: context.l10n.chartToolsTitle,
                    icon: Badge(
                      isLabelVisible: looping,
                      label: Text('${controller.rounds + 1}'),
                      child: const Icon(Icons.grid_view_rounded, size: 20),
                    ),
                    onPressed: () => _openSheet(darkContext),
                  ),
                  if (dotColor != null)
                    Positioned(
                      top: 7,
                      right: 7,
                      child: IgnorePointer(
                        child: Container(
                          width: 6.5,
                          height: 6.5,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: dotColor,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ToolTileData {
  const _ToolTileData({
    required this.icon,
    required this.iconBg,
    required this.iconFg,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconFg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;
}

class _ChartToolsSheet extends StatelessWidget {
  const _ChartToolsSheet({
    required this.songTitle,
    required this.controller,
    required this.notesController,
    required this.practiceStore,
    required this.hasPv,
    required this.hasRisk,
    required this.riskReport,
    required this.peakRisk,
    required this.onSelect,
    required this.onPracticeChanged,
    required this.onOpenRisk,
    required this.onToggleSourceOverlay,
    required this.canInteract,
  });

  final String songTitle;
  final SimaiPlayerController controller;
  final ChartTimedNotesController? notesController;
  final ChartPracticeStore? practiceStore;
  final bool hasPv;
  final bool hasRisk;
  final ChartRiskReport? riskReport;
  final ChartRiskLevel? peakRisk;
  final ValueChanged<ValueChanged<BuildContext>> onSelect;
  final VoidCallback? onPracticeChanged;
  final VoidCallback? onOpenRisk;
  final VoidCallback onToggleSourceOverlay;
  final bool Function() canInteract;

  List<_ToolTileData> _buildTiles(BuildContext context) {
    final l = context.l10n;
    final b = Theme.of(context).brightness;
    final tiles = <_ToolTileData>[];

    // 1. 拆谱练习（AB 循环 / 变速）
    final store = practiceStore;
    if (store != null) {
      final looping = controller.loop != null;
      final tint = looping
          ? (
              background: AppColors.infoSurface(b),
              foreground: AppColors.infoForeground(b),
            )
          : AppColors.featureTint('拆谱练习', b);
      tiles.add(_ToolTileData(
        icon: Icons.repeat_rounded,
        iconBg: tint.background,
        iconFg: tint.foreground,
        title: l.chartPracticeTools,
        subtitle: looping
            ? l.chartToolsLoopRound(controller.rounds + 1)
            : l.chartToolsPracticeSubtitle,
        onTap: () => onSelect(
          (ctx) => showChartPracticeSheet(
            ctx,
            controller: controller,
            store: store,
            hasPv: hasPv,
            onChanged: onPracticeChanged ?? () {},
          ),
        ),
      ));
    }

    // 2. 谱面笔记
    final notes = notesController;
    if (notes != null) {
      final count = notes.notes.length;
      final tint = notes.active != null
          ? (
              background: AppColors.warningSurface(b),
              foreground: AppColors.warningForeground(b),
            )
          : AppColors.featureTint('谱面笔记', b);
      tiles.add(_ToolTileData(
        icon: count == 0
            ? Icons.note_add_outlined
            : Icons.sticky_note_2_outlined,
        iconBg: tint.background,
        iconFg: tint.foreground,
        title: l.flowChartNotes,
        subtitle: count > 0
            ? l.chartToolsNotesCount(count)
            : l.chartToolsNotesSubtitle,
        enabled: notes.loaded,
        onTap: () => onSelect(
          (ctx) => notes.manage(ctx, canInteract: canInteract),
        ),
      ));
    }

    // 3. 谱面风险分析
    if (hasRisk && onOpenRisk != null) {
      final report = riskReport;
      final Color iconBg;
      final Color iconFg;
      final IconData icon;
      final String subtitle;
      if (report == null) {
        final tint = AppColors.featureTint('谱面风险分析', b);
        iconBg = tint.background;
        iconFg = tint.foreground;
        icon = Icons.radar_rounded;
        subtitle = l.riskSubtitle;
      } else {
        final summary = SlideRiskFormatter.summarize(report);
        if (summary.highCount > 0) {
          iconBg = AppColors.dangerSurface(b);
          iconFg = AppColors.dangerForeground(b);
          icon = Icons.warning_amber_rounded;
          subtitle = summary.warnCount > 0
              ? l.riskTileFoundBoth(summary.highCount, summary.warnCount)
              : l.riskTileFound(summary.highCount);
        } else if (summary.warnCount > 0) {
          iconBg = AppColors.warningSurface(b);
          iconFg = AppColors.warningForeground(b);
          icon = Icons.radar_rounded;
          subtitle = l.riskTileWarn(summary.warnCount);
        } else {
          iconBg = AppColors.successSurface(b);
          iconFg = AppColors.successForeground(b);
          icon = Icons.verified_rounded;
          subtitle = l.riskTileSafe;
        }
      }
      tiles.add(_ToolTileData(
        icon: icon,
        iconBg: iconBg,
        iconFg: iconFg,
        title: l.riskTitle,
        subtitle: subtitle,
        onTap: () => onSelect((_) => onOpenRisk!()),
      ));
    }

    // 4. Simai 源码
    final sourceTint = AppColors.featureTint('Simai 源码', b);
    tiles.add(_ToolTileData(
      icon: Icons.code_rounded,
      iconBg: sourceTint.background,
      iconFg: sourceTint.foreground,
      title: l.chartToolsSourceTitle,
      subtitle: l.chartToolsSourceSubtitle,
      onTap: () => onSelect((_) => onToggleSourceOverlay()),
    ));

    return tiles;
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final listened = notesController == null
        ? controller
        : Listenable.merge([controller, notesController!]);
    return ListenableBuilder(
      listenable: listened,
      builder: (context, _) {
        final tiles = _buildTiles(context);
        return Padding(
          padding: const EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            0,
            AppDesignTokens.gutter,
            20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.chartToolsTitle,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
              ),
              if (songTitle.trim().isNotEmpty) ...[
                const SizedBox(height: 3),
                MarqueeText(
                  text: songTitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 14),
              for (var i = 0; i < tiles.length; i += 2) ...[
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: _ToolTile(data: tiles[i])),
                      const SizedBox(width: 10),
                      if (i + 1 < tiles.length)
                        Expanded(child: _ToolTile(data: tiles[i + 1]))
                      else
                        const Expanded(child: SizedBox.shrink()),
                    ],
                  ),
                ),
                if (i + 2 < tiles.length) const SizedBox(height: 10),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ToolTile extends StatelessWidget {
  const _ToolTile({required this.data});
  final _ToolTileData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Opacity(
      opacity: data.enabled ? 1.0 : 0.48,
      child: Material(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: data.enabled ? data.onTap : null,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: data.iconBg,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: Icon(data.icon, size: 19, color: data.iconFg),
                ),
                const SizedBox(height: 10),
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.32,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return data.enabled ? PressScale(scale: 0.97, child: content) : content;
  }
}
