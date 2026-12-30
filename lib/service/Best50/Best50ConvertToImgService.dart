import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'ThunderBest50Export.dart';
import 'Best50PngMetadata.dart';
import 'package:my_first_flutter_app/widgets/B50GameCardWidget.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/utils/ColorUtil.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import 'package:my_first_flutter_app/utils/PosterExportUtil.dart';
import 'package:my_first_flutter_app/widgets/ExportStatsUi.dart';
import '../../utils/AppError.dart';
import '../../utils/MusicDataIndex.dart';
import '../../utils/ExportDiagnostics.dart';
import '../../utils/ExportUserInfoWidget.dart';
import '../../utils/RatingFormula.dart';

class B50ConvertToImg {
  // 全局Key，用于获取widget的渲染对象
  // ignore: unused_field
  static GlobalKey _globalKey = GlobalKey();

  // 导出为图片的方法
  static Future<File?> convertToImage(
          BuildContext context,
          Map<String, dynamic>? b50Data,
          List<Map<String, dynamic>> sdSongs,
          List<Map<String, dynamic>> dxSongs,
          List<dynamic>? maimaiMusicData,
          {bool isTheoreticalMode = false,
          String? title,
          int? jpegQuality,
          int? selectedPlateId,
          bool thunderMode = false,
          bool thunderVertical = true,
          Best50ExportBackground background = Best50ExportBackground.none,
          ExportImageTheme theme = ExportImageTheme.light}) =>
      ExportDiagnostics.run('Best50转换', (log) async {
        OverlayEntry? overlayEntry;
        var overlayInserted = false;
        try {
          debugPrint('=== STARTING IMAGE CONVERSION ===');
          debugPrint(
              'Current platform: ${Platform.operatingSystem} ${Platform.version}');
          log.note(
              'Best50配置：格式=${jpegQuality == null ? "PNG无损" : "JPEG Q$jpegQuality"} '
              '雷霆=$thunderMode 纵向=$thunderVertical 主题=${theme.name} '
              '旧曲=${sdSongs.length} 新曲=${dxSongs.length} 理论模式=$isTheoreticalMode');

          // 首先请求存储权限（在导出前请求）
          debugPrint('Step 1: Requesting storage permission...');
          final hasPermission = await log.step(
              '查询或请求存储权限',
              () => PosterExportUtil.requestStoragePermission(includeVideos: true));
          debugPrint(
              'Step 1 completed: Storage permission granted: $hasPermission');

          // 创建一个GlobalKey
          GlobalKey globalKey = GlobalKey();

          // 创建一个Widget，用于生成图片
          Widget imageWidget = RepaintBoundary(
            key: globalKey,
            child: await log.step(
                '构建Best50导出画布',
                () => _buildExportImageWidget(
                    context, b50Data, sdSongs, dxSongs, maimaiMusicData,
                    isTheoreticalMode: isTheoreticalMode,
                    title: title,
                    selectedPlateId: selectedPlateId,
                    thunderMode: thunderMode,
                    thunderVertical: thunderVertical,
                    background: background,
                    theme: theme)),
          );
          final int totalExportSlots = thunderMode
              ? (sdSongs.length < 35 ? 35 : sdSongs.length) +
                  (dxSongs.length < 15 ? 15 : dxSongs.length)
              : 0;
          final exportWidth = thunderMode
              ? ThunderBest50Export.widthFor(
                  totalExportSlots, thunderVertical)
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
          await log.step(
              '预加载导出图片',
              () => Future.wait([
                    background.precache(context),
                    ExportUserInfoWidget.precacheFrame(context),
                  ]));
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
          await log.step('等待Best50画布布局绘制', ImageEncodeUtil.waitForRender);
          debugPrint('Render wait completed');

          // 创建一个RenderRepaintBoundary
          final RenderRepaintBoundary? boundary = globalKey.currentContext
              ?.findRenderObject() as RenderRepaintBoundary?;
          if (boundary == null) {
            debugPrint('Error: RenderRepaintBoundary not found');
            throw AppError(
              code: 'EXP-BOUNDARY-MISSING',
              stage: '查找Best50画布',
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
          Uint8List finalBytes = encoded.bytes;
          final String extension = encoded.extension;

          // 释放图片资源

          // 立即移除Overlay，避免占用资源
          log.note('开始移除Best50图片画布');
          overlayEntry.remove();
          overlayInserted = false;
          log.note('Best50图片画布已移除，编码结果=${finalBytes.lengthInBytes}B');

          if (extension == 'png' && !isTheoreticalMode) {
            try {
              final payload = Best50PngMetadata.buildCompactPayload(
                rating: (b50Data?['rating'] as num?)?.toInt() ?? 0,
                sdSongs: sdSongs,
                dxSongs: dxSongs,
              );
              finalBytes = Best50PngMetadata.embed(finalBytes, payload);
              if (identical(finalBytes, encoded.bytes)) {
                log.note('未嵌入Best50快照，继续保存原图');
              }
            } catch (_) {
              log.note('Best50快照嵌入失败，继续保存原图');
            }
          }
          final file = await PosterExportUtil.saveImageToGallery(
            finalBytes,
            hasPermission,
            filePrefix: 'b50_export',
            extension: extension,
            logTag: 'Best50Export',
            log: log,
          );
          log.note('Best50图片保存完成，返回文件');
          return file;
        } catch (e, stack) {
          log.note('Best50导出失败：$e\n$stack');
          if (overlayInserted) overlayEntry?.remove();
          if (e is AppError) rethrow;
          throw AppErrorMapper.from(
            e,
            stack: stack,
            stage: log.currentStage,
            fallbackCode: 'EXP-IMAGE-FAILED',
          );
        }
      });

  /// 构建与实际导出相同的预览 Widget。
  static Future<Widget> buildPreviewWidget(
    BuildContext context,
    Map<String, dynamic>? b50Data,
    List<Map<String, dynamic>> sdSongs,
    List<Map<String, dynamic>> dxSongs,
    List<dynamic>? maimaiMusicData, {
    bool isTheoreticalMode = false,
    String? title,
    int? selectedPlateId,
    bool thunderMode = false,
    bool thunderVertical = true,
    Best50ExportBackground background = Best50ExportBackground.none,
    ExportImageTheme theme = ExportImageTheme.light,
  }) =>
      _buildExportImageWidget(
        context,
        b50Data,
        sdSongs,
        dxSongs,
        maimaiMusicData,
        isTheoreticalMode: isTheoreticalMode,
        title: title,
        selectedPlateId: selectedPlateId,
        thunderMode: thunderMode,
        thunderVertical: thunderVertical,
        background: background,
        theme: theme,
      );

  // 构建用于导出的Widget
  static Future<Widget> _buildExportImageWidget(
      BuildContext context,
      Map<String, dynamic>? b50Data,
      List<Map<String, dynamic>> sdSongs,
      List<Map<String, dynamic>> dxSongs,
      List<dynamic>? maimaiMusicData,
      {bool isTheoreticalMode = false,
      String? title,
      int? selectedPlateId,
      bool thunderMode = false,
      bool thunderVertical = true,
      Best50ExportBackground background = Best50ExportBackground.none,
      ExportImageTheme theme = ExportImageTheme.light}) async {
    // 计算各项指标
    // 计算Best35相关指标
    int best35Sum =
        sdSongs.fold(0, (sum, song) => sum + ((song['ra'] ?? 0) as int));
    double best35Average =
        sdSongs.isNotEmpty ? best35Sum / sdSongs.length : 0.0;

    // 计算Best15相关指标
    int best15Sum =
        dxSongs.fold(0, (sum, song) => sum + ((song['ra'] ?? 0) as int));
    double best15Average =
        dxSongs.isNotEmpty ? best15Sum / dxSongs.length : 0.0;

    // 计算rating（理论模式下使用计算值）
    int rating =
        isTheoreticalMode ? best35Sum + best15Sum : (b50Data?['rating'] ?? 0);

    // 计算rating平均值
    double ratingAverage = (best35Sum + best15Sum) / 50;

    // 计算平均达成率（理论模式下固定为101.0）
    double best50AchievementAverage;
    double best35AchievementAverage;
    double best15AchievementAverage;

    if (isTheoreticalMode) {
      best50AchievementAverage = 101.0;
      best35AchievementAverage = 101.0;
      best15AchievementAverage = 101.0;
    } else {
      double sdAchievementsSum = sdSongs.fold(
          0.0,
          (sum, song) =>
              sum + (double.tryParse(song['achievements'].toString()) ?? 0.0));
      double dxAchievementsSum = dxSongs.fold(
          0.0,
          (sum, song) =>
              sum + (double.tryParse(song['achievements'].toString()) ?? 0.0));

      best50AchievementAverage = (sdAchievementsSum + dxAchievementsSum) / 50;
      best35AchievementAverage =
          sdSongs.isNotEmpty ? sdAchievementsSum / sdSongs.length : 0.0;
      best15AchievementAverage =
          dxSongs.isNotEmpty ? dxAchievementsSum / dxSongs.length : 0.0;
    }

    // 计算DX分数达成率
    double sdScoreRateSum = sdSongs.fold(0.0, (sum, song) {
      int songId = song['song_id'] ?? 0;
      int levelIndex = song['level_index'] ?? 0;
      int score = song['dxScore'] ?? 0;
      return sum +
          _calculateScoreRate(songId, levelIndex, score, maimaiMusicData);
    });

    double dxScoreRateSum = dxSongs.fold(0.0, (sum, song) {
      int songId = song['song_id'] ?? 0;
      int levelIndex = song['level_index'] ?? 0;
      int score = song['dxScore'] ?? 0;
      return sum +
          _calculateScoreRate(songId, levelIndex, score, maimaiMusicData);
    });

    double best50ScoreRateAverage = (sdSongs.length + dxSongs.length) > 0
        ? (sdScoreRateSum + dxScoreRateSum) / (sdSongs.length + dxSongs.length)
        : 0.0;

    double best35ScoreRateAverage =
        sdSongs.isNotEmpty ? sdScoreRateSum / sdSongs.length : 0.0;
    double best15ScoreRateAverage =
        dxSongs.isNotEmpty ? dxScoreRateSum / dxSongs.length : 0.0;

    // 创建一个容器，设置固定宽度以确保布局一致
    double containerWidth = thunderMode && !thunderVertical ? 17000 : 1700;

    // 计算谱面 ID 对齐宽度：若 50 首中存在 6 位 ID 则按 6 位对齐，否则按 5 位
    int maxIdLength = 5;
    for (final song in [...sdSongs, ...dxSongs]) {
      final id = (song['song_id'] ?? 0).toString();
      if (id.length == 6) {
        maxIdLength = 6;
        break;
      }
    }

    final posterTitle = title ??
        (isTheoreticalMode ? context.l10n.flowTheoreticalBest50 : 'Best50');
    if (thunderMode) {
      final sdSlots = sdSongs.length < 35 ? 35 : sdSongs.length;
      final dxSlots = dxSongs.length < 15 ? 15 : dxSongs.length;
      final totalSlots = sdSlots + dxSlots;
      return ThunderBest50Export.build(
        background: background,
        theme: theme,
        title: posterTitle,
        vertical: thunderVertical,
        count: totalSlots,
        showUserInfo: !isTheoreticalMode,
        statistics: context.l10n.flowRatingP0Best35P1Best15P2Average(
            (rating).toString(),
            (best35Sum).toString(),
            (best15Sum).toString(),
            (best50AchievementAverage.toStringAsFixed(4)).toString(),
            ((best50ScoreRateAverage * 100).toStringAsFixed(2)).toString()),
        cardBuilder: (index) {
          if (index < sdSlots) {
            if (index < sdSongs.length) {
              return _buildDataGameCard(context, sdSongs[index], b50Data,
                  maimaiMusicData, maxIdLength);
            }
            return B50ExportPlaceholderCard(slotLabel: 'B35 · #${index + 1}');
          }
          final dxIndex = index - sdSlots;
          if (dxIndex < dxSongs.length) {
            return _buildDataGameCard(context, dxSongs[dxIndex], b50Data,
                maimaiMusicData, maxIdLength);
          }
          return B50ExportPlaceholderCard(slotLabel: 'B15 · #${dxIndex + 1}');
        },
      );
    }

    return ExportPage(
      background: background,
      theme: theme,
      width: containerWidth,
      // 用 Stack 让元信息（数据源 / 导出时间 / Generated by / 交流群）作为悬浮卡片
      // 固定在图片右上角，不再挤占统计区空间
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ExportPosterHeader(
                  title: posterTitle,
                  showUser: !isTheoreticalMode,
                  selectedPlateId: selectedPlateId,
                ),
                const SizedBox(height: 16.0),

                // 评分区域
                _buildRatingSection(
                    context,
                    rating,
                    ratingAverage,
                    best35Sum,
                    best35Average,
                    best15Sum,
                    best15Average,
                    best50AchievementAverage,
                    best35AchievementAverage,
                    best15AchievementAverage,
                    best50ScoreRateAverage,
                    best35ScoreRateAverage,
                    best15ScoreRateAverage,
                    sdSongs,
                    dxSongs),
                SizedBox(height: 20.0),

                // Best35 标题区域
                _buildSectionTitle(
                    context,
                    isTheoreticalMode
                        ? context.l10n
                            .flowTheoreticalBest35HighestConstantsFromOlderVersions
                        : context.l10n.flowBest35BestScoresFromOlderVersions),
                SizedBox(height: 16.0),

                // Best35 卡片网格 (5列)
                _buildDataCardGrid(
                  context,
                  sdSongs,
                  thunderMode ? 1.25 : 1.9,
                  thunderMode ? (thunderVertical ? 1 : 50) : 5,
                  b50Data,
                  maimaiMusicData,
                  maxIdLength,
                  minSlots: 35,
                  slotPrefix: 'B35',
                ),
                SizedBox(height: 24.0),

                // Best15 标题区域
                _buildSectionTitle(
                    context,
                    isTheoreticalMode
                        ? context.l10n
                            .flowTheoreticalBest15HighestConstantsFromThisVersion
                        : context.l10n.flowBest15BestScoresFromThisVersion),
                SizedBox(height: 16.0),

                // Best15 卡片网格 (5列)
                _buildDataCardGrid(
                  context,
                  dxSongs,
                  thunderMode ? 1.25 : 1.9,
                  thunderMode ? (thunderVertical ? 1 : 50) : 5,
                  b50Data,
                  maimaiMusicData,
                  maxIdLength,
                  minSlots: 15,
                  slotPrefix: 'B15',
                ),
                SizedBox(height: 20.0),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 计算给定歌曲集合的定数区间，格式为 "max ~ min"（保留 1 位小数）。
  // 空集合或无有效 ds 字段时返回 "-"。
  static String _computeDsRange(List<Map<String, dynamic>> songs) {
    if (songs.isEmpty) return '-';
    double? minDs;
    double? maxDs;
    for (final song in songs) {
      final raw = song['ds'];
      double? ds;
      if (raw is num) {
        ds = raw.toDouble();
      } else if (raw is String) {
        ds = double.tryParse(raw);
      }
      if (ds == null) continue;
      if (minDs == null || ds < minDs) minDs = ds;
      if (maxDs == null || ds > maxDs) maxDs = ds;
    }
    if (minDs == null || maxDs == null) return '-';
    return '${maxDs.toStringAsFixed(1)} ~ ${minDs.toStringAsFixed(1)}';
  }

  // 统计给定歌曲集合中指定 rating 的数量（如 'sssp'、'sss'）。
  static int _countRate(List<Map<String, dynamic>> songs, String rate) {
    int count = 0;
    for (final song in songs) {
      if ((song['rate'] as String?) == rate) count++;
    }
    return count;
  }

  // 构建评分区域
  // 块1（Rating 总和）和块2（达成率）文本水平+垂直居中；
  // 块1 底部合并入 Best15 定数区间 + Best35 定数区间（间距小，Best15 在前）；
  // 块2 底部合并入 50首 SSS+ 数量 + 50首 SSS 数量（间距小，SSS+ 在前）；
  // 块2 平均达成率/DX分数达成率 行间 20，比块1 12 更舒展；
  // 元信息（数据源/导出时间/Generated by/交流群）已由调用方叠加在右上角，此处不再渲染。
  static Widget _buildRatingSection(
      BuildContext context,
      int rating,
      double ratingAverage,
      int best35Sum,
      double best35Average,
      int best15Sum,
      double best15Average,
      double best50AchievementAverage,
      double best35AchievementAverage,
      double best15AchievementAverage,
      double best50ScoreRateAverage,
      double best35ScoreRateAverage,
      double best15ScoreRateAverage,
      List<Map<String, dynamic>> sdSongs,
      List<Map<String, dynamic>> dxSongs) {
    // 两个小块并排，按较高的那个撑开。
    Widget pair(Widget left, Widget right) => IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: left),
              const SizedBox(width: 10),
              Expanded(child: right),
            ],
          ),
        );

    return ExportStatsPanel(
      // 用 IntrinsicHeight 让三栏按最高的一栏对齐，且不依赖外部的有限高度
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 第一栏：Rating、B35 / B15 总和与定数区间
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ExportHeroBlock(
                      centered: true,
                      label: 'Rating',
                      value: '$rating',
                      caption: context.l10n.flowAverageP02(
                          (ratingAverage.toStringAsFixed(1)).toString()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  pair(
                    ExportStatBlock(
                      label: 'Best 35',
                      value: '$best35Sum',
                      caption: context.l10n.flowAverageP02(
                          (best35Average.toStringAsFixed(1)).toString()),
                    ),
                    ExportStatBlock(
                      label: 'Best 15',
                      value: '$best15Sum',
                      caption: context.l10n.flowAverageP02(
                          (best15Average.toStringAsFixed(1)).toString()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  pair(
                    ExportStatBlock(
                      label: context.l10n.flowBest35ConstantRange,
                      value: _computeDsRange(sdSongs),
                    ),
                    ExportStatBlock(
                      label: context.l10n.flowBest15ConstantRange,
                      value: _computeDsRange(dxSongs),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // 第二栏：平均达成率 / DX 分数达成率 / 星级，50 首的评级数量
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: ExportAchievementBlock(
                      label: context.l10n.flowBest50Average,
                      achievement: best50AchievementAverage,
                      scoreRate: best50ScoreRateAverage,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ExportAchievementBlock(
                      label: context.l10n.flowBest35Average,
                      achievement: best35AchievementAverage,
                      scoreRate: best35ScoreRateAverage,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ExportAchievementBlock(
                      label: context.l10n.flowBest15Average,
                      achievement: best15AchievementAverage,
                      scoreRate: best15ScoreRateAverage,
                    ),
                  ),
                  const SizedBox(height: 10),
                  pair(
                    ExportStatBlock(
                      label: context.l10n.flowSSSCountIn50Charts,
                      value:
                          '${_countRate(sdSongs, 'sssp') + _countRate(dxSongs, 'sssp')}',
                    ),
                    ExportStatBlock(
                      label: context.l10n.flowSSSCountIn50Charts2,
                      value:
                          '${_countRate(sdSongs, 'sss') + _countRate(dxSongs, 'sss')}',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // 第三栏：可提升定数 RA 对照表
            Expanded(
              flex: 5,
              child: Builder(
                builder: (context) =>
                    _buildImprovableRatingTable(context, sdSongs, dxSongs),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // 构建可提升定数 RA 对照表（Best35 + Best15 两个子表）
  static Widget _buildImprovableRatingTable(BuildContext context,
      List<Map<String, dynamic>> sdSongs, List<Map<String, dynamic>> dxSongs) {
    const double containerWidth = 1200.0;
    final double titleFontSize = containerWidth * 0.024; // ~28.8
    final double subTitleFontSize = containerWidth * 0.020; // ~24
    final double cellFontSize = containerWidth * 0.020; // ~24
    final double headerIconSize = containerWidth * 0.030; // ~36

    const tiers = ['sssp', 'sss', 'ssp', 'ss', 'sp'];
    const completions = [100.5, 100.0, 99.5, 99.0, 97.0];

    final best35MinRa = _computeMinRa(sdSongs);
    final best15MinRa = _computeMinRa(dxSongs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          context.l10n.flowPotentialConstantRATable,
          style: TextStyle(
            fontSize: titleFontSize,
            fontWeight: FontWeight.bold,
            color: ExportPalette.of(context).ink,
          ),
        ),
        const SizedBox(height: 6),
        // Best35 子表：1 表头 + 5 数据 = 6 行
        Expanded(
          flex: 6,
          child: _buildRatingSubTable(
            context: context,
            label: 'Best35',
            diffList: _computeTargetDiffList(sdSongs, 5),
            tiers: tiers,
            completions: completions,
            subTitleFontSize: subTitleFontSize,
            cellFontSize: cellFontSize,
            headerIconSize: headerIconSize,
            minRa: best35MinRa,
          ),
        ),
        const SizedBox(height: 8),
        // Best15 子表：1 表头 + 2 数据 = 3 行
        Expanded(
          flex: 3,
          child: _buildRatingSubTable(
            context: context,
            label: 'Best15',
            diffList: _computeTargetDiffList(dxSongs, 2),
            tiers: tiers,
            completions: completions,
            subTitleFontSize: subTitleFontSize,
            cellFontSize: cellFontSize,
            headerIconSize: headerIconSize,
            minRa: best15MinRa,
          ),
        ),
      ],
    );
  }

  // 构建单个定数 RA 对照子表
  static Widget _buildRatingSubTable({
    required BuildContext context,
    required String label,
    required List<double> diffList,
    required List<String> tiers,
    required List<double> completions,
    required double subTitleFontSize,
    required double cellFontSize,
    required double headerIconSize,
    int? minRa,
  }) {
    final showAp = RatingFormula.apBonusEnabled;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: subTitleFontSize,
            fontWeight: FontWeight.bold,
            color: ExportPalette.of(context).ink,
          ),
        ),
        const SizedBox(height: 4),
        Expanded(
          child: Table(
            border: TableBorder(
              horizontalInside:
                  BorderSide(color: ExportPalette.of(context).track, width: 1),
            ),
            defaultColumnWidth: const FlexColumnWidth(1.6),
            columnWidths: const {0: FlexColumnWidth(2)},
            children: [
              // AP 与 AP+ 加成相同，共用末列。
              TableRow(
                decoration:
                    BoxDecoration(color: ExportPalette.of(context).inset),
                children: [
                  _buildHeaderCell(
                      context, context.l10n.flowConstant, cellFontSize,
                      bold: true),
                  for (final t in tiers) _buildTierIconCell(t, headerIconSize),
                  if (showAp) _buildHeaderCell(context, 'AP', cellFontSize),
                ],
              ),
              // 数据行
              for (int i = 0; i < diffList.length; i++)
                TableRow(
                  decoration: BoxDecoration(
                    color: ExportPalette.of(context).panel,
                  ),
                  children: [
                    _buildHeaderCell(
                        context, diffList[i].toStringAsFixed(1), cellFontSize,
                        bold: true),
                    for (int t = 0; t < tiers.length; t++)
                      () {
                        // 计算本格 RA：>_computeMinRa 才显示数字+提升值
                        final ra = _raAt(diffList[i], completions[t]);
                        final showRa = minRa == null || ra > minRa;
                        return _buildDataCell(
                          context,
                          showRa ? ra.toString() : '',
                          cellFontSize,
                          // 提升值 = RA - 池子最低 RA（仅在有数据时显示）
                          improvement:
                              showRa && minRa != null ? ra - minRa : null,
                        );
                      }(),
                    if (showAp)
                      () {
                        final ra = RatingFormula.theoreticalChartRa(diffList[i]);
                        final showRa = minRa == null || ra > minRa;
                        return _buildDataCell(
                          context,
                          showRa ? ra.toString() : '',
                          cellFontSize,
                          improvement: showRa && minRa != null ? ra - minRa : null,
                        );
                      }(),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  // 计算池子中最低的单曲 ra
  static int? _computeMinRa(List<Map<String, dynamic>> songs) {
    int? minRa;
    for (final song in songs) {
      final ra = (song['ra'] as num?)?.toInt() ?? 0;
      if (ra <= 0) continue;
      if (minRa == null || ra < minRa) {
        minRa = ra;
      }
    }
    return minRa;
  }

  // 表头文字 cell
  static Widget _buildHeaderCell(
      BuildContext context, String text, double fontSize,
      {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.bold : FontWeight.w600,
          color: ExportPalette.of(context).ink,
        ),
      ),
    );
  }

  // 评级图标 cell（表头）
  static Widget _buildTierIconCell(String tier, double size) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Image.asset(
        'assets/gamrank/$tier.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, __, ___) => Text(
          tier.toUpperCase(),
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: size * 0.35,
            fontWeight: FontWeight.bold,
            color: ExportPalette.of(context).ink,
          ),
        ),
      ),
    );
  }

  // 数据 cell（RA 数字 + 可选提升值）
  // [improvement] 若非空，在 RA 数字右侧追加绿色小字「▲xx」表示该 RA 相对池子最低 RA 的提升量。
  // 用 Row + baseline 对齐：RA 主字号，提升值小一号、绿色（▲ 实心三角），整行不换行。
  static Widget _buildDataCell(
      BuildContext context, String text, double fontSize,
      {int? improvement}) {
    final mainStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.bold,
      color: ExportPalette.of(context).ink,
    );
    final gainStyle = TextStyle(
      fontSize: fontSize * 0.7,
      color: const Color(0xFF00A800), // 绿色
      fontWeight: FontWeight.bold,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: mainStyle,
            ),
            if (improvement != null && improvement > 0) ...[
              const SizedBox(width: 3),
              Text(
                '▲$improvement',
                textAlign: TextAlign.center,
                style: gainStyle,
              ),
            ],
          ],
        ),
      ),
    );
  }

  // 计算 RA 在指定定数与达成率下（统一复用 RatingFormula；推分参考按基础达成率计算）
  static int _raAt(double ds, double completion) =>
      RatingFormula.singleChartRa(ds, completion, apBonusEnabled: false);

  // 计算指定数量的定数列表（步长按 minDs 分段：<10 用 0.5、≤14 用 0.2、>14 用 0.1，上限 15.0）
  // 算法：先找池子中最低单曲 ra，再找最小 ds 使非 AP 满达成率 RA > minRa
  static List<double> _computeTargetDiffList(
      List<Map<String, dynamic>> songs, int count) {
    // 找池子中最低的单曲 ra
    int? minRa;
    for (final song in songs) {
      final ra = (song['ra'] as num?)?.toInt() ?? 0;
      if (ra <= 0) continue;
      if (minRa == null || ra < minRa) {
        minRa = ra;
      }
    }

    // 找最小 ds（0.1 粒度）使基础满达成率 RA > minRa
    double? minDsAt01;
    if (minRa != null) {
      for (int i = 10; i <= 150; i++) {
        // i/10 表示 ds，从 1.0 到 15.0
        final ds = i / 10.0;
        if (RatingFormula.theoreticalChartRa(ds) > minRa) {
          minDsAt01 = ds;
          break;
        }
      }
    }

    // minDs 保持 0.1 粒度的精确最小值
    double? minDs = minDsAt01;

    // 兜底：找不到或超过 15.0 上限则用 13.0
    minDs ??= 13.0;
    if (minDs > 15.0) minDs = 13.0;

    // 步长规则：
    //   - minDs <  10.0 → 0.5（高定数区间密集显示）
    //   - minDs <= 14.0 → 0.2
    //   - minDs >  14.0 → 0.1（超过 14 的高定数更细分）
    final double step;
    if (minDs < 10.0) {
      step = 0.5;
    } else if (minDs <= 14.0) {
      step = 0.2;
    } else {
      step = 0.1;
    }
    final List<double> result = [];
    for (int i = 0; i < count; i++) {
      final v = minDs + step * i;
      if (v > 15.0 + 1e-9) break;
      result.add(double.parse(v.toStringAsFixed(1)));
    }
    return result;
  }

  // 构建区域标题
  static Widget _buildSectionTitle(BuildContext context, String title) =>
      ExportSectionTitle(title);

  // 构建游戏卡片（导出版）：scale=1.0，与导出图片同源。
  // 实际渲染委托给通用 B50GameCardWidget。
  static Widget _buildGameCard({
    required BuildContext context,
    required Color cardColor,
    String? songName,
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
      songName: songName ?? appL10n.flowUnknownSong,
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
      songId: songId ?? 0,
      starsColor: starsColor,
      maxIdLength: maxIdLength,
      scale: 1.0,
      forExport: true,
    );
  }

  // 构建数据驱动的卡片网格
  static Widget _buildDataCardGrid(
      BuildContext context,
      List<Map<String, dynamic>> songs,
      double childAspectRatio,
      int crossAxisCount,
      Map<String, dynamic>? b50Data,
      List<dynamic>? maimaiMusicData,
      int maxIdLength,
      {int minSlots = 0,
      String slotPrefix = ''}) {
    final itemCount = songs.length < minSlots ? minSlots : songs.length;
    final prefix = slotPrefix.isEmpty ? '#' : '$slotPrefix · #';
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
                context, songs[index], b50Data, maimaiMusicData, maxIdLength);
          }
          return B50ExportPlaceholderCard(slotLabel: '$prefix${index + 1}');
        },
      ),
    );
  }

  // 根据数据构建游戏卡片
  static Widget _buildDataGameCard(
      BuildContext context,
      Map<String, dynamic> songData,
      Map<String, dynamic>? b50Data,
      List<dynamic>? maimaiMusicData,
      int maxIdLength) {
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

    // 计算星星等级（使用与App相同的StringUtil）
    double scoreRate =
        _calculateScoreRate(songId, levelIndex, score, maimaiMusicData);
    String stars = StringUtil.formatStars(scoreRate);
    Color starsColor = ColorUtil.getStarsColor(stars);

    // 计算maxScore
    int maxScore = _calculateMaxScore(songId, levelIndex, maimaiMusicData);

    // 映射FC属性（使用与App相同的StringUtil）
    // String fcText = fc.isNotEmpty ? StringUtil.formatFC(fc) : '-';

    // 映射FS属性（使用与App相同的StringUtil）
    // String fsText = fs.isNotEmpty ? StringUtil.formatFS(fs) : '-';

    // 映射Rate属性（使用与App相同的StringUtil）
    // String rateText = StringUtil.formatRate(rate);

    // 构建完整grade（暂时注释，用 assets/grade/ 下的图片代替）
    // String grade = '评级:$rateText | 连击:$fcText | 同步:$fsText';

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
