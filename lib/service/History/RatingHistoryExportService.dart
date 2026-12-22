import 'dart:io';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ExportUserInfoWidget.dart';
import '../../utils/ImageEncodeUtil.dart';
import '../../utils/PosterExportUtil.dart';
import '../../widgets/ExportStatsUi.dart';
import '../../widgets/HistoryLineChart.dart';
import 'ChartHistoryCore.dart';

/// Rating 历史导出图片：头部玩家信息、概览数值、趋势曲线和最近的记录点。
///
/// 预览和正式导出共用 [buildExportWidget]，保证导出抽屉里看到的就是最终效果。
class RatingHistoryExportService {
  RatingHistoryExportService._();

  static const double _width = 1200;

  /// 导出图里最多列出的记录点数量（最新的在前）。
  static const int _maxListedPoints = 30;

  static Future<File?> convertToImage(
    BuildContext context, {
    required List<RatingPoint> points,
    required String rangeLabel,
    int? jpegQuality,
    ExportImageTheme theme = ExportImageTheme.light,
  }) async {
    if (points.isEmpty) return null;
    OverlayEntry? overlayEntry;
    var overlayInserted = false;
    try {
      final hasPermission = await PosterExportUtil.requestStoragePermission(
          includeVideos: true);
      final globalKey = GlobalKey();
      overlayEntry = OverlayEntry(
        builder: (overlayContext) => Positioned(
          left: -9999,
          top: -9999,
          width: _width,
          child: Material(
            type: MaterialType.transparency,
            child: RepaintBoundary(
              key: globalKey,
              child: buildExportWidget(overlayContext,
                  points: points, rangeLabel: rangeLabel, theme: theme),
            ),
          ),
        ),
      );
      await ExportUserInfoWidget.precacheFrame(context);
      if (!context.mounted) return null;
      Overlay.of(context).insert(overlayEntry);
      overlayInserted = true;
      await ImageEncodeUtil.waitForRender(settle: const Duration(milliseconds: 600));

      final boundary = globalKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        overlayEntry.remove();
        overlayInserted = false;
        return null;
      }
      final encoded = await ImageEncodeUtil.encodeBoundary(boundary,
          jpegQuality: jpegQuality);
      overlayEntry.remove();
      overlayInserted = false;
      return await PosterExportUtil.saveImageToGallery(
        encoded.bytes,
        hasPermission,
        filePrefix: 'chiffonmai_rating_history',
        extension: encoded.extension,
        logTag: 'RatingHistoryExport',
      );
    } catch (e) {
      debugPrint('[RatingHistoryExport] 导出失败: $e');
      if (overlayInserted) overlayEntry?.remove();
      return null;
    }
  }

  /// 导出画面本体（预览与导出共用）。
  static Widget buildExportWidget(
    BuildContext context, {
    required List<RatingPoint> points,
    required String rangeLabel,
    ExportImageTheme theme = ExportImageTheme.light,
  }) {
    return ExportPage(
      theme: theme,
      width: _width,
      padding: const EdgeInsets.all(40),
      child: Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExportPosterHeader(
              title: context.l10n.featureRatingHistory,
              caption: rangeLabel,
              scale: 0.7,
            ),
            const SizedBox(height: 32),
            ExportStatsPanel(child: _overview(context, points)),
            const SizedBox(height: 32),
            ExportSectionTitle(rangeLabel),
            const SizedBox(height: 16),
            ExportStatsPanel(child: _chart(context, points, theme)),
            const SizedBox(height: 32),
            ExportSectionTitle(context.l10n.flowDataPoints),
            const SizedBox(height: 16),
            _pointGrid(context, points),
          ],
        ),
      ),
    );
  }

  static Widget _overview(BuildContext context, List<RatingPoint> points) {
    final current = points.last;
    final best = points.reduce((a, b) => a.rating >= b.rating ? a : b);
    final delta = points.length >= 2 ? current.rating - points.first.rating : 0;
    return ExportUniformStatRow(
      children: [
        ExportStatBlock(
          label: context.l10n.flowCurrent,
          value: '${current.rating}',
          centered: true,
        ),
        ExportStatBlock(
          label: context.l10n.flowChange2,
          value: '${delta >= 0 ? '+' : ''}$delta',
          positive: delta == 0 ? null : delta > 0,
          centered: true,
        ),
        ExportStatBlock(
          label: context.l10n.flowHighest,
          value: '${best.rating}',
          centered: true,
        ),
        ExportStatBlock(
          label: 'Best35',
          value: current.best35 > 0 ? '${current.best35}' : '-',
          centered: true,
        ),
        ExportStatBlock(
          label: 'Best15',
          value: current.best15 > 0 ? '${current.best15}' : '-',
          centered: true,
        ),
      ],
    );
  }

  /// 曲线沿用页面上的 [HistoryLineChart]；它的配色取自当前 Theme，
  /// 所以按导出主题套一层对应的 App 主题，不跟随手机当时的明暗。
  static Widget _chart(
      BuildContext context, List<RatingPoint> points, ExportImageTheme theme) {
    final firstMs = points.first.tMs;
    const dayMs = 24 * 3600 * 1000;
    double x(RatingPoint p) => (p.tMs - firstMs) / dayMs;
    final ratings = points.map((p) => p.rating).toList();
    final minR = ratings.reduce((a, b) => a < b ? a : b).toDouble();
    final maxR = ratings.reduce((a, b) => a > b ? a : b).toDouble();
    final axis = niceAxisRange(minR, maxR);
    final bestIdx = ratings.indexOf(maxR.toInt());
    final themeData = switch (theme) {
      ExportImageTheme.light => AppTheme.lightTheme(),
      ExportImageTheme.dark => AppTheme.darkTheme(),
      ExportImageTheme.black => AppTheme.pureBlackTheme(),
    };
    return Theme(
      data: themeData,
      child: HistoryLineChart(
        spots: [for (final p in points) FlSpot(x(p), p.rating.toDouble())],
        height: 360,
        minY: axis.min,
        maxY: axis.max,
        leftInterval: axis.interval,
        highlightIndex: bestIdx < 0 ? null : bestIdx,
        interval: (x(points.last) / 4).clamp(1, 9999).toDouble(),
        bottomLabel: (value) => _formatDay(points.length == 1
            ? firstMs
            : firstMs + (value * dayMs).round()),
        tooltipLabel: (_) => '',
      ),
    );
  }

  static Widget _pointGrid(BuildContext context, List<RatingPoint> points) {
    final latest =
        points.reversed.take(_maxListedPoints).toList(growable: false);
    const gap = 12.0;
    return Column(
      spacing: gap,
      children: [
        for (var i = 0; i < latest.length; i += 2)
          ExportUniformStatRow(
            gap: gap,
            children: [
              _pointCard(context, latest[i]),
              if (i + 1 < latest.length)
                _pointCard(context, latest[i + 1])
              else
                const SizedBox.shrink(),
            ],
          ),
      ],
    );
  }

  static Widget _pointCard(BuildContext context, RatingPoint point) {
    final c = ExportPalette.of(context);
    Widget splitRating(String label, int value) => Expanded(
          flex: 2,
          child: value > 0
              ? FittedBox(
                  alignment: Alignment.centerRight,
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$label $value',
                    style: AppTheme.number(fontSize: 18, color: c.muted),
                  ),
                )
              : const SizedBox.shrink(),
        );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            flex: 5,
            child: FittedBox(
              alignment: Alignment.centerLeft,
              fit: BoxFit.scaleDown,
              child: Text(
                _formatDateTime(point.tMs),
                style: TextStyle(fontSize: 20, color: c.ink),
              ),
            ),
          ),
          if (point.best35 > 0 || point.best15 > 0) ...[
            splitRating('B35', point.best35),
            splitRating('B15', point.best15),
          ],
          SizedBox(
            width: 88,
            child: FittedBox(
              alignment: Alignment.centerRight,
              fit: BoxFit.scaleDown,
              child: Text(
                '${point.rating}',
                style: AppTheme.number(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _two(int v) => v.toString().padLeft(2, '0');

  static String _formatDay(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.month}/${d.day}';
  }

  static String _formatDateTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.year}/${_two(d.month)}/${_two(d.day)} '
        '${_two(d.hour)}:${_two(d.minute)}';
  }
}
