import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simai_flutter/simai_flutter.dart';

import '../l10n/LocalizationsExtension.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/StringUtil.dart';
import 'AppDialogs.dart';
import 'AppToast.dart';
import 'AppUi.dart';
import 'ChartPlayToolsAction.dart' show resolveChartPlayerDarkTheme;
import 'MarqueeText.dart';

/// 格式化谱面时间段笔记的秒数为 `m:ss.cc`。
String formatChartTimedNoteTime(double seconds) {
  final ticks = (seconds * 100).round();
  final sec = (ticks ~/ 100 % 60).toString().padLeft(2, '0');
  final fraction = (ticks % 100).toString().padLeft(2, '0');
  return '${ticks ~/ 6000}:$sec.$fraction';
}

/// 时间和播放器共用谱面秒数，左闭右开，暂停、变速和拖动都无需独立计时。
class ChartTimedNote {
  final double start;
  final double end;
  final String text;

  const ChartTimedNote({
    required this.start,
    required this.end,
    required this.text,
  });

  double get duration => (end - start).clamp(0.0, double.infinity);

  factory ChartTimedNote.fromJson(Map<String, dynamic> json) => ChartTimedNote(
        start: (json['start'] as num).toDouble(),
        end: (json['end'] as num).toDouble(),
        text: (json['text'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'start': start,
        'end': end,
        'text': text,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChartTimedNote &&
          start == other.start &&
          end == other.end &&
          text == other.text;

  @override
  int get hashCode => Object.hash(start, end, text);
}

/// 谱面时间段笔记状态与交互控制器，供标题跑马灯与 AppBar 操作按钮共享。
class ChartTimedNotesController extends ChangeNotifier {
  ChartTimedNotesController({
    required this.controller,
    required this.storageKey,
  }) {
    controller.timeNotifier.addListener(_onTime);
    _load();
  }

  final SimaiPlayerController controller;
  final String storageKey;

  final List<ChartTimedNote> _notes = <ChartTimedNote>[];
  ChartTimedNote? _active;
  bool _busy = false;
  bool _loaded = false;
  bool _disposed = false;

  List<ChartTimedNote> get notes => List.unmodifiable(_notes);
  ChartTimedNote? get active => _active;
  bool get loaded => _loaded;

  bool _available(bool Function() canInteract) => !_disposed && canInteract();

  @override
  void dispose() {
    _disposed = true;
    controller.timeNotifier.removeListener(_onTime);
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed) return;
      final raw = prefs.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final entries = (jsonDecode(raw) as List)
            .map((e) =>
                ChartTimedNote.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
          ..sort((a, b) => a.start.compareTo(b.start));
        _notes
          ..clear()
          ..addAll(entries);
      }
      _loaded = true;
      _active = _noteAt(controller.timeNotifier.value);
      notifyListeners();
    } catch (_) {
      if (!_disposed) {
        AppToast.show('未能读取时间段笔记，请重新打开谱面', tone: AppToastTone.error);
      }
    }
  }

  // 播放时只在跨过笔记边界时通知标题与按钮重建，不重建游戏和时间轴。
  ChartTimedNote? _noteAt(double time) {
    int low = 0, high = _notes.length;
    while (low < high) {
      final mid = (low + high) ~/ 2;
      if (_notes[mid].start <= time) {
        low = mid + 1;
      } else {
        high = mid;
      }
    }
    if (low == 0) return null;
    final note = _notes[low - 1];
    return time < note.end ? note : null;
  }

  void _onTime() {
    if (_disposed || _notes.isEmpty) return;
    final now = controller.timeNotifier.value;
    final active = _active;
    if (active != null && now >= active.start && now < active.end) return;
    final next = _noteAt(now);
    if (next != active) {
      _active = next;
      notifyListeners();
    }
  }

  Future<void> manage(
    BuildContext context, {
    required bool Function() canInteract,
  }) async {
    if (!_loaded || _busy || !_available(canInteract)) return;
    final total = controller.chartInfo.totalDuration;
    if (!total.isFinite || total <= 0) return;
    _busy = true;
    final playing = controller.isPlaying;
    var loopStarted = false;
    try {
      await controller.pause();
      if (!context.mounted || !_available(canInteract)) return;
      final now = controller.chartTime.clamp(0.0, total).toDouble();
      final activeLoop = controller.loop;
      final darkTheme = resolveChartPlayerDarkTheme(context);
      final action = await showDialog<({double? jump, ChartTimedNote? loop})>(
        context: context,
        builder: (_) => Theme(
          data: darkTheme,
          child: _NoteDialog(
            notes: List.of(_notes),
            now: now,
            total: total,
            storageKey: storageKey,
            activeLoop: activeLoop,
            onSaved: (notes) {
              if (!_available(canInteract)) return;
              _notes
                ..clear()
                ..addAll(notes);
              _active = _noteAt(controller.chartTime);
              notifyListeners();
            },
          ),
        ),
      );
      if (action != null && _available(canInteract)) {
        if (action.loop != null) {
          final target = action.loop!;
          final hasNotes = controller.chart.noteCollections.any(
            (n) => n.isNotEmpty && n.time >= target.start && n.time < target.end,
          );
          if (hasNotes) {
            loopStarted = true;
            await controller.startLoop(
              target.start,
              target.end,
              controller.playbackRate,
              controller.progressive,
              twoBeats: controller.leadIn,
            );
            if (context.mounted && !_disposed) {
              AppToast.show(
                context.l10n.chartTimedNoteLoopStarted,
                tone: AppToastTone.success,
              );
            }
          } else if (context.mounted && !_disposed) {
            AppToast.show(
              context.l10n.chartPracticeNoNotes,
              tone: AppToastTone.warning,
            );
          }
        } else if (action.jump != null) {
          await controller.seek(action.jump!);
        }
      }
    } finally {
      _busy = false;
      if (!loopStarted &&
          playing &&
          context.mounted &&
          _available(canInteract) &&
          ModalRoute.of(context)?.isCurrent == true &&
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        await controller.play();
      }
    }
  }
}

/// 谱面播放器预览标题栏：平时显示曲名，播放至笔记区间时滚动显示笔记内容。
class ChartTimedNotes extends StatelessWidget {
  const ChartTimedNotes({
    super.key,
    required this.notesController,
  });

  final ChartTimedNotesController notesController;

  static String storageKeyFor({
    required String songId,
    required String songType,
    required String inote,
    required String chartText,
  }) {
    // 自定义导入共用 custom 标识，按实际谱面区分，避免不同文件串笔记。
    final id = songId.isEmpty || songId == 'custom'
        ? sha256.convert(utf8.encode(chartText.trim())).toString()
        : songId;
    return 'chart_timed_notes_v1_${id}_${StringUtil.getTypeDisplay(songType)}_$inote';
  }

  /// 读取指定谱面的时间段笔记列表（解析失败时返回空列表）。
  static Future<List<ChartTimedNote>> loadNotes(String storageKey) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(storageKey);
      if (raw == null || raw.isEmpty) return const [];
      final entries = (jsonDecode(raw) as List)
          .whereType<Map>()
          .map((e) => ChartTimedNote.fromJson(Map<String, dynamic>.from(e)))
          .toList()
        ..sort((a, b) => a.start.compareTo(b.start));
      return entries;
    } catch (_) {
      return const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: notesController,
      builder: (context, _) {
        final note = notesController.active;
        final title = notesController.controller.title ?? '';
        return note == null
            ? MarqueeText(
                text: title,
                style: DefaultTextStyle.of(context).style,
              )
            : MarqueeText(
                key: ValueKey(note),
                text: note.text,
                style: const TextStyle(
                  color: Colors.amberAccent,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
                pauseDuration: const Duration(milliseconds: 350),
                scrollDuration: Duration(
                  milliseconds: ((note.end - note.start) * 800)
                      .round()
                      .clamp(900, 6500)
                      .toInt(),
                ),
              );
      },
    );
  }
}

/// 谱面播放器 AppBar 右侧「谱面笔记」操作按钮，样式与练习/源码/设置按钮一致。
class ChartTimedNotesAction extends StatelessWidget {
  const ChartTimedNotesAction({
    super.key,
    required this.style,
    required this.notesController,
    required this.canInteract,
  });

  final ButtonStyle style;
  final ChartTimedNotesController notesController;
  final bool Function() canInteract;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: notesController,
        builder: (context, _) {
          final hasActive = notesController.active != null;
          final buttonStyle = hasActive
              ? style.copyWith(
                  foregroundColor:
                      const WidgetStatePropertyAll(Colors.amberAccent),
                  backgroundColor: WidgetStatePropertyAll(
                    Colors.amberAccent.withValues(alpha: 0.16),
                  ),
                )
              : style;
          return SizedBox.square(
            dimension: 38,
            child: IconButton(
              style: buttonStyle,
              tooltip: context.l10n.flowChartNotes,
              icon: Icon(
                notesController.notes.isEmpty
                    ? Icons.note_add_outlined
                    : Icons.sticky_note_2_outlined,
                size: 20,
              ),
              onPressed: notesController.loaded
                  ? () => notesController.manage(
                        context,
                        canInteract: canInteract,
                      )
                  : null,
            ),
          );
        },
      );
}

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.notes,
    required this.total,
    required this.now,
    required this.storageKey,
    required this.onSaved,
    this.activeLoop,
  });

  final List<ChartTimedNote> notes;
  final double total;
  final double now;
  final String storageKey;
  final ({double start, double end})? activeLoop;
  final ValueChanged<List<ChartTimedNote>> onSaved;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _start = TextEditingController();
  final _end = TextEditingController();
  final _text = TextEditingController();
  late bool _editing;
  ChartTimedNote? _original;
  String? _error;
  bool _saving = false;
  bool _confirmDelete = false;

  @override
  void initState() {
    super.initState();
    _editing = widget.notes.isEmpty;
    if (_editing) _prepare(null);
  }

  @override
  void dispose() {
    _start.dispose();
    _end.dispose();
    _text.dispose();
    super.dispose();
  }

  double _defaultStartForNow() {
    // 向下取整，暂停时新增的笔记也能立即命中当前时刻。
    var start = widget.now >= widget.total
        ? (widget.total - 5).clamp(0.0, widget.total).toDouble()
        : (widget.now * 100).floor() / 100;
    for (final saved in widget.notes) {
      if (saved.start <= start && start < saved.end) start = saved.end;
    }
    return start.clamp(0.0, widget.total).toDouble();
  }

  double _nextLimitAfter(double start) {
    final others = widget.notes.where((n) => n != _original);
    return others
            .where((n) => n.start > start)
            .map((n) => n.start)
            .fold<double?>(
                null, (minVal, v) => minVal == null || v < minVal ? v : minVal) ??
        widget.total;
  }

  void _prepare(ChartTimedNote? note) {
    _editing = true;
    _original = note;
    _error = null;
    _confirmDelete = false;
    final start = _defaultStartForNow();
    final limit = _nextLimitAfter(start);
    _start.text = (note?.start ?? start).toStringAsFixed(2);
    _end.text = (note?.end ?? (start + 5).clamp(0.0, limit)).toStringAsFixed(2);
    _text.text = note?.text ?? '';
  }

  void _applyStartFromNow() {
    final start = _defaultStartForNow();
    final limit = _nextLimitAfter(start);
    final end = (start + 5).clamp(start, limit).toDouble();
    setState(() {
      _start.text = start.toStringAsFixed(2);
      _end.text = end.toStringAsFixed(2);
      _error = null;
    });
  }

  void _applyDuration(double seconds) {
    final baseStart = _read(_start) ?? _defaultStartForNow();
    final clampedStart = baseStart.clamp(0.0, widget.total).toDouble();
    final limit = _nextLimitAfter(clampedStart);
    final nextEnd = (clampedStart + seconds).clamp(clampedStart, limit).toDouble();
    setState(() {
      _start.text = clampedStart.toStringAsFixed(2);
      _end.text = nextEnd.toStringAsFixed(2);
      _error = null;
    });
  }

  void _close([({double? jump, ChartTimedNote? loop})? result]) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(result);
  }

  double? _read(TextEditingController field) {
    final value = double.tryParse(field.text.trim().replaceAll(',', '.'));
    if (value == null || !value.isFinite) return null;
    return double.parse(value.toStringAsFixed(2));
  }

  Future<void> _save({bool remove = false}) async {
    if (_saving) return;
    final notes = List<ChartTimedNote>.of(widget.notes)..remove(_original);
    if (!remove) {
      final start = _read(_start);
      final end = _read(_end);
      final text = _text.text.trim();
      if (start == null ||
          end == null ||
          start < 0 ||
          start >= end ||
          end > double.parse(widget.total.toStringAsFixed(2))) {
        setState(() => _error =
            '请填写 0 至 ${widget.total.toStringAsFixed(2)} 秒内的时间，结束应晚于开始。');
        return;
      }
      if (text.isEmpty) {
        setState(() => _error = '请填写笔记内容');
        return;
      }
      final conflict =
          notes.where((n) => start < n.end && end > n.start).firstOrNull;
      if (conflict != null) {
        setState(() => _error =
            '与 ${formatChartTimedNoteTime(conflict.start)} – ${formatChartTimedNoteTime(conflict.end)} 的笔记重叠，请调整时间。');
        return;
      }
      notes.add(ChartTimedNote(start: start, end: end, text: text));
      notes.sort((a, b) => a.start.compareTo(b.start));
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final ok = notes.isEmpty
          ? await prefs.remove(widget.storageKey)
          : await prefs.setString(
              widget.storageKey,
              jsonEncode([for (final n in notes) n.toJson()]),
            );
      if (!ok) throw StateError('写入笔记失败');
      widget.onSaved(notes);
      if (mounted && ModalRoute.of(context)?.isCurrent == true) _close();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _confirmDelete = false;
        _error = context.l10n.helpNote;
      });
    }
  }

  @override
  Widget build(BuildContext context) =>
      PopScope<({double? jump, ChartTimedNote? loop})>(
        canPop: !_saving,
        child: _buildDialog(context),
      );

  Widget _buildDialog(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;

    if (!_editing) {
      return AppAlertDialog(
        icon: appDialogIconTile(Icons.sticky_note_2_outlined, scheme.primary),
        title: const Text('时间段笔记'),
        subtitle:
            '共 ${widget.notes.length} 条 · 当前 ${formatChartTimedNoteTime(widget.now)}',
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (idx, note) in widget.notes.indexed) ...[
              if (idx > 0) const SizedBox(height: 8),
              Builder(builder: (context) {
                final isCurrent =
                    note.start <= widget.now && widget.now < note.end;
                return Material(
                  color: isCurrent
                      ? scheme.primaryContainer
                          .withValues(alpha: dark ? 0.45 : 0.65)
                      : AppSurfaces.inset(context),
                  shape: RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusMedium),
                    side: isCurrent
                        ? BorderSide(
                            color: scheme.primary.withValues(alpha: 0.35))
                        : BorderSide.none,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => setState(() => _prepare(note)),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      '${formatChartTimedNoteTime(note.start)} – ${formatChartTimedNoteTime(note.end)}',
                                      style: AppTheme.number(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: isCurrent
                                            ? scheme.onPrimaryContainer
                                            : scheme.primary,
                                      ),
                                    ),
                                    Text(
                                      '${note.duration.toStringAsFixed(1)}s',
                                      style: AppTheme.number(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: isCurrent
                                            ? scheme.onPrimaryContainer
                                                .withValues(alpha: 0.75)
                                            : scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    if (isCurrent)
                                      AppBadge(
                                        text: '当前',
                                        background: scheme.primary,
                                        foreground: scheme.onPrimary,
                                        numeric: false,
                                        centered: true,
                                        fontSize: 10,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  note.text,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    height: 1.4,
                                    color: isCurrent
                                        ? scheme.onPrimaryContainer
                                        : scheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          _timedNoteActionBtn(
                            context: context,
                            icon: Icons.repeat_rounded,
                            tooltip: context.l10n.chartTimedNoteLoop,
                            highlighted: widget.activeLoop != null &&
                                (widget.activeLoop!.start - note.start).abs() <
                                    0.05 &&
                                (widget.activeLoop!.end - note.end).abs() <
                                    0.05,
                            onTap: () => _close((jump: null, loop: note)),
                          ),
                          const SizedBox(width: 6),
                          _timedNoteActionBtn(
                            context: context,
                            icon: Icons.play_arrow_rounded,
                            tooltip: '跳到笔记开头',
                            onTap: () => _close((jump: note.start, loop: null)),
                          ),
                          const SizedBox(width: 6),
                          _timedNoteActionBtn(
                            context: context,
                            icon: Icons.edit_outlined,
                            tooltip: '编辑',
                            onTap: () => setState(() => _prepare(note)),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
        actions: [
          TextButton(onPressed: () => _close(), child: const Text('关闭')),
          FilledButton(
            onPressed: () => setState(() => _prepare(null)),
            child: const Text('新增笔记'),
          ),
        ],
      );
    }

    if (_confirmDelete) {
      return AppDialog(
        title: '删除这条笔记？',
        tone: AppDialogTone.warning,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Text(
                '${formatChartTimedNoteTime(_original!.start)} – ${formatChartTimedNoteTime(_original!.end)}',
                style: AppTheme.number(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _original!.text,
              style: TextStyle(
                fontSize: 14,
                height: 1.45,
                color: scheme.onSurface,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed:
                _saving ? null : () => setState(() => _confirmDelete = false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: _saving ? null : () => _save(remove: true),
            child: const Text('删除'),
          ),
        ],
      );
    }

    final start = _read(_start);
    final end = _read(_end);
    final validRange = start != null &&
        end != null &&
        start.isFinite &&
        end.isFinite &&
        start < end;
    final sliderValues = validRange
        ? RangeValues(
            start.clamp(0.0, widget.total).toDouble(),
            end.clamp(0.0, widget.total).toDouble(),
          )
        : RangeValues(0, widget.total);

    Widget quickChip(String label, VoidCallback onTap) => PressScale(
          scale: 0.94,
          child: InkWell(
            onTap: _saving ? null : onTap,
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppSurfaces.card(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
              child: Text(
                label,
                style: AppTheme.number(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.primary,
                ),
              ),
            ),
          ),
        );

    return AppAlertDialog(
      icon: appDialogIconTile(Icons.edit_note_rounded, scheme.primary),
      title: Text(_original == null ? '新增时间段笔记' : '编辑时间段笔记'),
      subtitle:
          '当前位置 ${formatChartTimedNoteTime(widget.now)} / ${formatChartTimedNoteTime(widget.total)}',
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ① 时间区间凹槽卡
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.schedule_rounded,
                        size: 15, color: scheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        validRange
                            ? '${formatChartTimedNoteTime(start)} → ${formatChartTimedNoteTime(end)}'
                            : '--',
                        style: AppTheme.number(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    if (validRange)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusPill),
                        ),
                        child: Text(
                          '${(end - start).toStringAsFixed(2)}s',
                          style: AppTheme.number(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _secondsField(_start, '开始（秒）')),
                    const SizedBox(width: 10),
                    Expanded(child: _secondsField(_end, '结束（秒）')),
                  ],
                ),
                const SizedBox(height: 4),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: scheme.primary,
                    inactiveTrackColor: AppSurfaces.track(context),
                    thumbColor: scheme.primary,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                  ),
                  child: RangeSlider(
                    max: widget.total,
                    values: sliderValues,
                    onChanged: _saving
                        ? null
                        : (v) => setState(() {
                              _start.text = v.start.toStringAsFixed(2);
                              _end.text = v.end.toStringAsFixed(2);
                              _error = null;
                            }),
                  ),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    quickChip('从当前开始', _applyStartFromNow),
                    quickChip('+3s', () => _applyDuration(3)),
                    quickChip('+5s', () => _applyDuration(5)),
                    quickChip('+10s', () => _applyDuration(10)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // ② 笔记内容输入框
          TextField(
            controller: _text,
            enabled: !_saving,
            minLines: 2,
            maxLines: 3,
            maxLength: 60,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: '笔记内容',
              hintText: '例如：左手接滑条，右手提前换位',
              fillColor: AppSurfaces.inset(context),
            ).insetLabel(context),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.error.withValues(alpha: 0.12),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 16, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(fontSize: 12.5, color: scheme.error),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (_original != null)
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    setState(() => _confirmDelete = true);
                  },
            style: TextButton.styleFrom(foregroundColor: scheme.error),
            child: const Text('删除'),
          ),
        TextButton(
          onPressed: _saving
              ? null
              : () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  if (widget.notes.isNotEmpty) {
                    setState(() {
                      _editing = false;
                      _error = null;
                    });
                  } else {
                    _close();
                  }
                },
          child: Text(widget.notes.isNotEmpty ? '返回' : '取消'),
        ),
        FilledButton(
          onPressed: _saving ? null : () => _save(),
          child: const Text('保存'),
        ),
      ],
    );
  }

  Widget _timedNoteActionBtn({
    required BuildContext context,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: PressScale(
        scale: 0.9,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: highlighted
                  ? scheme.primary
                  : AppSurfaces.card(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Icon(
              icon,
              size: 18,
              color: highlighted ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _secondsField(TextEditingController controller, String label) {
    final scheme = Theme.of(context).colorScheme;
    return TextField(
      controller: controller,
      enabled: !_saving,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      style: AppTheme.number(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        fillColor: AppSurfaces.card(context),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      ).insetLabel(context),
      onChanged: (_) => setState(() => _error = null),
    );
  }
}
