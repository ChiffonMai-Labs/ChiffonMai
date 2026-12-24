import 'package:flutter/material.dart';

import '../../constant/VersionListConstant.dart';
import '../../entity/DivingFish/Song.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Library/SongSearchService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CharterCatalog.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/CharterWidgets.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/ProgressUi.dart';
import '../song_info/SongInfoPage.dart';
import 'SongSearchPage.dart';

typedef _Work = ({Song song, int index, CharterCredit credit});

enum _WorkScope { all, solo, collaboration }

/// 只统计曲库中确有署名的谱面。同一署名可能在不同歌曲中对应不同成员。
class _Works {
  final all = <_Work>[];
  final signatures = <String, List<_Work>>{};
  final partners = <String, int>{};
  int collaborations = 0;

  static Future<_Works> load(String name) async {
    final data = _Works();
    final catalog = CharterCatalog.current;
    final songs = await SongSearchService.loadAllSongs() ?? const <Song>[];
    for (final (i, song) in songs.indexed) {
      if (i % 120 == 0) await Future<void>.delayed(Duration.zero);
      for (var index = 0; index < song.charts.length; index++) {
        if (!catalog.authors(song, index).contains(name)) continue;
        final credit = catalog.chartCredit(song, index);
        data.all.add((song: song, index: index, credit: credit));
        if (credit.names.length > 1) data.collaborations++;
        for (final other in credit.names) {
          if (other != name) {
            data.partners[other] = (data.partners[other] ?? 0) + 1;
          }
        }
      }
    }
    final order = VersionListConstant.japaneseVersionOrderMap;
    data.all.sort((a, b) {
      final byVersion = (order[b.song.basicInfo.from] ?? 0)
          .compareTo(order[a.song.basicInfo.from] ?? 0);
      if (byVersion != 0) return byVersion;
      final byTitle = a.song.title.compareTo(b.song.title);
      return byTitle != 0 ? byTitle : b.index.compareTo(a.index);
    });
    for (final work in data.all) {
      (data.signatures[work.credit.raw] ??= []).add(work);
    }
    return data;
  }
}

class CharterProfilePage extends StatefulWidget {
  const CharterProfilePage({
    super.key,
    required this.name,
    this.searchOriginRoute,
  });
  final String name;
  final Route<dynamic>? searchOriginRoute;

  @override
  State<CharterProfilePage> createState() => _CharterProfilePageState();
}

class _CharterProfilePageState extends State<CharterProfilePage> {
  late final _loading = _Works.load(widget.name);
  String? _signature;
  _WorkScope _scope = _WorkScope.all;

  Future<void> _chooseSignature(_Works data) async {
    final signatures = data.signatures.keys.toList();
    final chosen = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final scheme = theme.colorScheme;
        final l = ctx.l10n;
        return SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(ctx).height * .68,
            child: Column(
              children: [
                AppSectionHeader(
                  title: l.charterHistory,
                  subtitle: l.charterHistoryHint,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: signatures.length + 1,
                    itemBuilder: (_, i) {
                      final raw = i == 0 ? null : signatures[i - 1];
                      final works =
                          raw == null ? data.all : data.signatures[raw]!;
                      final versions = works
                          .where((w) => w.song.basicInfo.from.trim().isNotEmpty)
                          .map((w) => StringUtil.formatVersion2WithFlag(
                                w.song.basicInfo.from,
                                w.song.isExtra,
                              ))
                          .where((v) => v.isNotEmpty)
                          .toSet();
                      final selected = raw == _signature;
                      final subtitle = raw == null || versions.isEmpty
                          ? null
                          : versions.length == 1
                              ? versions.first
                              : '${versions.last} – ${versions.first}';
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: selected
                              ? scheme.primaryContainer.withValues(alpha: 0.36)
                              : AppSurfaces.card(ctx),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                                AppDesignTokens.radiusMedium),
                            side: BorderSide(
                              color: selected
                                  ? scheme.primary.withValues(alpha: 0.35)
                                  : scheme.outlineVariant
                                      .withValues(alpha: 0.4),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => Navigator.pop(ctx, raw ?? ''),
                            splashFactory: NoSplash.splashFactory,
                            highlightColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          raw ?? l.flowAll,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                            color: selected
                                                ? scheme.primary
                                                : scheme.onSurface,
                                          ),
                                        ),
                                        if (subtitle != null) ...[
                                          const SizedBox(height: 2),
                                          Text(
                                            subtitle,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              color: scheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  if (selected) ...[
                                    Icon(
                                      Icons.check_rounded,
                                      size: 18,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? scheme.primaryContainer
                                          : AppSurfaces.inset(ctx),
                                      borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusPill),
                                    ),
                                    child: Text(
                                      '${works.length}',
                                      style: AppTheme.number(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: selected
                                            ? scheme.onPrimaryContainer
                                            : scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted || chosen == null) return;
    setState(() {
      _signature = chosen.isEmpty ? null : chosen;
      _scope = _WorkScope.all;
    });
  }

  Widget _buildHeroCard(
    BuildContext context,
    CharterProfile? profile,
    _Works? data,
  ) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hasLabels = profile != null &&
        (profile.aliases.isNotEmpty ||
            profile.nicknames.isNotEmpty ||
            profile.keywords.isNotEmpty);
    final soloCount = data == null ? 0 : data.all.length - data.collaborations;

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
                  Icons.edit_note_rounded,
                  size: 24,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  widget.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (profile != null) ...[
                const SizedBox(width: 8),
                AppBadge(
                  text: '#${profile.id}',
                  background: AppSurfaces.inset(context),
                  foreground: scheme.onSurfaceVariant,
                ),
              ],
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
                        label: l.charterWorks,
                        value: '${data.all.length}',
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
                        label: l.charterSolo,
                        value: '$soloCount',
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
                        label: l.charterCollaboration,
                        value: '${data.collaborations}',
                        valueSize: 19,
                        centered: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (hasLabels) ...[
            const SizedBox(height: 12),
            CharterLabels(profile, inProfile: true),
          ],
        ],
      ),
    );
  }

  Widget _buildPartnerPill(BuildContext context, MapEntry<String, int> item) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.96,
      child: Material(
        color: AppSurfaces.inset(context),
        shape: StadiumBorder(
          side: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openCharterProfile(
            context,
            item.key,
            searchOriginRoute: widget.searchOriginRoute,
          ),
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.key,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                  decoration: BoxDecoration(
                    color: AppSurfaces.card(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Text(
                    '${item.value}',
                    style: AppTheme.number(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWorkCard(BuildContext context, _Work work) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l = context.l10n;
    final song = work.song;
    final index = work.index;
    final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type);
    final baseDiffLabel = ChartDifficulty.labelOf(index, isUtage: isUtage);
    final double? ds =
        (!isUtage && index < song.ds.length && song.ds[index] > 0)
            ? song.ds[index]
            : null;
    final fallbackLevel =
        index < song.level.length && song.level[index].trim().isNotEmpty
            ? song.level[index].trim()
            : null;
    final diffBadgeLabel = ds != null
        ? '$baseDiffLabel ${ds.toStringAsFixed(1)}'
        : fallbackLevel != null
            ? '$baseDiffLabel $fallbackLevel'
            : baseDiffLabel;
    final hasOtherCredit = work.credit.raw != widget.name;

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
                  initialLevelIndex: index,
                  searchOriginRoute: widget.searchOriginRoute,
                  showReturnToOriginSearch: widget.searchOriginRoute != null,
                ),
              ),
            ),
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 8, 10),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: CoverUtil.buildCoverWidget(song.id, 50),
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
                            SongTypeBadge(songId: song.id, type: song.type),
                            ChartDifficultyBadge(
                              songId: song.id,
                              levelIndex: index,
                              label: diffBadgeLabel,
                            ),
                            if (hasOtherCredit)
                              Container(
                                constraints:
                                    const BoxConstraints(maxWidth: 168),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppSurfaces.inset(context),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusPill),
                                ),
                                child: Text(
                                  work.credit.raw,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w500,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Tooltip(
                    message: l.charterSources,
                    child: Material(
                      color: AppSurfaces.inset(context),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => showCharterCredit(
                          context,
                          work.credit,
                          current: widget.name,
                          searchOriginRoute: widget.searchOriginRoute,
                        ),
                        splashFactory: NoSplash.splashFactory,
                        highlightColor: Colors.transparent,
                        hoverColor: Colors.transparent,
                        child: SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final profile = CharterCatalog.current.profile(widget.name);
    return BackgroundPageScaffold(
      title: l.charterProfile,
      actions: [
        IconButton(
          icon: const Icon(Icons.search_rounded, size: 20),
          tooltip: l.songFilterByCharter,
          onPressed: () {
            FocusManager.instance.primaryFocus?.unfocus();
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SongSearchPage(
                  initialFilter: SongSearchInitialFilter(charter: widget.name),
                  originSearchRoute: widget.searchOriginRoute,
                ),
              ),
            );
          },
        ),
        IconButton(
          icon: const Icon(Icons.how_to_vote_outlined, size: 20),
          tooltip: l.charterContribute,
          onPressed: () => openCharterProposals(context),
        ),
      ],
      child: SafeArea(
        top: false,
        child: FutureBuilder<_Works>(
          future: _loading,
          builder: (ctx, snapshot) {
            final data = snapshot.data;
            final partners = data?.partners.entries.toList()
              ?..sort((a, b) => b.value.compareTo(a.value));
            final works =
                data?.signatures[_signature] ?? data?.all ?? const <_Work>[];
            final visible = _scope == _WorkScope.all
                ? works
                : works
                    .where((w) =>
                        (w.credit.names.length > 1) ==
                        (_scope == _WorkScope.collaboration))
                    .toList();
            final soloCount =
                data == null ? 0 : data.all.length - data.collaborations;
            final partnerPreview = partners == null || partners.isEmpty
                ? null
                : partners.take(4).map((e) => e.key).join('、') +
                    (partners.length > 4 ? '…' : '');

            return CustomScrollView(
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
                        _buildHeroCard(context, profile, data),
                        if (data != null && data.all.isNotEmpty) ...[
                          if (partners != null && partners.isNotEmpty) ...[
                            const SizedBox(height: AppDesignTokens.cardGap),
                            CollapsibleCard(
                              title:
                                  '${l.charterPartners} · ${partners.length}',
                              subtitle: partnerPreview,
                              child: Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final item in partners)
                                    _buildPartnerPill(context, item),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: AppDesignTokens.cardGap),
                          AppCard(
                            padding: EdgeInsets.zero,
                            onTap: () => _chooseSignature(data),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(14, 12, 10, 12),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: AppSurfaces.inset(context),
                                      borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusSmall),
                                    ),
                                    child: Icon(
                                      Icons.history_edu_rounded,
                                      size: 19,
                                      color: scheme.primary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${l.charterHistory} · ${data.signatures.length}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _signature ?? l.charterHistoryHint,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: _signature != null
                                                ? scheme.primary
                                                : scheme.onSurfaceVariant,
                                            fontWeight: _signature != null
                                                ? FontWeight.w600
                                                : null,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (_signature != null)
                                    IconButton(
                                      icon: const Icon(Icons.close_rounded,
                                          size: 18),
                                      visualDensity: VisualDensity.compact,
                                      tooltip: l.flowClearSelection,
                                      onPressed: () =>
                                          setState(() => _signature = null),
                                    ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 20,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AppSectionHeader(
                            title: '${l.charterWorks} · ${visible.length}',
                            padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                          ),
                          if (_signature == null) ...[
                            AnimatedChoiceBar<_WorkScope>(
                              compact: true,
                              values: _WorkScope.values,
                              value: _scope,
                              label: (mode) => switch (mode) {
                                _WorkScope.all =>
                                  '${l.flowAll} · ${data.all.length}',
                                _WorkScope.solo =>
                                  '${l.charterSolo} · $soloCount',
                                _WorkScope.collaboration =>
                                  '${l.charterCollaboration} · ${data.collaborations}',
                              },
                              onChanged: (mode) =>
                                  setState(() => _scope = mode),
                            ),
                            const SizedBox(height: 10),
                          ],
                        ],
                      ],
                    ),
                  ),
                ),
                if (data == null && !snapshot.hasError)
                  const SliverPadding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppDesignTokens.gutter,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: ProgressListSkeleton(),
                    ),
                  )
                else if (visible.isEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      child: EmptyState(
                        icon: Icons.music_note_outlined,
                        title: l.flowNoSongData,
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
                      itemBuilder: (ctx, i) => _buildWorkCard(ctx, visible[i]),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
