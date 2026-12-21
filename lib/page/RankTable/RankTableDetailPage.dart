import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/service/RankTable/RankTableService.dart';
import 'package:my_first_flutter_app/constant/AppLinks.dart';
import 'package:my_first_flutter_app/entity/LuoXue/LuoXueSongEntity.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/page/Recommend/RandomChartPage.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UserPlayDataManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/widgets/BackgroundPageScaffold.dart';
import '../../service/RankTable/RankCompletionStore.dart';
import '../../service/RankTable/RankTableExportService.dart';
import '../../service/System/BackgroundExportService.dart';
import '../../utils/ExportQualitySelector.dart';
import '../../utils/ImageEncodeUtil.dart';
import '../../widgets/DifficultyConstantLabel.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/GuideLinkText.dart';
import '../../widgets/RankCompletionButton.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class RankDetailPage extends StatefulWidget {
  final String rankName;

  const RankDetailPage({super.key, required this.rankName});

  @override
  State<RankDetailPage> createState() => _RankDetailPageState();
}

class _RankDetailPageState extends State<RankDetailPage> {
  final UserPlayDataManager _userPlayDataManager = UserPlayDataManager();
  final MaimaiMusicDataManager _musicDataManager = MaimaiMusicDataManager();

  Map<String, dynamic>? _userPlayData;
  List<Song>? _songs;
  bool _isLoading = true;
  LuoXueSongEntity? _luoXueSongs;
  bool _loadingRandomPool = false;

  @override
  void initState() {
    super.initState();
    RankCompletionStore.instance.load();
    if (RankListService().getRandomCourse(widget.rankName) != null) {
      _isLoading = false;
      _loadRandomPool();
    } else {
      _loadData();
    }
  }

  Future<void> _loadRandomPool() async {
    if (!mounted) return;
    setState(() => _loadingRandomPool = true);
    try {
      final entity =
          await LuoXueSongsManager().getLuoXueSongsEnsuringLockType();
      if (!mounted) return;
      setState(() => _luoXueSongs = entity);
    } catch (e) {
      debugPrint('加载随机段位曲池失败: $e');
    } finally {
      if (mounted) {
        setState(() => _loadingRandomPool = false);
      }
    }
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final playData = await _userPlayDataManager.getCachedUserPlayData();
      final songs = await _musicDataManager.getCachedSongs();
      if (!mounted) return;

      setState(() {
        _userPlayData = playData;
        _songs = songs;
      });
    } catch (e) {
      debugPrint('加载数据时出错: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String _getAchievement(String songId, int difficulty) {
    if (_userPlayData == null) return '';

    final records = _userPlayData!['records'] as List?;
    if (records == null) return '';

    for (final record in records) {
      if (record is Map<String, dynamic>) {
        final recordSongId = record['song_id']?.toString();
        final recordDifficulty = record['level_index'] as int?;

        if (recordSongId == songId && recordDifficulty == difficulty) {
          return record['achievements']?.toString() ?? '';
        }
      }
    }

    return '';
  }

  int _parseAchievementToInt(String achievement) {
    if (achievement.isEmpty) return 0;
    String cleaned = achievement.replaceAll('%', '');
    double value = double.tryParse(cleaned) ?? 0.0;
    return (value * 10000).round();
  }

  int _calcMinDamage(
      Song song, int levelIndex, String achievement, RankData rankData) {
    if (achievement.isEmpty) return 0;
    if (levelIndex < 0 || levelIndex >= song.charts.length) return 0;

    final chart = song.charts[levelIndex];
    final notes = chart.notes;
    if (notes.isEmpty) return 0;

    // notes数组: DX=[tap, hold, slide, touch, break], SD=[tap, hold, slide, break]
    final tap = notes[0];
    final hold = notes.length >= 2 ? notes[1] : 0;
    final slide = notes.length >= 3 ? notes[2] : 0;
    final touch = notes.length >= 5 ? notes[3] : 0;
    final breakNote =
        notes.length >= 5 ? notes[4] : (notes.length >= 4 ? notes[3] : 0);

    final totalBase = tap + touch + 2 * hold + 3 * slide + 5 * breakNote;
    if (totalBase == 0) return 0;

    final base = 100000.0 / totalBase;
    final achievementInt = _parseAchievementToInt(achievement);
    if (achievementInt <= 0) return 0;

    final minus = 1010000 - achievementInt;
    final amount = minus / base;

    final greats = (amount / 2).floor();
    final goods = (amount / 5).floor();
    final misses = (amount / 10).floor();

    final damages = <int>[];
    if (rankData.greatDamage != 0) {
      damages.add(rankData.greatDamage * greats);
    }
    if (rankData.goodDamage != 0) {
      damages.add(rankData.goodDamage * goods);
    }
    if (rankData.missDamage != 0) {
      damages.add(rankData.missDamage * misses);
    }

    if (damages.isEmpty) return 0;
    damages.sort();
    return damages.first;
  }

  // 计算剩余血量和总达成率
  Map<String, dynamic> _calcResult(RankData rankData) {
    double totalAchievement = 0;
    int remainingHp = rankData.initialHp;
    bool isDead = false;

    for (int i = 0; i < 4; i++) {
      final songId = rankData.songIds[i];
      final levelIndex = rankData.levelIndexes[i];
      final achievement = _getAchievement(songId, levelIndex);
      final achievementValue = double.tryParse(achievement) ?? 0.0;
      totalAchievement += achievementValue;

      if (!isDead && achievement.isNotEmpty) {
        final song = _getSongById(songId);
        if (song != null) {
          final damage =
              _calcMinDamage(song, levelIndex, achievement, rankData);
          remainingHp -= damage;
          if (remainingHp <= 0) {
            remainingHp = 0;
            isDead = true;
          } else if (i < 3) {
            // 前3首通关后回复（不超过初始血量上限）
            remainingHp = (remainingHp + rankData.healAmount)
                .clamp(0, rankData.initialHp);
          }
          // 最后一首（i==3）不回复，直接以扣血后的血量作为最终结果
        }
      }
    }

    return {
      'totalAchievement': totalAchievement,
      'remainingHp': remainingHp,
      'isDead': isDead,
    };
  }

  Song? _getSongById(String songId) {
    if (_songs == null) return null;
    try {
      return _songs!.firstWhere((song) => song.id == songId);
    } catch (e) {
      return null;
    }
  }

  Future<void> _exportDetail(RankData rankData) async {
    final songs = <RankCourseSongExportItem>[];
    var allPlayed = true;
    for (var i = 0; i < 4; i++) {
      final songId = rankData.songIds[i];
      final levelIndex = rankData.levelIndexes[i];
      final achievement = _getAchievement(songId, levelIndex);
      if (achievement.isEmpty) allPlayed = false;
      final song = _getSongById(songId);
      final minDamage = achievement.isNotEmpty && song != null
          ? _calcMinDamage(song, levelIndex, achievement, rankData)
          : null;
      songs.add(RankCourseSongExportItem.fromData(
        index: i,
        songId: songId,
        levelIndex: levelIndex,
        song: song,
        achievementText: achievement,
        minDamage: minDamage,
      ));
    }
    final result = allPlayed ? _calcResult(rankData) : null;
    final completion = RankCompletionStore.instance.status(widget.rankName);
    final totalAchievement = result?['totalAchievement'] as double?;
    final remainingHp = result?['remainingHp'] as int?;
    final isDead = result?['isDead'] as bool?;
    final quality = await ExportQualitySelector.show(
      context,
      estimatedPngSize: ImageEncodeUtil.estimatePngSize(
        songCount: 8,
        cardsPerRow: 1,
      ),
      exportingLabel: rankData.name,
      enableBest50Background: true,
      previewBuilder: (previewContext, previewQuality) =>
          RankTableExportService.buildDetailExportWidget(
        previewContext,
        rankData: rankData,
        completion: completion,
        songs: songs,
        totalAchievement: totalAchievement,
        remainingHp: remainingHp,
        isDead: isDead,
        theme: previewQuality.theme,
        background: previewQuality.background,
      ),
    );
    if (quality == null || !mounted) return;
    BackgroundExport.run(
      label: rankData.name,
      task: (exportContext) => RankTableExportService.convertDetailToImage(
        exportContext,
        rankData: rankData,
        completion: completion,
        songs: songs,
        totalAchievement: totalAchievement,
        remainingHp: remainingHp,
        isDead: isDead,
        theme: quality.theme,
        background: quality.background,
        jpegQuality: quality.jpegQuality,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final service = RankListService();
    final randomCourse = service.getRandomCourse(widget.rankName);
    if (randomCourse != null) {
      final pool = _luoXueSongs != null
          ? service.computeRandomCoursePool(randomCourse, _luoXueSongs!)
          : null;
      return BackgroundPageScaffold(
        title: widget.rankName,
        contentPadding:
            EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(AppDesignTokens.gutter, 8,
              AppDesignTokens.gutter, AppDesignTokens.gutter),
          child: _buildRandomContent(randomCourse, pool),
        ),
      );
    }
    final rankData = service.getRankData(widget.rankName);
    final isNormalRank = [
      '初段',
      '二段',
      '三段',
      '四段',
      '五段',
      '六段',
      '七段',
      '八段',
      '九段',
      '十段'
    ].contains(widget.rankName);

    return BackgroundPageScaffold(
      title: widget.rankName,
      actions: [
        if (!_isLoading && rankData != null)
          IconButton(
            tooltip: context.l10n.flowExport,
            icon: const Icon(Icons.ios_share, size: 20),
            onPressed: () => _exportDetail(rankData),
          ),
      ],
      contentPadding:
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: _isLoading
          ? SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppDesignTokens.gutter, 8,
                  AppDesignTokens.gutter, AppDesignTokens.gutter),
              child: rankData != null
                  ? SkeletonPulse(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHero(rankData, isNormalRank),
                          const SizedBox(height: 10),
                          _buildCompletionRow(),
                          const SizedBox(height: 10),
                          const AppCard(
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SkeletonBox(width: 60, height: 11),
                                      SizedBox(height: 8),
                                      SkeletonBox(width: 96, height: 22),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SkeletonBox(width: 60, height: 11),
                                      SizedBox(height: 8),
                                      SkeletonBox(width: 80, height: 22),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppSectionHeader(
                              title: context.l10n.flowDanCourseSongs),
                          for (var index = 0; index < 4; index++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: AppCard(
                                radius: AppDesignTokens.radiusMedium,
                                padding: const EdgeInsets.all(12),
                                child: const Row(
                                  children: [
                                    SkeletonBox(
                                        width: 48,
                                        height: 48,
                                        radius: AppDesignTokens.radiusSmall),
                                    SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          SkeletonBox(width: 150, height: 14),
                                          SizedBox(height: 6),
                                          SkeletonBox(width: 90, height: 11),
                                        ],
                                      ),
                                    ),
                                    SizedBox(width: 8),
                                    SkeletonBox(width: 60, height: 18),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 6),
                          _buildHpSettings(rankData),
                        ],
                      ),
                    )
                  : SkeletonPulse(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SkeletonBox(
                              height: 92, radius: AppDesignTokens.radiusLarge),
                          const SizedBox(height: 12),
                          for (var i = 0; i < 4; i++) ...[
                            if (i > 0) const SizedBox(height: 10),
                            const AppCard(
                              radius: AppDesignTokens.radiusMedium,
                              child: Row(
                                children: [
                                  SkeletonBox(
                                      width: 48,
                                      height: 48,
                                      radius: AppDesignTokens.radiusSmall),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SkeletonBox(width: 140, height: 14),
                                        SizedBox(height: 6),
                                        SkeletonBox(width: 80, height: 11),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(AppDesignTokens.gutter, 8,
                  AppDesignTokens.gutter, AppDesignTokens.gutter),
              child: rankData != null
                  ? _buildContent(rankData, isNormalRank)
                  : _buildEmptyContent(),
            ),
    );
  }

  Widget _buildContent(RankData rankData, bool isNormalRank) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildHero(rankData, isNormalRank),
        const SizedBox(height: 10),
        _buildCompletionRow(),
        ..._buildResultCard(rankData),
        const SizedBox(height: 16),
        AppSectionHeader(title: context.l10n.flowDanCourseSongs),
        for (int index = 0; index < 4; index++)
          EntranceAnimation(
            index: index,
            duration: const Duration(milliseconds: 300),
            offset: const Offset(0, 8),
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _buildSongCard(rankData, index),
            ),
          ),
        const SizedBox(height: 6),
        _buildHpSettings(rankData),
      ],
    );
  }

  /// 段位名 + 完成情况。
  Widget _buildHero(RankData rankData, bool isNormalRank) {
    final background =
        isNormalRank ? AppColors.medalColor('bronze') : Colors.purple;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.flowDanCertification,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            rankData.name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  /// 挑战状态单独一行：点右边的标签修改。
  Widget _buildCompletionRow() {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
      child: Row(
        children: [
          Text(
            context.l10n.flowMyChallenges,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: RankCompletionButton(rank: widget.rankName),
            ),
          ),
        ],
      ),
    );
  }

  /// 预计结果：四首都有成绩才能算，否则不显示。
  List<Widget> _buildResultCard(RankData rankData) {
    for (int i = 0; i < 4; i++) {
      if (_getAchievement(rankData.songIds[i], rankData.levelIndexes[i])
          .isEmpty) {
        return const [];
      }
    }
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final result = _calcResult(rankData);
    final totalAchievement = result['totalAchievement'] as double;
    final remainingHp = result['remainingHp'] as int;
    final isDead = result['isDead'] as bool;
    final resultColor = isDead
        ? AppColors.errorRed(brightness)
        : AppColors.successGreen(brightness);
    return [
      const SizedBox(height: AppDesignTokens.cardGap),
      AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.l10n.flowEstimatedResult,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                AppBadge(
                  text: isDead
                      ? context.l10n.flowFailed2
                      : context.l10n.flowPassed,
                  numeric: false,
                  fontSize: 14,
                  background: resultColor.withValues(alpha: 0.14),
                  foreground: resultColor,
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                '${totalAchievement.toStringAsFixed(4)}%',
                maxLines: 1,
                style: AppTheme.number(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: totalAchievement >= 400
                      ? AppColors.successGreen(brightness)
                      : AppColors.errorRed(brightness),
                ),
              ),
            ),
            Text(
              context.l10n.flowTotalAchievement,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  context.l10n.flowRemainingLife,
                  style:
                      TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
                const Spacer(),
                Text(
                  '$remainingHp / ${rankData.initialHp}',
                  style: AppTheme.number(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: remainingHp > 0
                        ? AppColors.successGreen(brightness)
                        : AppColors.errorRed(brightness),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SmoothLinearProgressIndicator(
              value: rankData.initialHp > 0
                  ? (remainingHp / rankData.initialHp)
                      .clamp(0.0, 1.0)
                      .toDouble()
                  : 0,
              minHeight: 8,
              color: resultColor,
              backgroundColor: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(4),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _buildSongCard(RankData rankData, int index) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final songId = rankData.songIds[index];
    final levelIndex = rankData.levelIndexes[index];
    final achievement = _getAchievement(songId, levelIndex);
    final song = _getSongById(songId);
    final hasAchievement = achievement.isNotEmpty;
    final achievementValue = double.tryParse(achievement) ?? 0.0;
    final minDamage = hasAchievement && song != null
        ? _calcMinDamage(song, levelIndex, achievement, rankData)
        : null;

    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.all(10),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SongInfoPage(
              songId: songId,
              initialLevelIndex: levelIndex,
            ),
          ),
        );
      },
      child: Row(
        children: [
          // 曲绘：左上角是第几首，边框是难度色
          SizedBox(
            width: 64,
            height: 64,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CoverUtil.buildCoverWidgetWithContext(
                    context,
                    songId.isNotEmpty ? songId : '0',
                    64,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      border: Border.all(
                        color: _getDifficultyBorderColor(levelIndex),
                        width: 2,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 1),
                      decoration: BoxDecoration(
                        color: _getDifficultyBorderColor(levelIndex),
                        borderRadius: const BorderRadius.only(
                          bottomRight: Radius.circular(8),
                        ),
                      ),
                      child: Text(
                        '${index + 1}',
                        style: AppTheme.number(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MarqueeText(
                  text: song?.title ??
                      context.l10n.flowSongP02((index + 1).toString()),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (song != null) ...[
                      SongTypeBadge(songId: songId, type: song.type),
                      const SizedBox(width: 4),
                    ],
                    ChartDifficultyBadge(
                        levelIndex: levelIndex, songId: songId),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  hasAchievement
                      ? '${achievementValue.toStringAsFixed(4)}%'
                      : context.l10n.flowUnplayed,
                  style: hasAchievement
                      ? AppTheme.number(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: achievementValue >= 100
                              ? AppColors.successGreen(brightness)
                              : scheme.onSurface,
                        )
                      : TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
          if (minDamage != null) ...[
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '-$minDamage',
                  style: AppTheme.number(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: minDamage > 0
                        ? AppColors.errorRed(brightness)
                        : scheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  context.l10n.flowEstimatedMinimumLifeLoss,
                  style:
                      TextStyle(fontSize: 10, color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRandomContent(
    RandomRankCourse course,
    ({int totalCharts, List<RandomRankExcludedChart> excluded})? pool,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildRandomHero(course),
        const SizedBox(height: 10),
        _buildRandomSource(),
        const SizedBox(height: 10),
        _buildCompletionRow(),
        const SizedBox(height: AppDesignTokens.cardGap),
        _buildRandomPoolCard(course, pool),
        const SizedBox(height: AppDesignTokens.cardGap),
        _buildHpSettingsValues(
          initialHp: course.initialHp,
          greatDamage: course.greatDamage,
          goodDamage: course.goodDamage,
          missDamage: course.missDamage,
          healAmount: course.healAmount,
        ),
        const SizedBox(height: 16),
        _buildExcludedChartsSection(pool),
      ],
    );
  }

  Widget _buildRandomHero(RandomRankCourse course) {
    final brightness = Theme.of(context).brightness;
    final background = AppColors.difficultyForegroundByIndex(
      course.isExpert ? ChartDifficulty.expert : ChartDifficulty.master,
      brightness: brightness,
    );
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.flowRandomDanCertification,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            course.name,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRandomSource() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: GuideLinkText(
        before: context.l10n.flowDataSourcePrefix,
        label: context.l10n.flowRandomCourseSourceLabel,
        url: AppLinks.luoXueRandomCoursesUrl,
        style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
      ),
    );
  }

  Widget _buildRandomPoolCard(
    RandomRankCourse course,
    ({int totalCharts, List<RandomRankExcludedChart> excluded})? pool,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final eligible = pool == null
        ? null
        : (pool.totalCharts - pool.excluded.length).clamp(0, pool.totalCharts);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: context.l10n.flowDrawPool,
            padding: const EdgeInsets.only(bottom: 10),
            trailing: Text(
              context.l10n.flowRandomNTracks(course.trackCount.toString()),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: scheme.primary,
              ),
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final diff in course.difficulties)
                ChartDifficultyBadge(
                  levelIndex: diff,
                  songId: '0',
                  fontSize: 11,
                ),
              AppBadge(
                text: context.l10n.flowConstantRangeP0(course.levelRangeText),
                background: AppSurfaces.inset(context),
                foreground: scheme.onSurface,
                fontSize: 11.5,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (pool != null && eligible != null)
            Text(
              context.l10n.flowChartPoolStats(
                pool.totalCharts.toString(),
                eligible.toString(),
              ),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            )
          else if (_loadingRandomPool)
            const SkeletonPulse(
              child: Align(
                alignment: Alignment.centerLeft,
                child: SkeletonBox(width: 170, height: 14),
              ),
            ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => RandomChartPage(initialRandomCourse: course),
                ),
              );
            },
            icon: const Icon(Icons.casino_outlined, size: 18),
            label: Text(context.l10n.flowSimulateRandomDan4Songs),
          ),
        ],
      ),
    );
  }

  Widget _buildExcludedChartsSection(
    ({int totalCharts, List<RandomRankExcludedChart> excluded})? pool,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final excluded = pool?.excluded ?? const <RandomRankExcludedChart>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: pool != null
              ? context.l10n.flowExcludedChartsTitle(
                  excluded.length.toString(),
                )
              : context.l10n.flowExcludedChartsTitle('—'),
        ),
        if (_loadingRandomPool && pool == null)
          SkeletonPulse(
            child: Column(
              children: [
                for (var i = 0; i < 3; i++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: AppCard(
                      radius: AppDesignTokens.radiusMedium,
                      padding: EdgeInsets.all(10),
                      child: Row(
                        children: [
                          SkeletonBox(
                            width: 48,
                            height: 48,
                            radius: AppDesignTokens.radiusSmall,
                          ),
                          SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SkeletonBox(width: 150, height: 14),
                                SizedBox(height: 6),
                                SkeletonBox(width: 96, height: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          )
        else if (excluded.isEmpty)
          AppCard(
            child: Text(
              context.l10n.flowNoExcludedCharts,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
            ),
          )
        else
          for (var i = 0; i < excluded.length; i++)
            EntranceAnimation(
              index: i,
              duration: const Duration(milliseconds: 280),
              offset: const Offset(0, 8),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _buildExcludedChartCard(excluded[i]),
              ),
            ),
      ],
    );
  }

  Widget _buildExcludedChartCard(RandomRankExcludedChart item) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.all(10),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SongInfoPage(
              songId: item.songId,
              initialLevelIndex: item.levelIndex,
            ),
          ),
        );
      },
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: CoverUtil.buildCoverWidgetWithContext(
              context,
              item.songId,
              48,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 14,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: MarqueeText(
                        text: item.title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    SongTypeBadge(songId: item.songId, type: item.type),
                    const SizedBox(width: 5),
                    ChartDifficultyBadge(
                      levelIndex: item.levelIndex,
                      songId: item.songId,
                    ),
                    const SizedBox(width: 5),
                    DifficultyConstantLabel(
                      constant: item.levelValue,
                      difficultyIndex: item.levelIndex,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHpSettings(RankData rankData) => _buildHpSettingsValues(
        initialHp: rankData.initialHp,
        greatDamage: rankData.greatDamage,
        goodDamage: rankData.goodDamage,
        missDamage: rankData.missDamage,
        healAmount: rankData.healAmount,
      );

  Widget _buildHpSettingsValues({
    required int initialHp,
    required int greatDamage,
    required int goodDamage,
    required int missDamage,
    required int healAmount,
  }) {
    final brightness = Theme.of(context).brightness;
    final success = AppColors.successGreen(brightness);
    final warning = AppColors.warningOrange(brightness);
    final error = AppColors.errorRed(brightness);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: context.l10n.flowLifeSettings,
            padding: const EdgeInsets.only(bottom: 10),
          ),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: context.l10n.flowStartingLife,
                  value: '$initialHp',
                  valueColor: success,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: 'GREAT',
                  value: '-$greatDamage',
                  valueColor: warning,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: 'GOOD',
                  value: '-$goodDamage',
                  valueColor: error,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: 'MISS',
                  value: '-$missDamage',
                  valueColor: error,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: context.l10n.flowClearRecovery,
                  value: '+$healAmount',
                  valueColor: success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyContent() {
    return EmptyState(
      icon: Icons.search_off_rounded,
      message: context.l10n.flowNoDanDataFound,
    );
  }

  Color _getDifficultyBorderColor(int levelIndex) {
    return AppColors.difficultyForegroundByIndex(levelIndex);
  }
}
