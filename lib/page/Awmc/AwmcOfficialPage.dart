import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../service/AWMC/CabinetSection.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTaskActivity.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import 'AwmcUi.dart';

String _time(int ms) => DateTime.fromMillisecondsSinceEpoch(ms)
    .toLocal()
    .toString()
    .substring(0, 16);

EdgeInsets _padding(BuildContext context) => EdgeInsets.fromLTRB(
      AppDesignTokens.gutter,
      4,
      AppDesignTokens.gutter,
      24 +
          MediaQuery.paddingOf(context).bottom +
          MediaQuery.viewInsetsOf(context).bottom,
    );

class AwmcOfficialPage extends StatefulWidget {
  const AwmcOfficialPage({super.key}) : knowledge = false;
  const AwmcOfficialPage.search({super.key}) : knowledge = true;
  final bool knowledge;
  @override
  State<AwmcOfficialPage> createState() => _AwmcOfficialPageState();
}

typedef _Result = ({List<Map> rows, int? next, int time});

class _AwmcOfficialPageState extends State<AwmcOfficialPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _results = <(OfficialQuery, String), _Result>{};
  final _params = <OfficialQuery, String>{};
  OfficialQuery _mode = OfficialQuery.competition;
  bool _busy = false;
  String? _error;
  String _word = '';
  int _offset = 0;
  final _previous = <int>[];
  final _pages = <int, _Result>{};

  @override
  void initState() {
    super.initState();
    if (!widget.knowledge) AwmcQuickIdentityStore.changes.addListener(_reset);
  }

  @override
  void dispose() {
    AwmcQuickIdentityStore.changes.removeListener(_reset);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reset() {
    if (mounted)
      setState(() {
        _results.clear();
        _error = context.l10n.fullSyncChanged;
      });
  }

  String _label(OfficialQuery query) {
    final l = context.l10n;
    return switch (query) {
      OfficialQuery.competition => l.officialCompetition,
      OfficialQuery.gameRanking => l.officialRanking,
      OfficialQuery.events => l.officialEvents,
    };
  }

  void _move(int offset, {bool back = false}) {
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      if (back) {
        _previous.removeLast();
      } else {
        _previous.add(_offset);
      }
      _offset = offset;
      _error = null;
    });
  }

  Future<void> _run({int? next}) async {
    if (_busy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final l = context.l10n;
    final mode = _mode;
    final search = widget.knowledge;
    final text = _input.text.trim();
    final revision = AwmcQuickIdentityStore.revision;
    bool current() =>
        mounted &&
        mode == _mode &&
        (search || revision == AwmcQuickIdentityStore.revision) &&
        ModalRoute.of(context)?.isCurrent == true;
    final parameter = int.tryParse(text);
    if (search
        ? (text.isEmpty ||
            text.length > 100 ||
            text.toUpperCase().contains('SGWCMAID'))
        : (mode != OfficialQuery.events &&
            !(mode == OfficialQuery.competition && text.isEmpty) &&
            (parameter == null || parameter < 0 || parameter > 0xFFFFFFFF))) {
      setState(() => _error = l.officialInvalid);
      return;
    }
    if (next != null && text != _word) return;
    if (next != null && _pages.containsKey(next)) {
      _move(next);
      return;
    }
    final finish = AppTaskActivity.begin();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final AwmcCallResult result;
      if (search) {
        result = await AwmcApiService.searchKnowledge(text, next ?? 0);
      } else {
        final status = await AwmcApiService.officialStatus(mode);
        if (!current()) return;
        final probe = status.businessData;
        if (!status.ok || probe is! Map || probe['available'] != true) {
          _error =
              status.maintenance ? status.displayMessage : l.communityOffline;
          return;
        }
        final qr = await AwmcUi.askQrcode(context,
            title: _label(mode),
            body: '${l.communityNotice}\n\n${l.flowQrPrivateNotice}');
        if (qr == null || !current()) return;
        result = await AwmcApiService.readOfficial(mode, qr, parameter);
      }
      try {
        await AwmcAuditLog.record(result);
      } catch (_) {
        // 审计记录失败不丢弃已计费的查询结果。
      }
      if (!current()) return;
      final data = result.businessData;
      final rows = data is Map ? data['rows'] : null;
      if (!result.ok || rows is! List || rows.any((v) => v is! Map)) {
        _error = switch (result.httpStatus) {
          422 || 200 => l.communityEmpty,
          410 || 504 || 0 => search ? l.officialDisabled : l.communityFailed,
          _ => result.displayMessage,
        };
        return;
      }
      final page = (
        rows: rows.cast<Map>(),
        next: data['nextOffset'] as int?,
        time: DateTime.now().millisecondsSinceEpoch
      );
      if (!search) {
        _results[(mode, text)] = page;
      } else {
        if (next == null) {
          _pages.clear();
          _previous.clear();
          _offset = 0;
          _word = text;
        } else {
          _move(next);
        }
        _pages[_offset] = page;
      }
    } catch (_) {
      if (current())
        _error = search ? l.featureOperationFailed : l.communityFailed;
    } finally {
      finish();
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _item(Map row) {
    final l = context.l10n;
    final name = row['name'];
    final details = [
      if (row['category'] != null) row['category'],
      if (row['id'] != null) '#${row['id']}',
      if (row['rank'] != null) '${l.fullSyncRank} ${row['rank']}',
      if (row['score'] != null) '${l.officialTotal} ${row['score']}',
      if (row['status'] != null) '${l.cabinetDataStatus} ${row['status']}',
      if (row['start'] != null) '${l.communityStart} ${row['start']}',
      if (row['end'] != null) '${l.communityEnd} ${row['end']}',
    ];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(name ?? details.join(' · ')),
      subtitle:
          name == null || details.isEmpty ? null : Text(details.join(' · ')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final search = widget.knowledge;
    final text = _input.text.trim();
    final page = search
        ? (text == _word ? _pages[_offset] : null)
        : _results[(_mode, text)];
    final rows = page?.rows ?? const <Map>[];
    final scheme = Theme.of(context).colorScheme;
    final hint = Theme.of(context)
        .textTheme
        .bodySmall
        ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5);
    return BackgroundPageScaffold(
      title: search ? l.officialKnowledge : l.officialTitle,
      actions: [
        IconButton(
            tooltip: l.officialGateway,
            icon: const Icon(Icons.monitor_heart_outlined),
            onPressed: _busy
                ? null
                : () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const AwmcStatusPage()));
                  })
      ],
      child: ListView.builder(
        controller: _scroll,
        padding: _padding(context),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: rows.length + 1,
        itemBuilder: (context, index) {
          if (index > 0) return _item(rows[index - 1]);
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppCard(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      if (!search) ...[
                        DropdownButton<OfficialQuery>(
                            value: _mode,
                            isExpanded: true,
                            items: [
                              for (final v in OfficialQuery.values)
                                DropdownMenuItem(
                                    value: v, child: Text(_label(v)))
                            ],
                            onChanged: _busy
                                ? null
                                : (v) {
                                    if (v == null || v == _mode) return;
                                    FocusManager.instance.primaryFocus
                                        ?.unfocus();
                                    setState(() {
                                      _params[_mode] = text;
                                      _mode = v;
                                      _input.text = _params[v] ?? '';
                                      _error = null;
                                    });
                                  }),
                        Text(l.officialHint, style: hint),
                      ],
                      if (search || _mode != OfficialQuery.events) ...[
                        const SizedBox(height: 12),
                        TextField(
                            controller: _input,
                            enabled: !_busy,
                            keyboardType: search
                                ? TextInputType.text
                                : TextInputType.number,
                            inputFormatters: search
                                ? null
                                : [FilteringTextInputFormatter.digitsOnly],
                            textInputAction: search
                                ? TextInputAction.search
                                : TextInputAction.done,
                            maxLength: search ? 100 : 10,
                            decoration: InputDecoration(
                              labelText: search
                                  ? l.officialSearch
                                  : _mode == OfficialQuery.competition
                                      ? l.officialCompetitionId
                                      : l.officialType,
                              counterText: '',
                            ).insetLabel(context),
                            onChanged: (_) => setState(() => _error = null),
                            onSubmitted: (_) {
                              if (search)
                                _run();
                              else
                                FocusManager.instance.primaryFocus?.unfocus();
                            }),
                        const SizedBox(height: 6),
                        Text(
                            search
                                ? l.officialSearchHint
                                : _mode == OfficialQuery.competition
                                    ? l.officialParams
                                    : l.officialUnknown,
                            style: hint),
                      ],
                      if (!search) Text(l.communityNotice, style: hint),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                          onPressed: _busy ? null : () => _run(),
                          icon: Icon(search
                              ? Icons.search_rounded
                              : Icons.qr_code_scanner_rounded),
                          label: Text(search
                              ? l.officialSearchAction
                              : l.flowEnterCabinetQRCode)),
                      if (_busy)
                        const SmoothLinearProgressIndicator(minHeight: 4),
                      if (_error != null)
                        Text(_error!, style: TextStyle(color: scheme.error)),
                    ])),
                if (page != null) ...[
                  const SizedBox(height: AppDesignTokens.cardGap),
                  Text(l.awmcLastFetchedTime(_time(page.time)), style: hint),
                  if (search && (_previous.isNotEmpty || page.next != null))
                    Row(children: [
                      TextButton(
                          onPressed: _busy || _previous.isEmpty
                              ? null
                              : () => _move(_previous.last, back: true),
                          child: Text(l.flowPrevious)),
                      Expanded(
                          child:
                              Center(child: Text('${_previous.length + 1}'))),
                      TextButton(
                          onPressed: _busy || page.next == null
                              ? null
                              : () => _run(next: page.next),
                          child: Text(l.flowNext)),
                    ]),
                  if (rows.isEmpty)
                    Padding(
                        padding: const EdgeInsets.all(24),
                        child: Center(child: Text(l.flowNoData))),
                ],
              ]);
        },
      ),
    );
  }
}

class AwmcStatusPage extends StatefulWidget {
  const AwmcStatusPage({super.key});
  @override
  State<AwmcStatusPage> createState() => _AwmcStatusPageState();
}

class _AwmcStatusPageState extends State<AwmcStatusPage> {
  bool _busy = false;
  AwmcCallResult? _status;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final response = await AwmcApiService.gatewayStatus();
      if (mounted) setState(() => _status = response);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _rate(String title, Object? data) {
    final l = context.l10n;
    if (data is! Map ||
        data['calls'] is! int ||
        data['business'] is! int ||
        data['server'] is! int) {
      return ListTile(
          title: Text(title), subtitle: Text(l.flowStatisticsUnavailable));
    }
    final int calls = data['calls'];
    final int business = data['business'];
    final int server = data['server'];
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(calls == 0
          ? l.officialNoSamples
          : '${l.officialCalls} $calls · ${l.officialBusiness} $business · ${l.officialServer} $server'),
      trailing: calls == 0
          ? null
          : Text('${((business + server) * 100 / calls).toStringAsFixed(2)}%',
              style: Theme.of(context).textTheme.titleMedium),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final response = _status;
    final data = response?.ok == true && response?.businessData is Map
        ? response!.businessData as Map
        : const {};
    final stats = data['global'];
    final online = data['connected'] == true;
    final features = data['features'];
    final labels = {
      'account': l.fullSyncTitle,
      'competition': l.officialCompetition,
      'gameRanking': l.officialRanking,
      'events': l.officialEvents,
      'knowledge': l.officialKnowledge,
      CommunityQuery.circle.path: l.communityCircle,
      CommunityQuery.points.path: l.communityPoints,
      CommunityQuery.ranking.path: l.communityRanking,
      CommunityQuery.festa.path: l.communityFesta,
      CommunityQuery.game.path: l.communityGame,
      for (final section in CabinetSection.values)
        if (section.path != null) section.path!: section.label(l),
      '/v1/game/music-score': l.cabinetBenchmark,
    };
    final hold = !online || data['paused'] == true;
    return BackgroundPageScaffold(
        title: l.officialGateway,
        actions: [
          IconButton(
              tooltip: l.flowRefresh,
              onPressed: _busy ? null : _refresh,
              icon: const Icon(Icons.refresh))
        ],
        child: ListView(padding: _padding(context), children: [
          if (_busy) const SmoothLinearProgressIndicator(minHeight: 4),
          if (response != null) ...[
            AppCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  AppSectionHeader(
                      title: online ? l.officialUp : l.officialDown,
                      subtitle: data['checkedAt'] is int
                          ? l.awmcLastFetchedTime(_time(data['checkedAt']))
                          : null,
                      trailing: Text(data['version']?.toString() ?? '')),
                  if (response.maintenance) Text(response.displayMessage),
                  Text(hold ? l.officialHold : l.officialScanNote),
                ])),
            if (features is Map) ...[
              const SizedBox(height: AppDesignTokens.cardGap),
              AppCard(
                  child: Column(children: [
                const AppSectionHeader(title: 'DX 2027'),
                for (final e in labels.entries)
                  ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(e.value),
                      trailing: Text(features[e.key] == true &&
                              (!hold || e.key == 'knowledge')
                          ? l.officialEnabled
                          : l.officialDisabled)),
              ])),
            ],
            const SizedBox(height: AppDesignTokens.cardGap),
            AppCard(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  AppSectionHeader(
                      title: l.officialStats,
                      subtitle: stats is Map && stats['until'] is int
                          ? '${l.officialAsOf} ${_time(stats['until'])}'
                          : null),
                  if (stats is Map) ...[
                    _rate(l.officialHour, stats['hour']),
                    _rate(l.officialWeek, stats['week']),
                  ] else
                    Text(l.flowStatisticsUnavailable),
                ])),
          ],
        ]));
  }
}
