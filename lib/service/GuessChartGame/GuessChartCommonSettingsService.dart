import 'package:my_first_flutter_app/constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/entity/DXRating/MaiTagsModel.dart';
import 'package:my_first_flutter_app/manager/DXRating/MaiTagsManager.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcChartTagService.dart';
import 'GuessChartSettingsStore.dart';
import '../../utils/GuessPixelation.dart';

class GuessChartCommonSettingsService {
  // 单例模式
  static final GuessChartCommonSettingsService _instance =
      GuessChartCommonSettingsService._internal();
  factory GuessChartCommonSettingsService() => _instance;
  GuessChartCommonSettingsService._internal();

  final GuessChartSettingsStore _settingsStore = GuessChartSettingsStore();

  // 默认设置
  static const List<String> defaultSelectedVersions = []; // 空列表表示全部
  static const double defaultMasterMinDx = 1.0;
  static const double defaultMasterMaxDx = 15.0;
  static const List<String> defaultSelectedGenres = []; // 空列表表示全部
  static const int defaultMaxGuesses = 10;
  static const int defaultTimeLimit = 0; // 0表示无限制
  static const int defaultBlurLevel = 50; // 模糊程度，默认50%
  static const int defaultPixelationLevel = GuessPixelation.defaultLevel;
  static const int defaultSongCount = 3; // 每次抽取歌曲数，默认3首
  static const int defaultNonEnglishCharThreshold = 50; // 非英文字符占比阈值，默认50%
  static const int defaultFlashDurationMs = 300; // 曲绘快闪时长，默认300ms
  static const int defaultTileCount = 1000; // 拼图猜歌曲绘切块数，默认1000
  static const int defaultTileRevealIntervalMs = 1500; // 拼图猜歌每批小块揭示间隔，默认1500ms
  static const int defaultPeekDurationSeconds = 8; // 谱面片段猜歌的片段时长，默认8秒
  static const List<String> defaultPeekDifficulties = [
    '4'
  ]; // 谱面片段猜歌的难度随机池（inote 编号），默认 EXPERT
  static const double defaultPeekFlowSpeed = 8.0; // 谱面片段猜歌的流速，默认 8（播放器默认值）
  static const double defaultPeekTouchSpeed = 8.0; // 谱面片段猜歌的 TOUCH 流速，默认 8
  static const double defaultPeekSlideDisplayTiming = 0.0; // SLIDE 显示时机，默认 0.0
  static const double defaultPeekPlaybackRate = 1.0; // 谱面片段播放倍速，默认 1.0
  static const String defaultPeekMirror = 'none'; // 谱面片段猜歌的镜像（SimaiMirrorMode.name）
  static const String defaultPeekNoteStyle = 'simple'; // TAP 样式
  static const String defaultPeekHoldStyle = 'simple'; // HOLD 样式
  static const String defaultPeekBackgroundMode = 'judgeLine'; // 判定线样式
  static const int defaultPlayDurationSeconds = 5; // 歌曲片段猜歌的播放时长，默认5秒
  static const double defaultAudioRate = 1.25;
  static const String defaultTagSource = 'awmc'; // 猜歌提示使用的 MASTER 标签来源
  static const double minAudioRate = 0.1;
  static const double maxAudioRate = 5.0;
  static const double minPeekFlowSpeed = 1.0;
  static const double maxPeekFlowSpeed = 10.25;
  static const double minPeekSlideDisplayTiming = -1.0;
  static const double maxPeekSlideDisplayTiming = 1.0;
  static const double minPeekPlaybackRate = 0.1;
  static const double maxPeekPlaybackRate = 3.0;
  static const String _audioRateKey = CacheKeyConstant.guessChartAudioRate;

  static String normalizeTagSource(String? value) =>
      value == 'dxrating' ? 'dxrating' : defaultTagSource;

  /// 按当前猜歌设置读取 MASTER 标签源实体。
  static Future<MaiTagsEntity?> loadTagDataForCurrentSource() async {
    final settings = await GuessChartCommonSettingsService().loadSettings();
    final source = normalizeTagSource(settings['tagSource'] as String?);
    if (source == 'dxrating') {
      return MaiTagsManager().getServerTags();
    }
    return AwmcChartTagService.getTagsEntity();
  }

  /// 按当前猜歌设置构建 `曲名#sheetType#difficulty` → 标签 ID 列表映射。
  static Future<Map<String, List<int>>>
      buildSongIdToTagIdsMapForCurrentSource() async {
    final settings = await GuessChartCommonSettingsService().loadSettings();
    final source = normalizeTagSource(settings['tagSource'] as String?);
    final entity = source == 'dxrating'
        ? await MaiTagsManager().getServerTags()
        : await AwmcChartTagService.getTagsEntity();
    if (entity == null) return {};
    return source == 'dxrating'
        ? MaiTagsManager().buildSongIdToTagIdsMap(entity)
        : AwmcChartTagService.buildSongIdToTagIdsMap(entity);
  }

  /// 按当前猜歌设置构建标签 ID → 名称映射。
  static Future<Map<int, String>> buildTagIdToNameMapForCurrentSource() async {
    final entity = await loadTagDataForCurrentSource();
    if (entity == null) return {};
    return {
      for (final tag in entity.tags) tag.id: tag.localizedName.zhHans,
    };
  }

  static double normalizeAudioRate(num? value) =>
      value == null || !value.isFinite
          ? defaultAudioRate
          : value.toDouble().clamp(minAudioRate, maxAudioRate);

  static double normalizePeekSpeed(num? value, {double fallback = 8.0}) {
    final raw = value != null && value.isFinite ? value.toDouble() : fallback;
    final clamped = raw.clamp(minPeekFlowSpeed, maxPeekFlowSpeed).toDouble();
    return ((clamped * 4.0).round() / 4.0).toDouble();
  }

  static double normalizePeekSlideDisplayTiming(num? value) {
    final raw = value != null && value.isFinite
        ? value.toDouble()
        : defaultPeekSlideDisplayTiming;
    final clamped =
        raw.clamp(minPeekSlideDisplayTiming, maxPeekSlideDisplayTiming).toDouble();
    final rounded = (clamped * 10.0).round() / 10.0;
    return rounded.abs() < 1e-6 ? 0.0 : rounded;
  }

  static double normalizePeekPlaybackRate(num? value) {
    final raw = value != null && value.isFinite
        ? value.toDouble()
        : defaultPeekPlaybackRate;
    final clamped =
        raw.clamp(minPeekPlaybackRate, maxPeekPlaybackRate).toDouble();
    return ((clamped * 20.0).round() / 20.0).toDouble();
  }

  static String normalizePeekNoteStyle(String? value) {
    if (value == 'classic') return 'arcade';
    return const {'simple', 'arcade', 'bear', 'bar', 'tapKun'}.contains(value)
        ? value!
        : defaultPeekNoteStyle;
  }

  static String normalizePeekHoldStyle(String? value) {
    if (value == 'classic') return 'arcade';
    return const {'simple', 'arcade'}.contains(value)
        ? value!
        : defaultPeekHoldStyle;
  }

  static String normalizePeekBackgroundMode(String? value) =>
      const {
            'none',
            'dots',
            'judgeLine',
            'judgeZone',
            'maimai',
            'green',
            'orange',
            'pink',
            'murasaki',
            'milk',
            'finale',
            'dx',
            'splash',
            'universe',
            'festival',
            'buddies',
            'prism',
          }.contains(value)
          ? value!
          : defaultPeekBackgroundMode;

  /// 合法的难度编号（inote）。与页面 `GuessChartByChartPeekPage._difficultyNames`
  /// 保持同一套取值：**没有 '1'**（BASIC 是 '2'）。
  /// 原先这里写成 {'1'...'6'}，比实际可选的难度多了一个不存在的 '1'，
  /// 真正接入校验时会放进一个永远取不到谱面的难度。
  static const Set<String> allowedDifficultyInotes = {'2', '3', '4', '5', '6'};

  // 保存设置
  Future<void> saveSettings({
    required List<String> selectedVersions,
    required double masterMinDx,
    required double masterMaxDx,
    required List<String> selectedGenres,
    required int maxGuesses,
    required int timeLimit,
    int? blurLevel,
    int? pixelationLevel,
    int? songCount,
    int? nonEnglishCharThreshold,
    int? flashDurationMs,
    int? tileCount,
    int? tileRevealIntervalMs,
    int? peekDurationSeconds,
    List<String>? peekDifficulties,
    double? peekFlowSpeed,
    double? peekTouchSpeed,
    double? peekSlideDisplayTiming,
    double? peekPlaybackRate,
    String? peekMirror,
    String? peekNoteStyle,
    String? peekHoldStyle,
    String? peekBackgroundMode,
    int? playDurationSeconds,
    double? audioRate,
    String? tagSource,
  }) async {
    final values = <String, Object>{
      CacheKeyConstant.guessChartSelectedVersions: selectedVersions,
      CacheKeyConstant.guessChartMasterMinDx: masterMinDx,
      CacheKeyConstant.guessChartMasterMaxDx: masterMaxDx,
      CacheKeyConstant.guessChartSelectedGenres: selectedGenres,
      CacheKeyConstant.guessChartMaxGuesses: maxGuesses,
      CacheKeyConstant.guessChartTimeLimit: timeLimit,
    };
    if (audioRate != null) {
      values[_audioRateKey] = normalizeAudioRate(audioRate);
    }
    if (blurLevel != null) {
      values[CacheKeyConstant.guessChartBlurLevel] = blurLevel;
    }
    if (pixelationLevel != null) {
      values[CacheKeyConstant.guessChartPixelationLevel] = GuessPixelation.normalize(pixelationLevel);
    }
    if (songCount != null) {
      values[CacheKeyConstant.guessChartSongCount] = songCount;
    }
    if (nonEnglishCharThreshold != null) {
      values[CacheKeyConstant.guessChartNonEnglishCharThreshold] =
          nonEnglishCharThreshold;
    }
    if (flashDurationMs != null) {
      values[CacheKeyConstant.guessChartFlashDuration] = flashDurationMs;
    }
    if (tileCount != null) {
      values[CacheKeyConstant.guessChartTileCount] = tileCount;
    }
    if (tileRevealIntervalMs != null) {
      values[CacheKeyConstant.guessTileRevealInterval] = tileRevealIntervalMs;
    }
    if (peekDurationSeconds != null) {
      values[CacheKeyConstant.guessChartPeekDuration] = peekDurationSeconds;
    }
    if (peekDifficulties != null) {
      values[CacheKeyConstant.guessChartPeekDifficulties] = peekDifficulties;
    }
    if (peekFlowSpeed != null) {
      values[CacheKeyConstant.guessChartPeekFlowSpeed] =
          normalizePeekSpeed(peekFlowSpeed, fallback: defaultPeekFlowSpeed);
    }
    if (peekTouchSpeed != null) {
      values[CacheKeyConstant.guessChartPeekTouchSpeed] =
          normalizePeekSpeed(peekTouchSpeed, fallback: defaultPeekTouchSpeed);
    }
    if (peekSlideDisplayTiming != null) {
      values[CacheKeyConstant.guessChartPeekSlideDisplayTiming] =
          normalizePeekSlideDisplayTiming(peekSlideDisplayTiming);
    }
    if (peekPlaybackRate != null) {
      values[CacheKeyConstant.guessChartPeekPlaybackRate] =
          normalizePeekPlaybackRate(peekPlaybackRate);
    }
    if (peekMirror != null) {
      values[CacheKeyConstant.guessChartPeekMirror] = peekMirror;
    }
    if (peekNoteStyle != null) {
      values[CacheKeyConstant.guessChartPeekNoteStyle] =
          normalizePeekNoteStyle(peekNoteStyle);
    }
    if (peekHoldStyle != null) {
      values[CacheKeyConstant.guessChartPeekHoldStyle] =
          normalizePeekHoldStyle(peekHoldStyle);
    }
    if (peekBackgroundMode != null) {
      values[CacheKeyConstant.guessChartPeekBackgroundMode] =
          normalizePeekBackgroundMode(peekBackgroundMode);
    }
    if (playDurationSeconds != null) {
      values[CacheKeyConstant.guessChartPlayDuration] = playDurationSeconds;
    }
    if (tagSource != null) {
      values[CacheKeyConstant.guessChartTagSource] =
          normalizeTagSource(tagSource);
    }
    await _settingsStore.write(values);
  }

  // 加载设置
  Future<Map<String, dynamic>> loadSettings() async {
    final values = await _settingsStore.read(_settingsKeys);
    List<String> stringList(String key, List<String> fallback) {
      final value = values[key];
      return value is List ? value.cast<String>() : fallback;
    }

    T valueOr<T>(String key, T fallback) {
      final value = values[key];
      return value is T ? value : fallback;
    }

    final audioRate = values[_audioRateKey];
    return {
      'audioRate': normalizeAudioRate(audioRate is num ? audioRate : null),
      'selectedVersions': stringList(
        CacheKeyConstant.guessChartSelectedVersions,
        defaultSelectedVersions,
      ),
      'masterMinDx': valueOr(
        CacheKeyConstant.guessChartMasterMinDx,
        defaultMasterMinDx,
      ),
      'masterMaxDx': valueOr(
        CacheKeyConstant.guessChartMasterMaxDx,
        defaultMasterMaxDx,
      ),
      'selectedGenres': stringList(
        CacheKeyConstant.guessChartSelectedGenres,
        defaultSelectedGenres,
      ),
      'maxGuesses': valueOr(
        CacheKeyConstant.guessChartMaxGuesses,
        defaultMaxGuesses,
      ),
      'timeLimit': valueOr(
        CacheKeyConstant.guessChartTimeLimit,
        defaultTimeLimit,
      ),
      'blurLevel': valueOr(
        CacheKeyConstant.guessChartBlurLevel,
        defaultBlurLevel,
      ),
      'pixelationLevel': GuessPixelation.normalize(valueOr(
        CacheKeyConstant.guessChartPixelationLevel, defaultPixelationLevel)),
      'songCount': valueOr(
        CacheKeyConstant.guessChartSongCount,
        defaultSongCount,
      ),
      'nonEnglishCharThreshold': valueOr(
        CacheKeyConstant.guessChartNonEnglishCharThreshold,
        defaultNonEnglishCharThreshold,
      ),
      'flashDurationMs': valueOr(
        CacheKeyConstant.guessChartFlashDuration,
        defaultFlashDurationMs,
      ),
      'tileCount': valueOr(
        CacheKeyConstant.guessChartTileCount,
        defaultTileCount,
      ),
      'tileRevealIntervalMs': valueOr(
        CacheKeyConstant.guessTileRevealInterval,
        defaultTileRevealIntervalMs,
      ),
      'peekDurationSeconds': valueOr(
        CacheKeyConstant.guessChartPeekDuration,
        defaultPeekDurationSeconds,
      ),
      'peekDifficulties': stringList(
        CacheKeyConstant.guessChartPeekDifficulties,
        defaultPeekDifficulties,
      ),
      'peekFlowSpeed': normalizePeekSpeed(
        values[CacheKeyConstant.guessChartPeekFlowSpeed] as num?,
        fallback: defaultPeekFlowSpeed,
      ),
      'peekTouchSpeed': normalizePeekSpeed(
        values[CacheKeyConstant.guessChartPeekTouchSpeed] as num?,
        fallback: defaultPeekTouchSpeed,
      ),
      'peekSlideDisplayTiming': normalizePeekSlideDisplayTiming(
        values[CacheKeyConstant.guessChartPeekSlideDisplayTiming] as num?,
      ),
      'peekPlaybackRate': normalizePeekPlaybackRate(
        values[CacheKeyConstant.guessChartPeekPlaybackRate] as num?,
      ),
      'peekMirror': valueOr(
        CacheKeyConstant.guessChartPeekMirror,
        defaultPeekMirror,
      ),
      'peekNoteStyle': normalizePeekNoteStyle(
        values[CacheKeyConstant.guessChartPeekNoteStyle] as String?,
      ),
      'peekHoldStyle': normalizePeekHoldStyle(
        values[CacheKeyConstant.guessChartPeekHoldStyle] as String?,
      ),
      'peekBackgroundMode': normalizePeekBackgroundMode(
        values[CacheKeyConstant.guessChartPeekBackgroundMode] as String?,
      ),
      'playDurationSeconds': valueOr(
        CacheKeyConstant.guessChartPlayDuration,
        defaultPlayDurationSeconds,
      ),
      'tagSource': normalizeTagSource(
        values[CacheKeyConstant.guessChartTagSource] as String?,
      ),
    };
  }

  static const Set<String> _settingsKeys = {
    _audioRateKey,
    CacheKeyConstant.guessChartTagSource,
    CacheKeyConstant.guessChartSelectedVersions,
    CacheKeyConstant.guessChartMasterMinDx,
    CacheKeyConstant.guessChartMasterMaxDx,
    CacheKeyConstant.guessChartSelectedGenres,
    CacheKeyConstant.guessChartMaxGuesses,
    CacheKeyConstant.guessChartTimeLimit,
    CacheKeyConstant.guessChartBlurLevel,
    CacheKeyConstant.guessChartPixelationLevel,
    CacheKeyConstant.guessChartSongCount,
    CacheKeyConstant.guessChartNonEnglishCharThreshold,
    CacheKeyConstant.guessChartFlashDuration,
    CacheKeyConstant.guessChartTileCount,
    CacheKeyConstant.guessTileRevealInterval,
    CacheKeyConstant.guessChartPeekDuration,
    CacheKeyConstant.guessChartPeekDifficulties,
    CacheKeyConstant.guessChartPeekFlowSpeed,
    CacheKeyConstant.guessChartPeekTouchSpeed,
    CacheKeyConstant.guessChartPeekSlideDisplayTiming,
    CacheKeyConstant.guessChartPeekPlaybackRate,
    CacheKeyConstant.guessChartPeekMirror,
    CacheKeyConstant.guessChartPeekNoteStyle,
    CacheKeyConstant.guessChartPeekHoldStyle,
    CacheKeyConstant.guessChartPeekBackgroundMode,
    CacheKeyConstant.guessChartPlayDuration,
  };

  // 重置为默认设置
  Future<void> resetToDefault() async {
    await saveSettings(
      selectedVersions: defaultSelectedVersions,
      masterMinDx: defaultMasterMinDx,
      masterMaxDx: defaultMasterMaxDx,
      selectedGenres: defaultSelectedGenres,
      maxGuesses: defaultMaxGuesses,
      timeLimit: defaultTimeLimit,
      blurLevel: defaultBlurLevel,
      pixelationLevel: defaultPixelationLevel,
      songCount: defaultSongCount,
      nonEnglishCharThreshold: defaultNonEnglishCharThreshold,
      flashDurationMs: defaultFlashDurationMs,
      tileCount: defaultTileCount,
      tileRevealIntervalMs: defaultTileRevealIntervalMs,
      peekDurationSeconds: defaultPeekDurationSeconds,
      peekDifficulties: defaultPeekDifficulties,
      peekFlowSpeed: defaultPeekFlowSpeed,
      peekTouchSpeed: defaultPeekTouchSpeed,
      peekSlideDisplayTiming: defaultPeekSlideDisplayTiming,
      peekPlaybackRate: defaultPeekPlaybackRate,
      peekMirror: defaultPeekMirror,
      peekNoteStyle: defaultPeekNoteStyle,
      peekHoldStyle: defaultPeekHoldStyle,
      peekBackgroundMode: defaultPeekBackgroundMode,
      playDurationSeconds: defaultPlayDurationSeconds,
      audioRate: defaultAudioRate,
      tagSource: defaultTagSource,
    );
  }

  /// 默认设置，**与 [loadSettings] 同结构、同 key**。
  ///
  /// 这是「重置」类 UI 的唯一真源：各页面不要自己硬编码默认值。
  /// 原先 9 个页面的「重置所有设置」按钮各自手写一份字面量，结果是
  /// 歌曲片段页的重置漏了播放时长（同页另一个重置入口却有），
  /// 而且新增设置项时极易漏改某一页。改从这里取值就不会再漂移。
  ///
  /// `test/guess_settings_test.dart` 会断言它和 [resetToDefault] 之后
  /// [loadSettings] 的结果一致，防止两边再次走偏。
  Map<String, dynamic> defaultSettings() => {
        'audioRate': defaultAudioRate,
        'selectedVersions': List<String>.from(defaultSelectedVersions),
        'masterMinDx': defaultMasterMinDx,
        'masterMaxDx': defaultMasterMaxDx,
        'selectedGenres': List<String>.from(defaultSelectedGenres),
        'maxGuesses': defaultMaxGuesses,
        'timeLimit': defaultTimeLimit,
        'blurLevel': defaultBlurLevel,
        'pixelationLevel': defaultPixelationLevel,
        'songCount': defaultSongCount,
        'nonEnglishCharThreshold': defaultNonEnglishCharThreshold,
        'flashDurationMs': defaultFlashDurationMs,
        'tileCount': defaultTileCount,
        'tileRevealIntervalMs': defaultTileRevealIntervalMs,
        'peekDurationSeconds': defaultPeekDurationSeconds,
        'peekDifficulties': List<String>.from(defaultPeekDifficulties),
        'peekFlowSpeed': defaultPeekFlowSpeed,
        'peekTouchSpeed': defaultPeekTouchSpeed,
        'peekSlideDisplayTiming': defaultPeekSlideDisplayTiming,
        'peekPlaybackRate': defaultPeekPlaybackRate,
        'peekMirror': defaultPeekMirror,
        'peekNoteStyle': defaultPeekNoteStyle,
        'peekHoldStyle': defaultPeekHoldStyle,
        'peekBackgroundMode': defaultPeekBackgroundMode,
        'playDurationSeconds': defaultPlayDurationSeconds,
        'tagSource': defaultTagSource,
      };

  // 验证设置
  bool validateSettings(Map<String, dynamic> settings) {
    final rate =
        (settings['audioRate'] as num?)?.toDouble() ?? defaultAudioRate;
    if (!rate.isFinite || rate < minAudioRate || rate > maxAudioRate) {
      return false;
    }
    // 检查MASTER定数范围
    double minDx = settings['masterMinDx'] ?? defaultMasterMinDx;
    double maxDx = settings['masterMaxDx'] ?? defaultMasterMaxDx;
    if (minDx < 1.0 || maxDx > 15.0 || minDx > maxDx) {
      return false;
    }

    // 检查猜测次数
    int maxGuesses = settings['maxGuesses'] ?? defaultMaxGuesses;
    if (maxGuesses < 1 && maxGuesses != 0) {
      // 0表示无限制
      return false;
    }

    // 检查时间限制
    int timeLimit = settings['timeLimit'] ?? defaultTimeLimit;
    if (timeLimit < 0) {
      return false;
    }

    // 检查模糊程度
    final pixelationLevel = settings['pixelationLevel'] ?? defaultPixelationLevel;
    if (pixelationLevel is! int || pixelationLevel < 0 || pixelationLevel > 100) return false;
    int blurLevel = settings['blurLevel'] ?? defaultBlurLevel;
    if (blurLevel < 0 || blurLevel > 100) {
      return false;
    }

    // 检查歌曲数量
    int songCount = settings['songCount'] ?? defaultSongCount;
    if (songCount < 1 || songCount > 10) {
      return false;
    }

    // 检查非英文字符占比阈值
    int nonEnglishCharThreshold =
        settings['nonEnglishCharThreshold'] ?? defaultNonEnglishCharThreshold;
    if (nonEnglishCharThreshold < 0 || nonEnglishCharThreshold > 100) {
      return false;
    }

    // 检查快闪时长
    int flashDurationMs = settings['flashDurationMs'] ?? defaultFlashDurationMs;
    if (flashDurationMs < 100 || flashDurationMs > 3000) {
      return false;
    }

    // 检查拼图切块数
    int tileCount = settings['tileCount'] ?? defaultTileCount;
    if (tileCount < 100 || tileCount > 10000) {
      return false;
    }

    // 检查小块揭示间隔
    int tileRevealIntervalMs =
        settings['tileRevealIntervalMs'] ?? defaultTileRevealIntervalMs;
    if (tileRevealIntervalMs < 100 || tileRevealIntervalMs > 10000) {
      return false;
    }

    // 检查谱面片段时长
    int peekDurationSeconds =
        settings['peekDurationSeconds'] ?? defaultPeekDurationSeconds;
    if (peekDurationSeconds < 3 || peekDurationSeconds > 60) {
      return false;
    }

    // 检查谱面片段难度池（允许的 inote 编号）
    final List<String> peekDifficulties =
        (settings['peekDifficulties'] as List?)?.cast<String>() ??
            defaultPeekDifficulties;
    if (peekDifficulties.isEmpty ||
        peekDifficulties.any((d) => !allowedDifficultyInotes.contains(d))) {
      return false;
    }

    // 检查歌曲片段播放时长
    final int playDurationSeconds =
        settings['playDurationSeconds'] ?? defaultPlayDurationSeconds;
    if (playDurationSeconds < 1 || playDurationSeconds > 30) {
      return false;
    }

    // 检查猜歌提示标签来源
    final dynamic tagSource = settings['tagSource'];
    if (tagSource != null && tagSource != 'awmc' && tagSource != 'dxrating') {
      return false;
    }

    return true;
  }
}
