import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../entity/DivingFish/Song.dart';
import 'SubMonitorPresetStore.dart';

enum TrackStartTheme {
  deluxe('deluxe', 'DX 彩虹乐园'),
  festival('festival', 'FESTiVAL 舞台'),
  buddies('buddies', 'BUDDiES 乐园'),
  prism('prism', 'PRiSM 棱镜星光'),
  universe('universe', 'UNiVERSE 星夜'),
  splash('splash', 'Splash 夏日海浪'),
  utage('utage', '宴会场舞台');

  const TrackStartTheme(this.code, this.label);
  final String code;
  final String label;

  static TrackStartTheme fromCode(String? value) {
    for (final t in values) {
      if (t.code == value) return t;
    }
    return TrackStartTheme.deluxe;
  }
}

enum TrackStartMascot {
  derakkumaWalk('walk', '走路小白熊'),
  derakkumaStar('star', '撑伞星星熊'),
  derakkumaFront('front', '正面でらっくま'),
  happychan('happychan', '开心酱'),
  none('none', '隐藏角色');

  const TrackStartMascot(this.code, this.label);
  final String code;
  final String label;

  static TrackStartMascot fromCode(String? value) {
    for (final m in values) {
      if (m.code == value) return m;
    }
    return TrackStartMascot.derakkumaWalk;
  }
}

enum TrackStartFrameAspect {
  widescreen16x9('16x9', '16:9 机台黑底'),
  squareBlack('1x1', '1:1 方形黑底'),
  circleTransparent('circle', '透明底纯圆');

  const TrackStartFrameAspect(this.code, this.label);
  final String code;
  final String label;

  static TrackStartFrameAspect fromCode(String? value) {
    for (final a in values) {
      if (a.code == value) return a;
    }
    return TrackStartFrameAspect.widescreen16x9;
  }
}

enum TrackStartClearBadge {
  none('none', '无', null),
  fc('fc', 'FC', 'assets/trackstart/UI_MSS_MBase_Icon_FC.png'),
  fcp('fcp', 'FC+', 'assets/trackstart/UI_MSS_MBase_Icon_FCp.png'),
  ap('ap', 'AP', 'assets/trackstart/UI_MSS_MBase_Icon_AP.png'),
  app('app', 'AP+', 'assets/trackstart/UI_MSS_MBase_Icon_APp.png');

  const TrackStartClearBadge(this.code, this.label, this.assetPath);
  final String code;
  final String label;
  final String? assetPath;

  static TrackStartClearBadge fromCode(String? value) {
    final norm = (value ?? '').trim().toLowerCase();
    return switch (norm) {
      'fc' => TrackStartClearBadge.fc,
      'fcp' || 'fc+' => TrackStartClearBadge.fcp,
      'ap' => TrackStartClearBadge.ap,
      'app' || 'ap+' => TrackStartClearBadge.app,
      _ => TrackStartClearBadge.none,
    };
  }
}

enum TrackStartSyncBadge {
  none('none', '无', null),
  sync('sync', 'SYNC', 'assets/trackstart/UI_MSS_MBase_Icon_Sync.png'),
  fs('fs', 'FS', 'assets/trackstart/UI_MSS_MBase_Icon_FS.png'),
  fsp('fsp', 'FS+', 'assets/trackstart/UI_MSS_MBase_Icon_FSp.png'),
  fdx('fdx', 'FDX', 'assets/trackstart/UI_MSS_MBase_Icon_FSD.png'),
  fdxp('fdxp', 'FDX+', 'assets/trackstart/UI_MSS_MBase_Icon_FSDp.png');

  const TrackStartSyncBadge(this.code, this.label, this.assetPath);
  final String code;
  final String label;
  final String? assetPath;

  static TrackStartSyncBadge fromCode(String? value) {
    final norm = (value ?? '').trim().toLowerCase();
    return switch (norm) {
      'sync' => TrackStartSyncBadge.sync,
      'fs' => TrackStartSyncBadge.fs,
      'fsp' || 'fs+' => TrackStartSyncBadge.fsp,
      'fdx' || 'fsd' => TrackStartSyncBadge.fdx,
      'fdxp' || 'fsdp' || 'fdx+' || 'fsd+' => TrackStartSyncBadge.fdxp,
      _ => TrackStartSyncBadge.none,
    };
  }
}

/// 主屏 Track Start 预览页完整配置快照。
class TrackStartConfig {
  const TrackStartConfig({
    this.theme = TrackStartTheme.deluxe,
    this.mascot = TrackStartMascot.derakkumaWalk,
    this.frameAspect = TrackStartFrameAspect.widescreen16x9,
    this.uiLanguage = SubMonitorUiLanguage.en,
    this.songId = '11662',
    this.songTitle = 'raputa',
    this.artist = 'sasakure.UK × TJ.hangneil',
    this.charter = 'project raputa',
    this.bpmText = '339',
    this.chartType = SubMonitorChartType.deluxe,
    this.difficulty = SubMonitorChartDifficulty.master,
    this.levelLabel = '14+',
    this.utageKanji = '協',
    this.isUtageBuddy = false,
    this.isLong = false,
    this.trackMode = SubMonitorTrackDisplayMode.free,
    this.trackNumber = 2,
    this.trackTotal = 3,
    this.showScore = true,
    this.achievement = 100.9837,
    this.dxScore = 3789,
    this.maxDxScore = 3948,
    this.dxStarOverride,
    this.clearBadge = TrackStartClearBadge.ap,
    this.syncBadge = TrackStartSyncBadge.sync,
  });

  final TrackStartTheme theme;
  final TrackStartMascot mascot;
  final TrackStartFrameAspect frameAspect;
  final SubMonitorUiLanguage uiLanguage;
  final String? songId;
  final String songTitle;
  final String artist;
  final String charter;
  final String bpmText;
  final SubMonitorChartType chartType;
  final SubMonitorChartDifficulty difficulty;
  final String levelLabel;
  final String utageKanji;
  final bool isUtageBuddy;
  final bool isLong;
  final SubMonitorTrackDisplayMode trackMode;
  final int trackNumber;
  final int trackTotal;
  final bool showScore;
  final double achievement;
  final int dxScore;
  final int maxDxScore;
  final int? dxStarOverride;
  final TrackStartClearBadge clearBadge;
  final TrackStartSyncBadge syncBadge;

  /// 根据设置覆盖值或按舞萌 DX 官机百分比阈值自动计算 0–5 星。
  int get effectiveDxStars {
    if (dxStarOverride != null) return dxStarOverride!.clamp(0, 5);
    if (maxDxScore <= 0) return 0;
    final ratio = dxScore / maxDxScore;
    if (ratio >= 0.97) return 5;
    if (ratio >= 0.95) return 4;
    if (ratio >= 0.93) return 3;
    if (ratio >= 0.90) return 2;
    if (ratio >= 0.85) return 1;
    return 0;
  }

  String get rankAssetKey {
    final a = achievement;
    if (a >= 100.5) return 'sssp';
    if (a >= 100.0) return 'sss';
    if (a >= 99.5) return 'ssp';
    if (a >= 99.0) return 'ss';
    if (a >= 98.0) return 'sp';
    if (a >= 97.0) return 's';
    if (a >= 94.0) return 'aaa';
    if (a >= 90.0) return 'aa';
    if (a >= 80.0) return 'a';
    if (a >= 75.0) return 'bbb';
    if (a >= 70.0) return 'bb';
    if (a >= 60.0) return 'b';
    if (a >= 50.0) return 'c';
    return 'd';
  }

  TrackStartConfig copyWith({
    TrackStartTheme? theme,
    TrackStartMascot? mascot,
    TrackStartFrameAspect? frameAspect,
    SubMonitorUiLanguage? uiLanguage,
    String? songId,
    bool clearSongId = false,
    String? songTitle,
    String? artist,
    String? charter,
    String? bpmText,
    SubMonitorChartType? chartType,
    SubMonitorChartDifficulty? difficulty,
    String? levelLabel,
    String? utageKanji,
    bool? isUtageBuddy,
    bool? isLong,
    SubMonitorTrackDisplayMode? trackMode,
    int? trackNumber,
    int? trackTotal,
    bool? showScore,
    double? achievement,
    int? dxScore,
    int? maxDxScore,
    int? dxStarOverride,
    bool clearDxStarOverride = false,
    TrackStartClearBadge? clearBadge,
    TrackStartSyncBadge? syncBadge,
  }) {
    final nextTotal = (trackTotal ?? this.trackTotal).clamp(1, 9);
    final nextMode = trackMode ?? this.trackMode;
    final rawTrack = (trackNumber ?? this.trackNumber).clamp(1, 9);
    final nextTrack = nextMode == SubMonitorTrackDisplayMode.normal
        ? rawTrack.clamp(1, nextTotal)
        : rawTrack;
    final nextMaxDx = (maxDxScore ?? this.maxDxScore).clamp(0, 99999);
    final nextDx = (dxScore ?? this.dxScore).clamp(0, 99999);

    return TrackStartConfig(
      theme: theme ?? this.theme,
      mascot: mascot ?? this.mascot,
      frameAspect: frameAspect ?? this.frameAspect,
      uiLanguage: uiLanguage ?? this.uiLanguage,
      songId: clearSongId ? null : (songId ?? this.songId),
      songTitle: songTitle ?? this.songTitle,
      artist: artist ?? this.artist,
      charter: charter ?? this.charter,
      bpmText: bpmText ?? this.bpmText,
      chartType: chartType ?? this.chartType,
      difficulty: difficulty ?? this.difficulty,
      levelLabel: levelLabel ?? this.levelLabel,
      utageKanji: utageKanji ?? this.utageKanji,
      isUtageBuddy: isUtageBuddy ?? this.isUtageBuddy,
      isLong: isLong ?? this.isLong,
      trackMode: nextMode,
      trackNumber: nextTrack,
      trackTotal: nextTotal,
      showScore: showScore ?? this.showScore,
      achievement: (achievement ?? this.achievement).clamp(0.0, 999.9999),
      dxScore: nextDx,
      maxDxScore: nextMaxDx,
      dxStarOverride:
          clearDxStarOverride ? null : (dxStarOverride ?? this.dxStarOverride),
      clearBadge: clearBadge ?? this.clearBadge,
      syncBadge: syncBadge ?? this.syncBadge,
    );
  }

  /// 将曲库条目及可选用户成绩记录合并为新配置，保留视觉外观偏好。
  TrackStartConfig applySongAndRecord({
    required Song song,
    SubMonitorChartDifficulty? preferredDifficulty,
    Map<String, dynamic>? record,
  }) {
    final upperType = song.type.toUpperCase();
    final isUtage = upperType == 'UTG' ||
        upperType == 'UTAGE' ||
        (song.id.length >= 6 &&
            song.id.startsWith('1') &&
            song.level.length == 1 &&
            song.level.first.contains('?'));

    SubMonitorChartType nextType;
    SubMonitorChartDifficulty nextDiff;
    String nextLv;
    String nextKanji = utageKanji;
    bool nextBuddy = isUtageBuddy;
    int chartIdx;

    if (isUtage) {
      nextType = SubMonitorChartType.utage;
      nextDiff = SubMonitorChartDifficulty.utage;
      nextLv = song.level.isNotEmpty ? song.level.first : '12?';
      final m = RegExp(r'^【([^】]{1,2})】').firstMatch(song.basicInfo.title);
      nextKanji = m?.group(1) ?? '宴';
      nextBuddy = nextKanji == '協' || song.basicInfo.title.contains('2P');
      chartIdx = 0;
    } else {
      nextType = upperType == 'DX'
          ? SubMonitorChartType.deluxe
          : SubMonitorChartType.standard;
      var target = preferredDifficulty ?? difficulty;
      if (target == SubMonitorChartDifficulty.utage) {
        target = SubMonitorChartDifficulty.master;
      }
      if (target == SubMonitorChartDifficulty.remaster && song.level.length < 5) {
        target = SubMonitorChartDifficulty.master;
      }
      chartIdx = target.levelIndex.clamp(
        0,
        (song.level.length - 1).clamp(0, 4),
      );
      nextDiff = SubMonitorChartDifficulty.values[chartIdx];
      nextLv = song.level.isNotEmpty ? song.level[chartIdx] : levelLabel;
    }

    String resolvedCharter = '-';
    int resolvedMaxDx = maxDxScore;
    if (chartIdx >= 0 && chartIdx < song.charts.length) {
      final chart = song.charts[chartIdx];
      if (chart.charter.trim().isNotEmpty && chart.charter.trim() != '-') {
        resolvedCharter = chart.charter.trim();
      }
      final noteSum = chart.notes.fold<int>(0, (s, n) => s + n);
      if (noteSum > 0) {
        resolvedMaxDx = noteSum * 3;
      }
    }

    final resolvedBpm = song.basicInfo.bpm > 0
        ? song.basicInfo.bpm.toString()
        : bpmText;

    var nextShowScore = showScore;
    var nextAch = achievement;
    var nextDx = dxScore;
    var nextClear = clearBadge;
    var nextSync = syncBadge;
    var clearStarOverride = false;

    if (record != null) {
      final achRaw = record['achievements'];
      final parsedAch = achRaw is num
          ? achRaw.toDouble()
          : double.tryParse(achRaw?.toString() ?? '');
      if (parsedAch != null) {
        nextShowScore = true;
        nextAch = parsedAch.clamp(0.0, 999.9999);
        clearStarOverride = true;
      }
      final dxRaw = record['dxScore'];
      final parsedDx = dxRaw is num
          ? dxRaw.toInt()
          : int.tryParse(dxRaw?.toString() ?? '');
      if (parsedDx != null) {
        nextDx = parsedDx.clamp(0, 99999);
      }
      nextClear = TrackStartClearBadge.fromCode(record['fc']?.toString());
      nextSync = TrackStartSyncBadge.fromCode(record['fs']?.toString());
    }

    return copyWith(
      songId: song.id,
      songTitle: song.basicInfo.title.isNotEmpty ? song.basicInfo.title : song.title,
      artist: song.basicInfo.artist.isNotEmpty ? song.basicInfo.artist : '-',
      charter: resolvedCharter,
      bpmText: resolvedBpm,
      chartType: nextType,
      difficulty: nextDiff,
      levelLabel: nextLv,
      utageKanji: nextKanji,
      isUtageBuddy: nextBuddy,
      showScore: nextShowScore,
      achievement: nextAch,
      dxScore: nextDx,
      maxDxScore: resolvedMaxDx,
      clearDxStarOverride: clearStarOverride,
      clearBadge: nextClear,
      syncBadge: nextSync,
    );
  }

  Map<String, dynamic> toJson() => {
        'theme': theme.code,
        'mascot': mascot.code,
        'frameAspect': frameAspect.code,
        'uiLanguage': uiLanguage.code,
        'songId': songId,
        'songTitle': songTitle,
        'artist': artist,
        'charter': charter,
        'bpmText': bpmText,
        'chartType': chartType.code,
        'difficulty': difficulty.assetPrefix,
        'levelLabel': levelLabel,
        'utageKanji': utageKanji,
        'isUtageBuddy': isUtageBuddy,
        'isLong': isLong,
        'trackMode': trackMode.code,
        'trackNumber': trackNumber,
        'trackTotal': trackTotal,
        'showScore': showScore,
        'achievement': achievement,
        'dxScore': dxScore,
        'maxDxScore': maxDxScore,
        if (dxStarOverride != null) 'dxStarOverride': dxStarOverride,
        'clearBadge': clearBadge.code,
        'syncBadge': syncBadge.code,
      };

  factory TrackStartConfig.fromJson(Map<String, dynamic> json) {
    final difficulty = SubMonitorChartDifficulty.fromCode(
      json['difficulty'] as String?,
    );
    return TrackStartConfig(
      theme: TrackStartTheme.fromCode(json['theme'] as String?),
      mascot: TrackStartMascot.fromCode(json['mascot'] as String?),
      frameAspect: TrackStartFrameAspect.fromCode(
        json['frameAspect'] as String?,
      ),
      uiLanguage: SubMonitorUiLanguage.fromCode(json['uiLanguage'] as String?),
      songId: json.containsKey('songId') ? json['songId'] as String? : '11662',
      songTitle: (json['songTitle'] as String?) ?? 'raputa',
      artist: (json['artist'] as String?) ?? 'sasakure.UK × TJ.hangneil',
      charter: (json['charter'] as String?) ?? 'project raputa',
      bpmText: (json['bpmText'] as String?) ?? '339',
      chartType: difficulty == SubMonitorChartDifficulty.utage
          ? SubMonitorChartType.utage
          : SubMonitorChartType.fromCode(
              json['chartType'] as String?,
              fallbackDeluxe: true,
            ),
      difficulty: difficulty,
      levelLabel: (json['levelLabel'] as String?) ?? '14+',
      utageKanji: (json['utageKanji'] as String?) ?? '協',
      isUtageBuddy: json['isUtageBuddy'] as bool? ?? false,
      isLong: json['isLong'] as bool? ?? false,
      trackMode: SubMonitorTrackDisplayMode.fromCode(
        json['trackMode'] as String?,
      ),
      trackNumber: ((json['trackNumber'] as num?)?.toInt() ?? 2).clamp(1, 9),
      trackTotal: ((json['trackTotal'] as num?)?.toInt() ?? 3).clamp(1, 9),
      showScore: json['showScore'] as bool? ?? true,
      achievement: ((json['achievement'] as num?)?.toDouble() ?? 100.9837)
          .clamp(0.0, 999.9999),
      dxScore: ((json['dxScore'] as num?)?.toInt() ?? 3789).clamp(0, 99999),
      maxDxScore:
          ((json['maxDxScore'] as num?)?.toInt() ?? 3948).clamp(0, 99999),
      dxStarOverride: (json['dxStarOverride'] as num?)?.toInt().clamp(0, 5),
      clearBadge: TrackStartClearBadge.fromCode(json['clearBadge'] as String?),
      syncBadge: TrackStartSyncBadge.fromCode(json['syncBadge'] as String?),
    );
  }
}

/// 主屏开场预览页草稿的本地持久化。
class TrackStartPresetStore {
  TrackStartPresetStore._();
  static final TrackStartPresetStore instance = TrackStartPresetStore._();

  static const String _draftKey = 'track_start_preview_draft_v1';

  Future<TrackStartConfig> loadDraft() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_draftKey);
      if (raw == null || raw.isEmpty) return const TrackStartConfig();
      final map = jsonDecode(raw);
      if (map is! Map<String, dynamic>) return const TrackStartConfig();
      return TrackStartConfig.fromJson(map);
    } catch (_) {
      return const TrackStartConfig();
    }
  }

  Future<void> saveDraft(TrackStartConfig config) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_draftKey, jsonEncode(config.toJson()));
    } catch (_) {}
  }
}
