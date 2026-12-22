import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../utils/AppError.dart';
import 'ThunderBest50Export.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/utils/ColorUtil.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import 'package:my_first_flutter_app/utils/PosterExportUtil.dart';
import 'package:my_first_flutter_app/widgets/B50GameCardWidget.dart';
import 'package:my_first_flutter_app/widgets/ExportStatsUi.dart';
import '../../utils/ExportUserInfoWidget.dart';
import '../../utils/MusicDataIndex.dart';

class DiffBest50ConvertToImg {
  // 全局Key，用于获取widget的渲染对象
  // ignore: unused_field
  static GlobalKey _globalKey = GlobalKey();

  // 导出为图片的方法
  static Future<File?> convertToImage(
      BuildContext context,
      Map<String, dynamic>? diffBest50Data,
      List<Map<String, dynamic>> diffSongs,
      List<dynamic>? maimaiMusicData,
      {int currentMode = 0,
      int? jpegQuality,
      bool thunderMode = false,
      bool thunderVertical = true,
      Best50ExportBackground background = Best50ExportBackground.none,
      ExportImageTheme theme = ExportImageTheme.light}) async {
    OverlayEntry? overlayEntry;
    var overlayInserted = false;
    try {
      debugPrint('=== STARTING DIFF IMAGE CONVERSION ===');
      debugPrint(
          'Current platform: ${Platform.operatingSystem} ${Platform.version}');

      // 首先请求存储权限（在导出前请求）
      debugPrint('Step 1: Requesting storage permission...');
      final hasPermission = await PosterExportUtil.requestStoragePermission(
          includeVideos: true);
      debugPrint(
          'Step 1 completed: Storage permission granted: $hasPermission');

      // 创建一个GlobalKey
      GlobalKey globalKey = GlobalKey();

      // 创建一个Widget，用于生成图片
      Widget imageWidget = RepaintBoundary(
        key: globalKey,
        child: await _buildExportImageWidget(
            context, diffBest50Data, diffSongs, maimaiMusicData,
            currentMode: currentMode,
            thunderMode: thunderMode,
            thunderVertical: thunderVertical,
            background: background,
            theme: theme),
      );
      final thunderCount = diffSongs.length < 50 ? 50 : diffSongs.length;
      final exportWidth = thunderMode
          ? ThunderBest50Export.widthFor(thunderCount, thunderVertical)
          : 1700.0;

      // 创建一个屏幕外的OverlayEntry，避免影响主UI
      // 使用Positioned将Widget定位到屏幕外，确保它被渲染但不可见
      overlayEntry = OverlayEntry(
        builder: (context) => Positioned(
          left: -9999, // 移到屏幕外
          top: -9999,
          width: exportWidth,
          child: Material(
            type: MaterialType.transparency,
            child: imageWidget,
          ),
        ),
      );

      // 预加载图片资源
      await Future.wait([
        background.precache(context),
        ExportUserInfoWidget.precacheFrame(context),
      ]);
      if (!context.mounted) {
        throw AppError(
          code: 'EXP-CONTEXT-LOST',
          stage: '预加载导出图片',
          userMessage: appL10n.errExportContextLost,
          suggestion: appL10n.errSuggestionRetryLater,
        );
      }
      debugPrint('Images preloaded');

      // 将OverlayEntry添加到widget树中
      Overlay.of(context).insert(overlayEntry);
      overlayInserted = true;
      debugPrint('Overlay entry inserted');

      // 等待渲染完成（使用WidgetsBinding确保所有帧都已处理）
      await ImageEncodeUtil.waitForRender();
      debugPrint('Render wait completed');

      // 创建一个RenderRepaintBoundary
      final RenderRepaintBoundary? boundary = globalKey.currentContext
          ?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        debugPrint('Error: RenderRepaintBoundary not found');
        throw AppError(
          code: 'EXP-BOUNDARY-MISSING',
          stage: '查找导出画布',
          userMessage: appL10n.errExportBoundaryMissing,
          suggestion: appL10n.errSuggestionRetryLater,
        );
      }
      debugPrint('RenderRepaintBoundary found successfully');

      // 额外等待确保边界框已准备好
      await Future.delayed(Duration(milliseconds: 100));

      // 获取图片数据（异步执行，避免阻塞主线程）
      debugPrint('Starting image capture...');
      final encoded = await ImageEncodeUtil.encodeBoundary(boundary,
          jpegQuality: jpegQuality);
      final Uint8List finalBytes = encoded.bytes;
      final String extension = encoded.extension;

      // 释放图片资源

      // 立即移除Overlay，避免占用资源
      overlayEntry.remove();
      overlayInserted = false;

      return await PosterExportUtil.saveImageToGallery(
        finalBytes,
        hasPermission,
        filePrefix: 'diff_b50_export',
        extension: extension,
        logTag: 'DiffBest50Export',
      );
    } catch (e, stack) {
      debugPrint('Error converting to image: $e');
      if (overlayInserted) overlayEntry?.remove();
      if (e is AppError) rethrow;
      throw AppErrorMapper.from(
        e,
        stack: stack,
        stage: '导出Diff Best50图片',
        fallbackCode: 'EXP-IMAGE-FAILED',
      );
    }
  }

  /// 构建与实际导出相同的预览 Widget。
  static Future<Widget> buildPreviewWidget(
    BuildContext context,
    Map<String, dynamic>? diffBest50Data,
    List<Map<String, dynamic>> diffSongs,
    List<dynamic>? maimaiMusicData, {
    int currentMode = 0,
    bool thunderMode = false,
    bool thunderVertical = true,
    Best50ExportBackground background = Best50ExportBackground.none,
    ExportImageTheme theme = ExportImageTheme.light,
  }) =>
      _buildExportImageWidget(
        context,
        diffBest50Data,
        diffSongs,
        maimaiMusicData,
        currentMode: currentMode,
        thunderMode: thunderMode,
        thunderVertical: thunderVertical,
        background: background,
        theme: theme,
      );

  // 构建用于导出的Widget
  static Future<Widget> _buildExportImageWidget(
      BuildContext context,
      Map<String, dynamic>? diffBest50Data,
      List<Map<String, dynamic>> diffSongs,
      List<dynamic>? maimaiMusicData,
      {int currentMode = 0,
      bool thunderMode = false,
      bool thunderVertical = true,
      Best50ExportBackground background = Best50ExportBackground.none,
      ExportImageTheme theme = ExportImageTheme.light}) async {
    // 计算各项指标
    int diffRatingSum = diffBest50Data?['diffRatingSum'] ?? 0;
    int best50Diff = diffBest50Data?['best50Diff'] ?? 0;
    double diffRatingAverage =
        diffSongs.isNotEmpty ? diffRatingSum / diffSongs.length : 0.0;

    // 计算平均达成率
    double achievementsSum = diffSongs.fold(
        0.0,
        (sum, song) =>
            sum + (double.tryParse(song['achievements'].toString()) ?? 0.0));
    double diffBest50AchievementAverage =
        diffSongs.isNotEmpty ? achievementsSum / diffSongs.length : 0.0;

    // 计算平均scoreRate
    double scoreRateSum = diffSongs.fold(0.0, (sum, song) {
      int songId = song['song_id'] ?? 0;
      int levelIndex = song['level_index'] ?? 0;
      int score = song['dxScore'] ?? 0;
      return sum +
          _calculateScoreRate(songId, levelIndex, score, maimaiMusicData);
    });

    double diffBest50ScoreRateAverage =
        diffSongs.isNotEmpty ? scoreRateSum / diffSongs.length : 0.0;

    if (thunderMode) {
      final totalSlots = diffSongs.length < 50 ? 50 : diffSongs.length;
      final maxIdLength =
          diffSongs.any((song) => '${song['song_id']}'.length == 6) ? 6 : 5;
      return ThunderBest50Export.build(
        background: background,
        theme: theme,
        title: context.l10n.featureFittedBest50,
        vertical: thunderVertical,
        count: totalSlots,
        statistics: context.l10n.flowFittedRatingP0AverageRatingP1Average(
            (diffRatingSum).toString(),
            (diffRatingAverage.toStringAsFixed(1)).toString(),
            (diffBest50AchievementAverage.toStringAsFixed(4)).toString(),
            ((diffBest50ScoreRateAverage * 100).toStringAsFixed(2)).toString()),
        cardBuilder: (index) => index < diffSongs.length
            ? _buildDataGameCard(
                context, diffSongs[index], maimaiMusicData, maxIdLength)
            : B50ExportPlaceholderCard(slotLabel: '#${index + 1}'),
      );
    }
    // 创建一个容器，设置固定宽度以确保布局一致
    double containerWidth = thunderMode && !thunderVertical ? 17000 : 1700;

    return ExportPage(
      background: background,
      theme: theme,
      width: containerWidth,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExportPosterHeader(title: context.l10n.featureFittedBest50),
                SizedBox(height: 16.0),

                // 评分区域
                _buildRatingSection(
                    context,
                    diffRatingSum,
                    diffRatingAverage,
                    best50Diff,
                    diffBest50AchievementAverage,
                    diffBest50ScoreRateAverage,
                    currentMode),
                SizedBox(height: 20.0),

                // 基于拟合难度的Best50 标题区域
                _buildSectionTitle(
                    context, context.l10n.flowBest50BasedOnFittedConstants),
                SizedBox(height: 16.0),

                // 基于拟合难度的Best50 卡片网格 (5列)
                _buildDataCardGrid(
                    context,
                    diffSongs,
                    thunderMode ? 1.25 : 1.9,
                    thunderMode ? (thunderVertical ? 1 : 50) : 5,
                    maimaiMusicData),
                SizedBox(height: 20.0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 构建评分区域
  static Widget _buildRatingSection(
      BuildContext context,
      int diffRatingSum,
      double diffRatingAverage,
      int best50Diff,
      double diffBest50AchievementAverage,
      double diffBest50ScoreRateAverage,
      int currentMode) {
    // 获取模式说明文本
    String modeText = currentMode == 0
        ? context.l10n.flowModeATakeTheTop50Charts
        : (currentMode == 1
            ? context.l10n.flowModeBReplaceConstantsInYourOfficial
            : context.l10n.flowModeCTakeTheTop35Older);

    return ExportStatsPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: ExportHeroBlock(
                    centered: true,
                    label: context.l10n.flowFittedTotalRating,
                    value: '$diffRatingSum',
                    caption: context.l10n.flowAverageP02(
                        (diffRatingAverage.toStringAsFixed(1)).toString()),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ExportStatBlock(
                    centered: true,
                    label: context.l10n.flowDifferenceFromBest50,
                    value: '${best50Diff > 0 ? '+' : ''}$best50Diff',
                    valueSize: 40,
                    positive: best50Diff >= 0,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child: ExportAchievementBlock(
                    centered: true,
                    label: context.l10n.flowAverageAchievementDXScoreRate2,
                    achievement: diffBest50AchievementAverage,
                    scoreRate: diffBest50ScoreRateAverage,
                  ),
                ),
              ],
            ),
          ),
          // 模式说明
          const SizedBox(height: 12),
          Builder(
            builder: (context) => Text(
              modeText,
              style: TextStyle(
                fontSize: 22,
                height: 1.35,
                color: ExportPalette.of(context).muted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 构建区域标题
  static Widget _buildSectionTitle(BuildContext context, String title) =>
      ExportSectionTitle(title);

  // 构建游戏卡片（导出版）：scale=1.0，与导出图片同源。
  // 实际渲染委托给通用 B50GameCardWidget。
  static Widget _buildGameCard({
    required BuildContext context,
    required Color cardColor,
    String songName = '未知歌曲',
    double achievementRate = 0.0,
    double difficulty = 0.0,
    bool dxMode = false,
    bool isUtage = false,
    int score = 0,
    int maxScore = 0,
    int rating = 0,
    String stars = '',
    String fc = '',
    String fs = '',
    String rate = '',
    int? songId,
    Color starsColor = Colors.white,
    int maxIdLength = 5,
  }) {
    return B50GameCardWidget(
      cardColor: cardColor,
      songName: songName,
      achievementRate: achievementRate,
      difficulty: difficulty,
      isFitDiff: true,
      dxMode: dxMode,
      isUtage: isUtage,
      score: score,
      maxScore: maxScore,
      rating: rating,
      stars: stars,
      fc: fc,
      fs: fs,
      rate: rate,
      songId: songId ?? 0,
      starsColor: starsColor,
      maxIdLength: maxIdLength,
      scale: 1.0,
      forExport: true,
    );
  }

  // 星数渲染已统一到通用 widget B50GameCardWidget.buildStarsWidget。

  // 构建数据驱动的卡片网格
  static Widget _buildDataCardGrid(
      BuildContext context,
      List<Map<String, dynamic>> songs,
      double childAspectRatio,
      int crossAxisCount,
      List<dynamic>? maimaiMusicData) {
    // 计算谱面 ID 对齐宽度：若存在 6 位 ID 则按 6 位对齐，否则按 5 位
    int maxIdLength = 5;
    for (final song in songs) {
      final id = (song['song_id'] ?? 0).toString();
      if (id.length == 6) {
        maxIdLength = 6;
        break;
      }
    }
    final itemCount = songs.length < 50 ? 50 : songs.length;
    return Container(
      width: crossAxisCount == 50 ? 17000 : 1700,
      child: GridView.builder(
        shrinkWrap: true,
        physics: NeverScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 8.0,
          mainAxisSpacing: 8.0,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index < songs.length) {
            return _buildDataGameCard(
                context, songs[index], maimaiMusicData, maxIdLength);
          }
          return B50ExportPlaceholderCard(slotLabel: '#${index + 1}');
        },
      ),
    );
  }

  // 根据数据构建游戏卡片
  static Widget _buildDataGameCard(
      BuildContext context,
      Map<String, dynamic> songData,
      List<dynamic>? maimaiMusicData,
      int maxIdLength) {
    // 解析数据
    double achievementRate =
        double.tryParse(songData['achievements'].toString()) ?? 0.0;
    int score = songData['dxScore'] ?? 0;
    String fc = songData['fc'] ?? '';
    String fs = songData['fs'] ?? '';
    double difficulty = double.tryParse(songData['fit_diff'].toString()) ?? 0.0;
    String rate = songData['rate'] ?? '';
    int levelIndex = songData['level_index'] ?? 0;
    int rating = songData['diffRating'] ?? 0;
    String type = songData['type'] ?? '';
    String title = songData['title'] ?? context.l10n.flowUnknownSong;
    int songId = songData['song_id'] ?? 0;

    // 计算星星等级（使用与App相同的StringUtil）
    double scoreRate =
        _calculateScoreRate(songId, levelIndex, score, maimaiMusicData);
    String stars = StringUtil.formatStars(scoreRate);
    Color starsColor = ColorUtil.getStarsColor(stars);

    // 计算maxScore
    int maxScore = _calculateMaxScore(songId, levelIndex, maimaiMusicData);

    final cardColor = ColorUtil.getExportCardColor(
      levelIndex,
      isUtage: songId.toString().length == 6,
    );

    // 判断是否为DX模式或UT模式
    bool dxMode = type == 'DX';
    bool isUtage = songId.toString().length == 6;

    return _buildGameCard(
      context: context,
      cardColor: cardColor,
      songName: title,
      achievementRate: achievementRate,
      difficulty: difficulty,
      dxMode: dxMode,
      isUtage: isUtage,
      score: score,
      maxScore: maxScore,
      rating: rating,
      stars: stars,
      fc: fc,
      fs: fs,
      rate: rate,
      songId: songId,
      starsColor: starsColor,
      maxIdLength: maxIdLength,
    );
  }

  // 计算maxScore
  static int _calculateMaxScore(
      int songId, int levelIndex, List<dynamic>? maimaiMusicData) {
    try {
      if (maimaiMusicData == null || maimaiMusicData.isEmpty) {
        return 0;
      }

      // 查找对应的歌曲数据
      dynamic songData;
      try {
        songData =
            maimaiMusicData[MusicDataIndex.indexOf(maimaiMusicData, songId)];
      } catch (_) {
        // 如果找不到歌曲，返回0
        return 0;
      }

      if (songData['charts'] == null) return 0;

      // 查找对应的charts
      List<dynamic> charts = songData['charts'];
      if (levelIndex < 0 || levelIndex >= charts.length) return 0;

      dynamic chart = charts[levelIndex];
      if (chart['notes'] == null) return 0;

      // 计算maxScore
      List<dynamic> notes = chart['notes'];
      int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
      return notesSum * 3;
    } catch (e) {
      debugPrint('Error calculating max score: $e');
      return 0;
    }
  }

  // 计算scoreRate
  static double _calculateScoreRate(
      int songId, int levelIndex, int score, List<dynamic>? maimaiMusicData) {
    try {
      if (maimaiMusicData == null) return 0.0;

      // 查找对应的歌曲
      dynamic songData;
      try {
        songData =
            maimaiMusicData[MusicDataIndex.indexOf(maimaiMusicData, songId)];
      } catch (e) {
        // 如果找不到歌曲，返回0.0
        return 0.0;
      }

      if (songData == null || songData['charts'] == null) return 0.0;

      // 查找对应的charts
      List<dynamic> charts = songData['charts'];
      if (levelIndex < 0 || levelIndex >= charts.length) return 0.0;

      dynamic chart = charts[levelIndex];
      if (chart['notes'] == null) return 0.0;

      // 计算maxScore
      List<dynamic> notes = chart['notes'];
      int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
      int maxScore = notesSum * 3;

      // 计算scoreRate
      return maxScore > 0 ? score / maxScore : 0.0;
    } catch (e) {
      debugPrint('Error calculating score rate: $e');
      return 0.0;
    }
  }
}
