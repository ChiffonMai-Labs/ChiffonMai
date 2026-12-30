import 'dart:async';

import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../service/AWMC/AwmcNetSongService.dart';
import '../service/Account/AccountStore.dart';
import '../service/History/ChartHistoryCore.dart';
import '../service/History/ChartHistoryStore.dart';
import '../utils/AppTheme.dart';
import '../utils/AwmcIdMap.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import '../page/History/LxnsHistoryPage.dart';
import '../utils/ScoreInputValidator.dart';
import '../utils/UserProfileNotifier.dart';
import 'ExpressiveLoadingIndicator.dart';
import 'HistoryDateTimeDialog.dart';
import 'HistoryLineChart.dart';
import 'HistoryPointDelete.dart';
import '../utils/AppDesignTokens.dart';
import '../widgets/AppDialogs.dart';
import '../widgets/AppToast.dart';
import 'AppUi.dart';

/// 曲目详情页里的「这张谱面的成绩历史」区块（达成率曲线 + DX 曲线）。
///
/// 设计取舍：
///   * **没有历史就完全不占空间**（[SizedBox.shrink]）——它挂在曲目详情页上，
///     而绝大多数谱面在刚开始记录时是没有历史的，不能凭空撑出一块空白；
///   * 只有一条记录时也绘制单点曲线，让用户能直接看到当前成绩；
///   * 有基线但一次变化都还没有时，也把基线作为单个数据点绘制；
///     这样首次采集后就能看到当前成绩，不必等下一次变化。
///   * 两条曲线**切换显示**而不是叠在一张图上：达成率是 4 位小数的百分比、
///     DX 分是整数，量纲差太远，双 Y 轴在手机上读不出来；
///   * DX 分**按占理论满分的比例画**（满分 = 物量 × 3，由调用方传入）：
///     不同谱面的 DX 满分不同，直接画绝对值不可比。
///
/// 三种渲染形态各有一套内边距参数（[emptyPadding] / [textPadding] /
/// [chartPadding]），默认值就是「纯文本贴边、曲线自带间距」的老行为；
/// 曲目详情页把它做成独立卡片（[cardStyle]）时会传入一套卡片用的内边距 ——
/// **不能只给一个统一的 padding**：空形态必须保持 0 高度，否则会在页面上留白。
class ChartHistorySection extends StatefulWidget {
  const ChartHistorySection({
    super.key,
    required this.songId,
    required this.levelIndex,
    this.maxDxScore,
    this.maxAchievement = 101.0,
    this.cardStyle = false,
    this.emptyPadding = EdgeInsets.zero,
    this.textPadding = const EdgeInsets.only(top: 8),
    this.chartPadding = const EdgeInsets.only(top: 12),
  });

  final int songId;
  final int levelIndex;

  /// 该难度谱面的 DX 分理论满分（拿不到就退化成画绝对值）。
  final int? maxDxScore;

  /// 这张谱面的**达成率上限**：普通曲 101%；宴会场一个曲目里多张子谱相加，
  /// 上限 = 101 × 子谱数（2 个子谱即 202%）。
  ///
  /// 由调用方（曲目详情页）算好传进来：这里拿不到谱面物量 / ds 结构。
  /// 默认按普通曲处理 —— 缺数据时宁可放宽一点，也不能把用户挡在录入外面。
  /// 手动录入弹窗用它做合法值校验（口径见 [maxAchievementFor]）。
  final double maxAchievement;

  /// 是否给整块套一层「卡片」外观（`surface` 底色 + 圆角）。
  ///
  /// 曲目详情页把成绩趋势摆成独立板块时用 `true`，让它在视觉上和其他卡片同一档。
  final bool cardStyle;

  /// 没有任何历史（直接不渲染）时的内边距：**必须是 0**，否则会留白。
  final EdgeInsets emptyPadding;

  /// 保留给无变化基线等文字状态的内边距。
  final EdgeInsets textPadding;

  /// 画出曲线时的内边距（最完整的一种）。
  final EdgeInsets chartPadding;

  @override
  State<ChartHistorySection> createState() => _ChartHistorySectionState();
}

enum _HistoryMetric { achievement, dxScore }

class _ManualChartInput {
  const _ManualChartInput({
    required this.achievement,
    required this.dxScore,
    required this.tMs,
  });

  final double achievement;
  final int dxScore;
  final int tMs;
}

class _ChartHistorySectionState extends State<ChartHistorySection> {
  /// 变化列表默认只摆这么多条（这块挂在曲目详情页上，不能把页面撑长）。
  static const int _changeListPreview = 5;

  int _loadGeneration = 0;
  bool _loading = true;
  List<ChartHistoryEvent> _events = const [];
  ChartBaseline? _baseline;
  _HistoryMetric _metric = _HistoryMetric.achievement;

  /// 变化列表是否展开成全部（默认收起）。
  ///
  /// 为什么要能展开：**删除必须对每一个记录点都可用**，而收起状态只显示最近
  /// [_changeListPreview] 条 —— 手动补录了七八个点却删不掉最早那个，说不过去。
  bool _expandedChangeList = false;

  String? _awmcQq;
  bool _awmcSyncing = false;
  DateTime? _awmcRetryAt;
  int _awmcSyncGen = 0;

  @override
  void initState() {
    super.initState();
    CurrentDataSourceNotifier.instance.addListener(_onSourceChanged);
    UserProfileNotifier.instance.addListener(_onSourceChanged);
    AccountStore.revision.addListener(_loadAwmcAccount);
    unawaited(_loadAwmcAccount());
    _load();
  }

  @override
  void dispose() {
    CurrentDataSourceNotifier.instance.removeListener(_onSourceChanged);
    UserProfileNotifier.instance.removeListener(_onSourceChanged);
    AccountStore.revision.removeListener(_loadAwmcAccount);
    super.dispose();
  }

  void _onSourceChanged() {
    if (mounted) _load();
  }

  Future<void> _loadAwmcAccount() async {
    try {
      final accounts = await AccountStore.loadAll();
      if (!mounted) return;
      final id = accounts[RefreshDataSource.awmc.key]?.id.trim() ?? '';
      final qq = AwmcNetSongService.isQq(id) ? id : null;
      if (qq != _awmcQq) {
        setState(() => _awmcQq = qq);
      }
    } catch (_) {}
  }

  bool get _canSyncAwmcCloud =>
      _awmcQq != null && AwmcIdMap.fromSongId(widget.songId) != null;

  @override
  void didUpdateWidget(ChartHistorySection oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 切难度时要重新取这一份历史
    if (oldWidget.songId != widget.songId ||
        oldWidget.levelIndex != widget.levelIndex) {
      _expandedChangeList = false;
      _awmcSyncGen++;
      _awmcSyncing = false;
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() => _loading = true);
    try {
      final songId = widget.songId;
      final levelIndex = widget.levelIndex;
      final store = ChartHistoryStore.instance;
      final sourceKey = await ChartHistoryStore.storageKey();
      final events =
          await store.chartEvents(songId, levelIndex, sourceKey: sourceKey);
      // 没有事件时才需要基线（用来区分"没记录过"和"记录过但没变化"）
      final baseline = events.isEmpty
          ? await store.chartBaseline(songId, levelIndex, sourceKey: sourceKey)
          : null;
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _events = events;
        _baseline = baseline;
        _loading = false;
      });
    } catch (e) {
      debugPrint('[ChartHistory] 读取谱面历史失败（忽略）: $e');
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _events = const [];
        _baseline = null;
        _loading = false;
      });
    }
  }

  Future<void> _addManualPoint() async {
    // 输入框的 controller 由弹窗自己持有（见 [_ManualChartPointDialog]），
    // 这里**不要**去碰它们 —— 在 pop 那一刻就 dispose 会把弹窗的退场动画炸掉。
    final input = await showDialog<_ManualChartInput>(
      context: context,
      builder: (_) => _ManualChartPointDialog(
        maxAchievement: widget.maxAchievement,
        maxDxScore: widget.maxDxScore ?? 0,
      ),
    );
    if (!mounted || input == null) return;
    try {
      final sourceKey = await ChartHistoryStore.storageKey();
      await ChartHistoryStore.instance.recordManualChartPoint(
        songId: widget.songId,
        levelIndex: widget.levelIndex,
        achievement: input.achievement,
        dxScore: input.dxScore,
        tMs: input.tMs,
        sourceKey: sourceKey,
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        AppToast.showError(e, stage: '修改成绩历史',
            summary: context.l10n.flowCouldNotSaveHistoryP0);
      }
    }
  }

  /// 删掉某一个记录点（自动采集 / 手动补录 / 基线都按同一秒匹配）。
  ///
  /// 先弹确认框：删一个点和"清空整条曲线"是两件事，误点一下少一个点太亏。
  Future<void> _deleteEvent(ChartHistoryEvent event) async {
    final confirmed = await confirmDeleteHistoryPoint(
      context,
      pointLabel: context.l10n.flowP0AchievementP1P2(
          (_formatDate(event.tMs)).toString(),
          (event.achievement.toStringAsFixed(4)).toString(),
          (event.dxScore > 0
                  ? context.l10n.flowDXScoreP03((event.dxScore).toString())
                  : '')
              .toString()),
    );
    if (!mounted || !confirmed) return;
    try {
      final sourceKey = await ChartHistoryStore.storageKey();
      await ChartHistoryStore.instance.deleteChartPoint(
        songId: widget.songId,
        levelIndex: widget.levelIndex,
        tMs: event.tMs,
        sourceKey: sourceKey,
      );
      if (mounted) await _load();
    } catch (e) {
      if (mounted) {
        AppToast.showError(e, stage: '修改成绩历史',
            summary: context.l10n.flowCouldNotDeleteDataPointP0);
      }
    }
  }

  List<ChartHistoryEvent> get _displayEvents {
    if (_events.isNotEmpty) return _events;
    final base = _baseline;
    if (base == null) return const [];
    return [
      ChartHistoryEvent(
        tMs: base.tMs,
        achievement: base.achievement,
        dxScore: base.dxScore,
      ),
    ];
  }

  bool get _hasDisplayedDx => _displayEvents.any((e) => e.dxScore > 0);
  int? get _maxDx {
    final max = widget.maxDxScore;
    return (max != null && max > 0) ? max : null;
  }

  int get _awmcRetrySeconds {
    final ms = _awmcRetryAt?.difference(DateTime.now()).inMilliseconds ?? 0;
    return ms <= 0 ? 0 : (ms + 999) ~/ 1000;
  }

  Future<void> _syncFromAwmcCloud() async {
    final qq = _awmcQq;
    if (_awmcSyncing || qq == null || AwmcIdMap.fromSongId(widget.songId) == null) {
      return;
    }
    final l10n = context.l10n;
    final cooldownSec = _awmcRetrySeconds;
    if (cooldownSec > 0) {
      AppToast.show(l10n.awmcNetSongRetryIn('$cooldownSec'),
          tone: AppToastTone.warning);
      return;
    }
    final gen = ++_awmcSyncGen;
    setState(() => _awmcSyncing = true);
    try {
      final history = await AwmcNetSongService.publicHistory(qq, widget.songId);
      if (!mounted || gen != _awmcSyncGen) return;
      final cloudEvents =
          history[widget.levelIndex] ?? const <ChartHistoryEvent>[];
      if (cloudEvents.isEmpty) {
        AppToast.show(l10n.awmcNetSyncChartHistoryEmpty,
            tone: AppToastTone.warning);
        return;
      }
      final sourceKey = await ChartHistoryStore.storageKey();
      final added = await ChartHistoryStore.instance.recordChartHistorySeries(
        songId: widget.songId,
        levelIndex: widget.levelIndex,
        newEvents: cloudEvents,
        sourceKey: sourceKey,
      );
      if (!mounted || gen != _awmcSyncGen) return;
      await _load();
      if (!mounted || gen != _awmcSyncGen) return;
      AppToast.show(
        added > 0
            ? l10n.awmcNetSyncChartHistoryAdded('$added')
            : l10n.awmcNetSyncChartHistoryUpToDate('${cloudEvents.length}'),
        tone: AppToastTone.success,
      );
    } on AwmcNetSongException catch (error) {
      if (!mounted || gen != _awmcSyncGen) return;
      if (error.statusCode == 404) {
        AppToast.show(l10n.awmcNetSongHistoryHidden,
            tone: AppToastTone.warning);
      } else if (error.statusCode == 429) {
        final cooldown = error.retryAfter ?? const Duration(seconds: 60);
        _awmcRetryAt = DateTime.now().add(cooldown);
        AppToast.show(l10n.awmcNetSongRetryIn('${cooldown.inSeconds}'),
            tone: AppToastTone.warning);
      } else {
        AppToast.show(l10n.awmcChartUnavailable, tone: AppToastTone.error);
      }
    } catch (_) {
      if (mounted && gen == _awmcSyncGen) {
        AppToast.show(l10n.awmcChartUnavailable, tone: AppToastTone.error);
      }
    } finally {
      if (mounted && gen == _awmcSyncGen) {
        setState(() => _awmcSyncing = false);
      }
    }
  }

  Widget _buildAwmcSyncIconButton(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: context.l10n.awmcNetSyncChartHistory,
      child: PressScale(
        scale: _awmcSyncing ? 1.0 : 0.92,
        child: InkWell(
          onTap: _awmcSyncing ? null : _syncFromAwmcCloud,
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          child: Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: _awmcSyncing
                ? const ExpressiveLoadingIndicator(size: 16)
                : Icon(
                    Icons.cloud_download_outlined,
                    size: 18,
                    color: scheme.onSurfaceVariant,
                  ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const SizedBox.shrink();

    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final dark = brightness == Brightness.dark;
    final events = _displayEvents;
    if (events.isEmpty) {
      return _wrap(
        widget.textPadding,
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(
                  Icons.show_chart_rounded,
                  size: 22,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: _addManualPoint,
                    icon: const Icon(Icons.add_chart_outlined, size: 18),
                    label: Text(context.l10n.flowAddScoreHistory),
                    style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                      ),
                    ),
                  ),
                  if (CurrentDataSourceNotifier.instance.value == RefreshDataSource.luoxue)
                    LxnsHistoryButton(chart:(song:widget.songId, level:widget.levelIndex)),
                  if (_canSyncAwmcCloud) ...[
                    const SizedBox(width: 8),
                    _buildAwmcSyncIconButton(context),
                  ],
                ],
              ),
            ],
          ),
        ),
      );
    }
    final eventCountLabel = events.length == 1
        ? context.l10n.flow1DataPoint
        : context.l10n.flowP0Changes((events.length).toString());

    return _wrap(
      widget.chartPadding,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(
                  Icons.timeline_rounded,
                  size: 18,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    context.l10n
                        .flowScoreHistoryP0((eventCountLabel).toString()),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ),
              if (CurrentDataSourceNotifier.instance.value == RefreshDataSource.luoxue)
                LxnsHistoryButton(chart:(song:widget.songId, level:widget.levelIndex)),
              if (_canSyncAwmcCloud) ...[
                const SizedBox(width: 8),
                _buildAwmcSyncIconButton(context),
              ],
              const SizedBox(width: 6),
              Tooltip(
                message: context.l10n.flowAddScoreHistory,
                child: PressScale(
                  scale: 0.92,
                  child: InkWell(
                    onTap: _addManualPoint,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    child: Container(
                      width: 34,
                      height: 34,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusSmall),
                      ),
                      child: Icon(
                        Icons.add_chart_outlined,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          if (_events.length > 1 && hasRegression(_events)) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warningOrange(brightness)
                    .withValues(alpha: 0.12),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded,
                      size: 15, color: AppColors.warningOrange(brightness)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      context.l10n.flowTheCurveDropsInGameScoresKeep,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_hasDisplayedDx) ...[
            const SizedBox(height: 12),
            SegmentedTabs(
              height: 38,
              items: [
                SegmentedTabItem(context.l10n.flowAchievement2),
                SegmentedTabItem(
                  _maxDx != null
                      ? context.l10n.flowDXScoreOfMaximum
                      : context.l10n.flowDXScore2,
                ),
              ],
              selectedIndex: _metric == _HistoryMetric.achievement ? 0 : 1,
              onChanged: (idx) {
                setState(() {
                  _metric = idx == 0
                      ? _HistoryMetric.achievement
                      : _HistoryMetric.dxScore;
                });
              },
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 14, 14, 8),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            ),
            child: _buildChart(brightness, events),
          ),
          const SizedBox(height: 10),
          _buildChangeList(brightness, dark, events),
        ],
      ),
    );
  }

  /// 统一套「卡片外观 + 内边距」。
  ///
  /// 只有需要渲染时才包 `surface` 底：`_displayEvents.isEmpty`
  /// 那一支走的是 `SizedBox.shrink()`，**不会经过这里**，所以空形态既没有
  /// 背景也不占高度 —— 这正是详情页把曲线摆成独立卡片时需要的。
  Widget _wrap(EdgeInsets padding, Widget child) {
    if (!widget.cardStyle) {
      return Padding(padding: padding, child: child);
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
      ),
      child: child,
    );
  }

  Widget _buildChart(Brightness brightness, List<ChartHistoryEvent> events) {
    final maxDx = _maxDx;
    final isAch = _metric == _HistoryMetric.achievement;

    final values = [
      for (final e in events)
        isAch
            ? e.achievement
            : (maxDx != null ? e.dxScore / maxDx * 100 : e.dxScore.toDouble()),
    ];
    final minV = values.reduce((a, b) => a < b ? a : b);
    final maxV = values.reduce((a, b) => a > b ? a : b);
    // 达成率往往只差零点几，从 0 画起等于一条直线；但上下界也不能直接用
    // padded min/max（轴上会出现 98.7 / 101.2），所以对齐到整数档。
    final axis = niceAxisRange(minV, maxV);
    final bestIdx = values.indexOf(maxV);
    // 只有一个点时**必须**退回"日"：三个刻度都落在同一个点上，
    // 秒级文案（`2026/09/18 14:30:05` 这种 19 字符）会互相压字并顶出画布。
    final showTimeLabels = showSecondPrecisionAxis(
      events.first.tMs,
      events.last.tMs,
      events.length,
    );

    return HistoryLineChart(
      height: 180,
      spots: [
        for (var i = 0; i < events.length; i++) FlSpot(i.toDouble(), values[i]),
      ],
      minY: axis.min,
      maxY: axis.max,
      leftInterval: axis.interval,
      highlightIndex: bestIdx,
      interval: (events.length / 4).clamp(1, 9999),
      bottomLabel: (x) {
        final idx = x.round().clamp(0, events.length - 1);
        return showTimeLabels
            ? _formatDate(events[idx].tMs)
            : _formatShortDate(events[idx].tMs);
      },
      tooltipLabel: (index) {
        final e = events[index.clamp(0, events.length - 1)];
        final dxText = maxDx != null
            ? '${e.dxScore} / $maxDx（${(e.dxScore / maxDx * 100).toStringAsFixed(1)}%）'
            : '${e.dxScore}';
        return context.l10n.flowP0AchievementP1DXScoreP2(
            (e.tMs > 0 ? _formatDate(e.tMs) : context.l10n.flowUnknownDate)
                .toString(),
            (e.achievement.toStringAsFixed(4)).toString(),
            (dxText).toString());
      },
    );
  }

  Widget _buildChangeList(
      Brightness brightness, bool dark, List<ChartHistoryEvent> events) {
    final scheme = Theme.of(context).colorScheme;
    // 列表倒序：最近的一次在最上面
    final all = events.reversed.toList(growable: false);
    final canExpand = all.length > _changeListPreview;
    final visible = (_expandedChangeList || !canExpand)
        ? all
        : all.sublist(0, _changeListPreview);
    final isAchievement = _metric == _HistoryMetric.achievement;
    final maxDx = _maxDx;

    final valueStyle = AppTheme.number(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: scheme.onSurface,
    );
    final subStyle = AppTheme.number(
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
      color: scheme.onSurfaceVariant,
    );

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 12,
                endIndent: 12,
                color: AppSurfaces.hairline(context),
              ),
            Builder(builder: (context) {
              final e = visible[i];
              // 与更早的一次比较：`visible` 是 `all` 的前缀，所以下标可以直接用；
              // 增量一律按**完整列表**算，收起状态里最后一条才不会平白丢掉增量
              final prev = i + 1 < all.length ? all[i + 1] : null;
              final delta = prev == null
                  ? null
                  : isAchievement
                      ? e.achievement - prev.achievement
                      : e.dxScore - prev.dxScore;
              final showDelta = delta != null &&
                  (isAchievement ? delta.abs() >= 0.0001 : delta != 0);
              final isLatest = i == 0;

              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color:
                            isLatest ? scheme.primary : scheme.outlineVariant,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 日期定宽并支持大字体等比缩放，避免折行
                    SizedBox(
                      width: 114,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          e.tMs > 0
                              ? _formatDate(e.tMs)
                              : context.l10n.flowUnknownDate,
                          maxLines: 1,
                          style: AppTheme.number(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // 数值 + 增量整体缩放，给右侧删除按钮留出稳定宽度
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isAchievement)
                              Text(
                                '${e.achievement.toStringAsFixed(4)}%',
                                style: valueStyle,
                              )
                            else ...[
                              Text('${e.dxScore}', style: valueStyle),
                              if (maxDx != null) ...[
                                const SizedBox(width: 6),
                                Text(
                                  '${(e.dxScore / maxDx * 100).toStringAsFixed(2)}%',
                                  style: subStyle,
                                ),
                              ],
                            ],
                            if (showDelta) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: (delta > 0
                                          ? AppColors.successGreen(brightness)
                                          : AppColors.errorRed(brightness))
                                      .withValues(alpha: dark ? 0.20 : 0.12),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusPill),
                                ),
                                child: Text(
                                  isAchievement
                                      ? '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(4)}%'
                                      : '${delta >= 0 ? '+' : ''}${delta.toInt()}',
                                  style: AppTheme.number(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: delta > 0
                                        ? AppColors.successGreen(brightness)
                                        : AppColors.errorRed(brightness),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    HistoryPointDeleteButton(onPressed: () => _deleteEvent(e)),
                  ],
                ),
              );
            }),
          ],
          // 删点必须对每一个记录点都可用：收起时只显示最近 5 条，
          // 手动补录更多记录时必须提供展开入口。
          if (canExpand) ...[
            Divider(height: 1, color: AppSurfaces.hairline(context)),
            InkWell(
              onTap: () =>
                  setState(() => _expandedChangeList = !_expandedChangeList),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(AppDesignTokens.radiusMedium),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _expandedChangeList
                          ? context.l10n.flowCollapse
                          : context.l10n
                              .flowShowAllP0Entries((all.length).toString()),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                    const SizedBox(width: 4),
                    AnimatedRotation(
                      turns: _expandedChangeList ? 0.5 : 0,
                      duration: AppDesignTokens.motion(
                          context, AppDesignTokens.fastMotion),
                      child: Icon(
                        Icons.expand_more_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatDate(int ms) {
    if (ms <= 0) return appL10n.flowUnknownDate;
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year}/${two(d.month)}/${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  static String _formatShortDate(int ms) {
    if (ms <= 0) return '--/--';
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${d.month}/${d.day}';
  }
}

/// 「添加谱面成绩历史」弹窗本体。
///
/// ⚠️ 两个 controller 必须由**弹窗自己的 [State]** 持有并释放，不要在调用方
/// `await showDialog(...)` 之后再 dispose：`showDialog` 的 future 是
/// `Route.popped`，pop 那一刻就完成，而弹窗还要走完**退场动画**才从 overlay
/// 移除 —— 退场期间（真机上键盘收起会让弹窗重建）`TextField` 会再读一次
/// controller，于是必现「A TextEditingController was used after being
/// disposed」，紧接着框架卸载到一半就崩成一串断言
/// （`'_dependents.isEmpty': is not true` /
/// 「Tried to build dirty widget in the wrong build scope」），表现就是**红屏**。
/// 回归测试：`test/chart_history_section_test.dart` 的「取消关闭」两例。
///
/// 合法值校验（见 [checkNumberInput]）：
///   * 达成率：> 0、≤ 谱面上限（普通曲 101% / 宴会场 202%）；
///   * DX 分数：≥ 0、≤ 谱面满分（物量 × 3）；
///   * 拿不到 DX 满分时（[maxDxScore] 为 0）仅校验基础数值合法性（非负有限数字），不设人工预设上限。
class _ManualChartPointDialog extends StatefulWidget {
  const _ManualChartPointDialog({
    required this.maxAchievement,
    required this.maxDxScore,
  });

  final double maxAchievement;
  final int maxDxScore;

  @override
  State<_ManualChartPointDialog> createState() =>
      _ManualChartPointDialogState();
}

class _ManualChartPointDialogState extends State<_ManualChartPointDialog> {
  final TextEditingController _achievementController = TextEditingController();
  final TextEditingController _dxController = TextEditingController(text: '0');
  DateTime _selectedAt = DateTime.now();

  String? _achievementError;
  String? _dxError;

  @override
  void dispose() {
    _achievementController.dispose();
    _dxController.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _achievementController.text.trim().isNotEmpty &&
      _achievementError == null &&
      _dxError == null;

  /// 逐格校验，错误挂到对应的输入框上。
  ///
  /// ⚠️ **保存时也要再跑一次**：真实输入在 controller 里，只信 `onChanged`
  /// 存下来的值会出现"框里写着 100.55、存进去的是 100.5"。
  void _revalidate() {
    setState(() {
      _achievementError = checkNumberInput(
        _achievementController.text,
        limit: widget.maxAchievement,
        limitLabel: context.l10n.flowChartLimit,
      ).error;
      _dxError = checkNumberInput(
        _dxController.text,
        limit: widget.maxDxScore > 0 ? widget.maxDxScore : null,
        limitLabel: context.l10n.flowChartLimit,
        allowZero: true,
      ).error;
    });
  }

  Future<void> _pickDateTime() async {
    final picked = await showHistoryDateTimeDialog(
      context,
      initial: _selectedAt,
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedAt = picked);
  }

  void _save() {
    _revalidate();
    if (!_canSave) return;
    final achievement = double.tryParse(_achievementController.text.trim());
    // 先按 double 解再取整（与自定义 Best50 的 DX 输入同一处理）：
    // 校验是按 double 过的，这里再 `int.tryParse` 会把 "3000.5" 解析成 null，
    // 于是 DX 被静默存成 0。
    final dxScore = double.tryParse(_dxController.text.trim())?.round() ?? 0;
    if (achievement == null || achievement <= 0 || dxScore < 0) return;
    Navigator.of(context).pop(_ManualChartInput(
      achievement: achievement,
      dxScore: dxScore,
      tMs: _selectedAt.millisecondsSinceEpoch,
    ));
  }

  static String _formatDateTime(DateTime value) {
    String two(int v) => v.toString().padLeft(2, '0');
    return '${value.year}/${two(value.month)}/${two(value.day)} '
        '${two(value.hour)}:${two(value.minute)}:${two(value.second)}';
  }

  @override
  Widget build(BuildContext context) {
    return AppAlertDialog(
      title: Text(context.l10n.flowAddChartScoreHistory),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _achievementController,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              onChanged: (_) => _revalidate(),
              decoration: InputDecoration(
                labelText: context.l10n.flowAchievement3,
                helperText: limitHelperText(
                  widget.maxAchievement,
                  widget.maxAchievement > 101.0
                      ? context.l10n.flowSumOfUTAGESubcharts
                      : context.l10n.flowNormalChartLimit,
                ),
                helperMaxLines: 3,
                helperStyle: const TextStyle(fontSize: 11),
                errorText: _achievementError,
                errorMaxLines: 3,
                errorStyle: const TextStyle(fontSize: 11),
              ).insetLabel(context),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _dxController,
              keyboardType: TextInputType.number,
              onChanged: (_) => _revalidate(),
              decoration: InputDecoration(
                labelText: context.l10n.flowDXScoreOptional,
                helperText: widget.maxDxScore > 0
                    ? limitHelperText(
                        widget.maxDxScore, context.l10n.flowChartMaximumScore)
                    : null,
                helperMaxLines: 3,
                helperStyle: const TextStyle(fontSize: 11),
                errorText: _dxError,
                errorMaxLines: 3,
                errorStyle: const TextStyle(fontSize: 11),
              ).insetLabel(context),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.event_outlined),
                label: Text(_formatDateTime(_selectedAt)),
                onPressed: _pickDateTime,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.featureCancel),
        ),
        FilledButton(
          // 空值 / 非法值都不给点：弹窗里没有别的提示位，最省事的是按钮直接灰掉
          onPressed: _canSave ? _save : null,
          child: Text(context.l10n.save),
        ),
      ],
    );
  }
}
