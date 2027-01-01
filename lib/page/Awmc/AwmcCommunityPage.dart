import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/AWMC/AwmcQueryCache.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTaskActivity.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/NoRipple.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import 'AwmcUi.dart';

class AwmcCommunityPage extends StatefulWidget {
  const AwmcCommunityPage({super.key});

  @override
  State<AwmcCommunityPage> createState() => _AwmcCommunityPageState();
}

typedef _Summary = ({Object? data, int updatedAtMs});

enum _CommunityTab { mine, square, festa }

class _AwmcCommunityPageState extends State<AwmcCommunityPage> {
  _CommunityTab _tab = _CommunityTab.mine;
  bool _loading = true;
  CommunityQuery? _busy;
  String? _error;
  final _summaries = <bool, _Summary>{};
  // 单项查询单独缓存，不绑定身份，也不覆盖全面同步摘要。
  final _results = <CommunityQuery, ({Map data, DateTime time})>{};
  final _selected = <bool, CommunityQuery>{};
  String? _circleId;
  int _revision = AwmcQuickIdentityStore.revision;

  // 社团广场（只读公开摘要目录）
  final _squareSearchCtrl = TextEditingController();
  Timer? _squareDebounce;
  List<Map<String, dynamic>> _squareItems = const [];
  bool _squareLoading = false;
  bool _squareLoadedOnce = false;
  String? _squareError;
  int _squareGen = 0;

  bool get _festa => _tab == _CommunityTab.festa;

  @override
  void initState() {
    super.initState();
    AwmcQuickIdentityStore.changes.addListener(_identityChanged);
    _load();
  }

  @override
  void dispose() {
    _squareDebounce?.cancel();
    _squareSearchCtrl.dispose();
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
    final saved = await AwmcQueryCache.community.read(revision);
    if (!mounted) return;
    if (revision != AwmcQuickIdentityStore.revision) return;
    setState(() {
      _revision = revision;
      _summaries
        ..clear()
        ..addAll(summaries);
      final circle = summaries[false]?.data;
      _circleId = circle is Map ? _id(circle) : null;
      _restore(saved);
      _loading = false;
    });
  }

  void _restore(Map? saved) {
    final entries = saved?['entries'];
    if (saved == null || entries is! List) return;
    final id = _id(saved);
    final summary = _summaries[false];
    final fetched = saved['time'];
    if (fetched is! int) return;
    // 换社团时只展示较新的来源，避免将旧成员榜与新社团拼在一起。
    if (summary != null && id != _circleId) {
      if (summary.updatedAtMs >= fetched) return;
      _summaries.clear();
    }
    _circleId = id;
    for (final entry in entries.whereType<Map>()) {
      final query = CommunityQuery.values.asNameMap()[entry['query']];
      final data = entry['data'];
      final time = entry['time'];
      if (query == null ||
          data is! Map ||
          data.isEmpty ||
          time is! int ||
          time <= 0 ||
          time > 8640000000000000 ||
          (query.needsCircle && id == null)) continue;
      _results[query] =
          (data: data, time: DateTime.fromMillisecondsSinceEpoch(time));
      final isFesta = query == CommunityQuery.festa || query == CommunityQuery.game;
      _selected[isFesta] = query;
    }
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

  IconData _queryIcon(CommunityQuery query) => switch (query) {
        CommunityQuery.circle => Icons.groups_outlined,
        CommunityQuery.points => Icons.leaderboard_outlined,
        CommunityQuery.ranking => Icons.emoji_events_outlined,
        CommunityQuery.festa => Icons.celebration_outlined,
        CommunityQuery.game => Icons.flag_outlined,
      };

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

  Future<void> _loadSquare() async {
    final gen = ++_squareGen;
    final query = _squareSearchCtrl.text.trim();
    setState(() {
      _squareLoading = true;
      _squareError = null;
    });
    try {
      final response = query.isEmpty
          ? await AwmcApiService.fetchCircleDirectoryRanking(limit: 50)
          : await AwmcApiService.searchCircleDirectory(query, limit: 30);
      if (!mounted || gen != _squareGen) return;
      final business = response.businessData;
      final rawItems = business is Map ? business['items'] : null;
      if (!response.ok || rawItems is! List) {
        setState(() {
          _squareLoading = false;
          _squareLoadedOnce = true;
          _squareError = response.maintenance
              ? response.displayMessage
              : context.l10n.communitySquareLoadFailed;
        });
        return;
      }
      setState(() {
        _squareItems = rawItems
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(growable: false);
        _squareLoading = false;
        _squareLoadedOnce = true;
      });
    } catch (_) {
      if (!mounted || gen != _squareGen) return;
      setState(() {
        _squareLoading = false;
        _squareLoadedOnce = true;
        _squareError = context.l10n.communitySquareLoadFailed;
      });
    }
  }

  void _onSquareSearchChanged(String _) {
    _squareDebounce?.cancel();
    _squareDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted && _tab == _CommunityTab.square) {
        _loadSquare();
      }
    });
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
        // 日志不可用时仍显示本次查询结果。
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
        // 按成功获取的顺序恢复各页最后一次查询。
        _results.remove(query);
        _results[query] = (data: data, time: DateTime.now());
      });
      final saved = await AwmcQueryCache.community.save(revision, {
        'circleId': _circleId,
        'time': _results[query]!.time.millisecondsSinceEpoch,
        'entries': [
          for (final entry in _results.entries)
            {
              'query': entry.key.name,
              'data': entry.value.data,
              'time': entry.value.time.millisecondsSinceEpoch,
            },
        ],
      });
      if (!saved && revision == _revision && _current()) {
        setState(() => _error = l.awmcQueryCacheSaveFailed);
      }
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(() => _error = l.communityFailed);
      }
    } finally {
      finish();
      if (mounted && revision == _revision) setState(() => _busy = null);
    }
  }

  String _time(DateTime time) => context.l10n
      .awmcLastFetchedTime(time.toLocal().toString().substring(0, 16));

  Widget _overview(Map data) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final name = data['name'] ?? data['circleName'] ?? data['festaName'];
    final rank = data['rank'] ?? data['ranking'];
    final points = data['points'] ?? data['point'] ?? data['totalPoint'];
    final memberCount = data['memberCount'];
    final reward = data['received'] is bool
        ? (data['received'] == true ? l.communityReceived : l.communityPending)
        : data['reward'];
    final receivedBool =
        data['received'] is bool ? data['received'] as bool : null;

    final stats = <(String, String)>[
      if (points != null) (l.fullSyncPoints, '$points'),
      if (rank != null) (l.fullSyncRank, '#$rank'),
      if (memberCount != null) (l.communityMembers, '$memberCount'),
    ];
    final details = <(String, Object?, bool)>[
      if (_id(data) != null) ('ID', _id(data), false),
      if (reward != null) (l.communityReward, reward, true),
      if (data['start'] != null) (l.communityStart, data['start'], false),
      if (data['end'] != null) (l.communityEnd, data['end'], false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (name != null) ...[
          Row(
            children: [
              AwmcIconBadge(
                icon: _festa
                    ? Icons.celebration_outlined
                    : Icons.groups_rounded,
                color: scheme.primary,
                size: 42,
                iconSize: 22,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$name',
                      style: TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (_id(data) != null)
                      Text(
                        'ID · ${_id(data)}',
                        style: AppTheme.number(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (stats.isNotEmpty || details.isNotEmpty)
            const SizedBox(height: 12),
        ],
        if (stats.isNotEmpty)
          Row(
            children: [
              for (final (i, item) in stats.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(context),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                    child: StatTile(
                      label: item.$1,
                      value: item.$2,
                      valueSize: 16,
                      centered: true,
                    ),
                  ),
                ),
              ],
            ],
          ),
        if (details.isNotEmpty) ...[
          if (stats.isNotEmpty) const SizedBox(height: 10),
          for (final (i, entry) in details.indexed)
            if (entry.$1 != 'ID' || name == null)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
                child: Row(
                  children: [
                    Text(
                      entry.$1,
                      style: TextStyle(
                        fontSize: 13,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 16),
                    if (entry.$3)
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: AwmcStatusPill(
                            label: '${entry.$2}',
                            positive: receivedBool == true,
                            showDot: receivedBool != null,
                          ),
                        ),
                      )
                    else
                      Expanded(
                        child: Text(
                          '${entry.$2}',
                          textAlign: TextAlign.end,
                          style: entry.$1 == 'ID'
                              ? AppTheme.number(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurface,
                                )
                              : TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurface,
                                ),
                        ),
                      ),
                  ],
                ),
              ),
        ],
      ],
    );
  }

  Widget _queryTile(
    BuildContext context, {
    required CommunityQuery query,
    required bool isSelected,
  }) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final enabled =
        !_loading && _busy == null && (!query.needsCircle || _circleId != null);
    final cachedResult = _results[query];
    final hasResult = cachedResult != null;
    final borderColor = isSelected
        ? scheme.primary.withValues(alpha: 0.55)
        : Colors.transparent;

    return NoRipple(
      child: PressScale(
        scale: enabled ? 0.98 : 1.0,
        child: Opacity(
          opacity: enabled ? 1.0 : 0.55,
          child: Material(
            color: AppSurfaces.inset(context),
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
              side: BorderSide(color: borderColor, width: 1.2),
            ),
            child: InkWell(
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              onTap: !enabled
                  ? null
                  : () {
                      if (!hasResult) {
                        _query(query);
                      } else {
                        setState(() {
                          _selected[_festa] = query;
                          _error = null;
                        });
                      }
                    },
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                child: Row(
                  children: [
                    AwmcIconBadge(
                      icon: _queryIcon(query),
                      color: isSelected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                      size: 38,
                      iconSize: 19,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _label(query),
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (hasResult) ...[
                            const SizedBox(height: 2),
                            Text(
                              _time(cachedResult.time),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!hasResult)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppSurfaces.card(context),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 16,
                          color: scheme.primary,
                        ),
                      )
                    else
                      IconButton(
                        tooltip: l.flowEnterCabinetQRCode,
                        style: IconButton.styleFrom(
                          backgroundColor: AppSurfaces.card(context),
                          minimumSize: const Size(36, 36),
                          padding: EdgeInsets.zero,
                        ),
                        onPressed: _busy != null ? null : () => _query(query),
                        icon: Icon(
                          Icons.qr_code_scanner_rounded,
                          size: 17,
                          color: scheme.primary,
                        ),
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

  ({Color bg, Color fg}) _rankBadgeColors(BuildContext context, int? rankNum) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (rankNum) {
      1 => (
          bg: dark ? const Color(0xFF4A3B12) : const Color(0xFFFBEEC1),
          fg: dark ? const Color(0xFFFFD86B) : const Color(0xFF8A6500),
        ),
      2 => (
          bg: dark ? const Color(0xFF2E343D) : const Color(0xFFE7ECF2),
          fg: dark ? const Color(0xFFD5DCE6) : const Color(0xFF4A5568),
        ),
      3 => (
          bg: dark ? const Color(0xFF452C1F) : const Color(0xFFF5E3D7),
          fg: dark ? const Color(0xFFEBB08A) : const Color(0xFF8C4C27),
        ),
      _ => (
          bg: AppSurfaces.inset(context),
          fg: scheme.onSurfaceVariant,
        ),
    };
  }

  Widget _rankRow(BuildContext context, Map row, {double? maxPoints}) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final rank = row['rank'];
    final rankNum = rank is num ? rank.toInt() : int.tryParse('$rank');
    final pts = row['points'];
    final ptsNum = pts is num ? pts.toDouble() : double.tryParse('$pts');
    final prevPts = row['prevPoints'];
    final role = row['role']?.toString();
    final palette = _rankBadgeColors(context, rankNum);
    final progress = (ptsNum != null && maxPoints != null && maxPoints > 0)
        ? (ptsNum / maxPoints).clamp(0.0, 1.0)
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (rank != null) ...[
                  Container(
                    constraints: const BoxConstraints(minWidth: 38),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: palette.bg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#$rank',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: palette.fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            row['name']?.toString() ?? '—',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                          if (role != null && role.isNotEmpty)
                            AppBadge(
                              text: role,
                              background: AppSurfaces.inset(context),
                              foreground: scheme.onSurfaceVariant,
                              numeric: false,
                              fontSize: 10,
                            ),
                        ],
                      ),
                      if (prevPts != null)
                        Text(
                          '${l.communityRanking}: $prevPts ${l.fullSyncPoints}',
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (pts != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '$pts ${l.fullSyncPoints}',
                    style: AppTheme.number(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              SmoothLinearProgressIndicator(
                value: progress,
                minHeight: 5,
                color: rankNum != null && rankNum <= 3
                    ? palette.fg
                    : scheme.primary,
                backgroundColor: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(999),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSquareTab(BuildContext context, double bottomPadding) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final maxPoints = _squareItems.fold<double>(0, (acc, item) {
      final p = item['points'];
      final v = p is num ? p.toDouble() : double.tryParse('$p') ?? 0;
      return v > acc ? v : acc;
    });

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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
                _tabSelector(context),
                const SizedBox(height: AppDesignTokens.cardGap),
                AwmcNoticeBanner(
                  icon: Icons.visibility_outlined,
                  text: l.communitySquareReadonlyNotice,
                  color: scheme.primary,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _squareSearchCtrl,
                        onChanged: _onSquareSearchChanged,
                        maxLines: 1,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _loadSquare(),
                        decoration: InputDecoration(
                          hintText: l.communitySquareSearchHint,
                          prefixIcon:
                              const Icon(Icons.search_rounded, size: 20),
                          suffixIcon: ValueListenableBuilder<TextEditingValue>(
                            valueListenable: _squareSearchCtrl,
                            builder: (_, val, __) => val.text.isEmpty
                                ? const SizedBox.shrink()
                                : IconButton(
                                    icon: const Icon(Icons.close_rounded,
                                        size: 18),
                                    onPressed: () {
                                      _squareSearchCtrl.clear();
                                      _loadSquare();
                                    },
                                  ),
                          ),
                          isDense: true,
                          filled: true,
                          fillColor: AppSurfaces.card(context),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium,
                            ),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: l.flowRetry,
                      onPressed: _squareLoading ? null : _loadSquare,
                      icon: _squareLoading
                          ? const ExpressiveLoadingIndicator(size: 18)
                          : const Icon(Icons.refresh_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AppSectionHeader(
                  title: l.communitySquareRankTitle,
                  padding: EdgeInsets.zero,
                ),
                if (_squareError != null) ...[
                  const SizedBox(height: 10),
                  AwmcErrorBanner(_squareError!),
                ],
              ],
            ),
          ),
        ),
        if (_squareLoading && _squareItems.isEmpty)
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: ExpressiveLoadingIndicator.contained(size: 44),
            ),
          )
        else if (_squareItems.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.only(bottom: bottomPadding),
              child: Center(
                child: EmptyState(
                  icon: Icons.groups_outlined,
                  title: _squareSearchCtrl.text.trim().isEmpty
                      ? l.communitySquareEmpty
                      : l.communitySquareSearchEmpty,
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              0,
              AppDesignTokens.gutter,
              bottomPadding,
            ),
            sliver: SliverList.builder(
              itemCount: _squareItems.length,
              itemBuilder: (context, index) => _squareCard(
                context,
                _squareItems[index],
                displayRank: _squareItems[index]['rank'] ?? (index + 1),
                maxPoints: maxPoints > 0 ? maxPoints : null,
              ),
            ),
          ),
      ],
    );
  }

  Widget _squareCard(
    BuildContext context,
    Map<String, dynamic> item, {
    required Object displayRank,
    double? maxPoints,
  }) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final rankNum =
        displayRank is num ? displayRank.toInt() : int.tryParse('$displayRank');
    final palette = _rankBadgeColors(context, rankNum);
    final circleId = item['circleId']?.toString() ?? '';
    final name = item['name']?.toString();
    final pts = item['points'];
    final ptsNum = pts is num ? pts.toDouble() : double.tryParse('$pts');
    final members = item['memberCount'];
    final updatedAtRaw = item['updatedAt'];
    String? updatedText;
    if (updatedAtRaw is num) {
      updatedText = DateTime.fromMillisecondsSinceEpoch(updatedAtRaw.toInt())
          .toLocal()
          .toString()
          .substring(0, 16);
    } else if (updatedAtRaw is String) {
      updatedText = DateTime.tryParse(updatedAtRaw)
          ?.toLocal()
          .toString()
          .substring(0, 16);
    }
    final progress = (ptsNum != null && maxPoints != null && maxPoints > 0)
        ? (ptsNum / maxPoints).clamp(0.0, 1.0)
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 38),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: palette.bg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '#$displayRank',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: palette.fg,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (name != null && name.isNotEmpty)
                            ? name
                            : 'ID $circleId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          if (circleId.isNotEmpty)
                            Text(
                              'ID $circleId',
                              style: AppTheme.number(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          if (members != null)
                            Text(
                              '${l.communityMembers} $members',
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          if (updatedText != null)
                            Text(
                              l.communitySquareUpdatedAt(updatedText),
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (pts != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    '$pts ${l.fullSyncPoints}',
                    style: AppTheme.number(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: scheme.primary,
                    ),
                  ),
                ],
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 8),
              SmoothLinearProgressIndicator(
                value: progress,
                minHeight: 5,
                color: rankNum != null && rankNum <= 3
                    ? palette.fg
                    : scheme.primary,
                backgroundColor: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(999),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tabSelector(BuildContext context) {
    final l = context.l10n;
    return AnimatedChoiceBar<_CommunityTab>(
      values: _CommunityTab.values,
      value: _tab,
      label: (v) => switch (v) {
        _CommunityTab.mine => l.communityTabMine,
        _CommunityTab.square => l.communityTabSquare,
        _CommunityTab.festa => 'Festa',
      },
      onChanged: _loading || _busy != null
          ? null
          : (v) {
              if (v == _tab) return;
              FocusManager.instance.primaryFocus?.unfocus();
              setState(() {
                _tab = v;
                _error = null;
              });
              if (v == _CommunityTab.square && !_squareLoadedOnce) {
                _loadSquare();
              }
            },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottomPadding = 24 + MediaQuery.paddingOf(context).bottom;

    if (_tab == _CommunityTab.square) {
      return BackgroundPageScaffold(
        title: l.communityTitle,
        resizeToAvoidBottomInset: false,
        contentPadding: EdgeInsets.zero,
        child: _buildSquareTab(context, bottomPadding),
      );
    }

    final summary = _summaries[_festa];
    final selected = _selected[_festa];
    final result = _results[selected];
    final list = result?.data['rows'];
    final maxRowPoints = list is List
        ? list.whereType<Map>().fold<double>(0, (acc, row) {
            final p = row['points'];
            final v = p is num ? p.toDouble() : double.tryParse('$p') ?? 0;
            return v > acc ? v : acc;
          })
        : 0.0;
    final queries = _festa
        ? [CommunityQuery.festa, CommunityQuery.game]
        : [
            CommunityQuery.circle,
            CommunityQuery.points,
            CommunityQuery.ranking
          ];

    return BackgroundPageScaffold(
      title: l.communityTitle,
      resizeToAvoidBottomInset: false,
      contentPadding: EdgeInsets.zero,
      child: CustomScrollView(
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
                  _tabSelector(context),
                  if (summary != null) ...[
                    const SizedBox(height: AppDesignTokens.cardGap),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppSectionHeader(
                            title: l.communitySummary,
                            subtitle: _time(DateTime.fromMillisecondsSinceEpoch(
                                summary.updatedAtMs)),
                            padding: const EdgeInsets.only(bottom: 10),
                          ),
                          _overview(summary.data as Map),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: AppDesignTokens.cardGap),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSectionHeader(
                          title: _festa ? 'Festa' : l.fullSyncCircle,
                          trailing: !_festa &&
                                  _circleId != null &&
                                  _circleId !=
                                      (summary?.data as Map?)?['circleId']
                                          ?.toString()
                              ? AppBadge(
                                  text: 'ID · $_circleId',
                                  background: AppSurfaces.inset(context),
                                  foreground: scheme.onSurfaceVariant,
                                  fontSize: 11,
                                )
                              : null,
                          padding: const EdgeInsets.only(bottom: 10),
                        ),
                        AwmcNoticeBanner(text: l.communityNotice),
                        if (!_festa) ...[
                          const SizedBox(height: 8),
                          AwmcNoticeBanner(
                            icon: Icons.qr_code_2_rounded,
                            text: l.communityQrReasonNote,
                            color: scheme.secondary,
                          ),
                        ],
                        if (!_festa && !_loading && _circleId == null) ...[
                          const SizedBox(height: 8),
                          AwmcNoticeBanner(
                            icon: Icons.info_outline_rounded,
                            text: l.communityNeedId,
                            color: scheme.primary,
                          ),
                        ],
                        const SizedBox(height: 12),
                        for (final (i, q) in queries.indexed) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _queryTile(
                            context,
                            query: q,
                            isSelected: selected == q,
                          ),
                        ],
                        if (_busy != null || _loading) ...[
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
                  if (result != null) ...[
                    const SizedBox(height: AppDesignTokens.cardGap),
                    AppCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          AppSectionHeader(
                            title: '${l.communityResult} · ${_label(selected!)}',
                            subtitle: _time(result.time),
                            padding: const EdgeInsets.only(bottom: 10),
                          ),
                          _overview(result.data),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (list is List && list.isNotEmpty)
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                0,
                AppDesignTokens.gutter,
                bottomPadding,
              ),
              sliver: SliverList.builder(
                itemCount: list.length,
                itemBuilder: (context, index) => _rankRow(
                  context,
                  list[index] as Map,
                  maxPoints: maxRowPoints > 0 ? maxRowPoints : null,
                ),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.only(bottom: bottomPadding),
            ),
        ],
      ),
    );
  }
}
