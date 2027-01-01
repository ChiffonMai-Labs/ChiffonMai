import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/Account/AccountStore.dart';
import '../../service/History/ChartHistoryCore.dart';
import '../../service/History/HistoryCsvCodec.dart';
import '../../service/History/LxnsLocalHistory.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/ExportPathUtil.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/HistoryLineChart.dart';

class LxnsHistoryButton extends StatelessWidget {
  final LxnsChart? chart;
  const LxnsHistoryButton({super.key, this.chart});
  @override
  Widget build(BuildContext context) => IconButton(
        icon: const Icon(Icons.cloud_download_outlined),
        tooltip: context.l10n.lxLocal,
        onPressed: () {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.push(context,
              MaterialPageRoute(builder: (_) => _LxnsHistoryPage(chart)));
        },
      );
}

class _LxnsHistoryPage extends StatefulWidget {
  final LxnsChart? chart;
  const _LxnsHistoryPage(this.chart);
  @override
  State<_LxnsHistoryPage> createState() => _LocalState();
}

class _LocalState extends State<_LxnsHistoryPage> {
  final _key = TextEditingController();
  final _version = TextEditingController();
  List<LxnsRow> _rows = [];
  bool _recent = false, _busy = false, _saved = false;
  String? _account;
  List<String> _found = [], _failed = [];
  bool _emptyResponse = false;
  LxnsFailure? _error;
  bool get _trend => !_recent && widget.chart == null;

  @override
  void initState() {
    super.initState();
    _run();
  }

  @override
  void dispose() {
    _key.dispose();
    _version.dispose();
    super.dispose();
  }

  Future<bool> _active() async =>
      mounted &&
      CurrentDataSourceNotifier.instance.value == RefreshDataSource.luoxue &&
      await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue) ==
          _account &&
      mounted;

  Future<void> _run({bool sync = false, bool clear = false}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _found = [];
      _failed = [];
      _emptyResponse = false;
    });
    try {
      _account ??=
          await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue);
      if (!await _active()) throw LxnsFailure.account;
      final store =
          LxnsLocalHistory(_account!, chart: widget.chart, recent: _recent);
      if (clear) {
        await store.clear();
        if (!mounted) return;
        _saved = false;
        _key.clear();
        _rows = [];
        return;
      }
      final saved = await store.key();
      if (!mounted) return;
      _saved = saved?.isNotEmpty == true;
      final token = _key.text.trim().isEmpty ? saved ?? '' : _key.text.trim();
      if (sync && token.isEmpty) throw LxnsFailure.access;
      final result = sync
          ? await store.sync(token, _version.text, _active)
          : await store.read();
      if (!await _active()) throw LxnsFailure.account;
      _rows = result;
      _found = store.foundVersions;
      _failed = store.failedVersions;
      if (store.limited) _error = LxnsFailure.limited;
      _emptyResponse = store.emptyResponse;
      if (sync) {
        _saved = true;
        _key.clear();
      }
    } catch (e) {
      _error = e is LxnsFailure ? e : LxnsFailure.storage;
      if (_error == LxnsFailure.account) _rows = [];
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCsv() async {
    final l10n = context.l10n;
    if (_rows.isEmpty) {
      AppToast.show(l10n.csvExportNoData, tone: AppToastTone.warning);
      return;
    }
    String? fallbackPath;
    try {
      final csv = _trend
          ? HistoryCsvCodec.encodeRatingTrend([
              for (final r in _rows)
                if (DateTime.tryParse(r['date']?.toString() ?? '') != null &&
                    r['total'] is num)
                  RatingPoint(
                    tMs: DateTime.parse(r['date'].toString())
                        .millisecondsSinceEpoch,
                    rating: (r['total'] as num).toInt(),
                  ),
            ])
          : HistoryCsvCodec.encodePlays(_rows);
      final stamp = DateTime.now()
          .toIso8601String()
          .replaceAll(':', '-')
          .split('.')
          .first;
      final prefix = _trend ? 'chiffonmai_lxns_trend' : 'chiffonmai_lxns_plays';
      final file = await ExportPathUtil.writeExportTextFile(
        fileName: '${prefix}_$stamp.csv',
        content: csv,
        subDir: '历史数据',
        onFallback: (path) => fallbackPath = path,
      );
      await ExportPathUtil.notifyMediaScanner(file);
      if (!mounted) return;
      if (fallbackPath != null) {
        AppToast.show(
          l10n.csvExportFallbackWarning(fallbackPath!),
          tone: AppToastTone.warning,
        );
      } else {
        AppToast.show(
          l10n.csvExportSuccess(file.path),
          tone: AppToastTone.success,
        );
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(l10n.csvExportFailed, tone: AppToastTone.error);
      }
    }
  }

  Future<void> _importCsv() async {
    final l10n = context.l10n;
    try {
      final picked = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'txt'],
      );
      final path = picked?.files.single.path;
      if (path == null || !mounted) return;
      final bytes = await File(path).readAsBytes();
      final preview =
          HistoryCsvCodec.parse(utf8.decode(bytes, allowMalformed: true));
      if (!mounted) return;
      if (_trend && preview.kind != HistoryCsvKind.ratingTrend) {
        AppToast.show(l10n.csvImportWrongKindRating, tone: AppToastTone.warning);
        return;
      }
      if (!_trend && preview.kind != HistoryCsvKind.plays) {
        AppToast.show(l10n.csvImportWrongKindPlays, tone: AppToastTone.warning);
        return;
      }
      if (preview.validCount == 0) {
        AppToast.show(l10n.csvImportNoValidRows, tone: AppToastTone.warning);
        return;
      }
      final kindLabel = _trend
          ? l10n.csvImportKindRating
          : l10n.csvImportKindPlays;
      final summary = [
        l10n.csvImportSummary(
          kindLabel,
          '${preview.validCount}',
          '${preview.skippedCount}',
        ),
        if (preview.earliestTime != null && preview.latestTime != null)
          l10n.csvImportRange(
            preview.earliestTime!.toLocal().toString().substring(0, 10),
            preview.latestTime!.toLocal().toString().substring(0, 10),
          ),
      ].join('\n');
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppAlertDialog(
          title: Text(l10n.csvImportPreviewTitle),
          content: Text(summary),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.featureCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.csvImportConfirm),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      _account ??=
          await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue);
      if (!await _active()) throw LxnsFailure.account;
      final store =
          LxnsLocalHistory(_account!, chart: widget.chart, recent: _recent);
      final incoming = _trend
          ? <LxnsRow>[
              for (final p in preview.ratingPoints)
                {
                  'date': DateTime.fromMillisecondsSinceEpoch(p.tMs)
                      .toIso8601String(),
                  'total': p.rating,
                },
            ]
          : preview.lxnsRows;
      final merged = await store.importRows(incoming, _active);
      if (!mounted) return;
      setState(() => _rows = merged);
      AppToast.show(
        _trend
            ? l10n.csvImportSuccessRating('${incoming.length}')
            : l10n.csvImportSuccessPlays('${incoming.length}'),
        tone: AppToastTone.success,
      );
    } catch (_) {
      if (mounted) {
        AppToast.show(l10n.csvImportFailed, tone: AppToastTone.error);
      }
    }
  }

  Future<void> _clear() async {
    final l = context.l10n;
    final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(content: Text(l.lxClear), actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: Text(l.cancel)),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: Text(l.flowClear)),
            ]));
    if (mounted && ok == true) await _run(clear: true);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final error = switch (_error) {
      LxnsFailure.access => l.lxAccess,
      LxnsFailure.account => l.lxAccount,
      LxnsFailure.network => l.lxNetwork,
      LxnsFailure.storage => l.lxStorage,
      LxnsFailure.limited => l.lxLimited,
      null => null,
    };
    final scheme = Theme.of(context).colorScheme;
    final points = _trend ? _rows.reversed.toList() : const <LxnsRow>[];
    return BackgroundPageScaffold(
        title: l.lxLocal,
        resizeToAvoidBottomInset: true,
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz_rounded),
            enabled: !_busy,
            onSelected: (value) {
              if (value == 'export_csv') {
                _exportCsv();
              } else if (value == 'import_csv') {
                _importCsv();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                value: 'export_csv',
                child: Row(
                  children: [
                    const Icon(Icons.download_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(_trend
                        ? ctx.l10n.csvExportRatingTrend
                        : ctx.l10n.csvExportPlays),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'import_csv',
                child: Row(
                  children: [
                    const Icon(Icons.upload_file_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(ctx.l10n.csvImportHistory),
                  ],
                ),
              ),
            ],
          ),
          IconButton(
              tooltip: l.flowClear,
              icon: const Icon(Icons.delete_outline),
              onPressed: _busy ? null : _clear)
        ],
        child: ListView.builder(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: AppDesignTokens.pagePadding
                .copyWith(bottom: 28 + MediaQuery.paddingOf(context).bottom),
            itemCount: 1 + _rows.length,
            itemBuilder: (ctx, index) {
              if (index == 0) {
                return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.chart == null)
                        Wrap(spacing: 8, children: [
                          for (final recent in [false, true])
                            ChoiceChip(
                                label: Text(recent
                                    ? l.lxRecent
                                    : l.featureRatingHistory),
                                selected: recent == _recent,
                                onSelected: _busy
                                    ? null
                                    : (_) {
                                        if (_recent == recent) return;
                                        _recent = recent;
                                        _rows = [];
                                        _run();
                                      }),
                        ]),
                      const SizedBox(height: 12),
                      Text(l.lxHint,
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 12),
                      TextField(
                          controller: _key,
                          enabled: !_busy,
                          obscureText: true,
                          autocorrect: false,
                          enableSuggestions: false,
                          enableIMEPersonalizedLearning: false,
                          decoration: InputDecoration(
                              labelText: _saved ? l.lxSaved : l.lxKey)),
                      if (_trend)
                        TextField(
                            controller: _version,
                            enabled: !_busy,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(5)
                            ],
                            decoration:
                                InputDecoration(labelText: l.lxVersion)),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                          onPressed: _busy
                              ? null
                              : () {
                                  FocusScope.of(context).unfocus();
                                  _run(sync: true);
                                },
                          icon: const Icon(Icons.sync),
                          label: Text(l.flowSync)),
                      const SizedBox(height: 16),
                      if (_found.isNotEmpty)
                        Text("${l.flowVersion} · ${_found.join(' / ')}"),
                      if (_failed.isNotEmpty)
                        Text("${l.lxPartial} ${_failed.join(' / ')}",
                            style: TextStyle(color: scheme.error)),
                      if (_emptyResponse) Text(l.lxEmpty),
                      if (error != null)
                        Text(error, style: TextStyle(color: scheme.error)),
                      if (_busy)
                        const SkeletonPulse(
                            child: SkeletonBox(height: 84, radius: 12)),
                      if (!_emptyResponse &&
                          _rows.isEmpty &&
                          !_busy &&
                          error == null)
                        Center(child: Text(l.flowNoData)),
                      if (points.isNotEmpty)
                        HistoryLineChart(
                          spots: [
                            for (final (i, r) in points.indexed)
                              FlSpot(
                                  i.toDouble(), (r['total'] as num).toDouble())
                          ],
                          bottomLabel: (x) =>
                              x.round() >= 0 && x.round() < points.length
                                  ? points[x.round()]['date']
                                      .toString()
                                      .split('T')
                                      .first
                                      .substring(5)
                                  : '',
                          tooltipLabel: (i) =>
                              "${points[i]['date']} · ${points[i]['total']}",
                        ),
                    ]);
              }
              final r = _rows[index - 1];
              if (_trend) {
                return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(r['date']),
                    trailing: Text("${r['total']}"));
              }
              final type = StringUtil.formatSongType(
                  r['type'] == 'dx' ? 'DX' : r['type'].toString());
              final label = ChartDifficulty.labelOf(r['level_index'],
                  isUtage: r['type'] == 'utage');
              final date = LxnsLocalHistory.time(r);
              final stamp = DateTime.tryParse(date)
                      ?.toLocal()
                      .toString()
                      .split('.')
                      .first ??
                  date;
              return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text("${r['song_name'] ?? r['id']} · $type $label"),
                  subtitle: Text(
                      "${r['play_time'] == null ? l.lxUploaded : l.lxPlayed} $stamp"),
                  trailing: Text(
                      "${(r['achievements'] as num).toStringAsFixed(4)}%"));
            }));
  }
}
