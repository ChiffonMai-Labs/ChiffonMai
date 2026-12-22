import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CommonWidgetUtil.dart';
import '../../widgets/AppHeader.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppUi.dart';

int normalizeAttendanceCount(int count) {
  final bounded = count.clamp(2, 100);
  return bounded.isOdd ? bounded + 1 : bounded;
}

// 用万分之一为最小单位，编辑、抽签和扇区绘制共用同一组概率。
const _total = 10000;
typedef _Choice = ({String name, int units});
typedef _WheelOptions = ({List<_Choice> items, int seconds});
typedef _Sector = ({int item, double start, double width});

String _percent(int units) =>
    (units / 100).toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

int? _parsePercent(String input) {
  final text = input.trim().replaceAll(',', '.');
  if (!RegExp(r'^(?:\d{1,3}(?:\.\d{0,2})?|\.\d{1,2})$').hasMatch(text))
    return null;
  return (double.parse(text) * 100).round();
}

_WheelOptions _defaults(BuildContext context) => (
      items: [
        (name: context.l10n.featureArcade, units: 5000),
        (name: context.l10n.flowStayHome, units: 5000)
      ],
      seconds: 4,
    );

bool _valid(List<_Choice> items) =>
    items.length >= 2 &&
    items.length <= 100 &&
    items.every((e) => e.name.isNotEmpty && e.units > 0) &&
    items.map((e) => e.name).toSet().length == items.length &&
    items.fold<int>(0, (sum, e) => sum + e.units) == _total;

// 每项至少有一个扇区。每次拆分当前最宽的扇区，再按相对位置交错排列。
// 同一选项的所有扇区角度之和始终等于设置的概率，调整格数不改变抽签权重。
List<_Sector> _sectors(List<_Choice> items, int count) {
  final parts = List.filled(items.length, 1);
  for (var n = items.length; n < count; n++) {
    var largest = 0;
    for (var i = 1; i < items.length; i++) {
      if (items[i].units * parts[largest] > items[largest].units * parts[i])
        largest = i;
    }
    parts[largest]++;
  }
  final order = [
    for (var i = 0; i < parts.length; i++)
      for (var j = 0; j < parts[i]; j++)
        (item: i, position: (j + 0.5) / parts[i]),
  ]..sort((a, b) {
      final cmp = a.position.compareTo(b.position);
      return cmp != 0 ? cmp : a.item.compareTo(b.item);
    });
  var start = 0.0;
  return order.map((entry) {
    final i = entry.item;
    final width = items[i].units / _total / parts[i];
    final sector = (item: i, start: start, width: width);
    start += width;
    return sector;
  }).toList(growable: false);
}

Color _tint(ColorScheme scheme, int index) {
  if (index == 0) return scheme.primaryContainer;
  if (index == 1) return scheme.tertiaryContainer;
  final base = HSLColor.fromColor(scheme.primary);
  return base
      .withHue((base.hue + 137.5 * index) % 360)
      .withSaturation(0.55)
      .withLightness(scheme.brightness == Brightness.dark ? .28 : .84)
      .toColor();
}

class AttendanceWheelPage extends StatefulWidget {
  const AttendanceWheelPage({super.key});
  @override
  State<AttendanceWheelPage> createState() => _AttendanceWheelPageState();
}

class _AttendanceWheelPageState extends State<AttendanceWheelPage>
    with SingleTickerProviderStateMixin {
  static const _countKey = 'attendance_wheel_region_count';
  static const _firstKey = 'attendance_wheel_first';
  static const _secondKey = 'attendance_wheel_second';
  static const _shareKey = 'attendance_wheel_share';
  static const _secondsKey = 'attendance_wheel_seconds';
  static const _optionsKey = 'attendance_wheel_options_v2';
  late _WheelOptions _options;
  late List<_Sector> _layout;
  int get _minCount => normalizeAttendanceCount(_options.items.length);
  final _random = math.Random.secure();
  late final AnimationController _controller;
  Animation<double> _rotation = const AlwaysStoppedAnimation(0);
  SharedPreferences? _prefs;
  int _count = 20;
  int? _result;
  int? _target;
  double _angle = 0;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: const Duration(seconds: 4))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && mounted) {
              // 停转后将角度规范化到 [0, 2π)，避免多轮旋转后产生浮点累积误差。
              const fullTurn = math.pi * 2;
              final normalized = _rotation.value % fullTurn;
              setState(() {
                _angle = normalized;
                _rotation = AlwaysStoppedAnimation(normalized);
                _result = _target;
              });
            }
          });
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final defaults = _defaults(context);
    final count = normalizeAttendanceCount(prefs.getInt(_countKey) ?? 20);
    final saved = prefs.getString(_optionsKey);
    var options = defaults;
    if (saved != null) {
      try {
        final data = jsonDecode(saved) as Map<String, dynamic>;
        final entries = [
          for (final row in data['items'] as List)
            (name: (row['name'] as String).trim(), units: row['units'] as int)
        ];
        if (_valid(entries))
          options = (
            items: entries,
            seconds: (data['seconds'] as int).clamp(1, 8).toInt()
          );
      } catch (e) {
        debugPrint('读取转盘设置失败，使用默认选项：$e');
      }
    } else {
      // 沿用旧版实际展示的格数比例，避免升级后抽签概率变化。
      final share = prefs.getDouble(_shareKey) ?? 0.5;
      final slots = (share * count).round().clamp(1, count - 1);
      final firstUnits = (slots * _total / count).round();
      final entries = [
        for (final (i, key) in [_firstKey, _secondKey].indexed)
          (
            name: (prefs.getString(key) ?? '').trim().isEmpty
                ? defaults.items[i].name
                : prefs.getString(key)!.trim(),
            units: i == 0 ? firstUnits : _total - firstUnits
          ),
      ];
      if (_valid(entries))
        options = (
          items: entries,
          seconds: (prefs.getInt(_secondsKey) ?? 4).clamp(1, 8).toInt()
        );
    }
    setState(() {
      _prefs = prefs;
      _options = options;
      _count = math.max(count, _minCount);
      _resetWheel();
    });
    if (saved == null) await _saveOptions();
  }

  Future<void> _saveOptions() async {
    await _prefs!.setString(
        _optionsKey,
        jsonEncode({
          'seconds': _options.seconds,
          'items': [
            for (final item in _options.items)
              {'name': item.name, 'units': item.units}
          ],
        }));
  }

  Future<void> _customize() async {
    if (_prefs == null || _controller.isAnimating) return;
    final options = await showDialog<_WheelOptions>(
      context: context,
      builder: (_) => _WheelSettingsDialog(initial: _options),
    );
    if (!mounted || options == null) return;
    setState(() {
      _options = options;
      _count = math.max(_count, _minCount);
      _resetWheel();
    });
    await Future.wait([_saveOptions(), _prefs!.setInt(_countKey, _count)]);
  }

  void _resetWheel() {
    _layout = _sectors(_options.items, _count);
    _result = null;
    _target = null;
    _angle = 0;
    _rotation = const AlwaysStoppedAnimation(0);
  }

  void _setCount(int value) {
    if (_controller.isAnimating || _prefs == null) return;
    setState(() {
      _count = normalizeAttendanceCount(value);
      _resetWheel();
    });
    _prefs!.setInt(_countKey, _count);
  }

  void _spin() {
    if (_controller.isAnimating || _prefs == null) return;
    var ticket = _random.nextInt(_total);
    final winner = _options.items.indexWhere((item) {
      ticket -= item.units;
      return ticket < 0;
    });
    final matches = _layout.where((s) => s.item == winner).toList();
    final sector = matches[_random.nextInt(matches.length)];
    const fullTurn = math.pi * 2;
    final point =
        sector.start + sector.width * (.2 + .6 * _random.nextDouble());
    final targetAngle = (1 - point) * fullTurn;
    _controller.duration = Duration(seconds: _options.seconds);
    final extraTurns = _options.seconds + _random.nextInt(3);
    final end = _angle +
        extraTurns * fullTurn +
        (targetAngle - _angle % fullTurn + fullTurn) % fullTurn;
    setState(() {
      _result = null;
      _target = winner;
      _rotation = Tween<double>(begin: _angle, end: end).animate(
          CurvedAnimation(parent: _controller, curve: Curves.easeOutQuart));
      _controller.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final spinning = _controller.isAnimating;
    final l = context.l10n;
    if (_prefs == null) return const Center(child: CircularProgressIndicator());
    final items = _options.items;
    return Scaffold(
        resizeToAvoidBottomInset: false,
        backgroundColor: Colors.transparent,
        body: Stack(fit: StackFit.expand, children: [
          ColoredBox(color: scheme.surface),
          CommonWidgetUtil.buildCommonBgWidget(),
          CommonWidgetUtil.buildCommonChiffonBgWidget(context),
          Column(children: [
            AppHeader(title: l.featureArcadeRoulette, actions: [
              IconButton(
                  tooltip: l.wheelSettings,
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: spinning || _prefs == null ? null : _customize),
            ]),
            Expanded(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(children: [
                      Text(l.wheelHint,
                          textAlign: TextAlign.center,
                          style: TextStyle(color: scheme.onSurfaceVariant)),
                      const SizedBox(height: 20),
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(context.l10n.flowSegments),
                            const SizedBox(width: 12),
                            IconButton(
                                tooltip: context.l10n.flowFewerSegments,
                                onPressed: spinning ||
                                        _prefs == null ||
                                        _count <= _minCount
                                    ? null
                                    : () => _setCount(_count - 2),
                                icon: const Icon(Icons.remove)),
                            SizedBox(
                                width: 48,
                                child: Text('$_count',
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge)),
                            IconButton(
                                tooltip: context.l10n.flowMoreSegments,
                                onPressed:
                                    spinning || _prefs == null || _count >= 100
                                        ? null
                                        : () => _setCount(_count + 2),
                                icon: const Icon(Icons.add)),
                          ]),
                      Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            for (final (i, item) in items.indexed)
                              Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                      color: _tint(scheme, i),
                                      borderRadius: BorderRadius.circular(16)),
                                  child: Text(
                                      '${item.name}  ${_percent(item.units)}%',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSurface))),
                          ]),
                      const SizedBox(height: 20),
                      ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: AspectRatio(
                              aspectRatio: 1,
                              child: Stack(
                                  alignment: Alignment.topCenter,
                                  children: [
                                    Positioned.fill(
                                        child: Padding(
                                            padding: const EdgeInsets.all(12),
                                            child: AnimatedBuilder(
                                                animation: _controller,
                                                builder: (_, child) =>
                                                    Transform.rotate(
                                                        angle: _rotation.value,
                                                        child: child),
                                                child: RepaintBoundary(
                                                    child: CustomPaint(
                                                        painter: _WheelPainter(
                                                            items,
                                                            _layout,
                                                            scheme)))))),
                                    Icon(Icons.arrow_drop_down,
                                        size: 48, color: scheme.primary),
                                  ]))),
                      const SizedBox(height: 20),
                      Semantics(
                          liveRegion: true,
                          child: Text(
                              _result == null
                                  ? (spinning
                                      ? context.l10n.flowSpinning
                                      : context.l10n.flowStartWhenYouAreReady)
                                  : l.flowThisSpinP0(items[_result!].name),
                              style: Theme.of(context).textTheme.titleLarge)),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                          onPressed: spinning || _prefs == null ? null : _spin,
                          icon: const Icon(Icons.casino_outlined),
                          label: Text(context.l10n.flowSpin)),
                    ])))
          ])
        ]));
  }
}

class _WheelPainter extends CustomPainter {
  final List<_Choice> items;
  final List<_Sector> sectors;
  final ColorScheme scheme;
  _WheelPainter(this.items, this.sectors, this.scheme);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);
    for (final sector in sectors) {
      final i = sector.item;
      final sweep = math.pi * 2 * sector.width;
      final start = -math.pi / 2 + sector.start * math.pi * 2;
      canvas.drawArc(
          rect, start, sweep, true, Paint()..color = _tint(scheme, i));
      canvas.drawLine(
          center,
          center + Offset(math.cos(start), math.sin(start)) * radius,
          Paint()
            ..color = scheme.outlineVariant
            ..strokeWidth = 1);
      final angle = start + sweep / 2;
      final labelRadius = radius * (sectors.length > 50 ? .88 : .83);
      if (sweep * labelRadius < 6) continue;
      final fontSize = (sweep * labelRadius * .8).clamp(5.0, 12.0);
      final painter = TextPainter(
          text: TextSpan(
              text: items[i].name,
              style: AppTheme.font(
                  color: scheme.onSurface,
                  fontSize: fontSize,
                  height: 1,
                  fontWeight: FontWeight.bold)),
          textDirection: TextDirection.ltr)
        ..layout();
      // 长名称沿半径向内延伸，保留外圈边距并避免挤到圆心。
      final scale = math.min(1.0, radius * .68 / math.max(1.0, painter.width));
      final distance =
          math.min(labelRadius, radius * .95 - painter.width * scale / 2);
      canvas.save();
      final labelCenter =
          center + Offset(math.cos(angle), math.sin(angle)) * distance;
      canvas.translate(labelCenter.dx, labelCenter.dy);
      canvas.rotate(angle);
      canvas.scale(scale);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
      painter.dispose();
    }
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = scheme.outlineVariant
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    canvas.drawCircle(center, radius * .09, Paint()..color = scheme.primary);
  }

  @override
  bool shouldRepaint(_WheelPainter oldDelegate) =>
      sectors != oldDelegate.sectors || scheme != oldDelegate.scheme;
}

class _Draft {
  String name;
  String percent;
  _Draft(this.name, this.percent);
  int get units => _parsePercent(percent) ?? 0;
}

class _WheelSettingsDialog extends StatefulWidget {
  final _WheelOptions initial;
  const _WheelSettingsDialog({required this.initial});

  @override
  State<_WheelSettingsDialog> createState() => _WheelSettingsDialogState();
}

class _WheelSettingsDialogState extends State<_WheelSettingsDialog> {
  late List<_Draft> _rows;
  late int _seconds;
  int _revision = 0;
  bool _showError = false;

  @override
  void initState() {
    super.initState();
    _fill(widget.initial);
  }

  void _fill(_WheelOptions options) {
    _rows = [
      for (final item in options.items) _Draft(item.name, _percent(item.units))
    ];
    _seconds = options.seconds;
    _showError = false;
  }

  void _equalize() {
    FocusScope.of(context).unfocus();
    setState(() {
      for (final (i, row) in _rows.indexed) {
        row.percent = _percent(
            _total ~/ _rows.length + (i < _total % _rows.length ? 1 : 0));
      }
      _revision++;
    });
  }

  void _save() {
    final items = [
      for (final row in _rows) (name: row.name.trim(), units: row.units)
    ];
    if (!_valid(items)) {
      setState(() => _showError = true);
      return;
    }
    Navigator.pop(context, (items: items, seconds: _seconds));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final sum = _rows.fold<int>(0, (total, row) => total + row.units);
    final valid = _valid(
        [for (final row in _rows) (name: row.name.trim(), units: row.units)]);
    return AppAlertDialog(
      title: Text(l.wheelSettings),
      scrollable: true,
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in _rows.indexed)
              Padding(
                key: ObjectKey(row),
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(children: [
                  Expanded(
                    child: TextFormField(
                      initialValue: row.name,
                      maxLength: 12,
                      textInputAction: TextInputAction.next,
                      decoration: InputDecoration(
                              labelText: '${l.wheelName} ${index + 1}',
                              counterText: '')
                          .insetLabel(context),
                      onChanged: (value) => setState(() => row.name = value),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                      width: 94,
                      child: TextFormField(
                        key: ValueKey(_revision),
                        initialValue: row.percent,
                        maxLength: 6,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                                labelText: l.wheelProbability,
                                suffixText: '%',
                                counterText: '')
                            .insetLabel(context),
                        onChanged: (value) =>
                            setState(() => row.percent = value),
                      )),
                  IconButton(
                    tooltip: l.flowDelete,
                    icon: const Icon(Icons.remove_circle_outline, size: 20),
                    onPressed: _rows.length <= 2
                        ? null
                        : () => setState(() => _rows.remove(row)),
                  ),
                ]),
              ),
            Wrap(alignment: WrapAlignment.spaceBetween, children: [
              TextButton.icon(
                  onPressed: _rows.length >= 100
                      ? null
                      : () => setState(() {
                            _rows.add(_Draft('',
                                sum < _total ? _percent(_total - sum) : ''));
                          }),
                  icon: const Icon(Icons.add),
                  label: Text(l.wheelAdd)),
              TextButton(onPressed: _equalize, child: Text(l.wheelEqual)),
            ]),
            Text('${l.wheelSum}  ${_percent(sum)}% / 100%',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: sum == _total ? scheme.primary : scheme.error)),
            if (_showError && !valid)
              Text(l.wheelInvalid,
                  style: TextStyle(color: scheme.error, fontSize: 12)),
            const SizedBox(height: 12),
            Text(
                '${l.wheelDuration}  ·  ${l.flowP0Seconds2(_seconds.toString())}',
                style: Theme.of(context).textTheme.titleSmall),
            Slider(
                min: 1,
                max: 8,
                divisions: 7,
                value: _seconds.toDouble(),
                onChanged: (value) => setState(() => _seconds = value.round())),
            Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                    onPressed: () => setState(() => _fill(_defaults(context))),
                    icon: const Icon(Icons.restore),
                    label: Text(l.restoreDefaults))),
          ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
