import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/service/Attendance/NextPlayQueueStore.dart';
import 'package:my_first_flutter_app/service/Recommend/DailyRecommendService.dart';
import 'package:my_first_flutter_app/service/Recommend/RecommendExportService.dart';
import 'package:my_first_flutter_app/service/System/BackgroundExportService.dart';
import 'package:my_first_flutter_app/utils/AppDesignTokens.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/ExportQualitySelector.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';

import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/RecommendUi.dart';
import '../Awmc/AwmcPersonalPage.dart';
import '../song_info/SongInfoPage.dart';

class DailyRecommendPage extends StatefulWidget {
  const DailyRecommendPage({super.key});

  @override
  State<DailyRecommendPage> createState() => _DailyRecommendPageState();
}

class _DailyRecommendPageState extends State<DailyRecommendPage> {
  final DailyRecommendService _service = DailyRecommendService();
  final NextPlayQueueStore _queueStore = NextPlayQueueStore.instance;

  bool _isInitialLoading = true;
  bool _isRefreshing = false;
  bool _isBatchQueueing = false;
  final Set<String> _togglingSongIds = {};
  int _loadGeneration = 0;
  DailyRecommendResult? _result;

  @override
  void initState() {
    super.initState();
    _queueStore.ensureLoaded();
    _queueStore.addListener(_onQueueChanged);
    _loadRecommendations();
  }

  @override
  void dispose() {
    _loadGeneration++;
    _queueStore.removeListener(_onQueueChanged);
    super.dispose();
  }

  void _onQueueChanged() {
    if (mounted) setState(() {});
  }

  String _getTodayDisplay(BuildContext context) =>
      MaterialLocalizations.of(context).formatFullDate(DateTime.now());

  bool _isUtageSong(DailyRecommendPick pick) =>
      pick.song.id.length >= 6 || pick.song.type == ChartDifficulty.utageLabel;

  bool _isSongQueued(String songId) => _queueStore.containsSong(songId);

  Future<void> _loadRecommendations({bool forceRefresh = false}) async {
    final generation = ++_loadGeneration;
    final currentPicks = _result?.picks ?? const [];
    final excludeIds = forceRefresh
        ? {for (final pick in currentPicks) pick.song.id}
        : const <String>{};

    setState(() {
      if (_result == null || _result!.isEmpty) {
        _isInitialLoading = true;
      } else {
        _isRefreshing = true;
      }
    });

    try {
      final result = await _service.getDailyRecommendResult(
        forceRefresh: forceRefresh,
        excludeSongIds: excludeIds,
      );
      if (!mounted || generation != _loadGeneration) return;
      final trimmed = DailyRecommendResult(
        picks: result.picks.take(DailyRecommendService.defaultRecommendCount).toList(),
        usedRating: result.usedRating,
        minDs: result.minDs,
        maxDs: result.maxDs,
      );
      setState(() {
        _result = trimmed;
        _isInitialLoading = false;
        _isRefreshing = false;
      });
    } catch (e) {
      debugPrint('加载当日推荐失败: $e');
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isInitialLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _togglePickQueue(DailyRecommendPick pick) async {
    final songId = pick.song.id;
    if (_isBatchQueueing || _togglingSongIds.contains(songId)) return;
    final l10n = context.l10n;
    setState(() => _togglingSongIds.add(songId));
    try {
      if (_isSongQueued(songId)) {
        final removed = await _queueStore.removeBySongIds([songId]);
        if (!mounted) return;
        if (removed > 0) {
          AppToast.show(l10n.nextPlayRemovedFromQueue, tone: AppToastTone.info);
        }
      } else {
        await _queueStore.add(
          songId: songId,
          title: pick.song.basicInfo.title,
          artist: pick.song.basicInfo.artist,
          type: pick.song.type,
          difficultyIndices: [pick.recommendedLevelIndex],
          count: 1,
        );
        if (!mounted) return;
        AppToast.show(l10n.flowAddedToPlayNext, tone: AppToastTone.success);
      }
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        l10n.flowSaveFailedP0(pick.song.basicInfo.title),
        tone: AppToastTone.error,
      );
    } finally {
      if (mounted) {
        setState(() => _togglingSongIds.remove(songId));
      }
    }
  }

  Future<void> _toggleAllQueue() async {
    final picks = _result?.picks ?? const [];
    if (picks.isEmpty || _isBatchQueueing || _togglingSongIds.isNotEmpty) {
      return;
    }
    final pending = [for (final p in picks) if (!_isSongQueued(p.song.id)) p];
    final l10n = context.l10n;
    setState(() => _isBatchQueueing = true);
    try {
      if (pending.isEmpty) {
        final removed = await _queueStore.removeBySongIds([
          for (final pick in picks) pick.song.id,
        ]);
        if (!mounted) return;
        if (removed > 0) {
          AppToast.show(
            l10n.nextPlayBatchRemoved(removed.toString()),
            tone: AppToastTone.info,
          );
        }
      } else {
        final added = await _queueStore.addMissingSongs([
          for (final pick in pending)
            (
              songId: pick.song.id,
              title: pick.song.basicInfo.title,
              artist: pick.song.basicInfo.artist,
              type: pick.song.type,
              difficultyIndices: [pick.recommendedLevelIndex],
            ),
        ]);
        if (!mounted || added == 0) return;
        AppToast.show(
          l10n.dailyRecommendBatchAdded(added.toString()),
          tone: AppToastTone.success,
        );
      }
    } catch (_) {
      if (!mounted) return;
      final fallbackTitle = pending.isNotEmpty
          ? pending.first.song.basicInfo.title
          : picks.first.song.basicInfo.title;
      AppToast.show(
        l10n.flowSaveFailedP0(fallbackTitle),
        tone: AppToastTone.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isBatchQueueing = false);
      }
    }
  }

  Widget _buildCoverCollage(BuildContext context, List<DailyRecommendPick> picks) {
    Widget cell(int idx) {
      if (idx >= picks.length) {
        return Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: AppSurfaces.track(context),
            borderRadius: BorderRadius.circular(8),
          ),
        );
      }
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: CoverUtil.buildCoverWidgetWithContext(
          context,
          picks[idx].song.id,
          40,
        ),
      );
    }

    return Container(
      width: 88,
      height: 88,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              cell(0),
              const SizedBox(width: 2),
              cell(1),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              cell(2),
              const SizedBox(width: 2),
              cell(3),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDailyHero(BuildContext context, DailyRecommendResult result) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final isDark = theme.brightness == Brightness.dark;
    final picks = result.picks;
    final allQueued =
        picks.isNotEmpty && picks.every((pick) => _isSongQueued(pick.song.id));
    final todayLabel = _getTodayDisplay(context);
    final summaryText = result.isRatingMatched
        ? l10n.dailyRecommendRatingSummary(
            picks.length.toString(),
            result.usedRating.toString(),
            result.minDs!.toStringAsFixed(1),
            result.maxDs!.toStringAsFixed(1),
          )
        : l10n.dailyRecommendRandomSummary(picks.length.toString());

    return AppCard(
      radius: AppDesignTokens.radiusLarge,
      padding: EdgeInsets.zero,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLarge),
        child: Stack(
          children: [
            // 右上角克制主色径向光晕，兼顾深浅色与自定义背景图可读性。
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0.95, -0.95),
                      radius: 1.15,
                      colors: [
                        scheme.primary.withValues(alpha: isDark ? 0.16 : 0.10),
                        scheme.primary.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: AppSurfaces.inset(context),
                                borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusPill,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.calendar_today_rounded,
                                    size: 11,
                                    color: scheme.primary,
                                  ),
                                  const SizedBox(width: 5),
                                  Flexible(
                                    child: Text(
                                      todayLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              l10n.dailyRecommendHeroTitle,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: scheme.onSurface,
                                height: 1.15,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              summaryText,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildCoverCollage(context, picks),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(context),
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusMedium,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            button: true,
                            enabled: !_isBatchQueueing,
                            label: allQueued
                                ? l10n.dailyRecommendAllQueued
                                : l10n.dailyRecommendAllQueue,
                            onTap: _isBatchQueueing ? null : _toggleAllQueue,
                            excludeSemantics: true,
                            child: PressScale(
                              scale: 0.97,
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap:
                                    _isBatchQueueing ? null : _toggleAllQueue,
                                child: Container(
                                  height: 40,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: allQueued
                                        ? scheme.primaryContainer
                                        : scheme.primary,
                                    borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusSmall,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        allQueued
                                            ? Icons.playlist_add_check_rounded
                                            : Icons.playlist_add_rounded,
                                        size: 18,
                                        color: allQueued
                                            ? scheme.primary
                                            : scheme.onPrimary,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          allQueued
                                              ? l10n.dailyRecommendAllQueued
                                              : l10n.dailyRecommendAllQueue,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: allQueued
                                                ? scheme.primary
                                                : scheme.onPrimary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Semantics(
                          button: true,
                          enabled: !_isRefreshing,
                          label: l10n.flowAnotherBatch,
                          onTap: _isRefreshing
                              ? null
                              : () => _loadRecommendations(forceRefresh: true),
                          excludeSemantics: true,
                          child: PressScale(
                            scale: 0.96,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: _isRefreshing
                                  ? null
                                  : () => _loadRecommendations(
                                        forceRefresh: true,
                                      ),
                              child: Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                ),
                                decoration: BoxDecoration(
                                  color: AppSurfaces.card(context),
                                  borderRadius: BorderRadius.circular(
                                    AppDesignTokens.radiusSmall,
                                  ),
                                  border: Border.all(
                                    color: scheme.outlineVariant
                                        .withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (_isRefreshing)
                                      ExpressiveLoadingIndicator(
                                        size: 15,
                                        color: scheme.primary,
                                      )
                                    else
                                      Icon(
                                        Icons.refresh_rounded,
                                        size: 17,
                                        color: scheme.onSurface,
                                      ),
                                    const SizedBox(width: 6),
                                    Text(
                                      l10n.flowAnotherBatch,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSongCard(
    BuildContext context,
    DailyRecommendPick pick,
    int index,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;
    final l10n = context.l10n;
    final song = pick.song;
    final isUtage = _isUtageSong(pick);
    final queued = _isSongQueued(song.id);
    final diffLabel = ChartDifficulty.labelOf(
      pick.recommendedLevelIndex,
      isUtage: isUtage,
    );
    final pickedDs = pick.recommendedDs;
    final dsText = pickedDs == null ? '--' : pickedDs.toStringAsFixed(1);
    final badgeColors = AppColors.difficultyBadge(
      isUtage ? ChartDifficulty.expert : pick.recommendedLevelIndex,
      brightness,
    );
    final validConstants = <num>[
      for (final value in song.ds)
        if (value > 0) value,
    ];

    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.all(10),
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SongInfoPage(
              songId: song.id,
              initialLevelIndex: pick.recommendedLevelIndex,
            ),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: CoverUtil.buildCoverWidgetWithContext(context, song.id, 72),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 5,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RecommendIndexBadge(index: index, emphasized: true),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColors.background,
                        borderRadius: BorderRadius.circular(
                          AppDesignTokens.radiusPill,
                        ),
                      ),
                      child: Text(
                        l10n.dailyRecommendPickedBadge(diffLabel, dsText),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: badgeColors.foreground,
                        ),
                      ),
                    ),
                    SongTypeBadge(songId: song.id, type: song.type),
                  ],
                ),
                const SizedBox(height: 5),
                MarqueeText(
                  text: song.basicInfo.title,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                MarqueeText(
                  text: song.basicInfo.artist.isEmpty
                      ? l10n.flowUnknownArtist
                      : song.basicInfo.artist,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
                if (validConstants.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ChartConstantBadges(
                    constants: validConstants,
                    isUtage: isUtage,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          RecommendQueueButton(
            queued: queued,
            tooltip: queued
                ? l10n.nextPlayRemoveFromQueue
                : l10n.flowAddToPlayNext,
            onTap: _isBatchQueueing || _togglingSongIds.contains(song.id)
                ? null
                : () => _togglePickQueue(pick),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeleton(BuildContext context) {
    return SkeletonPulse(
      key: const ValueKey('skeleton'),
      child: SingleChildScrollView(
        padding: const EdgeInsets.only(top: 0, bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppCard(
              radius: AppDesignTokens.radiusLarge,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SkeletonBox(width: 112, height: 22),
                            SizedBox(height: 12),
                            SkeletonBox(width: 156, height: 24, radius: 8),
                            SizedBox(height: 8),
                            SkeletonBox(width: 184, height: 14),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      SkeletonBox(
                        width: 88,
                        height: 88,
                        radius: AppDesignTokens.radiusMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SkeletonBox(
                    height: 52,
                    radius: AppDesignTokens.radiusMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDesignTokens.cardGap),
            for (var i = 0; i < 4; i++) ...[
              AppCard(
                radius: AppDesignTokens.radiusMedium,
                padding: const EdgeInsets.all(10),
                child: Row(
                  children: [
                    SkeletonBox(
                      width: 72,
                      height: 72,
                      radius: AppDesignTokens.radiusSmall,
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SkeletonBox(width: 128, height: 18),
                          SizedBox(height: 8),
                          SkeletonBox(width: 160, height: 16, radius: 6),
                          SizedBox(height: 6),
                          SkeletonBox(width: 96, height: 12),
                          SizedBox(height: 8),
                          SkeletonBox(width: 144, height: 20, radius: 6),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const SkeletonBox(width: 36, height: 36, radius: 18),
                  ],
                ),
              ),
              if (i < 3) const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _exportDaily() async {
    final result = _result;
    if (result == null || result.isEmpty) return;
    final label = context.l10n.featureDailyRecommendations;
    final songs = [for (final pick in result.picks) pick.song];
    final dateLabel = _getTodayDisplay(context);
    final quality = await ExportQualitySelector.show(
      context,
      estimatedPngSize: ImageEncodeUtil.estimatePngSize(
        songCount: songs.length + 2,
        cardsPerRow: 1,
      ),
      exportingLabel: label,
      enableBest50Background: true,
      previewBuilder: (previewContext, previewQuality) =>
          RecommendExportService.buildDailyExportWidget(
        previewContext,
        songs: songs,
        dateLabel: dateLabel,
        theme: previewQuality.theme,
        background: previewQuality.background,
      ),
    );
    if (quality == null || !mounted) return;
    BackgroundExport.run(
      label: label,
      task: (exportContext) => RecommendExportService.convertDailyToImage(
        exportContext,
        songs: songs,
        dateLabel: dateLabel,
        theme: quality.theme,
        background: quality.background,
        jpegQuality: quality.jpegQuality,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final picks = result?.picks ?? const [];
    final busy = _isInitialLoading || _isRefreshing;

    return BackgroundPageScaffold(
      title: context.l10n.featureDailyRecommendations,
      actions: [
        const CabinetDataAction(CabinetSection.selectSongs),
        if (!_isInitialLoading && picks.isNotEmpty)
          IconButton(
            tooltip: context.l10n.flowExport,
            icon: const Icon(Icons.ios_share, size: 20),
            onPressed: _exportDaily,
          ),
        IconButton(
          icon: const Icon(Icons.refresh_rounded),
          tooltip: context.l10n.flowAnotherBatch,
          onPressed:
              busy ? null : () => _loadRecommendations(forceRefresh: true),
        ),
      ],
      resizeToAvoidBottomInset: false,
      contentPadding: EdgeInsets.only(
        left: AppDesignTokens.gutter,
        right: AppDesignTokens.gutter,
        bottom: MediaQuery.paddingOf(context).bottom + 12,
      ),
      child: AnimatedSwitcher(
        duration: AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
        layoutBuilder: (currentChild, previousChildren) => Stack(
          alignment: Alignment.topCenter,
          fit: StackFit.passthrough,
          children: [
            ...previousChildren,
            if (currentChild != null) currentChild,
          ],
        ),
        child: _isInitialLoading
            ? _buildSkeleton(context)
            : picks.isEmpty
                ? EmptyState(
                    key: const ValueKey('empty'),
                    icon: Icons.music_off_rounded,
                    message: context.l10n.flowNoChartsToRecommendYetRefreshData,
                    actionLabel: context.l10n.flowRetry,
                    actionIcon: Icons.refresh_rounded,
                    onAction: () => _loadRecommendations(forceRefresh: true),
                  )
                : SingleChildScrollView(
                    key: const ValueKey('content'),
                    padding: const EdgeInsets.only(top: 0, bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildDailyHero(context, result!),
                        const SizedBox(height: AppDesignTokens.cardGap),
                        for (var i = 0; i < picks.length; i++) ...[
                          EntranceAnimation(
                            index: i,
                            duration: const Duration(milliseconds: 280),
                            offset: const Offset(0, 8),
                            child: _buildSongCard(context, picks[i], i),
                          ),
                          if (i < picks.length - 1) const SizedBox(height: 10),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }
}
