import 'package:flutter/material.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTaskActivity.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import 'AwmcUi.dart';

class AwmcCommunityPage extends StatefulWidget {
  const AwmcCommunityPage({super.key});

  @override
  State<AwmcCommunityPage> createState() => _AwmcCommunityPageState();
}

typedef _Summary = ({Object? data, int updatedAtMs});

class _AwmcCommunityPageState extends State<AwmcCommunityPage> {
  bool _festa = false;
  bool _loading = true;
  CommunityQuery? _busy;
  String? _error;
  final _summaries = <bool, _Summary>{};
  // 单项查询不绑定身份、不写入全面同步缓存，离开页面即丢弃。
  final _results = <CommunityQuery, ({Map data, DateTime time})>{};
  final _selected = <bool, CommunityQuery>{};
  String? _circleId;
  int _revision = AwmcQuickIdentityStore.revision;

  @override
  void initState() {
    super.initState();
    AwmcQuickIdentityStore.changes.addListener(_identityChanged);
    _load();
  }

  @override
  void dispose() {
    AwmcQuickIdentityStore.changes.removeListener(_identityChanged);
    super.dispose();
  }

  Future<void> _load() async {
    final revision = AwmcQuickIdentityStore.revision;
    final summaries = <bool, _Summary>{};
    for (final festa in [false, true]) {
      final value = await AwmcCabinetData.loadCommunitySummary(festa: festa);
      if (value != null && value.data is Map) summaries[festa] = value;
    }
    if (!mounted) return;
    if (revision != AwmcQuickIdentityStore.revision) return;
    setState(() {
      _revision = revision;
      _summaries
        ..clear()
        ..addAll(summaries);
      final circle = summaries[false]?.data;
      _circleId = circle is Map ? _id(circle) : null;
      _loading = false;
    });
  }

  String? _id(Map data) {
    final id = data['circleId']?.toString() ?? '';
    return RegExp(r'^[1-9][0-9]{0,19}$').hasMatch(id) ? id : null;
  }

  String _label(CommunityQuery query) {
    final l = context.l10n;
    return switch (query) {
      CommunityQuery.circle => l.communityCircle,
      CommunityQuery.points => l.communityPoints,
      CommunityQuery.ranking => l.communityRanking,
      CommunityQuery.festa => l.communityFesta,
      CommunityQuery.game => l.communityGame,
    };
  }

  bool _current() {
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    if (_revision == AwmcQuickIdentityStore.revision) return true;
    _identityChanged();
    return false;
  }

  void _identityChanged() {
    if (!mounted || _revision == AwmcQuickIdentityStore.revision) return;
    setState(() {
      _revision = AwmcQuickIdentityStore.revision;
      _busy = null;
      _summaries.clear();
      _circleId = null;
      _results.clear();
      _selected.clear();
      _loading = true;
      _error = context.l10n.fullSyncChanged;
    });
    _load();
  }

  Future<void> _query(CommunityQuery query) async {
    final revision = _revision;
    if (_loading || _busy != null || !_current()) return;
    if (query.needsCircle && _circleId == null) return;
    final finish = AppTaskActivity.begin();
    final l = context.l10n;
    setState(() {
      _busy = query;
      _error = null;
    });
    try {
      final status = await AwmcApiService.communityStatus(query);
      if (revision != _revision || !_current()) return;
      final probe = status.businessData;
      if (!status.ok || probe is! Map || probe['available'] != true) {
        setState(() => _error =
            status.maintenance ? status.displayMessage : l.communityOffline);
        return;
      }
      final qr = await AwmcUi.askQrcode(context,
          title: _label(query),
          body: '${l.communityNotice}\n\n${l.flowQrPrivateNotice}');
      if (qr == null || revision != _revision || !_current()) return;
      final response =
          await AwmcApiService.readCommunity(query, qr, circleId: _circleId);
      try {
        await AwmcAuditLog.record(response);
      } catch (_) {
        // 日志不可用时仍显示已付费的查询结果。
      }
      if (revision != _revision || !_current()) return;
      final data = response.businessData;
      if (!response.ok || data is! Map || data.isEmpty) {
        setState(() => _error = switch (response.httpStatus) {
              410 => l.communityFailed,
              422 => l.communityEmpty,
              0 || 504 => l.communityFailed,
              _ => response.displayMessage,
            });
        return;
      }
      setState(() {
        if (query == CommunityQuery.circle) {
          final id = _id(data);
          if (id != _circleId || id == null) {
            _results.clear();
            _selected.clear();
            _summaries.clear();
          }
          _circleId = id;
        }
        _selected[_festa] = query;
        _results[query] = (data: data, time: DateTime.now());
      });
    } catch (_) {
      if (mounted && revision == _revision)
        setState(() => _error = l.communityFailed);
    } finally {
      finish();
      if (mounted && revision == _revision) setState(() => _busy = null);
    }
  }

  String _time(DateTime time) => context.l10n
      .awmcLastFetchedTime(time.toLocal().toString().substring(0, 16));

  Widget _overview(Map data) {
    final l = context.l10n;
    final name = data['name'] ?? data['circleName'] ?? data['festaName'];
    final rank = data['rank'] ?? data['ranking'];
    final points = data['points'] ?? data['point'] ?? data['totalPoint'];
    final reward = data['received'] is bool
        ? (data['received'] == true ? l.communityReceived : l.communityPending)
        : data['reward'];
    final fields = <String, Object?>{
      'ID': _id(data),
      l.fullSyncPoints: points,
      l.fullSyncRank: rank,
      l.communityMembers: data['memberCount'],
      l.communityReward: reward,
      l.communityStart: data['start'],
      l.communityEnd: data['end'],
    };
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (name != null)
        Text('$name', style: Theme.of(context).textTheme.titleLarge),
      for (final e in fields.entries)
        if (e.value != null)
          Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(children: [
                Expanded(child: Text(e.key)),
                Flexible(
                    flex: 2,
                    child: Text('${e.value}', textAlign: TextAlign.end)),
              ])),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final hint = theme.textTheme.bodySmall
        ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5);
    final summary = _summaries[_festa];
    final selected = _selected[_festa];
    final result = _results[selected];
    final list = result?.data['rows'];
    final queries = _festa
        ? [CommunityQuery.festa, CommunityQuery.game]
        : [
            CommunityQuery.circle,
            CommunityQuery.points,
            CommunityQuery.ranking
          ];
    return BackgroundPageScaffold(
      title: l.communityTitle,
      child: ListView.builder(
        padding: EdgeInsets.fromLTRB(AppDesignTokens.gutter, 4,
            AppDesignTokens.gutter, 24 + MediaQuery.paddingOf(context).bottom),
        itemCount: 1 + (list is List ? list.length : 0),
        itemBuilder: (context, index) {
          if (index > 0) {
            final row = list[index - 1] as Map;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: row['rank'] == null ? null : Text('#${row['rank']}'),
              title: Text(row['name']?.toString() ?? '—'),
              trailing: row['points'] == null
                  ? null
                  : Text('${row['points']} ${l.fullSyncPoints}'),
            );
          }
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedChoiceBar<bool>(
                  values: const [false, true],
                  value: _festa,
                  label: (v) => v ? 'Festa' : l.fullSyncCircle,
                  onChanged: _busy != null
                      ? null
                      : (v) => setState(() {
                            if (v == _festa) return;
                            _festa = v;
                            _error = null;
                          }),
                ),
                const SizedBox(height: 16),
                if (summary != null) ...[
                  Text(l.communitySummary, style: theme.textTheme.titleSmall),
                  Text(
                      _time(DateTime.fromMillisecondsSinceEpoch(
                          summary.updatedAtMs)),
                      style: hint),
                  const SizedBox(height: 8),
                  _overview(summary.data as Map),
                  Divider(height: 32, color: scheme.outlineVariant),
                ],
                Text(l.communityNotice, style: hint),
                if (!_festa && !_loading && _circleId == null)
                  Text(l.communityNeedId, style: hint),
                if (!_festa &&
                    _circleId != null &&
                    _circleId !=
                        (summary?.data as Map?)?['circleId']?.toString())
                  Text('ID · $_circleId', style: hint),
                for (final q in queries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(_label(q)),
                    selected: selected == q,
                    subtitle: _results[q] == null
                        ? null
                        : Text(_time(_results[q]!.time)),
                    trailing: _results[q] == null
                        ? const Icon(Icons.qr_code_scanner_rounded)
                        : IconButton(
                            tooltip: l.flowEnterCabinetQRCode,
                            onPressed: _busy != null ? null : () => _query(q),
                            icon: const Icon(Icons.qr_code_scanner_rounded),
                          ),
                    enabled: !_loading &&
                        _busy == null &&
                        (!q.needsCircle || _circleId != null),
                    onTap: () {
                      if (!_results.containsKey(q)) {
                        _query(q);
                      } else {
                        setState(() {
                          _selected[_festa] = q;
                          _error = null;
                        });
                      }
                    },
                  ),
                if (_busy != null || _loading)
                  const SmoothLinearProgressIndicator(minHeight: 4),
                if (_error != null)
                  Text(_error!, style: TextStyle(color: scheme.error)),
                if (result != null) ...[
                  Divider(height: 28, color: scheme.outlineVariant),
                  Text('${l.communityResult} · ${_label(selected!)}',
                      style: theme.textTheme.titleMedium),
                  Text(_time(result.time), style: hint),
                  const SizedBox(height: 8),
                  _overview(result.data),
                ],
              ]);
        },
      ),
    );
  }
}
