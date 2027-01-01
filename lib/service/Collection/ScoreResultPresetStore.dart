import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../utils/StringUtil.dart';
import '../History/ChartLastPlayService.dart';
import 'PreviewChart.dart';
import 'SubMonitorPresetStore.dart';
import 'TrackStartPresetStore.dart';

enum ScoreResultLayoutMode {
  dualCabinet('dualCabinet', '双屏官机'),
  squareMain('squareMain', '1:1 主屏'),
  circleMain('circleMain', '透明纯圆');

  const ScoreResultLayoutMode(this.code, this.label);
  final String code;
  final String label;

  static ScoreResultLayoutMode fromCode(String? code) =>
      values.firstWhere((mode) => mode.code == code, orElse: () => dualCabinet);
}

enum ScoreResultBottomAction {
  next('next', '下一步'),
  skip('skip', '跳过');

  const ScoreResultBottomAction(this.code, this.label);
  final String code;
  final String label;

  static ScoreResultBottomAction fromCode(String? code) =>
      code == skip.code ? skip : next;
}

String? _text(Object? value) => value is String ? value : null;
int? _integer(Object? value) =>
    value is num && value.isFinite && value == value.toInt()
    ? value.toInt()
    : null;
int? _count(Object? value) {
  final n = _integer(value);
  return n != null && n >= 0 ? n : null;
}

double? _achievement(Object? value) =>
    value is num && value.isFinite && value >= 0 ? value.toDouble() : null;

class ScoreResultJudgements {
  const ScoreResultJudgements({
    this.showDetails = false,
    this.critical,
    this.perfect,
    this.great,
    this.good,
    this.miss,
    this.fast,
    this.late,
    this.maxCombo,
    this.totalCombo,
    this.maxSync,
    this.totalSync,
    this.matrix = const {},
  });
  static const empty = ScoreResultJudgements();
  final bool showDetails;
  final int? critical;
  final int? perfect;
  final int? great;
  final int? good;
  final int? miss;
  final int? fast;
  final int? late;
  final int? maxCombo;
  final int? totalCombo;
  final int? maxSync;
  final int? totalSync;

  /// 每行依次为大完美、完美、很好、好、失误。显式填写的全零行也有效。
  final Map<String, List<int>> matrix;

  static const _keys = {'tap', 'hold', 'slide', 'touch', 'break'};
  static bool _validRow(Object? row) =>
      row is List && row.length == 5 && row.every((v) => v is int && v >= 0);
  bool get hasTotals =>
      critical != null ||
      perfect != null ||
      great != null ||
      good != null ||
      miss != null;
  bool get hasMatrix => _keys.any((key) => _validRow(matrix[key]));
  bool get hasFastLate => fast != null || late != null;
  bool get hasCombo => maxCombo != null && maxCombo! >= 0;
  bool get hasSync => maxSync != null && maxSync! >= 0;

  ScoreResultJudgements copyWith({
    bool? showDetails,
    int? critical,
    int? perfect,
    int? great,
    int? good,
    int? miss,
    int? fast,
    int? late,
    int? maxCombo,
    int? totalCombo,
    int? maxSync,
    int? totalSync,
    Map<String, List<int>>? matrix,
  }) => ScoreResultJudgements(
    showDetails: showDetails ?? this.showDetails,
    critical: critical ?? this.critical,
    perfect: perfect ?? this.perfect,
    great: great ?? this.great,
    good: good ?? this.good,
    miss: miss ?? this.miss,
    fast: fast ?? this.fast,
    late: late ?? this.late,
    maxCombo: maxCombo ?? this.maxCombo,
    totalCombo: totalCombo ?? this.totalCombo,
    maxSync: maxSync ?? this.maxSync,
    totalSync: totalSync ?? this.totalSync,
    matrix: matrix ?? this.matrix,
  );

  Map<String, dynamic> toJson() => {
    'showDetails': showDetails,
    'critical': critical,
    'perfect': perfect,
    'great': great,
    'good': good,
    'miss': miss,
    'fast': fast,
    'late': late,
    'maxCombo': maxCombo,
    'totalCombo': totalCombo,
    'maxSync': maxSync,
    'totalSync': totalSync,
    'matrix': {
      for (final key in _keys)
        if (_validRow(matrix[key])) key: matrix[key]!,
    },
  };

  factory ScoreResultJudgements.fromJson(Map<String, dynamic>? json) {
    if (json == null) return empty;
    final raw = json['matrix'];
    final matrix = <String, List<int>>{};
    if (raw is Map) {
      for (final key in _keys) {
        final row = raw[key];
        if (row is List && _validRow(row)) matrix[key] = List<int>.from(row);
      }
    }
    return ScoreResultJudgements(
      showDetails: json['showDetails'] == true,
      critical: _count(json['critical']),
      perfect: _count(json['perfect']),
      great: _count(json['great']),
      good: _count(json['good']),
      miss: _count(json['miss']),
      fast: _count(json['fast']),
      late: _count(json['late']),
      maxCombo: _count(json['maxCombo']),
      totalCombo: _count(json['totalCombo']),
      maxSync: _count(json['maxSync']),
      totalSync: _count(json['totalSync']),
      matrix: matrix,
    );
  }
}

class ScoreResultConfig {
  const ScoreResultConfig({
    this.layoutMode = ScoreResultLayoutMode.dualCabinet,
    this.theme = TrackStartTheme.deluxe,
    this.songId = '11662',
    this.songTitle = 'raputa',
    this.chartType = SubMonitorChartType.deluxe,
    this.difficulty = SubMonitorChartDifficulty.master,
    this.levelLabel = '14+',
    this.utageKanji = '宴',
    this.isUtageBuddy = false,
    this.utageIndex = 0,
    int trackNumber = 1,
    int trackTotal = 4,
    this.achievement = 100.5788,
    this.previousBest = 100.0000,
    this.showNewRecord = true,
    this.dxScore = 2207,
    this.maxDxScore = 2373,
    this.dxScoreDelta,
    this.dxStarOverride,
    this.clearBadge = TrackStartClearBadge.none,
    this.syncBadge = TrackStartSyncBadge.none,
    this.playerRating = 15634,
    this.ratingDelta,
    this.partnerId,
    this.mascotFallback = TrackStartMascot.derakkumaWalk,
    this.bottomAction = ScoreResultBottomAction.next,
    this.showTopSubMonitorTable = true,
    this.versionText = 'Ver.CN1.60-A',
    this.judgements = ScoreResultJudgements.empty,
  }) : trackNumber = trackNumber < 1
           ? 1
           : trackNumber > 4
           ? 4
           : trackNumber,
       trackTotal = trackTotal < 1
           ? 1
           : trackTotal > 4
           ? 4
           : trackTotal;

  final ScoreResultLayoutMode layoutMode;
  final TrackStartTheme theme;
  final String? songId;
  final String songTitle;
  final SubMonitorChartType chartType;
  final SubMonitorChartDifficulty difficulty;
  final String levelLabel;
  final String utageKanji;
  final bool isUtageBuddy;
  final int utageIndex;
  final int trackNumber;
  final int trackTotal;
  final double achievement;
  final double? previousBest;
  final bool showNewRecord;
  final int dxScore;
  final int maxDxScore;
  final int? dxScoreDelta;
  final int? dxStarOverride;
  final TrackStartClearBadge clearBadge;
  final TrackStartSyncBadge syncBadge;
  final int playerRating;
  final int? ratingDelta;
  final int? partnerId;
  final TrackStartMascot mascotFallback;
  final ScoreResultBottomAction bottomAction;
  final bool showTopSubMonitorTable;
  final String versionText;
  final ScoreResultJudgements judgements;

  bool get isCleared => achievement >= 80.0;
  double? get achievementDelta =>
      previousBest == null ? null : achievement - previousBest!;
  bool get effectiveNewRecord =>
      showNewRecord && previousBest != null && achievement > previousBest!;
  String get rankAssetKey => StringUtil.rateCodeFromAchievement(achievement);
  int get effectiveDxStars => TrackStartConfig(
    dxScore: dxScore,
    maxDxScore: maxDxScore,
    dxStarOverride: dxStarOverride,
  ).effectiveDxStars;

  ScoreResultConfig copyWith({
    ScoreResultLayoutMode? layoutMode,
    TrackStartTheme? theme,
    String? songId,
    bool clearSongId = false,
    String? songTitle,
    SubMonitorChartType? chartType,
    SubMonitorChartDifficulty? difficulty,
    String? levelLabel,
    String? utageKanji,
    bool? isUtageBuddy,
    int? utageIndex,
    int? trackNumber,
    int? trackTotal,
    double? achievement,
    double? previousBest,
    bool clearPreviousBest = false,
    bool? showNewRecord,
    int? dxScore,
    int? maxDxScore,
    int? dxScoreDelta,
    bool clearDxScoreDelta = false,
    int? dxStarOverride,
    bool clearDxStarOverride = false,
    TrackStartClearBadge? clearBadge,
    TrackStartSyncBadge? syncBadge,
    int? playerRating,
    int? ratingDelta,
    bool clearRatingDelta = false,
    int? partnerId,
    bool clearPartnerId = false,
    TrackStartMascot? mascotFallback,
    ScoreResultBottomAction? bottomAction,
    bool? showTopSubMonitorTable,
    String? versionText,
    ScoreResultJudgements? judgements,
  }) => ScoreResultConfig(
    layoutMode: layoutMode ?? this.layoutMode,
    theme: theme ?? this.theme,
    songId: clearSongId ? null : songId ?? this.songId,
    songTitle: songTitle ?? this.songTitle,
    chartType: chartType ?? this.chartType,
    difficulty: difficulty ?? this.difficulty,
    levelLabel: levelLabel ?? this.levelLabel,
    utageKanji: utageKanji ?? this.utageKanji,
    isUtageBuddy: isUtageBuddy ?? this.isUtageBuddy,
    utageIndex: utageIndex ?? this.utageIndex,
    trackNumber: trackNumber ?? this.trackNumber,
    trackTotal: trackTotal ?? this.trackTotal,
    achievement: achievement ?? this.achievement,
    previousBest: clearPreviousBest ? null : previousBest ?? this.previousBest,
    showNewRecord: showNewRecord ?? this.showNewRecord,
    dxScore: dxScore ?? this.dxScore,
    maxDxScore: maxDxScore ?? this.maxDxScore,
    dxScoreDelta: clearDxScoreDelta ? null : dxScoreDelta ?? this.dxScoreDelta,
    dxStarOverride: clearDxStarOverride
        ? null
        : dxStarOverride ?? this.dxStarOverride,
    clearBadge: clearBadge ?? this.clearBadge,
    syncBadge: syncBadge ?? this.syncBadge,
    playerRating: playerRating ?? this.playerRating,
    ratingDelta: clearRatingDelta ? null : ratingDelta ?? this.ratingDelta,
    partnerId: clearPartnerId ? null : partnerId ?? this.partnerId,
    mascotFallback: mascotFallback ?? this.mascotFallback,
    bottomAction: bottomAction ?? this.bottomAction,
    showTopSubMonitorTable:
        showTopSubMonitorTable ?? this.showTopSubMonitorTable,
    versionText: versionText ?? this.versionText,
    judgements: judgements ?? this.judgements,
  );

  ScoreResultConfig applySongAndRecord(
    PreviewChart chart,
    Map<String, dynamic>? record, {
    double? previousBest,
    int? playerRating,
  }) {
    final notes = chart.song.charts.elementAtOrNull(chart.index)?.notes;
    final isUtage = chart.type == SubMonitorChartType.utage;
    final dx = record?['dxScore'];
    // 成绩来源没有细项判定，切换谱面时同时清除旧的手动星级和增量。
    return copyWith(
      songId: chart.song.id,
      songTitle: chart.title,
      chartType: chart.type,
      difficulty: chart.difficulty,
      levelLabel: chart.level,
      utageKanji: isUtage ? chart.kanji : '宴',
      isUtageBuddy: chart.buddy,
      utageIndex: isUtage ? chart.index : 0,
      maxDxScore: notes != null && notes.isNotEmpty
          ? notes.fold<int>(0, (sum, n) => sum + n) * 3
          : _count(record?['maxDxScore']) ?? 0,
      achievement: PreviewChart.achievement(record) ?? 0,
      dxScore: _count(dx is String ? int.tryParse(dx) : dx) ?? 0,
      clearBadge: TrackStartClearBadge.fromCode(_text(record?['fc'])),
      syncBadge: TrackStartSyncBadge.fromCode(_text(record?['fs'])),
      previousBest: previousBest,
      playerRating: playerRating,
      clearDxStarOverride: true,
      clearDxScoreDelta: true,
      clearRatingDelta: true,
      judgements: ScoreResultJudgements.empty,
    );
  }

  ScoreResultConfig applyLastPlay(ChartLastPlayEntry entry) => copyWith(
    achievement: entry.achievements,
    dxScore: entry.dxScore,
    clearBadge: TrackStartClearBadge.fromCode(entry.fc),
    syncBadge: TrackStartSyncBadge.fromCode(entry.fs),
    judgements: ScoreResultJudgements.empty,
  );

  Map<String, dynamic> toJson() => {
    'layoutMode': layoutMode.code,
    'theme': theme.code,
    'songId': songId,
    'songTitle': songTitle,
    'chartType': chartType.code,
    'difficulty': difficulty.assetPrefix,
    'levelLabel': levelLabel,
    'utageKanji': utageKanji,
    'isUtageBuddy': isUtageBuddy,
    'utageIndex': utageIndex,
    'trackNumber': trackNumber,
    'trackTotal': trackTotal,
    'achievement': achievement,
    'previousBest': previousBest,
    'showNewRecord': showNewRecord,
    'dxScore': dxScore,
    'maxDxScore': maxDxScore,
    'dxScoreDelta': dxScoreDelta,
    'dxStarOverride': dxStarOverride,
    'clearBadge': clearBadge.code,
    'syncBadge': syncBadge.code,
    'playerRating': playerRating,
    'ratingDelta': ratingDelta,
    'partnerId': partnerId,
    'mascotFallback': mascotFallback.code,
    'bottomAction': bottomAction.code,
    'showTopSubMonitorTable': showTopSubMonitorTable,
    'versionText': versionText,
    'judgements': judgements.toJson(),
  };

  factory ScoreResultConfig.fromJson(Map<String, dynamic> json) {
    const defaults = ScoreResultConfig();
    final details = json['judgements'];
    // 明确清空的字段需要保留 null，缺失或损坏时才使用示例值。
    return ScoreResultConfig(
      layoutMode: ScoreResultLayoutMode.fromCode(_text(json['layoutMode'])),
      theme: TrackStartTheme.fromCode(_text(json['theme'])),
      songId: json.containsKey('songId') && json['songId'] == null
          ? null
          : _text(json['songId']) ?? defaults.songId,
      songTitle: _text(json['songTitle']) ?? defaults.songTitle,
      chartType: SubMonitorChartType.fromCode(
        _text(json['chartType']),
        fallbackDeluxe: true,
      ),
      difficulty: SubMonitorChartDifficulty.fromCode(_text(json['difficulty'])),
      levelLabel: _text(json['levelLabel']) ?? defaults.levelLabel,
      utageKanji: _text(json['utageKanji']) ?? defaults.utageKanji,
      isUtageBuddy: json['isUtageBuddy'] is bool
          ? json['isUtageBuddy'] as bool
          : defaults.isUtageBuddy,
      utageIndex: _count(json['utageIndex']) ?? defaults.utageIndex,
      trackNumber: _count(json['trackNumber']) ?? defaults.trackNumber,
      trackTotal: _count(json['trackTotal']) ?? defaults.trackTotal,
      achievement: _achievement(json['achievement']) ?? defaults.achievement,
      previousBest:
          json.containsKey('previousBest') && json['previousBest'] == null
          ? null
          : _achievement(json['previousBest']) ?? defaults.previousBest,
      showNewRecord: json['showNewRecord'] is bool
          ? json['showNewRecord'] as bool
          : defaults.showNewRecord,
      dxScore: _count(json['dxScore']) ?? defaults.dxScore,
      maxDxScore: _count(json['maxDxScore']) ?? defaults.maxDxScore,
      dxScoreDelta: _integer(json['dxScoreDelta']),
      dxStarOverride: _integer(json['dxStarOverride']),
      clearBadge: TrackStartClearBadge.fromCode(_text(json['clearBadge'])),
      syncBadge: TrackStartSyncBadge.fromCode(_text(json['syncBadge'])),
      playerRating: _count(json['playerRating']) ?? defaults.playerRating,
      ratingDelta: _integer(json['ratingDelta']),
      partnerId: _count(json['partnerId']),
      mascotFallback: TrackStartMascot.fromCode(_text(json['mascotFallback'])),
      bottomAction: ScoreResultBottomAction.fromCode(
        _text(json['bottomAction']),
      ),
      showTopSubMonitorTable: json['showTopSubMonitorTable'] is bool
          ? json['showTopSubMonitorTable'] as bool
          : defaults.showTopSubMonitorTable,
      versionText: _text(json['versionText']) ?? defaults.versionText,
      judgements: ScoreResultJudgements.fromJson(
        details is Map<String, dynamic> ? details : null,
      ),
    );
  }
}

class ScoreResultPresetStore {
  ScoreResultPresetStore._();
  static final ScoreResultPresetStore instance = ScoreResultPresetStore._();
  static const String draftKey = 'score_result_preview_draft_v1';

  Future<ScoreResultConfig> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(draftKey);
      if (raw != null) {
        final json = jsonDecode(raw);
        if (json is Map<String, dynamic>)
          return ScoreResultConfig.fromJson(json);
      }
    } catch (_) {
      // 读取失败或旧草稿损坏时，仍允许打开预览。
    }
    return const ScoreResultConfig();
  }

  Future<void> saveDraft(ScoreResultConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(draftKey, jsonEncode(config.toJson()));
  }

  Future<void> clearDraft() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(draftKey);
  }
}
