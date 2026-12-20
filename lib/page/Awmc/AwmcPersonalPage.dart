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
import '../../utils/ChartDifficulty.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../KaleidXScope/KaleidXScopeGatePage.dart';
import '../song_info/SongInfoPage.dart';
import 'AwmcUi.dart';
import 'AwmcComparisonPage.dart';

export '../../service/AWMC/CabinetSection.dart';

class CabinetDataAction extends StatelessWidget {
  const CabinetDataAction(this.section, {super.key});
  final CabinetSection section;
  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: section.label(context.l10n),
        icon: const Icon(Icons.point_of_sale_outlined),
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
      if (mounted && songs != null)
        setState(() {
          _songs = {
            for (final song in songs)
              if (!song.isExtra) song.id: song
          };
        });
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
      if (mounted && revision == _revision)
        setState(() => _error = l.communityFailed);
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
      if (mounted)
        AppToast.show('${l.cabinetDataCopied} · ${stats.chartsAdded}');
    } catch (_) {
      if (mounted)
        AppToast.show(l.featureOperationFailed, tone: AppToastTone.warning);
    } finally {
      if (mounted && revision == _revision) setState(() => _busy = false);
    }
  }

  Widget _row(Map row, Set<int> overlap) {
    final l = context.l10n;
    if (_section.contacts) {
      final id = row['rivalId'] as int;
      final name = row['name']?.toString() ??
          '••••${(id % 10000).toString().padLeft(4, '0')}';
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(row['favorite'] == true
            ? Icons.star_rounded
            : Icons.person_outline),
        title: Text(name),
        subtitle: row['points'] == null
            ? null
            : Text('${l.cabinetPoints} · ${row['points']}'),
        trailing: const Icon(Icons.compare_arrows_rounded),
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
      );
    }
    if (_section.songs) {
      final id = '${row['musicId']}';
      final song = _songs[id];
      final level = row['level'] as int?;
      final index = level == null ? null : ChartDifficulty.fromAwmcLevel(level);
      final tags = [
        if (song != null) StringUtil.getTypeDisplay(song.type),
        if (index != null)
          ChartDifficulty.labelOf(index,
              isUtage: ChartDifficulty.isUtageSong(id, type: song?.type)),
        if (overlap.contains(row['musicId'])) l.cabinetDataBoth,
        '#$id',
      ];
      return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(song?.title ?? row['name'] ?? '#$id'),
          subtitle: Text(tags.join(' · ')),
          trailing: song == null ? null : const Icon(Icons.chevron_right),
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
                                  : null))));
    }
    final gate = _section == CabinetSection.gates
        ? AwmcCabinetData.resolveKaleidxScopeKey(row['gateId'])
        : null;
    final info = [
      if (row['cleared'] is bool)
        row['cleared'] ? l.cabinetDataCleared : l.cabinetDataNotCleared,
      if (row['progress'] != null)
        '${l.cabinetDataProgress} ${row['progress']}',
      if (row['status'] != null) '${l.cabinetDataStatus} ${row['status']}',
      if (row['count'] != null) '${l.cabinetDataCount} ${row['count']}',
      if (row['expires'] != null) '${l.cabinetDataExpires} ${row['expires']}',
      if (row['name'] != null && row['id'] != null) '#${row['id']}',
    ];
    return ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(
            gate?.gateTitle ?? row['name'] ?? '#${row['gateId'] ?? row['id']}'),
        subtitle: info.isEmpty ? null : Text(info.join(' · ')),
        leading: gate?.assetPath == null
            ? null
            : Image.asset(gate!.assetPath!, width: 44, height: 44),
        trailing: gate == null ? null : const Icon(Icons.chevron_right),
        onTap: gate == null || _busy
            ? null
            : () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => KaleidXScopeGatePage(
                        color: gate.gateColor, title: gate.gateTitle))));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final hint = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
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
    return BackgroundPageScaffold(
        title: l.cabinetDataTitle,
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppDesignTokens.gutter),
              child: DropdownButton<CabinetSection>(
                  isExpanded: true,
                  value: _section,
                  items: [
                    for (final section in CabinetSection.values)
                      DropdownMenuItem(
                          value: section, child: Text(section.label(l)))
                  ],
                  onChanged: _busy
                      ? null
                      : (v) {
                          if (v == null || v == _section) return;
                          if (v.songs) _loadSongs();
                          if (_scroll.hasClients) _scroll.jumpTo(0);
                          setState(() {
                            _section = v;
                            _error = null;
                          });
                        })),
          Expanded(
              child: ListView.builder(
                  controller: _scroll,
                  padding: EdgeInsets.fromLTRB(
                      AppDesignTokens.gutter,
                      8,
                      AppDesignTokens.gutter,
                      MediaQuery.paddingOf(context).bottom + 24),
                  itemCount: 1 + rows.length,
                  itemBuilder: (context, index) {
                    if (index > 0) return _row(rows[index - 1], overlap);
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (snapshot != null) ...[
                            Text(
                                snapshot.direct
                                    ? l.cabinetDataDirect
                                    : l.communitySummary,
                                style: theme.textTheme.titleSmall),
                            Text(
                                l.awmcLastFetchedTime(snapshot.time
                                    .toLocal()
                                    .toString()
                                    .substring(0, 16)),
                                style: hint),
                            const SizedBox(height: 10),
                          ],
                          if (_section.path == null)
                            Text(l.cabinetDataGateHint, style: hint)
                          else ...[
                            Text(l.communityNotice, style: hint),
                            Align(
                                alignment: Alignment.centerLeft,
                                child: OutlinedButton.icon(
                                    onPressed: _busy ? null : _query,
                                    icon: const Icon(
                                        Icons.qr_code_scanner_rounded),
                                    label: Text(l.flowEnterCabinetQRCode))),
                          ],
                          if (_section.contacts && rows.isNotEmpty)
                            Text(l.cabinetCompareHint, style: hint),
                          if (_section == CabinetSection.favoriteSongs &&
                              rows.isNotEmpty) ...[
                            Text(l.cabinetDataLocalHint, style: hint),
                            PopupMenuButton<int>(
                                enabled: !_busy && _songs.isNotEmpty,
                                onSelected: _copy,
                                itemBuilder: (_) => [
                                      for (int i = 0;
                                          i <= ChartDifficulty.reMaster;
                                          i++)
                                        PopupMenuItem(
                                            value: i,
                                            child: Text(
                                                ChartDifficulty.labelOf(i)))
                                    ],
                                child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    enabled: !_busy && _songs.isNotEmpty,
                                    title: Text(l.cabinetDataCopy),
                                    trailing: const Icon(Icons.expand_more))),
                          ],
                          if (_busy)
                            const SmoothLinearProgressIndicator(minHeight: 4),
                          if (_error != null)
                            Text(_error!,
                                style:
                                    TextStyle(color: theme.colorScheme.error)),
                          if (!_busy && rows.isEmpty)
                            Padding(
                                padding: const EdgeInsets.only(top: 24),
                                child: Center(
                                    child: Text(l.flowNoData, style: hint))),
                          if (rows.isNotEmpty)
                            Divider(color: theme.colorScheme.outlineVariant),
                        ]);
                  })),
        ]));
  }
}
