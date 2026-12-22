import '../../entity/DivingFish/RecordItem.dart';
import '../../entity/DivingFish/Song.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserBest50Manager.dart';
import 'ChartHistoryCore.dart';
import 'ScoreImprovementCore.dart';

/// 一份成绩按当前曲库算出的 Best50：总 Rating 和入选谱面（[chartKeyOf]）。
typedef Best50Snapshot = ({int rating, Set<String> charts});

/// 刷新完成后「与上次相比」的摘要。
///
/// 数据只有最佳成绩快照，所以只描述两次刷新之间的差别，不推断游玩次数。
class ScoreChangeSummary {
  const ScoreChangeSummary({
    required this.accountKey,
    this.isBaseline = false,
    this.entries = const [],
    this.improvedCount = 0,
    this.newChartCount = 0,
    this.firstSssPlusCount = 0,
    this.firstApCount = 0,
    this.ratingBefore,
    this.ratingAfter,
    this.enteredBest50Count,
  });

  /// 数据源 + 账号，展示前用它核对当前账号。
  final String accountKey;

  /// 之前没有记录，从本次开始。
  final bool isBaseline;

  /// 有提升或新增的谱面，进入 Best50 的排在前面。
  final List<DailyScoreImprovement> entries;
  final int improvedCount;
  final int newChartCount;
  final int firstSssPlusCount;
  final int firstApCount;

  /// 前后两份成绩不能可靠对比时为 null，不展示。
  final int? ratingBefore;
  final int? ratingAfter;
  final int? enteredBest50Count;

  /// 只看玩家打出来的成绩；定数、AP 加分规则调整带来的 Rating 变化不算刷新纪录。
  static const _playMetrics = [
    ImprovementMetric.achievement,
    ImprovementMetric.dxScore,
    ImprovementMetric.fc,
    ImprovementMetric.fs,
  ];

  static bool _improved(DailyScoreImprovement entry) =>
      _playMetrics.any((m) => m.compare(entry.before!, entry.after) > 0);

  /// 没有可展示的变化时返回 null。
  static ScoreChangeSummary? build({
    required String accountKey,
    required ScoreRefreshDiff diff,
    Best50Snapshot? best50Before,
    Best50Snapshot? best50After,
  }) {
    if (diff.baseline) {
      return ScoreChangeSummary(accountKey: accountKey, isBaseline: true);
    }
    final entries = [
      for (final entry in diff.changes)
        if (entry.before == null || _improved(entry)) entry,
    ];
    if (entries.isEmpty) return null;

    String chartOf(DailyScoreImprovement e) =>
        chartKeyOf(e.after.songId, e.after.levelIndex);
    final comparable = best50Before != null && best50After != null;
    final entered = comparable
        ? best50After.charts
            .difference(best50Before.charts)
            .intersection(entries.map(chartOf).toSet())
        : const <String>{};
    int order(DailyScoreImprovement e) => entered.contains(chartOf(e)) ? 0 : 1;
    entries.sort((a, b) {
      final byBest50 = order(a).compareTo(order(b));
      return byBest50 != 0
          ? byBest50
          : (b.after.rating ?? 0).compareTo(a.after.rating ?? 0);
    });
    final newCharts = entries.where((e) => e.isNewChart).length;
    return ScoreChangeSummary(
      accountKey: accountKey,
      entries: entries,
      improvedCount: entries.length - newCharts,
      newChartCount: newCharts,
      firstSssPlusCount: diff.firstSssPlus.length,
      firstApCount: diff.firstAp.length,
      ratingBefore: comparable ? best50Before.rating : null,
      ratingAfter: comparable ? best50After.rating : null,
      enteredBest50Count: comparable ? entered.length : null,
    );
  }

  /// 前后两份成绩是否都完整，能用来对比 Rating 和 Best50。
  ///
  /// 上游偶尔只返回一部分成绩：任何一边缺少已有记录的谱面，差值都不可信。
  static bool isComparable({
    required ScoreRefreshDiff diff,
    required Set<String> previousKeys,
    required Set<String> incomingKeys,
  }) =>
      previousKeys.isNotEmpty &&
      incomingKeys.containsAll(previousKeys) &&
      previousKeys.length == diff.knownCount;
}

/// 最近一次刷新留下的对比材料，由提交成绩的地方写入，提示展示时取走。
class PendingScoreChange {
  PendingScoreChange({
    required this.accountKey,
    required this.diff,
    required Map<String, dynamic>? previousData,
    required Map<String, dynamic> data,
  })  : // 没有变化或首次记录时用不到完整成绩，不多占内存。
        _previousData = diff.changes.isEmpty ? null : previousData,
        _data = diff.changes.isEmpty ? null : data;

  static PendingScoreChange? latest;

  /// 取出并清空，每次刷新最多展示一次。
  static PendingScoreChange? take() {
    final value = latest;
    latest = null;
    return value;
  }

  final String accountKey;
  final ScoreRefreshDiff diff;
  final Map<String, dynamic>? _previousData;
  final Map<String, dynamic>? _data;

  /// 前后两份成绩用同一份曲库各算一次 Best50，几步之间让出事件循环。
  Future<ScoreChangeSummary?> resolve() async {
    // 先确认有值得展示的变化，再做 Best50 对比。
    final basic = ScoreChangeSummary.build(accountKey: accountKey, diff: diff);
    final previous = _previousData, data = _data;
    if (basic == null || basic.isBaseline || previous == null || data == null) {
      return basic;
    }
    final songs = await MaimaiMusicDataManager().getCachedSongs();
    if (songs == null || songs.isEmpty) return basic;
    await _yieldToUi();
    final previousKeys =
        ImprovementScore.records(previous['records']).keys.toSet();
    await _yieldToUi();
    final incomingKeys = ImprovementScore.records(data['records']).keys.toSet();
    if (!ScoreChangeSummary.isComparable(
        diff: diff, previousKeys: previousKeys, incomingKeys: incomingKeys)) {
      return basic;
    }
    await _yieldToUi();
    final before = _best50Of(previous['records'], songs);
    // 与上次显示的 Rating 对不上，说明期间定数或规则变过，差值不全是成绩带来的。
    if (before.rating != (previous['rating'] as num?)?.toInt()) return basic;
    await _yieldToUi();
    return ScoreChangeSummary.build(
      accountKey: accountKey,
      diff: diff,
      best50Before: before,
      best50After: _best50Of(data['records'], songs),
    );
  }

  static Future<void> _yieldToUi() => Future<void>.delayed(Duration.zero);

  static Best50Snapshot _best50Of(dynamic records, List<Song> songs) {
    final (:best35, :best15) = UserBest50Manager.selectCharts([
      for (final record in (records as List).whereType<Map>())
        RecordItem.fromJson(Map<String, dynamic>.from(record)),
    ], songs);
    final charts = [...best35, ...best15];
    return (
      rating: charts.fold(0, (sum, r) => sum + r.ra),
      charts: {for (final r in charts) chartKeyOf(r.songId, r.levelIndex)},
    );
  }
}
