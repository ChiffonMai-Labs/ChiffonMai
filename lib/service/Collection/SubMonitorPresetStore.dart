import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../entity/LuoXue/Collection.dart';
import '../../manager/LuoXue/CollectionsManager.dart';
import '../Account/AccountStore.dart';
import '../Community/CommunityAvatarStore.dart';

enum SubMonitorDisplayMode {
  pure('pure'),
  travel('travel'),
  music('music');

  const SubMonitorDisplayMode(this.code);
  final String code;

  static SubMonitorDisplayMode fromCode(String? value) {
    for (final mode in values) {
      if (mode.code == value) return mode;
    }
    return SubMonitorDisplayMode.pure;
  }
}

enum SubMonitorDefaultBg {
  sub01('sub01', 'assets/submonitor/Sub_01.webp'),
  game2024('game2024', 'assets/submonitor/UI_CMN_SubBG_Game.webp'),
  prism('prism', 'assets/submonitor/UI_CMN_SubBG_Game_Prism.webp'),
  festa('festa', 'assets/submonitor/UI_FST_SubBG_Game.webp');

  const SubMonitorDefaultBg(this.code, this.assetPath);
  final String code;
  final String assetPath;

  static SubMonitorDefaultBg fromCode(String? value) {
    for (final bg in values) {
      if (bg.code == value) return bg;
    }
    return SubMonitorDefaultBg.sub01;
  }
}

enum SubMonitorTrophyColor {
  normal('Normal', 'assets/title/Normal.png'),
  bronze('Bronze', 'assets/title/Bronze.png'),
  silver('Silver', 'assets/title/Silver.png'),
  gold('Gold', 'assets/title/Gold.png'),
  rainbow('Rainbow', 'assets/title/Rainbow.png');

  const SubMonitorTrophyColor(this.code, this.assetPath);
  final String code;
  final String assetPath;

  static SubMonitorTrophyColor fromCode(String? value) {
    final normalized = (value ?? '').trim().toLowerCase();
    for (final color in values) {
      if (color.code.toLowerCase() == normalized) return color;
    }
    return SubMonitorTrophyColor.normal;
  }
}

enum SubMonitorChartDifficulty {
  basic('BSC', 0),
  advanced('ADV', 1),
  expert('EXP', 2),
  master('MST', 3),
  remaster('MST_Re', 4),
  utage('UTG', 5);

  const SubMonitorChartDifficulty(this.assetPrefix, this.levelIndex);
  final String assetPrefix;
  final int levelIndex;

  String get mBaseAsset => 'assets/submonitor/UI_UPE_MBase_$assetPrefix.webp';
  String get jacketBaseAsset =>
      'assets/submonitor/UI_UPE_MusicJacket_Base_$assetPrefix.webp';

  static SubMonitorChartDifficulty fromCode(String? value) {
    for (final diff in values) {
      if (diff.assetPrefix == value || diff.name == value) return diff;
    }
    return SubMonitorChartDifficulty.master;
  }
}

class SubMonitorTravelSlot {
  const SubMonitorTravelSlot({
    this.characterId = 0,
    this.level = 99,
    this.reborn = 0,
    this.name,
  });

  final int characterId;
  final int level;
  final int reborn;
  final String? name;

  int get clampedLevel => level.clamp(0, 9999);
  int get clampedReborn => reborn.clamp(0, 99);

  /// Arcade progression power: any reborn >= 1 already unlocks MAX (`07`) frame/stars.
  int get effectivePower =>
      clampedReborn > 0 ? 9999 + clampedLevel : clampedLevel;

  String get materialSuffix {
    final n = effectivePower;
    if (n >= 9999) return '07';
    if (n >= 999) return '06';
    if (n >= 299) return '05';
    if (n >= 99) return '04';
    if (n >= 49) return '03';
    if (n >= 9) return '02';
    return '01';
  }

  SubMonitorTravelSlot copyWith({
    int? characterId,
    int? level,
    int? reborn,
    String? name,
    bool clearName = false,
  }) {
    return SubMonitorTravelSlot(
      characterId: characterId ?? this.characterId,
      level: level ?? this.level,
      reborn: reborn ?? this.reborn,
      name: clearName ? null : (name ?? this.name),
    );
  }

  Map<String, dynamic> toJson() => {
        'characterId': characterId,
        'level': level,
        'reborn': reborn,
        if (name != null) 'name': name,
      };

  factory SubMonitorTravelSlot.fromJson(Map<String, dynamic> json) {
    return SubMonitorTravelSlot(
      characterId: (json['characterId'] as num?)?.toInt() ?? 0,
      level: ((json['level'] as num?)?.toInt() ?? 99).clamp(0, 9999),
      reborn: ((json['reborn'] as num?)?.toInt() ?? 0).clamp(0, 99),
      name: json['name'] as String?,
    );
  }
}

enum SubMonitorChartType {
  standard('ST'),
  deluxe('DX'),
  utage('UTG');

  const SubMonitorChartType(this.code);
  final String code;

  static SubMonitorChartType fromCode(String? value, {bool fallbackDeluxe = false}) {
    for (final t in values) {
      if (t.code == value || t.name == value) return t;
    }
    return fallbackDeluxe ? SubMonitorChartType.deluxe : SubMonitorChartType.standard;
  }
}

enum SubMonitorUiLanguage {
  en('en', '英文'),
  cn('cn', '中文');

  const SubMonitorUiLanguage(this.code, this.label);
  final String code;
  final String label;

  static SubMonitorUiLanguage fromCode(String? value) {
    for (final lang in values) {
      if (lang.code == value) return lang;
    }
    return SubMonitorUiLanguage.en;
  }
}

enum SubMonitorTrackDisplayMode {
  normal('normal'),
  free('free');

  const SubMonitorTrackDisplayMode(this.code);
  final String code;

  static SubMonitorTrackDisplayMode fromCode(String? value) {
    for (final m in values) {
      if (m.code == value) return m;
    }
    return SubMonitorTrackDisplayMode.normal;
  }
}

class SubMonitorMusicConfig {
  const SubMonitorMusicConfig({
    this.songId,
    this.songTitle = 'QZKago Requiem',
    this.difficulty = SubMonitorChartDifficulty.master,
    this.levelLabel = '14+',
    this.chartType = SubMonitorChartType.deluxe,
    this.utageKanji = '協',
    this.isUtageBuddy = false,
    this.isLong = false,
    this.trackMode = SubMonitorTrackDisplayMode.normal,
    this.trackNumber = 1,
    this.trackTotal = 3,
    this.achievement = 100.5234,
    this.isMultiPlay = false,
    this.maxSync = 2570,
    this.syncRank = 1,
  });

  final String? songId;
  final String songTitle;
  final SubMonitorChartDifficulty difficulty;
  final String levelLabel;
  final SubMonitorChartType chartType;
  final String utageKanji;
  final bool isUtageBuddy;
  final bool isLong;
  final SubMonitorTrackDisplayMode trackMode;
  final int trackNumber;
  final int trackTotal;
  final double achievement;
  final bool isMultiPlay;
  final int maxSync;
  final int syncRank;

  bool get isDeluxe => chartType == SubMonitorChartType.deluxe;

  SubMonitorMusicConfig copyWith({
    String? songId,
    bool clearSongId = false,
    String? songTitle,
    SubMonitorChartDifficulty? difficulty,
    String? levelLabel,
    SubMonitorChartType? chartType,
    String? utageKanji,
    bool? isUtageBuddy,
    bool? isLong,
    SubMonitorTrackDisplayMode? trackMode,
    int? trackNumber,
    int? trackTotal,
    double? achievement,
    bool? isMultiPlay,
    int? maxSync,
    int? syncRank,
  }) {
    final nextTotal = (trackTotal ?? this.trackTotal).clamp(1, 9);
    final nextMode = trackMode ?? this.trackMode;
    final rawTrack = (trackNumber ?? this.trackNumber).clamp(1, 9);
    final nextTrack = nextMode == SubMonitorTrackDisplayMode.normal
        ? rawTrack.clamp(1, nextTotal)
        : rawTrack;

    return SubMonitorMusicConfig(
      songId: clearSongId ? null : (songId ?? this.songId),
      songTitle: songTitle ?? this.songTitle,
      difficulty: difficulty ?? this.difficulty,
      levelLabel: levelLabel ?? this.levelLabel,
      chartType: chartType ?? this.chartType,
      utageKanji: utageKanji ?? this.utageKanji,
      isUtageBuddy: isUtageBuddy ?? this.isUtageBuddy,
      isLong: isLong ?? this.isLong,
      trackMode: nextMode,
      trackNumber: nextTrack,
      trackTotal: nextTotal,
      achievement: (achievement ?? this.achievement).clamp(0.0, 999.9999),
      isMultiPlay: isMultiPlay ?? this.isMultiPlay,
      maxSync: (maxSync ?? this.maxSync).clamp(0, 9999),
      syncRank: (syncRank ?? this.syncRank).clamp(1, 4),
    );
  }

  Map<String, dynamic> toJson() => {
        if (songId != null) 'songId': songId,
        'songTitle': songTitle,
        'difficulty': difficulty.assetPrefix,
        'levelLabel': levelLabel,
        'chartType': chartType.code,
        'isDeluxe': isDeluxe,
        'utageKanji': utageKanji,
        'isUtageBuddy': isUtageBuddy,
        'isLong': isLong,
        'trackMode': trackMode.code,
        'trackNumber': trackNumber,
        'trackTotal': trackTotal,
        'achievement': achievement,
        'isMultiPlay': isMultiPlay,
        'maxSync': maxSync,
        'syncRank': syncRank,
      };

  factory SubMonitorMusicConfig.fromJson(Map<String, dynamic> json) {
    final total = ((json['trackTotal'] as num?)?.toInt() ?? 3).clamp(1, 9);
    final mode = SubMonitorTrackDisplayMode.fromCode(
      json['trackMode'] as String?,
    );
    final numRaw = ((json['trackNumber'] as num?)?.toInt() ?? 1).clamp(1, 9);
    final diff = SubMonitorChartDifficulty.fromCode(
      json['difficulty'] as String?,
    );
    final rawType = json['chartType'] as String?;
    final legacyDeluxe = (json['isDeluxe'] as bool?) ?? false;
    final chartType = rawType != null
        ? SubMonitorChartType.fromCode(rawType, fallbackDeluxe: legacyDeluxe)
        : (diff == SubMonitorChartDifficulty.utage
            ? SubMonitorChartType.utage
            : (legacyDeluxe
                ? SubMonitorChartType.deluxe
                : SubMonitorChartType.standard));

    return SubMonitorMusicConfig(
      songId: json['songId']?.toString(),
      songTitle: (json['songTitle'] as String?) ?? 'QZKago Requiem',
      difficulty: diff,
      levelLabel: (json['levelLabel'] as String?) ?? '14+',
      chartType: chartType,
      utageKanji: (json['utageKanji'] as String?) ?? '協',
      isUtageBuddy: (json['isUtageBuddy'] as bool?) ?? false,
      isLong: (json['isLong'] as bool?) ?? false,
      trackMode: mode,
      trackNumber:
          mode == SubMonitorTrackDisplayMode.normal ? numRaw.clamp(1, total) : numRaw,
      trackTotal: total,
      achievement: ((json['achievement'] as num?)?.toDouble() ?? 100.5234)
          .clamp(0.0, 999.9999),
      isMultiPlay: (json['isMultiPlay'] as bool?) ?? false,
      maxSync: ((json['maxSync'] as num?)?.toInt() ?? 2570).clamp(0, 9999),
      syncRank: ((json['syncRank'] as num?)?.toInt() ?? 1).clamp(1, 4),
    );
  }
}

class SubMonitorConfig {
  const SubMonitorConfig({
    this.mode = SubMonitorDisplayMode.pure,
    this.frameId = 0,
    this.defaultBg = SubMonitorDefaultBg.game2024,
    this.plateId = 0,
    this.iconId = 0,
    this.playerName = 'ｍａｉｍａｉ',
    this.rating = 15240,
    this.classRank = 0,
    this.daniRank = 0,
    this.trophyText = 'はじめまして',
    this.trophyColor = SubMonitorTrophyColor.normal,
    this.showCircle = false,
    this.circleRank = 9,
    this.circleName = 'ChiffonMai',
    this.showArcadeHud = true,
    this.credits = 1,
    this.versionLabel = 'Ver.DX1.50-A',
    this.travelSlots = const [
      SubMonitorTravelSlot(characterId: 0, level: 999),
      SubMonitorTravelSlot(characterId: 0, level: 299),
      SubMonitorTravelSlot(characterId: 0, level: 99),
      SubMonitorTravelSlot(characterId: 0, level: 49),
      SubMonitorTravelSlot(characterId: 0, level: 9),
    ],
    this.partnerId = 0,
    this.music = const SubMonitorMusicConfig(),
    this.uiLanguage = SubMonitorUiLanguage.en,
  });

  final SubMonitorDisplayMode mode;
  final int frameId;
  final SubMonitorDefaultBg defaultBg;
  final int plateId;
  final int iconId;
  final String playerName;
  final int rating;
  final int classRank;
  final int daniRank;
  final String trophyText;
  final SubMonitorTrophyColor trophyColor;
  final bool showCircle;
  final int circleRank;
  final String circleName;
  final bool showArcadeHud;
  final int credits;
  final String versionLabel;
  final List<SubMonitorTravelSlot> travelSlots;
  final int partnerId;
  final SubMonitorMusicConfig music;
  final SubMonitorUiLanguage uiLanguage;

  SubMonitorConfig copyWith({
    SubMonitorDisplayMode? mode,
    int? frameId,
    SubMonitorDefaultBg? defaultBg,
    int? plateId,
    int? iconId,
    String? playerName,
    int? rating,
    int? classRank,
    int? daniRank,
    String? trophyText,
    SubMonitorTrophyColor? trophyColor,
    bool? showCircle,
    int? circleRank,
    String? circleName,
    bool? showArcadeHud,
    int? credits,
    String? versionLabel,
    List<SubMonitorTravelSlot>? travelSlots,
    int? partnerId,
    SubMonitorMusicConfig? music,
    SubMonitorUiLanguage? uiLanguage,
  }) {
    return SubMonitorConfig(
      mode: mode ?? this.mode,
      frameId: frameId ?? this.frameId,
      defaultBg: defaultBg ?? this.defaultBg,
      plateId: plateId ?? this.plateId,
      iconId: iconId ?? this.iconId,
      playerName: playerName ?? this.playerName,
      rating: (rating ?? this.rating).clamp(0, 99999),
      classRank: classRank ?? this.classRank,
      daniRank: daniRank ?? this.daniRank,
      trophyText: trophyText ?? this.trophyText,
      trophyColor: trophyColor ?? this.trophyColor,
      showCircle: showCircle ?? this.showCircle,
      circleRank: circleRank ?? this.circleRank,
      circleName: circleName ?? this.circleName,
      showArcadeHud: showArcadeHud ?? this.showArcadeHud,
      credits: credits ?? this.credits,
      versionLabel: versionLabel ?? this.versionLabel,
      travelSlots: travelSlots ?? this.travelSlots,
      partnerId: partnerId ?? this.partnerId,
      music: music ?? this.music,
      uiLanguage: uiLanguage ?? this.uiLanguage,
    );
  }

  Map<String, dynamic> toJson() => {
        'mode': mode.code,
        'frameId': frameId,
        'defaultBg': defaultBg.code,
        'plateId': plateId,
        'iconId': iconId,
        'playerName': playerName,
        'rating': rating,
        'classRank': classRank,
        'daniRank': daniRank,
        'trophyText': trophyText,
        'trophyColor': trophyColor.code,
        'showCircle': showCircle,
        'circleRank': circleRank,
        'circleName': circleName,
        'showArcadeHud': showArcadeHud,
        'credits': credits,
        'versionLabel': versionLabel,
        'travelSlots': travelSlots.map((e) => e.toJson()).toList(),
        'partnerId': partnerId,
        'music': music.toJson(),
        'uiLanguage': uiLanguage.code,
      };

  factory SubMonitorConfig.fromJson(Map<String, dynamic> json) {
    final rawSlots = json['travelSlots'] as List<dynamic>?;
    final slots = List<SubMonitorTravelSlot>.generate(5, (i) {
      if (rawSlots != null &&
          i < rawSlots.length &&
          rawSlots[i] is Map<String, dynamic>) {
        return SubMonitorTravelSlot.fromJson(
          rawSlots[i] as Map<String, dynamic>,
        );
      }
      if (rawSlots != null && i < rawSlots.length && rawSlots[i] is Map) {
        return SubMonitorTravelSlot.fromJson(
          Map<String, dynamic>.from(rawSlots[i] as Map),
        );
      }
      return const SubMonitorTravelSlot();
    });

    final rawMusic = json['music'];
    return SubMonitorConfig(
      mode: SubMonitorDisplayMode.fromCode(json['mode'] as String?),
      frameId: (json['frameId'] as num?)?.toInt() ?? 0,
      defaultBg: SubMonitorDefaultBg.fromCode(json['defaultBg'] as String?),
      plateId: (json['plateId'] as num?)?.toInt() ?? 0,
      iconId: (json['iconId'] as num?)?.toInt() ?? 0,
      playerName: (json['playerName'] as String?) ?? 'ｍａｉｍａｉ',
      rating: ((json['rating'] as num?)?.toInt() ?? 15240).clamp(0, 99999),
      classRank: ((json['classRank'] as num?)?.toInt() ?? 0).clamp(0, 25),
      daniRank: ((json['daniRank'] as num?)?.toInt() ?? 0).clamp(0, 23),
      trophyText: (json['trophyText'] as String?) ?? 'はじめまして',
      trophyColor: SubMonitorTrophyColor.fromCode(
        json['trophyColor'] as String?,
      ),
      showCircle: (json['showCircle'] as bool?) ?? false,
      circleRank: ((json['circleRank'] as num?)?.toInt() ?? 9).clamp(1, 9),
      circleName: (json['circleName'] as String?) ?? 'ChiffonMai',
      showArcadeHud: (json['showArcadeHud'] as bool?) ?? true,
      credits: ((json['credits'] as num?)?.toInt() ?? 1).clamp(0, 99),
      versionLabel: (json['versionLabel'] as String?) ?? 'Ver.DX1.50-A',
      travelSlots: slots,
      partnerId: (json['partnerId'] as num?)?.toInt() ?? 0,
      music: rawMusic is Map
          ? SubMonitorMusicConfig.fromJson(Map<String, dynamic>.from(rawMusic))
          : const SubMonitorMusicConfig(),
      uiLanguage: SubMonitorUiLanguage.fromCode(json['uiLanguage'] as String?),
    );
  }
}

class SubMonitorPreset {
  const SubMonitorPreset({
    required this.id,
    required this.name,
    required this.updatedAtMs,
    required this.config,
  });

  final String id;
  final String name;
  final int updatedAtMs;
  final SubMonitorConfig config;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'updatedAtMs': updatedAtMs,
        'config': config.toJson(),
      };

  factory SubMonitorPreset.fromJson(Map<String, dynamic> json) {
    final rawConfig = json['config'];
    return SubMonitorPreset(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
      config: rawConfig is Map
          ? SubMonitorConfig.fromJson(Map<String, dynamic>.from(rawConfig))
          : const SubMonitorConfig(),
    );
  }
}

class SubMonitorUiState {
  const SubMonitorUiState({
    this.tabIndex = 0,
    this.activeTravelSlot = 0,
    this.showOcclusionGuide = false,
    this.onlyOwned = false,
    this.sortDescending = false,
    this.comparePresetId,
  });

  final int tabIndex;
  final int activeTravelSlot;
  final bool showOcclusionGuide;
  final bool onlyOwned;
  final bool sortDescending;
  final String? comparePresetId;

  SubMonitorUiState copyWith({
    int? tabIndex,
    int? activeTravelSlot,
    bool? showOcclusionGuide,
    bool? onlyOwned,
    bool? sortDescending,
    String? comparePresetId,
    bool clearComparePreset = false,
  }) {
    return SubMonitorUiState(
      tabIndex: (tabIndex ?? this.tabIndex).clamp(0, 5),
      activeTravelSlot: (activeTravelSlot ?? this.activeTravelSlot).clamp(0, 4),
      showOcclusionGuide: showOcclusionGuide ?? this.showOcclusionGuide,
      onlyOwned: onlyOwned ?? this.onlyOwned,
      sortDescending: sortDescending ?? this.sortDescending,
      comparePresetId: clearComparePreset
          ? null
          : (comparePresetId ?? this.comparePresetId),
    );
  }

  Map<String, dynamic> toJson() => {
        'tabIndex': tabIndex,
        'activeTravelSlot': activeTravelSlot,
        'showOcclusionGuide': showOcclusionGuide,
        'onlyOwned': onlyOwned,
        'sortDescending': sortDescending,
        if (comparePresetId != null) 'comparePresetId': comparePresetId,
      };

  factory SubMonitorUiState.fromJson(Map<String, dynamic> json) {
    return SubMonitorUiState(
      tabIndex: ((json['tabIndex'] as num?)?.toInt() ?? 0).clamp(0, 5),
      activeTravelSlot:
          ((json['activeTravelSlot'] as num?)?.toInt() ?? 0).clamp(0, 4),
      showOcclusionGuide: (json['showOcclusionGuide'] as bool?) ?? false,
      onlyOwned: (json['onlyOwned'] as bool?) ?? false,
      sortDescending: (json['sortDescending'] as bool?) ?? false,
      comparePresetId: json['comparePresetId'] as String?,
    );
  }
}

class SubMonitorPresetStore {
  SubMonitorPresetStore._();
  static final SubMonitorPresetStore instance = SubMonitorPresetStore._();

  static const String _draftKey = 'submonitor_preview_draft_v1';
  static const String _presetsKey = 'submonitor_preview_presets_v1';
  static const String _uiStateKey = 'submonitor_preview_ui_state_v1';

  Future<SubMonitorUiState> loadUiState() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_uiStateKey);
    if (raw == null || raw.isEmpty) {
      return const SubMonitorUiState();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return SubMonitorUiState.fromJson(
          Map<String, dynamic>.from(decoded),
        );
      }
    } catch (_) {}
    return const SubMonitorUiState();
  }

  Future<void> saveUiState(SubMonitorUiState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_uiStateKey, jsonEncode(state.toJson()));
  }

  Future<SubMonitorConfig> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_draftKey);
    if (raw == null || raw.isEmpty) {
      return const SubMonitorConfig();
    }
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return SubMonitorConfig.fromJson(Map<String, dynamic>.from(decoded));
      }
    } catch (_) {}
    return const SubMonitorConfig();
  }

  Future<void> saveDraft(SubMonitorConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftKey, jsonEncode(config.toJson()));
  }

  Future<List<SubMonitorPreset>> loadPresets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_presetsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => SubMonitorPreset.fromJson(Map<String, dynamic>.from(e)))
            .where((p) => p.id.isNotEmpty)
            .toList()
          ..sort((a, b) => b.updatedAtMs.compareTo(a.updatedAtMs));
      }
    } catch (_) {}
    return const [];
  }

  Future<void> savePreset(SubMonitorPreset preset) async {
    final list = (await loadPresets()).toList();
    final idx = list.indexWhere((e) => e.id == preset.id);
    if (idx >= 0) {
      list[idx] = preset;
    } else {
      list.insert(0, preset);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _presetsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> deletePreset(String id) async {
    final list = (await loadPresets()).where((e) => e.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _presetsKey,
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  /// Imports nameplate/avatar/frame/trophy/nickname/rating/travel team
  /// from the active ChiffonMai account caches into [base].
  Future<SubMonitorConfig> importFromCurrentAccount(
    SubMonitorConfig base,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final avatarState = CommunityAvatarStore.instance.value;
    final accountKey = await AccountStore.accountKey();
    final travel = await CommunityAvatarStore.instance
        .loadTravelAppearance(accountKey);

    final nickname = (prefs.getString('userNickname') ?? '').trim();
    final totalRa = prefs.getInt('best50TotalRA') ?? 0;

    Collection? trophy = avatarState.trophy != null
        ? Collection.fromJson(avatarState.trophy!)
        : null;
    if (trophy == null && (avatarState.trophyId ?? 0) > 0) {
      try {
        final catalog = await CollectionsManager().fetchCatalog('trophies');
        for (final item in catalog?.trophies ?? const <Collection>[]) {
          if (item.id == avatarState.trophyId) {
            trophy = item;
            break;
          }
        }
      } catch (_) {}
    }

    final slots = List<SubMonitorTravelSlot>.generate(5, (i) {
      final members = travel.members;
      if (members != null && i < members.length) {
        final m = members[i];
        return SubMonitorTravelSlot(
          characterId: m.character.id,
          level: m.level.clamp(0, 9999),
          reborn: 0,
          name: m.character.name.isEmpty ? null : m.character.name,
        );
      }
      return base.travelSlots[i];
    });

    return base.copyWith(
      frameId: (avatarState.frameId ?? 0) > 0
          ? avatarState.frameId
          : base.frameId,
      plateId: (avatarState.plateId ?? 0) > 0
          ? avatarState.plateId
          : base.plateId,
      iconId: avatarState.avatarId > 0 ? avatarState.avatarId : base.iconId,
      playerName: nickname.isNotEmpty ? nickname : base.playerName,
      rating: totalRa > 0 ? totalRa.clamp(0, 99999) : base.rating,
      trophyText: trophy != null && trophy.name.isNotEmpty
          ? trophy.name
          : base.trophyText,
      trophyColor: trophy != null
          ? SubMonitorTrophyColor.fromCode(trophy.color)
          : base.trophyColor,
      travelSlots: slots,
      partnerId: 0,
    );
  }
}
