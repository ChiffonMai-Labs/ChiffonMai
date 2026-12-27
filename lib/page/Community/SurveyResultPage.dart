import 'dart:async';

import 'package:flutter/material.dart';

import '../../entity/Community/AppSurvey.dart';
import '../../entity/DivingFish/Song.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssuesService.dart';
import '../../service/Community/SurveysService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/SurveySongMatcher.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../song_info/SongInfoPage.dart';
import 'SurveyFillPage.dart';
import 'SurveyUiWidgets.dart';

/// 问卷结果与答卷查看页：展示统计分布、我的答卷，并为开发者提供管理与原始答卷入口。
class SurveyResultPage extends StatefulWidget {
  final String surveyKey;
  final AppSurveySummary? initialSummary;
  final AppSurveyDetail? initialDetail;
  final bool isAdmin;

  const SurveyResultPage({
    super.key,
    required this.surveyKey,
    this.initialSummary,
    this.initialDetail,
    this.isAdmin = false,
  });

  @override
  State<SurveyResultPage> createState() => _SurveyResultPageState();
}

class _SurveyResultPageState extends State<SurveyResultPage> {
  AppSurveyDetail? _detail;
  Map<String, Map<String, Song>> _matchedSongs = const {};
  bool _loading = true;
  bool _isAdmin = false;
  AppError? _loadError;
  int _tabIndex = 0;

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.isAdmin;
    _detail = widget.initialDetail;
    _syncAdminAndLoad();
  }

  Future<void> _syncAdminAndLoad() async {
    final key = await IssuesService.instance.loadAdminKey();
    if (mounted) setState(() => _isAdmin = key != null);
    await _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final detail =
          await SurveysService.instance.fetchSurveyDetail(widget.surveyKey);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
        if (detail.stats == null && detail.myResponse != null) {
          _tabIndex = 1;
        }
      });
      unawaited(_resolveSongMatches(detail.survey.questions));
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '加载问卷结果',
                source: 'chiffonmai',
              );
      });
    }
  }

  Future<void> _resolveSongMatches(List<SurveyQuestion> questions) async {
    try {
      final matches = await SurveySongMatcher.matchQuestions(questions);
      if (!mounted || matches.isEmpty) return;
      setState(() => _matchedSongs = matches);
    } catch (_) {
      // 曲库匹配仅为视觉增强，失败不影响结果展示。
    }
  }

  void _openSongDetail(Song song) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SongInfoPage(songId: song.id),
      ),
    );
  }

  Future<void> _editMyResponse() async {
    final detail = _detail;
    if (detail == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => SurveyFillPage(
          surveyKey: detail.survey.slug,
          initialSummary: detail.survey,
          initialAnswers: detail.myResponse?.answers,
          isEditing: true,
          isAdmin: _isAdmin,
        ),
      ),
    );
    if (!mounted) return;
    await _load();
  }

  Future<void> _openAdminSheet() async {
    final survey = _detail?.survey;
    if (survey == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SurveyAdminSheet(survey: survey),
    );
    if (!mounted || result == null) return;
    if (result == 'deleted') {
      Navigator.of(context).pop('deleted');
    } else if (result is AppSurveySummary) {
      await _load();
    }
  }

  Future<void> _openRawResponsesSheet() async {
    final survey = _detail?.survey;
    if (survey == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _SurveyRawResponsesSheet(survey: survey),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final detail = _detail;
    final survey = detail?.survey ?? widget.initialSummary;
    final hasStats = detail?.stats != null;
    final hasMine = detail?.myResponse != null;
    final showTabs = hasStats && hasMine;
    final effectiveTab = !showTabs ? (hasStats ? 0 : 1) : _tabIndex;
    final canEdit = survey != null &&
        survey.isAcceptingResponses &&
        survey.allowEdit &&
        hasMine;

    return BackgroundPageScaffold(
      title: survey?.title ?? l10n.featureSurvey,
      actions: [
        if (_isAdmin && survey != null)
          IconButton(
            tooltip: l10n.surveyAdminManage,
            onPressed: _openAdminSheet,
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
        IconButton(
          tooltip: l10n.flowRetry,
          onPressed: _loading ? null : _load,
          icon: _loading && detail != null
              ? const ExpressiveLoadingIndicator(size: 20)
              : const Icon(Icons.refresh_rounded),
        ),
      ],
      child: detail == null && _loadError != null
          ? Center(
              child: EmptyState(
                error: _loadError,
                actionLabel: l10n.flowRetry,
                onAction: _load,
              ),
            )
          : detail == null
              ? _buildSkeleton()
              : Column(
                  children: [
                    if (showTabs)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppDesignTokens.gutter,
                          4,
                          AppDesignTokens.gutter,
                          8,
                        ),
                        child: SegmentedTabs(
                          items: [
                            SegmentedTabItem(l10n.surveyTabStats),
                            SegmentedTabItem(l10n.surveyTabMyResponse),
                          ],
                          selectedIndex: effectiveTab,
                          onChanged: (i) => setState(() => _tabIndex = i),
                        ),
                      ),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _load,
                        child: effectiveTab == 0
                            ? _buildStatsView(context, detail)
                            : _buildMyResponseView(context, detail),
                      ),
                    ),
                    if (canEdit)
                      BottomActionBar(
                        children: [
                          Expanded(
                            child: PressScale(
                              scale: 0.97,
                              child: FilledButton.icon(
                                onPressed: _editMyResponse,
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(46),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusMedium,
                                    ),
                                  ),
                                ),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                label: Text(
                                  l10n.surveyActionEditResponse,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
    );
  }

  Widget _buildSkeleton() {
    return SkeletonPulse(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          6,
          AppDesignTokens.gutter,
          24,
        ),
        physics: const NeverScrollableScrollPhysics(),
        children: const [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 90, height: 22),
                SizedBox(height: 12),
                SkeletonBox(width: 160, height: 32),
              ],
            ),
          ),
          SizedBox(height: AppDesignTokens.cardGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 200, height: 18),
                SizedBox(height: 14),
                SkeletonBox(height: 12),
                SizedBox(height: 12),
                SkeletonBox(height: 12),
                SizedBox(height: 12),
                SkeletonBox(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsView(BuildContext context, AppSurveyDetail detail) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final stats = detail.stats;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    if (stats == null) {
      return ListView(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          40,
          AppDesignTokens.gutter,
          24 + safeBottom,
        ),
        children: [
          EmptyState(
            icon: Icons.lock_outline_rounded,
            title: detail.survey.showResults
                ? l10n.surveyStatsSubmitFirstHint
                : l10n.surveyStatsPrivateHint,
            actionLabel: detail.survey.isAcceptingResponses &&
                    !detail.survey.hasSubmitted
                ? l10n.surveyActionStart
                : null,
            onAction: detail.survey.isAcceptingResponses &&
                    !detail.survey.hasSubmitted
                ? () {
                    Navigator.of(context).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => SurveyFillPage(
                          surveyKey: detail.survey.slug,
                          initialSummary: detail.survey,
                          isAdmin: _isAdmin,
                        ),
                      ),
                    );
                  }
                : null,
          ),
        ],
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        4,
        AppDesignTokens.gutter,
        24 + safeBottom,
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        SurveyStatusBadge(status: detail.survey.status),
                        const SizedBox(width: 8),
                        Text(
                          l10n.surveyQuestionCount(
                            '${detail.survey.questionCount}',
                          ),
                          style: AppTheme.number(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.surveyTotalResponsesLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${stats.totalResponses}',
                      style: AppTheme.number(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                        height: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
              if (_isAdmin)
                FilledButton.tonalIcon(
                  onPressed: _openRawResponsesSheet,
                  icon: const Icon(Icons.table_rows_outlined, size: 17),
                  label: Text(
                    l10n.surveyLoadRawResponses,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                ),
            ],
          ),
        ),
        for (var i = 0; i < stats.questions.length; i++) ...[
          const SizedBox(height: AppDesignTokens.cardGap),
          _buildStatQuestionCard(context, i + 1, stats.questions[i]),
        ],
      ],
    );
  }

  Widget _buildStatQuestionCard(
    BuildContext context,
    int index,
    SurveyQuestionStat stat,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final numLabel = index.toString().padLeft(2, '0');

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  numLabel,
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SurveyQuestionTypeBadge(type: stat.type),
              const Spacer(),
              Text(
                l10n.surveyAnsweredCount('${stat.answeredCount}'),
                style: AppTheme.number(
                  fontSize: 11.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            stat.title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 14),
          if (stat.type == SurveyQuestionType.single ||
              stat.type == SurveyQuestionType.multiple)
            _buildChoiceStats(context, stat)
          else if (stat.type == SurveyQuestionType.rating)
            _buildRatingStats(context, stat)
          else
            _buildTextStats(context, stat),
        ],
      ),
    );
  }

  Widget _buildChoiceStats(BuildContext context, SurveyQuestionStat stat) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    var maxCount = 0;
    for (final opt in stat.options) {
      if (opt.count > maxCount) maxCount = opt.count;
    }
    final songMap = _matchedSongs[stat.questionId];

    return Column(
      children: [
        for (var i = 0; i < stat.options.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          () {
            final opt = stat.options[i];
            final matchedSong = songMap?[opt.id];
            final isLeader = maxCount > 0 && opt.count == maxCount;
            final pct = (opt.ratio * 100).toStringAsFixed(1);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (matchedSong != null) ...[
                      GestureDetector(
                        onTap: () => _openSongDetail(matchedSong),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CoverUtil.buildCoverWidget(matchedSong.id, 38),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: matchedSong == null
                            ? null
                            : () => _openSongDetail(matchedSong),
                        child: Text(
                          opt.label,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight:
                                isLeader ? FontWeight.w700 : FontWeight.w500,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${l10n.surveyVotesCount('${opt.count}')} · $pct%',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight:
                            isLeader ? FontWeight.w800 : FontWeight.w600,
                        color: isLeader
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                SmoothLinearProgressIndicator(
                  value: opt.ratio.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: isLeader
                      ? scheme.primary
                      : scheme.primary.withValues(alpha: 0.48),
                  backgroundColor: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusPill),
                ),
              ],
            );
          }(),
        ],
      ],
    );
  }

  Widget _buildRatingStats(BuildContext context, SurveyQuestionStat stat) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Text(
                stat.answeredCount > 0 ? stat.average.toStringAsFixed(1) : '—',
                style: AppTheme.number(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  color: scheme.primary,
                  height: 1.05,
                ),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '/ ${stat.scaleMax}',
                  style: AppTheme.number(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const Spacer(),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    l10n.surveyRatingAverage,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.surveyAnsweredCount('${stat.answeredCount}'),
                    style: AppTheme.number(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (var i = stat.buckets.length - 1; i >= 0; i--) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '${stat.buckets[i].value}',
                    textAlign: TextAlign.right,
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SmoothLinearProgressIndicator(
                    value: stat.buckets[i].ratio.clamp(0.0, 1.0),
                    minHeight: 7,
                    color: scheme.primary,
                    backgroundColor: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 34,
                  child: Text(
                    '${stat.buckets[i].count}',
                    textAlign: TextAlign.right,
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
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

  Widget _buildTextStats(BuildContext context, SurveyQuestionStat stat) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final samples = stat.samples;

    if (!_isAdmin || samples == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(
              Icons.visibility_off_outlined,
              size: 16,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l10n.surveyTextPrivacyHint,
                style: TextStyle(
                  fontSize: 12.5,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (samples.isEmpty) {
      return Text(
        l10n.surveyNotAnswered,
        style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.surveyTextSamplesTitle,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: scheme.primary,
          ),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < samples.length; i++) ...[
          if (i > 0) const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  samples[i].text,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.48,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    samples[i].nickname.isEmpty
                        ? l10n.surveyAnonymousNickname
                        : samples[i].nickname,
                    if (samples[i].appVersion != null) samples[i].appVersion!,
                    if (samples[i].platform != null) samples[i].platform!,
                    if (samples[i].updatedAt != null)
                      formatSurveyDateTime(samples[i].updatedAt),
                  ].join(' · '),
                  style: AppTheme.number(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMyResponseView(BuildContext context, AppSurveyDetail detail) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final resp = detail.myResponse;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    if (resp == null) {
      return ListView(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          40,
          AppDesignTokens.gutter,
          24 + safeBottom,
        ),
        children: [
          EmptyState(
            icon: Icons.assignment_outlined,
            title: l10n.surveyMyResponseEmpty,
          ),
        ],
      );
    }

    final visibleQuestions = detail.survey.questions
        .where((q) => q.isVisibleFor(resp.answers))
        .toList(growable: false);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        4,
        AppDesignTokens.gutter,
        24 + safeBottom,
      ),
      children: [
        for (var i = 0; i < visibleQuestions.length; i++) ...[
          if (i > 0) const SizedBox(height: AppDesignTokens.cardGap),
          () {
            final q = visibleQuestions[i];
            final val = resp.answers[q.id];
            return AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        (i + 1).toString().padLeft(2, '0'),
                        style: AppTheme.number(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SurveyQuestionTypeBadge(type: q.type),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    q.title,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _buildMyAnswerValue(context, q, val),
                ],
              ),
            );
          }(),
        ],
      ],
    );
  }

  Widget _buildMyAnswerValue(
    BuildContext context,
    SurveyQuestion q,
    dynamic val,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    if (!SurveyQuestion.isAnswerFilled(val)) {
      return Text(
        l10n.surveyNotAnswered,
        style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
      );
    }

    if (q.type == SurveyQuestionType.single ||
        q.type == SurveyQuestionType.multiple) {
      final selectedIds = SurveyQuestion.selectedOptionIds(val);
      final optMap = {for (final o in q.options) o.id: o.label};
      final songMap = _matchedSongs[q.id];
      final other = SurveyQuestion.otherTextOf(val);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in selectedIds)
                () {
                  final matchedSong = songMap?[id];
                  return GestureDetector(
                    onTap: matchedSong == null
                        ? null
                        : () => _openSongDetail(matchedSong),
                    child: Container(
                      padding: EdgeInsets.fromLTRB(
                        matchedSong == null ? 11 : 6,
                        6,
                        11,
                        6,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.primaryContainer,
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (matchedSong != null) ...[
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: CoverUtil.buildCoverWidget(
                                matchedSong.id,
                                22,
                              ),
                            ),
                            const SizedBox(width: 7),
                          ],
                          Flexible(
                            child: Text(
                              optMap[id] ?? id,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }(),
            ],
          ),
          if (other.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              other,
              style: TextStyle(fontSize: 13, color: scheme.onSurface),
            ),
          ],
        ],
      );
    }

    if (q.type == SurveyQuestionType.rating) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.primaryContainer,
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        ),
        child: Text(
          '$val / ${q.scaleMax}',
          style: AppTheme.number(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: scheme.onPrimaryContainer,
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        val.toString(),
        style: TextStyle(fontSize: 13.5, height: 1.5, color: scheme.onSurface),
      ),
    );
  }
}

class _SurveyAdminSheet extends StatefulWidget {
  final AppSurveySummary survey;

  const _SurveyAdminSheet({required this.survey});

  @override
  State<_SurveyAdminSheet> createState() => _SurveyAdminSheetState();
}

class _SurveyAdminSheetState extends State<_SurveyAdminSheet> {
  late SurveyStatus _status = widget.survey.status;
  late bool _isPinned = widget.survey.isPinned;
  late bool _allowEdit = widget.survey.allowEdit;
  late bool _showResults = widget.survey.showResults;
  bool _saving = false;

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final updated = await SurveysService.instance.adminUpdateSurvey(
        widget.survey.slug,
        status: _status,
        isPinned: _isPinned,
        allowEdit: _allowEdit,
        showResults: _showResults,
      );
      if (!mounted) return;
      AppToast.show(context.l10n.surveyAdminSaved, tone: AppToastTone.success);
      Navigator.of(context).pop(updated);
    } catch (e, stack) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '更新问卷配置',
                source: 'chiffonmai',
              ),
      );
    }
  }

  Future<void> _delete() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.surveyAdminDeleteConfirmTitle),
        content: Text(l10n.surveyAdminDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.featureCancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.issueAdminDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await SurveysService.instance.adminDeleteSurvey(widget.survey.slug);
      if (!mounted) return;
      AppToast.show(l10n.surveyAdminDeleted, tone: AppToastTone.info);
      Navigator.of(context).pop('deleted');
    } catch (e, stack) {
      if (!mounted) return;
      setState(() => _saving = false);
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '删除问卷',
                source: 'chiffonmai',
              ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final statuses = [
      SurveyStatus.draft,
      SurveyStatus.open,
      SurveyStatus.closed,
    ];
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 14, 16, 16 + safeBottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            l10n.surveyAdminManage,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 14),
          SegmentedTabs(
            items: [
              for (final s in statuses)
                SegmentedTabItem(surveyStatusLabel(context, s)),
            ],
            selectedIndex: statuses.indexOf(_status),
            onChanged: (i) => setState(() => _status = statuses[i]),
          ),
          const SizedBox(height: 10),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.surveyAdminPinLabel),
            value: _isPinned,
            onChanged: _saving ? null : (v) => setState(() => _isPinned = v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.surveyAdminShowResults),
            value: _showResults,
            onChanged: _saving ? null : (v) => setState(() => _showResults = v),
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.surveyAdminAllowEdit),
            value: _allowEdit,
            onChanged: _saving ? null : (v) => setState(() => _allowEdit = v),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _saving ? null : _delete,
                style: OutlinedButton.styleFrom(
                  foregroundColor: scheme.error,
                  side: BorderSide(color: scheme.error.withValues(alpha: 0.45)),
                  minimumSize: const Size(0, 46),
                ),
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                label: Text(l10n.issueAdminDelete),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                  ),
                  child: _saving
                      ? ExpressiveLoadingIndicator(
                          size: 18,
                          color: scheme.onPrimary,
                        )
                      : Text(
                          l10n.surveyAdminSave,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SurveyRawResponsesSheet extends StatefulWidget {
  final AppSurveySummary survey;

  const _SurveyRawResponsesSheet({required this.survey});

  @override
  State<_SurveyRawResponsesSheet> createState() =>
      _SurveyRawResponsesSheetState();
}

class _SurveyRawResponsesSheetState extends State<_SurveyRawResponsesSheet> {
  final List<SurveyResponseRecord> _items = [];
  int _total = 0;
  int? _nextOffset;
  bool _loading = true;
  AppError? _error;

  @override
  void initState() {
    super.initState();
    _load(append: false);
  }

  Future<void> _load({required bool append}) async {
    setState(() {
      _loading = true;
      if (!append) _error = null;
    });
    try {
      final page = await SurveysService.instance.adminFetchResponses(
        widget.survey.slug,
        offset: append ? (_nextOffset ?? 0) : 0,
      );
      if (!mounted) return;
      setState(() {
        if (!append) _items.clear();
        _items.addAll(page.items);
        _total = page.total;
        _nextOffset = page.nextOffset;
        _loading = false;
      });
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '加载原始答卷',
                source: 'chiffonmai',
              );
      });
    }
  }

  String _formatAnswerBrief(SurveyQuestion q, dynamic val) {
    if (!SurveyQuestion.isAnswerFilled(val)) return '—';
    if (q.type == SurveyQuestionType.single ||
        q.type == SurveyQuestionType.multiple) {
      final optMap = {for (final o in q.options) o.id: o.label};
      final labels = SurveyQuestion.selectedOptionIds(val)
          .map((id) => optMap[id] ?? id)
          .toList();
      final other = SurveyQuestion.otherTextOf(val);
      if (other.isNotEmpty) labels.add(other);
      return labels.join('、');
    }
    return val.toString();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final height = MediaQuery.sizeOf(context).height * 0.78;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      padding: EdgeInsets.fromLTRB(16, 12, 16, safeBottom + 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: scheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.surveyRawResponsesTitle('$_total'),
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Expanded(
            child: _items.isEmpty && _loading
                ? const Center(child: ExpressiveLoadingIndicator.contained())
                : _items.isEmpty && _error != null
                    ? EmptyState(
                        error: _error,
                        actionLabel: l10n.flowRetry,
                        onAction: () => _load(append: false),
                      )
                    : _items.isEmpty
                        ? EmptyState(
                            icon: Icons.inbox_outlined,
                            title: l10n.surveyMyResponseEmpty,
                          )
                        : ListView.separated(
                            itemCount:
                                _items.length + (_nextOffset != null ? 1 : 0),
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 10),
                            itemBuilder: (ctx, index) {
                              if (index == _items.length) {
                                return Center(
                                  child: TextButton(
                                    onPressed: _loading
                                        ? null
                                        : () => _load(append: true),
                                    child: Text(l10n.issueLoadMore),
                                  ),
                                );
                              }
                              final rec = _items[index];
                              return AppCard(
                                radius: AppDesignTokens.radiusMedium,
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      [
                                        '#${rec.id}',
                                        rec.nickname.isEmpty
                                            ? l10n.surveyAnonymousNickname
                                            : rec.nickname,
                                        if (rec.appVersion != null)
                                          rec.appVersion!,
                                        if (rec.platform != null) rec.platform!,
                                        if (rec.updatedAt != null)
                                          formatSurveyDateTime(rec.updatedAt),
                                      ].join(' · '),
                                      style: AppTheme.number(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: scheme.primary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    for (final q in widget.survey.questions)
                                      if (SurveyQuestion.isAnswerFilled(
                                        rec.answers[q.id],
                                      ))
                                        Padding(
                                          padding:
                                              const EdgeInsets.only(bottom: 5),
                                          child: Text(
                                            '${q.title}: ${_formatAnswerBrief(q, rec.answers[q.id])}',
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              height: 1.42,
                                              color: scheme.onSurface,
                                            ),
                                          ),
                                        ),
                                  ],
                                ),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
