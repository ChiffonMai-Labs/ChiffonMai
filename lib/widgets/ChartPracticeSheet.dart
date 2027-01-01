import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:simai_flutter/simai_flutter.dart';

import '../l10n/LocalizationsExtension.dart';
import '../service/ChartPlay/ChartPracticeStore.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AppSwitch.dart';
import 'AppUi.dart';
import 'ChartPlayToolsAction.dart' show resolveChartPlayerDarkTheme;
import 'ChartTimedNotes.dart';
import 'MarqueeText.dart';

/// 打开拆谱练习（AB 循环 / 变速练段）底部面板（强制与播放器一致的深色主题）。
Future<void> showChartPracticeSheet(
  BuildContext context, {
  required SimaiPlayerController controller,
  required ChartPracticeStore store,
  required bool hasPv,
  required VoidCallback onChanged,
}) {
  final darkTheme = resolveChartPlayerDarkTheme(context);
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: darkTheme.colorScheme.surfaceContainer,
    builder: (_) => Theme(
      data: darkTheme,
      child: _PracticeSheet(
        action: ChartPracticeAction(
          style: const ButtonStyle(),
          controller: controller,
          store: store,
          hasPv: hasPv,
          onChanged: onChanged,
        ),
      ),
    ),
  );
}

class ChartPracticeAction extends StatelessWidget {
  const ChartPracticeAction(
      {super.key,
      required this.style,
      required this.controller,
      required this.store,
      required this.hasPv,
      required this.onChanged});
  final ButtonStyle style;
  final SimaiPlayerController controller;
  final ChartPracticeStore store;
  final bool hasPv;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) => SizedBox.square(
            dimension: 38,
            child: IconButton(
              style: style,
              tooltip: context.l10n.chartPracticeTools,
              icon: Badge(
                  isLabelVisible: controller.loop != null,
                  label: Text('${controller.rounds + 1}'),
                  child: const Icon(Icons.repeat_rounded, size: 20)),
              onPressed: () => showChartPracticeSheet(
                context,
                controller: controller,
                store: store,
                hasPv: hasPv,
                onChanged: onChanged,
              ),
            )),
      );
}

class _PracticeSheet extends StatefulWidget {
  const _PracticeSheet({required this.action});
  final ChartPracticeAction action;
  @override
  State<_PracticeSheet> createState() => _PracticeSheetState();
}

class _PracticeSheetState extends State<_PracticeSheet> {
  SimaiPlayerController get c => widget.action.controller;
  ChartPracticeStore get store => widget.action.store;
  ColorScheme get colors => Theme.of(context).colorScheme;
  late final double total = math.max(.01, c.chartInfo.totalDuration);
  late RangeValues range;
  late double rate;
  late bool progressive;
  int tab = 0;
  bool snap = false;
  bool scalesExpanded = false;
  late bool leadIn;
  double get here => c.chartTime.clamp(0.0, total).toDouble();

  @override
  void initState() {
    super.initState();
    final loop = c.loop;
    range = loop == null ? around() : RangeValues(loop.start, loop.end);
    rate = c.playbackRate.clamp(.5, 1.5).toDouble();
    progressive = c.progressive;
    leadIn = c.leadIn;
  }

  RangeValues around() =>
      RangeValues(math.max(0, here - 5), math.min(total, here + 10));

  void updateAudio() {
    store.apply(c);
    store.save();
    widget.action.onChanged();
    setState(() {});
  }

  @override
  void dispose() {
    store.flush();
    super.dispose();
  }

  void changeRange(RangeValues value) {
    var a = value.start;
    var b = value.end;
    if (snap) {
      a = c.computeCurrentMeasureStartTime(a);
      b = math.min(total, c.computeNextMeasureTime(math.max(a, b - .0001)));
    }
    if (b - a >= math.min(.25, total)) {
      setState(() => range = RangeValues(a, b));
    }
  }

  Widget heading(IconData icon, String text, [Widget? trailing]) =>
      Row(children: [
        Icon(icon, size: 20, color: colors.primary),
        const SizedBox(width: 9),
        Expanded(
            child: Text(text,
                style:
                    AppTheme.font(fontSize: 15, fontWeight: FontWeight.w700))),
        if (trailing != null) trailing,
      ]);

  Widget toggle(IconData icon, String label, bool value,
          ValueChanged<bool> onChanged) =>
      heading(icon, label, AppSwitch(value: value, onChanged: onChanged));

  Widget tabs(List<String> names, int index, ValueChanged<int> change) =>
      SegmentedTabs(
          items: names.map((s) => SegmentedTabItem(s)).toList(),
          selectedIndex: index,
          onChanged: change,
          height: 42);

  Widget hint(String text) => Text(text,
      style: Theme.of(context)
          .textTheme
          .bodySmall
          ?.copyWith(color: colors.onSurfaceVariant, height: 1.45));

  Widget scale(
    double value,
    double min,
    double max,
    int sliderDivisions,
    ValueChanged<double> change, {
    double? buttonStep,
    String? decrementTooltip,
    String? incrementTooltip,
  }) {
    final step = buttonStep ?? (max - min) / sliderDivisions;
    return Row(children: [
      IconButton(
          tooltip: decrementTooltip,
          onPressed:
              value <= min ? null : () => change(math.max(min, value - step)),
          icon: Icon(Icons.remove_rounded,
              color: value <= min ? colors.outline : colors.primary)),
      Expanded(
          child: Slider(
              value: value,
              min: min,
              max: max,
              divisions: sliderDivisions,
              onChanged: change)),
      IconButton(
          tooltip: incrementTooltip,
          onPressed:
              value >= max ? null : () => change(math.min(max, value + step)),
          icon: Icon(Icons.add_rounded,
              color: value >= max ? colors.outline : colors.primary)),
    ]);
  }

  Widget number(String text) => Text(text,
      style: AppTheme.number(
          fontSize: 17, fontWeight: FontWeight.w800, color: colors.primary));

  Widget endpoint(bool first) {
    final time = first ? range.start : range.end;
    return Expanded(
        child: PressScale(
            child: Material(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: InkWell(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    splashColor: Colors.transparent,
                    highlightColor: Colors.transparent,
                    onTap: () => c.seek(time),
                    child: Padding(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12, horizontal: 6),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircleAvatar(
                                      radius: 12,
                                      backgroundColor: colors.primary,
                                      foregroundColor: colors.onPrimary,
                                      child: Text(first ? 'A' : 'B',
                                          style: AppTheme.number(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800))),
                                  const SizedBox(width: 8),
                                  number(formatChartTimedNoteTime(time)),
                                ])))))));
  }

  bool get hasNotes => c.chart.noteCollections
      .any((n) => n.isNotEmpty && n.time >= range.start && n.time < range.end);

  Widget loopPanel() {
    final l = context.l10n;

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          endpoint(true),
          Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward_rounded,
                  size: 18, color: colors.onSurfaceVariant)),
          endpoint(false)
        ]),
        const SizedBox(height: 12),
        ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: ColoredBox(
                color: const Color(0xff14171b),
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                    child: Stack(children: [
                      SimaiDensityTimeline(
                          chart: c.chart,
                          totalDuration: total,
                          timeListenable: c.timeNotifier,
                          isPlaying: c.isPlaying,
                          onSeek: (time, {bool syncAudio = true}) async {
                            await c.seek(time, syncAudio: syncAudio);
                            if (mounted &&
                                syncAudio &&
                                !c.isPlaying &&
                                !c.disposed) {
                              await c.play();
                            }
                          },
                          onPause: c.pause,
                          onPlay: c.play,
                          height: 88,
                          playbackRate: rate),
                      Positioned.fill(
                          child: SimaiLoopHighlight(
                              start: range.start,
                              end: range.end,
                              total: total)),
                    ])))),
        SliderTheme(
            data: SliderTheme.of(context).copyWith(
                trackHeight: 6,
                rangeThumbShape:
                    const RoundRangeSliderThumbShape(enabledThumbRadius: 9),
                overlayColor: Colors.transparent,
                rangeTrackShape: const RoundedRectRangeSliderTrackShape(),
                minThumbSeparation: 0),
            child:
                RangeSlider(values: range, max: total, onChanged: changeRange)),
        Wrap(alignment: WrapAlignment.spaceEvenly, spacing: 6, children: [
          TextButton.icon(
              onPressed: () => changeRange(around()),
              icon: const Icon(Icons.my_location_rounded, size: 18),
              label: Text(l.chartPracticeHere)),
          TextButton.icon(
              onPressed: () {
                final a = c.computeCurrentMeasureStartTime(here);
                changeRange(RangeValues(
                    a, math.min(total, c.computeNextMeasureTime(a))));
              },
              icon: const Icon(Icons.view_week_rounded, size: 18),
              label: Text(l.chartPracticeBar)),
        ]),
        toggle(Icons.grid_4x4_rounded, l.chartPracticeSnap, snap, (v) {
          setState(() => snap = v);
          changeRange(range);
        }),
        toggle(Icons.timer_outlined, l.chartPracticeLead, leadIn,
            (v) => setState(() => leadIn = v)),
        hint(hasNotes ? l.chartPracticeRange : l.chartPracticeNoNotes),
      ])),
      const SizedBox(height: AppDesignTokens.cardGap),
      AppCard(
          child: Column(children: [
        heading(Icons.speed_rounded, l.chartPracticeSpeed,
            number('${rate.toStringAsFixed(2)}×')),
        scale(
            rate,
            .5,
            1.5,
            20,
            (v) => setState(() {
                  rate = (v * 20).round() / 20;
                  if (rate >= 1) progressive = false;
                }),
            buttonStep: .05,
            decrementTooltip: '-0.05×',
            incrementTooltip: '+0.05×'),
        toggle(
            Icons.trending_up_rounded,
            l.chartPracticeFaster,
            progressive,
            (v) => setState(() {
                  progressive = v;
                  if (v && rate >= 1) rate = .75;
                })),
      ])),
    ]);
  }

  String signed(int v) => '${v > 0 ? '+' : ''}$v';

  Widget audioPanel() {
    final l = context.l10n;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        heading(Icons.graphic_eq_rounded, l.chartPracticeOffset,
            number('${signed(store.correction)} ms')),
        scale(
            store.correction.toDouble(),
            -2000,
            2000,
            800,
            (v) {
              store.correction = v.round();
              updateAudio();
            },
            buttonStep: 1,
            decrementTooltip: '-1 ms',
            incrementTooltip: '+1 ms'),
        Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, children: [
          hint('${l.chartPracticeGlobal}  ${signed(c.musicOffsetMs)} ms'),
          hint(
              '${l.chartPracticeEffective}  ${signed(c.musicOffsetMs + c.chartOffsetMs)} ms'),
        ]),
      ])),
      const SizedBox(height: 12),
      AppCard(
          child: Column(children: [
        heading(Icons.volume_up_rounded, l.chartPracticeVolume,
            number('${signed(store.volume)}%')),
        scale(
            store.volume.toDouble(),
            -100,
            100,
            40,
            (v) {
              store.volume = v.round();
              updateAudio();
            },
            buttonStep: 1,
            decrementTooltip: '-1%',
            incrementTooltip: '+1%'),
        if (widget.action.hasPv)
          toggle(Icons.movie_rounded, l.chartPracticePv, !store.disablePv, (v) {
            store.disablePv = !v;
            updateAudio();
          }),
      ])),
      TextButton.icon(
          icon: const Icon(Icons.restart_alt_rounded),
          label: Text(l.flowReset),
          onPressed: () {
            store
              ..correction = 0
              ..volume = 0
              ..disablePv = false;
            updateAudio();
          }),
    ]);
  }

  Widget displayPanel() {
    final l = context.l10n;
    final hasCustomTypeScale = c.tapScale != 1.0 ||
        c.holdScale != 1.0 ||
        c.touchScale != 1.0 ||
        c.slideScale != 1.0;

    Widget compactScale(
      String label,
      double value,
      ValueChanged<double> onChanged,
    ) {
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(
          children: [
            Row(
              children: [
                Text(
                  label,
                  style: AppTheme.font(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.onSurface,
                  ),
                ),
                const Spacer(),
                Text(
                  '${(value * 100).round()}%',
                  style: AppTheme.number(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: value == 1.0
                        ? colors.onSurfaceVariant
                        : colors.primary,
                  ),
                ),
              ],
            ),
            scale(
              value,
              NoteMotion.minTypeScale,
              NoteMotion.maxTypeScale,
              NoteMotion.typeScaleDivisions,
              onChanged,
              buttonStep: 0.05,
              decrementTooltip: '-5%',
              incrementTooltip: '+5%',
            ),
          ],
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(
            Icons.rotate_right_rounded,
            l.chartPracticeRotation,
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: c.rotationSteps == 0
                    ? AppSurfaces.inset(context)
                    : colors.primaryContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${c.rotationSteps > 0 ? '+' : ''}${c.rotationSteps * 45}°',
                style: AppTheme.number(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: c.rotationSteps == 0
                      ? colors.onSurfaceVariant
                      : colors.onPrimaryContainer,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(children: [
            IconButton(
              tooltip: '-45°',
              onPressed: c.rotationSteps <= -4
                  ? null
                  : () => c.rotationSteps = c.rotationSteps - 1,
              icon: Icon(
                Icons.remove_rounded,
                color: c.rotationSteps <= -4 ? colors.outline : colors.primary,
              ),
            ),
            Expanded(
              child: Slider(
                value: c.rotationSteps.toDouble(),
                min: -4,
                max: 4,
                divisions: 8,
                onChanged: (v) => c.rotationSteps = v.round(),
              ),
            ),
            IconButton(
              tooltip: '+45°',
              onPressed: c.rotationSteps >= 4
                  ? null
                  : () => c.rotationSteps = c.rotationSteps + 1,
              icon: Icon(
                Icons.add_rounded,
                color: c.rotationSteps >= 4 ? colors.outline : colors.primary,
              ),
            ),
            if (c.rotationSteps != 0)
              TextButton(
                onPressed: () => c.rotationSteps = 0,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  minimumSize: const Size(0, 32),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('0°'),
              ),
          ]),
          Divider(height: 20, color: colors.outlineVariant),
          heading(Icons.linear_scale_rounded, l.chartPracticeSlideStyle),
          const SizedBox(height: 10),
          tabs(
            [
              l.chartPracticeSlideStyleClassic,
              l.chartPracticeSlideStyleMedium,
              l.chartPracticeSlideStylePerfect,
            ],
            c.slidePathStyle.index,
            (i) => c.slidePathStyle = SimaiSlidePathStyle.values[i],
          ),
          const SizedBox(height: 8),
          hint(l.chartPracticeSlideStyleHint),
        ]),
      ),
      const SizedBox(height: AppDesignTokens.cardGap),
      AppCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          heading(Icons.auto_awesome_rounded, l.chartPracticeSlide),
          const SizedBox(height: 12),
          tabs(
            [l.chartPracticeFull, l.chartPracticeHead, l.chartPracticeTrack],
            c.hideSlideHead
                ? 2
                : c.hideSlideTrack
                    ? 1
                    : 0,
            (i) => c.setReadingAids(
              head: i == 2,
              track: i == 1,
              mask: c.noteMask,
            ),
          ),
          const SizedBox(height: 18),
          heading(Icons.donut_large_rounded, l.chartPracticeMask),
          const SizedBox(height: 12),
          tabs(
            [l.featureClose, l.chartPracticeInner, l.chartPracticeOuter],
            c.noteMask.index,
            (i) => c.setReadingAids(
              head: c.hideSlideHead,
              track: c.hideSlideTrack,
              mask: SimaiNoteMask.values[i],
            ),
          ),
          Divider(height: 24, color: colors.outlineVariant),
          heading(
            Icons.zoom_out_map_rounded,
            l.chartPracticeAppearRate,
            number('${(c.noteAppearRate * 100).round()}%'),
          ),
          scale(
            c.noteAppearRate,
            NoteMotion.minNoteAppearRate,
            NoteMotion.maxNoteAppearRate,
            NoteMotion.noteAppearRateDivisions,
            (v) => c.noteAppearRate = v,
            buttonStep: 0.05,
            decrementTooltip: '-5%',
            incrementTooltip: '+5%',
          ),
          Divider(height: 18, color: colors.outlineVariant),
          InkWell(
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            onTap: () => setState(() => scalesExpanded = !scalesExpanded),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: heading(
                Icons.tune_rounded,
                l.chartPracticeTypeScales,
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (hasCustomTypeScale)
                    TextButton(
                      onPressed: c.resetTypeScales,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(l.flowReset),
                    ),
                  Icon(
                    scalesExpanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    color: colors.onSurfaceVariant,
                  ),
                ]),
              ),
            ),
          ),
          AnimatedSize(
            duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
            alignment: Alignment.topCenter,
            child: !scalesExpanded
                ? const SizedBox.shrink()
                : Column(children: [
                    compactScale('TAP', c.tapScale, (v) => c.tapScale = v),
                    compactScale('HOLD', c.holdScale, (v) => c.holdScale = v),
                    compactScale('TOUCH', c.touchScale, (v) => c.touchScale = v),
                    compactScale('SLIDE', c.slideScale, (v) => c.slideScale = v),
                  ]),
          ),
          const SizedBox(height: 8),
          hint(l.chartPracticeAssist),
        ]),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    return SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 6,
          showValueIndicator: ShowValueIndicator.never,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
          rangeThumbShape:
              const RoundRangeSliderThumbShape(enabledThumbRadius: 9),
          overlayColor: Colors.transparent,
        ),
        child: SafeArea(
            top: false,
            child: ListenableBuilder(
                listenable: c,
                builder: (context, _) => Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(children: [
                            Expanded(
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                  Text(l.chartPracticeTools,
                                      style: AppTheme.font(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w800)),
                                  if (c.title != null)
                                    MarqueeText(
                                        text: c.title!,
                                        style: AppTheme.font(
                                            fontSize: 13,
                                            color: colors.onSurfaceVariant)),
                                ])),
                            IconButton(
                                onPressed: c.togglePlayPause,
                                tooltip: c.isPlaying ? l.flowPause : l.flowPlay,
                                icon: Icon(
                                    c.isPlaying
                                        ? Icons.pause_circle_filled_rounded
                                        : Icons.play_circle_fill_rounded,
                                    size: 32,
                                    color: colors.primary)),
                            IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: Icon(Icons.close_rounded,
                                    color: colors.onSurfaceVariant),
                                tooltip: l.featureClose),
                          ]),
                          const SizedBox(height: 14),
                          tabs([
                            l.chartPracticeLoop,
                            l.chartPracticeSong,
                            l.flowShow
                          ], tab, (i) => setState(() => tab = i)),
                          const SizedBox(height: 14),
                          Flexible(
                              child: SingleChildScrollView(
                                  child: AnimatedSize(
                                      duration: AppDesignTokens.motion(
                                          context, AppDesignTokens.fastMotion),
                                      alignment: Alignment.topCenter,
                                      child: switch (tab) {
                                        0 => loopPanel(),
                                        1 => audioPanel(),
                                        _ => displayPanel()
                                      }))),
                          if (tab == 0) ...[
                            const SizedBox(height: 12),
                            Row(children: [
                              if (c.loop != null) ...[
                                TextButton(
                                    onPressed: () {
                                      c.clearLoop();
                                      Navigator.pop(context);
                                    },
                                    child: Text(l.chartPracticeEnd)),
                                const SizedBox(width: 8)
                              ],
                              Expanded(
                                  child: FilledButton.icon(
                                      icon: const Icon(Icons.repeat_rounded),
                                      label: Text(l.chartPracticeStart),
                                      onPressed: !hasNotes
                                          ? null
                                          : () {
                                              unawaited(c.startLoop(range.start,
                                                  range.end, rate, progressive,
                                                  twoBeats: leadIn));
                                              Navigator.pop(context);
                                            })),
                            ]),
                          ],
                        ])))));
  }
}
