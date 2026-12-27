import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constant/VersionListConstant.dart';
import '../../entity/DivingFish/Song.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../service/Library/SongSearchService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/ProgressUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../song_info/SongInfoPage.dart';
import 'SongSearchPage.dart';

enum _ArtistScoreState { notSynced, neverPlayed, hasScores }

enum _ArtistTypeFilter { all, st, dx, utage }

enum _ArtistSortMode { version, constant, achievement }

class _ArtistChartScore {
  final int levelIndex;
  final double achievement;
  final String rate;
  final String fc;

  const _ArtistChartScore({
    required this.levelIndex,
    required this.achievement,
    required this.rate,
    required this.fc,
  });
}

class _ArtistWork {
  final Song song;
  final bool isUtage;
  final String displayType;
  final double maxDs;
  final List<_ArtistChartScore> chartScores;
  final _ArtistChartScore? bestScore;

  const _ArtistWork({
    required this.song,
    required this.isUtage,
    required this.displayType,
    required this.maxDs,
    required this.chartScores,
    required this.bestScore,
  });
}

class _ArtistProfileData {
  final List<_ArtistWork> works;
  final int totalCharts;
  final int stCount;
  final int dxCount;
  final int utageCount;
  final _ArtistScoreState scoreState;
  final int playedSongs;
  final int playedCharts;
  final double avgAchievement;
  final double bestAchievement;
  final int sssPlusCount;
  final int sssCount;
  final int fcCount;
  final int apCount;

  const _ArtistProfileData({
    required this.works,
    required this.totalCharts,
    required this.stCount,
    required this.dxCount,
    required this.utageCount,
    required this.scoreState,
    required this.playedSongs,
    required this.playedCharts,
    required this.avgAchievement,
    required this.bestAchievement,
    required this.sssPlusCount,
    required this.sssCount,
    required this.fcCount,
    required this.apCount,
  });

  bool get hasMultipleTypes {
    var count = 0;
    if (stCount > 0) count++;
    if (dxCount > 0) count++;
    if (utageCount > 0) count++;
    return count > 1;
  }

  static Future<_ArtistProfileData> load(String rawName) async {
    final target = rawName.trim();
    final songs = await SongSearchService.loadAllSongs() ?? const <Song>[];
    final playData = await UserPlayDataManager().getCachedUserPlayData();

    final recordMap = <String, Map<String, dynamic>>{};
    var hasSyncedData = false;
    if (playData != null) {
      final rawRecords = playData['records'];
      if (rawRecords is List) {
        hasSyncedData = true;
        for (final entry in rawRecords) {
          if (entry is Map) {
            final map = entry is Map<String, dynamic>
                ? entry
                : Map<String, dynamic>.from(entry);
            final songId = map['song_id']?.toString() ?? '';
            final levelIndex = (map['level_index'] as num?)?.toInt();
            if (songId.isNotEmpty && levelIndex != null) {
              recordMap['${songId}_$levelIndex'] = map;
            }
          }
        }
      }
    }

    final works = <_ArtistWork>[];
    var totalCharts = 0;
    var stCount = 0;
    var dxCount = 0;
    var utageCount = 0;
    var playedSongs = 0;
    var playedCharts = 0;
    var achievementSum = 0.0;
    var bestAchievement = 0.0;
    var sssPlusCount = 0;
    var sssCount = 0;
    var fcCount = 0;
    var apCount = 0;

    for (var i = 0; i < songs.length; i++) {
      if (i % 120 == 0) await Future<void>.delayed(Duration.zero);
      final song = songs[i];
      // 按原始署名去首尾空白精确匹配，合作署名作为独立署名保留。
      if (song.basicInfo.artist.trim() != target) continue;

      final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type);
      final displayType =
          isUtage ? '宴' : StringUtil.formatSongType(song.type);
      if (isUtage) {
        utageCount++;
      } else if (displayType == 'DX') {
        dxCount++;
      } else {
        stCount++;
      }

      final chartCount = song.charts.length;
      totalCharts += chartCount;

      var maxDs = 0.0;
      if (!isUtage) {
        for (final d in song.ds) {
          if (d > maxDs) maxDs = d;
        }
      }

      final scores = <_ArtistChartScore>[];
      _ArtistChartScore? songBest;
      for (var idx = 0; idx < chartCount; idx++) {
        final record = recordMap['${song.id}_$idx'];
        if (record == null) continue;
        final ach =
            double.tryParse(record['achievements']?.toString() ?? '') ?? 0.0;
        final rate = (record['rate'] ?? '').toString().trim().toLowerCase();
        final fc = (record['fc'] ?? '').toString().trim().toLowerCase();
        final score = _ArtistChartScore(
          levelIndex: idx,
          achievement: ach,
          rate: rate,
          fc: fc,
        );
        scores.add(score);
        if (songBest == null || ach > songBest.achievement) {
          songBest = score;
        }

        playedCharts++;
        achievementSum += ach;
        if (ach > bestAchievement) bestAchievement = ach;
        if (ach >= 100.5) {
          sssPlusCount++;
        } else if (ach >= 100.0) {
          sssCount++;
        }
        if (fc == 'ap' || fc == 'app') {
          apCount++;
          fcCount++;
        } else if (fc == 'fc' || fc == 'fcp') {
          fcCount++;
        }
      }
      if (scores.isNotEmpty) playedSongs++;

      works.add(
        _ArtistWork(
          song: song,
          isUtage: isUtage,
          displayType: displayType,
          maxDs: maxDs,
          chartScores: scores,
          bestScore: songBest,
        ),
      );
    }

    final scoreState = !hasSyncedData
        ? _ArtistScoreState.notSynced
        : playedCharts == 0
            ? _ArtistScoreState.neverPlayed
            : _ArtistScoreState.hasScores;

    return _ArtistProfileData(
      works: works,
      totalCharts: totalCharts,
      stCount: stCount,
      dxCount: dxCount,
      utageCount: utageCount,
      scoreState: scoreState,
      playedSongs: playedSongs,
      playedCharts: playedCharts,
      avgAchievement: playedCharts > 0 ? achievementSum / playedCharts : 0.0,
      bestAchievement: bestAchievement,
      sssPlusCount: sssPlusCount,
      sssCount: sssCount,
      fcCount: fcCount,
      apCount: apCount,
    );
  }
}

/// 曲师资料页：按曲库 `basic_info.artist` 原始署名聚合作品，并在本机关联个人成绩统计。
/// 首版不包含人物介绍、头像、别名数据库或社区资料投稿。
class ArtistProfilePage extends StatefulWidget {
  const ArtistProfilePage({
    super.key,
    required this.name,
    this.searchOriginRoute,
  });

  final String name;
  final Route<dynamic>? searchOriginRoute;

  @override
  State<ArtistProfilePage> createState() => _ArtistProfilePageState();
}

class _ArtistProfilePageState extends State<ArtistProfilePage> {
  late Future<_ArtistProfileData> _loading =
      _ArtistProfileData.load(widget.name);
  _ArtistTypeFilter _typeFilter = _ArtistTypeFilter.all;
  _ArtistSortMode _sortMode = _ArtistSortMode.version;

  Future<void> _reload() async {
    final future = _ArtistProfileData.load(widget.name);
    setState(() => _loading = future);
    await future;
  }

  List<_ArtistWork> _filterAndSort(_ArtistProfileData data) {
    final filtered = data.works.where((w) {
      return switch (_typeFilter) {
        _ArtistTypeFilter.all => true,
        _ArtistTypeFilter.st => !w.isUtage && w.displayType == 'ST',
        _ArtistTypeFilter.dx => !w.isUtage && w.displayType == 'DX',
        _ArtistTypeFilter.utage => w.isUtage,
      };
    }).toList();

    final order = VersionListConstant.japaneseVersionOrderMap;
    filtered.sort((a, b) {
      switch (_sortMode) {
        case _ArtistSortMode.version:
          final byVersion = (order[b.song.basicInfo.from] ?? 0)
              .compareTo(order[a.song.basicInfo.from] ?? 0);
          if (byVersion != 0) return byVersion;
          final byTitle = a.song.title.compareTo(b.song.title);
          return byTitle != 0 ? byTitle : a.song.id.compareTo(b.song.id);
        case _ArtistSortMode.constant:
          final byDs = b.maxDs.compareTo(a.maxDs);
          if (byDs != 0) return byDs;
          return a.song.title.compareTo(b.song.title);
        case _ArtistSortMode.achievement:
          final ba = a.bestScore?.achievement ?? -1.0;
          final bb = b.bestScore?.achievement ?? -1.0;
          final byAch = bb.compareTo(ba);
          if (byAch != 0) return byAch;
          return a.song.title.compareTo(b.song.title);
      }
    });
    return filtered;
  }

  void _openSongSearch() {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SongSearchPage(
          initialFilter: SongSearchInitialFilter(artist: widget.name.trim()),
          originSearchRoute: widget.searchOriginRoute,
        ),
      ),
    );
  }

  void _copyArtistName() {
    Clipboard.setData(ClipboardData(text: widget.name.trim()));
    AppToast.show(context.l10n.flowCopiedToClipboard,
        tone: AppToastTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return BackgroundPageScaffold(
      title: l10n.artistProfile,
      actions: [
        IconButton(
          icon: const Icon(Icons.copy_rounded, size: 19),
          tooltip: l10n.artistCopyName,
          onPressed: _copyArtistName,
        ),
        IconButton(
          icon: const Icon(Icons.search_rounded, size: 20),
          tooltip: l10n.songFilterByArtist,
          onPressed: _openSongSearch,
        ),
      ],
      child: SafeArea(
        top: false,
        child: FutureBuilder<_ArtistProfileData>(
          future: _loading,
          builder: (ctx, snapshot) {
            final data = snapshot.data;
            final visible =
                data == null ? const <_ArtistWork>[] : _filterAndSort(data);
            return RefreshIndicator(
              onRefresh: _reload,
              child: CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDesignTokens.gutter,
                      6,
                      AppDesignTokens.gutter,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeroCard(ctx, data),
                          if (data != null) ...[
                            const SizedBox(height: AppDesignTokens.cardGap),
                            _buildScoreSummaryCard(ctx, data),
                            if (data.works.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(
                                    child: AppSectionHeader(
                                      title:
                                          '${l10n.artistWorks} · ${visible.length}',
                                      padding: const EdgeInsets.only(left: 4),
                                    ),
                                  ),
                                  _buildSortMenu(ctx, data),
                                ],
                              ),
                              const SizedBox(height: 8),
                              if (data.hasMultipleTypes) ...[
                                _buildTypeChoiceBar(ctx, data),
                                const SizedBox(height: 10),
                              ],
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (data == null && !snapshot.hasError)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter,
                        12,
                        AppDesignTokens.gutter,
                        24,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: ProgressListSkeleton(),
                      ),
                    )
                  else if (snapshot.hasError)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: EmptyState(
                          error: snapshot.error == null
                              ? null
                              : (snapshot.error is AppError
                                  ? snapshot.error as AppError
                                  : AppErrorMapper.from(
                                      snapshot.error!,
                                      stack: snapshot.stackTrace,
                                      stage: '加载曲师资料',
                                    )),
                          actionLabel: l10n.flowRetry,
                          onAction: _reload,
                        ),
                      ),
                    )
                  else if (visible.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                        child: EmptyState(
                          icon: Icons.music_note_outlined,
                          title: l10n.flowNoSongData,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter,
                        0,
                        AppDesignTokens.gutter,
                        24,
                      ),
                      sliver: SliverList.builder(
                        itemCount: visible.length,
                        itemBuilder: (itemCtx, i) =>
                            _buildWorkCard(itemCtx, visible[i]),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context, _ArtistProfileData? data) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(
                  Icons.album_outlined,
                  size: 24,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SelectableText(
                  widget.name.trim(),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
          if (data != null) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    Expanded(
                      child: StatTile(
                        label: l10n.artistWorks,
                        value: '${data.works.length}',
                        valueColor: scheme.primary,
                        valueSize: 19,
                        centered: true,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      indent: 6,
                      endIndent: 6,
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                    Expanded(
                      child: StatTile(
                        label: l10n.artistCharts,
                        value: '${data.totalCharts}',
                        valueSize: 19,
                        centered: true,
                      ),
                    ),
                    VerticalDivider(
                      width: 1,
                      indent: 6,
                      endIndent: 6,
                      color: scheme.outlineVariant.withValues(alpha: 0.45),
                    ),
                    Expanded(
                      child: StatTile(
                        label: l10n.artistPlayedCharts,
                        value: data.scoreState == _ArtistScoreState.notSynced
                            ? '—'
                            : '${data.playedCharts}',
                        valueSize: 19,
                        centered: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (data.hasMultipleTypes) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (data.stCount > 0)
                    AppBadge(
                      text: 'ST · ${data.stCount}',
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  if (data.dxCount > 0)
                    AppBadge(
                      text: 'DX · ${data.dxCount}',
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  if (data.utageCount > 0)
                    AppBadge(
                      text: '宴 · ${data.utageCount}',
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildScoreSummaryCard(
    BuildContext context,
    _ArtistProfileData data,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    if (data.scoreState == _ArtistScoreState.notSynced) {
      return AppCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Icon(
                Icons.cloud_off_outlined,
                size: 19,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.artistScoreNotSyncedTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    l10n.artistScoreNotSyncedHint,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (data.scoreState == _ArtistScoreState.neverPlayed) {
      return AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.artistScoreSectionTitle,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            SmoothLinearProgressIndicator(
              value: 0,
              minHeight: 7,
              color: scheme.primary,
              backgroundColor: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
            ),
            const SizedBox(height: 10),
            Text(
              l10n.artistScoreNeverPlayedTitle,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              l10n.artistScoreNeverPlayedHint(
                '${data.works.length}',
                '${data.totalCharts}',
              ),
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    final ratio = data.totalCharts <= 0
        ? 0.0
        : (data.playedCharts / data.totalCharts).clamp(0.0, 1.0);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.artistScoreSectionTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                '${(ratio * 100).toStringAsFixed(0)}%',
                style: AppTheme.number(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            l10n.artistPlayedProgressLabel(
              '${data.playedSongs}',
              '${data.works.length}',
              '${data.playedCharts}',
              '${data.totalCharts}',
            ),
            style: AppTheme.number(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          SmoothLinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            color: scheme.primary,
            backgroundColor: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatTile(
                  label: l10n.artistAvgAchievement,
                  value: '${data.avgAchievement.toStringAsFixed(4)}%',
                  valueSize: 15,
                  centered: true,
                ),
              ),
              Expanded(
                child: StatTile(
                  label: l10n.artistBestAchievement,
                  value: '${data.bestAchievement.toStringAsFixed(4)}%',
                  valueColor: scheme.primary,
                  valueSize: 15,
                  centered: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius:
                  BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            child: Row(
              children: [
                Expanded(
                  child: StatTile(
                    label: 'SSS+',
                    value: '${data.sssPlusCount}',
                    valueSize: 16,
                    centered: true,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: 'SSS',
                    value: '${data.sssCount}',
                    valueSize: 16,
                    centered: true,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: 'FC+',
                    value: '${data.fcCount}',
                    valueSize: 16,
                    centered: true,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: 'AP+',
                    value: '${data.apCount}',
                    valueSize: 16,
                    centered: true,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypeChoiceBar(BuildContext context, _ArtistProfileData data) {
    final l10n = context.l10n;
    final choices = <_ArtistTypeFilter>[
      _ArtistTypeFilter.all,
      if (data.stCount > 0) _ArtistTypeFilter.st,
      if (data.dxCount > 0) _ArtistTypeFilter.dx,
      if (data.utageCount > 0) _ArtistTypeFilter.utage,
    ];
    return AnimatedChoiceBar<_ArtistTypeFilter>(
      compact: true,
      values: choices,
      value: choices.contains(_typeFilter) ? _typeFilter : _ArtistTypeFilter.all,
      label: (t) => switch (t) {
        _ArtistTypeFilter.all => '${l10n.artistFilterAllTypes} · ${data.works.length}',
        _ArtistTypeFilter.st => 'ST · ${data.stCount}',
        _ArtistTypeFilter.dx => 'DX · ${data.dxCount}',
        _ArtistTypeFilter.utage => '宴 · ${data.utageCount}',
      },
      onChanged: (next) => setState(() => _typeFilter = next),
    );
  }

  Widget _buildSortMenu(BuildContext context, _ArtistProfileData data) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final modes = <_ArtistSortMode>[
      _ArtistSortMode.version,
      _ArtistSortMode.constant,
      if (data.scoreState == _ArtistScoreState.hasScores)
        _ArtistSortMode.achievement,
    ];
    final active = modes.contains(_sortMode) ? _sortMode : _ArtistSortMode.version;

    String labelOf(_ArtistSortMode m) => switch (m) {
          _ArtistSortMode.version => l10n.artistSortVersion,
          _ArtistSortMode.constant => l10n.artistSortConstant,
          _ArtistSortMode.achievement => l10n.artistSortAchievement,
        };

    return PopupMenuButton<_ArtistSortMode>(
      onSelected: (next) {
        if (next != _sortMode) setState(() => _sortMode = next);
      },
      itemBuilder: (_) => [
        for (final m in modes)
          PopupMenuItem(
            value: m,
            child: Text(labelOf(m)),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppSurfaces.track(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sort_rounded, size: 14, color: scheme.onSurfaceVariant),
            const SizedBox(width: 4),
            Text(
              labelOf(active),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWorkCard(BuildContext context, _ArtistWork work) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final song = work.song;
    final versionLabel = song.basicInfo.from.trim().isEmpty
        ? ''
        : StringUtil.formatVersion2WithFlag(
            song.basicInfo.from,
            song.isExtra,
          );
    final best = work.bestScore;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: PressScale(
        scale: 0.985,
        child: Material(
          color: AppSurfaces.card(context),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            side: BorderSide(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SongInfoPage(
                  songId: song.id,
                  searchOriginRoute: widget.searchOriginRoute,
                  showReturnToOriginSearch: widget.searchOriginRoute != null,
                ),
              ),
            ),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: CoverUtil.buildCoverWidget(song.id, 52),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MarqueeText(
                              text: song.title,
                              style: theme.textTheme.titleSmall!.copyWith(
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Wrap(
                              spacing: 5,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                SongTypeBadge(
                                    songId: song.id, type: song.type),
                                if (versionLabel.isNotEmpty)
                                  AppBadge(
                                    text: versionLabel,
                                    background: AppSurfaces.inset(context),
                                    foreground: scheme.onSurfaceVariant,
                                    numeric: false,
                                    fontSize: 10.5,
                                  ),
                              ],
                            ),
                            if (!work.isUtage && song.ds.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              ChartConstantBadges(
                                constants: song.ds,
                                isUtage: false,
                              ),
                            ],
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  if (best != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                      ),
                      child: Row(
                        children: [
                          Text(
                            l10n.artistSongPlayedRatio(
                              '${work.chartScores.length}',
                              '${song.charts.length}',
                            ),
                            style: AppTheme.number(
                              fontSize: 11,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          const Spacer(),
                          ChartDifficultyBadge(
                            songId: song.id,
                            levelIndex: best.levelIndex,
                            label: ChartDifficulty.labelOf(
                              best.levelIndex,
                              isUtage: work.isUtage,
                            ),
                          ),
                          if (best.rate.isNotEmpty || best.achievement > 0) ...[
                            const SizedBox(width: 5),
                            RankBadge(
                              rank: StringUtil.formatRate(
                                best.rate.isNotEmpty
                                    ? best.rate
                                    : StringUtil.rateCodeFromAchievement(
                                        best.achievement,
                                      ),
                              ),
                            ),
                          ],
                          const SizedBox(width: 5),
                          Text(
                            '${best.achievement.toStringAsFixed(4)}%',
                            style: AppTheme.number(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (best.fc.isNotEmpty) ...[
                            const SizedBox(width: 5),
                            ComboBadge(text: StringUtil.formatFC(best.fc)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
