import 'package:flutter/material.dart';

import '../../constant/CacheKeyConstant.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../service/AWMC/CabinetComparison.dart';
import '../../service/Account/AccountStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTaskActivity.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/LargeCacheStore.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import 'AwmcUi.dart';

String _percent(int value) => '${(value / 10000).toStringAsFixed(4)}%';

class AwmcComparisonPage extends StatefulWidget {
  final int rivalId;
  final String name;
  const AwmcComparisonPage(
      {super.key, required this.rivalId, required this.name});
  @override
  State<AwmcComparisonPage> createState() => _AwmcComparisonPageState();
}

class _AwmcComparisonPageState extends State<AwmcComparisonPage> {
  final _source = CurrentDataSourceNotifier.instance.value;
  final _account = AccountStore.revision.value;
  final _identity = AwmcQuickIdentityStore.revision;
  final _cache = LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData);
  CabinetComparison? _comparison;
  List<CabinetMatch> _matches = [];
  String? _error;
  bool _busy = false;

  bool get _same =>
      _source == CurrentDataSourceNotifier.instance.value &&
      _account == AccountStore.revision.value &&
      _identity == AwmcQuickIdentityStore.revision &&
      _cache == LargeCacheStore.revisionOf(CacheKeyConstant.userPlayData);

  Future<void> _read() async {
    if (_busy || !_same) return;
    final l = context.l10n;
    final finish = AppTaskActivity.begin();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_comparison == null) {
        final data = await UserPlayDataManager().getCachedUserPlayData();
        if (!mounted || !_same) return;
        final records = data?['records'];
        _comparison = CabinetComparison(records is List ? records : const []);
      }
      final comparison = _comparison!;
      if (!comparison.hasMine) {
        _error = l.cabinetNoMine;
        return;
      }
      final status = await AwmcApiService.health(token: '');
      if (!mounted || !_same || ModalRoute.of(context)?.isCurrent != true)
        return;
      if (!status.ok) {
        _error =
            status.maintenance ? status.displayMessage : l.communityOffline;
        return;
      }
      final response = await AwmcApiService.rivalMusic(
          rivalId: widget.rivalId, nextIndex: comparison.next);
      if (!mounted || !_same) return;
      if (!response.ok) {
        _error = response.maintenance
            ? response.displayMessage
            : l.svcFriendRequestFailed;
        return;
      }
      if (!comparison.addPage(response.businessData, widget.rivalId)) {
        _error = l.communityEmpty;
        return;
      }
      _matches = comparison.matches;
      // 不记录姓名、好友码或成绩，只记录成功调用的路径与费用。
      try {
        await AwmcAuditLog.record(response);
      } catch (_) {
        // 记录失败不影响已取得的对比结果。
      }
    } catch (_) {
      _error = l.svcFriendRequestFailed;
    } finally {
      finish();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final wins = _matches.where((m) => m.mine > m.rival.achievement).length;
    final losses = _matches.where((m) => m.mine < m.rival.achievement).length;
    final started = _comparison?.started == true;
    final more = (_comparison?.next ?? 0) > 0;
    return BackgroundPageScaffold(
      title: l.featureFriendComparison,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          AccountStore.revision,
          CurrentDataSourceNotifier.instance,
          AwmcQuickIdentityStore.changes
        ]),
        builder: (context, _) => !_same
            ? Center(child: Text(l.fullSyncChanged))
            : ListView.builder(
                padding: EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    8,
                    AppDesignTokens.gutter,
                    24 + MediaQuery.paddingOf(context).bottom),
                itemCount: 1 + _matches.length,
                itemBuilder: (context, i) {
                  if (i == 0)
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('${_source.displayName}  ·  ${widget.name}',
                              style: theme.textTheme.titleMedium),
                          const SizedBox(height: 8),
                          Text(l.cabinetCompareHint),
                          if (more)
                            Text(l.cabinetPartial,
                                style: TextStyle(
                                    color: theme.colorScheme.primary)),
                          if (!started || more)
                            FilledButton.tonal(
                                onPressed: _busy ? null : _read,
                                child:
                                    Text(more ? l.cabinetNext : l.flowCompare)),
                          if (_busy)
                            const SmoothLinearProgressIndicator(minHeight: 4),
                          if (_error != null)
                            Text(_error!,
                                style:
                                    TextStyle(color: theme.colorScheme.error)),
                          if (started) ...[
                            const SizedBox(height: 12),
                            Text('${l.flowSharedCharts} · ${_matches.length}',
                                style: theme.textTheme.titleMedium),
                            Text(
                                '${l.flowMyWins} $wins  ·  ${l.flowFriendSWins} $losses  ·  ${l.flowSameScore} ${_matches.length - wins - losses}'),
                          ],
                        ]);
                  final item = _matches[i - 1];
                  final other = item.rival;
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                        '${item.title} · ${StringUtil.getTypeDisplay(other.type)} ${ChartDifficulty.labelOf(other.levelIndex)}'),
                    subtitle: Text(
                        '${l.cabinetMe}  ${_percent(item.mine)}  ·  DX ${item.dx ?? '—'}\n'
                        '${l.cabinetRival}  ${_percent(other.achievement)}  ·  DX ${other.dxScore}'),
                  );
                },
              ),
      ),
    );
  }
}

/// 歌曲详情中的主动查询。难度变化时由父级按谱面重建，旧结果不跨谱面显示。
class CabinetBenchmark extends StatefulWidget {
  final int musicId;
  final int level;
  final Map? mine;
  const CabinetBenchmark(
      {super.key, required this.musicId, required this.level, this.mine});
  @override
  State<CabinetBenchmark> createState() => _CabinetBenchmarkState();
}

class _CabinetBenchmarkState extends State<CabinetBenchmark> {
  bool _busy = false;
  String? _error;
  Map? _result;
  Future<void> _query() async {
    if (_busy) return;
    final l = context.l10n;
    final finish = AppTaskActivity.begin();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final status = await AwmcApiService.benchmarkStatus();
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      final probe = status.businessData;
      if (!status.ok || probe is! Map || probe['available'] != true) {
        _error =
            status.maintenance ? status.displayMessage : l.communityOffline;
        return;
      }
      final qr = await AwmcUi.askQrcode(context,
          title: l.cabinetBenchmark,
          body: '${l.communityNotice}\n\n${l.flowQrPrivateNotice}');
      if (!mounted || qr == null || ModalRoute.of(context)?.isCurrent != true)
        return;
      final response =
          await AwmcApiService.benchmark(widget.musicId, widget.level, qr);
      if (!mounted) return;
      final data = response.businessData;
      if (response.ok &&
          data is Map &&
          data['musicId'] == widget.musicId &&
          data['level'] == widget.level &&
          (data['achievement'] is int || data['dxScore'] is int)) {
        _result = data;
        await AwmcAuditLog.record(response);
      } else {
        _error = switch (response.httpStatus) {
          422 || 200 => l.cabinetUnknown,
          410 || 504 || 0 => l.communityFailed,
          _ => response.displayMessage,
        };
      }
    } catch (_) {
      if (_result == null) _error = l.communityFailed;
    } finally {
      finish();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final mine = double.tryParse('${widget.mine?['achievements']}');
    final dx =
        int.tryParse('${widget.mine?['dxScore'] ?? widget.mine?['dx_score']}');
    final base = _result?['achievement'];
    final baseDx = _result?['dxScore'];
    final delta = mine != null && mine.isFinite && base is int
        ? (mine * 10000).round() - base
        : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      OutlinedButton.icon(
          onPressed: _busy ? null : _query,
          icon: const Icon(Icons.qr_code_scanner_rounded),
          label: Text('${l.cabinetBenchmark} · 2 Token')),
      if (_busy) const SmoothLinearProgressIndicator(minHeight: 4),
      if (_error != null)
        Text(_error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (base is int) Text('${l.cabinetAchievement} · ${_percent(base)}'),
      if (baseDx is int) Text('DX · $baseDx'),
      if (delta != null || (dx != null && baseDx is int))
        Text([
          l.cabinetGap,
          if (delta != null) '${delta > 0 ? '+' : ''}${_percent(delta)}',
          if (dx != null && baseDx is int)
            'DX ${dx > baseDx ? '+' : ''}${dx - baseDx}'
        ].join(' · ')),
      const SizedBox(height: 12),
    ]);
  }
}
