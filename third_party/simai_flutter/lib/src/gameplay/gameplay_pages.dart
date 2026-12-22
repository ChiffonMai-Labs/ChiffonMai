import 'dart:async';
import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../audio/judgement_sound_bank.dart';
import '../audio/soloud_audio_player.dart';
import '../structures/mai_chart.dart';
import '../structures/note_type.dart';
import '../ui/center_display_mode.dart' show formatSimaiDxStarBonus;
import '../ui/fullscreen_utils.dart';
import '../ui/hit_effect_style.dart';
import '../ui/note_motion.dart';
import '../ui/note_style.dart';
import '../ui/simai_game.dart';
import '../ui/simai_player.dart';
import '../ui/components/simai_expressive_loading_indicator.dart';
import '../ui/components/simai_judgement_sound_volumes_panel.dart';
import 'gameplay_controller.dart';
import 'gameplay_hit_error_bar.dart';
import 'gameplay_models.dart';
import 'gameplay_previews.dart';
import 'gameplay_session.dart';

String _formatSignedMs(int value) => value > 0 ? '+$value ms' : '$value ms';

String _formatSignedDecimalMs(double value) =>
    '${value >= 0 ? '+' : ''}${value.toStringAsFixed(2)} ms';

String _formatDurationText(double seconds) {
  final total = max(0, seconds.round());
  final m = total ~/ 60;
  final s = total % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}

class SimaiGameplayFlowPage extends StatefulWidget {
  const SimaiGameplayFlowPage({
    super.key,
    required this.controller,
    this.disposeController = true,
    this.onCompleted,
    this.onExit,
    this.onEnterGameplay,
    this.onExitGameplay,
  });

  final SimaiGameplayController controller;
  final bool disposeController;
  final ValueChanged<SimaiGameplayResult>? onCompleted;
  final VoidCallback? onExit;
  final Future<void> Function()? onEnterGameplay;
  final Future<void> Function()? onExitGameplay;

  @override
  State<SimaiGameplayFlowPage> createState() => _SimaiGameplayFlowPageState();
}

enum _GameplayFlowPhase { setup, gameplay, result }

class _SimaiGameplayFlowPageState extends State<SimaiGameplayFlowPage> {
  _GameplayFlowPhase _phase = _GameplayFlowPhase.setup;
  SimaiGameplayResult? _result;
  bool _trackSkipped = false;
  Key _gameplayKey = UniqueKey();

  @override
  void dispose() {
    if (widget.disposeController) widget.controller.dispose();
    super.dispose();
  }

  void _exit() {
    final callback = widget.onExit;
    if (callback != null) {
      callback();
    } else {
      Navigator.of(context).maybePop<void>();
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (_phase) {
      _GameplayFlowPhase.setup => SimaiGameplaySetupPage(
        controller: widget.controller,
        onStart: (settings) {
          widget.controller.updateSettings(settings);
          setState(() {
            _result = null;
            _trackSkipped = false;
            _gameplayKey = UniqueKey();
            _phase = _GameplayFlowPhase.gameplay;
          });
        },
        onBack: _exit,
      ),
      _GameplayFlowPhase.gameplay => SimaiGameplayPage(
        key: _gameplayKey,
        controller: widget.controller,
        onEnterGameplay: widget.onEnterGameplay,
        onExitGameplay: widget.onExitGameplay,
        onRestart: () {
          if (!mounted) return;
          setState(() {
            _result = null;
            _trackSkipped = false;
            _gameplayKey = UniqueKey();
          });
        },
        onCompleted: (result) {
          widget.onCompleted?.call(result);
          if (!mounted) return;
          setState(() {
            _result = result;
            _phase = _GameplayFlowPhase.result;
          });
        },
        onTrackSkipped: (result) {
          widget.onCompleted?.call(result);
          if (!mounted) return;
          setState(() {
            _result = result;
            _trackSkipped = true;
            _phase = _GameplayFlowPhase.result;
          });
        },
        onExit: () {
          if (!mounted) return;
          setState(() => _phase = _GameplayFlowPhase.setup);
        },
      ),
      _GameplayFlowPhase.result => SimaiGameplayResultPage(
        result: _result!,
        title: widget.controller.title,
        controller: widget.controller,
        trackSkipped: _trackSkipped,
        onRetry: () {
          setState(() {
            _trackSkipped = false;
            _gameplayKey = UniqueKey();
            _phase = _GameplayFlowPhase.gameplay;
          });
        },
        onAdjustSettings: () {
          setState(() => _phase = _GameplayFlowPhase.setup);
        },
        onExit: _exit,
      ),
    };
  }
}

class _ChartNoteCounts {
  const _ChartNoteCounts({
    required this.tap,
    required this.hold,
    required this.slide,
    required this.touch,
    required this.breakNote,
  });

  final int tap;
  final int hold;
  final int slide;
  final int touch;
  final int breakNote;

  int get total => max(1, tap + hold + slide + touch + breakNote);

  factory _ChartNoteCounts.fromChart(MaiChart chart) {
    int tap = 0, hold = 0, slide = 0, touch = 0, brk = 0;
    for (final col in chart.noteCollections) {
      for (final note in col) {
        final isBrk = note.type == NoteType.breakNote;
        if (isBrk) {
          brk++;
        } else if (note.type == NoteType.tap) {
          tap++;
        } else if (note.type == NoteType.hold) {
          hold++;
        } else if (note.type == NoteType.touch) {
          touch++;
        } else if (note.type == NoteType.slide) {
          tap++;
        }
        if (note.slidePaths.isNotEmpty) {
          slide += note.slidePaths.length;
        }
      }
    }
    return _ChartNoteCounts(
      tap: tap,
      hold: hold,
      slide: slide,
      touch: touch,
      breakNote: brk,
    );
  }
}

enum _SetupCategory {
  speed('速度偏移'),
  judge('判定显示'),
  visual('音符外观'),
  audio('音频辅助');

  const _SetupCategory(this.label);
  final String label;
}

class SimaiGameplaySetupPage extends StatefulWidget {
  const SimaiGameplaySetupPage({
    super.key,
    required this.controller,
    required this.onStart,
    this.onBack,
  });

  final SimaiGameplayController controller;
  final ValueChanged<SimaiGameplaySettings> onStart;
  final VoidCallback? onBack;

  @override
  State<SimaiGameplaySetupPage> createState() => _SimaiGameplaySetupPageState();
}

class _SimaiGameplaySetupPageState extends State<SimaiGameplaySetupPage> {
  late SimaiGameplaySettings _settings;
  late final _ChartNoteCounts _counts = _ChartNoteCounts.fromChart(
    widget.controller.chart,
  );
  _SetupCategory _category = _SetupCategory.speed;
  bool _typeScalesExpanded = false;
  bool _touchZonesExpanded = false;

  @override
  void initState() {
    super.initState();
    _settings = widget.controller.settings;
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(SimaiGameplaySetupPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.controller, widget.controller)) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _settings = widget.controller.settings;
    }
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _updateSettings(SimaiGameplaySettings next) {
    final normalized = next.normalized();
    if (normalized == _settings) return;
    setState(() => _settings = normalized);
    widget.controller.updateSettings(normalized);
  }

  Future<void> _resetDefaults() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('恢复默认游玩设置？'),
        content: const Text('流速、偏移、外观与音频辅助选项将还原为默认值。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('恢复默认'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _updateSettings(const SimaiGameplaySettings());
    }
  }

  Future<void> _openCalibrationDialog() async {
    final recommendedOffset = await showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (context) => _LatencyCalibrationDialog(
        currentOffsetMs: _settings.judgementOffsetMs,
        volume: _settings.hitSoundVolume,
      ),
    );
    if (!mounted || recommendedOffset == null) return;
    _updateSettings(_settings.copyWith(judgementOffsetMs: recommendedOffset));
  }

  Widget _sectionCard(
    BuildContext context, {
    required String title,
    Widget? trailing,
    required List<Widget> children,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _segmentedBar<T>({
    required List<T> items,
    required T selected,
    required String Function(T) labelBuilder,
    required ValueChanged<T> onSelected,
    bool Function(T)? isDisabled,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final selectedIndex = items.indexOf(selected);
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final slideDuration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 220);
    final textDuration =
        disableAnim ? Duration.zero : const Duration(milliseconds: 180);
    final baseLabelStyle = theme.textTheme.labelMedium ?? const TextStyle();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(3),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final itemWidth = constraints.maxWidth / items.length;
          return Stack(
            children: [
              if (selectedIndex >= 0) Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: itemWidth,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: selectedIndex.toDouble()),
                  duration: slideDuration,
                  curve: Curves.easeOutCubic,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: [
                        BoxShadow(
                          color: colorScheme.shadow.withValues(alpha: 0.08),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  builder: (context, position, child) => Transform.translate(
                    offset: Offset(position * itemWidth, 0),
                    child: child,
                  ),
                ),
              ),
              Row(
                children: [
                  for (final item in items)
                    Expanded(
                      child: () {
                        final disabled = isDisabled?.call(item) ?? false;
                        final isSelected = item == selected;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: disabled ? null : () => onSelected(item),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              vertical: 7,
                              horizontal: 4,
                            ),
                            alignment: Alignment.center,
                            child: AnimatedDefaultTextStyle(
                              duration: textDuration,
                              curve: Curves.easeOutCubic,
                              style: baseLabelStyle.copyWith(
                                fontWeight: isSelected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: disabled
                                    ? colorScheme.onSurfaceVariant
                                        .withValues(alpha: 0.38)
                                    : (isSelected
                                        ? colorScheme.primary
                                        : colorScheme.onSurfaceVariant),
                              ),
                              child: Text(
                                labelBuilder(item),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        );
                      }(),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final ctrl = widget.controller;
    final summary = ctrl.chartSummary;
    final bgProvider = ctrl.backgroundImageProvider;
    final chartFinish = ctrl.chart.finishTiming ?? 0.0;
    final durationSec = max(0.0, chartFinish - ctrl.initialChartTime);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: colorScheme.primaryContainer,
                ),
                clipBehavior: Clip.antiAlias,
                child: bgProvider != null
                    ? Image(image: bgProvider, fit: BoxFit.cover)
                    : Icon(
                        Icons.music_note_rounded,
                        size: 26,
                        color: colorScheme.onPrimaryContainer,
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ctrl.title ?? '未命名谱面',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (ctrl.difficultyLabel != null &&
                            ctrl.difficultyLabel!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color:
                                  ctrl.difficultyColor ?? colorScheme.primary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              ctrl.difficultyLabel!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (ctrl.chartTypeLabel != null &&
                            ctrl.chartTypeLabel!.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              ctrl.chartTypeLabel!,
                              style: TextStyle(
                                color: colorScheme.onSecondaryContainer,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        if (durationSec > 0)
                          Text(
                            _formatDurationText(durationSec),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        Text(
                          '${summary.manualNotes} 物量',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _noteCountPill(context, 'TAP', _counts.tap, const Color(0xFF4A8FE0)),
              const SizedBox(width: 4),
              _noteCountPill(context, 'HOLD', _counts.hold, const Color(0xFFE39B2F)),
              const SizedBox(width: 4),
              _noteCountPill(context, 'SLIDE', _counts.slide, const Color(0xFF38A3A0)),
              const SizedBox(width: 4),
              _noteCountPill(context, 'TOUCH', _counts.touch, const Color(0xFF8C6CF0)),
              const SizedBox(width: 4),
              _noteCountPill(context, 'BREAK', _counts.breakNote, const Color(0xFFD9467A)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _noteCountPill(
    BuildContext context,
    String label,
    int count,
    Color accent,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: TextStyle(
                color: accent,
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '$count',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedCategory(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final preview = widget.controller.preview;
    final range = preview?.loop;
    final rate = range == null ? _settings.playbackRate : preview!.loopBaseRate;
    final isPracticeRate = range == null && (rate - 1.0).abs() > 0.01;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionCard(
          context,
          title: '流速与倍速 · SPEED',
          trailing: Text(
            '0.25 步进 + SONIC',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          children: [
            _SliderSetting(
              label: 'TAP / HOLD 流速',
              value: _settings.noteSpeed,
              min: NoteMotion.minSpeed,
              max: NoteMotion.sonicSpeedValue,
              divisions: NoteMotion.speedSliderDivisions,
              valueText: NoteMotion.formatSpeedLabel(_settings.noteSpeed),
              onChanged: (v) => _updateSettings(
                _settings.copyWith(noteSpeed: NoteMotion.normalizeSpeed(v)),
              ),
            ),
            const SizedBox(height: 6),
            SimaiTapSpeedPreview(
              noteSpeed: _settings.noteSpeed,
              playbackRate: _settings.playbackRate,
              noteStyle: _settings.noteStyle,
              noteSizeScale: _settings.noteSizeScale,
            ),
            const SizedBox(height: 14),
            _SliderSetting(
              label: 'TOUCH 独立流速',
              value: _settings.touchSpeed,
              min: NoteMotion.minSpeed,
              max: NoteMotion.sonicSpeedValue,
              divisions: NoteMotion.speedSliderDivisions,
              valueText: NoteMotion.formatSpeedLabel(_settings.touchSpeed),
              onChanged: (v) => _updateSettings(
                _settings.copyWith(touchSpeed: NoteMotion.normalizeSpeed(v)),
              ),
            ),
            const SizedBox(height: 6),
            SimaiTouchAndHoldPreview(
              touchSpeed: _settings.touchSpeed,
              playbackRate: _settings.playbackRate,
              noteSizeScale: _settings.noteSizeScale,
            ),
            const SizedBox(height: 14),
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            _SliderSetting(
              label: 'SLIDE 显示时机',
              value: _settings.slideDisplayTiming,
              min: NoteMotion.minSlideDisplayTiming,
              max: NoteMotion.maxSlideDisplayTiming,
              divisions: NoteMotion.slideDisplayTimingDivisions,
              valueText: NoteMotion.formatSlideDisplayTiming(
                _settings.slideDisplayTiming,
              ),
              onChanged: (v) => _updateSettings(
                _settings.copyWith(
                  slideDisplayTiming: NoteMotion.normalizeSlideDisplayTiming(v),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '-1.0（更早显示）',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '0.0（默认）',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '+1.0（更晚显示）',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            SimaiSlideTimingPreview(
              noteSpeed: _settings.noteSpeed,
              slideDisplayTiming: _settings.slideDisplayTiming,
              playbackRate: _settings.playbackRate,
              slideStyle: _settings.slideStyle,
              pinkSlideStar: _settings.pinkSlideStar,
              rotateSlideStar: _settings.rotateSlideStar,
              hideSlideTrack: _settings.hideSlideTrack,
              slideTrackOpacity: _settings.slideTrackOpacity,
              noteSizeScale: _settings.noteSizeScale,
            ),
            const SizedBox(height: 14),
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            _SliderSetting(
              label: '音符出现距离',
              value: _settings.noteAppearRate,
              min: NoteMotion.minNoteAppearRate,
              max: NoteMotion.maxNoteAppearRate,
              divisions: NoteMotion.noteAppearRateDivisions,
              valueText: '${(_settings.noteAppearRate * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(noteAppearRate: v)),
            ),
            const SizedBox(height: 14),
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '游玩倍速（练习拆谱）',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${rate.toStringAsFixed(2)}x',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (range != null)
              Row(
                children: [
                  Icon(
                    Icons.repeat_rounded,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'A  ${range.start.toStringAsFixed(2)} s   →   B  ${range.end.toStringAsFixed(2)} s',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                  TextButton(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      minimumSize: const Size(0, 32),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      widget.controller.preview?.clearLoop();
                      widget.controller.practiceRounds = 0;
                      setState(() {});
                    },
                    child: const Text('退出循环'),
                  ),
                ],
              )
            else
              _segmentedBar<double>(
                items: const [0.5, 0.75, 1.0, 1.25, 1.5],
                selected: _settings.playbackRate,
                labelBuilder: (r) =>
                    '${r.toStringAsFixed(r == 0.75 || r == 1.25 ? 2 : 1)}x',
                onSelected: (r) =>
                    _updateSettings(_settings.copyWith(playbackRate: r)),
              ),
            if (isPracticeRate) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '练习倍速模式：结算页将标注倍速徽章',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: '偏移与同步 · 判定 A / B',
          trailing: FilledButton.tonalIcon(
            onPressed: _openCalibrationDialog,
            icon: const Icon(Icons.timer_outlined, size: 16),
            label: const Text('延迟校准向导'),
          ),
          children: [
            _OffsetNudgeRow(
              title: '音乐偏移 · 判定时机 A',
              subtitle: '音符视觉 + 正解音整体对齐 BGM',
              valueLabel: _formatSignedMs(_settings.musicOffsetMs),
              deltas: const [-50, -10, -5, 5, 10, 50],
              onNudge: (delta) => _updateSettings(
                _settings.copyWith(musicOffsetMs: _settings.musicOffsetMs + delta),
              ),
              onReset: () =>
                  _updateSettings(_settings.copyWith(musicOffsetMs: 0)),
            ),
            const SizedBox(height: 10),
            _OffsetNudgeRow(
              title: '判定偏移 · 判定时机 B',
              subtitle: '视觉不动，微调触控判定窗口',
              valueLabel: _formatSignedMs(_settings.judgementOffsetMs),
              deltas: const [-10, -5, 5, 10],
              onNudge: (delta) => _updateSettings(
                _settings.copyWith(
                  judgementOffsetMs: _settings.judgementOffsetMs + delta,
                ),
              ),
              onReset: () =>
                  _updateSettings(_settings.copyWith(judgementOffsetMs: 0)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildJudgeCategory(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final currentMode = _settings.judgementDisplayMode;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionCard(
          context,
          title: '判定表示',
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              currentMode.label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          children: [
            SimaiJudgementModePreview(mode: currentMode),
            const SizedBox(height: 12),
            Text(
              '判定粒度（类别）',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<int>(
              items: const [1, 2, 3],
              selected: currentMode.category,
              labelBuilder: (cat) => switch (cat) {
                1 => '1 · 合并P',
                2 => '2 · 区分CP',
                _ => '3 · P含快慢',
              },
              onSelected: (cat) {
                final targetVar = (cat == 3 && currentMode.variant == 'E')
                    ? 'B'
                    : currentMode.variant;
                final match = SimaiJudgementDisplayMode.values.firstWhere(
                  (m) => m.category == cat && m.variant == targetVar,
                );
                _updateSettings(
                  _settings.copyWith(judgementDisplayMode: match),
                );
              },
            ),
            const SizedBox(height: 10),
            Text(
              'Fast / Late 样式（变体，3-E 自动禁用）',
              style: theme.textTheme.labelMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<String>(
              items: const ['A', 'B', 'C', 'D', 'E'],
              selected: currentMode.variant,
              labelBuilder: (v) => v,
              isDisabled: (v) => currentMode.category == 3 && v == 'E',
              onSelected: (variant) {
                final match = SimaiJudgementDisplayMode.values.firstWhere(
                  (m) =>
                      m.category == currentMode.category &&
                      m.variant == variant,
                );
                _updateSettings(
                  _settings.copyWith(judgementDisplayMode: match),
                );
              },
            ),
            const SizedBox(height: 8),
            Text(
              currentMode.description,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Divider(color: colorScheme.outlineVariant, height: 1),
            const SizedBox(height: 12),
            Text(
              'TAP 判定表示位置',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiTapJudgementPosition>(
              items: SimaiTapJudgementPosition.values,
              selected: _settings.tapJudgementPosition,
              labelBuilder: (p) => p.label,
              onSelected: (p) =>
                  _updateSettings(_settings.copyWith(tapJudgementPosition: p)),
            ),
            const SizedBox(height: 10),
            Text(
              'TOUCH 判定表示位置',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiTouchJudgementPosition>(
              items: SimaiTouchJudgementPosition.values,
              selected: _settings.touchJudgementPosition,
              labelBuilder: (p) => p.label,
              onSelected: (p) => _updateSettings(
                _settings.copyWith(touchJudgementPosition: p),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('绝赞显示分值'),
              subtitle: const Text('Break 判定直接显示 2600 / 2550 / 2500 等得分'),
              value: _settings.displayBreakScore,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(displayBreakScore: v)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: '训练 Mod · MODS',
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_settings.activeModCount > 0) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '已启 ${_settings.activeModCount}',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colorScheme.onTertiaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => _updateSettings(
                    _settings.copyWith(
                      modAllEx: false,
                      modAllBreak: false,
                      randomMode: SimaiGameplayRandomMode.off,
                      judgeStyle: SimaiJudgeStyle.normal,
                      subdivideSlideJudgeGrade: false,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    minimumSize: const Size(0, 28),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text('重置'),
                ),
              ],
            ],
          ),
          children: [
            Text(
              '随机排布',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiGameplayRandomMode>(
              items: SimaiGameplayRandomMode.values,
              selected: _settings.randomMode,
              labelBuilder: (m) => m.label,
              onSelected: (m) =>
                  _updateSettings(_settings.copyWith(randomMode: m)),
            ),
            const SizedBox(height: 12),
            Text(
              '判定严格度',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiJudgeStyle>(
              items: SimaiJudgeStyle.values,
              selected: _settings.judgeStyle,
              labelBuilder: (s) => s.label,
              onSelected: (s) =>
                  _updateSettings(_settings.copyWith(judgeStyle: s)),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('全 EX 保护'),
              subtitle: const Text('所有 Tap / Hold / 星头附加 EX 保护，专注手序'),
              value: _settings.modAllEx,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(modAllEx: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('全绝赞'),
              subtitle: const Text('全谱面变为 Break，强化准度练习'),
              value: _settings.modAllBreak,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(modAllBreak: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('细分滑条判定'),
              subtitle: const Text('将滑条 CP 区间拆分为 CP / P（含 FAST/LATE）'),
              value: _settings.subdivideSlideJudgeGrade,
              onChanged: (v) => _updateSettings(
                _settings.copyWith(subdivideSlideJudgeGrade: v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: '游玩方向与 HUD 显隐',
          trailing: TextButton(
            onPressed: () {
              final anyOn =
                  _settings.showHudProgressBar ||
                  _settings.showHudSongInfo ||
                  _settings.showHudStats ||
                  _settings.hitErrorBarPosition !=
                      SimaiHitErrorBarPosition.hidden;
              _updateSettings(
                _settings.copyWith(
                  showHudProgressBar: !anyOn,
                  showHudSongInfo: !anyOn,
                  showHudStats: !anyOn,
                  hitErrorBarPosition: anyOn
                      ? SimaiHitErrorBarPosition.hidden
                      : SimaiHitErrorBarPosition.bottom,
                ),
              );
            },
            child: const Text('一键极简'),
          ),
          children: [
            Text(
              '游玩方向',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiGameplayOrientation>(
              items: SimaiGameplayOrientation.values,
              selected: _settings.orientation,
              labelBuilder: (o) => o == SimaiGameplayOrientation.landscape
                  ? '横屏（侧翼布局）'
                  : '竖屏（双屏布局）',
              onSelected: (o) =>
                  _updateSettings(_settings.copyWith(orientation: o)),
            ),
            const SizedBox(height: 12),
            Text(
              '实时误差游标条位置（选「隐藏」或「右上角」时盘面自动扩满）',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiHitErrorBarPosition>(
              items: SimaiHitErrorBarPosition.values,
              selected: _settings.hitErrorBarPosition,
              labelBuilder: (p) => p.label,
              onSelected: (p) =>
                  _updateSettings(_settings.copyWith(hitErrorBarPosition: p)),
            ),
            const SizedBox(height: 12),
            _buildCenterModeDropdown(
              label: '屏幕中央显示',
              value: _settings.centerDisplayMode,
              onChanged: (m) =>
                  _updateSettings(_settings.copyWith(centerDisplayMode: m)),
            ),
            const SizedBox(height: 8),
            _buildCenterModeDropdown(
              label: '右上角信息显示',
              value: _settings.topRightDisplayMode,
              onChanged: (m) =>
                  _updateSettings(_settings.copyWith(topRightDisplayMode: m)),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('显示顶部进度条'),
              value: _settings.showHudProgressBar,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(showHudProgressBar: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('显示曲目信息区'),
              value: _settings.showHudSongInfo,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(showHudSongInfo: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('显示实时战况区'),
              value: _settings.showHudStats,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(showHudStats: v)),
            ),
            const SizedBox(height: 6),
            Text(
              '触摸反馈可视化分级',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiTouchFeedbackLevel>(
              items: SimaiTouchFeedbackLevel.values,
              selected: _settings.touchFeedbackLevel,
              labelBuilder: (level) => level.label,
              onSelected: (level) => _updateSettings(
                _settings.copyWith(touchFeedbackLevel: level),
              ),
            ),
            const SizedBox(height: 6),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('显示按压触点指示器'),
              value: _settings.showTouchIndicators,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(showTouchIndicators: v)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCenterModeDropdown({
    required String label,
    required SimaiGameplayCenterDisplayMode value,
    required ValueChanged<SimaiGameplayCenterDisplayMode> onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        DropdownButtonHideUnderline(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButton<SimaiGameplayCenterDisplayMode>(
              value: value,
              items: [
                for (final mode in SimaiGameplayCenterDisplayMode.values)
                  DropdownMenuItem(value: mode, child: Text(mode.label)),
              ],
              onChanged: (next) {
                if (next != null) onChanged(next);
              },
            ),
          ),
        ),
      ],
    );
  }

  String _tapStyleAsset(SimaiNoteStyle style) => switch (style) {
    SimaiNoteStyle.simple => 'assets/notes/simple/Tap_00.png',
    SimaiNoteStyle.arcade => 'assets/notes/classic/Tap_01.png',
    SimaiNoteStyle.bear => 'assets/notes/bear/Tap_02.png',
    SimaiNoteStyle.bar => 'assets/notes/bar/Tap_03.png',
    SimaiNoteStyle.tapKun => 'assets/notes/tapkun/Tap_04.png',
  };

  Widget _buildVisualCategory(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionCard(
          context,
          title: '音符外观 · STYLE',
          children: [
            Text(
              '镜像 · MIRROR',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiMirrorMode>(
              items: SimaiMirrorMode.values,
              selected: _settings.mirrorMode,
              labelBuilder: (m) => switch (m) {
                SimaiMirrorMode.none => '无',
                SimaiMirrorMode.horizontal => '左右',
                SimaiMirrorMode.vertical => '上下',
                SimaiMirrorMode.full => '全反',
              },
              onSelected: (m) =>
                  _updateSettings(_settings.copyWith(mirrorMode: m)),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '盘面旋转 · ROTATION',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _settings.rotationSteps == 0
                        ? colorScheme.surfaceContainerHighest
                        : colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${_settings.rotationSteps > 0 ? '+' : ''}${_settings.rotationSteps * 45}°',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: _settings.rotationSteps == 0
                          ? colorScheme.onSurfaceVariant
                          : colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            Row(
              children: [
                IconButton(
                  tooltip: '-45°',
                  visualDensity: VisualDensity.compact,
                  onPressed: _settings.rotationSteps <= -4
                      ? null
                      : () => _updateSettings(
                          _settings.copyWith(
                            rotationSteps: _settings.rotationSteps - 1,
                          ),
                        ),
                  icon: const Icon(Icons.remove_rounded),
                ),
                Expanded(
                  child: Slider(
                    value: _settings.rotationSteps.toDouble(),
                    min: -4,
                    max: 4,
                    divisions: 8,
                    onChanged: (v) => _updateSettings(
                      _settings.copyWith(rotationSteps: v.round()),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: '+45°',
                  visualDensity: VisualDensity.compact,
                  onPressed: _settings.rotationSteps >= 4
                      ? null
                      : () => _updateSettings(
                          _settings.copyWith(
                            rotationSteps: _settings.rotationSteps + 1,
                          ),
                        ),
                  icon: const Icon(Icons.add_rounded),
                ),
                if (_settings.rotationSteps != 0)
                  TextButton(
                    onPressed: () =>
                        _updateSettings(_settings.copyWith(rotationSteps: 0)),
                    child: const Text('0°'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '多段滑条箭头风格（FESTiVAL 分段挖点）',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiSlidePathStyle>(
              items: SimaiSlidePathStyle.values,
              selected: _settings.slidePathStyle,
              labelBuilder: (s) => s.shortLabel,
              onSelected: (s) =>
                  _updateSettings(_settings.copyWith(slidePathStyle: s)),
            ),
            const SizedBox(height: 12),
            Text(
              'TAP 样式',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                for (final style in SimaiNoteStyle.tapValues) ...[
                  Expanded(
                    child: _styleSpriteCard(
                      label: style.shortLabel,
                      assetPath: _tapStyleAsset(style),
                      selected: _settings.noteStyle == style,
                      onTap: () => _updateSettings(
                        _settings.copyWith(noteStyle: style),
                      ),
                    ),
                  ),
                  if (style != SimaiNoteStyle.tapValues.last)
                    const SizedBox(width: 6),
                ],
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'HOLD 样式',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (final style in SimaiNoteStyle.holdValues) ...[
                            Expanded(
                              child: _styleSpriteCard(
                                label: style.shortLabel,
                                assetPath: style == SimaiNoteStyle.arcade
                                    ? 'assets/notes/classic/Hold_01.png'
                                    : 'assets/notes/simple/Hold_00.png',
                                selected: _settings.holdStyle == style,
                                onTap: () => _updateSettings(
                                  _settings.copyWith(holdStyle: style),
                                ),
                              ),
                            ),
                            if (style != SimaiNoteStyle.holdValues.last)
                              const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'SLIDE 头部 TAP',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          for (final style in SimaiNoteStyle.slideValues) ...[
                            Expanded(
                              child: _styleSpriteCard(
                                label: style.shortLabel,
                                assetPath: _settings.pinkSlideStar &&
                                        style == SimaiNoteStyle.simple
                                    ? 'assets/notes/simple/Star_Pink_00.png'
                                    : (style == SimaiNoteStyle.arcade
                                          ? 'assets/notes/classic/Star_01.png'
                                          : 'assets/notes/simple/Star_00.png'),
                                selected: _settings.slideStyle == style,
                                onTap: () => _updateSettings(
                                  _settings.copyWith(slideStyle: style),
                                ),
                              ),
                            ),
                            if (style != SimaiNoteStyle.slideValues.last)
                              const SizedBox(width: 6),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _SliderSetting(
              label: '音符大小',
              value: _settings.noteSizeScale,
              min: 0.80,
              max: 1.20,
              divisions: 8,
              valueText: '${(_settings.noteSizeScale * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(noteSizeScale: v)),
            ),
            const SizedBox(height: 4),
            InkWell(
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              onTap: () =>
                  setState(() => _typeScalesExpanded = !_typeScalesExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      '分音符独立缩放',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (_settings.tapScale != 1.0 ||
                        _settings.holdScale != 1.0 ||
                        _settings.touchScale != 1.0 ||
                        _settings.slideScale != 1.0)
                      TextButton(
                        onPressed: () => _updateSettings(
                          _settings.copyWith(
                            tapScale: 1.0,
                            holdScale: 1.0,
                            touchScale: 1.0,
                            slideScale: 1.0,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('重置'),
                      ),
                    Icon(
                      _typeScalesExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: !_typeScalesExpanded
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        _SliderSetting(
                          label: 'TAP 缩放',
                          value: _settings.tapScale,
                          min: NoteMotion.minTypeScale,
                          max: NoteMotion.maxTypeScale,
                          divisions: NoteMotion.typeScaleDivisions,
                          valueText: '${(_settings.tapScale * 100).round()}%',
                          onChanged: (v) =>
                              _updateSettings(_settings.copyWith(tapScale: v)),
                        ),
                        _SliderSetting(
                          label: 'HOLD 缩放',
                          value: _settings.holdScale,
                          min: NoteMotion.minTypeScale,
                          max: NoteMotion.maxTypeScale,
                          divisions: NoteMotion.typeScaleDivisions,
                          valueText: '${(_settings.holdScale * 100).round()}%',
                          onChanged: (v) =>
                              _updateSettings(_settings.copyWith(holdScale: v)),
                        ),
                        _SliderSetting(
                          label: 'TOUCH 缩放',
                          value: _settings.touchScale,
                          min: NoteMotion.minTypeScale,
                          max: NoteMotion.maxTypeScale,
                          divisions: NoteMotion.typeScaleDivisions,
                          valueText: '${(_settings.touchScale * 100).round()}%',
                          onChanged: (v) => _updateSettings(
                            _settings.copyWith(touchScale: v),
                          ),
                        ),
                        _SliderSetting(
                          label: 'SLIDE 缩放',
                          value: _settings.slideScale,
                          min: NoteMotion.minTypeScale,
                          max: NoteMotion.maxTypeScale,
                          divisions: NoteMotion.typeScaleDivisions,
                          valueText: '${(_settings.slideScale * 100).round()}%',
                          onChanged: (v) => _updateSettings(
                            _settings.copyWith(slideScale: v),
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: '判定线与舞台 · STAGE',
          trailing: Text(
            _settings.backgroundMode.label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          children: [
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: SimaiBackgroundMode.values.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (context, index) {
                  final mode = SimaiBackgroundMode.values[index];
                  final selected = mode == _settings.backgroundMode;
                  return ChoiceChip(
                    label: Text(mode.label),
                    selected: selected,
                    onSelected: (_) => _updateSettings(
                      _settings.copyWith(backgroundMode: mode),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 10),
            _SliderSetting(
              label: '盘面大小',
              value: _settings.chartScale,
              min: 0.75,
              max: 0.95,
              divisions: 20,
              valueText: '${(_settings.chartScale * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(chartScale: v)),
            ),
            _SliderSetting(
              label: '盘面垂直微调',
              value: _settings.stageVerticalOffsetRatio,
              min: -0.10,
              max: 0.10,
              divisions: 20,
              valueText:
                  '${_settings.stageVerticalOffsetRatio >= 0 ? '+' : ''}${(_settings.stageVerticalOffsetRatio * 100).round()}%',
              onChanged: (v) => _updateSettings(
                _settings.copyWith(stageVerticalOffsetRatio: v),
              ),
            ),
            _SliderSetting(
              label: '背景透明度（曲绘 / PV）',
              value: _settings.backgroundOpacity,
              min: 0.0,
              max: 1.0,
              divisions: 20,
              valueText: '${(_settings.backgroundOpacity * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(backgroundOpacity: v)),
            ),
            _SliderSetting(
              label: 'SLIDE 滑条轨道透明度',
              value: _settings.slideTrackOpacity,
              min: 0.30,
              max: 1.0,
              divisions: 14,
              valueText: '${(_settings.slideTrackOpacity * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(slideTrackOpacity: v)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: '细节效果',
          children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('星星旋转'),
              value: _settings.rotateSlideStar,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(rotateSlideStar: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('粉色星星头'),
              value: _settings.pinkSlideStar,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(pinkSlideStar: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('绝赞星星使用普通配色'),
              value: _settings.standardBreakSlide,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(standardBreakSlide: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('隐藏 SLIDE 滑条（仅留星星头）'),
              value: _settings.hideSlideTrack,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(hideSlideTrack: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('引导线'),
              value: _settings.showApproachLine,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(showApproachLine: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('高亮保护套 (EX)'),
              value: _settings.highlightExNotes,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(highlightExNotes: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('打击特效'),
              value: _settings.showHitEffects,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(showHitEffects: v)),
            ),
            if (_settings.showHitEffects) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '打击特效样式',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: _segmentedBar<SimaiHitEffectStyle>(
                      items: SimaiHitEffectStyle.values,
                      selected: _settings.hitEffectStyle,
                      labelBuilder: (s) => s.shortLabel,
                      onSelected: (s) => _updateSettings(
                        _settings.copyWith(hitEffectStyle: s),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _styleSpriteCard({
    required String label,
    required String assetPath,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: selected
              ? colorScheme.primaryContainer
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? colorScheme.primary : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              assetPath,
              package: 'simai_flutter',
              width: 30,
              height: 30,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: FontWeight.w600,
                color: selected
                    ? colorScheme.onPrimaryContainer
                    : colorScheme.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAudioCategory(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionCard(
          context,
          title: '音频与判定音效 · SOUND',
          children: [
            _SliderSetting(
              label: '音乐音量 (BGM)',
              value: _settings.musicVolume,
              min: 0.0,
              max: 1.0,
              divisions: 20,
              valueText: '${(_settings.musicVolume * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(musicVolume: v)),
            ),
            _SliderSetting(
              label: '正解音 / 打击音音量',
              value: _settings.hitSoundVolume,
              min: 0.0,
              max: simaiMaxHitSoundVolume,
              divisions: 30,
              valueText: '${(_settings.hitSoundVolume * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(hitSoundVolume: v)),
            ),
            _SliderSetting(
              label: '正解音独立偏移',
              value: _settings.hitSoundOffsetMs.toDouble(),
              min: -200,
              max: 200,
              divisions: 80,
              valueText: _formatSignedMs(_settings.hitSoundOffsetMs),
              onChanged: (v) => _updateSettings(
                _settings.copyWith(hitSoundOffsetMs: v.round()),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('预调度正解音（推荐）'),
              subtitle: const Text('与 BGM 同流混音，零相对延迟'),
              value: _settings.answerSoundEnabled,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(answerSoundEnabled: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('打击音（按击即时发声）'),
              subtitle: const Text('外放或蓝牙可能存在设备缓冲延迟'),
              value: _settings.hitSoundEnabled,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(hitSoundEnabled: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('判定音效（绝赞 / EX / Slide / Touch）'),
              value: _settings.judgementSoundEnabled,
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(judgementSoundEnabled: v)),
            ),
            SimaiJudgementSoundVolumesPanel(
              volumes: _settings.judgementSoundVolumes,
              customSounds: _settings.customJudgementSounds,
              enabled: _settings.judgementSoundEnabled,
              initiallyExpanded: false,
              padding: const EdgeInsets.only(top: 6),
              onVolumeChanged: (kind, volume) => _updateSettings(
                _settings.copyWith(
                  judgementSoundVolumes:
                      _settings.judgementSoundVolumes.withVolume(kind, volume),
                ),
              ),
              onResetAll: () => _updateSettings(
                _settings.copyWith(
                  judgementSoundVolumes: SimaiJudgementSoundVolumes.defaults,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _sectionCard(
          context,
          title: '游玩辅助 · ASSIST',
          children: [
            Text(
              '轨道跳过 · TRACK SKIP',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            for (final row in [
              const [
                SimaiTrackSkipMode.off,
                SimaiTrackSkipMode.s,
                SimaiTrackSkipMode.ss,
                SimaiTrackSkipMode.sss,
                SimaiTrackSkipMode.sssPlus,
              ],
              [
                SimaiTrackSkipMode.fc,
                SimaiTrackSkipMode.ap,
                if (widget.controller.best != null &&
                    widget.controller.preview?.loop == null)
                  SimaiTrackSkipMode.best,
                SimaiTrackSkipMode.life,
              ],
            ]) ...[
              _segmentedBar<SimaiTrackSkipMode>(
                items: row,
                selected: _settings.trackSkipMode == SimaiTrackSkipMode.best &&
                        (widget.controller.best == null ||
                            widget.controller.preview?.loop != null)
                    ? SimaiTrackSkipMode.off
                    : _settings.trackSkipMode,
                labelBuilder: (m) => m.label,
                onSelected: (m) =>
                    _updateSettings(_settings.copyWith(trackSkipMode: m)),
              ),
              const SizedBox(height: 6),
            ],
            if (_settings.trackSkipMode == SimaiTrackSkipMode.best &&
                widget.controller.best != null &&
                widget.controller.preview?.loop == null)
              Text('BEST  ${widget.controller.best!.toStringAsFixed(4)}%'),
            if (!(_settings.trackSkipMode == SimaiTrackSkipMode.off ||
                    (_settings.trackSkipMode == SimaiTrackSkipMode.best &&
                        (widget.controller.best == null ||
                            widget.controller.preview?.loop != null))) &&
                widget.controller.actionLabel != null) ...[
              const SizedBox(height: 8),
              Text(
                widget.controller.targetLabel!(context),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              _segmentedBar<SimaiFailureAction>(
                items: SimaiFailureAction.values,
                selected: _settings.failureAction,
                labelBuilder: (action) =>
                    widget.controller.actionLabel!(context, action),
                onSelected: (action) =>
                    _updateSettings(_settings.copyWith(failureAction: action)),
              ),
            ],
            if (_settings.trackSkipMode == SimaiTrackSkipMode.life) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Expanded(child: Text('LIFE 容错数量（Great/Good/Miss 扣 1）')),
                  IconButton(
                    onPressed: _settings.trackSkipLife > 1
                        ? () => _updateSettings(
                            _settings.copyWith(
                              trackSkipLife: _settings.trackSkipLife - 1,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  Text(
                    '${_settings.trackSkipLife}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  IconButton(
                    onPressed: _settings.trackSkipLife < 99
                        ? () => _updateSettings(
                            _settings.copyWith(
                              trackSkipLife: _settings.trackSkipLife + 1,
                            ),
                          )
                        : null,
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              '开局 / 恢复倒计时',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<int>(
              items: const [1, 3, 5],
              selected: _settings.countdownSeconds,
              labelBuilder: (s) => '$s 秒',
              onSelected: (s) =>
                  _updateSettings(_settings.copyWith(countdownSeconds: s)),
            ),
            const SizedBox(height: 12),
            Text(
              '暂停键防误触方式',
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            _segmentedBar<SimaiPauseTriggerMode>(
              items: SimaiPauseTriggerMode.values,
              selected: _settings.pauseTriggerMode,
              labelBuilder: (m) => m.label,
              onSelected: (m) =>
                  _updateSettings(_settings.copyWith(pauseTriggerMode: m)),
            ),
            const SizedBox(height: 10),
            _SliderSetting(
              label: '滑星触控灵敏度（接触圆大小）',
              value: _settings.contactRadiusScale,
              min: 0.8,
              max: 1.6,
              divisions: 16,
              valueText: '${(_settings.contactRadiusScale * 100).round()}%',
              onChanged: (v) =>
                  _updateSettings(_settings.copyWith(contactRadiusScale: v)),
            ),
            InkWell(
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              borderRadius: BorderRadius.circular(10),
              onTap: () =>
                  setState(() => _touchZonesExpanded = !_touchZonesExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Text(
                      '五区独立触摸半径补偿 (A–E)',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    if (!_settings.touchZoneRadiusOffsets.isZero)
                      TextButton(
                        onPressed: () => _updateSettings(
                          _settings.copyWith(
                            touchZoneRadiusOffsets:
                                SimaiTouchZoneRadiusOffsets.zero,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text('重置'),
                      ),
                    Icon(
                      _touchZonesExpanded
                          ? Icons.expand_less_rounded
                          : Icons.expand_more_rounded,
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 180),
              alignment: Alignment.topCenter,
              child: !_touchZonesExpanded
                  ? const SizedBox.shrink()
                  : Column(
                      children: [
                        for (final entry in [
                          (
                            'A 区（外环按键内）',
                            _settings.touchZoneRadiusOffsets.a,
                            (double v) => _settings.touchZoneRadiusOffsets
                                .copyWith(a: v),
                          ),
                          (
                            'B 区（内环）',
                            _settings.touchZoneRadiusOffsets.b,
                            (double v) => _settings.touchZoneRadiusOffsets
                                .copyWith(b: v),
                          ),
                          (
                            'C 区（中心圆）',
                            _settings.touchZoneRadiusOffsets.c,
                            (double v) => _settings.touchZoneRadiusOffsets
                                .copyWith(c: v),
                          ),
                          (
                            'D 区（外键接缝）',
                            _settings.touchZoneRadiusOffsets.d,
                            (double v) => _settings.touchZoneRadiusOffsets
                                .copyWith(d: v),
                          ),
                          (
                            'E 区（内环接缝）',
                            _settings.touchZoneRadiusOffsets.e,
                            (double v) => _settings.touchZoneRadiusOffsets
                                .copyWith(e: v),
                          ),
                        ])
                          _SliderSetting(
                            label: entry.$1,
                            value: entry.$2,
                            min: SimaiTouchZoneRadiusOffsets.minOffset,
                            max: SimaiTouchZoneRadiusOffsets.maxOffset,
                            divisions: SimaiTouchZoneRadiusOffsets.divisions,
                            valueText:
                                '${entry.$2 >= 0 ? '+' : ''}${(entry.$2 * 100).round()}%',
                            onChanged: (v) => _updateSettings(
                              _settings.copyWith(
                                touchZoneRadiusOffsets: entry.$3(v),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        leading: widget.onBack != null
            ? IconButton(
                onPressed: widget.onBack,
                icon: const Icon(Icons.arrow_back),
              )
            : null,
        title: Text('谱面游玩', style: TextStyle(color: colorScheme.onSurface)),
        actions: [
          IconButton(
            tooltip: '恢复默认设置',
            onPressed: _resetDefaults,
            icon: const Icon(Icons.restart_alt),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                _buildHeroCard(context),
                const SizedBox(height: 12),
                _segmentedBar<_SetupCategory>(
                  items: _SetupCategory.values,
                  selected: _category,
                  labelBuilder: (c) => c.label,
                  onSelected: (c) => setState(() => _category = c),
                ),
                const SizedBox(height: 12),
                switch (_category) {
                  _SetupCategory.speed => _buildSpeedCategory(context),
                  _SetupCategory.judge => _buildJudgeCategory(context),
                  _SetupCategory.visual => _buildVisualCategory(context),
                  _SetupCategory.audio => _buildAudioCategory(context),
                },
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                  onPressed: () => widget.onStart(_settings),
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: const Text('出发咯~'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SimaiGameplayPage extends StatefulWidget {
  const SimaiGameplayPage({
    super.key,
    required this.controller,
    required this.onCompleted,
    this.onTrackSkipped,
    this.onRestart,
    this.onExit,
    this.onEnterGameplay,
    this.onExitGameplay,
  });

  final SimaiGameplayController controller;
  final ValueChanged<SimaiGameplayResult> onCompleted;
  final ValueChanged<SimaiGameplayResult>? onTrackSkipped;
  final VoidCallback? onRestart;
  final VoidCallback? onExit;
  final Future<void> Function()? onEnterGameplay;
  final Future<void> Function()? onExitGameplay;

  @override
  State<SimaiGameplayPage> createState() => _SimaiGameplayPageState();
}

class _SimaiGameplayPageState extends State<SimaiGameplayPage>
    with WidgetsBindingObserver {
  static const _countdownOverlay = 'countdown';
  static const _pauseOverlay = 'pause';

  late final FocusNode _gameFocusNode = FocusNode(
    canRequestFocus: false,
    skipTraversal: true,
  );
  final ValueNotifier<int> _countdownNotifier = ValueNotifier<int>(3);
  final ValueNotifier<int> _hudTickNotifier = ValueNotifier<int>(0);
  final ValueNotifier<String?> _pauseHintNotifier = ValueNotifier<String?>(
    null,
  );
  late final SimaiGameplaySession _session;
  late final SimaiGame _game;
  Timer? _countdownTimer;
  Timer? _hudAndSkipTimer;
  Timer? _pauseHintTimer;
  DateTime? _lastPauseTapAt;
  bool _ready = false;
  bool _paused = false;
  bool _completed = false;
  bool _mobileImmersive = false;
  bool _gameplayHooksEntered = false;
  bool _disposed = false;
  Object? _loadError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _session = widget.controller.startSession();
    final settings = _session.settings;
    _countdownNotifier.value = settings.countdownSeconds;
    _game =
        SimaiGame(
            chart: _session.chart,
            gameplaySession: _session,
            isPlaying: false,
            ringApproachTime: settings.approachTime,
            touchApproachTime: settings.touchApproachTime,
            slideDisplayTiming: settings.slideDisplayTiming,
            playbackRate: settings.playbackRate,
            musicVolume:
                (settings.musicVolume +
                        (widget.controller.preview?.chartVolumeDelta ?? 0))
                    .clamp(0.0, 1.0)
                    .toDouble(),
            hitSoundOffset: settings.hitSoundOffsetMs / 1000.0,
            hitSoundVolume: settings.hitSoundVolume,
            hitSoundEnabled: settings.hitSoundEnabled,
            gameplayAnswerSoundEnabled: settings.answerSoundEnabled,
            judgementSoundEnabled: settings.judgementSoundEnabled,
            judgementSoundVolumes: settings.judgementSoundVolumes,
            customJudgementSounds: settings.customJudgementSounds,
            customHitSoundPath: settings.customHitSoundPath,
            gameplayContactRadiusScale: settings.contactRadiusScale,
            backgroundMode: settings.backgroundMode,
            backgroundOpacity: settings.backgroundOpacity,
            mirrorMode: settings.mirrorMode,
            rotationSteps: settings.rotationSteps,
            slidePathStyle: settings.slidePathStyle,
            noteAppearRate: settings.noteAppearRate,
            tapScale: settings.tapScale,
            holdScale: settings.holdScale,
            touchScale: settings.touchScale,
            slideScale: settings.slideScale,
            displayBreakScore: settings.displayBreakScore,
            noteStyle: settings.noteStyle,
            holdStyle: settings.holdStyle,
            slideStyle: settings.slideStyle,
            customNoteSkin: settings.customNoteSkin,
            rotateSlideStar: settings.rotateSlideStar,
            pinkSlideStar: settings.pinkSlideStar,
            standardBreakSlide: settings.standardBreakSlide,
            hideSlideTrack: settings.hideSlideTrack,
            highlightExNotes: settings.highlightExNotes,
            showApproachLine: settings.showApproachLine,
            showHitEffects: settings.showHitEffects,
            hitEffectStyle: settings.hitEffectStyle,
            showGameplayInputPartitions: settings.showInputPartitions,
            gameplayTouchFeedbackLevel: settings.touchFeedbackLevel,
            gameplayTouchZoneRadiusOffsets: settings.touchZoneRadiusOffsets,
            showGameplayTouchIndicators: settings.showTouchIndicators,
            showAchievementRate: false,
            showCornerInfo: false,
            showFps: false,
            chartRadiusRatio: settings.chartScale,
            noteSizeScale: settings.noteSizeScale,
            stageVerticalOffsetRatio: settings.stageVerticalOffsetRatio,
            slideTrackOpacity: settings.slideTrackOpacity,
            isPortraitGameplay:
                settings.orientation == SimaiGameplayOrientation.portrait,
            hitErrorBarPosition: settings.hitErrorBarPosition,
            initialChartTime: widget.controller.initialChartTime,
            offset:
                widget.controller.initialChartTime +
                (settings.musicOffsetMs +
                        (widget.controller.preview?.chartOffsetMs ?? 0)) /
                    1000.0,
            audioAsset: widget.controller.audioAsset,
            audioFilePath: widget.controller.audioFilePath,
            backgroundImageProvider: widget.controller.backgroundImageProvider,
            onGameplayCompleted: _handleCompleted,
          )
          ..noteMask = widget.controller.preview?.noteMask ?? SimaiNoteMask.none
          ..hideSlideHead =
              !settings.hideSlideTrack &&
              (widget.controller.preview?.hideSlideHead ?? false);
    _hudAndSkipTimer = Timer.periodic(
      const Duration(milliseconds: 120),
      (_) => _onHudAndSkipTick(),
    );
    unawaited(_enterMobileImmersive());
    _game.loaded
        .then((_) async {
          await WidgetsBinding.instance.endOfFrame;
          if (!mounted || _completed || _loadError != null) return;
          final range = widget.controller.preview?.loop;
          if (range != null) {
            final preview = widget.controller.preview!;
            final entry = preview.leadIn
                ? preview.loopEntry
                : range.start - max(1.0, _game.ringApproachTime);
            await _game.seek(max(0.0, entry));
            if (!mounted || _completed) return;
          }
          setState(() => _ready = true);
          _startCountdown();
        })
        .catchError((Object error, StackTrace stackTrace) {
          if (!mounted) return;
          setState(() => _loadError = error);
          unawaited(_exitMobileImmersive());
        });
  }

  void _onHudAndSkipTick() {
    if (!mounted || !_ready || _paused || _completed) return;
    _hudTickNotifier.value++;
    if (!_game.isPlaying) return;
    final range = widget.controller.preview?.loop;
    if (range != null &&
        _game.chartTime >= max(range.end, _session.contentEndTime + .15)) {
      _checkTrackSkip();
      if (_completed) return;
      widget.controller.practiceRounds++;
      unawaited(_handleRestart());
      return;
    }
    _checkTrackSkip();
  }

  void _checkTrackSkip() {
    final settings = _session.settings;
    final mode = settings.trackSkipMode;
    if (mode == SimaiTrackSkipMode.off || _completed) return;
    final lostCount =
        _session.gradeCount(SimaiJudgeGrade.great) +
        _session.gradeCount(SimaiJudgeGrade.good) +
        _session.gradeCount(SimaiJudgeGrade.miss);
    final best = widget.controller.best;
    final bool shouldSkip = switch (mode) {
      SimaiTrackSkipMode.off => false,
      SimaiTrackSkipMode.s => _session.achievement101Remaining < 97.0,
      SimaiTrackSkipMode.ss => _session.achievement101Remaining < 99.0,
      SimaiTrackSkipMode.sss => _session.achievement101Remaining < 100.0,
      SimaiTrackSkipMode.sssPlus =>
        _session.maxAchievement >= 100.5 &&
            _session.achievement101Remaining < 100.5,
      SimaiTrackSkipMode.fc => _session.gradeCount(SimaiJudgeGrade.miss) > 0,
      SimaiTrackSkipMode.best =>
        widget.controller.preview?.loop == null &&
            best != null &&
            best <= _session.maxAchievement &&
            _session.achievement101Remaining < best,
      SimaiTrackSkipMode.ap => lostCount > 0,
      SimaiTrackSkipMode.life => lostCount >= settings.trackSkipLife,
    };
    if (!shouldSkip || _session.committedCount == 0) return;
    if (settings.failureAction == SimaiFailureAction.retry) {
      unawaited(_handleRestart());
    } else if (settings.failureAction == SimaiFailureAction.practice &&
        widget.controller.preview != null) {
      widget.controller.failedAt = _game.chartTime;
      unawaited(_returnToPractice());
    } else {
      unawaited(_triggerTrackSkip());
    }
  }

  Future<void> _returnToPractice() async {
    if (_completed) return;
    _completed = true;
    _countdownTimer?.cancel();
    _hudAndSkipTimer?.cancel();
    _game.setPlaying(false);
    _game.clearGameplayPointers();
    widget.controller.abandonSession(_session);
    await _exitMobileImmersive();
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _triggerTrackSkip() async {
    if (_completed) return;
    _completed = true;
    _countdownTimer?.cancel();
    _hudAndSkipTimer?.cancel();
    _game.setPlaying(false);
    _game.clearGameplayPointers();
    widget.controller.completeSession(_session);
    final result = widget.controller.lastResult ?? _session.buildResult();
    await _exitMobileImmersive();
    if (!mounted) return;
    final cb = widget.onTrackSkipped;
    if (cb != null) {
      cb(result);
    } else {
      widget.onCompleted(result);
    }
  }

  bool get _shouldAbortGameplayImmersive =>
      _disposed || !mounted || _completed || _loadError != null;

  Future<void> _enterMobileImmersive() async {
    if (_shouldAbortGameplayImmersive) {
      await _exitMobileImmersive();
      return;
    }
    final isMobile =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
    if (isMobile) {
      _mobileImmersive = true;
      try {
        await FullScreenUtils.enterFullScreen(
          requestLandscape:
              _session.settings.orientation ==
              SimaiGameplayOrientation.landscape,
        );
      } catch (e) {
        debugPrint('进入游玩全屏失败: $e');
      }
    }
    if (_shouldAbortGameplayImmersive) {
      if (isMobile) _mobileImmersive = true;
      await _exitMobileImmersive();
      return;
    }
    if (!_gameplayHooksEntered) {
      _gameplayHooksEntered = true;
      try {
        await widget.onEnterGameplay?.call();
      } catch (e) {
        debugPrint('onEnterGameplay 执行失败: $e');
      }
      if (_shouldAbortGameplayImmersive) {
        _gameplayHooksEntered = true;
        if (isMobile) _mobileImmersive = true;
        await _exitMobileImmersive();
      }
    }
  }

  Future<void> _exitMobileImmersive() async {
    final shouldExitFullScreen = _mobileImmersive;
    final shouldExitHooks = _gameplayHooksEntered;
    if (!shouldExitFullScreen && !shouldExitHooks) return;
    _mobileImmersive = false;
    _gameplayHooksEntered = false;
    if (shouldExitFullScreen) {
      try {
        await FullScreenUtils.exitFullScreen();
      } catch (e) {
        debugPrint('退出游玩全屏失败: $e');
      }
    }
    if (shouldExitHooks) {
      try {
        await widget.onExitGameplay?.call();
      } catch (e) {
        debugPrint('onExitGameplay 执行失败: $e');
      }
    }
  }

  void _startCountdown() {
    if (!_ready || _completed) return;
    _countdownTimer?.cancel();
    _countdownNotifier.value = _session.settings.countdownSeconds;
    _game.overlays.remove(_pauseOverlay);
    _game.overlays.add(_countdownOverlay);
    if (_paused) {
      setState(() => _paused = false);
    }
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _completed) {
        timer.cancel();
        return;
      }
      final current = _countdownNotifier.value;
      if (current > 1) {
        _countdownNotifier.value = current - 1;
      } else {
        timer.cancel();
        _game.overlays.remove(_countdownOverlay);
        _game.setPlaying(true);
      }
    });
  }

  void _pause() {
    if (!_ready || _paused || _completed) return;
    _countdownTimer?.cancel();
    _game.setPlaying(false);
    _game.clearGameplayPointers();
    _game.overlays.remove(_countdownOverlay);
    _game.overlays.add(_pauseOverlay);
    setState(() => _paused = true);
  }

  void _showPauseHint(String text) {
    _pauseHintNotifier.value = text;
    _pauseHintTimer?.cancel();
    _pauseHintTimer = Timer(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      _pauseHintNotifier.value = null;
    });
  }

  void _onPauseButtonTap() {
    if (!_ready || _paused || _completed) return;
    switch (_session.settings.pauseTriggerMode) {
      case SimaiPauseTriggerMode.singleTap:
        _pause();
      case SimaiPauseTriggerMode.doubleTap:
        final now = DateTime.now();
        final prev = _lastPauseTapAt;
        if (prev != null &&
            now.difference(prev) < const Duration(milliseconds: 450)) {
          _lastPauseTapAt = null;
          _pauseHintNotifier.value = null;
          _pause();
        } else {
          _lastPauseTapAt = now;
          _showPauseHint('再按一次暂停');
        }
      case SimaiPauseTriggerMode.longPress:
        _showPauseHint('长按暂停');
    }
  }

  void _onPauseButtonLongPress() {
    if (!_ready || _paused || _completed) return;
    if (_session.settings.pauseTriggerMode == SimaiPauseTriggerMode.longPress) {
      _pauseHintNotifier.value = null;
      _pause();
    }
  }

  Future<void> _handleCompleted(SimaiGameplayResult result) async {
    if (_completed) return;
    _checkTrackSkip();
    if (_completed) return;
    if (widget.controller.preview?.loop != null) {
      widget.controller.practiceRounds++;
      return _handleRestart();
    }
    _completed = true;
    _countdownTimer?.cancel();
    _hudAndSkipTimer?.cancel();
    widget.controller.completeSession(_session);
    await _exitMobileImmersive();
    if (!mounted) return;
    widget.onCompleted(result);
  }

  Future<void> _requestExit() async {
    if (_completed) return;
    _pause();
    final shouldExit = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('退出游玩？'),
        content: const Text('本次成绩不会保存。'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('继续'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('退出'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (shouldExit == true) {
      _completed = true;
      _hudAndSkipTimer?.cancel();
      widget.controller.abandonSession(_session);
      await _exitMobileImmersive();
      if (!mounted) return;
      final callback = widget.onExit;
      if (callback != null) {
        callback();
      } else {
        Navigator.of(context).maybePop<void>();
      }
    } else {
      _startCountdown();
    }
  }

  Future<void> _handleRestart() async {
    if (_completed) return;
    _game.setPlaying(false);
    _game.clearGameplayPointers();
    _completed = true;
    _countdownTimer?.cancel();
    _hudAndSkipTimer?.cancel();
    widget.controller.abandonSession(_session);
    await _exitMobileImmersive();
    if (!mounted) return;
    widget.onRestart?.call();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _pause();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _countdownTimer?.cancel();
    _hudAndSkipTimer?.cancel();
    _pauseHintTimer?.cancel();
    _countdownNotifier.dispose();
    _hudTickNotifier.dispose();
    _pauseHintNotifier.dispose();
    _game.onGameplayCompleted = null;
    _game.clearGameplayPointers();
    if (!_completed) widget.controller.abandonSession(_session);
    unawaited(_exitMobileImmersive());
    _gameFocusNode.dispose();
    super.dispose();
  }

  Widget _buildHudOverlay(BuildContext context) {
    final settings = _session.settings;
    final isPortrait =
        settings.orientation == SimaiGameplayOrientation.portrait;
    final startT =
        widget.controller.preview?.loop?.start ??
        widget.controller.initialChartTime;
    final totalSpan = max(1.0, _session.contentEndTime - startT);

    return Positioned.fill(
      child: Stack(
        children: [
          if (settings.showHudProgressBar)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: ValueListenableBuilder<int>(
                  valueListenable: _hudTickNotifier,
                  builder: (context, _, _) {
                    final progress = ((_game.chartTime - startT) / totalSpan)
                        .clamp(0.0, 1.0);
                    return Container(
                      height: 3.5,
                      color: Colors.white.withValues(alpha: 0.10),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: progress,
                        child: Container(
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF4FD8D7),
                                Color(0xFFA78BFA),
                                Color(0xFFF472B6),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          if (!isPortrait) ...[
            if (settings.showHudSongInfo)
              Positioned(
                top: 12,
                left: 14,
                child: IgnorePointer(
                  child: SafeArea(
                    right: false,
                    bottom: false,
                    child: _buildSongInfoChip(compact: false),
                  ),
                ),
              ),
            if (settings.showHudStats)
              Positioned(
                bottom: 14,
                right: 14,
                child: IgnorePointer(
                  child: SafeArea(
                    left: false,
                    top: false,
                    child: ValueListenableBuilder<int>(
                      valueListenable: _hudTickNotifier,
                      builder: (context, _, _) => _buildStatsCard(),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 10,
              right: 12,
              child: SafeArea(
                left: false,
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildPauseButton(),
                    if (settings.hitErrorBarPosition ==
                        SimaiHitErrorBarPosition.topRight) ...[
                      const SizedBox(height: 6),
                      IgnorePointer(
                        child: SimaiHitErrorBar(
                          session: _session,
                          compact: true,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ] else ...[
            Positioned(
              top: 12,
              left: 12,
              right: 12,
              child: SafeArea(
                bottom: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: IgnorePointer(
                            child: settings.showHudSongInfo
                                ? _buildSongInfoChip(compact: true)
                                : const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            _buildPauseButton(),
                            if (settings.hitErrorBarPosition ==
                                SimaiHitErrorBarPosition.topRight) ...[
                              const SizedBox(height: 6),
                              IgnorePointer(
                                child: SimaiHitErrorBar(
                                  session: _session,
                                  compact: true,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    if (settings.showHudStats) ...[
                      const SizedBox(height: 8),
                      IgnorePointer(
                        child: ValueListenableBuilder<int>(
                          valueListenable: _hudTickNotifier,
                          builder: (context, _, _) => _buildPortraitStatsStrip(),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
          if (settings.hitErrorBarPosition == SimaiHitErrorBarPosition.bottom)
            Positioned(
              bottom: 3,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: SimaiHitErrorBar(session: _session, compact: false),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSongInfoChip({required bool compact}) {
    final ctrl = widget.controller;
    final bgProvider = ctrl.backgroundImageProvider;
    final startT = ctrl.preview?.loop?.start ?? ctrl.initialChartTime;
    final totalSec = max(0.0, _session.contentEndTime - startT);

    return Container(
      constraints: BoxConstraints(maxWidth: compact ? 220 : 200),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(9),
              color: Colors.white.withValues(alpha: 0.14),
            ),
            clipBehavior: Clip.antiAlias,
            child: bgProvider != null
                ? Image(image: bgProvider, fit: BoxFit.cover)
                : const Icon(Icons.music_note, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  ctrl.title ?? '谱面游玩',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                ValueListenableBuilder<int>(
                  valueListenable: _hudTickNotifier,
                  builder: (context, _, _) {
                    final curSec = max(0.0, _game.chartTime - startT);
                    return Text(
                      '${_formatDurationText(curSec)} / ${_formatDurationText(totalSec)}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 10.5,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsCard() {
    final cp = _session.gradeCount(SimaiJudgeGrade.criticalPerfect);
    final pf = _session.gradeCount(SimaiJudgeGrade.perfect);
    final gr = _session.gradeCount(SimaiJudgeGrade.great);
    final gd = _session.gradeCount(SimaiJudgeGrade.good);
    final ms = _session.gradeCount(SimaiJudgeGrade.miss);
    final dxStar = formatSimaiDxStarBonus(
      _session.remainingDxScore,
      _session.totalDxScore,
    );

    Widget statPair(String lbl, String val, Color c) => Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          lbl,
          style: TextStyle(color: c, fontSize: 11, fontWeight: FontWeight.w700),
        ),
        Text(
          val,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );

    return Container(
      width: 158,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'DX',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                dxStar,
                style: const TextStyle(
                  color: Color(0xFFFCD34D),
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: statPair('CP', '$cp', const Color(0xFFFCD34D))),
              const SizedBox(width: 8),
              Expanded(child: statPair('P', '$pf', const Color(0xFFFACC15))),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(child: statPair('GR', '$gr', const Color(0xFFF472B6))),
              const SizedBox(width: 8),
              Expanded(child: statPair('GD', '$gd', const Color(0xFF4ADE80))),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(child: statPair('MS', '$ms', const Color(0xFF94A3B8))),
              const SizedBox(width: 8),
              Expanded(
                child: statPair(
                  'F/L',
                  '${_session.fastCount}/${_session.lateCount}',
                  const Color(0xFF7DD3FC),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitStatsStrip() {
    final cp = _session.gradeCount(SimaiJudgeGrade.criticalPerfect);
    final pf = _session.gradeCount(SimaiJudgeGrade.perfect);
    final gr = _session.gradeCount(SimaiJudgeGrade.great);
    final dxStar = formatSimaiDxStarBonus(
      _session.remainingDxScore,
      _session.totalDxScore,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            dxStar,
            style: const TextStyle(
              color: Color(0xFFFCD34D),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'CP $cp',
            style: const TextStyle(
              color: Color(0xFFFCD34D),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'P $pf',
            style: const TextStyle(
              color: Color(0xFFFACC15),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'GR $gr',
            style: const TextStyle(
              color: Color(0xFFF472B6),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            'F/L ${_session.fastCount}·${_session.lateCount}',
            style: const TextStyle(
              color: Color(0xFF7DD3FC),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPauseButton() {
    final mode = _session.settings.pauseTriggerMode;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _ready && !_paused ? _onPauseButtonTap : null,
      onLongPress: _ready && !_paused ? _onPauseButtonLongPress : null,
      child: ValueListenableBuilder<String?>(
        valueListenable: _pauseHintNotifier,
        builder: (context, hint, _) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.pause_rounded, color: Colors.white, size: 16),
              const SizedBox(width: 4),
              Text(
                hint ?? mode.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_loadError != null) {
      return Scaffold(
        backgroundColor: theme.colorScheme.surface,
        appBar: AppBar(
          backgroundColor: theme.colorScheme.surface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48),
                const SizedBox(height: 12),
                Text('游玩资源加载失败：$_loadError'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed:
                      widget.onExit ?? () => Navigator.of(context).maybePop(),
                  child: const Text('返回'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_requestExit());
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            Positioned.fill(
              child: Listener(
                key: const ValueKey('simai_gameplay_input_surface'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: (event) {
                  if (event.kind == PointerDeviceKind.mouse &&
                      event.buttons != kPrimaryMouseButton) {
                    return;
                  }
                  _game.handleGameplayPointerDown(
                    pointerId: event.pointer,
                    position: event.localPosition,
                    eventTimestamp: event.timeStamp,
                  );
                },
                onPointerMove: (event) => _game.handleGameplayPointerMove(
                  pointerId: event.pointer,
                  position: event.localPosition,
                  eventTimestamp: event.timeStamp,
                ),
                onPointerUp: (event) => _game.handleGameplayPointerUp(
                  pointerId: event.pointer,
                  eventTimestamp: event.timeStamp,
                ),
                onPointerCancel: (event) => _game.handleGameplayPointerUp(
                  pointerId: event.pointer,
                  eventTimestamp: event.timeStamp,
                ),
                child: GameWidget<SimaiGame>(
                  game: _game,
                  focusNode: _gameFocusNode,
                  autofocus: false,
                  loadingBuilder: (context) {
                    final colorScheme = Theme.of(context).colorScheme;
                    return ColoredBox(
                      color: colorScheme.surface,
                      child: const Center(
                        child: SimaiExpressiveLoadingIndicator.contained(
                          size: 48,
                        ),
                      ),
                    );
                  },
                  overlayBuilderMap: {
                    _countdownOverlay: (context, game) => _CountdownOverlay(
                      countdownListenable: _countdownNotifier,
                      title: widget.controller.title,
                      difficultyLabel: widget.controller.difficultyLabel,
                      difficultyColor: widget.controller.difficultyColor,
                      settings: _session.settings,
                    ),
                    _pauseOverlay: (context, game) => _PauseOverlay(
                      title: widget.controller.title,
                      difficultyLabel: widget.controller.difficultyLabel,
                      difficultyColor: widget.controller.difficultyColor,
                      achievement: _session.achievement,
                      progress:
                          ((_game.chartTime -
                                      widget.controller.initialChartTime) /
                                  max(
                                    1.0,
                                    _session.contentEndTime -
                                        widget.controller.initialChartTime,
                                  ))
                              .clamp(0.0, 1.0),
                      initialBackgroundOpacity: _game.backgroundOpacity,
                      initialMusicVolume: _game.musicVolume,
                      onBackgroundOpacityChanged: (v) {
                        _game.setBackgroundOpacity(v);
                        widget.controller.updateSettings(
                          widget.controller.settings.copyWith(
                            backgroundOpacity: v,
                          ),
                        );
                      },
                      onMusicVolumeChanged: (v) {
                        unawaited(_game.setMusicVolume(v));
                        widget.controller.updateSettings(
                          widget.controller.settings.copyWith(musicVolume: v),
                        );
                      },
                      onResume: _startCountdown,
                      onRestart: widget.onRestart != null
                          ? () => unawaited(_handleRestart())
                          : null,
                      onExit: _requestExit,
                    ),
                  },
                ),
              ),
            ),
            if (_ready && !_paused) _buildHudOverlay(context),
          ],
        ),
      ),
    );
  }
}

class SimaiGameplayResultPage extends StatefulWidget {
  const SimaiGameplayResultPage({
    super.key,
    required this.result,
    this.title,
    this.controller,
    this.trackSkipped = false,
    this.onRetry,
    this.onAdjustSettings,
    this.onExit,
  });

  final SimaiGameplayResult result;
  final String? title;
  final SimaiGameplayController? controller;
  final bool trackSkipped;
  final VoidCallback? onRetry;
  final VoidCallback? onAdjustSettings;
  final VoidCallback? onExit;

  @override
  State<SimaiGameplayResultPage> createState() =>
      _SimaiGameplayResultPageState();
}

class _SimaiGameplayResultPageState extends State<SimaiGameplayResultPage> {
  bool _offsetApplied = false;
  int? _appliedOffsetMs;

  static String _rankForAchievement(double achv) {
    if (achv >= 100.5) return 'SSS+';
    if (achv >= 100.0) return 'SSS';
    if (achv >= 99.5) return 'SS+';
    if (achv >= 99.0) return 'SS';
    if (achv >= 98.0) return 'S+';
    if (achv >= 97.0) return 'S';
    if (achv >= 94.0) return 'AAA';
    if (achv >= 90.0) return 'AA';
    if (achv >= 80.0) return 'A';
    if (achv >= 75.0) return 'BBB';
    if (achv >= 70.0) return 'BB';
    if (achv >= 60.0) return 'B';
    if (achv >= 50.0) return 'C';
    return 'D';
  }

  String _clearLabel(SimaiGameplayClearType type) {
    if (widget.trackSkipped) return 'TRACK SKIP';
    return switch (type) {
      SimaiGameplayClearType.allPerfectPlus => 'ALL PERFECT+',
      SimaiGameplayClearType.allPerfect => 'ALL PERFECT',
      SimaiGameplayClearType.fullComboPlus => 'FULL COMBO+',
      SimaiGameplayClearType.fullCombo => 'FULL COMBO',
      SimaiGameplayClearType.clear => 'CLEAR',
      SimaiGameplayClearType.failed => 'TRACK FAILED',
    };
  }

  Widget _buildHeroCard(BuildContext context, SimaiGameplayResult result) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final achv = result.achievement;
    final rank = _rankForAchievement(achv);
    final isSss = achv >= 100.0;
    final clearText = _clearLabel(result.clearType);
    final isPracticeRate = (result.settings.playbackRate - 1.0).abs() > 0.01;
    final dxStar = formatSimaiDxStarBonus(result.dxScore, result.totalDxScore);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isSss
                      ? const Color(0x33F59E0B)
                      : colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isSss
                        ? const Color(0x88F59E0B)
                        : colorScheme.primary,
                  ),
                ),
                child: Text(
                  rank,
                  style: TextStyle(
                    color: isSss
                        ? const Color(0xFFD97706)
                        : colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w900,
                    fontSize: 13,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  clearText,
                  style: TextStyle(
                    color: colorScheme.onSecondaryContainer,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              if (isPracticeRate)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '练习倍速 ${result.settings.playbackRate.toStringAsFixed(2)}x',
                    style: TextStyle(
                      color: colorScheme.onTertiaryContainer,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              for (final badge in [
                if (result.settings.randomMode != SimaiGameplayRandomMode.off)
                  result.settings.randomMode.label,
                if (result.settings.judgeStyle != SimaiJudgeStyle.normal)
                  result.settings.judgeStyle.label,
                if (result.settings.modAllEx) 'ALL EX',
                if (result.settings.modAllBreak) 'ALL BREAK',
                if (result.settings.subdivideSlideJudgeGrade) '细分滑条',
              ])
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: colorScheme.outlineVariant),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      color: colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            '${achv.toStringAsFixed(4)}%',
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.w900,
              color: isSss ? const Color(0xFFD97706) : colorScheme.primary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '最大连击 COMBO',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${result.maxCombo} / ${result.totalNoteCount}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DX 分数 · $dxStar',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${result.dxScore} / ${result.totalDxScore}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBreakdownMatrix(
    BuildContext context,
    SimaiGameplayResult result,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final types = const [
      (SimaiGameplayScoringType.tap, 'TAP'),
      (SimaiGameplayScoringType.hold, 'HOLD'),
      (SimaiGameplayScoringType.slide, 'SLIDE'),
      (SimaiGameplayScoringType.touch, 'TOUCH'),
      (SimaiGameplayScoringType.breakNote, 'BREAK'),
    ];
    final grades = const [
      SimaiJudgeGrade.criticalPerfect,
      SimaiJudgeGrade.perfect,
      SimaiJudgeGrade.great,
      SimaiJudgeGrade.good,
      SimaiJudgeGrade.miss,
    ];
    final matrix = <SimaiGameplayScoringType, Map<SimaiJudgeGrade, int>>{
      for (final t in types) t.$1: <SimaiJudgeGrade, int>{},
    };
    for (final rec in result.judgements) {
      final row = matrix[rec.scoringType]!;
      row[rec.grade] = (row[rec.grade] ?? 0) + 1;
    }

    Widget cell(String text, {Color? color, bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: color,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '判定细分矩阵（5 类音符 × 5 档判定）',
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Table(
            columnWidths: const {0: FlexColumnWidth(1.3)},
            children: [
              TableRow(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: colorScheme.outlineVariant),
                  ),
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      '音符',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  cell('CP', color: const Color(0xFFD97706), bold: true),
                  cell('P', bold: true),
                  cell('GR', color: const Color(0xFFDB2777), bold: true),
                  cell('GD', color: const Color(0xFF16A34A), bold: true),
                  cell('MS', color: colorScheme.onSurfaceVariant, bold: true),
                ],
              ),
              for (final t in types)
                TableRow(
                  decoration: t.$1 == SimaiGameplayScoringType.breakNote
                      ? null
                      : BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.45,
                              ),
                            ),
                          ),
                        ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        t.$2,
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    for (final g in grades)
                      cell('${matrix[t.$1]![g] ?? 0}'),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOffsetDistributionCard(
    BuildContext context,
    SimaiGameplayResult result,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final manualSamples = result.judgements
        .where(
          (r) =>
              !r.isAuto &&
              r.grade != SimaiJudgeGrade.miss &&
              !r.isGroupAssisted,
        )
        .map((r) => r.offsetSeconds * 1000.0)
        .toList();

    final controller = widget.controller;
    final canCalibrate = controller != null && manualSamples.length >= 5;
    double meanMs = 0.0;
    double stdMs = 0.0;
    const bucketCount = 9;
    final buckets = List<int>.filled(bucketCount, 0);
    if (manualSamples.isNotEmpty) {
      meanMs = manualSamples.reduce((a, b) => a + b) / manualSamples.length;
      double varianceSum = 0.0;
      for (final ms in manualSamples) {
        final d = ms - meanMs;
        varianceSum += d * d;
        final clamped = ms.clamp(-150.0, 149.99);
        final idx = ((clamped + 150.0) / 300.0 * bucketCount)
            .floor()
            .clamp(0, bucketCount - 1);
        buckets[idx]++;
      }
      stdMs = sqrt(varianceSum / manualSamples.length);
    }
    final maxBucket = max(1, buckets.reduce(max));
    final currentJudgeOffset = result.settings.judgementOffsetMs;
    final deltaOffsetMs = (-meanMs).round();
    final recommendedOffsetMs = (currentJudgeOffset + deltaOffsetMs).clamp(
      -500,
      500,
    );

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '时机偏移分布（毫秒统计）',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                manualSamples.isEmpty
                    ? '暂无手动样本'
                    : '均值 ${meanMs >= 0 ? '+' : ''}${meanMs.toStringAsFixed(1)} ms · 标准差 ${stdMs.toStringAsFixed(1)}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'FAST',
                        style: TextStyle(
                          color: Color(0xFF0284C7),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${result.fastCount}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'LATE',
                        style: TextStyle(
                          color: Color(0xFFDB2777),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${result.lateCount}',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 76,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (int i = 0; i < bucketCount; i++) ...[
                        Expanded(
                          child: FractionallySizedBox(
                            heightFactor: max(0.08, buckets[i] / maxBucket),
                            alignment: Alignment.bottomCenter,
                            child: Container(
                              decoration: BoxDecoration(
                                color: i == 4
                                    ? const Color(0xFF10B981)
                                    : (i < 4
                                          ? const Color(0xFF0EA5E9)
                                                .withValues(alpha: 0.72)
                                          : const Color(0xFFF43F5E)
                                                .withValues(alpha: 0.72)),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (i != bucketCount - 1) const SizedBox(width: 4),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '-150ms (FAST)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '0ms',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '+150ms (LATE)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (canCalibrate) ...[
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: _offsetApplied
                  ? null
                  : () {
                      controller.updateSettings(
                        controller.settings.copyWith(
                          judgementOffsetMs: recommendedOffsetMs,
                        ),
                      );
                      setState(() {
                        _offsetApplied = true;
                        _appliedOffsetMs = recommendedOffsetMs;
                      });
                    },
              icon: const Icon(Icons.tune),
              label: Text(
                _offsetApplied && _appliedOffsetMs != null
                    ? '已应用偏移 ${_formatSignedMs(_appliedOffsetMs!)}'
                    : '应用推荐判定偏移 ${_formatSignedMs(recommendedOffsetMs)}',
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        title: Text(widget.title ?? '游玩结算'),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
              children: [
                if (result.isAutoAssisted)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.tertiaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      'AUTO ASSIST：${result.autoAssistCount} 个 Note 自动判定',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colorScheme.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                _buildHeroCard(context, result),
                const SizedBox(height: 12),
                _buildBreakdownMatrix(context, result),
                const SizedBox(height: 12),
                _buildOffsetDistributionCard(context, result),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                top: BorderSide(color: colorScheme.outlineVariant),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Builder(
                builder: (context) {
                  // 紧凑水平内边距并按文案字数分配宽度，避免窄屏下 4 字按钮折行。
                  final outlinedStyle = OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  );
                  final filledStyle = FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  );

                  return Row(
                    children: [
                      if (widget.onExit != null)
                        Expanded(
                          flex: 3,
                          child: OutlinedButton(
                            style: outlinedStyle,
                            onPressed: widget.onExit,
                            child: _singleLineButtonLabel('返回'),
                          ),
                        ),
                      if (widget.onExit != null &&
                          widget.onAdjustSettings != null)
                        const SizedBox(width: 8),
                      if (widget.onAdjustSettings != null)
                        Expanded(
                          flex: 4,
                          child: FilledButton.tonal(
                            style: filledStyle,
                            onPressed: widget.onAdjustSettings,
                            child: _singleLineButtonLabel('调整设置'),
                          ),
                        ),
                      if ((widget.onExit != null ||
                              widget.onAdjustSettings != null) &&
                          widget.onRetry != null)
                        const SizedBox(width: 8),
                      if (widget.onRetry != null)
                        Expanded(
                          flex: 4,
                          child: FilledButton(
                            style: filledStyle,
                            onPressed: widget.onRetry,
                            child: _singleLineButtonLabel('再玩一次'),
                          ),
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
}

class _SliderSetting extends StatelessWidget {
  const _SliderSetting({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.valueText,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String valueText;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              valueText,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colorScheme.primary,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _OffsetNudgeRow extends StatelessWidget {
  const _OffsetNudgeRow({
    required this.title,
    required this.subtitle,
    required this.valueLabel,
    required this.deltas,
    required this.onNudge,
    this.onReset,
  });

  final String title;
  final String subtitle;
  final String valueLabel;
  final List<int> deltas;
  final ValueChanged<int> onNudge;
  final VoidCallback? onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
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
                      title,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                valueLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final d in deltas)
                ActionChip(
                  label: Text('${d > 0 ? '+' : ''}$d'),
                  onPressed: () => onNudge(d),
                ),
              if (onReset != null)
                ActionChip(label: const Text('归零'), onPressed: onReset),
            ],
          ),
        ],
      ),
    );
  }
}

/// 120 BPM 音频/触控延迟校准弹窗（含脉冲收缩环 + 12 点采集进度）。
class _LatencyCalibrationDialog extends StatefulWidget {
  const _LatencyCalibrationDialog({
    required this.currentOffsetMs,
    required this.volume,
  });

  final int currentOffsetMs;
  final double volume;

  @override
  State<_LatencyCalibrationDialog> createState() =>
      _LatencyCalibrationDialogState();
}

class _LatencyCalibrationDialogState extends State<_LatencyCalibrationDialog>
    with SingleTickerProviderStateMixin {
  static const String _clickAsset = 'packages/simai_flutter/assets/answer.wav';
  static const int _beatIntervalUs = 500000;
  static const int _minSamples = 8;
  static const int _targetSamples = 12;
  static const int _scheduleLookaheadUs = 120000;

  final Stopwatch _clock = Stopwatch();
  final SimaiGameplayEventClockMapper _clockMapper =
      SimaiGameplayEventClockMapper();
  final List<double> _samplesMs = <double>[];
  final List<SoundHandle> _activeHandles = <SoundHandle>[];
  late final AnimationController _ringAnim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
  );

  AudioSource? _clickSource;
  Timer? _beatTimer;
  Timer? _pulseResetTimer;
  Duration? _engineBaseTime;
  int _clockBaseUs = 0;
  int _nextBeatToSchedule = 1;
  int _lastSampledBeatIndex = -1;
  double? _lastErrorMs;
  bool _loading = true;
  bool _running = false;
  bool _beatPulse = false;
  bool _disposed = false;
  String? _errorText;

  double get _clickVolume =>
      (widget.volume.isFinite && widget.volume > 0.15 ? widget.volume : 0.72)
          .clamp(0.15, simaiMaxHitSoundVolume)
          .toDouble();

  @override
  void initState() {
    super.initState();
    unawaited(_initAudioAndStart());
  }

  Future<void> _initAudioAndStart() async {
    try {
      await ensureSoLoudInitialized(SoLoud.instance);
      final source = await SoLoudSourcePool.acquireAsset(
        _clickAsset,
        SoLoud.instance,
      );
      if (_disposed) {
        unawaited(SoLoudSourcePool.release(source, SoLoud.instance));
        return;
      }
      _clickSource = source;
      if (!mounted) return;
      setState(() => _loading = false);
      _startMetronome();
    } catch (e) {
      if (_disposed || !mounted) return;
      setState(() {
        _loading = false;
        _errorText = '音频初始化失败：$e';
      });
    }
  }

  void _startMetronome() {
    if (_disposed || _clickSource == null) return;
    _stopMetronome();
    _samplesMs.clear();
    _lastErrorMs = null;
    _lastSampledBeatIndex = -1;
    _clockMapper.reset();
    _clock
      ..reset()
      ..start();
    _clockBaseUs = _clock.elapsedMicroseconds;
    try {
      _engineBaseTime = SoLoud.instance.getEngineTime();
    } catch (_) {
      _engineBaseTime = null;
    }
    _nextBeatToSchedule = 1;
    _running = true;
    _ringAnim.repeat();

    _beatTimer = Timer.periodic(const Duration(milliseconds: 20), (_) {
      if (_disposed || !_running) return;
      _tickMetronome();
    });
    _tickMetronome();
    if (mounted) setState(() {});
  }

  void _tickMetronome() {
    final source = _clickSource;
    if (source == null || !SoLoud.instance.isInitialized) return;
    final nowUs = _clock.elapsedMicroseconds;
    final engineBase = _engineBaseTime;
    final lookaheadUs = engineBase != null ? _scheduleLookaheadUs : 0;

    while (_clockBaseUs + _nextBeatToSchedule * _beatIntervalUs <=
        nowUs + lookaheadUs) {
      final beatIndex = _nextBeatToSchedule++;
      final beatClockUs = _clockBaseUs + beatIndex * _beatIntervalUs;
      SoundHandle? handle;
      try {
        if (engineBase != null) {
          final scheduledAt =
              engineBase + Duration(microseconds: beatIndex * _beatIntervalUs);
          handle = SoLoud.instance.playScheduled(
            source,
            scheduledAt,
            volume: _clickVolume,
          );
        } else {
          handle = SoLoud.instance.play(source, volume: _clickVolume);
        }
      } catch (_) {
        try {
          handle = SoLoud.instance.play(source, volume: _clickVolume);
        } catch (_) {
          handle = null;
        }
      }
      if (handle != null && !handle.isError) {
        _activeHandles.add(handle);
        if (_activeHandles.length > 16) {
          _activeHandles.removeRange(0, _activeHandles.length - 16);
        }
      }
      final pulseDelayUs = max(0, beatClockUs - nowUs);
      unawaited(
        Future<void>.delayed(Duration(microseconds: pulseDelayUs), () {
          if (_disposed || !_running || !mounted) return;
          setState(() => _beatPulse = true);
          _pulseResetTimer?.cancel();
          _pulseResetTimer = Timer(const Duration(milliseconds: 110), () {
            if (_disposed || !mounted) return;
            setState(() => _beatPulse = false);
          });
        }),
      );
    }
  }

  void _stopMetronome() {
    _running = false;
    _beatPulse = false;
    _ringAnim.stop();
    _beatTimer?.cancel();
    _beatTimer = null;
    _pulseResetTimer?.cancel();
    _pulseResetTimer = null;
    _clock.stop();
    _stopActiveHandles();
  }

  void _stopActiveHandles() {
    if (_activeHandles.isEmpty || !SoLoud.instance.isInitialized) {
      _activeHandles.clear();
      return;
    }
    for (final handle in _activeHandles) {
      try {
        if (SoLoud.instance.getIsValidVoiceHandle(handle)) {
          unawaited(SoLoud.instance.stop(handle));
        }
      } catch (_) {}
    }
    _activeHandles.clear();
  }

  void _handleTap(Duration eventTimestamp) {
    if (!_running || _samplesMs.length >= _targetSamples) return;
    final mapped = _clockMapper.map(
      eventTimestamp: eventTimestamp,
      receiptTimestamp: _clock.elapsed,
      allowCalibration: true,
    );
    final tapUs = mapped.inMicroseconds;
    final relativeUs = tapUs - _clockBaseUs;
    final nearestBeatIndex = (relativeUs / _beatIntervalUs).round();
    if (nearestBeatIndex < 1 || nearestBeatIndex == _lastSampledBeatIndex) {
      return;
    }
    final beatUs = _clockBaseUs + nearestBeatIndex * _beatIntervalUs;
    final errorMs = (tapUs - beatUs) / 1000.0;
    if (errorMs.abs() > 250.0) return;

    _lastSampledBeatIndex = nearestBeatIndex;
    _samplesMs.add(errorMs);
    _lastErrorMs = errorMs;
    if (_samplesMs.length >= _targetSamples) {
      _stopMetronome();
    }
    setState(() {});
  }

  double? _computeTrimmedMedianErrorMs() {
    if (_samplesMs.length < _minSamples) return null;
    final sorted = List<double>.of(_samplesMs)..sort();
    final trim = sorted.length >= 10 ? 2 : 1;
    final trimmed = sorted.sublist(trim, sorted.length - trim);
    final mid = trimmed.length ~/ 2;
    return trimmed.length.isOdd
        ? trimmed[mid]
        : (trimmed[mid - 1] + trimmed[mid]) / 2.0;
  }

  @override
  void dispose() {
    _disposed = true;
    _stopMetronome();
    _ringAnim.dispose();
    final source = _clickSource;
    _clickSource = null;
    if (source != null) {
      unawaited(SoLoudSourcePool.release(source, SoLoud.instance));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final medianErrorMs = _computeTrimmedMedianErrorMs();
    final int? recommendedOffsetMs = medianErrorMs == null
        ? null
        : (-medianErrorMs).round().clamp(-500, 500);
    final completed = _samplesMs.length >= _targetSamples;

    return AlertDialog(
      title: const Text('音频/触控延迟校准'),
      content: SingleChildScrollView(
        child: SizedBox(
          width: 340,
          child: _loading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SimaiExpressiveLoadingIndicator.contained(size: 48),
                      SizedBox(height: 12),
                      Text('正在准备节拍音…'),
                    ],
                  ),
                )
              : _errorText != null
              ? Text(_errorText!)
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '跟随 120 BPM 视觉收缩圈与节拍音，稳定点击下方节拍区 8～12 次。',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (int i = 0; i < _targetSamples; i++) ...[
                          Expanded(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              height: 6,
                              decoration: BoxDecoration(
                                color: i < _samplesMs.length
                                    ? colorScheme.primary
                                    : colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                          if (i != _targetSamples - 1) const SizedBox(width: 4),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),
                    Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) => _handleTap(event.timeStamp),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 90),
                        height: 148,
                        decoration: BoxDecoration(
                          color: completed
                              ? colorScheme.secondaryContainer
                              : _beatPulse
                              ? colorScheme.primaryContainer
                              : colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _beatPulse
                                ? colorScheme.primary
                                : colorScheme.outlineVariant,
                            width: _beatPulse ? 2 : 1,
                          ),
                        ),
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (!completed && _running)
                              AnimatedBuilder(
                                animation: _ringAnim,
                                builder: (context, _) {
                                  final size = 112.0 - 46.0 * _ringAnim.value;
                                  return Container(
                                    width: size,
                                    height: size,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: colorScheme.primary.withValues(
                                          alpha: 0.45 * (1.0 - _ringAnim.value),
                                        ),
                                        width: 2.5,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  completed
                                      ? Icons.check_circle
                                      : Icons.touch_app,
                                  size: 36,
                                  color: completed
                                      ? colorScheme.onSecondaryContainer
                                      : colorScheme.primary,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  completed ? '采集完成' : '按节拍点击此处',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '已采集 ${_samplesMs.length} / $_targetSamples 次'
                                  '${_samplesMs.length < _minSamples ? '（至少 $_minSamples 次可应用）' : ''}',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_lastErrorMs != null)
                      Text(
                        '最近一次偏差：${_formatSignedDecimalMs(_lastErrorMs!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    if (medianErrorMs != null &&
                        recommendedOffsetMs != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        '去极值中位数延迟：${_formatSignedDecimalMs(medianErrorMs)}',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '推荐判定偏移：${_formatSignedMs(recommendedOffsetMs)}'
                        '（当前 ${_formatSignedMs(widget.currentOffsetMs)}）',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ],
                ),
        ),
      ),
      actions: [
        if (!_loading && _errorText == null)
          TextButton(onPressed: _startMetronome, child: const Text('重新校准')),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('关闭'),
        ),
        FilledButton(
          onPressed: recommendedOffsetMs == null
              ? null
              : () => Navigator.of(context).pop(recommendedOffsetMs),
          child: const Text('应用推荐值'),
        ),
      ],
    );
  }
}

class _CountdownOverlay extends StatelessWidget {
  const _CountdownOverlay({
    required this.countdownListenable,
    this.title,
    this.difficultyLabel,
    this.difficultyColor,
    required this.settings,
  });

  final ValueListenable<int> countdownListenable;
  final String? title;
  final String? difficultyLabel;
  final Color? difficultyColor;
  final SimaiGameplaySettings settings;

  @override
  Widget build(BuildContext context) {
    final speedText = NoteMotion.isSonicSpeed(settings.noteSpeed)
        ? 'SONIC'
        : 'x${NoteMotion.formatSpeedLabel(settings.noteSpeed)}';
    final meta =
        '$speedText · ${settings.playbackRate.toStringAsFixed(2)}x · ${_formatSignedMs(settings.judgementOffsetMs)}';

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.56),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (difficultyLabel != null && difficultyLabel!.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: difficultyColor ?? const Color(0xFF9966CC),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        difficultyLabel!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (title != null && title!.isNotEmpty) ...[
                    Text(
                      title!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    meta,
                    style: const TextStyle(
                      color: Color(0xFF99F6E4),
                      fontSize: 12,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              width: 104,
              height: 104,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.50),
                border: Border.all(
                  color: const Color(0xFF5EEAD4),
                  width: 2.5,
                ),
              ),
              alignment: Alignment.center,
              child: ValueListenableBuilder<int>(
                valueListenable: countdownListenable,
                builder: (context, value, _) => Text(
                  '$value',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PauseOverlay extends StatefulWidget {
  const _PauseOverlay({
    this.title,
    this.difficultyLabel,
    this.difficultyColor,
    required this.achievement,
    required this.progress,
    required this.initialBackgroundOpacity,
    required this.initialMusicVolume,
    required this.onBackgroundOpacityChanged,
    required this.onMusicVolumeChanged,
    required this.onResume,
    this.onRestart,
    required this.onExit,
  });

  final String? title;
  final String? difficultyLabel;
  final Color? difficultyColor;
  final double achievement;
  final double progress;
  final double initialBackgroundOpacity;
  final double initialMusicVolume;
  final ValueChanged<double> onBackgroundOpacityChanged;
  final ValueChanged<double> onMusicVolumeChanged;
  final VoidCallback onResume;
  final VoidCallback? onRestart;
  final Future<void> Function() onExit;

  @override
  State<_PauseOverlay> createState() => _PauseOverlayState();
}

class _PauseOverlayState extends State<_PauseOverlay> {
  late double _bgOpacity = widget.initialBackgroundOpacity;
  late double _musicVolume = widget.initialMusicVolume;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final pct = (widget.progress * 100).round();

    final filledStyle = FilledButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
    final outlinedStyle = OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      minimumSize: const Size(0, 44),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );

    final bgSlider = _SliderSetting(
      label: '背景亮度',
      value: _bgOpacity,
      min: 0.0,
      max: 1.0,
      divisions: 20,
      valueText: '${(_bgOpacity * 100).round()}%',
      onChanged: (v) {
        setState(() => _bgOpacity = v);
        widget.onBackgroundOpacityChanged(v);
      },
    );
    final volumeSlider = _SliderSetting(
      label: '音乐音量',
      value: _musicVolume,
      min: 0.0,
      max: 1.0,
      divisions: 20,
      valueText: '${(_musicVolume * 100).round()}%',
      onChanged: (v) {
        setState(() => _musicVolume = v);
        widget.onMusicVolumeChanged(v);
      },
    );

    return ColoredBox(
      color: Colors.black.withValues(alpha: 0.72),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isCompactHeight = constraints.maxHeight < 460;
            final useWideLayout =
                isCompactHeight && constraints.maxWidth >= 460;
            final outerMargin = useWideLayout
                ? const EdgeInsets.symmetric(horizontal: 20, vertical: 10)
                : const EdgeInsets.symmetric(horizontal: 16, vertical: 12);
            final cardPadding = useWideLayout
                ? const EdgeInsets.symmetric(horizontal: 18, vertical: 14)
                : const EdgeInsets.all(18);

            return Center(
              child: SingleChildScrollView(
                padding: outerMargin,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: useWideLayout ? 520 : 380,
                  ),
                  child: Container(
                    padding: cardPadding,
                    decoration: BoxDecoration(
                      color: colorScheme.surface.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${widget.title ?? '谱面游玩'} · 已暂停',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '进度 $pct% · 当前 ${widget.achievement.toStringAsFixed(4)}%',
                                    style: Theme.of(context).textTheme.bodySmall
                                        ?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.difficultyLabel != null &&
                                widget.difficultyLabel!.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color:
                                      widget.difficultyColor ??
                                      colorScheme.primary,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  widget.difficultyLabel!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: useWideLayout ? 14 : 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: useWideLayout
                              ? Row(
                                  children: [
                                    Expanded(child: bgSlider),
                                    const SizedBox(width: 16),
                                    Expanded(child: volumeSlider),
                                  ],
                                )
                              : Column(
                                  children: [
                                    bgSlider,
                                    volumeSlider,
                                  ],
                                ),
                        ),
                        const SizedBox(height: 14),
                        if (useWideLayout)
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: FilledButton.icon(
                                  style: filledStyle,
                                  onPressed: widget.onResume,
                                  icon: const Icon(
                                    Icons.play_arrow_rounded,
                                    size: 20,
                                  ),
                                  label: _singleLineButtonLabel('继续游玩'),
                                ),
                              ),
                              if (widget.onRestart != null) ...[
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: FilledButton.tonal(
                                    style: filledStyle,
                                    onPressed: widget.onRestart,
                                    child: _singleLineButtonLabel('重新开始'),
                                  ),
                                ),
                              ],
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 2,
                                child: OutlinedButton(
                                  style: outlinedStyle,
                                  onPressed: () => unawaited(widget.onExit()),
                                  child: _singleLineButtonLabel('返回设置'),
                                ),
                              ),
                            ],
                          )
                        else ...[
                          FilledButton.icon(
                            style: filledStyle,
                            onPressed: widget.onResume,
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 20,
                            ),
                            label: _singleLineButtonLabel('继续游玩'),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              if (widget.onRestart != null) ...[
                                Expanded(
                                  child: FilledButton.tonal(
                                    style: filledStyle,
                                    onPressed: widget.onRestart,
                                    child: _singleLineButtonLabel('重新开始'),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              Expanded(
                                child: OutlinedButton(
                                  style: outlinedStyle,
                                  onPressed: () => unawaited(widget.onExit()),
                                  child: _singleLineButtonLabel('返回设置'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 单行按钮文案：在窄屏或较大系统字体下按比例缩小，避免按钮内文本换行或超界。
Widget _singleLineButtonLabel(String text) {
  return FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
    ),
  );
}
