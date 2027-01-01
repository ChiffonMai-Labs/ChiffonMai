import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../l10n/AppMessages.dart';
import '../../l10n/FeatureLocalizations.dart';
import '../../utils/AppLanguagePreferences.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CommunityProfileUtil.dart';
import '../../utils/FavoriteFeaturesNotifier.dart';
import '../../utils/FeatureRegistry.dart';
import '../../widgets/LxnsAssetImage.dart';
import '../Attendance/NextPlayQueueStore.dart';
import '../History/ChartHistoryCore.dart';
import '../History/ChartHistoryStore.dart';
import '../History/ScoreImprovementCore.dart';

/// 把数据推给系统桌面小组件（安卓、iOS），并接收小组件上的点击。
class HomeWidgetService {
  HomeWidgetService._();

  static const MethodChannel _channel =
      MethodChannel('com.example.app/home_widget');

  static bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static Future<void> _push(Map<String, Object?> values) async {
    if (!_supported) return;
    try {
      await _channel.invokeMethod<void>('update', values);
    } catch (e) {
      // 小组件更新失败不影响 App 本身
      debugPrint('更新桌面小组件失败: $e');
    }
  }

  static int _ratingRequest = 0;

  static Future<void> pushRating({
    required int total,
    required int b35,
    required int b15,
  }) async {
    if (!_supported) return;
    // 刷新成绩和切换账号都会走到这里
    unawaited(_pushImprovements());
    final request = ++_ratingRequest;
    var points = const <RatingPoint>[];
    if (total > 0) {
      try {
        points = await ChartHistoryStore.instance.ratingSeries();
      } catch (e) {
        debugPrint('读取小组件 Rating 趋势失败: $e');
      }
      // 读历史期间又推了新数据（比如切换账号），旧的不能盖过新的
      if (request != _ratingRequest) return;
    }
    final trend = ratingTrend(points, total);
    await _push({
      'rating': '$total',
      'b35': b35,
      'b15': b15,
      'rating_delta': trend.delta,
      'rating_series': trend.series.join(','),
    });
  }

  /// 小组件上的趋势：相邻相同的 Rating 只算一次，[total] 是当前值。
  /// 只有一个值时没有可比的「上次」，delta 为 null。
  @visibleForTesting
  static ({int? delta, List<int> series}) ratingTrend(
    List<RatingPoint> points,
    int total, {
    int limit = 20,
  }) {
    if (total <= 0) return (delta: null, series: const []);
    final values = <int>[];
    for (final rating in [...points.map((p) => p.rating), total]) {
      if (rating > 0 && (values.isEmpty || values.last != rating)) {
        values.add(rating);
      }
    }
    return (
      delta: values.length < 2 ? null : total - values[values.length - 2],
      series: values.length > limit
          ? values.sublist(values.length - limit)
          : values,
    );
  }

  /// 头像用缓存里的文件路径传过去，原生侧不用联网。iOS 小组件不显示头像。
  static Future<void> pushProfile({
    required String nickname,
    required int avatarId,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _push({'nickname': nickname});
    try {
      final file = await lxnsAssetCacheManager.getSingleFile(
          lxnsIconUrl(CommunityProfileUtil.normalizeAvatarId(avatarId)));
      await _push({'avatar_path': file.path});
    } catch (e) {
      debugPrint('读取小组件头像失败: $e');
    }
  }

  /// iOS 的状态小组件自己取公开接口，不用 App 推。
  static Future<void> pushServer({
    required String headline,
    required String detail,
    required String tone,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _push({
      'server': headline,
      'server_detail': detail,
      'server_tone': tone,
      'server_fetch_ms': DateTime.now().millisecondsSinceEpoch,
    });
  }

  /// [sources] 依次是各数据源的（名称、结果、语气）。iOS 没有这一块。
  static Future<void> pushSync({
    required String headline,
    required String detail,
    required String tone,
    required DateTime? time,
    required List<(String, String, String)> sources,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    await _push({
      'sync': headline,
      'sync_detail': detail,
      'sync_tone': tone,
      'sync_ms': time?.millisecondsSinceEpoch ?? 0,
      for (final (index, source) in sources.indexed) ...{
        'src${index + 1}_name': source.$1,
        'src${index + 1}_value': source.$2,
        'src${index + 1}_tone': source.$3,
      },
    });
  }

  // ==================== 下次想玩 ====================

  /// 小组件最多显示的条数（iOS 大号 7 条）。
  static const int _nextPlayLimit = 7;

  static Future<void> _pushNextPlay() async {
    if (!_supported) return;
    final entries = NextPlayQueueStore.instance.entries;
    await _push({
      'next_play_total': entries.length,
      'next_play': jsonEncode([
        for (final entry in entries.take(_nextPlayLimit))
          {
            'id': entry.occurrenceId,
            'title': entry.title,
            'meta': _nextPlayMeta(entry),
            'level': entry.difficultyIndices.firstOrNull,
          },
      ]),
    });
  }

  static String _nextPlayMeta(NextPlayEntry entry) {
    final isUtage =
        ChartDifficulty.isUtageSong(entry.songId, type: entry.type);
    final target = entry.targetAchievement;
    return [
      if (isUtage)
        ChartDifficulty.utageLabel
      else if (entry.difficultyIndices.isNotEmpty)
        entry.difficultyIndices.map(ChartDifficulty.labelOf).join(' / '),
      if (target != null)
        appL10n.nextPlayTargetScore(target
            .toStringAsFixed(4)
            .replaceFirst(RegExp(r'\.?0+$'), '')),
    ].join(' · ');
  }

  /// 小组件上勾了「打完」的歌，回到 App 时才真正移出队列。
  /// 先移出再清掉勾选记录，中途被结束也不会丢。
  static Future<void> _applyNextPlayDone() async {
    if (!_supported) return;
    try {
      final ids =
          await _channel.invokeListMethod<String>('getNextPlayDone') ??
              const <String>[];
      if (ids.isEmpty) return;
      for (final id in ids) {
        await NextPlayQueueStore.instance.removeByOccurrenceIdAcrossBuckets(id);
      }
      await _pushNextPlay();
      await _channel.invokeMethod<void>('clearNextPlayDone', {'ids': ids});
    } catch (e) {
      debugPrint('处理小组件「打完」失败: $e');
    }
  }

  // ==================== 常用功能（仅 iOS） ====================

  static const int _favoriteLimit = 8;

  static final Set<String> _featureTitles = {
    for (final sections in FeatureRegistry.sections.values)
      for (final section in sections) ...section.titles,
  };

  static Future<void> _pushFavorites() async {
    if (kIsWeb || !Platform.isIOS) return;
    await _push({
      'favorites': jsonEncode([
        for (final title in FavoriteFeaturesNotifier.titles
            .where(_featureTitles.contains)
            .take(_favoriteLimit))
          {'key': title, 'label': localizeFeatureText(appL10n, title)},
      ]),
    });
  }

  // ==================== 最近进步（仅 iOS） ====================

  /// 大号小组件最多显示的条数。
  static const int _improvementLimit = 7;

  static int _improvementRequest = 0;

  /// 推送最近一天有提升的谱面；没有记录时推空列表，清掉上一个账号的内容。
  static Future<void> _pushImprovements() async {
    if (kIsWeb || !Platform.isIOS) return;
    final request = ++_improvementRequest;
    var entries = const <DailyScoreImprovement>[];
    try {
      final account = await ChartHistoryStore.storageKey();
      final all = (await ChartHistoryStore.instance.scoreImprovements())
          .entries
          .where((e) => e.hasImprovement)
          .toList();
      // 读取途中换了账号，结果可能属于上一个账号，换号后会再推一次
      if (account != await ChartHistoryStore.storageKey()) return;
      // 已按日期从新到旧排好
      entries = all.where((e) => e.day == all.first.day).toList();
    } catch (e) {
      debugPrint('读取小组件最近进步失败: $e');
    }
    if (request != _improvementRequest) return;
    await _push({
      'improvement_day': entries.firstOrNull?.day,
      'improvement_total': entries.length,
      'improvements': jsonEncode([
        for (final entry in entries.take(_improvementLimit))
          {
            'id': entry.after.key,
            'title': entry.after.title,
            'meta': _improvementMeta(entry.after),
            // 为空表示新增的谱面，文案由小组件显示
            'gain': _improvementGain(entry),
            'level': entry.after.isUtage ? null : entry.after.levelIndex,
          },
      ]),
    });
  }

  static String _improvementMeta(ImprovementScore score) => [
        [
          ChartDifficulty.labelOf(score.levelIndex, isUtage: score.isUtage),
          if (!score.isUtage && score.ds > 0) score.ds.toStringAsFixed(1),
        ].join(' '),
        '${score.achievement.toStringAsFixed(4)}%',
      ].join(' · ');

  /// 优先显示达成率，其次是 DX 分数、连击、同步，最后是单曲 Rating。
  static String? _improvementGain(DailyScoreImprovement entry) {
    final before = entry.before;
    if (before == null) return null;
    final after = entry.after;
    bool up(ImprovementMetric metric) => metric.compare(before, after) > 0;
    if (up(ImprovementMetric.achievement)) {
      final gain = after.achievement - before.achievement;
      return '+${gain.toStringAsFixed(4)}%';
    }
    if (up(ImprovementMetric.dxScore)) {
      return 'DX +${(after.dxScore ?? 0) - (before.dxScore ?? 0)}';
    }
    for (final metric in [ImprovementMetric.fc, ImprovementMetric.fs]) {
      if (up(metric)) return metric.display(after);
    }
    return 'Rating +${(after.rating ?? 0) - (before.rating ?? 0)}';
  }

  // ==================== 点击与监听 ====================

  static AppLifecycleListener? _lifecycle;

  /// 注册点击回调：[onAction] 收到要打开的功能名。
  /// 注册之后才把冷启动时攒下的点击取回来，避免比页面先到。
  static Future<void> listen(void Function(String action) onAction) async {
    if (!_supported) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAction' && call.arguments is String) {
        onAction(call.arguments as String);
      }
    });
    if (_lifecycle == null) {
      _lifecycle = AppLifecycleListener(
        onResume: () {
          unawaited(_applyNextPlayDone());
          unawaited(_pushImprovements());
        },
        // 刷新成绩后 Rating 不一定变，离开 App 时再对一次
        onHide: () => unawaited(_pushImprovements()),
      );
      // 收藏读完再监听和推送，避免启动时用空列表盖掉小组件
      await FavoriteFeaturesNotifier.load();
      FavoriteFeaturesNotifier.instance
          .addListener(() => unawaited(_pushFavorites()));
      NextPlayQueueStore.instance
          .addListener(() => unawaited(_pushNextPlay()));
      AppLanguagePreferences.instance
          .addListener(() => unawaited(_onLanguageChanged()));
    }
    try {
      final pending = await _channel.invokeMethod<String>('takePendingAction');
      if (pending != null && pending.isNotEmpty) onAction(pending);
    } catch (e) {
      debugPrint('读取小组件点击失败: $e');
    }
    await NextPlayQueueStore.instance.ensureLoaded();
    await _applyNextPlayDone();
    await _onLanguageChanged();
  }

  /// 「下次想玩」里的目标文案由 App 拼好，换语言后要重推。
  static Future<void> _onLanguageChanged() async {
    // iOS 扩展读不到 App 的偏好；安卓原生侧自己会读
    if (!kIsWeb && Platform.isIOS) {
      await _push({'language': AppLanguagePreferences.instance.language.name});
    }
    await _pushNextPlay();
    await _pushFavorites();
    await _pushImprovements();
  }
}
