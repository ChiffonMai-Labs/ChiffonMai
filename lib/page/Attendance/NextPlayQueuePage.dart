import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../../entity/Favorite/FavoriteFolder.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserBest50Manager.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../service/Account/AccountStore.dart';
import '../../service/Attendance/NextPlayQueueStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/ListSwipePreferences.dart';
import '../../utils/ScoreInputValidator.dart';
import '../../utils/SongDetailPreferences.dart';
import '../../utils/WavyProgressPreferences.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/BookmarkFolderSelectorDialog.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/NextPlayAddDialog.dart';
import '../../widgets/NextPlayScopeSheet.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/SwipeActionRow.dart';
import '../song_info/SongInfoPage.dart';

class NextPlayQueuePage extends StatefulWidget {
  const NextPlayQueuePage({super.key});
  @override
  State<NextPlayQueuePage> createState() => _NextPlayQueuePageState();
}

class _NextPlayQueuePageState extends State<NextPlayQueuePage> {
  final _store = NextPlayQueueStore.instance;
  final Map<String, Map<int, double>> _scoresBySong =
      <String, Map<int, double>>{};
  int _scoresLoadGeneration = 0;
  bool _executingSwipeAction = false;

  @override
  void initState() {
    super.initState();
    unawaited(_store.activateForCurrentAccount());
    ListSwipePreferences.instance.load();
    WavyProgressPreferences.instance.load();
    _store.addListener(_changed);
    UserBest50Manager.dataRevision.addListener(_loadCachedScores);
    CurrentDataSourceNotifier.instance.addListener(_loadCachedScores);
    AccountStore.revision.addListener(_onAccountChanged);
    _loadCachedScores();
  }

  @override
  void dispose() {
    _store.removeListener(_changed);
    UserBest50Manager.dataRevision.removeListener(_loadCachedScores);
    CurrentDataSourceNotifier.instance.removeListener(_loadCachedScores);
    AccountStore.revision.removeListener(_onAccountChanged);
    super.dispose();
  }

  void _onAccountChanged() {
    unawaited(_loadCachedScores());
    if (mounted) setState(() {});
  }

  Future<void> _removeWithUndo(NextPlayEntry entry, int index) async {
    if (!mounted || _executingSwipeAction) return;
    _executingSwipeAction = true;
    try {
      await _store.remove(entry.occurrenceId);
      if (!mounted) return;
      AppToast.show(
        context.l10n.nextPlayRemovedFromQueue,
        tone: AppToastTone.info,
        actionLabel: context.l10n.flowUndo,
        onAction: () async {
          try {
            await _store.insertAt(index, entry);
          } catch (_) {
            if (mounted) _showSaveError(entry);
          }
        },
      );
    } catch (_) {
      if (mounted) _showSaveError(entry);
    } finally {
      _executingSwipeAction = false;
    }
  }

  void _showSaveError(NextPlayEntry entry) {
    AppToast.show(
      context.l10n.flowSaveFailedP0(entry.title),
      tone: AppToastTone.error,
    );
  }

  Future<void> _openBookmarkForEntry(NextPlayEntry entry) async {
    if (_executingSwipeAction) return;
    _executingSwipeAction = true;
    try {
      final isUtage = entry.songId.length >= 6;
      final cachedSong =
          await MaimaiMusicDataManager().getCachedSongById(entry.songId);
      await SongDetailPreferences.instance.load();
      if (!mounted) return;

      List<FavoriteChart> charts;
      int selectedIdx;
      if (cachedSong != null) {
        final effectiveCount = cachedSong.charts.isNotEmpty
            ? cachedSong.charts.length
            : cachedSong.level.length;
        final count = effectiveCount > 0 ? effectiveCount : 1;
        charts = List<FavoriteChart>.generate(
          count,
          (i) => FavoriteChart(
            songId: entry.songId,
            levelIndex: i,
            songTitle: cachedSong.basicInfo.title,
            level: i < cachedSong.level.length ? cachedSong.level[i] : '',
            ds: i < cachedSong.ds.length ? cachedSong.ds[i].toDouble() : 0.0,
            songType: cachedSong.type,
          ),
        );
        final defaultIdx = entry.difficultyIndices.isNotEmpty
            ? entry.difficultyIndices.first
            : SongDetailPreferences.instance.openingDifficulty(
                entry.songId,
                chartCount: count,
                isUtage: isUtage,
              );
        selectedIdx = defaultIdx.clamp(0, charts.length - 1);
      } else {
        final levelIndex = entry.difficultyIndices.isNotEmpty
            ? entry.difficultyIndices.first
            : 0;
        charts = [
          FavoriteChart(
            songId: entry.songId,
            levelIndex: levelIndex,
            songTitle: entry.title,
            level: '',
            ds: 0.0,
            songType: entry.type ?? '',
          ),
        ];
        selectedIdx = 0;
      }

      await showBookmarkFolderSelectorDialog(
        context,
        chart: charts[selectedIdx],
        availableCharts: charts,
      );
    } finally {
      _executingSwipeAction = false;
    }
  }

  void _changed() => mounted ? setState(() {}) : null;

  Future<void> _loadCachedScores() async {
    final generation = ++_scoresLoadGeneration;
    final playData = await UserPlayDataManager().getCachedUserPlayData();
    if (!mounted || generation != _scoresLoadGeneration) return;
    final nextMap = <String, Map<int, double>>{};
    final rawRecords = playData?['records'];
    if (rawRecords is List) {
      for (final raw in rawRecords) {
        if (raw is! Map) continue;
        final songId = '${raw['song_id'] ?? ''}';
        final level = (raw['level_index'] as num?)?.toInt();
        final achv = (raw['achievements'] as num?)?.toDouble();
        if (songId.isEmpty || level == null || achv == null || !achv.isFinite) {
          continue;
        }
        final songMap = nextMap.putIfAbsent(songId, () => <int, double>{});
        final prev = songMap[level];
        if (prev == null || achv > prev) songMap[level] = achv;
      }
    }
    setState(() {
      _scoresBySong
        ..clear()
        ..addAll(nextMap);
    });
  }

  double? _scoreForLevel(String songId, int levelIndex, bool isUtage) {
    final songMap = _scoresBySong[songId];
    if (songMap == null) return null;
    final direct = songMap[levelIndex];
    if (direct != null) return direct;
    if (isUtage && levelIndex == 5) return songMap[0];
    return null;
  }

  Future<void> _editEntry(NextPlayEntry entry) async {
    final isUtage =
        ChartDifficulty.isUtageSong(entry.songId, type: entry.type);
    final cachedSong =
        await MaimaiMusicDataManager().getCachedSongById(entry.songId);
    if (!mounted) return;

    List<NextPlayDifficultyOption> difficulties;
    double maxAchievement = 101.0;
    if (cachedSong != null) {
      final chartCount = cachedSong.charts.isNotEmpty
          ? cachedSong.charts.length
          : cachedSong.level.length;
      final isBuddy = isUtage && chartCount >= 2;
      maxAchievement = maxAchievementFor(
        isUtage: isUtage,
        chartCount: isBuddy ? 2 : chartCount,
      );
      if (isUtage) {
        difficulties = [
          NextPlayDifficultyOption(
            index: 5,
            name: ChartDifficulty.labelOf(5, isUtage: true),
            constant: cachedSong.level.isNotEmpty
                ? cachedSong.level.first
                : null,
          ),
        ];
      } else {
        final effectiveCount = chartCount > 0 ? chartCount : 5;
        difficulties = NextPlayDifficultyOption.standard(
          count: effectiveCount,
          constants: [
            for (var i = 0; i < effectiveCount; i++)
              i < cachedSong.ds.length && cachedSong.ds[i] > 0
                  ? cachedSong.ds[i].toStringAsFixed(1)
                  : (i < cachedSong.level.length ? cachedSong.level[i] : null),
          ],
        );
      }
    } else if (isUtage) {
      difficulties = [
        NextPlayDifficultyOption(
          index: 5,
          name: ChartDifficulty.labelOf(5, isUtage: true),
        ),
      ];
    } else {
      difficulties = NextPlayDifficultyOption.standard();
    }

    final saved = await showNextPlayEditDialog(
      context,
      entry: entry,
      difficulties: difficulties,
      maxAchievement: maxAchievement,
    );
    if (mounted && saved) {
      AppToast.show(context.l10n.nextPlayUpdated, tone: AppToastTone.success);
    }
  }

  Widget _buildTargetProgress(BuildContext context, NextPlayEntry entry) {
    final target = entry.targetAchievement!;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final isUtage = entry.songId.length >= 6;

    int? trackedDiff;
    double? bestCurrent;
    if (entry.difficultyIndices.isNotEmpty) {
      trackedDiff = entry.difficultyIndices.first;
      for (final idx in entry.difficultyIndices) {
        final s = _scoreForLevel(entry.songId, idx, isUtage);
        if (s != null && (bestCurrent == null || s > bestCurrent)) {
          bestCurrent = s;
          trackedDiff = idx;
        }
      }
    } else {
      final songMap = _scoresBySong[entry.songId];
      if (songMap != null && songMap.isNotEmpty) {
        for (final pair in songMap.entries) {
          if (bestCurrent == null || pair.value > bestCurrent) {
            bestCurrent = pair.value;
            trackedDiff = pair.key;
          }
        }
      }
    }

    final minAchv = entry.initialAchievementFor(trackedDiff) ?? 0.0;
    final currentAchv = bestCurrent ?? minAchv;
    final remaining = target - currentAchv;
    final progress = remaining <= 0
        ? 1.0
        : (target <= minAchv
            ? 0.0
            : ((currentAchv - minAchv) / (target - minAchv)).clamp(0.0, 1.0));

    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Material(
        color: AppSurfaces.inset(context),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: () => _editEntry(entry),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      l10n.nextPlayInitialScore(minAchv.toStringAsFixed(4)),
                      style: AppTheme.number(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      l10n.nextPlayTargetScore(target.toStringAsFixed(4)),
                      style: AppTheme.number(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                SmoothLinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  allowWavy: true,
                  color: remaining <= 0 ? scheme.tertiary : scheme.primary,
                  backgroundColor:
                      scheme.surfaceContainerHighest.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      l10n.nextPlayCurrentScore(currentAchv.toStringAsFixed(4)),
                      style: AppTheme.number(
                        fontSize: 11.5,
                        color: scheme.onSurface,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      remaining <= 0
                          ? l10n.nextPlayTargetReached
                          : l10n.nextPlayRemainingScore(
                              remaining.toStringAsFixed(4),
                            ),
                      style: AppTheme.number(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color:
                            remaining <= 0 ? scheme.tertiary : scheme.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReorderProxyDecorator(
    Widget child,
    int index,
    Animation<double> animation,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = Curves.easeOutCubic.transform(animation.value);
        final scale = 1.0 + 0.02 * t;
        return Transform.scale(
          scale: scale,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius:
                  BorderRadius.circular(AppDesignTokens.radiusMedium),
              boxShadow: [
                BoxShadow(
                  color: scheme.shadow.withValues(alpha: 0.16 * t),
                  blurRadius: 18 * t,
                  offset: Offset(0, 6 * t),
                ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entries = _store.entries;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final mode = _store.modeForAccount(_store.activeAccountKey);
    final (scopeIcon, scopeLabel) = switch (mode) {
      NextPlayQueueMode.shared => (
          Icons.group_outlined,
          l10n.nextPlayScopeSharedShort,
        ),
      NextPlayQueueMode.isolated => (
          Icons.person_outline_rounded,
          l10n.nextPlayScopeIsolatedShort,
        ),
      NextPlayQueueMode.linked => (
          Icons.link_rounded,
          l10n.nextPlayScopeLinkedShort,
        ),
    };
    return BackgroundPageScaffold(
      title: context.l10n.featurePlayNext,
      actions: [
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Center(
            child: Tooltip(
              message: l10n.nextPlayScopeButtonTooltip,
              child: Material(
                color: mode == NextPlayQueueMode.shared
                    ? scheme.surfaceContainerHighest.withValues(alpha: 0.9)
                    : scheme.primaryContainer,
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  onTap: () => showNextPlayScopeSheet(context),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          scopeIcon,
                          size: 14,
                          color: mode == NextPlayQueueMode.shared
                              ? scheme.onSurfaceVariant
                              : scheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          scopeLabel,
                          style: AppTheme.font(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: mode == NextPlayQueueMode.shared
                                ? scheme.onSurfaceVariant
                                : scheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Center(
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.secondaryContainer,
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.queue_music_rounded,
                    size: 14,
                    color: scheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    context.l10n.flowP0Songs2(entries.length.toString()),
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
      child: entries.isEmpty
          ? EmptyState(
              icon: Icons.queue_music_rounded,
              message: context.l10n.flowNoSongsAddedYetUseAddTo,
            )
          : ListenableBuilder(
              listenable: ListSwipePreferences.instance,
              builder: (context, _) {
                final swipeEnabled = ListSwipePreferences.instance.enabled;
                return ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    8,
                    AppDesignTokens.gutter,
                    28,
                  ),
                  itemCount: entries.length,
                  buildDefaultDragHandles: false,
                  proxyDecorator: _buildReorderProxyDecorator,
                  onReorder: _store.reorder,
                  itemBuilder: (context, index) => _buildSongCard(
                    context,
                    entries[index],
                    index,
                    swipeEnabled: swipeEnabled,
                  ),
                );
              },
            ),
    );
  }

  Widget _buildSongCard(
    BuildContext context,
    NextPlayEntry entry,
    int index, {
    required bool swipeEnabled,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isUtage = entry.songId.length >= 6;
    final accentColor = isUtage
        ? AppColors.utageAccent(brightness: brightness)
        : (entry.difficultyIndices.isNotEmpty
            ? AppColors.difficultyForegroundByIndex(
                entry.difficultyIndices.first,
                brightness: brightness,
              )
            : scheme.outlineVariant);
    final coverBorderColor = entry.difficultyIndices.isNotEmpty
        ? accentColor.withValues(alpha: 0.72)
        : scheme.outlineVariant.withValues(alpha: 0.55);

    return Padding(
      key: ValueKey(entry.occurrenceId),
      padding: const EdgeInsets.only(bottom: 10),
      child: ReorderableDelayedDragStartListener(
        index: index,
        child: SwipeActionRow(
          dismissKey: ValueKey('next-play-swipe-${entry.occurrenceId}'),
          enabled: swipeEnabled,
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          cardColor: AppSurfaces.card(context),
          leftAction: SwipeRowAction.styled(
            context,
            styleKey: 'remove',
            icon: Icons.delete_outline_rounded,
            label: context.l10n.nextPlayRemoveFromQueue,
            onTrigger: () => _removeWithUndo(entry, index),
          ),
          rightAction: SwipeRowAction.styled(
            context,
            styleKey: 'favorite',
            icon: Icons.favorite_rounded,
            label: context.l10n.songSearchSwipeActionFavorite,
            onTrigger: () => _openBookmarkForEntry(entry),
          ),
          child: Material(
            color: AppSurfaces.card(context),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
              side: BorderSide(
                color: scheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SongInfoPage(songId: entry.songId),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 11, 6, 11),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: coverBorderColor,
                            width: 1.5,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8.5),
                          child: CoverUtil.buildCoverWidget(entry.songId, 60),
                        ),
                      ),
                      Positioned(
                        left: 3,
                        top: 3,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.68),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '#${index + 1}',
                            style: AppTheme.number(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            if ((entry.type != null &&
                                    entry.type!.isNotEmpty) ||
                                isUtage) ...[
                              SongTypeBadge(
                                songId: entry.songId,
                                type: entry.type ?? '',
                                fontSize: 9.5,
                              ),
                              const SizedBox(width: 6),
                            ],
                            Expanded(
                              child: MarqueeText(
                                text: entry.title,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14.5,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          entry.artist.isEmpty
                              ? context.l10n.flowUnknownArtist
                              : entry.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (entry.difficultyIndices.isNotEmpty)
                          Wrap(
                            spacing: 5,
                            runSpacing: 4,
                            children: entry.difficultyIndices
                                .map(
                                  (levelIndex) => ChartDifficultyBadge(
                                    levelIndex: levelIndex,
                                    songId: entry.songId,
                                    fontSize: 10,
                                  ),
                                )
                                .toList(),
                          )
                        else
                          AppBadge(
                            text: context.l10n.flowDifficultyNotSpecified,
                            background: scheme.surfaceContainerHighest
                                .withValues(alpha: 0.7),
                            foreground: scheme.onSurfaceVariant,
                            fontSize: 10,
                          ),
                        if (entry.targetAchievement != null)
                          _buildTargetProgress(context, entry),
                        if (entry.note.isNotEmpty) ...[
                          const SizedBox(height: 7),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: scheme.primaryContainer
                                  .withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.sticky_note_2_outlined,
                                  size: 13,
                                  color: scheme.primary,
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    entry.note,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 2),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: context.l10n.flowRemoveThisEntry,
                        visualDensity: VisualDensity.compact,
                        iconSize: 19,
                        icon: Icon(
                          Icons.close_rounded,
                          color: scheme.onSurfaceVariant,
                        ),
                        onPressed: () => _store.remove(entry.occurrenceId),
                      ),
                      IconButton(
                        tooltip: context.l10n.nextPlayEditEntry,
                        visualDensity: VisualDensity.compact,
                        iconSize: 18,
                        icon: Icon(
                          Icons.edit_outlined,
                          color: scheme.onSurfaceVariant,
                        ),
                        onPressed: () => _editEntry(entry),
                      ),
                      ReorderableDragStartListener(
                        index: index,
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            Icons.drag_indicator_rounded,
                            size: 20,
                            color:
                                scheme.onSurfaceVariant.withValues(alpha: 0.7),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ),
        ),
      ),
    );
  }
}
