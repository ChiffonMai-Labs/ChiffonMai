import 'package:flutter/material.dart';

import '../../entity/DivingFish/Song.dart';
import '../../entity/Favorite/FavoriteFolder.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../service/AWMC/CabinetSection.dart';
import '../../service/Favorite/FavoriteFolderService.dart';
import '../../service/Library/SongSearchService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTaskActivity.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CoverUtil.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/NoRipple.dart';
import '../KaleidXScope/KaleidXScopeGatePage.dart';
import '../song_info/SongInfoPage.dart';
import 'AwmcComparisonPage.dart';
import 'AwmcUi.dart';

export '../../service/AWMC/CabinetSection.dart';

/// 机台个人数据各分区的语义图标映射，顶栏入口、分类胶囊和空状态共用。
extension CabinetSectionUi on CabinetSection {
  IconData get icon => switch (this) {
        CabinetSection.gates => Icons.door_front_door_outlined,
        CabinetSection.friends => Icons.people_outline_rounded,
        CabinetSection.favoriteRivals => Icons.star_outline_rounded,
        CabinetSection.favoriteSongs => Icons.library_music_outlined,
        CabinetSection.ratingSongs => Icons.trending_up_rounded,
        CabinetSection.selectSongs => Icons.auto_awesome_outlined,
        CabinetSection.cards => Icons.style_outlined,
        CabinetSection.tickets => Icons.confirmation_number_outlined,
      };
}

class CabinetDataAction extends StatelessWidget {
  const CabinetDataAction(this.section, {super.key});
  final CabinetSection section;
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: section.label(context.l10n),
        icon: Icon(section.icon, size: 20),
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => AwmcPersonalPage(initial: section)));
        },
      );
}

class AwmcPersonalPage extends StatefulWidget {
  const AwmcPersonalPage({super.key, this.initial = CabinetSection.gates});
  final CabinetSection initial;
  @override
  State<AwmcPersonalPage> createState() => _AwmcPersonalPageState();
}

typedef _Snapshot = ({List<Map> rows, DateTime time, bool direct});

class _AwmcPersonalPageState extends State<AwmcPersonalPage> {
  late CabinetSection _section = widget.initial;
  final _data = <CabinetSection, _Snapshot>{};
  Map<String, Song> _songs = {};
  bool _busy = true;
  String? _error;
  int _revision = AwmcQuickIdentityStore.revision;
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    _load();
    if (_section.songs) _loadSongs();
    AwmcQuickIdentityStore.changes.addListener(_identityChanged);
  }

  @override
  void dispose() {
    AwmcQuickIdentityStore.changes.removeListener(_identityChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _identityChanged() {
    if (!mounted || _revision == AwmcQuickIdentityStore.revision) return;
    setState(() {
      _revision = AwmcQuickIdentityStore.revision;
      _busy = true;
      _data.clear();
      _error = context.l10n.fullSyncChanged;
    });
    _load();
  }

  bool _songsRequested = false;

  Future<void> _loadSongs() async {
    if (_songsRequested) return;
    _songsRequested = true;
    try {
      final songs = await SongSearchService.loadAllSongs();
      if (mounted && songs != null) {
        setState(() {
          _songs = {
            for (final song in songs)
              if (!song.isExtra) song.id: song
          };
        });
      }
    } catch (_) {
      // 曲库不可用时保留机台返回的曲名和编号。
    }
  }

  Future<void> _load() async {
    final revision = _revision;
    final loaded = <CabinetSection, _Snapshot>{};
    for (final section in CabinetSection.values) {
      final value = await AwmcCabinetData.loadPersonal(section);
      if (!mounted || revision != _revision) return;
      if (value == null || !section.validRows(value.data)) continue;
      loaded[section] = (
        rows: (value.data as List).cast<Map>(),
        time: DateTime.fromMillisecondsSinceEpoch(value.updatedAtMs),
        direct: false
      );
    }
    setState(() {
      if (_revision == AwmcQuickIdentityStore.revision) _data.addAll(loaded);
      _busy = false;
    });
  }

  bool _current() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    if (_revision == AwmcQuickIdentityStore.revision) return true;
    _identityChanged();
    return false;
  }

  Future<void> _query() async {
    final revision = _revision;
    final section = _section;
    if (_busy || section.path == null || !_current()) return;
    final l = context.l10n;
    final finish = AppTaskActivity.begin();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final status = await AwmcApiService.personalStatus(section);
      if (revision != _revision || !_current()) return;
      final probe = status.businessData;
      if (!status.ok || probe is! Map || probe['available'] != true) {
        setState(() => _error =
            status.maintenance ? status.displayMessage : l.communityOffline);
        return;
      }
      final qr = await AwmcUi.askQrcode(context,
          title: section.label(l),
          body: '${l.communityNotice}\n\n${l.flowQrPrivateNotice}');
      if (qr == null || revision != _revision || !_current()) return;
      final response = await AwmcApiService.readPersonal(section, qr);
      try {
        await AwmcAuditLog.record(response);
      } catch (_) {
        // 审计日志异常不丢弃查询结果。
      }
      if (revision != _revision || !_current()) return;
      final data = response.businessData;
      final rows = data is Map ? data['rows'] : null;
      if (!response.ok || !section.validRows(rows)) {
        setState(() => _error = switch (response.httpStatus) {
              200 || 422 => l.communityEmpty,
              0 || 410 || 504 => l.communityFailed,
              _ => response.displayMessage,
            });
        return;
      }
      // 单项响应不一定包含身份，只显示在当前页面，不替换已绑定账号的缓存。
      setState(() => _data[section] = (
            rows: (rows as List).cast<Map>(),
            time: DateTime.now(),
            direct: true
          ));
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(() => _error = l.communityFailed);
      }
    } finally {
      finish();
      if (mounted && revision == _revision) setState(() => _busy = false);
    }
  }

  Future<void> _copy(int level) async {
    final revision = _revision;
    if (_busy || !_current()) return;
    final l = context.l10n;
    final charts = <FavoriteChart>[];
    for (final row in _data[CabinetSection.favoriteSongs]!.rows) {
      final song = _songs['${row['musicId']}'];
      if (song == null ||
          ChartDifficulty.isUtageSong(song.id, type: song.type) ||
          level >= song.level.length ||
          level >= song.ds.length) continue;
      charts.add(FavoriteChart(
          songId: song.id,
          levelIndex: level,
          songTitle: song.title,
          songType: song.type,
          ds: song.ds[level],
          level: song.level[level]));
    }
    if (charts.isEmpty) {
      AppToast.show(l.featureNoMatchingSongs);
      return;
    }
    setState(() => _busy = true);
    try {
      final stats = await FavoriteFolderService().importFolders([
        FavoriteFolder(name: l.cabinetDataFavorites, charts: charts),
      ]);
      if (mounted) {
        AppToast.show('${l.cabinetDataCopied} · ${stats.chartsAdded}');
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(l.featureOperationFailed, tone: AppToastTone.warning);
      }
    } finally {
      if (mounted && revision == _revision) setState(() => _busy = false);
    }
  }

  Future<void> _showCopyDifficultySheet() async {
    if (_busy || _songs.isEmpty || !_current()) return;
    final l = context.l10n;
    final selected = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.gutter, 0, AppDesignTokens.gutter, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l.cabinetDataCopy,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                for (int i = 0; i <= ChartDifficulty.reMaster; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  NoRipple(
                    child: PressScale(
                      scale: 0.98,
                      child: Material(
                        color: AppSurfaces.inset(ctx),
                        clipBehavior: Clip.antiAlias,
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMedium),
                        child: InkWell(
                          splashFactory: NoSplash.splashFactory,
                          highlightColor: Colors.transparent,
                          onTap: () => Navigator.pop(ctx, i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                ChartDifficultyBadge(
                                  levelIndex: i,
                                  songId: '0',
                                  fontSize: 11,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    ChartDifficulty.labelOf(i),
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (selected != null && mounted) {
      await _copy(selected);
    }
  }

  Widget _buildCategoryStrip(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDesignTokens.gutter,
        vertical: 6,
      ),
      child: Row(
        children: [
          for (final (i, section) in CabinetSection.values.indexed) ...[
            if (i > 0) const SizedBox(width: 8),
            Builder(builder: (context) {
              final selected = section == _section;
              final count = _data[section]?.rows.length;
              final fg =
                  selected ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
              return NoRipple(
                child: PressScale(
                  scale: 0.96,
                  child: Semantics(
                    button: true,
                    selected: selected,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _busy
                          ? null
                          : () {
                              if (section == _section) return;
                              if (section.songs) _loadSongs();
                              if (_scroll.hasClients) _scroll.jumpTo(0);
                              setState(() {
                                _section = section;
                                _error = null;
                              });
                            },
                      child: AnimatedContainer(
                        duration: duration,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected
                              ? scheme.primaryContainer
                              : AppSurfaces.card(context),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(section.icon, size: 15, color: fg),
                            const SizedBox(width: 6),
                            Text(
                              section.label(l),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w600,
                                color: fg,
                              ),
                            ),
                            if (count != null && count > 0) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? scheme.onPrimaryContainer
                                          .withValues(alpha: 0.14)
                                      : AppSurfaces.inset(context),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  '$count',
                                  style: AppTheme.number(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: fg,
                                  ),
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
            }),
          ],
        ],
      ),
    );
  }

  Widget _row(Map row, Set<int> overlap) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final brightness = theme.brightness;

    if (_section.contacts) {
      final id = row['rivalId'] as int;
      final name = row['name']?.toString() ??
          '••••${(id % 10000).toString().padLeft(4, '0')}';
      final isFavorite = row['favorite'] == true;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: _busy
              ? null
              : () {
                  if (!_current()) return;
                  FocusManager.instance.primaryFocus?.unfocus();
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              AwmcComparisonPage(rivalId: id, name: name)));
                },
          child: Row(
            children: [
              AwmcIconBadge(
                icon: isFavorite
                    ? Icons.star_rounded
                    : Icons.person_outline_rounded,
                color: isFavorite
                    ? AppColors.warningOrange(brightness)
                    : scheme.primary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (row['points'] != null) ...[
                      const SizedBox(height: 3),
                      Text(
                        '${l.cabinetPoints} · ${row['points']}',
                        style: AppTheme.number(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.compare_arrows_rounded,
                        size: 14, color: scheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      l.flowCompare,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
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

    if (_section.songs) {
      final id = '${row['musicId']}';
      final song = _songs[id];
      final level = row['level'] as int?;
      final index = level == null ? null : ChartDifficulty.fromAwmcLevel(level);
      final isBoth = overlap.contains(row['musicId']);
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          onTap: song == null || _busy
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => SongInfoPage(
                          songId: id,
                          initialLevelIndex:
                              index != null && index < song.level.length
                                  ? index
                                  : null))),
          child: Row(
            children: [
              ClipRRect(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: CoverUtil.buildCoverWidget(id, 46),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song?.title ?? row['name']?.toString() ?? '#$id',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (song != null)
                          SongTypeBadge(songId: id, type: song.type),
                        if (index != null)
                          ChartDifficultyBadge(
                            levelIndex: index,
                            songId: id,
                            label: ChartDifficulty.labelOf(index,
                                isUtage: ChartDifficulty.isUtageSong(id,
                                    type: song?.type)),
                          ),
                        if (isBoth)
                          AppBadge(
                            text: l.cabinetDataBoth,
                            background:
                                scheme.primary.withValues(alpha: 0.14),
                            foreground: scheme.primary,
                            numeric: false,
                            fontSize: 10.5,
                          ),
                        AppBadge(
                          text: '#$id',
                          background: AppSurfaces.inset(context),
                          foreground: scheme.onSurfaceVariant,
                          fontSize: 10.5,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (song != null) ...[
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    size: 18, color: scheme.onSurfaceVariant),
              ],
            ],
          ),
        ),
      );
    }

    final gate = _section == CabinetSection.gates
        ? AwmcCabinetData.resolveKaleidxScopeKey(row['gateId'])
        : null;
    final cleared = row['cleared'];
    final info = [
      if (row['progress'] != null)
        '${l.cabinetDataProgress} ${row['progress']}',
      if (row['status'] != null) '${l.cabinetDataStatus} ${row['status']}',
      if (row['expires'] != null) '${l.cabinetDataExpires} ${row['expires']}',
      if (row['name'] != null && row['id'] != null) '#${row['id']}',
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: gate == null || _busy
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => KaleidXScopeGatePage(
                        color: gate.gateColor, title: gate.gateTitle))),
        child: Row(
          children: [
            if (gate?.assetPath != null)
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.asset(
                  gate!.assetPath!,
                  fit: BoxFit.contain,
                ),
              )
            else
              AwmcIconBadge(icon: _section.icon, size: 46, iconSize: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    gate?.gateTitle ??
                        row['name']?.toString() ??
                        '#${row['gateId'] ?? row['id']}',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (cleared is bool ||
                      row['count'] != null ||
                      info.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (cleared is bool)
                          AwmcStatusPill(
                            label: cleared
                                ? l.cabinetDataCleared
                                : l.cabinetDataNotCleared,
                            positive: cleared,
                          ),
                        if (row['count'] != null)
                          AppBadge(
                            text: '${l.cabinetDataCount} ${row['count']}',
                            background: AppSurfaces.inset(context),
                            foreground: scheme.onSurface,
                            numeric: true,
                            fontSize: 11,
                          ),
                        if (info.isNotEmpty)
                          Text(
                            info.join(' · '),
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (gate != null) ...[
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded,
                  size: 18, color: scheme.onSurfaceVariant),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final snapshot = _data[_section];
    final rows = snapshot?.rows ?? const <Map>[];
    final other = switch (_section) {
      CabinetSection.ratingSongs => _data[CabinetSection.selectSongs],
      CabinetSection.selectSongs => _data[CabinetSection.ratingSongs],
      _ => null,
    };
    final overlap = snapshot?.direct == false &&
            other != null &&
            !other.direct &&
            snapshot!.time == other.time
        ? other.rows.map((e) => e['musicId'] as int).toSet()
        : <int>{};
    final bottomPadding = MediaQuery.paddingOf(context).bottom + 24;

    return BackgroundPageScaffold(
      title: l.cabinetDataTitle,
      contentPadding: EdgeInsets.zero,
      child: Column(
        children: [
          _buildCategoryStrip(context),
          Expanded(
            child: CustomScrollView(
              controller: _scroll,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    6,
                    AppDesignTokens.gutter,
                    AppDesignTokens.cardGap,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppSectionHeader(
                            title: _section.label(l),
                            subtitle: snapshot != null
                                ? l.awmcLastFetchedTime(snapshot.time
                                    .toLocal()
                                    .toString()
                                    .substring(0, 16))
                                : null,
                            trailing: snapshot != null
                                ? AwmcStatusPill(
                                    label: snapshot.direct
                                        ? l.cabinetDataDirect
                                        : l.communitySummary,
                                    positive: true,
                                    showDot: false,
                                    color: scheme.primary,
                                  )
                                : null,
                            padding: const EdgeInsets.only(bottom: 10),
                          ),
                          AwmcNoticeBanner(
                            text: _section.path == null
                                ? l.cabinetDataGateHint
                                : l.communityNotice,
                          ),
                          if (_section.path != null) ...[
                            const SizedBox(height: 12),
                            AwmcPrimaryButton(
                              icon: Icons.qr_code_scanner_rounded,
                              label: l.flowEnterCabinetQRCode,
                              onPressed: _busy ? null : _query,
                            ),
                          ],
                          if (_section.contacts && rows.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            AwmcNoticeBanner(
                              icon: Icons.compare_arrows_rounded,
                              text: l.cabinetCompareHint,
                            ),
                          ],
                          if (_section == CabinetSection.favoriteSongs &&
                              rows.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              l.cabinetDataLocalHint,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                            const SizedBox(height: 10),
                            AwmcPrimaryButton(
                              tonal: true,
                              icon: Icons.playlist_add_rounded,
                              label: l.cabinetDataCopy,
                              onPressed: _busy || _songs.isEmpty
                                  ? null
                                  : _showCopyDifficultySheet,
                            ),
                          ],
                          if (_busy) ...[
                            const SizedBox(height: 12),
                            const AwmcProgressBar(),
                          ],
                          if (_error != null) ...[
                            const SizedBox(height: 12),
                            AwmcErrorBanner(_error!),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                if (!_busy && rows.isEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppDesignTokens.gutter,
                      0,
                      AppDesignTokens.gutter,
                      bottomPadding,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: AppCard(
                        child: EmptyState(
                          icon: _section.icon,
                          message: l.flowNoData,
                        ),
                      ),
                    ),
                  )
                else if (rows.isNotEmpty)
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(
                      AppDesignTokens.gutter,
                      0,
                      AppDesignTokens.gutter,
                      bottomPadding,
                    ),
                    sliver: SliverList.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) =>
                          _row(rows[index], overlap),
                    ),
                  )
                else
                  SliverPadding(
                    padding: EdgeInsets.only(bottom: bottomPadding),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
