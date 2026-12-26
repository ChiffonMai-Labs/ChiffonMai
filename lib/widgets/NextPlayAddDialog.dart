import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/material.dart';

import '../manager/DivingFish/UserPlayDataManager.dart';
import '../service/Attendance/NextPlayQueueStore.dart';
import '../utils/AppTheme.dart';
import '../widgets/AppDialogs.dart';
import '../utils/AppDesignTokens.dart';
import 'AppUi.dart';
import 'SmoothLinearProgressIndicator.dart';

/// 下次想玩的难度选项。索引与歌曲详情页、随身听保持一致。
class NextPlayDifficultyOption {
  final int index;
  final String name;
  final String? constant;

  const NextPlayDifficultyOption({
    required this.index,
    required this.name,
    this.constant,
  });

  static const names = ChartDifficulty.labels;

  static List<NextPlayDifficultyOption> standard({
    List<String?> constants = const [],
    int count = 5,
  }) {
    final length = count.clamp(0, names.length).toInt();
    return List.generate(
      length,
      (index) => NextPlayDifficultyOption(
        index: index,
        name: names[index],
        constant: index < constants.length ? constants[index] : null,
      ),
    );
  }
}

class _NextPlayAddResult {
  final List<int> difficultyIndices;
  final int count;
  final String note;
  final double? targetAchievement;
  final double? initialAchievement;
  final Map<int, double> initialAchievements;

  const _NextPlayAddResult({
    required this.difficultyIndices,
    required this.count,
    required this.note,
    this.targetAchievement,
    this.initialAchievement,
    this.initialAchievements = const {},
  });
}

/// 从歌曲详情与随身听共用的「下次想玩」添加表单。
Future<bool> showNextPlayAddDialog(
  BuildContext context, {
  required String songId,
  required String title,
  required String artist,
  String? type,
  int? coverId,
  List<NextPlayDifficultyOption>? difficulties,
  double maxAchievement = 101.0,
  int? initialSelectedDifficulty,
}) async {
  final options = difficulties ?? NextPlayDifficultyOption.standard();
  final result = await showDialog<_NextPlayAddResult>(
    context: context,
    builder: (_) => _NextPlayAddForm(
      songId: songId,
      title: title,
      difficulties: options,
      maxAchievement: maxAchievement,
      initialSelectedDifficulty: initialSelectedDifficulty,
    ),
  );
  if (result == null) return false;

  await NextPlayQueueStore.instance.add(
    songId: songId,
    title: title,
    artist: artist,
    type: type,
    coverId: coverId,
    difficultyIndices: result.difficultyIndices,
    note: result.note,
    count: result.count,
    targetAchievement: result.targetAchievement,
    initialAchievement: result.initialAchievement,
    initialAchievements: result.initialAchievements,
  );
  return true;
}

/// 在「下次想玩」队列页编辑已有条目的难度、目标达成率与备注，保留原加入时的基准成绩。
Future<bool> showNextPlayEditDialog(
  BuildContext context, {
  required NextPlayEntry entry,
  List<NextPlayDifficultyOption>? difficulties,
  double maxAchievement = 101.0,
}) async {
  final options = difficulties ?? NextPlayDifficultyOption.standard();
  final result = await showDialog<_NextPlayAddResult>(
    context: context,
    builder: (_) => _NextPlayAddForm(
      songId: entry.songId,
      title: entry.title,
      difficulties: options,
      maxAchievement: maxAchievement,
      editingEntry: entry,
    ),
  );
  if (result == null) return false;

  await NextPlayQueueStore.instance.update(
    entry.occurrenceId,
    difficultyIndices: result.difficultyIndices,
    note: result.note,
    targetAchievement: result.targetAchievement,
    initialAchievement: result.initialAchievement,
    initialAchievements: result.initialAchievements,
  );
  return true;
}

class _NextPlayAddForm extends StatefulWidget {
  final String songId;
  final String title;
  final List<NextPlayDifficultyOption> difficulties;
  final double maxAchievement;
  final int? initialSelectedDifficulty;
  final NextPlayEntry? editingEntry;

  const _NextPlayAddForm({
    required this.songId,
    required this.title,
    required this.difficulties,
    this.maxAchievement = 101.0,
    this.initialSelectedDifficulty,
    this.editingEntry,
  });

  @override
  State<_NextPlayAddForm> createState() => _NextPlayAddFormState();
}

class _NextPlayAddFormState extends State<_NextPlayAddForm> {
  final Set<int> _selected = <int>{};
  final TextEditingController _noteController = TextEditingController();
  final TextEditingController _targetController = TextEditingController();
  final Map<int, double> _cachedAchievements = <int, double>{};
  int _count = 1;

  bool get _isEditing => widget.editingEntry != null;
  bool get _isUtageSong =>
      widget.songId.length >= 6 || widget.difficulties.any((d) => d.index == 5);

  @override
  void initState() {
    super.initState();
    final editing = widget.editingEntry;
    if (editing != null) {
      final validIndices = widget.difficulties.map((d) => d.index).toSet();
      _selected.addAll(
        editing.difficultyIndices.where(validIndices.contains),
      );
      _noteController.text = editing.note;
      if (editing.targetAchievement != null) {
        _targetController.text = editing.targetAchievement!.toStringAsFixed(4);
      }
    } else if (widget.initialSelectedDifficulty != null &&
        widget.difficulties
            .any((option) => option.index == widget.initialSelectedDifficulty)) {
      _selected.add(widget.initialSelectedDifficulty!);
    }
    _loadCachedScores();
  }

  Future<void> _loadCachedScores() async {
    final playData = await UserPlayDataManager().getCachedUserPlayData();
    final rawRecords = playData?['records'];
    if (rawRecords is! List) return;
    final parsed = <int, double>{};
    for (final raw in rawRecords) {
      if (raw is! Map) continue;
      if ('${raw['song_id'] ?? ''}' != widget.songId) continue;
      final level = (raw['level_index'] as num?)?.toInt();
      final achv = (raw['achievements'] as num?)?.toDouble();
      if (level == null || achv == null || !achv.isFinite) continue;
      final prev = parsed[level];
      if (prev == null || achv > prev) parsed[level] = achv;
    }
    if (!mounted || parsed.isEmpty) return;
    setState(() {
      _cachedAchievements
        ..clear()
        ..addAll(parsed);
    });
  }

  @override
  void dispose() {
    _noteController.dispose();
    _targetController.dispose();
    super.dispose();
  }

  double? _achievementForOption(int index) {
    final direct = _cachedAchievements[index];
    if (direct != null) return direct;
    if (_isUtageSong && index == 5) return _cachedAchievements[0];
    return null;
  }

  int? _trackedDifficulty() {
    if (_selected.isNotEmpty) {
      int tracked = _selected.first;
      double? best;
      for (final idx in _selected) {
        final s = _achievementForOption(idx);
        if (s != null && (best == null || s > best)) {
          best = s;
          tracked = idx;
        }
      }
      return tracked;
    }
    int? tracked;
    double? best;
    for (final entry in _cachedAchievements.entries) {
      if (best == null || entry.value > best) {
        best = entry.value;
        tracked = entry.key;
      }
    }
    return tracked;
  }

  double _currentAchievementForSelection() {
    final candidates = <double>[];
    if (_selected.isNotEmpty) {
      for (final index in _selected) {
        final score = _achievementForOption(index);
        if (score != null) candidates.add(score);
      }
    } else {
      candidates.addAll(_cachedAchievements.values);
    }
    if (candidates.isEmpty) return 0.0;
    return candidates.reduce((a, b) => a >= b ? a : b);
  }

  double _initialAchievementForSelection() {
    final editing = widget.editingEntry;
    if (editing != null && editing.targetAchievement != null) {
      final saved = editing.initialAchievementFor(_trackedDifficulty());
      if (saved != null) return saved;
    }
    return _currentAchievementForSelection();
  }

  String _formatCap(double cap) =>
      cap == cap.roundToDouble() ? cap.toInt().toString() : cap.toString();

  ({double? value, String? error}) _parseTargetInput(BuildContext context) {
    final raw = _targetController.text
        .trim()
        .replaceAll(',', '.')
        .replaceAll('%', '');
    if (raw.isEmpty) return (value: null, error: null);
    final parsed = double.tryParse(raw);
    if (parsed == null ||
        !parsed.isFinite ||
        parsed <= 0 ||
        parsed > widget.maxAchievement) {
      return (
        value: null,
        error: context.l10n
            .nextPlayTargetRangeError(_formatCap(widget.maxAchievement)),
      );
    }
    return (value: parsed, error: null);
  }

  void _submit() {
    final parsedTarget = _parseTargetInput(context);
    if (parsedTarget.error != null) return;
    final editing = widget.editingEntry;
    final hadTarget = editing != null && editing.targetAchievement != null;
    final initialMap = <int, double>{};
    for (final index in _selected) {
      if (hadTarget && editing.initialAchievements.containsKey(index)) {
        initialMap[index] = editing.initialAchievements[index]!;
      } else {
        final score = _achievementForOption(index);
        if (score != null) initialMap[index] = score;
      }
    }
    final target = parsedTarget.value;
    final resolvedInitial = target == null
        ? null
        : (hadTarget && editing.initialAchievement != null
            ? editing.initialAchievement!
            : _currentAchievementForSelection());
    Navigator.of(context).pop(
      _NextPlayAddResult(
        difficultyIndices: _selected.toList()..sort(),
        count: _count,
        note: _noteController.text.trim(),
        targetAchievement: target,
        initialAchievement: resolvedInitial,
        initialAchievements: target == null ? const {} : initialMap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return AppAlertDialog(
      title: Text(
        _isEditing
            ? context.l10n.nextPlayEditTitle
            : context.l10n.flowAddToPlayNext,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            Text(context.l10n.flowDifficultiesToPlayMultipleSelections),
            const SizedBox(height: 6),
            ...widget.difficulties.map((option) {
              final selected = _selected.contains(option.index);
              final isUtage = _isUtageSong || option.index == 5;
              final background = isUtage
                  ? AppColors.utageBackground(brightness: brightness)
                  : AppColors.difficultyBackgroundByIndex(
                      option.index,
                      brightness: brightness,
                    );
              final foreground = isUtage
                  ? AppColors.utageAccent(brightness: brightness)
                  : AppColors.difficultyForegroundByIndex(
                      option.index,
                      brightness: brightness,
                    );
              final suffix = option.constant == null || option.constant!.isEmpty
                  ? ''
                  : ' ${option.constant}';
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  onTap: () => setState(() {
                    if (selected) {
                      _selected.remove(option.index);
                    } else {
                      _selected.add(option.index);
                    }
                  }),
                  child: AnimatedContainer(
                    duration: AppDesignTokens.motion(
                      context,
                      const Duration(milliseconds: 200),
                    ),
                    curve: AppDesignTokens.emphasizedCurve,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: background,
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                    foregroundDecoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      border: Border.all(
                        color: selected
                            ? foreground
                            : foreground.withValues(alpha: 0),
                        width: selected ? 2.0 : 0.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedSwitcher(
                          duration: AppDesignTokens.motion(
                            context,
                            const Duration(milliseconds: 160),
                          ),
                          child: Icon(
                            selected
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            key: ValueKey(selected),
                            size: 20,
                            color: foreground,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${option.name}$suffix',
                            style: TextStyle(
                              color: foreground,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            if (!_isEditing) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: Text(context.l10n.flowNumberOfEntries)),
                  IconButton(
                    tooltip: context.l10n.flowDecreaseCount,
                    onPressed:
                        _count <= 1 ? null : () => setState(() => _count--),
                    icon: const Icon(Icons.remove_circle_outline),
                  ),
                  SizedBox(
                    width: 36,
                    child: Center(
                      child: Text(
                        '$_count',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.l10n.flowIncreaseCount,
                    onPressed:
                        _count >= 99 ? null : () => setState(() => _count++),
                    icon: const Icon(Icons.add_circle_outline),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 6),
            ..._buildTargetSection(context),
            const SizedBox(height: 10),
            TextField(
              controller: _noteController,
              maxLines: 2,
              maxLength: 100,
              decoration: InputDecoration(
                labelText: context.l10n.flowNotesOptional,
                hintText: context.l10n.flowExamplePlayWithFriends,
              ).insetLabel(context),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.featureCancel),
        ),
        FilledButton(
          onPressed: _parseTargetInput(context).error != null ? null : _submit,
          child: Text(_isEditing ? context.l10n.save : context.l10n.flowAdd),
        ),
      ],
    );
  }

  List<Widget> _buildTargetSection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final parsed = _parseTargetInput(context);
    final target = parsed.value;
    final initialAchv = _initialAchievementForSelection();
    final currentAchv = _isEditing
        ? (_cachedAchievements.isEmpty
            ? initialAchv
            : _currentAchievementForSelection())
        : initialAchv;
    final presets = <double>[
      97.0,
      99.0,
      100.0,
      100.5,
      101.0,
      if (widget.maxAchievement > 101.0) ...[200.0, 202.0],
    ];

    double progress = 0.0;
    double remaining = 0.0;
    if (target != null) {
      remaining = target - currentAchv;
      progress = remaining <= 0
          ? 1.0
          : (target <= initialAchv
              ? 0.0
              : ((currentAchv - initialAchv) / (target - initialAchv))
                  .clamp(0.0, 1.0));
    }

    return [
      TextField(
        controller: _targetController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          labelText: l10n.nextPlayTargetOptional,
          hintText: widget.maxAchievement > 101.0 ? '200.0000' : '100.5000',
          suffixText: '%',
          errorText: parsed.error,
          suffixIcon: _targetController.text.isEmpty
              ? null
              : IconButton(
                  tooltip: MaterialLocalizations.of(context).deleteButtonTooltip,
                  icon: const Icon(Icons.clear, size: 18),
                  onPressed: () => setState(() => _targetController.clear()),
                ),
        ).insetLabel(context),
      ),
      const SizedBox(height: 6),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        children: [
          for (final preset in presets)
            ChoiceChip(
              label: Text(
                '${_formatCap(preset)}%',
                style: AppTheme.number(fontSize: 12),
              ),
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              selected: target != null && (target - preset).abs() < 0.0001,
              onSelected: (selected) => setState(() {
                if (selected) {
                  _targetController.text = preset.toStringAsFixed(4);
                } else {
                  _targetController.clear();
                }
              }),
            ),
        ],
      ),
      if (target != null) ...[
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.65),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    l10n.nextPlayInitialScore(initialAchv.toStringAsFixed(4)),
                    style: AppTheme.number(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    l10n.nextPlayTargetScore(target.toStringAsFixed(4)),
                    style: AppTheme.number(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SmoothLinearProgressIndicator(
                value: progress,
                minHeight: 7,
                allowWavy: true,
                color: remaining <= 0 ? scheme.tertiary : scheme.primary,
                backgroundColor:
                    scheme.surfaceContainerHighest.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(999),
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (_isEditing)
                    Text(
                      l10n.nextPlayCurrentScore(currentAchv.toStringAsFixed(4)),
                      style: AppTheme.number(
                        fontSize: 11.5,
                        color: scheme.onSurface,
                      ),
                    ),
                  const Spacer(),
                  Text(
                    remaining <= 0
                        ? l10n.nextPlayTargetReached
                        : l10n.nextPlayRemainingScore(
                            remaining.toStringAsFixed(4),
                          ),
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: remaining <= 0 ? scheme.tertiary : scheme.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ];
  }
}
