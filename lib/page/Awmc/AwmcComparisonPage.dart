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
import '../../utils/AppTheme.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../utils/LargeCacheStore.dart';
import '../../utils/StringUtil.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import 'AwmcUi.dart';

String _percent(int value) => '${(value / 10000).toStringAsFixed(4)}%';

String _signedPercent(int value) => '${value > 0 ? '+' : ''}${_percent(value)}';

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
      if (!mounted || !_same || ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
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

  Widget _scoreBox(
    BuildContext context, {
    required String label,
    required String achievement,
    required String dxText,
    Color? highlight,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                achievement,
                maxLines: 1,
                style: AppTheme.number(
                  fontSize: 15,
                  fontWeight:
                      highlight != null ? FontWeight.w800 : FontWeight.w700,
                  color: highlight ?? scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 1),
            Text(
              dxText,
              maxLines: 1,
              style: AppTheme.number(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statBox(
    BuildContext context, {
    required String label,
    required String value,
    required Color valueColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        ),
        child: StatTile(
          label: label,
          value: value,
          valueColor: valueColor,
          valueSize: 18,
          centered: true,
        ),
      ),
    );
  }

  Widget _matchCard(BuildContext context, CabinetMatch item) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final okColor = AwmcUi.okColor(context);
    final other = item.rival;
    final delta = item.mine - other.achievement;
    final Color? deltaColor = delta > 0
        ? okColor
        : delta < 0
            ? scheme.error
            : null;
    final songIdText = '${other.songId}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AwmcStatusPill(
                  label: _signedPercent(delta),
                  positive: delta > 0,
                  showDot: false,
                  color: delta < 0 ? scheme.error : null,
                  numeric: true,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                SongTypeBadge(
                  songId: songIdText,
                  type: StringUtil.getTypeDisplay(other.type),
                ),
                ChartDifficultyBadge(
                  levelIndex: other.levelIndex,
                  songId: songIdText,
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                _scoreBox(
                  context,
                  label: l.cabinetMe,
                  achievement: _percent(item.mine),
                  dxText: 'DX ${item.dx ?? '—'}',
                  highlight: delta > 0 ? deltaColor : null,
                ),
                const SizedBox(width: 8),
                _scoreBox(
                  context,
                  label: l.cabinetRival,
                  achievement: _percent(other.achievement),
                  dxText: 'DX ${other.dxScore}',
                  highlight: delta < 0 ? deltaColor : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final okColor = AwmcUi.okColor(context);
    final wins = _matches.where((m) => m.mine > m.rival.achievement).length;
    final losses = _matches.where((m) => m.mine < m.rival.achievement).length;
    final draws = _matches.length - wins - losses;
    final started = _comparison?.started == true;
    final more = (_comparison?.next ?? 0) > 0;
    final bottomPadding = 24 + MediaQuery.paddingOf(context).bottom;

    return BackgroundPageScaffold(
      title: l.featureFriendComparison,
      contentPadding: EdgeInsets.zero,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          AccountStore.revision,
          CurrentDataSourceNotifier.instance,
          AwmcQuickIdentityStore.changes
        ]),
        builder: (context, _) => !_same
            ? Padding(
                padding: const EdgeInsets.all(AppDesignTokens.gutter),
                child: AppCard(
                  child: EmptyState(
                    icon: Icons.sync_problem_outlined,
                    message: l.fullSyncChanged,
                  ),
                ),
              )
            : CustomScrollView(
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      AppDesignTokens.gutter,
                      4,
                      AppDesignTokens.gutter,
                      AppDesignTokens.cardGap,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const AwmcIconBadge(
                                      icon: Icons.compare_arrows_rounded,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        '${_source.displayName}  vs  ${widget.name}',
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: scheme.onSurface,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                AwmcNoticeBanner(text: l.cabinetCompareHint),
                                if (more) ...[
                                  const SizedBox(height: 8),
                                  AwmcNoticeBanner(
                                    icon: Icons.layers_outlined,
                                    text: l.cabinetPartial,
                                    color: scheme.primary,
                                  ),
                                ],
                                if (!started || more) ...[
                                  const SizedBox(height: 12),
                                  AwmcPrimaryButton(
                                    icon: more
                                        ? Icons.expand_more_rounded
                                        : Icons.compare_arrows_rounded,
                                    label: more ? l.cabinetNext : l.flowCompare,
                                    onPressed: _busy ? null : _read,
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
                          if (started) ...[
                            const SizedBox(height: AppDesignTokens.cardGap),
                            AppCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  AppSectionHeader(
                                    title: l.flowSharedCharts,
                                    trailing: AppBadge(
                                      text: '${_matches.length}',
                                      background: AppSurfaces.inset(context),
                                      foreground: scheme.onSurfaceVariant,
                                    ),
                                    padding: const EdgeInsets.only(bottom: 10),
                                  ),
                                  Row(
                                    children: [
                                      _statBox(
                                        context,
                                        label: l.flowMyWins,
                                        value: '$wins',
                                        valueColor: okColor,
                                      ),
                                      const SizedBox(width: 8),
                                      _statBox(
                                        context,
                                        label: l.flowFriendSWins,
                                        value: '$losses',
                                        valueColor: scheme.error,
                                      ),
                                      const SizedBox(width: 8),
                                      _statBox(
                                        context,
                                        label: l.flowSameScore,
                                        value: '$draws',
                                        valueColor: scheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                  if (wins + losses > 0) ...[
                                    const SizedBox(height: 12),
                                    SplitBar(
                                      fraction: wins / (wins + losses),
                                      primary: okColor,
                                      secondary:
                                          scheme.error.withValues(alpha: 0.72),
                                      height: 8,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_matches.isNotEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter,
                        0,
                        AppDesignTokens.gutter,
                        bottomPadding,
                      ),
                      sliver: SliverList.builder(
                        itemCount: _matches.length,
                        itemBuilder: (context, i) =>
                            _matchCard(context, _matches[i]),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.only(bottom: bottomPadding),
                    ),
                ],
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
      if (!mounted || qr == null || ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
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
    final scheme = Theme.of(context).colorScheme;
    final okColor = AwmcUi.okColor(context);
    final mine = double.tryParse('${widget.mine?['achievements']}');
    final dx =
        int.tryParse('${widget.mine?['dxScore'] ?? widget.mine?['dx_score']}');
    final base = _result?['achievement'];
    final baseDx = _result?['dxScore'];
    final delta = mine != null && mine.isFinite && base is int
        ? (mine * 10000).round() - base
        : null;
    final dxDelta = dx != null && baseDx is int ? dx - baseDx : null;
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AwmcIconBadge(
                icon: Icons.analytics_outlined,
                size: 36,
                iconSize: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l.cabinetBenchmark,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 34,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                  ),
                  onPressed: _busy ? null : _query,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                  label: Text(
                    l.officialSearchAction,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          if (_busy) ...[
            const SizedBox(height: 10),
            const AwmcProgressBar(),
          ],
          if (_error != null) ...[
            const SizedBox(height: 10),
            AwmcErrorBanner(_error!),
          ],
          if (base is int || baseDx is int) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (base is int)
                        Expanded(
                          child: StatTile(
                            label: l.cabinetAchievement,
                            value: _percent(base),
                            valueSize: 16,
                          ),
                        ),
                      if (base is int && baseDx is int)
                        const SizedBox(width: 12),
                      if (baseDx is int)
                        Expanded(
                          child: StatTile(
                            label: 'DX',
                            value: '$baseDx',
                            valueSize: 16,
                          ),
                        ),
                    ],
                  ),
                  if (delta != null || dxDelta != null) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Divider(height: 1, color: scheme.outlineVariant),
                    ),
                    Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          l.cabinetGap,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (delta != null)
                          Text(
                            _signedPercent(delta),
                            style: AppTheme.number(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: delta > 0
                                  ? okColor
                                  : delta < 0
                                      ? scheme.error
                                      : scheme.onSurfaceVariant,
                            ),
                          ),
                        if (dxDelta != null)
                          Text(
                            'DX ${dxDelta > 0 ? '+' : ''}$dxDelta',
                            style: AppTheme.number(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: dxDelta > 0
                                  ? okColor
                                  : dxDelta < 0
                                      ? scheme.error
                                      : scheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
