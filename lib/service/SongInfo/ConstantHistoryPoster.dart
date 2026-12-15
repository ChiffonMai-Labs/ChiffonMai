import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../manager/Song/ChartConstantHistoryManager.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/ExportStatsUi.dart';

typedef _Column = ({
  ChartConstantHistoryEntry? jp,
  ChartConstantHistoryEntry? cn
});

/// 预览和后台导出共享同一份歌曲、难度和版本数据。
class ConstantHistoryPoster {
  final String songId;
  final String title;
  final String type;
  final String difficulty;
  final List<_Column> _columns;

  ConstantHistoryPoster({
    required this.songId,
    required this.title,
    required this.type,
    required this.difficulty,
    required List<ChartConstantHistoryEntry> jp,
    required List<ChartConstantHistoryEntry> cn,
  }) : _columns = _align(jp, cn);

  double get width => math.max(1200.0, 256 + _columns.length * 116.0);

  // 复用国服年号映射，保留独立的 PLUS 列，尤其是对应 DX 2026 的 PRiSM PLUS。
  static List<_Column> _align(
      List<ChartConstantHistoryEntry> jp, List<ChartConstantHistoryEntry> cn) {
    final columns = <_Column>[];
    var next = 0;
    for (final item in jp) {
      final id = item.version;
      final key = StringUtil.formatVersion(
          id.startsWith('maimai') ? id : 'maimai でらっくす $id');
      final match = cn.indexWhere((e) => e.label == key, next);
      if (match < 0) {
        columns.add((jp: item, cn: null));
        continue;
      }
      while (next < match) {
        columns.add((jp: null, cn: cn[next++]));
      }
      columns.add((jp: item, cn: cn[next++]));
    }
    for (final item in cn.skip(next)) {
      columns.add((jp: null, cn: item));
    }
    final first =
        columns.indexWhere((c) => c.jp?.value != null || c.cn?.value != null);
    return first > 0 ? columns.sublist(first) : columns;
  }

  Widget build(ExportImageTheme theme) => ExportPage(
        theme: theme,
        width: width,
        padding: const EdgeInsets.all(40),
        child: Builder(builder: (context) {
          final palette = ExportPalette.of(context);
          final l = context.l10n;
          return MediaQuery.withNoTextScaling(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ExportHeroSurface(
                      child: Row(children: [
                    ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: CoverUtil.buildCoverWidget(songId, 132)),
                    const SizedBox(width: 32),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text('$type   /   $difficulty',
                              style: AppTheme.number(
                                  fontSize: 30,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(title,
                                  maxLines: 1,
                                  style: AppTheme.font(
                                      fontSize: 52,
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800))),
                        ])),
                    const SizedBox(width: 36),
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(l.flowConstantHistory,
                              style: AppTheme.font(
                                  fontSize: 38,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                          const SizedBox(height: 10),
                          Text('ChiffonMai  ·  #$songId',
                              style: AppTheme.number(
                                  fontSize: 24, color: Colors.white)),
                        ]),
                  ])),
                  const SizedBox(height: 24),
                  ExportStatsPanel(
                      child: Column(children: [
                    const SizedBox(height: 24),
                    SizedBox(
                        height: 400,
                        width: double.infinity,
                        child: CustomPaint(
                            painter: _HistoryLines(_columns, palette))),
                    const SizedBox(height: 20),
                    for (final jp in [true, false])
                      _regionRow(context, jp, jp ? l.flowJapan : l.flowChina,
                          jp ? palette.accent : palette.negative),
                  ])),
                ]),
          );
        }),
      );

  Widget _regionRow(BuildContext context, bool jp, String label, Color color) {
    final p = ExportPalette.of(context);
    final entries = _columns.map((c) => jp ? c.jp : c.cn).toList();
    return Container(
      height: 104,
      decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.track, width: 2))),
      child: Row(children: [
        SizedBox(
            width: _HistoryLines.axis,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(jp ? Icons.circle_outlined : Icons.diamond,
                  size: 22, color: color),
              const SizedBox(width: 8),
              Text(label,
                  style: AppTheme.font(
                      fontSize: 24, color: color, fontWeight: FontWeight.w700)),
            ])),
        if (entries.every((e) => e == null))
          Expanded(
              child: Text(context.l10n.songConstantHistoryEmptyRegion(label),
                  textAlign: TextAlign.center,
                  style: AppTheme.font(fontSize: 23, color: p.muted)))
        else
          for (final entry in entries)
            Expanded(
                child: entry == null
                    ? const SizedBox.shrink()
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(entry.label,
                                        style: AppTheme.number(
                                            fontSize: 21, color: p.muted)))),
                            const SizedBox(height: 5),
                            Text(entry.value?.toStringAsFixed(1) ?? '—',
                                style: AppTheme.number(
                                    fontSize: 30,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        entry.value == null ? p.muted : color)),
                          ])),
      ]),
    );
  }
}

class _HistoryLines extends CustomPainter {
  static const axis = 136.0;
  final List<_Column> columns;
  final ExportPalette palette;
  _HistoryLines(this.columns, this.palette);

  @override
  void paint(Canvas canvas, Size size) {
    // 以十分位计算刻度，平直曲线也保留上下留白。
    final values = [
      for (final c in columns) ...[c.jp?.value, c.cn?.value]
    ].whereType<double>().map((v) => (v * 10).round()).toList();
    if (values.isEmpty) return;
    final low = values.reduce(math.min) - 1;
    final high = values.reduce(math.max) + 1;
    final step = ((high - low) / 6).ceil();
    final top = low + ((high - low) / step).ceil() * step;
    final dx = (size.width - axis) / columns.length;
    double x(int i) => axis + (i + 0.5) * dx;
    double y(num v) => size.height * (top - v) / (top - low);
    final grid = Paint()
      ..color = palette.track
      ..strokeWidth = 2;
    for (var v = low; v <= top; v += step) {
      canvas.drawLine(Offset(axis, y(v)), Offset(size.width, y(v)), grid);
      final label = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
              text: (v / 10).toStringAsFixed(1),
              style: AppTheme.number(fontSize: 24, color: palette.muted)))
        ..layout();
      label.paint(
          canvas, Offset(axis - 24 - label.width, y(v) - label.height / 2));
      label.dispose();
    }
    for (var i = 0; i < columns.length; i++) {
      canvas.drawLine(Offset(x(i), 0), Offset(x(i), size.height), grid);
    }

    // 区服没有对应版本时跨列连接，版本存在但定数缺失时断线。
    // 日服宽线空心圆，国服细线菱形，完全重合时也能看见两种颜色。
    for (final jp in [true, false]) {
      final ink = Paint()
        ..color = jp ? palette.accent : palette.negative
        ..strokeWidth = jp ? 10 : 5
        ..strokeCap = StrokeCap.round;
      final points = <Offset>[];
      Offset? previous;
      for (var i = 0; i < columns.length; i++) {
        final entry = jp ? columns[i].jp : columns[i].cn;
        if (entry == null) continue;
        final value = entry.value;
        if (value == null) {
          previous = null;
          continue;
        }
        final point = Offset(x(i), y(value * 10));
        if (previous != null) canvas.drawLine(previous, point, ink);
        points.add(point);
        previous = point;
      }
      for (final point in points) {
        if (jp) {
          canvas.drawCircle(point, 16, ink);
          canvas.drawCircle(point, 10, Paint()..color = palette.panel);
        } else {
          canvas.drawPath(
              Path()
                ..moveTo(point.dx, point.dy - 10)
                ..relativeLineTo(10, 10)
                ..relativeLineTo(-10, 10)
                ..relativeLineTo(-10, -10)
                ..close(),
              ink);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_HistoryLines oldDelegate) =>
      columns != oldDelegate.columns || palette != oldDelegate.palette;
}
