import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import '../Awmc/AwmcPersonalPage.dart';
import 'package:my_first_flutter_app/l10n/FeatureLocalizations.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/manager/DivingFish/ProberException.dart';
import 'package:my_first_flutter_app/service/Score/FriendCompareService.dart';
import 'package:my_first_flutter_app/service/Score/RivalSnapshotStore.dart';
import 'package:my_first_flutter_app/service/Score/FriendCompareExportService.dart';
import 'package:my_first_flutter_app/service/System/BackgroundExportService.dart';
import 'package:my_first_flutter_app/entity/Score/FriendComparisonResult.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/ExportQualitySelector.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import '../../service/GainRecommend/ScoreInsights.dart';
import '../Best50/CooperativeBest50Page.dart';
import 'package:my_first_flutter_app/utils/ColorUtil.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ExternalUrlPolicy.dart';
import 'package:my_first_flutter_app/utils/ExternalLaunchUtil.dart';
import '../song_info/SongInfoPage.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/MarqueeText.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ErrorMessageDialog.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class FriendComparePage extends StatefulWidget {
  const FriendComparePage({super.key});

  @override
  State<FriendComparePage> createState() => _FriendComparePageState();
}

class _FriendComparePageState extends State<FriendComparePage> {
  final FriendCompareService _service = FriendCompareService();
  final TextEditingController _qqController = TextEditingController();

  /// 我的成绩固定用当前数据源。
  final RefreshDataSource _mySource = CurrentDataSourceNotifier.instance.value;

  /// 好友的数据源，可以和我的不同。水鱼和 AWMC NET 按 QQ 号查，落雪按好友码查。
  late RefreshDataSource _friendSource = _mySource;

  bool _isLoading = false;
  ComparisonResult? _result;
  String? _errorMessage;
  AppError? _error;
  // ignore: unused_field
  String? _currentFriendQQ;

  // 筛选和分页
  int? _filterLevelIndex; // null=全部, 0-4=指定难度
  String? _filterResult; // null=全部, 'win'=我赢, 'tie'=平局, 'lose'=好友赢
  static const int _pageSize = 20;
  int _displayCount = _pageSize;

  // 历史记录
  List<Map<String, dynamic>> _history = [];

  // 当前保存的对战好友 ID 集合
  Set<String> _savedRivalIds = const {};

  @override
  void initState() {
    super.initState();
    RivalSnapshotStore.instance.revision.addListener(_loadSavedRivals);
    _loadCachedQQ();
    _loadHistory();
    _loadSavedRivals();
  }

  Future<void> _loadSavedRivals() async {
    final rivals = await RivalSnapshotStore.instance.listRivals();
    if (!mounted) return;
    setState(() => _savedRivalIds = rivals.map((r) => r.id).toSet());
  }

  Future<void> _pinAsRival(ComparisonResult result) async {
    final friendId = (_currentFriendQQ ?? _qqController.text).trim();
    if (friendId.isEmpty) return;
    final saved = await RivalSnapshotStore.instance.saveFromComparison(
      friendId: friendId,
      friendSourceKey: _friendSource.key,
      comparison: result,
    );
    if (!mounted) return;
    setState(() => _savedRivalIds = {..._savedRivalIds, saved.id});
    AppToast.show(
      context.l10n.rivalSavedToast(result.friendNickname),
      tone: AppToastTone.success,
    );
  }

  Future<void> _openRivalManager() async {
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _RivalManagerSheet(),
    );
    if (mounted) await _loadSavedRivals();
  }

  Future<void> _loadCachedQQ() async {
    if (_friendSource != RefreshDataSource.shuiyu) return;
    final qq = await _service.getCachedQQ();
    if (mounted && _friendSource == RefreshDataSource.shuiyu) {
      _qqController.text = qq;
    }
  }

  Future<void> _loadHistory() async {
    final history = await _service.loadHistory(source: _mySource);
    if (mounted) setState(() => _history = history);
  }

  void _selectSource(RefreshDataSource source) {
    if (source == _friendSource || _isLoading) return;
    setState(() {
      _friendSource = source;
      _result = null;
      _errorMessage = null;
      _error = null;
      _qqController.clear();
    });
    _loadCachedQQ();
  }

  String get _idLabel => _friendSource.idIsQQ
      ? context.l10n.flowQQID
      : context.l10n.flowFriendCode;

  bool get _isCrossSource => _friendSource != _mySource;

  /// 旧历史没有 friendSource，那时只能比同数据源。
  RefreshDataSource _friendSourceOf(Map<String, dynamic> entry) {
    final key = entry['friendSource'];
    return RefreshDataSource.tryFromKey(key is String ? key : null) ?? _mySource;
  }

  @override
  void dispose() {
    RivalSnapshotStore.instance.revision.removeListener(_loadSavedRivals);
    _qqController.dispose();
    super.dispose();
  }

  Future<void> _startCompare() async {
    final friendQQ = _qqController.text.trim();
    if (friendQQ.isEmpty) {
      final msg = context.l10n.flowEnterYourFriendSP02((_idLabel).toString());
      setState(() {
        _errorMessage = msg;
        _error = AppError(
          code: 'DATA-COMPARE-EMPTY-ID',
          userMessage: msg,
          stage: '校验好友标识',
          retryable: false,
        );
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _error = null;
      _result = null;
    });

    try {
      final friendSource = _friendSource;
      final result = await _service.compareWithFriend(
        friendQQ,
        mySource: _mySource,
        friendSource: friendSource,
      );
      if (mounted) {
        setState(() {
          _result = result;
          _currentFriendQQ = friendQQ;
          _isLoading = false;
          _displayCount = _pageSize;
          _filterLevelIndex = null;
          _filterResult = null;
        });
        // 保存到历史记录
        await _service.saveHistory(friendQQ, result,
            source: _mySource, friendSource: friendSource);
        _loadHistory();
      }
    } on ProberException catch (e, stack) {
      final mapped = AppErrorMapper.from(
        e,
        stack: stack,
        stage: '好友成绩对比',
        source: _friendSource.key,
      );
      if (mounted) {
        setState(() {
          _error = mapped;
          _errorMessage = ErrorRecovery.resolve(mapped, context.l10n).message;
          _isLoading = false;
        });
      }
      // 好友未授权时，自动打开绑定链接引导其授权一次
      if (e.code == 'CONSENT_REQUIRED' &&
          e.bindingUrl != null &&
          e.bindingUrl!.isNotEmpty) {
        final uri = Uri.tryParse(e.bindingUrl!);
        if (uri != null && ExternalUrlPolicy.isAllowed(uri)) {
          final opened = await ExternalLaunchUtil.open(uri);
          if (!opened && mounted) {
            await Clipboard.setData(ClipboardData(text: uri.toString()));
            if (!mounted) return;
            AppToast.showError(
              AppError(
                code: 'SYS-LAUNCH-AUTH',
                userMessage:
                    context.l10n.flowCouldNotOpenTheAuthorizationPageLink,
                stage: '打开水鱼授权页',
              ),
              stage: '打开水鱼授权页',
            );
          }
        }
      }
    } catch (e, stack) {
      final mapped = AppErrorMapper.from(
        e,
        stack: stack,
        stage: '好友成绩对比',
        source: _friendSource.key,
      );
      if (mounted) {
        setState(() {
          _error = mapped;
          _errorMessage = ErrorRecovery.resolve(mapped, context.l10n).message;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _exportResult(ComparisonResult result) async {
    final l10n = context.l10n;
    final myLabel = _isCrossSource
        ? l10n.flowMeP0(context.featureText(_mySource.shortDisplayName))
        : l10n.flowMe;
    final friendLabel = _isCrossSource
        ? '${result.friendNickname} · ${context.featureText(_friendSource.shortDisplayName)}'
        : result.friendNickname;
    final filtered = result.commonCharts.where((c) {
      if (_filterLevelIndex != null && c.levelIndex != _filterLevelIndex) {
        return false;
      }
      return _matchesResult(c, _filterResult);
    }).toList();
    final quality = await ExportQualitySelector.show(
      context,
      estimatedPngSize: ImageEncodeUtil.estimatePngSize(
        songCount: filtered.length.clamp(6, 24) + 6,
        cardsPerRow: 1,
      ),
      exportingLabel: l10n.featureFriendComparison,
      enableBest50Background: true,
      previewBuilder: (previewContext, previewQuality) =>
          FriendCompareExportService.buildExportWidget(
        previewContext,
        result: result,
        charts: filtered,
        myLabel: myLabel,
        friendLabel: friendLabel,
        theme: previewQuality.theme,
        background: previewQuality.background,
      ),
    );
    if (quality == null || !mounted) return;
    BackgroundExport.run(
      label: l10n.featureFriendComparison,
      task: (exportContext) => FriendCompareExportService.convertToImage(
        exportContext,
        result: result,
        charts: filtered,
        myLabel: myLabel,
        friendLabel: friendLabel,
        theme: quality.theme,
        background: quality.background,
        jpegQuality: quality.jpegQuality,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final result = _result;
    return BackgroundPageScaffold(
      title: context.l10n.featureFriendComparison,
      actions: [
        IconButton(
          tooltip: context.l10n.rivalManageTitle,
          icon: const Icon(Icons.star_outline_rounded, size: 20),
          onPressed: _openRivalManager,
        ),
        if (!_isLoading) const CabinetDataAction(CabinetSection.friends),
        if (result != null)
          IconButton(
            tooltip: context.l10n.flowExport,
            icon: const Icon(Icons.ios_share, size: 20),
            onPressed: () => _exportResult(result),
          ),
      ],
      resizeToAvoidBottomInset: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          4,
          AppDesignTokens.gutter,
          AppDesignTokens.gutter +
              MediaQuery.paddingOf(context).bottom +
              MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildSearchCard(),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppDesignTokens.cardGap),
              _buildErrorCard(),
            ],
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    const ExpressiveLoadingIndicator.contained(size: 48),
                    const SizedBox(height: 16),
                    Text(
                      context.l10n.flowFetchingFriendDataAndComparing,
                      style: TextStyle(
                          fontSize: 13.5, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            if (result != null) ...[
              const SizedBox(height: AppDesignTokens.cardGap),
              EntranceAnimation(
                offset: const Offset(0, 12),
                child: _buildSummaryCard(result),
              ),
              const SizedBox(height: AppDesignTokens.cardGap),
              _buildFilters(result),
              const SizedBox(height: AppDesignTokens.cardGap),
              _buildComparisonList(result),
            ],
            if (result == null && !_isLoading && _errorMessage == null) ...[
              const SizedBox(height: 20),
              if (_history.isNotEmpty) _buildHistory() else _buildEmptyState(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSearchCard() {
    final scheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      borderSide: BorderSide.none,
    );
    const sources = RefreshDataSource.values;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 4, 8),
            child: Text(
              context.l10n.flowCompareMyP0ScoresWithMyFriend(
                  (context.featureText(_mySource.displayName)).toString()),
              style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
            ),
          ),
          SegmentedTabs(
            height: 40,
            items: [
              for (final source in sources)
                SegmentedTabItem(context.featureText(source.shortDisplayName)),
            ],
            selectedIndex: sources.indexOf(_friendSource),
            onChanged: (index) => _selectSource(sources[index]),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _qqController,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _startCompare(),
                  style: AppTheme.number(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface),
                  decoration: InputDecoration(
                    hintText: context.l10n
                        .flowEnterYourFriendSP0((_idLabel).toString()),
                    isDense: true,
                    filled: true,
                    fillColor: AppSurfaces.inset(context),
                    prefixIcon: Icon(Icons.person_search_rounded,
                        size: 20, color: scheme.onSurfaceVariant),
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: border.copyWith(
                        borderSide:
                            BorderSide(color: scheme.primary, width: 2)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isLoading ? null : _startCompare,
                  child: Text(context.l10n.flowCompare),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard() {
    final scheme = Theme.of(context).colorScheme;
    final err = _error;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded,
              size: 20, color: scheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _errorMessage!,
                  style: TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: scheme.onErrorContainer),
                ),
                if (err != null) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          err.compactBadge(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onErrorContainer
                                .withValues(alpha: 0.78),
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () => showErrorMessageDialog(
                          context,
                          appError: err,
                          onRetry: _startCompare,
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.onErrorContainer,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(context.l10n.errDetails),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child:
                Icon(Icons.people_alt_rounded, size: 34, color: scheme.primary),
          ),
          const SizedBox(height: 14),
          Text(
            context.l10n.flowCompareWithAFriend,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            context.l10n.flowEnterYourFriendSP0ToCompare((_idLabel).toString(),
                (context.featureText(_friendSource.displayName)).toString()),
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13.5, height: 1.5, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(context.l10n.flowClearHistory),
        content: Text(context.l10n.flowClearAllHistory),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.featureCancel)),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(context.l10n.featureClear,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error))),
        ],
      ),
    );
    if (confirm == true) {
      await _service.clearHistory(source: _mySource);
      _loadHistory();
    }
  }

  Widget _buildHistory() {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionHeader(
          title: context.l10n.flowPastComparisons,
          trailing: TextButton(
            onPressed: _confirmClearHistory,
            child: Text(context.l10n.featureClear,
                style: TextStyle(fontSize: 13, color: scheme.error)),
          ),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final (index, entry) in _history.indexed)
                _buildHistoryItem(entry, showDivider: index > 0),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(Map<String, dynamic> h,
      {required bool showDivider}) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final qq = h['friendQQ'] ?? '';
    final nick = h['friendNickname'] ?? qq;
    final date = h['date'] ?? '';
    final common = h['commonCount'] ?? 0;
    final int win = h['myWinCount'] ?? 0;
    final int tie = h['tieCount'] ?? 0;
    final int lose = h['friendWinCount'] ?? 0;
    final friendSource = _friendSourceOf(h);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        if (_isLoading) return;
        setState(() => _friendSource = friendSource);
        _qqController.text = qq;
        _startCompare();
      },
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
        decoration: BoxDecoration(
          border: showDivider
              ? Border(top: BorderSide(color: scheme.outlineVariant))
              : null,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MarqueeText(
                    text: '$nick',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.flowP0P1P2SongsInCommon(
                        (context.featureText(friendSource.shortDisplayName))
                            .toString(),
                        (date).toString(),
                        (common).toString()),
                    style:
                        TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  StackedBar(
                    height: 6,
                    gap: 2,
                    segments: [
                      (count: win, color: AppColors.successGreen(brightness)),
                      (count: tie, color: AppColors.warningOrange(brightness)),
                      (count: lose, color: AppColors.errorRed(brightness)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '$win : $lose',
              style: AppTheme.number(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            IconButton(
              tooltip: context.l10n.flowDeleteThisRecord,
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                await _service.deleteHistory(qq,
                    source: _mySource, friendSource: friendSource);
                _loadHistory();
              },
              icon: Icon(Icons.close_rounded,
                  size: 18, color: scheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  /// 结果总览：双方 Rating、胜负比例和谱面数量。
  Widget _buildSummaryCard(ComparisonResult result) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    // 好友未公开 Rating 时是 0，这时不比较，也不显示分差
    final friendRatingKnown = result.friendRating > 0;
    final ratingDiff =
        friendRatingKnown ? result.myRating - result.friendRating : 0;

    Widget player(
            String name, int rating, bool leading, CrossAxisAlignment align) =>
        Expanded(
          child: Column(
            crossAxisAlignment: align,
            children: [
              SizedBox(
                height: 18,
                child: MarqueeText(
                  text: name,
                  style:
                      TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
                ),
              ),
              const SizedBox(height: 2),
              if (rating > 0)
                RollingNumber(
                  value: rating,
                  style: AppTheme.number(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: leading ? scheme.primary : scheme.onSurface,
                  ),
                )
              else
                Text(
                  '-',
                  style: AppTheme.number(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
        );

    Widget legend(String label, int count, Color color) => Expanded(
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 4),
                  Text(label,
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant)),
                ],
              ),
              RollingNumber(
                value: count,
                style: AppTheme.number(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ],
          ),
        );

    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              player(
                  _isCrossSource
                      ? context.l10n.flowMeP0(
                          (context.featureText(_mySource.shortDisplayName))
                              .toString())
                      : context.l10n.flowMe,
                  result.myRating,
                  ratingDiff > 0,
                  CrossAxisAlignment.start),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Column(
                  children: [
                    Text(
                      'VS',
                      style: AppTheme.number(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      !friendRatingKnown
                          ? context.l10n.flowPrivate
                          : ratingDiff == 0
                              ? context.l10n.flowSameScore
                              : '${ratingDiff > 0 ? '+' : ''}$ratingDiff',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: ratingDiff == 0
                            ? scheme.onSurfaceVariant
                            : ratingDiff > 0
                                ? AppColors.successGreen(brightness)
                                : AppColors.errorRed(brightness),
                      ),
                    ),
                  ],
                ),
              ),
              player(
                  _isCrossSource
                      ? '${result.friendNickname} · ${context.featureText(_friendSource.shortDisplayName)}'
                      : result.friendNickname,
                  result.friendRating,
                  ratingDiff < 0,
                  CrossAxisAlignment.end),
            ],
          ),
          const SizedBox(height: 14),
          StackedBar(
            segments: [
              (
                count: result.myWinCount,
                color: AppColors.successGreen(brightness)
              ),
              (
                count: result.tieCount,
                color: AppColors.warningOrange(brightness)
              ),
              (
                count: result.friendWinCount,
                color: AppColors.errorRed(brightness)
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              legend(context.l10n.flowMyWins, result.myWinCount,
                  AppColors.successGreen(brightness)),
              legend(context.l10n.flowTie, result.tieCount,
                  AppColors.warningOrange(brightness)),
              legend(context.l10n.flowFriendSWins, result.friendWinCount,
                  AppColors.errorRed(brightness)),
            ],
          ),
          if ((_currentFriendQQ ?? '').trim().isNotEmpty &&
              result.friendRecordsByKey.isNotEmpty) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: Builder(builder: (ctx) {
                final rivalId =
                    '${_friendSource.key}_${(_currentFriendQQ ?? '').trim()}';
                final saved = _savedRivalIds.contains(rivalId);
                return FilledButton.tonalIcon(
                  onPressed: () => _pinAsRival(result),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                  ),
                  icon: Icon(
                    saved ? Icons.sync_rounded : Icons.star_rounded,
                    size: 16,
                  ),
                  label: Text(
                    saved
                        ? ctx.l10n.rivalUpdateSnapshotAction
                        : ctx.l10n.rivalSetAction,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                );
              }),
            ),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: scheme.outlineVariant),
          ),
          Row(
            children: [
              Expanded(
                child: StatTile(
                    centered: true,
                    label: context.l10n.flowMyCharts,
                    value: '${result.myTotalCharts}'),
              ),
              Expanded(
                child: StatTile(
                    centered: true,
                    label: context.l10n.flowFriendSCharts,
                    value: '${result.friendTotalCharts}'),
              ),
              Expanded(
                child: StatTile(
                    centered: true,
                    label: context.l10n.flowSharedCharts,
                    value: '${result.commonCount}'),
              ),
            ],
          ),
          if (result.cooperativeBest50 case final CooperativeBest50 joint) ...[
            const SizedBox(height: 12),
            Material(
              color: AppSurfaces.inset(context),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CooperativeBest50Page(
                      result: joint,
                      mySource: _mySource.displayName,
                      friendSource: _friendSource.displayName,
                      friendName: result.friendNickname,
                    ),
                  ),
                ),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      Icon(Icons.group_outlined,
                          size: 18, color: scheme.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          context.l10n.awmcCoopBest50,
                          style: const TextStyle(
                              fontSize: 13.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${joint.baseline.raSum}',
                        style: AppTheme.number(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.chevron_right_rounded,
                          size: 18, color: scheme.onSurfaceVariant),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  static bool _matchesResult(ChartComparisonItem item, String? filter) =>
      switch (filter) {
        'win' => item.isMyWin,
        'tie' => item.isTie,
        'lose' => item.isFriendWin,
        _ => true,
      };

  /// 胜负切换（数字随难度筛选变化）+ 难度筛选。
  Widget _buildFilters(ComparisonResult result) {
    const keys = <String?>[null, 'win', 'tie', 'lose'];
    final labels = [
      context.l10n.flowAll,
      context.l10n.flowMyWins,
      context.l10n.flowTie,
      context.l10n.flowFriendSWins
    ];
    final byLevel = _filterLevelIndex == null
        ? result.commonCharts
        : result.commonCharts
            .where((c) => c.levelIndex == _filterLevelIndex)
            .toList();
    void pickLevel(int? level) => setState(() {
          _filterLevelIndex = level;
          _displayCount = _pageSize;
        });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedTabs(
          items: [
            for (var i = 0; i < keys.length; i++)
              SegmentedTabItem(
                labels[i],
                caption:
                    '${byLevel.where((c) => _matchesResult(c, keys[i])).length}',
              ),
          ],
          selectedIndex: keys.indexOf(_filterResult),
          onChanged: (i) => setState(() {
            _filterResult = keys[i];
            _displayCount = _pageSize;
          }),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            children: [
              FilterPill(
                label: context.l10n.flowAllDifficulties,
                selected: _filterLevelIndex == null,
                onTap: () => pickLevel(null),
              ),
              for (var i = 0;
                  i < ChartDifficulty.standardLabels.length;
                  i++) ...[
                const SizedBox(width: 6),
                FilterPill(
                  label: ChartDifficulty.standardLabels[i],
                  selected: _filterLevelIndex == i,
                  selectedColor: ColorUtil.getCardColor(i),
                  selectedForeground: ThemeData.estimateBrightnessForColor(
                              ColorUtil.getCardColor(i)) ==
                          Brightness.dark
                      ? Colors.white
                      : Colors.black87,
                  onTap: () => pickLevel(i),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildComparisonList(ComparisonResult result) {
    final scheme = Theme.of(context).colorScheme;
    final filtered = result.commonCharts.where((c) {
      if (_filterLevelIndex != null && c.levelIndex != _filterLevelIndex) {
        return false;
      }
      return _matchesResult(c, _filterResult);
    }).toList();
    final total = filtered.length;
    final shown = _displayCount > total ? total : _displayCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
          child: Text(
            context.l10n.flowConstantHighToLowShowingP0P1(
                (shown).toString(), (total).toString()),
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
        ),
        if (total == 0)
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              context.l10n.flowNoMatchingCharts,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: scheme.onSurfaceVariant),
            ),
          )
        else ...[
          for (var i = 0; i < shown; i++)
            Padding(
              key: ValueKey('${filtered[i].songId}-${filtered[i].levelIndex}'),
              padding: const EdgeInsets.only(bottom: 8),
              child: EntranceAnimation(
                index: i % _pageSize,
                offset: const Offset(0, 8),
                duration: const Duration(milliseconds: 300),
                child: _buildComparisonItem(filtered[i]),
              ),
            ),
          if (shown < total)
            Center(
              child: TextButton.icon(
                onPressed: () => setState(() => _displayCount += _pageSize),
                icon: const Icon(Icons.expand_more_rounded, size: 18),
                label: Text(context.l10n
                    .flowLoadMoreP0P1((shown).toString(), (total).toString())),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildComparisonItem(ChartComparisonItem item) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final diff = item.myAchievements - item.friendAchievements;
    final diffColor = item.isTie
        ? AppColors.warningOrange(brightness)
        : item.isMyWin
            ? AppColors.successGreen(brightness)
            : AppColors.errorRed(brightness);

    Widget side(String name, double achievement, String rate, bool leading,
            CrossAxisAlignment align) =>
        Expanded(
          child: Column(
            crossAxisAlignment: align,
            children: [
              Text(name,
                  style:
                      TextStyle(fontSize: 11, color: scheme.onSurfaceVariant)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${achievement.toStringAsFixed(4)}%',
                  style: AppTheme.number(
                    fontSize: 15,
                    fontWeight: leading ? FontWeight.w800 : FontWeight.w500,
                    color: leading ? scheme.onSurface : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (rate.isNotEmpty) ...[
                const SizedBox(height: 3),
                RankBadge(rank: StringUtil.formatRate(rate), fontSize: 10.5),
              ],
            ],
          ),
        );

    return AppCard(
      padding: const EdgeInsets.all(12),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SongInfoPage(
              songId: item.songId.toString(),
              initialLevelIndex: item.levelIndex,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: CoverUtil.buildCoverWidgetWithContext(
                    context, item.songId.toString(), 44),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    MarqueeText(
                      text: item.songTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        SongTypeBadge(
                            songId: item.songId.toString(), type: item.type),
                        const SizedBox(width: 4),
                        ChartDifficultyBadge(
                          levelIndex: item.levelIndex,
                          songId: item.songId.toString(),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          item.ds.toStringAsFixed(1),
                          style: AppTheme.number(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Row(
              children: [
                side(context.l10n.flowMe, item.myAchievements, item.myRate,
                    item.isMyWin || item.isTie, CrossAxisAlignment.start),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: diffColor.withValues(alpha: 0.14),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Text(
                    item.isTie
                        ? context.l10n.flowTie
                        : '${diff > 0 ? '+' : ''}${diff.toStringAsFixed(4)}%',
                    style: AppTheme.number(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: diffColor,
                    ),
                  ),
                ),
                side(
                    context.l10n.flowFriend,
                    item.friendAchievements,
                    item.friendRate,
                    item.isFriendWin || item.isTie,
                    CrossAxisAlignment.end),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// 本地对战好友管理底部面板。
class _RivalManagerSheet extends StatefulWidget {
  const _RivalManagerSheet();

  @override
  State<_RivalManagerSheet> createState() => _RivalManagerSheetState();
}

class _RivalManagerSheetState extends State<_RivalManagerSheet> {
  List<SavedRivalProfile> _rivals = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await RivalSnapshotStore.instance.listRivals();
    if (!mounted) return;
    setState(() {
      _rivals = list;
      _loading = false;
    });
  }

  Future<void> _toggle(SavedRivalProfile profile, bool enabled) async {
    await RivalSnapshotStore.instance.toggleRivalEnabled(profile.id, enabled);
    await _load();
  }

  Future<void> _remove(SavedRivalProfile profile) async {
    await RivalSnapshotStore.instance.removeRival(profile.id);
    if (!mounted) return;
    AppToast.show(context.l10n.rivalRemovedToast, tone: AppToastTone.info);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 16 + safeBottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.rivalManageTitle,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.rivalManageSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 28),
                child: Center(child: ExpressiveLoadingIndicator(size: 32)),
              )
            else if (_rivals.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  l10n.rivalManageEmpty,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: _rivals.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (ctx, index) {
                    final item = _rivals[index];
                    final source =
                        RefreshDataSource.tryFromKey(item.friendSourceKey);
                    final updated = DateTime.fromMillisecondsSinceEpoch(
                            item.updatedAtMs)
                        .toLocal()
                        .toString()
                        .substring(0, 16);
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMedium),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.nickname,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  [
                                    if (source != null)
                                      context.featureText(
                                          source.shortDisplayName),
                                    if (item.rating > 0)
                                      'R ${item.rating}',
                                    l10n.rivalManageChartCount(
                                        '${item.chartCount}'),
                                    updated,
                                  ].join(' · '),
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: item.enabled,
                            onChanged: (v) => _toggle(item, v),
                          ),
                          IconButton(
                            tooltip: l10n.rivalRemoveAction,
                            icon: Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: scheme.error,
                            ),
                            onPressed: () => _remove(item),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
