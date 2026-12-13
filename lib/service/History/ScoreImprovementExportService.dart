import 'dart:io';

import 'package:flutter/material.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/ColorUtil.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/PosterExportUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/ExportStatsUi.dart';
import 'ScoreImprovementCore.dart';

/// 成绩提升历史「成长海报」导出服务：
/// 1080px 标准长图海报，支持浅色 / 深色 / 纯黑主题与背景，提供核心成长指标、
/// 周期高光突破及高对比度进步明细列表。
class ScoreImprovementExportService {
  ScoreImprovementExportService._();

  static const double _width = 1080;
  static const int _maxRows = 16;

  static Future<File?> convertToImage(
    BuildContext context, {
    required List<DailyScoreImprovement> rows,
    required String periodCaption,
    required String periodKey,
    ExportImageTheme theme = ExportImageTheme.light,
    Best50ExportBackground background = Best50ExportBackground.none,
    int? jpegQuality,
  }) =>
      PosterExportUtil.captureAndSave(
        context,
        width: _width,
        filePrefix: 'chiffonmai_growth_$periodKey',
        subDir: '成长海报',
        songIds: {
          for (final row in _sortRows(rows).take(_maxRows))
            row.after.songId.toString(),
        },
        background: background,
        jpegQuality: jpegQuality,
        logTag: 'ScoreImprovementExport',
        builder: (overlayContext) => buildExportWidget(
          overlayContext,
          rows: rows,
          periodCaption: periodCaption,
          theme: theme,
          background: background,
        ),
      );

  static Widget buildExportWidget(
    BuildContext context, {
    required List<DailyScoreImprovement> rows,
    required String periodCaption,
    ExportImageTheme theme = ExportImageTheme.light,
    Best50ExportBackground background = Best50ExportBackground.none,
  }) {
    final sorted = _sortRows(rows);
    final summary = _GrowthSummary.from(rows, sorted);
    return ExportPage(
      theme: theme,
      background: background,
      width: _width,
      padding: const EdgeInsets.all(36),
      child: Builder(
        builder: (ctx) {
          final l10n = ctx.l10n;
          final c = ExportPalette.of(ctx);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ExportPosterHeader(
                title: l10n.awmcGrowthPoster,
                caption: periodCaption,
                scale: 0.65,
              ),
              const SizedBox(height: 24),
              _buildKpiRow(ctx, summary),
              if (summary.highlight != null) ...[
                const SizedBox(height: 22),
                ExportSectionTitle(
                  summary.highlight!.isNewChart
                      ? '周期代表新推 | 单曲亮点'
                      : '周期最大突破 | 达成率跃升',
                ),
                const SizedBox(height: 12),
                _buildHighlightCard(ctx, summary.highlight!),
              ],
              const SizedBox(height: 22),
              ExportSectionTitle(
                '进步明细 | 共 ${sorted.length} 条（按达成率提升排序）',
              ),
              const SizedBox(height: 12),
              ExportStatsPanel(
                child: sorted.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Center(
                          child: Text(
                            l10n.flowNoDataToExport,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              color: c.muted,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0;
                              i < sorted.take(_maxRows).length;
                              i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            _buildDetailRow(ctx, sorted[i]),
                          ],
                          if (sorted.length > _maxRows) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: c.inset,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Text(
                                '另有 ${sorted.length - _maxRows} 条进步记录，可在应用内查看完整历史',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: c.muted,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  static Widget _buildKpiRow(BuildContext context, _GrowthSummary summary) {
    final l10n = context.l10n;
    final c = ExportPalette.of(context);
    final ratingLabel = summary.totalRatingGain > 0
        ? 'Rating 净增'
        : (summary.maxAfterRating > 0 ? '最高单曲 RA' : 'Rating 净增');
    final ratingValue = summary.totalRatingGain > 0
        ? '+${summary.totalRatingGain}'
        : (summary.maxAfterRating > 0 ? '${summary.maxAfterRating}' : '—');
    final ratingCaption = summary.totalRatingGain > 0
        ? '单曲最高 +${summary.maxRatingGain}'
        : (summary.maxAfterRating > 0 ? '无正增记录' : '暂无 RA 数据');

    final countCaptionParts = [
      '共 ${summary.eventCount} 条更新',
      if (summary.newChartCount > 0) '${summary.newChartCount} 首新推',
    ];

    return ExportUniformStatRow(
      gap: 14,
      children: [
        ExportHeroBlock.compact(
          label: l10n.awmcImprovedCharts,
          value: '${summary.uniqueCharts}',
          caption: countCaptionParts.join(' · '),
        ),
        ExportStatBlock.compact(
          label: '达成率总增',
          value: summary.totalAchievementGain > 0
              ? '+${summary.totalAchievementGain.toStringAsFixed(4)}%'
              : '—',
          positive: summary.totalAchievementGain > 0 ? true : null,
          caption: summary.maxAchievementGain > 0
              ? '单曲最高 +${summary.maxAchievementGain.toStringAsFixed(4)}%'
              : (summary.newChartCount > 0 ? '周期新推成绩' : '达成率保持'),
        ),
        ExportStatBlock.compact(
          label: ratingLabel,
          value: ratingValue,
          positive: summary.totalRatingGain > 0 ? true : null,
          valueColor: summary.totalRatingGain > 0 ? null : c.ink,
          caption: ratingCaption,
        ),
        ExportStatBlock.compact(
          label: '里程碑突破',
          value: '${summary.totalMilestones}',
          valueColor: summary.totalMilestones > 0 ? c.accent : c.ink,
          caption: '评级 +${summary.rateUpgrades} · 牌标 +${summary.badgeUpgrades}',
        ),
      ],
    );
  }

  static Widget _buildHighlightCard(
    BuildContext context,
    DailyScoreImprovement row,
  ) {
    final c = ExportPalette.of(context);
    final after = row.after;
    final before = row.before;
    final songId = after.songId.toString();
    final delta = before == null ? null : after.achievement - before.achievement;
    final diffColor = ColorUtil.getExportCardColor(
      after.levelIndex,
      isUtage: after.isUtage,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: c.accent.withValues(alpha: 0.42),
          width: 2,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 84,
            decoration: BoxDecoration(
              color: diffColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 84,
              height: 84,
              child: CoverUtil.buildCoverWidget(songId, 84),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  after.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 24,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _typePill(after),
                    _difficultyPill(after),
                    ..._milestoneChips(context, row),
                    Text(
                      row.day,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: c.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '${after.achievement.toStringAsFixed(4)}%',
                    style: AppTheme.number(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  if (delta != null && delta > 0) ...[
                    const SizedBox(width: 10),
                    _deltaPill(
                      '+${delta.toStringAsFixed(4)}%',
                      foreground: c.positive,
                      fontSize: 17,
                    ),
                  ] else if (row.isNewChart) ...[
                    const SizedBox(width: 10),
                    _deltaPill(
                      '首次记录',
                      foreground: c.accent,
                      fontSize: 15,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              Text(
                before != null
                    ? '原 ${before.achievement.toStringAsFixed(4)}%'
                    : '首次上榜 / 录入成绩',
                style: AppTheme.number(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: c.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _buildDetailRow(
    BuildContext context,
    DailyScoreImprovement row,
  ) {
    final c = ExportPalette.of(context);
    final after = row.after;
    final before = row.before;
    final songId = after.songId.toString();
    final delta = before == null ? null : after.achievement - before.achievement;
    final diffColor = ColorUtil.getExportCardColor(
      after.levelIndex,
      isUtage: after.isUtage,
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.inset,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 5,
            height: 62,
            decoration: BoxDecoration(
              color: diffColor,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 62,
              height: 62,
              child: CoverUtil.buildCoverWidget(songId, 62),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  after.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _typePill(after),
                    _difficultyPill(after),
                    ..._milestoneChips(context, row),
                    Text(
                      row.day,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${after.achievement.toStringAsFixed(4)}%',
                    style: AppTheme.number(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  if (delta != null && delta > 0) ...[
                    const SizedBox(width: 8),
                    _deltaPill(
                      '+${delta.toStringAsFixed(4)}%',
                      foreground: c.positive,
                      fontSize: 14,
                    ),
                  ] else if (row.isNewChart) ...[
                    const SizedBox(width: 8),
                    _deltaPill(
                      '新推',
                      foreground: c.accent,
                      fontSize: 13.5,
                    ),
                  ] else ...[
                    const SizedBox(width: 8),
                    _deltaPill(
                      '指标突破',
                      foreground: c.positive,
                      fontSize: 13.5,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                before != null
                    ? '原 ${before.achievement.toStringAsFixed(4)}%'
                    : '周期首次记录',
                style: AppTheme.number(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static Widget _typePill(ImprovementScore score) {
    final isUtage = score.isUtage;
    final label = isUtage ? 'UT' : (score.type == 'DX' ? 'DX' : 'ST');
    final bg = isUtage
        ? const Color(0xFFBF3B49)
        : (score.type == 'DX'
            ? const Color(0xFFD97706)
            : const Color(0xFF0F766E));
    return _pill(label, background: bg, foreground: Colors.white);
  }

  static Widget _difficultyPill(ImprovementScore score) {
    final bg = ColorUtil.getExportCardColor(
      score.levelIndex,
      isUtage: score.isUtage,
    );
    final useDarkText = !score.isUtage &&
        (score.levelIndex == ChartDifficulty.advanced ||
            score.levelIndex == ChartDifficulty.reMaster);
    final label = ChartDifficulty.labelOf(
      score.levelIndex,
      isUtage: score.isUtage,
    );
    final dsText = score.ds > 0 ? ' ${score.ds.toStringAsFixed(1)}' : '';
    return _pill(
      '$label$dsText',
      background: bg,
      foreground: useDarkText ? const Color(0xFF16201F) : Colors.white,
    );
  }

  static List<Widget> _milestoneChips(
    BuildContext context,
    DailyScoreImprovement row,
  ) {
    final c = ExportPalette.of(context);
    final after = row.after;
    final before = row.before;
    final chips = <Widget>[];

    if (before != null && ImprovementMetric.rate.compare(before, after) > 0) {
      chips.add(
        _pill(
          '${StringUtil.formatRate(before.rate)}→${StringUtil.formatRate(after.rate)}',
          background: c.positive.withValues(alpha: 0.14),
          foreground: c.positive,
        ),
      );
    } else if (before == null && after.rate.isNotEmpty) {
      chips.add(
        _pill(
          StringUtil.formatRate(after.rate),
          background: c.accent.withValues(alpha: 0.14),
          foreground: c.accent,
        ),
      );
    }

    if ((before == null && (after.fc ?? '').isNotEmpty) ||
        (before != null && ImprovementMetric.fc.compare(before, after) > 0)) {
      final isLight = c.brightness == Brightness.light;
      chips.add(
        _pill(
          StringUtil.formatFC(after.fc ?? ''),
          background: const Color(0xFFD97706)
              .withValues(alpha: isLight ? 0.14 : 0.22),
          foreground:
              isLight ? const Color(0xFFB45309) : const Color(0xFFFBBF24),
        ),
      );
    }

    if ((before == null && (after.fs ?? '').isNotEmpty) ||
        (before != null && ImprovementMetric.fs.compare(before, after) > 0)) {
      chips.add(
        _pill(
          StringUtil.formatFS(after.fs ?? ''),
          background: c.accent.withValues(alpha: 0.14),
          foreground: c.accent,
        ),
      );
    }

    final raGain = before == null
        ? (after.rating ?? 0)
        : ((after.rating ?? 0) - (before.rating ?? 0));
    if (before != null && raGain > 0) {
      chips.add(
        _pill(
          'RA +$raGain',
          background: c.positive.withValues(alpha: 0.14),
          foreground: c.positive,
        ),
      );
    }

    return chips;
  }

  static Widget _pill(
    String text, {
    required Color background,
    required Color foreground,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12.5,
          height: 1.15,
          fontWeight: FontWeight.w700,
          color: foreground,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  static Widget _deltaPill(
    String text, {
    required Color foreground,
    required double fontSize,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: foreground.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTheme.number(
          fontSize: fontSize,
          height: 1.1,
          fontWeight: FontWeight.w800,
          color: foreground,
        ),
      ),
    );
  }

  static List<DailyScoreImprovement> _sortRows(
    List<DailyScoreImprovement> rows,
  ) {
    final copy = [...rows];
    copy.sort((a, b) {
      final aNew = a.isNewChart ? 1 : 0;
      final bNew = b.isNewChart ? 1 : 0;
      if (aNew != bNew) return aNew.compareTo(bNew);
      if (a.before != null && b.before != null) {
        final da = a.after.achievement - a.before!.achievement;
        final db = b.after.achievement - b.before!.achievement;
        final c1 = db.compareTo(da);
        if (c1 != 0) return c1;
        final ra = (a.after.rating ?? 0) - (a.before!.rating ?? 0);
        final rb = (b.after.rating ?? 0) - (b.before!.rating ?? 0);
        final c2 = rb.compareTo(ra);
        if (c2 != 0) return c2;
      } else {
        final c1 = b.after.achievement.compareTo(a.after.achievement);
        if (c1 != 0) return c1;
      }
      return b.lastAtMs.compareTo(a.lastAtMs);
    });
    return copy;
  }
}

class _GrowthSummary {
  final int uniqueCharts;
  final int eventCount;
  final int newChartCount;
  final double totalAchievementGain;
  final double maxAchievementGain;
  final int totalRatingGain;
  final int maxRatingGain;
  final int maxAfterRating;
  final int rateUpgrades;
  final int badgeUpgrades;
  final DailyScoreImprovement? highlight;

  int get totalMilestones => rateUpgrades + badgeUpgrades;

  const _GrowthSummary({
    required this.uniqueCharts,
    required this.eventCount,
    required this.newChartCount,
    required this.totalAchievementGain,
    required this.maxAchievementGain,
    required this.totalRatingGain,
    required this.maxRatingGain,
    required this.maxAfterRating,
    required this.rateUpgrades,
    required this.badgeUpgrades,
    required this.highlight,
  });

  factory _GrowthSummary.from(
    List<DailyScoreImprovement> rows,
    List<DailyScoreImprovement> sorted,
  ) {
    final uniqueKeys = <String>{};
    var newCharts = 0;
    var totalAch = 0.0;
    var maxAch = 0.0;
    var totalRa = 0;
    var maxRaGain = 0;
    var maxAfterRa = 0;
    var rateUp = 0;
    var badgeUp = 0;

    for (final row in rows) {
      uniqueKeys.add(row.after.key);
      if ((row.after.rating ?? 0) > maxAfterRa) {
        maxAfterRa = row.after.rating!;
      }
      final before = row.before;
      if (before == null) {
        newCharts++;
        if ((row.after.fc ?? '').isNotEmpty) badgeUp++;
        if ((row.after.fs ?? '').isNotEmpty) badgeUp++;
        continue;
      }
      final da = row.after.achievement - before.achievement;
      if (da > 0) {
        totalAch += da;
        if (da > maxAch) maxAch = da;
      }
      final dra = (row.after.rating ?? 0) - (before.rating ?? 0);
      if (dra > 0) {
        totalRa += dra;
        if (dra > maxRaGain) maxRaGain = dra;
      }
      if (ImprovementMetric.rate.compare(before, row.after) > 0) {
        rateUp++;
      }
      if (ImprovementMetric.fc.compare(before, row.after) > 0) {
        badgeUp++;
      }
      if (ImprovementMetric.fs.compare(before, row.after) > 0) {
        badgeUp++;
      }
    }

    DailyScoreImprovement? highlight;
    if (sorted.isNotEmpty) {
      highlight = sorted.first;
    }

    return _GrowthSummary(
      uniqueCharts: uniqueKeys.length,
      eventCount: rows.length,
      newChartCount: newCharts,
      totalAchievementGain: totalAch,
      maxAchievementGain: maxAch,
      totalRatingGain: totalRa,
      maxRatingGain: maxRaGain,
      maxAfterRating: maxAfterRa,
      rateUpgrades: rateUp,
      badgeUpgrades: badgeUp,
      highlight: highlight,
    );
  }
}
