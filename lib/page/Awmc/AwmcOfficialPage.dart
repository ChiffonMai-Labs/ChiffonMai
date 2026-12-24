import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcQueryCache.dart';
import '../../service/AWMC/AwmcQuickIdentityStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../service/AWMC/CabinetSection.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTaskActivity.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import 'AwmcUi.dart';

String _time(int ms) => DateTime.fromMillisecondsSinceEpoch(ms)
    .toLocal()
    .toString()
    .substring(0, 16);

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
  final _lastParams = <OfficialQuery, String>{};
  bool _busy = true;
  String? _error;
  String _word = '';
  int _offset = 0;
  int _firstPage = 1;
  static const _pageLimit = 10;
  final _previous = <int>[];
  final _pages = <int, _Result>{};

  @override
  void initState() {
    super.initState();
    if (!widget.knowledge) AwmcQuickIdentityStore.changes.addListener(_reset);
    _restore();
  }

  @override
  void dispose() {
    AwmcQuickIdentityStore.changes.removeListener(_reset);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _reset() {
    if (mounted) {
      setState(() {
        _results.clear();
        _params.clear();
        _lastParams.clear();
        _input.clear();
        _busy = true;
        _error = context.l10n.fullSyncChanged;
      });
      _restore();
    }
  }

  AwmcQueryCache get _cache =>
      widget.knowledge ? AwmcQueryCache.knowledge : AwmcQueryCache.official;

  Future<void> _restore() async {
    final revision = AwmcQuickIdentityStore.revision;
    final saved = await _cache.read(revision);
    if (!mounted ||
        (!widget.knowledge && revision != AwmcQuickIdentityStore.revision))
      return;
    setState(() {
      _busy = false;
      final entries = saved?['entries'];
      if (entries is! List) return;
      for (final entry in entries.whereType<Map>()) {
        final rows = entry['rows'];
        final time = entry['time'];
        final next = entry['next'];
        if (rows is! List ||
            rows.any((row) => row is! Map) ||
            time is! int ||
            time <= 0 ||
            time > 8640000000000000 ||
            (next != null && next is! int)) continue;
        final page = (rows: rows.cast<Map>(), next: next as int?, time: time);
        if (widget.knowledge) {
          final word = saved?['word'];
          final offset = entry['offset'];
          if (word is! String || word.isEmpty || offset is! int || offset < 0)
            continue;
          _word = word;
          _pages[offset] = page;
        } else {
          final mode = OfficialQuery.values.asNameMap()[entry['mode']];
          final param = entry['param'];
          if (mode == null || param is! String) continue;
          _mode = mode;
          _params[mode] = _lastParams[mode] = param;
          _results[(mode, param)] = page;
        }
      }
      if (_pages.isNotEmpty) {
        final first = saved?['firstPage'];
        if (first is int && first > 0) _firstPage = first;
        final offset = saved?['offset'];
        _offset = offset is int && _pages.containsKey(offset)
            ? offset
            : _pages.keys.last;
        _previous.addAll(_pages.keys.takeWhile((key) => key != _offset));
      }
      _input.text = widget.knowledge ? _word : _params[_mode] ?? '';
    });
  }

  Map<String, Object?> _encodePage(_Result page) => {
        'rows': page.rows,
        'next': page.next,
        'time': page.time,
      };

  Future<void> _save(int revision) async {
    // 仅保留最近一次搜索的有限页数，翻回前页后仍可直接向后浏览。
    final skip = (_previous.length + 1 - _pageLimit).clamp(0, _previous.length);
    final saved = await _cache.save(
        revision,
        widget.knowledge
            ? {
                'word': _word,
                'firstPage': _firstPage + skip,
                'offset': _offset,
                'entries': [
                  for (final entry in _pages.entries.skip(skip).take(_pageLimit))
                    {'offset': entry.key, ..._encodePage(entry.value)},
                ],
              }
            : {
                'entries': [
                  for (final entry in _lastParams.entries)
                    {
                      'mode': entry.key.name,
                      'param': entry.value,
                      ..._encodePage(_results[(entry.key, entry.value)]!)
                    },
                ],
              });
    if (!saved &&
        mounted &&
        (widget.knowledge || revision == AwmcQuickIdentityStore.revision)) {
      setState(() => _error = context.l10n.awmcQueryCacheSaveFailed);
    }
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
    if (_pages.containsKey(offset))
      unawaited(_save(AwmcQuickIdentityStore.revision));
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
        // 审计记录失败不丢弃本次查询结果。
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
        _lastParams.remove(mode);
        _lastParams[mode] = text;
      } else {
        if (next == null) {
          _pages.clear();
          _previous.clear();
          _offset = 0;
          _firstPage = 1;
          _word = text;
        } else {
          _move(next);
        }
        _pages[_offset] = page;
      }
      await _save(revision);
    } catch (_) {
      if (current()) {
        _error = search ? l.featureOperationFailed : l.communityFailed;
      }
    } finally {
      finish();
      if (mounted && (search || revision == AwmcQuickIdentityStore.revision)) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _item(BuildContext context, Map row) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final category = row['category']?.toString();
    final name = row['name']?.toString();
    final id = row['id'];
    final rank = row['rank'];
    final rankNum = rank is num ? rank.toInt() : int.tryParse('$rank');
    final isTop = rankNum != null && rankNum >= 1 && rankNum <= 3;
    final extraParts = [
      if (row['score'] != null) '${l.officialTotal} ${row['score']}',
      if (row['status'] != null) '${l.cabinetDataStatus} ${row['status']}',
      if (row['start'] != null) '${l.communityStart} ${row['start']}',
      if (row['end'] != null) '${l.communityEnd} ${row['end']}',
    ];

    if (category != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppBadge(
                text: category,
                background: scheme.primary.withValues(alpha: 0.12),
                foreground: scheme.primary,
                numeric: false,
                fontSize: 11,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name ?? (id != null ? '#$id' : '—'),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              if (id != null && name != null) ...[
                const SizedBox(width: 8),
                AppBadge(
                  text: '#$id',
                  background: AppSurfaces.inset(context),
                  foreground: scheme.onSurfaceVariant,
                  fontSize: 11,
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (rank != null) ...[
              Container(
                constraints: const BoxConstraints(minWidth: 38),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isTop
                      ? scheme.primary.withValues(alpha: 0.14)
                      : AppSurfaces.inset(context),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '#$rank',
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: isTop ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name ?? (id != null ? '#$id' : extraParts.join(' · ')),
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  if (extraParts.isNotEmpty || (name != null && id != null)) ...[
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (name != null && id != null)
                          AppBadge(
                            text: '#$id',
                            background: AppSurfaces.inset(context),
                            foreground: scheme.onSurfaceVariant,
                            fontSize: 10.5,
                          ),
                        if (row['score'] != null)
                          AppBadge(
                            text: '${l.officialTotal} ${row['score']}',
                            background:
                                scheme.primary.withValues(alpha: 0.10),
                            foreground: scheme.primary,
                            fontSize: 11,
                          ),
                        if (row['status'] != null)
                          AppBadge(
                            text: '${l.cabinetDataStatus} ${row['status']}',
                            background: AppSurfaces.inset(context),
                            foreground: scheme.onSurfaceVariant,
                            numeric: false,
                            fontSize: 11,
                          ),
                        if (row['start'] != null || row['end'] != null)
                          Text(
                            [
                              if (row['start'] != null)
                                '${l.communityStart} ${row['start']}',
                              if (row['end'] != null)
                                '${l.communityEnd} ${row['end']}',
                            ].join(' · '),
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
          ],
        ),
      ),
    );
  }

  Widget _pager(BuildContext context, _Result page) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: l.flowPrevious,
            onPressed: _busy || _previous.isEmpty
                ? null
                : () => _move(_previous.last, back: true),
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Text(
              '${_previous.length + _firstPage}',
              textAlign: TextAlign.center,
              style: AppTheme.number(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: l.flowNext,
            onPressed:
                _busy || page.next == null ? null : () => _run(next: page.next),
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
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
    final hintStyle = TextStyle(
      fontSize: 12,
      color: scheme.onSurfaceVariant,
      height: 1.45,
    );
    final bottomPadding = 24 +
        MediaQuery.paddingOf(context).bottom +
        MediaQuery.viewInsetsOf(context).bottom;

    return BackgroundPageScaffold(
      title: search ? l.officialKnowledge : l.officialTitle,
      contentPadding: EdgeInsets.zero,
      actions: [
        IconButton(
          tooltip: l.officialGateway,
          icon: const Icon(Icons.monitor_heart_outlined, size: 20),
          onPressed: _busy
              ? null
              : () {
                  FocusManager.instance.primaryFocus?.unfocus();
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const AwmcStatusPage()));
                },
        ),
      ],
      child: CustomScrollView(
        controller: _scroll,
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
                  if (!search) ...[
                    AnimatedChoiceBar<OfficialQuery>(
                      values: OfficialQuery.values,
                      value: _mode,
                      label: _label,
                      onChanged: _busy
                          ? null
                          : (v) {
                              if (v == _mode) return;
                              FocusManager.instance.primaryFocus?.unfocus();
                              setState(() {
                                _params[_mode] = text;
                                _mode = v;
                                _input.text = _params[v] ?? '';
                                _error = null;
                              });
                            },
                    ),
                    const SizedBox(height: AppDesignTokens.cardGap),
                  ],
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSectionHeader(
                          title: search ? l.officialKnowledge : _label(_mode),
                          subtitle: search ? null : l.officialHint,
                          padding: const EdgeInsets.only(bottom: 12),
                        ),
                        if (search || _mode != OfficialQuery.events) ...[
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
                              filled: true,
                              fillColor: AppSurfaces.inset(context),
                              prefixIcon: Icon(
                                search
                                    ? Icons.search_rounded
                                    : Icons.tag_rounded,
                                size: 20,
                              ),
                              suffixIcon: _input.text.isNotEmpty && !_busy
                                  ? IconButton(
                                      icon: const Icon(Icons.clear_rounded,
                                          size: 18),
                                      onPressed: () => setState(() {
                                        _input.clear();
                                        _error = null;
                                      }),
                                    )
                                  : null,
                            ).insetLabel(context),
                            onChanged: (_) => setState(() => _error = null),
                            onSubmitted: (_) {
                              if (search) {
                                _run();
                              } else {
                                FocusManager.instance.primaryFocus?.unfocus();
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          Text(
                            search
                                ? l.officialSearchHint
                                : _mode == OfficialQuery.competition
                                    ? l.officialParams
                                    : l.officialUnknown,
                            style: hintStyle,
                          ),
                        ],
                        if (!search) ...[
                          if (_mode != OfficialQuery.events)
                            const SizedBox(height: 10),
                          AwmcNoticeBanner(text: l.communityNotice),
                        ],
                        const SizedBox(height: 12),
                        AwmcPrimaryButton(
                          icon: search
                              ? Icons.search_rounded
                              : Icons.qr_code_scanner_rounded,
                          label: search
                              ? l.officialSearchAction
                              : l.flowEnterCabinetQRCode,
                          onPressed: _busy ? null : () => _run(),
                        ),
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
                  if (page != null) ...[
                    const SizedBox(height: AppDesignTokens.cardGap),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              l.awmcLastFetchedTime(_time(page.time)),
                              style: hintStyle,
                            ),
                          ),
                          AppBadge(
                            text: '${rows.length}',
                            background: AppSurfaces.card(context),
                            foreground: scheme.onSurfaceVariant,
                            fontSize: 11,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (page != null && rows.isEmpty)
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
                    icon: search
                        ? Icons.search_off_rounded
                        : Icons.inbox_outlined,
                    message: l.flowNoData,
                  ),
                ),
              ),
            )
          else if (rows.isNotEmpty) ...[
            SliverPadding(
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                0,
                AppDesignTokens.gutter,
                search && (_previous.isNotEmpty || page?.next != null)
                    ? 4
                    : bottomPadding,
              ),
              sliver: SliverList.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) => _item(context, rows[index]),
              ),
            ),
            if (search && page != null && (_previous.isNotEmpty || page.next != null))
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  AppDesignTokens.gutter,
                  4,
                  AppDesignTokens.gutter,
                  bottomPadding,
                ),
                sliver: SliverToBoxAdapter(
                  child: _pager(context, page),
                ),
              ),
          ] else
            SliverPadding(
              padding: EdgeInsets.only(bottom: bottomPadding),
            ),
        ],
      ),
    );
  }
}

class AwmcStatusPage extends StatefulWidget {
  const AwmcStatusPage({super.key});
  @override
  State<AwmcStatusPage> createState() => _AwmcStatusPageState();
}

class _AwmcStatusPageState extends State<AwmcStatusPage>
    with SingleTickerProviderStateMixin {
  bool _busy = false;
  bool _dependenciesReady = false;
  AwmcCallResult? _status;
  late final AnimationController _placeholderPulse = AnimationController(
    vsync: this,
    lowerBound: 0.45,
    upperBound: 1.0,
    value: 1.0,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _dependenciesReady = true;
    _syncPlaceholderPulse();
  }

  @override
  void dispose() {
    _placeholderPulse.dispose();
    super.dispose();
  }

  /// 仅在首次加载占位且未开启减少动态效果时运行呼吸动画，数据到达后停掉 ticker。
  void _syncPlaceholderPulse() {
    // initState 中调用 _refresh() 时依赖尚未就绪，避免提前访问 MediaQuery 触发断言。
    if (!_dependenciesReady || !mounted) return;
    final shouldAnimate = _status == null &&
        _busy &&
        !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate) {
      if (!_placeholderPulse.isAnimating) {
        _placeholderPulse.repeat(reverse: true);
      }
    } else if (_placeholderPulse.isAnimating) {
      _placeholderPulse.stop();
      _placeholderPulse.value = 1.0;
    }
  }

  Future<void> _refresh() async {
    if (_busy) return;
    setState(() => _busy = true);
    if (mounted) _syncPlaceholderPulse();
    try {
      final response = await AwmcApiService.gatewayStatus();
      if (mounted) setState(() => _status = response);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _syncPlaceholderPulse();
      }
    }
  }

  /// 统一的脉冲骨架条：放在卡片白底上用 inset，放在凹槽子卡里用 track 以保持层次对比。
  Widget _skeletonBar(
    BuildContext context, {
    double? width,
    required double height,
    double? radius,
    bool onInset = false,
  }) {
    final r = radius ?? height / 2;
    return FadeTransition(
      opacity: _placeholderPulse,
      child: Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: onInset ? AppSurfaces.track(context) : AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(r),
        ),
      ),
    );
  }

  /// 全站失败率子卡片占位：保留真实分组标题与指标标签，仅对异步数值做脉冲占位。
  Widget _loadingRateCard(BuildContext context, String title) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    Widget metricPlaceholder(String label) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 5),
              _skeletonBar(context, width: 40, height: 14, onInset: true),
            ],
          ),
        );

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              _skeletonBar(context, width: 56, height: 20, onInset: true),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              metricPlaceholder(l.officialCalls),
              metricPlaceholder(l.officialBusiness),
              metricPlaceholder(l.officialServer),
            ],
          ),
        ],
      ),
    );
  }

  Widget _rateCard(BuildContext context, String title, Object? data) {
    final l = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (data is! Map ||
        data['calls'] is! int ||
        data['business'] is! int ||
        data['server'] is! int) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            Text(
              l.flowStatisticsUnavailable,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      );
    }
    final int calls = data['calls'];
    final int business = data['business'];
    final int server = data['server'];
    final rate = calls == 0 ? null : (business + server) * 100 / calls;
    final Color rateColor = rate == null
        ? scheme.onSurfaceVariant
        : rate < 5
            ? AwmcUi.okColor(context)
            : rate < 20
                ? AppColors.warningOrange(theme.brightness)
                : scheme.error;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                rate == null ? '—' : '${rate.toStringAsFixed(2)}%',
                style: AppTheme.number(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: rateColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (calls == 0)
            Text(
              l.officialNoSamples,
              style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
            )
          else
            Row(
              children: [
                Expanded(
                  child: StatTile(
                    label: l.officialCalls,
                    value: '$calls',
                    valueSize: 14,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: l.officialBusiness,
                    value: '$business',
                    valueSize: 14,
                  ),
                ),
                Expanded(
                  child: StatTile(
                    label: l.officialServer,
                    value: '$server',
                    valueSize: 14,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final response = _status;
    final data = response?.ok == true && response?.businessData is Map
        ? response!.businessData as Map
        : const {};
    final stats = data['global'];
    final online = data['connected'] == true;
    final features = data['features'];
    final versionText = data['version']?.toString().trim() ?? '';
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
    final enabledCount = features is Map
        ? labels.keys
            .where((k) => features[k] == true && (!hold || k == 'knowledge'))
            .length
        : 0;
    final entries = labels.entries.toList(growable: false);
    final isInitialLoading = response == null && _busy;
    final isInitialFailed = response == null && !_busy;
    // AnimatedSize 不能传 Duration.zero，减少动态效果时用 1 微秒兜底。
    const instant = Duration(microseconds: 1);
    final motion =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    final sizeMotion = motion == Duration.zero ? instant : motion;

    Widget statusOverviewBody() {
      if (isInitialLoading) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AwmcIconBadge(
                  icon: Icons.cloud_sync_outlined,
                  color: scheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.flowCheckingAWMCGateway2,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _skeletonBar(context, width: 140, height: 12),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _skeletonBar(
                  context,
                  width: 56,
                  height: 22,
                  radius: AppDesignTokens.radiusPill,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: _skeletonBar(
                context,
                height: 14,
                onInset: true,
              ),
            ),
          ],
        );
      }
      if (isInitialFailed) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                AwmcIconBadge(
                  icon: Icons.cloud_off_outlined,
                  color: scheme.error,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    l.officialDown,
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
            AwmcNoticeBanner(
              icon: Icons.pause_circle_outline_rounded,
              text: l.officialHold,
            ),
          ],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AwmcIconBadge(
                icon: online
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                color: online ? AwmcUi.okColor(context) : scheme.error,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      online ? l.officialUp : l.officialDown,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (data['checkedAt'] is int) ...[
                      const SizedBox(height: 2),
                      Text(
                        l.awmcLastFetchedTime(_time(data['checkedAt'])),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (versionText.isNotEmpty) ...[
                const SizedBox(width: 8),
                AppBadge(
                  text: versionText,
                  background: AppSurfaces.inset(context),
                  foreground: scheme.onSurface,
                  fontSize: 11.5,
                ),
              ],
            ],
          ),
          if (response!.maintenance) ...[
            const SizedBox(height: 12),
            AwmcErrorBanner(response.displayMessage),
          ],
          const SizedBox(height: 12),
          AwmcNoticeBanner(
            icon: hold
                ? Icons.pause_circle_outline_rounded
                : Icons.verified_user_outlined,
            text: hold ? l.officialHold : l.officialScanNote,
          ),
        ],
      );
    }

    return BackgroundPageScaffold(
      title: l.officialGateway,
      contentPadding: EdgeInsets.zero,
      actions: [
        IconButton(
          tooltip: l.flowRefresh,
          onPressed: _busy ? null : _refresh,
          icon: _busy
              ? const ExpressiveLoadingIndicator(size: 18)
              : const Icon(Icons.refresh_rounded, size: 20),
        ),
      ],
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          4,
          AppDesignTokens.gutter,
          24 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          AppCard(
            child: ClipRect(
              child: AnimatedSize(
                duration: sizeMotion,
                curve: AppDesignTokens.emphasizedCurve,
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: double.infinity,
                  child: FadeSwitcher(
                    value: isInitialLoading
                        ? 'loading'
                        : isInitialFailed
                            ? 'failed'
                            : 'loaded',
                    alignment: AlignmentDirectional.topStart,
                    sizeFollowsCurrent: true,
                    child: statusOverviewBody(),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDesignTokens.cardGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AppSectionHeader(
                  title: l.officialStats,
                  subtitle: !isInitialLoading &&
                          stats is Map &&
                          stats['until'] is int
                      ? '${l.officialAsOf} ${_time(stats['until'])}'
                      : null,
                  padding: const EdgeInsets.only(bottom: 10),
                ),
                ClipRect(
                  child: AnimatedSize(
                    duration: sizeMotion,
                    curve: AppDesignTokens.emphasizedCurve,
                    alignment: Alignment.topCenter,
                    child: SizedBox(
                      width: double.infinity,
                      child: FadeSwitcher(
                        value: isInitialLoading
                            ? 'loading'
                            : (stats is Map ? 'stats' : 'empty'),
                        alignment: AlignmentDirectional.topStart,
                        sizeFollowsCurrent: true,
                        child: isInitialLoading
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  _loadingRateCard(context, l.officialHour),
                                  const SizedBox(height: 8),
                                  _loadingRateCard(context, l.officialWeek),
                                ],
                              )
                            : stats is Map
                                ? Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      _rateCard(
                                          context, l.officialHour, stats['hour']),
                                      const SizedBox(height: 8),
                                      _rateCard(
                                          context, l.officialWeek, stats['week']),
                                    ],
                                  )
                                : AwmcNoticeBanner(
                                    text: l.flowStatisticsUnavailable,
                                  ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (isInitialLoading || features is Map) ...[
            const SizedBox(height: AppDesignTokens.cardGap),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppSectionHeader(
                    title: 'DX 2027',
                    trailing: AppBadge(
                      text: isInitialLoading
                          ? '— / ${labels.length}'
                          : '$enabledCount / ${labels.length}',
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                    padding: const EdgeInsets.only(bottom: 6),
                  ),
                  for (final (i, e) in entries.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        color: scheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              e.value,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          FadeSwitcher(
                            value: isInitialLoading
                                ? 'loading'
                                : (features is Map &&
                                    features[e.key] == true &&
                                    (!hold || e.key == 'knowledge')),
                            alignment: AlignmentDirectional.centerEnd,
                            child: isInitialLoading
                                ? _skeletonBar(
                                    context,
                                    width: 62,
                                    height: 24,
                                    radius: AppDesignTokens.radiusPill,
                                  )
                                : AwmcStatusPill(
                                    label: features is Map &&
                                            features[e.key] == true &&
                                            (!hold || e.key == 'knowledge')
                                        ? l.officialEnabled
                                        : l.officialDisabled,
                                    positive: features is Map &&
                                        features[e.key] == true &&
                                        (!hold || e.key == 'knowledge'),
                                  ),
                          ),
                        ],
                      ),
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
