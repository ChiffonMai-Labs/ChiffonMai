import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../service/GuessChartGame/GuessChartCommonSettingsService.dart';
import '../../service/GuessChartGame/GuessChartByInfoService.dart';
import '../../utils/SongFilterUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/GuessAudioRateSlider.dart';
import '../../widgets/GuessSettingsUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ChartPeekPlaybackUi.dart';
import '../../widgets/SettingsGroupUi.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';

/// 猜歌设置统一入口，继续使用各模式原有的设置存储。
class GuessGameSettingsPage extends StatefulWidget {
  const GuessGameSettingsPage({super.key});
  @override
  State<GuessGameSettingsPage> createState() => _GuessGameSettingsPageState();
}

class _GuessGameSettingsPageState extends State<GuessGameSettingsPage> {
  final _service = GuessChartCommonSettingsService();
  Map<String, dynamic>? _settings;
  List<String> _versions = [], _genres = [];
  String? _error;
  Timer? _saveTimer;
  Future<void> _writes = Future.value();
  bool _saveFailed = false;

  int _tab = 0;
  String _openMode = 'audio';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final settings = await _service.loadSettings();
      final songs = await GuessChartByInfoService.loadAllSongs();
      if (!mounted) return;
      final filters = SongFilterUtil.selectableFilters(songs ?? []);
      setState(() {
        _settings = settings;
        _versions = filters.versions;
        _genres = filters.genres;
        _error = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = appL10n.flowCouldNotLoadSettingsPleaseRetry);
      }
    }
  }

  void _change(String key, dynamic value) {
    setState(() => _settings![key] = value);
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), _save);
  }

  void _save() {
    final s = Map<String, dynamic>.from(_settings!);
    _writes = _writes
        .then((_) => _service.saveSettings(
              selectedVersions: List<String>.from(s['selectedVersions']),
              masterMinDx: (s['masterMinDx'] as num).toDouble(),
              masterMaxDx: (s['masterMaxDx'] as num).toDouble(),
              selectedGenres: List<String>.from(s['selectedGenres']),
              maxGuesses: s['maxGuesses'],
              timeLimit: s['timeLimit'],
              blurLevel: s['blurLevel'],
              pixelationLevel: s['pixelationLevel'],
              songCount: s['songCount'],
              nonEnglishCharThreshold: s['nonEnglishCharThreshold'],
              flashDurationMs: s['flashDurationMs'],
              tileCount: s['tileCount'],
              tileRevealIntervalMs: s['tileRevealIntervalMs'],
              peekDurationSeconds: s['peekDurationSeconds'],
              peekDifficulties: List<String>.from(s['peekDifficulties']),
              peekFlowSpeed: (s['peekFlowSpeed'] as num).toDouble(),
              peekTouchSpeed: (s['peekTouchSpeed'] as num).toDouble(),
              peekSlideDisplayTiming:
                  (s['peekSlideDisplayTiming'] as num).toDouble(),
              peekPlaybackRate: (s['peekPlaybackRate'] as num).toDouble(),
              peekMirror: s['peekMirror'] as String,
              peekNoteStyle: s['peekNoteStyle'] as String,
              peekHoldStyle: s['peekHoldStyle'] as String,
              peekBackgroundMode: s['peekBackgroundMode'] as String,
              playDurationSeconds: s['playDurationSeconds'],
              audioRate: (s['audioRate'] as num).toDouble(),
              tagSource: s['tagSource'] as String?,
            ))
        .catchError((Object error) {
      _saveFailed = true;
      AppToast.show(appL10n.settingSaveFailed, tone: AppToastTone.error);
    });
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_settings != null) {
      _save();
      // 等写盘结束再提示，保存失败时只提示失败
      _writes.whenComplete(() {
        if (!_saveFailed) {
          AppToast.show(
            appL10n.flowSettingsSavedLocally,
            tone: AppToastTone.success,
          );
        }
      });
    }
    super.dispose();
  }

  String _multiSummary(
    BuildContext context,
    List<String> items,
    List<String> selected, {
    String Function(String)? formatter,
  }) {
    final chosen = selected
        .where(items.contains)
        .map((item) => formatter?.call(item) ?? item)
        .toList();
    if (chosen.isEmpty) return context.l10n.flowAll;
    if (chosen.length > 2) {
      return context.l10n.flowP0Selected(chosen.length.toString());
    }
    return chosen.join('、');
  }

  Widget _sliderRow({
    required IconData icon,
    required String title,
    required String key,
    required double min,
    required double max,
    required int divisions,
    required String unit,
    String? hint,
  }) {
    final value = (_settings![key] as num).toDouble();
    return SettingsSliderRow(
      icon: icon,
      title: title,
      valueText: '${value.round()}$unit',
      value: value,
      min: min,
      max: max,
      divisions: divisions,
      hint: hint,
      onChanged: (v) => _change(key, v.round()),
    );
  }

  void _toggleMode(String id) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _openMode = _openMode == id ? '' : id);
  }

  void _resetAll() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _settings = _service.defaultSettings());
    _saveTimer?.cancel();
    _save();
    AppToast.show(
      context.l10n.flowDefaultSettingsRestored,
      tone: AppToastTone.success,
    );
  }

  Widget _buildGeneralTab(BuildContext context, Map<String, dynamic> s) {
    final l10n = context.l10n;
    final versions = List<String>.from(s['selectedVersions']);
    final filteredGenres = _genres.where((g) => g != '宴会場').toList();
    final genres =
        List<String>.from(s['selectedGenres']).where((g) => g != '宴会場').toList();
    final maxGuesses = s['maxGuesses'] as int;
    final timeLimit = s['timeLimit'] as int;
    final maxGuessesText = maxGuesses == 0 || maxGuesses == 20
        ? l10n.flowUnlimited2
        : l10n.flowP0Times(maxGuesses.toString());
    final timeLimitText = timeLimit == 0 || timeLimit == 180
        ? l10n.flowUnlimited2
        : l10n.flowP0Seconds2(timeLimit.toString());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: l10n.flowQuestionPool,
          children: [
            SettingsActionRow(
              icon: Icons.library_music_rounded,
              title: l10n.flowVersion,
              valueText: _multiSummary(
                context,
                _versions,
                versions,
                formatter: StringUtil.formatVersion2,
              ),
              onTap: () => GuessMultiSelectTile.showSheet(
                context,
                title: l10n.flowVersion,
                items: _versions,
                selected: versions,
                formatter: StringUtil.formatVersion2,
                onChanged: (value) => _change('selectedVersions', value),
              ),
            ),
            SettingsActionRow(
              icon: Icons.category_outlined,
              title: l10n.flowGenre,
              valueText: _multiSummary(context, filteredGenres, genres),
              onTap: () => GuessMultiSelectTile.showSheet(
                context,
                title: l10n.flowGenre,
                items: filteredGenres,
                selected: genres,
                onChanged: (value) => _change('selectedGenres', value),
              ),
            ),
            _CompactDxRangeRow(
              title: 'MASTER定数范围',
              hint: l10n.guessDxRangeHint,
              minValue: (s['masterMinDx'] as num).toDouble(),
              maxValue: (s['masterMaxDx'] as num).toDouble(),
              onChanged: (min, max) {
                _settings!['masterMinDx'] = min;
                _change('masterMaxDx', max);
              },
            ),
          ],
        ),
        const SizedBox(height: AppDesignTokens.sectionGap),
        SettingsGroup(
          title: l10n.flowGameRules,
          children: [
            SettingsSliderRow(
              icon: Icons.pin_outlined,
              title: l10n.flowMaximumGuesses,
              valueText: maxGuessesText,
              value: maxGuesses == 0 ? 20.0 : maxGuesses.toDouble(),
              min: 1,
              max: 20,
              divisions: 19,
              onChanged: (v) => _change('maxGuesses', v.toInt() == 20 ? 0 : v.toInt()),
            ),
            SettingsSliderRow(
              icon: Icons.timer_outlined,
              title: l10n.flowTimeLimit,
              valueText: timeLimitText,
              value: timeLimit == 0 ? 180.0 : timeLimit.toDouble(),
              min: 30,
              max: 180,
              divisions: 15,
              onChanged: (v) {
                var rounded = (v.toInt() / 10).round() * 10;
                rounded = rounded.clamp(30, 180);
                _change('timeLimit', rounded == 180 ? 0 : rounded);
              },
            ),
            SettingsSegmentRow<String>(
              icon: Icons.label_outline_rounded,
              title: l10n.flowTagSource,
              hint: l10n.flowGuessTagSourceHint,
              values: const ['awmc', 'dxrating'],
              value: GuessChartCommonSettingsService.normalizeTagSource(
                s['tagSource'] as String?,
              ),
              label: (v) => v == 'dxrating' ? 'DXRating' : 'AWMC',
              onChanged: (v) => _change('tagSource', v),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildModesTab(BuildContext context, Map<String, dynamic> s) {
    final l10n = context.l10n;
    final playSec = (s['playDurationSeconds'] as num).round();
    final audioRate = GuessChartCommonSettingsService.normalizeAudioRate(
      (s['audioRate'] as num).toDouble(),
    );
    final peekSec = (s['peekDurationSeconds'] as num).round();
    final peekSpeed = ChartPeekPlayback.normalizeSpeed(
      s['peekFlowSpeed'] as num?,
    );
    final blur = (s['blurLevel'] as num).round();
    final pixel = (s['pixelationLevel'] as num).round();
    final songCount = (s['songCount'] as num).round();
    final threshold = (s['nonEnglishCharThreshold'] as num).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsCollapsibleGroup(
          groupTitle: l10n.guessModeSectionGroup,
          icon: Icons.graphic_eq_rounded,
          title: l10n.flowSongExcerptsReverseAndSpeedPitch,
          subtitle: '$playSec${l10n.flowS} · ${GuessAudioRateSlider.labelOf(audioRate)}',
          expanded: _openMode == 'audio',
          onToggle: () => _toggleMode('audio'),
          children: [
            _sliderRow(
              icon: Icons.timelapse_rounded,
              title: l10n.flowExcerptPlaybackLength,
              key: 'playDurationSeconds',
              min: 1,
              max: 30,
              divisions: 29,
              unit: l10n.flowS,
            ),
            SettingsSliderRow(
              icon: Icons.speed_rounded,
              title: l10n.flowSpeedPitchMultiplier,
              valueText: GuessAudioRateSlider.labelOf(audioRate),
              value: audioRate,
              min: GuessChartCommonSettingsService.minAudioRate,
              max: GuessChartCommonSettingsService.maxAudioRate,
              divisions: 98,
              hint: l10n.flowChoose015SpeedAndPitch,
              onChanged: (value) =>
                  _change('audioRate', (value * 100).round() / 100),
            ),
          ],
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        SettingsCollapsibleGroup(
          icon: Icons.music_note_rounded,
          title: l10n.flowChartExcerpt,
          subtitle:
              '$peekSec${l10n.flowS} · ${ChartPeekPlayback.speedLabel(peekSpeed)}',
          expanded: _openMode == 'peek',
          onToggle: () => _toggleMode('peek'),
          children: [
            _sliderRow(
              icon: Icons.timelapse_rounded,
              title: l10n.flowExcerptLength,
              key: 'peekDurationSeconds',
              min: 3,
              max: 60,
              divisions: 57,
              unit: l10n.flowS,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ChartPeekPlaybackSettings(
                    speed: (s['peekFlowSpeed'] as num).toDouble(),
                    touchSpeed: (s['peekTouchSpeed'] as num).toDouble(),
                    slideDisplayTiming:
                        (s['peekSlideDisplayTiming'] as num).toDouble(),
                    playbackRate: (s['peekPlaybackRate'] as num).toDouble(),
                    mirror: ChartPeekPlayback.mirrorOf(
                      s['peekMirror'] as String?,
                    ),
                    noteStyle: ChartPeekPlayback.noteStyleOf(
                      s['peekNoteStyle'] as String?,
                    ),
                    holdStyle: ChartPeekPlayback.holdStyleOf(
                      s['peekHoldStyle'] as String?,
                    ),
                    backgroundMode: ChartPeekPlayback.backgroundModeOf(
                      s['peekBackgroundMode'] as String?,
                    ),
                    onSpeedChanged: (value) => _change('peekFlowSpeed', value),
                    onTouchSpeedChanged: (value) =>
                        _change('peekTouchSpeed', value),
                    onSlideDisplayTimingChanged: (value) =>
                        _change('peekSlideDisplayTiming', value),
                    onPlaybackRateChanged: (value) =>
                        _change('peekPlaybackRate', value),
                    onMirrorChanged: (value) =>
                        _change('peekMirror', value.name),
                    onNoteStyleChanged: (value) =>
                        _change('peekNoteStyle', value.name),
                    onHoldStyleChanged: (value) =>
                        _change('peekHoldStyle', value.name),
                    onBackgroundModeChanged: (value) =>
                        _change('peekBackgroundMode', value.name),
                  ),
                  const SizedBox(height: 12),
                  ChartPeekDifficultyPool(
                    selected: List<String>.from(s['peekDifficulties']),
                    onChanged: (pool) => _change('peekDifficulties', pool),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        SettingsCollapsibleGroup(
          icon: Icons.image_outlined,
          title: l10n.flowCoverModes,
          subtitle: '$blur% · $pixel%',
          expanded: _openMode == 'cover',
          onToggle: () => _toggleMode('cover'),
          children: [
            _sliderRow(
              icon: Icons.blur_on_rounded,
              title: l10n.flowBlurredCoverBlur,
              key: 'blurLevel',
              min: 0,
              max: 100,
              divisions: 100,
              unit: '%',
            ),
            _sliderRow(
              icon: Icons.grid_on_rounded,
              title: l10n.flowPixelCoverDestruction,
              key: 'pixelationLevel',
              min: 0,
              max: 100,
              divisions: 100,
              unit: '%',
              hint: l10n.flow0ShowsTheOriginalHigherValuesCreate,
            ),
            _sliderRow(
              icon: Icons.flash_on_rounded,
              title: l10n.flowFlashCoverDuration,
              key: 'flashDurationMs',
              min: 100,
              max: 3000,
              divisions: 29,
              unit: ' ms',
            ),
            _sliderRow(
              icon: Icons.extension_outlined,
              title: l10n.flowTileRevealTileCount,
              key: 'tileCount',
              min: 100,
              max: 10000,
              divisions: 99,
              unit: l10n.flowTiles,
            ),
            _sliderRow(
              icon: Icons.timer_outlined,
              title: l10n.flowTileRevealInterval,
              key: 'tileRevealIntervalMs',
              min: 100,
              max: 10000,
              divisions: 99,
              unit: ' ms',
            ),
          ],
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        SettingsCollapsibleGroup(
          icon: Icons.abc_rounded,
          title: l10n.flowRevealLetters,
          subtitle: '$songCount${l10n.flowSongs3} · $threshold%',
          expanded: _openMode == 'letters',
          onToggle: () => _toggleMode('letters'),
          children: [
            _sliderRow(
              icon: Icons.queue_music_rounded,
              title: l10n.flowSongsPerGame,
              key: 'songCount',
              min: 1,
              max: 10,
              divisions: 9,
              unit: l10n.flowSongs3,
            ),
            _sliderRow(
              icon: Icons.translate_rounded,
              title: l10n.flowNonEnglishCharacterThreshold,
              key: 'nonEnglishCharThreshold',
              min: 0,
              max: 100,
              divisions: 100,
              unit: '%',
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = _settings;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return BackgroundPageScaffold(
      title: l10n.featureSoloSongGameSettings,
      resizeToAvoidBottomInset: false,
      child: s == null
          ? Center(
              child: _error == null
                  ? const ExpressiveLoadingIndicator.contained(size: 48)
                  : TextButton(onPressed: _load, child: Text(_error!)),
            )
          : SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                4,
                AppDesignTokens.gutter,
                MediaQuery.paddingOf(context).bottom +
                    MediaQuery.viewInsetsOf(context).bottom +
                    20,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
                    child: Row(
                      children: [
                        Icon(
                          Icons.cloud_done_outlined,
                          size: 15,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            l10n.flowChangesSaveAutomaticallyAndApplyToThe,
                            style: SettingsTypography.rowSubtitle(context),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SegmentedTabs(
                    height: 40,
                    items: [
                      SegmentedTabItem(l10n.guessTabGeneral),
                      SegmentedTabItem(l10n.guessTabModes),
                    ],
                    selectedIndex: _tab,
                    onChanged: (index) {
                      if (index == _tab) return;
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => _tab = index);
                    },
                  ),
                  const SizedBox(height: AppDesignTokens.sectionGap),
                  AnimatedSwitcher(
                    duration: AppDesignTokens.motion(
                      context,
                      AppDesignTokens.mediumMotion,
                    ),
                    switchInCurve: AppDesignTokens.emphasizedCurve,
                    switchOutCurve: Curves.easeIn,
                    child: KeyedSubtree(
                      key: ValueKey(_tab),
                      child: _tab == 0
                          ? _buildGeneralTab(context, s)
                          : _buildModesTab(context, s),
                    ),
                  ),
                  const SizedBox(height: AppDesignTokens.sectionGap),
                  SettingsGroup(
                    children: [
                      SettingsActionRow(
                        icon: Icons.restart_alt_rounded,
                        iconColor: scheme.error,
                        title: l10n.flowRestoreDefaults,
                        titleColor: scheme.error,
                        onTap: _resetAll,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

/// 紧凑 MASTER 定数范围输入行（对齐 SettingsGroupUi 32×32 图标列与行高规范）。
class _CompactDxRangeRow extends StatefulWidget {
  const _CompactDxRangeRow({
    required this.title,
    required this.hint,
    required this.minValue,
    required this.maxValue,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final double minValue;
  final double maxValue;
  final void Function(double min, double max) onChanged;

  @override
  State<_CompactDxRangeRow> createState() => _CompactDxRangeRowState();
}

class _CompactDxRangeRowState extends State<_CompactDxRangeRow> {
  static const double _absoluteMin = 1.0;
  static const double _absoluteMax = 15.0;

  late final TextEditingController _minController;
  late final TextEditingController _maxController;
  late final FocusNode _minFocus;
  late final FocusNode _maxFocus;

  @override
  void initState() {
    super.initState();
    _minController = TextEditingController(text: _fmt(widget.minValue));
    _maxController = TextEditingController(text: _fmt(widget.maxValue));
    _minFocus = FocusNode();
    _maxFocus = FocusNode();
  }

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    _minFocus.dispose();
    _maxFocus.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _CompactDxRangeRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.minValue != oldWidget.minValue && !_minFocus.hasFocus) {
      _minController.text = _fmt(widget.minValue);
    }
    if (widget.maxValue != oldWidget.maxValue && !_maxFocus.hasFocus) {
      _maxController.text = _fmt(widget.maxValue);
    }
  }

  static String _fmt(double v) => v.toStringAsFixed(1);

  void _commit({required bool isMin}) {
    final controller = isMin ? _minController : _maxController;
    final fallback = isMin ? widget.minValue : widget.maxValue;
    final parsed = double.tryParse(controller.text.trim());
    final valid =
        parsed != null && parsed >= _absoluteMin && parsed <= _absoluteMax;
    if (!valid) {
      controller.text = _fmt(fallback);
      return;
    }
    final newMin = isMin ? parsed : widget.minValue;
    final newMax = isMin ? widget.maxValue : parsed;
    if (newMin > newMax) {
      final unified = isMin ? newMin : newMax;
      _minController.text = _fmt(unified);
      _maxController.text = _fmt(unified);
      widget.onChanged(unified, unified);
      return;
    }
    controller.text = _fmt(parsed);
    widget.onChanged(newMin, newMax);
  }

  Widget _box({
    required BuildContext context,
    required TextEditingController controller,
    required FocusNode focusNode,
    required bool isMin,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 58,
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,2}(\.\d{0,1})?$')),
        ],
        textAlign: TextAlign.center,
        style: AppTheme.number(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppSurfaces.inset(context),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide.none,
          ),
        ),
        onEditingComplete: () {
          _commit(isMin: isMin);
          focusNode.unfocus();
        },
        onTapOutside: (_) {
          _commit(isMin: isMin);
          focusNode.unfocus();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            const SettingsIconTile(icon: Icons.music_note_rounded),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    widget.title,
                    style: SettingsTypography.rowTitle(context),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.hint,
                    style: SettingsTypography.rowSubtitle(context),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _box(
              context: context,
              controller: _minController,
              focusNode: _minFocus,
              isMin: true,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                '–',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
            _box(
              context: context,
              controller: _maxController,
              focusNode: _maxFocus,
              isMin: false,
            ),
          ],
        ),
      ),
    );
  }
}
