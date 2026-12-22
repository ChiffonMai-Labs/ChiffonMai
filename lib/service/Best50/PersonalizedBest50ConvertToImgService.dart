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

class PersonalizedB50ConvertToImg {
  // 全局Key，用于获取widget的渲染对象
  // ignore: unused_field
  static GlobalKey _globalKey = GlobalKey();

  // 导出为图片的方法
  // [warningText] 非空时在标题与统计区之间插入红色告警文案（自定义 Best50 非法数据提示）。
  // [sortLabel] 非空时在标题下方标注当前排序状态（自定义 Best50 一键排序）。
  static Future<File?> convertToImage(
      BuildContext context,
      String title,
      List<Map<String, dynamic>> personalizedSongs,
      List<dynamic>? maimaiMusicData,
      {int? jpegQuality,
      double? averageDxScoreRate,
      String? warningText,
      String? sortLabel,
      bool thunderMode = false,
      bool thunderVertical = true,
      Best50ExportBackground background = Best50ExportBackground.none,
      ExportImageTheme theme = ExportImageTheme.light}) async {
    OverlayEntry? overlayEntry;
    var overlayInserted = false;
    try {
      debugPrint('=== STARTING PERSONALIZED B50 IMAGE CONVERSION ===');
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
        child: await _buildExportImageWidget(context, title, personalizedSongs,
            maimaiMusicData, warningText, sortLabel,
            averageDxScoreRate: averageDxScoreRate,
            thunderMode: thunderMode,
            thunderVertical: thunderVertical,
            background: background,
            theme: theme),
      );

      final thunderCount =
          personalizedSongs.length < 50 ? 50 : personalizedSongs.length;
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

      // 立即移除Overlay，避免占用资源
      overlayEntry.remove();
      overlayInserted = false;

      return await PosterExportUtil.saveImageToGallery(
        finalBytes,
        hasPermission,
        filePrefix: 'personalized_b50',
        extension: extension,
        logTag: 'PersonalizedBest50Export',
      );
    } catch (e, stack) {
      debugPrint('Error converting to image: $e');
      if (overlayInserted) overlayEntry?.remove();
      if (e is AppError) rethrow;
      throw AppErrorMapper.from(
        e,
        stack: stack,
        stage: '导出自定义Best50图片',
        fallbackCode: 'EXP-IMAGE-FAILED',
      );
    }
  }

  /// 构建与实际导出相同的预览 Widget。
  static Future<Widget> buildPreviewWidget(
    BuildContext context,
    String title,
    List<Map<String, dynamic>> personalizedSongs,
    List<dynamic>? maimaiMusicData,
    String? warningText,
    String? sortLabel, {
    double? averageDxScoreRate,
    bool thunderMode = false,
    bool thunderVertical = true,
    Best50ExportBackground background = Best50ExportBackground.none,
    ExportImageTheme theme = ExportImageTheme.light,
  }) =>
      _buildExportImageWidget(
        context,
        title,
        personalizedSongs,
        maimaiMusicData,
        warningText,
        sortLabel,
        averageDxScoreRate: averageDxScoreRate,
        thunderMode: thunderMode,
        thunderVertical: thunderVertical,
        background: background,
        theme: theme,
      );

  // 构建用于导出的Widget
  static Future<Widget> _buildExportImageWidget(
      BuildContext context,
      String title,
      List<Map<String, dynamic>> personalizedSongs,
      List<dynamic>? maimaiMusicData,
      String? warningText,
      String? sortLabel,
      {double? averageDxScoreRate,
      bool thunderMode = false,
      bool thunderVertical = true,
      Best50ExportBackground background = Best50ExportBackground.none,
      ExportImageTheme theme = ExportImageTheme.light}) async {
    if (thunderMode) {
      final totalSlots =
          personalizedSongs.length < 50 ? 50 : personalizedSongs.length;
      final sum = personalizedSongs.fold<int>(
          0, (sum, song) => sum + ((song['ra'] as num?)?.toInt() ?? 0));
      final averageScoreRate = averageDxScoreRate ??
          _averageScoreRate(personalizedSongs, maimaiMusicData);
      final maxIdLength =
          personalizedSongs.any((song) => '${song['song_id']}'.length == 6)
              ? 6
              : 5;
      return ThunderBest50Export.build(
        background: background,
        theme: theme,
        title: title,
        vertical: thunderVertical,
        count: totalSlots,
        statistics: context.l10n.flowP0ChartsTotalRatingP1AverageDX(
            (personalizedSongs.length).toString(),
            (sum).toString(),
            ((averageScoreRate * 100).toStringAsFixed(2)).toString()),
        warning: warningText,
        sortLabel: sortLabel,
        cardBuilder: (index) => index < personalizedSongs.length
            ? _buildGameCard(
                context: context,
                songData: personalizedSongs[index],
                maimaiMusicData: maimaiMusicData,
                index: index,
                maxIdLength: maxIdLength)
            : B50ExportPlaceholderCard(slotLabel: '#${index + 1}'),
      );
    }
    double containerWidth = thunderMode && !thunderVertical ? 17000 : 1700;
    final c = ExportPalette.forTheme(theme);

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
                ExportPosterHeader(title: title),
                SizedBox(height: 16.0),

                // 标题区域
                _buildSectionTitle(context, title),

                // 排序状态标注（自定义 Best50）
                if (sortLabel != null && sortLabel.isNotEmpty) ...[
                  const SizedBox(height: 12.0),
                  Center(
                    child: Container(
                      decoration: BoxDecoration(
                        color: c.panel,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24.0, vertical: 8.0),
                      child: Text(
                        context.l10n.flowCurrentOrderP0((sortLabel).toString()),
                        style: TextStyle(
                          color: c.ink,
                          fontSize: 28.0,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],

                // 非法数据告警（自定义 Best50）
                if (warningText != null && warningText.isNotEmpty) ...[
                  const SizedBox(height: 12.0),
                  Text(
                    warningText,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.negative,
                      fontSize: 30.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],

                SizedBox(height: 16.0),

                // 统计区域
                _buildStatsSection(
                    context, personalizedSongs, averageDxScoreRate),
                SizedBox(height: 16.0),

                // 歌曲卡片网格
                _buildDataCardGrid(
                    context,
                    personalizedSongs,
                    thunderMode ? 1.25 : 1.9,
                    thunderMode ? (thunderVertical ? 1 : 50) : 5,
                    maimaiMusicData),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 构建区域标题
  static Widget _buildSectionTitle(BuildContext context, String title) =>
      ExportSectionTitle(title);

  // 构建统计区域
  static Widget _buildStatsSection(BuildContext context,
      List<Map<String, dynamic>> songs, double? averageDxScoreRate) {
    int totalSongs = songs.length;
    int totalRa =
        songs.fold(0, (sum, song) => sum + ((song['ra'] ?? 0) as int));
    double avgRa = totalSongs > 0 ? totalRa / totalSongs : 0.0;
    double totalAchievement = songs.fold(
        0.0,
        (sum, song) =>
            sum + (double.tryParse(song['achievements'].toString()) ?? 0.0));
    double avgAchievement =
        totalSongs > 0 ? totalAchievement / totalSongs : 0.0;
    final hasAverageDxScoreRate = averageDxScoreRate != null;

    return ExportStatsPanel(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: hasAverageDxScoreRate ? 2 : 3,
              child: ExportHeroBlock(
                centered: true,
                label: context.l10n.flowTotalRA,
                value: '$totalRa',
                caption: context.l10n
                    .flowAverageRAP0((avgRa.toStringAsFixed(1)).toString()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: hasAverageDxScoreRate ? 1 : 2,
              child: ExportStatBlock(
                centered: true,
                label: context.l10n.flowSongs,
                value: '$totalSongs',
                valueSize: 40,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: hasAverageDxScoreRate ? 3 : 4,
              child: averageDxScoreRate == null
                  ? ExportStatBlock(
                      centered: true,
                      label: context.l10n.featureAverageAchievement,
                      value: '${avgAchievement.toStringAsFixed(4)}%',
                    )
                  : ExportAchievementBlock(
                      centered: true,
                      label: context.l10n.flowAverageAchievementDXScoreRate2,
                      achievement: avgAchievement,
                      scoreRate: averageDxScoreRate,
                    ),
            ),
          ],
        ),
      ),
    );
  }

  // 构建卡片网格
  static Widget _buildDataCardGrid(
      BuildContext context,
      List<Map<String, dynamic>> songs,
      double aspectRatio,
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
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          childAspectRatio: aspectRatio,
          mainAxisSpacing: 8.0,
          crossAxisSpacing: 8.0,
        ),
        itemCount: itemCount,
        itemBuilder: (context, index) {
          if (index < songs.length) {
            return _buildGameCard(
              context: context,
              songData: songs[index],
              maimaiMusicData: maimaiMusicData,
              index: index,
              maxIdLength: maxIdLength,
            );
          }
          return B50ExportPlaceholderCard(slotLabel: '#${index + 1}');
        },
      ),
    );
  }

  // 构建游戏卡片（导出版）：委托至通用 B50GameCardWidget，
  // 与 Best50ConvertToImgService 一致采用 scale=1.0，导出图片单卡字号统一。
  static Widget _buildGameCard({
    required BuildContext context,
    required Map<String, dynamic> songData,
    List<dynamic>? maimaiMusicData,
    int index = 0,
    int maxIdLength = 5,
  }) {
    // 解析数据
    double achievementRate =
        double.tryParse(songData['achievements'].toString()) ?? 0.0;
    int score = songData['dxScore'] ?? 0;
    String fc = songData['fc'] ?? '';
    String fs = songData['fs'] ?? '';
    double difficulty = double.tryParse(songData['ds'].toString()) ?? 0.0;
    String rate = songData['rate'] ?? '';
    int levelIndex = songData['level_index'] ?? 0;
    int rating = songData['ra'] ?? 0;
    String type = songData['type'] ?? '';
    String title = songData['title'] ?? context.l10n.flowUnknownSong;
    int songId = songData['song_id'] ?? 0;

    // 计算maxScore
    int maxScore = _calculateMaxScore(songId, levelIndex, maimaiMusicData);

    // 计算星星等级
    double scoreRate =
        _calculateScoreRate(songId, levelIndex, score, maimaiMusicData);
    String stars = StringUtil.formatStars(scoreRate);
    Color starsColor = ColorUtil.getStarsColor(stars);

    final cardColor = ColorUtil.getExportCardColor(
      levelIndex,
      isUtage: songId.toString().length == 6,
    );

    bool dxMode = type == 'DX';
    bool isUtage = songId.toString().length == 6;

    final card = B50GameCardWidget(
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
      scale: 1.0,
      forExport: true,
    );

    // PC50：导出的图片也带上游玩次数（叠层，不影响卡片本身布局）
    final playCount = (songData['playCount'] as num?)?.toInt();
    if (playCount == null) return card;
    return B50GameCardWidget.withBadgeOverlay(
      card: card,
      text: 'PC $playCount',
      scale: 1.0,
      forExport: true,
    );
  }

  // 计算maxScore
  static int _calculateMaxScore(
      int songId, int levelIndex, List<dynamic>? maimaiMusicData) {
    try {
      if (maimaiMusicData == null || maimaiMusicData.isEmpty) return 0;

      dynamic songData;
      try {
        songData =
            maimaiMusicData[MusicDataIndex.indexOf(maimaiMusicData, songId)];
      } catch (_) {
        return 0;
      }

      if (songData['charts'] == null) return 0;

      List<dynamic> charts = songData['charts'];
      if (levelIndex < 0 || levelIndex >= charts.length) return 0;

      dynamic chart = charts[levelIndex];
      if (chart['notes'] == null) return 0;

      List<dynamic> notes = chart['notes'];
      int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
      return notesSum * 3;
    } catch (e) {
      debugPrint('Error calculating max score: $e');
      return 0;
    }
  }

  static double _averageScoreRate(
      List<Map<String, dynamic>> songs, List<dynamic>? maimaiMusicData) {
    if (songs.isEmpty) return 0.0;
    final sum = songs.fold<double>(0.0, (sum, song) {
      return sum +
          _calculateScoreRate(
            (song['song_id'] as num?)?.toInt() ?? 0,
            (song['level_index'] as num?)?.toInt() ?? 0,
            (song['dxScore'] as num?)?.toInt() ?? 0,
            maimaiMusicData,
          );
    });
    return sum / songs.length;
  }

  // 计算scoreRate
  static double _calculateScoreRate(
      int songId, int levelIndex, int score, List<dynamic>? maimaiMusicData) {
    try {
      if (maimaiMusicData == null) return 0.0;

      dynamic songData;
      try {
        songData =
            maimaiMusicData[MusicDataIndex.indexOf(maimaiMusicData, songId)];
      } catch (e) {
        return 0.0;
      }

      if (songData == null || songData['charts'] == null) return 0.0;

      List<dynamic> charts = songData['charts'];
      if (levelIndex < 0 || levelIndex >= charts.length) return 0.0;

      dynamic chart = charts[levelIndex];
      if (chart['notes'] == null) return 0.0;

      List<dynamic> notes = chart['notes'];
      int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
      int maxScore = notesSum * 3;

      return maxScore > 0 ? score / maxScore : 0.0;
    } catch (e) {
      debugPrint('Error calculating score rate: $e');
      return 0.0;
    }
  }
}
