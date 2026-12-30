import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../utils/AppError.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/ColorUtil.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import 'package:my_first_flutter_app/utils/PosterExportUtil.dart';
import '../../utils/ExportUserInfoWidget.dart';
import '../../widgets/ExportStatsUi.dart';

class PersonalizedScoreConvertToImg {

  static Future<File?> convertToImage(
    BuildContext context, {
    required String? selectedLevel,
    required String? selectedCharter,
    required String? selectedVersion,
    required String? selectedArtist,
    required String? selectedGenre,
    String? selectedTagName,
    required String mode,
    required String? selectedTitleType,
    required int? selectedDifficulty,
    required List<Map<String, dynamic>>? cachedSongsWithStatus,
    required String filterMode,
    required String Function(int) getDifficultyName,
    required String Function(double) getLevelDisplay,
    required double? Function(int, int) getSongAchievement,
    bool showRates = false,
    required bool useLevelDisplay,
    void Function(String message, double progress)? onProgress,
    int? jpegQuality,
    ExportImageTheme theme = ExportImageTheme.light,
  }) async {
    OverlayEntry? overlayEntry;
    var overlayInserted = false;
    try {
      debugPrint('=== STARTING PERSONALIZED SCORE IMAGE CONVERSION ===');
      debugPrint(
          'Current platform: ${Platform.operatingSystem} ${Platform.version}');

      final l10n = context.l10n;
      onProgress?.call(l10n.flowRequestingStoragePermission, 0.0);
      debugPrint('Step 1: Requesting storage permission...');
      final hasPermission =
          await PosterExportUtil.requestStoragePermission(includeVideos: true);
      debugPrint(
          'Step 1 completed: Storage permission granted: $hasPermission');

      if (!context.mounted) {
        throw AppError(
          code: 'EXP-CONTEXT-LOST',
          stage: '准备导出成绩图片',
          userMessage: l10n.errExportContextLost,
          suggestion: l10n.errSuggestionRetryLater,
        );
      }
      final globalKey = GlobalKey();
      final mountedAll = Completer<void>();

      onProgress?.call(l10n.flowBuildingExportContent, 0.1);

      Widget imageWidget = RepaintBoundary(
        key: globalKey,
        child: _buildExportImageWidget(
          context,
          onMounted: () {
            if (!mountedAll.isCompleted) mountedAll.complete();
          },
          selectedLevel: selectedLevel,
          selectedCharter: selectedCharter,
          selectedVersion: selectedVersion,
          selectedArtist: selectedArtist,
          selectedGenre: selectedGenre,
          selectedTagName: selectedTagName,
          mode: mode,
          selectedTitleType: selectedTitleType,
          selectedDifficulty: selectedDifficulty,
          cachedSongsWithStatus: cachedSongsWithStatus,
          filterMode: filterMode,
          getDifficultyName: getDifficultyName,
          getLevelDisplay: getLevelDisplay,
          getSongAchievement: getSongAchievement,
          showRates: showRates,
          useLevelDisplay: useLevelDisplay,
          theme: theme,
        ),
      );

      overlayEntry = OverlayEntry(
        builder: (context) => Positioned(
          left: -9999,
          top: -9999,
          width: 1200,
          child: Material(
            type: MaterialType.transparency,
            child: imageWidget,
          ),
        ),
      );

      await Future.wait([
        _preloadImages(),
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

      onProgress?.call(l10n.flowPreloadingImages, 0.2);

      Overlay.of(context).insert(overlayEntry);

      overlayInserted = true;
      debugPrint('Overlay entry inserted');

      onProgress?.call(l10n.flowRenderingExportContent, 0.3);

      // 曲绘分批挂载，全部挂完才能截图。
      final canvasNotReady = l10n.svcTheExportCanvasIsNotReady;
      await mountedAll.future.timeout(
        const Duration(seconds: 45),
        onTimeout: () => throw AppError(
          code: 'EXP-CANVAS-NOT-READY',
          stage: '等待成绩进度画布挂载',
          userMessage: canvasNotReady,
          suggestion: appL10n.errSuggestionRetryLater,
        ),
      );
      await ImageEncodeUtil.waitForRender();
      debugPrint('Render wait completed');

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

      await Future.delayed(Duration(milliseconds: 100));

      onProgress?.call(l10n.flowGeneratingImage, 0.5);

      debugPrint('Starting image capture...');

      final encoded = await ImageEncodeUtil.encodeBoundary(boundary,
          jpegQuality: jpegQuality);
      final Uint8List finalBytes = encoded.bytes;
      final String extension = encoded.extension;

      overlayEntry.remove();
      overlayInserted = false;

      onProgress?.call(l10n.flowSavingImage, 0.8);

      final file = await PosterExportUtil.saveImageToGallery(
        finalBytes,
        hasPermission,
        filePrefix: 'personalized_score_export',
        extension: extension,
        logTag: 'PersonalizedScoreExport',
      );
      onProgress?.call(l10n.flowExportComplete, 1.0);
      return file;
    } catch (e, stack) {
      debugPrint('Error converting to image: $e');
      if (overlayInserted) overlayEntry?.remove();
      if (e is AppError) rethrow;
      throw AppErrorMapper.from(
        e,
        stack: stack,
        stage: '导出成绩进度图片',
        fallbackCode: 'EXP-IMAGE-FAILED',
      );
    }
  }

  /// 构建与实际导出相同的预览 Widget。
  static Widget buildPreviewWidget(
    BuildContext context, {
    required String? selectedLevel,
    required String? selectedCharter,
    required String? selectedVersion,
    required String? selectedArtist,
    required String? selectedGenre,
    String? selectedTagName,
    required String mode,
    required String? selectedTitleType,
    required int? selectedDifficulty,
    required List<Map<String, dynamic>>? cachedSongsWithStatus,
    required String filterMode,
    required String Function(int) getDifficultyName,
    required String Function(double) getLevelDisplay,
    required double? Function(int, int) getSongAchievement,
    bool showRates = false,
    required bool useLevelDisplay,
    ExportImageTheme theme = ExportImageTheme.light,
  }) =>
      _buildExportImageWidget(
        context,
        selectedLevel: selectedLevel,
        selectedCharter: selectedCharter,
        selectedVersion: selectedVersion,
        selectedArtist: selectedArtist,
        selectedGenre: selectedGenre,
        selectedTagName: selectedTagName,
        mode: mode,
        selectedTitleType: selectedTitleType,
        selectedDifficulty: selectedDifficulty,
        cachedSongsWithStatus: cachedSongsWithStatus,
        filterMode: filterMode,
        getDifficultyName: getDifficultyName,
        getLevelDisplay: getLevelDisplay,
        getSongAchievement: getSongAchievement,
        showRates: showRates,
        useLevelDisplay: useLevelDisplay,
        theme: theme,
      );

  static Widget _buildExportImageWidget(
    BuildContext context, {
    VoidCallback? onMounted,
    required String? selectedLevel,
    required String? selectedCharter,
    required String? selectedVersion,
    required String? selectedArtist,
    required String? selectedGenre,
    String? selectedTagName,
    required String mode,
    required String? selectedTitleType,
    required int? selectedDifficulty,
    required List<Map<String, dynamic>>? cachedSongsWithStatus,
    required String filterMode,
    required String Function(int) getDifficultyName,
    required String Function(double) getLevelDisplay,
    required double? Function(int, int) getSongAchievement,
    bool showRates = false,
    required bool useLevelDisplay,
    ExportImageTheme theme = ExportImageTheme.light,
  }) {
    const double containerWidth = 1200.0;
    final c = ExportPalette.forTheme(theme);

    if (cachedSongsWithStatus == null || cachedSongsWithStatus.isEmpty) {
      onMounted?.call();
      return ExportPage(
        theme: theme,
        width: containerWidth,
        height: 400,
        child: Center(
          child: Text(
            context.l10n.flowNoData,
            style: TextStyle(fontSize: 36, color: Colors.grey),
          ),
        ),
      );
    }

    List<Map<String, dynamic>> songsWithStatus = cachedSongsWithStatus;

    if (filterMode == 'completed') {
      songsWithStatus =
          songsWithStatus.where((item) => item['completed'] as bool).toList();
    } else if (filterMode == 'uncompleted') {
      songsWithStatus = songsWithStatus
          .where((item) => !(item['completed'] as bool))
          .toList();
    }

    final totalCount = songsWithStatus.length;
    final completedCount =
        songsWithStatus.where((item) => item['completed'] as bool).length;
    final completionRate =
        totalCount > 0 ? (completedCount / totalCount * 100) : 0;

    // 统计各难度完成情况
    final difficultyNames = ChartDifficulty.standardLabels;
    List<Map<String, dynamic>> difficultyStats = [];
    for (int d = 0; d < difficultyNames.length; d++) {
      final diffSongs = songsWithStatus
          .where((item) => (item['difficulty'] as int) == d)
          .toList();
      if (diffSongs.isNotEmpty) {
        final diffTotal = diffSongs.length;
        final diffCompleted =
            diffSongs.where((item) => item['completed'] as bool).length;
        difficultyStats.add({
          'name': difficultyNames[d],
          'total': diffTotal,
          'completed': diffCompleted,
          'rate': diffTotal > 0 ? diffCompleted / diffTotal : 0.0,
        });
      }
    }

    double totalAchievement = 0.0;
    for (final item in songsWithStatus) {
      final dynamic song = item['song'];
      final diff = item['difficulty'] as int;
      if (song is Song) {
        totalAchievement += getSongAchievement(int.parse(song.id), diff) ?? 0;
      }
    }
    final averageAchievement =
        totalCount > 0 ? totalAchievement / totalCount : 0.0;

    Map<String, List<Map<String, dynamic>>> groupedSongs = {};
    for (final item in songsWithStatus) {
      final dynamic song = item['song'];
      final diffIndex = item['difficulty'] as int;
      String levelKey = context.l10n.flowUnknown;
      if (song is Song) {
        if (diffIndex >= 0 && song.ds.length > diffIndex) {
          final ds = song.ds[diffIndex];
          levelKey =
              useLevelDisplay ? getLevelDisplay(ds) : ds.toStringAsFixed(1);
        }
      }
      if (!groupedSongs.containsKey(levelKey)) {
        groupedSongs[levelKey] = [];
      }
      groupedSongs[levelKey]!.add(item);
    }

    final sortedLevelKeys = groupedSongs.keys.toList()
      ..sort((a, b) {
        double parseDs(String ds) {
          if (useLevelDisplay) {
            if (ds == '15') return 15.0;
            if (ds.endsWith('+')) {
              return double.parse(ds.substring(0, ds.length - 1)) + 0.5;
            }
            return double.tryParse(ds) ?? 0.0;
          } else {
            return double.tryParse(ds) ?? 0.0;
          }
        }

        return parseDs(b).compareTo(parseDs(a));
      });

    double coverSize = containerWidth * 0.083;
    double sectionNameFontSize = containerWidth * 0.022;

    return ExportPage(
      theme: theme,
      width: containerWidth,
      child: Padding(
        padding: EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExportPosterHeader(
                title: context.l10n.featureScoreLookup, scale: 0.7),
            SizedBox(height: 16.0),

            // 统计区域
            ExportCompletionPanel(
              title: context.l10n.flowP0P1P2Statistics2(
                  (mode == 'level'
                          ? 'Lv.${selectedLevel ?? ''}'
                          : mode == 'charter'
                              ? context.l10n.flowChartDesignerP0(
                                  (selectedCharter ?? '').toString())
                              : mode == 'version'
                                  ? context.l10n.flowVersionP0(
                                      (StringUtil.formatVersion2(
                                              selectedVersion ?? ''))
                                          .toString())
                                  : mode == 'genre'
                                      ? context.l10n.flowGenreP0(
                                          (selectedGenre ?? '').toString())
                                      : mode == 'tag'
                                          ? context.l10n.flowTagP0(
                                              (selectedTagName ?? '')
                                                  .toString())
                                          : context.l10n.flowComposerP0(
                                              (selectedArtist ?? '')
                                                  .toString()))
                      .toString(),
                  (selectedTitleType ?? '').toString(),
                  (getDifficultyName(selectedDifficulty ?? -1)).toString()),
              total: totalCount,
              completed: completedCount,
              completionRate: completionRate.toDouble(),
              averageAchievement: averageAchievement,
              difficultyStats: [
                for (final stat in (difficultyStats))
                  ExportDifficultyStat(
                    name: stat['name'] as String,
                    color: ColorUtil.getCoverBorderColor(
                        difficultyNames.indexOf(stat['name'] as String)),
                    completed: stat['completed'] as int,
                    total: stat['total'] as int,
                    rate: stat['rate'] as double,
                  ),
              ],
            ),
            SizedBox(height: 16.0),

            // 歌曲列表
            ExportProgressiveColumn(
              onComplete: onMounted,
              children: [
                for (final levelKey in sortedLevelKeys) ...[
                  // 定数分隔线
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: c.panel,
                      borderRadius: BorderRadius.circular(16.0),
                    ),
                    padding:
                        EdgeInsets.symmetric(vertical: 8.0, horizontal: 14.0),
                    margin: EdgeInsets.only(bottom: 8.0),
                    child: Text(
                      context.l10n.flowP0P1P2SongsTotal(
                          (useLevelDisplay ? 'Lv.' : '').toString(),
                          (levelKey).toString(),
                          (groupedSongs[levelKey]!.length).toString()),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: sectionNameFontSize,
                        color: c.ink,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  ...exportCoverRows(groupedSongs[levelKey]!.length,
                      (context, index) {
                    final item = groupedSongs[levelKey]![index];
                    final dynamic song = item['song'];
                    final isCompleted = item['completed'] as bool;
                    final diffIndex = item['difficulty'] as int;

                    String songId = '';
                    if (song is Song) {
                      songId = song.id;
                    }

                    if (showRates) {
                      final rate =
                          getSongAchievement(int.parse(songId), diffIndex);
                      final border = ColorUtil.getCoverBorderColor(diffIndex);
                      return DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.panel,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: border, width: 3),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(3),
                          child: Column(children: [
                            AspectRatio(
                                aspectRatio: 1,
                                child: Stack(fit: StackFit.expand, children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(7),
                                    child:
                                        CoverUtil.buildCoverWidgetWithContext(
                                            context, songId, 103),
                                  ),
                                  if (isCompleted)
                                    Positioned(
                                        top: 4,
                                        right: 4,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              color: c.panel,
                                              shape: BoxShape.circle),
                                          child: Icon(Icons.check_circle,
                                              size: 26, color: c.positive),
                                        )),
                                ])),
                            Expanded(
                                child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 3),
                              child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text(
                                    rate == null
                                        ? '—'
                                        : '${rate.toStringAsFixed(4)}%',
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                        color: rate == null ? c.muted : c.ink,
                                        fontFamily: 'AppOutfit',
                                        fontSize: 19,
                                        height: 1.15,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures()
                                        ]),
                                  )),
                            )),
                          ]),
                        ),
                      );
                    }
                    return Center(
                      child: SizedBox(
                        width: coverSize,
                        height: coverSize,
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8.0),
                              child: CoverUtil.buildCoverWidgetWithContext(
                                context,
                                songId,
                                coverSize,
                              ),
                            ),
                            if (isCompleted)
                              Container(
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.4),
                                  borderRadius: BorderRadius.circular(8.0),
                                ),
                                child: Center(
                                  child: Icon(
                                    Icons.check_circle,
                                    color: Colors.green,
                                    size: coverSize * 0.4,
                                  ),
                                ),
                              ),
                            Container(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color:
                                      ColorUtil.getCoverBorderColor(diffIndex),
                                  width: 2.0,
                                ),
                                borderRadius: BorderRadius.circular(8.0),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                      columns: showRates ? 10 : 12,
                      aspectRatio: showRates ? 0.79 : 1),
                  SizedBox(height: 16.0),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  static Future<void> _preloadImages() async {
    try {
      debugPrint('Personalized score: preloading images...');
    } catch (e) {
      debugPrint('Error preloading images: $e');
    }
  }
}
