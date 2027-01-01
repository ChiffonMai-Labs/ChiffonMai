import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../constant/CacheKeyConstant.dart';
import '../../entity/DivingFish/RecordItem.dart';
import '../../entity/DivingFish/Song.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserBest50Manager.dart';
import '../Attendance/NextPlayQueueStore.dart';
import 'ChartHistoryCore.dart';
import 'ScoreImprovementCore.dart';

/// 一份成绩按当前曲库算出的 Best50：总 Rating 和入选谱面（[chartKeyOf]）。
typedef Best50Snapshot = ({int rating, Set<String> charts});

/// 本次同步中刷新的「下次想玩」曲目条目。
@immutable
class NextPlayCompletedItem {
  const NextPlayCompletedItem({
    required this.songId,
    required this.title,
    required this.levelIndex,
    required this.achievement,
    this.targetAchievement,
    this.reachedTarget = false,
  });

  final String songId;
  final String title;
  final int levelIndex;
  final double achievement;
  final double? targetAchievement;
  final bool reachedTarget;

  Map<String, dynamic> toJson() => {
        'songId': songId,
        'title': title,
        'levelIndex': levelIndex,
        'achievement': achievement,
        if (targetAchievement != null) 'targetAchievement': targetAchievement,
        'reachedTarget': reachedTarget,
      };

  static NextPlayCompletedItem? tryFromJson(Map raw) {
    final songId = raw['songId'];
    final title = raw['title'];
    final levelIndex = raw['levelIndex'];
    final achievement = raw['achievement'];
    if (songId is! String ||
        title is! String ||
        levelIndex is! num ||
        achievement is! num) {
      return null;
    }
    return NextPlayCompletedItem(
      songId: songId,
      title: title,
      levelIndex: levelIndex.toInt(),
      achievement: achievement.toDouble(),
      targetAchievement: raw['targetAchievement'] is num
          ? (raw['targetAchievement'] as num).toDouble()
          : null,
      reachedTarget: raw['reachedTarget'] == true,
    );
  }
}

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
    this.recordedAtMs = 0,
    this.completedNextPlay = const [],
  });

  /// 持久化到 SharedPreferences 时最多保留的明细条数，避免存储膨胀。
  static const int maxPersistedEntries = 80;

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

  /// 摘要生成时间（毫秒时间戳），用于首页卡片相对时间展示与过期判断。
  final int recordedAtMs;

  /// 本次同步中恰好刷新的「下次想玩」曲目。
  final List<NextPlayCompletedItem> completedNextPlay;

  int get totalChangedCount => improvedCount + newChartCount;

  ScoreChangeSummary copyWith({
    int? recordedAtMs,
    List<NextPlayCompletedItem>? completedNextPlay,
  }) =>
      ScoreChangeSummary(
        accountKey: accountKey,
        isBaseline: isBaseline,
        entries: entries,
        improvedCount: improvedCount,
        newChartCount: newChartCount,
        firstSssPlusCount: firstSssPlusCount,
        firstApCount: firstApCount,
        ratingBefore: ratingBefore,
        ratingAfter: ratingAfter,
        enteredBest50Count: enteredBest50Count,
        recordedAtMs: recordedAtMs ?? this.recordedAtMs,
        completedNextPlay: completedNextPlay ?? this.completedNextPlay,
      );

  /// 匹配本次刷新的谱面与「下次想玩」队列，按 `(songId, levelIndex)` 去重。
  ///
  /// 若队列项未限定难度（`difficultyIndices` 为空），匹配该歌曲任意难度的刷新记录；
  /// 若队列项设定了目标达成率，则判定 `achievement >= targetAchievement`。
  static List<NextPlayCompletedItem> matchCompletedNextPlay(
    List<DailyScoreImprovement> entries,
    List<NextPlayEntry> queue,
  ) {
    if (entries.isEmpty || queue.isEmpty) return const [];
    final queueBySong = <String, List<NextPlayEntry>>{};
    for (final q in queue) {
      (queueBySong[q.songId] ??= <NextPlayEntry>[]).add(q);
    }
    final matched = <String, NextPlayCompletedItem>{};
    for (final entry in entries) {
      final songId = entry.after.songId.toString();
      final levelIndex = entry.after.levelIndex;
      final candidates = queueBySong[songId];
      if (candidates == null) continue;
      final matchingQueue = candidates.where((q) =>
          q.difficultyIndices.isEmpty ||
          q.difficultyIndices.contains(levelIndex));
      if (matchingQueue.isEmpty) continue;

      double? target;
      var reached = false;
      for (final q in matchingQueue) {
        final qTarget = q.targetAchievement;
        if (qTarget == null) continue;
        final isHit = entry.after.achievement >= qTarget;
        if (target == null) {
          target = qTarget;
          reached = isHit;
        } else if (isHit && !reached) {
          target = qTarget;
          reached = true;
        } else if (isHit == reached && qTarget < target) {
          target = qTarget;
        }
      }

      final dedupKey = '$songId/$levelIndex';
      final existing = matched[dedupKey];
      if (existing == null ||
          entry.after.achievement > existing.achievement ||
          (reached && !existing.reachedTarget)) {
        matched[dedupKey] = NextPlayCompletedItem(
          songId: songId,
          title: entry.after.title,
          levelIndex: levelIndex,
          achievement: entry.after.achievement,
          targetAchievement: target,
          reachedTarget: reached,
        );
      }
    }
    final result = matched.values.toList()
      ..sort((a, b) {
        if (a.reachedTarget != b.reachedTarget) {
          return a.reachedTarget ? -1 : 1;
        }
        return b.achievement.compareTo(a.achievement);
      });
    return result;
  }

  Map<String, dynamic> toJson() => {
        'accountKey': accountKey,
        'isBaseline': isBaseline,
        'entries': [
          for (final e in entries.take(maxPersistedEntries)) e.toJson(),
        ],
        'improvedCount': improvedCount,
        'newChartCount': newChartCount,
        'firstSssPlusCount': firstSssPlusCount,
        'firstApCount': firstApCount,
        if (ratingBefore != null) 'ratingBefore': ratingBefore,
        if (ratingAfter != null) 'ratingAfter': ratingAfter,
        if (enteredBest50Count != null)
          'enteredBest50Count': enteredBest50Count,
        'recordedAtMs': recordedAtMs,
        if (completedNextPlay.isNotEmpty)
          'completedNextPlay': [
            for (final item in completedNextPlay) item.toJson(),
          ],
      };

  static ScoreChangeSummary? tryFromJson(Map raw) {
    final accountKey = raw['accountKey'];
    if (accountKey is! String || accountKey.isEmpty) return null;
    final entries = <DailyScoreImprovement>[];
    if (raw['entries'] is List) {
      for (final item in raw['entries'] as List) {
        final parsed = DailyScoreImprovement.parse(item);
        if (parsed != null) entries.add(parsed);
      }
    }
    final completed = <NextPlayCompletedItem>[];
    if (raw['completedNextPlay'] is List) {
      for (final item in raw['completedNextPlay'] as List) {
        if (item is Map) {
          final parsed = NextPlayCompletedItem.tryFromJson(item);
          if (parsed != null) completed.add(parsed);
        }
      }
    }
    int asInt(Object? value) => value is num ? value.toInt() : 0;
    return ScoreChangeSummary(
      accountKey: accountKey,
      isBaseline: raw['isBaseline'] == true,
      entries: entries,
      improvedCount: asInt(raw['improvedCount']),
      newChartCount: asInt(raw['newChartCount']),
      firstSssPlusCount: asInt(raw['firstSssPlusCount']),
      firstApCount: asInt(raw['firstApCount']),
      ratingBefore:
          raw['ratingBefore'] is num ? (raw['ratingBefore'] as num).toInt() : null,
      ratingAfter:
          raw['ratingAfter'] is num ? (raw['ratingAfter'] as num).toInt() : null,
      enteredBest50Count: raw['enteredBest50Count'] is num
          ? (raw['enteredBest50Count'] as num).toInt()
          : null,
      recordedAtMs: asInt(raw['recordedAtMs']),
      completedNextPlay: completed,
    );
  }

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
    int recordedAtMs = 0,
    List<NextPlayCompletedItem> completedNextPlay = const [],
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
      recordedAtMs: recordedAtMs,
      completedNextPlay: completedNextPlay,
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

/// 持久化最近一次同步变化摘要，供首页展示可展开卡片（按账号隔离、7 天过期、支持手动收起）。
class LatestSyncSummaryStore {
  LatestSyncSummaryStore._();

  static final LatestSyncSummaryStore instance = LatestSyncSummaryStore._();

  static const Duration retentionWindow = Duration(days: 7);

  final ValueNotifier<({ScoreChangeSummary? summary, int dismissedAtMs})>
      _state = ValueNotifier((summary: null, dismissedAtMs: 0));

  ValueListenable<({ScoreChangeSummary? summary, int dismissedAtMs})>
      get listenable => _state;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final dismissedAt =
          prefs.getInt(CacheKeyConstant.latestSyncSummaryDismissedAt) ?? 0;
      final raw = prefs.getString(CacheKeyConstant.latestSyncSummary);
      ScoreChangeSummary? summary;
      if (raw != null && raw.trim().isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          summary = ScoreChangeSummary.tryFromJson(decoded);
        }
      }
      _state.value = (summary: summary, dismissedAtMs: dismissedAt);
    } catch (error) {
      debugPrint('[History] 读取上次同步摘要失败（忽略）: $error');
    }
  }

  Future<void> record(ScoreChangeSummary summary) async {
    if (summary.isBaseline || summary.entries.isEmpty) return;
    final recorded = summary.recordedAtMs > 0
        ? summary
        : summary.copyWith(
            recordedAtMs: DateTime.now().millisecondsSinceEpoch,
          );
    _state.value = (
      summary: recorded,
      dismissedAtMs: _state.value.dismissedAtMs,
    );
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        CacheKeyConstant.latestSyncSummary,
        jsonEncode(recorded.toJson()),
      );
    } catch (error) {
      debugPrint('[History] 持久化上次同步摘要失败（忽略）: $error');
    }
  }

  Future<void> dismiss() async {
    final current = _state.value.summary;
    final targetMs = current != null && current.recordedAtMs > 0
        ? current.recordedAtMs
        : DateTime.now().millisecondsSinceEpoch;
    _state.value = (summary: current, dismissedAtMs: targetMs);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        CacheKeyConstant.latestSyncSummaryDismissedAt,
        targetMs,
      );
    } catch (error) {
      debugPrint('[History] 保存同步摘要收起状态失败（忽略）: $error');
    }
  }

  /// 返回当前账号下仍应展示的摘要；跨账号、已收起或超过 7 天时返回 null。
  ScoreChangeSummary? visibleForAccount(
    String accountKey, {
    DateTime? now,
  }) {
    final state = _state.value;
    final summary = state.summary;
    if (summary == null || summary.isBaseline || summary.entries.isEmpty) {
      return null;
    }
    if (accountKey.isEmpty || summary.accountKey != accountKey) {
      return null;
    }
    if (summary.recordedAtMs <= 0 ||
        summary.recordedAtMs <= state.dismissedAtMs) {
      return null;
    }
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final ageMs = nowMs - summary.recordedAtMs;
    if (ageMs > retentionWindow.inMilliseconds) {
      return null;
    }
    return summary;
  }

  @visibleForTesting
  void setStateForTesting({
    ScoreChangeSummary? summary,
    int dismissedAtMs = 0,
  }) {
    _state.value = (summary: summary, dismissedAtMs: dismissedAtMs);
  }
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

  /// 前后两份成绩用同一份曲库各算一次 Best50，并联动「下次想玩」匹配本次完成曲目。
  Future<ScoreChangeSummary?> resolve() async {
    final basic = ScoreChangeSummary.build(accountKey: accountKey, diff: diff);
    if (basic == null || basic.isBaseline) return basic;

    List<NextPlayCompletedItem> completedNextPlay = const [];
    try {
      final queueEntries =
          await NextPlayQueueStore.instance.entriesForAccount(accountKey);
      completedNextPlay = ScoreChangeSummary.matchCompletedNextPlay(
        basic.entries,
        queueEntries,
      );
    } catch (error) {
      debugPrint('[History] 匹配下次想玩失败（忽略）: $error');
    }
    final recordedAtMs = DateTime.now().millisecondsSinceEpoch;
    final enrichedBasic = basic.copyWith(
      recordedAtMs: recordedAtMs,
      completedNextPlay: completedNextPlay,
    );

    final previous = _previousData, data = _data;
    if (previous == null || data == null) return enrichedBasic;
    final songs = await MaimaiMusicDataManager().getCachedSongs();
    if (songs == null || songs.isEmpty) return enrichedBasic;
    await _yieldToUi();
    final previousKeys =
        ImprovementScore.records(previous['records']).keys.toSet();
    await _yieldToUi();
    final incomingKeys = ImprovementScore.records(data['records']).keys.toSet();
    if (!ScoreChangeSummary.isComparable(
        diff: diff, previousKeys: previousKeys, incomingKeys: incomingKeys)) {
      return enrichedBasic;
    }
    await _yieldToUi();
    final before = _best50Of(previous['records'], songs);
    // 与上次显示的 Rating 对不上，说明期间定数或规则变过，差值不全是成绩带来的。
    if (before.rating != (previous['rating'] as num?)?.toInt()) {
      return enrichedBasic;
    }
    await _yieldToUi();
    return ScoreChangeSummary.build(
      accountKey: accountKey,
      diff: diff,
      best50Before: before,
      best50After: _best50Of(data['records'], songs),
      recordedAtMs: recordedAtMs,
      completedNextPlay: completedNextPlay,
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
