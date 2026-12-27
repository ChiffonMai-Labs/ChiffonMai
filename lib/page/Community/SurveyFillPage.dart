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
import '../Community/IssueUiWidgets.dart' show IssueAuthorAvatar;
import '../song_info/SongInfoPage.dart';
import 'SurveyResultPage.dart';
import 'SurveyUiWidgets.dart';

/// 问卷填写页：支持条件追问平滑展开、实时进度条、防丢焦点滚动与提交完成页。
class SurveyFillPage extends StatefulWidget {
  final String surveyKey;
  final AppSurveySummary? initialSummary;
  final Map<String, dynamic>? initialAnswers;
  final bool isEditing;
  final bool isAdmin;

  const SurveyFillPage({
    super.key,
    required this.surveyKey,
    this.initialSummary,
    this.initialAnswers,
    this.isEditing = false,
    this.isAdmin = false,
  });

  @override
  State<SurveyFillPage> createState() => _SurveyFillPageState();
}

class _SurveyFillPageState extends State<SurveyFillPage> {
  final _scrollController = ScrollController();
  final _nicknameController = TextEditingController();
  final Map<String, TextEditingController> _textControllers = {};
  final Map<String, GlobalKey> _questionKeys = {};

  AppSurveySummary? _survey;
  final Map<String, dynamic> _answers = {};
  Map<String, Map<String, Song>> _matchedSongs = const {};
  bool _loading = true;
  bool _submitting = false;
  bool _dirty = false;
  bool _includeEnvironment = true;
  bool _isAdmin = false;
  AppError? _loadError;
  String? _highlightedQuestionId;
  AppSurveyDetail? _submittedDetail;

  IssueReporterIdentity _identity = const IssueReporterIdentity();
  IssueEnvironmentInfo? _envInfo;

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.isAdmin;
    _loadData();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nicknameController.dispose();
    for (final ctrl in _textControllers.values) {
      ctrl.dispose();
    }
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final identityFuture = IssuesService.instance.resolveReporterIdentity();
      final envFuture = IssuesService.instance.collectEnvironmentInfo();
      final adminFuture = IssuesService.instance.loadAdminKey();
      final detail =
          await SurveysService.instance.fetchSurveyDetail(widget.surveyKey);
      final identity = await identityFuture;
      final env = await envFuture;
      final adminKey = await adminFuture;
      if (!mounted) return;

      _initQuestionsState(
        detail.survey.questions,
        widget.initialAnswers ?? detail.myResponse?.answers,
      );
      if (identity.nickname != null &&
          _nicknameController.text.trim().isEmpty) {
        _nicknameController.text = identity.nickname!;
      }

      setState(() {
        _survey = detail.survey;
        _identity = identity;
        _envInfo = env;
        _isAdmin = adminKey != null;
        _loading = false;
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
                stage: '加载问卷详情',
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
      // 曲库匹配仅为视觉增强，失败不影响正常投票。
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

  void _initQuestionsState(
    List<SurveyQuestion> questions,
    Map<String, dynamic>? presetAnswers,
  ) {
    _answers.clear();
    if (presetAnswers != null) {
      _answers.addAll(presetAnswers);
    }
    for (final ctrl in _textControllers.values) {
      ctrl.dispose();
    }
    _textControllers.clear();
    _questionKeys.clear();

    for (final q in questions) {
      _questionKeys[q.id] = GlobalKey();
      if (q.type == SurveyQuestionType.text ||
          q.type == SurveyQuestionType.textarea) {
        final raw = _answers[q.id];
        _textControllers[q.id] = TextEditingController(
          text: raw is String ? raw : '',
        );
      } else if (q.options.any((o) => o.allowOther)) {
        _textControllers['other:${q.id}'] = TextEditingController(
          text: SurveyQuestion.otherTextOf(_answers[q.id]),
        );
      }
    }
  }

  List<SurveyQuestion> get _visibleQuestions {
    final survey = _survey;
    if (survey == null) return const [];
    return survey.questions
        .where((q) => q.isVisibleFor(_answers))
        .toList(growable: false);
  }

  int _countAnswered(List<SurveyQuestion> visible) {
    var count = 0;
    for (final q in visible) {
      if (SurveyQuestion.isAnswerFilled(_answers[q.id])) count++;
    }
    return count;
  }

  int _countRemainingRequired(List<SurveyQuestion> visible) {
    var count = 0;
    for (final q in visible) {
      if (q.required && !q.isSatisfiedBy(_answers[q.id])) count++;
    }
    return count;
  }

  void _updateAnswer(String questionId, dynamic value) {
    setState(() {
      _dirty = true;
      if (value == null) {
        _answers.remove(questionId);
      } else {
        _answers[questionId] = value;
      }
      if (_highlightedQuestionId == questionId) {
        _highlightedQuestionId = null;
      }
    });
  }

  Future<void> _handleBack() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (_submittedDetail != null || !_dirty || _submitting) {
      Navigator.of(context).pop(_submittedDetail);
      return;
    }
    final l10n = context.l10n;
    final leave = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.surveyLeaveConfirmTitle),
        content: Text(l10n.surveyLeaveConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.surveyKeepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.surveyLeaveAnyway),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _scrollToQuestion(String questionId) async {
    final key = _questionKeys[questionId];
    final ctx = key?.currentContext;
    if (ctx == null) return;
    await Scrollable.ensureVisible(
      ctx,
      duration: AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
      curve: AppDesignTokens.emphasizedCurve,
      alignment: 0.14,
    );
  }

  Map<String, dynamic> _buildVisiblePayload() {
    final survey = _survey!;
    final payload = <String, dynamic>{};
    for (final q in survey.questions) {
      if (!q.isVisibleFor(payload)) continue;
      final val = _answers[q.id];
      if (val != null) payload[q.id] = val;
    }
    return payload;
  }

  Future<void> _submit() async {
    final survey = _survey;
    if (survey == null || _submitting) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final l10n = context.l10n;
    final visible = _visibleQuestions;
    for (final q in visible) {
      if (!q.isSatisfiedBy(_answers[q.id])) {
        setState(() => _highlightedQuestionId = q.id);
        AppToast.show(l10n.surveyRequiredMissing, tone: AppToastTone.warning);
        await _scrollToQuestion(q.id);
        return;
      }
    }

    setState(() => _submitting = true);
    try {
      final detail = await SurveysService.instance.submitResponse(
        survey.slug,
        answers: _buildVisiblePayload(),
        nickname: _nicknameController.text.trim().isEmpty
            ? null
            : _nicknameController.text.trim(),
        includeEnvironment: _includeEnvironment,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _dirty = false;
        _submittedDetail = detail;
        _survey = detail.survey;
      });
    } catch (e, stack) {
      if (!mounted) return;
      setState(() => _submitting = false);
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '提交问卷',
                source: 'chiffonmai',
              ),
      );
    }
  }

  void _openResults() {
    final detail = _submittedDetail;
    final survey = detail?.survey ?? _survey;
    if (survey == null) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => SurveyResultPage(
          surveyKey: survey.slug,
          initialSummary: survey,
          initialDetail: detail,
          isAdmin: _isAdmin,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final survey = _survey ?? widget.initialSummary;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack();
      },
      child: BackgroundPageScaffold(
        title: survey?.title ?? l10n.featureSurvey,
        resizeToAvoidBottomInset: false,
        onBack: _handleBack,
        child: FadeSwitcher(
          value: _submittedDetail != null
              ? 'done'
              : _loading
                  ? 'loading'
                  : _loadError != null && _survey == null
                      ? 'error'
                      : 'form',
          alignment: Alignment.topCenter,
          child: _submittedDetail != null
              ? _buildSuccessView(context, _submittedDetail!)
              : _loading && _survey == null
                  ? _buildSkeleton()
                  : _loadError != null && _survey == null
                      ? Center(
                          child: EmptyState(
                            error: _loadError,
                            actionLabel: l10n.flowRetry,
                            onAction: _loadData,
                          ),
                        )
                      : _buildFormBody(
                          context,
                          scheme,
                          viewInsetBottom,
                          safeBottom,
                        ),
        ),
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
                SkeletonBox(width: 46, height: 46, radius: 14),
                SizedBox(height: 14),
                SkeletonBox(width: 240, height: 22),
                SizedBox(height: 8),
                SkeletonBox(height: 14),
                SizedBox(height: 6),
                SkeletonBox(width: 180, height: 14),
              ],
            ),
          ),
          SizedBox(height: AppDesignTokens.cardGap),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 140, height: 18),
                SizedBox(height: 14),
                SkeletonBox(height: 46, radius: 14),
                SizedBox(height: 8),
                SkeletonBox(height: 46, radius: 14),
                SizedBox(height: 8),
                SkeletonBox(height: 46, radius: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormBody(
    BuildContext context,
    ColorScheme scheme,
    double viewInsetBottom,
    double safeBottom,
  ) {
    final l10n = context.l10n;
    final survey = _survey!;
    if (!survey.isAcceptingResponses) {
      final ended = survey.status != SurveyStatus.open || survey.isExpired;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppDesignTokens.gutter),
          child: EmptyState(
            icon: ended
                ? Icons.event_busy_outlined
                : Icons.schedule_rounded,
            title: ended
                ? l10n.surveyEndedBannerTitle
                : l10n.surveyNotStartedBannerTitle,
            message: ended
                ? l10n.surveyEndedBannerBody
                : l10n.surveyNotStartedBannerBody,
            actionLabel:
                survey.showResults || _isAdmin ? l10n.surveyActionViewResult : null,
            onAction: survey.showResults || _isAdmin ? _openResults : null,
          ),
        ),
      );
    }
    final visible = _visibleQuestions;
    final answered = _countAnswered(visible);
    final remainingReq = _countRemainingRequired(visible);
    final visibleIndexMap = <String, int>{};
    for (var i = 0; i < visible.length; i++) {
      visibleIndexMap[visible[i].id] = i + 1;
    }

    return Column(
      children: [
        SurveyProgressBanner(
          answeredCount: answered,
          totalCount: visible.length,
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: viewInsetBottom),
            child: SingleChildScrollView(
              controller: _scrollController,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                4,
                AppDesignTokens.gutter,
                20 + (viewInsetBottom > 0 ? 12 : 8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildIntroCard(context, survey),
                  const SizedBox(height: AppDesignTokens.cardGap),
                  for (final q in survey.questions)
                    AnimatedReveal(
                      visible: q.isVisibleFor(_answers),
                      child: Padding(
                        key: _questionKeys[q.id],
                        padding: const EdgeInsets.only(
                          bottom: AppDesignTokens.cardGap,
                        ),
                        child: _buildQuestionCard(
                          context,
                          q,
                          visibleIndexMap[q.id] ?? 0,
                        ),
                      ),
                    ),
                  _buildIdentityCard(context),
                ],
              ),
            ),
          ),
        ),
        if (viewInsetBottom <= 0)
          BottomActionBar(
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: remainingReq == 0
                            ? AppColors.surveyStatusColors(
                                'open',
                                Theme.of(context).brightness,
                              ).dot
                            : scheme.outline,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        remainingReq == 0
                            ? l10n.surveyAllRequiredDone
                            : l10n.surveyRemainingRequired('$remainingReq'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: remainingReq == 0
                              ? scheme.primary
                              : scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              PressScale(
                scale: 0.96,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(136, 46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppDesignTokens.radiusMedium,
                      ),
                    ),
                  ),
                  icon: _submitting
                      ? ExpressiveLoadingIndicator(
                          size: 16,
                          color: scheme.onPrimary,
                        )
                      : const Icon(Icons.send_rounded, size: 17),
                  label: Text(
                    _submitting
                        ? l10n.surveySubmitting
                        : widget.isEditing
                            ? l10n.surveySaveEditButton
                            : l10n.surveySubmitButton,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          )
        else
          SizedBox(height: safeBottom > 0 ? 0 : 4),
      ],
    );
  }

  Widget _buildIntroCard(BuildContext context, AppSurveySummary survey) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return EmphasisCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.poll_rounded,
                  color: scheme.onPrimaryContainer,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  survey.title,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                    height: 1.28,
                  ),
                ),
              ),
            ],
          ),
          if (survey.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              survey.description,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              SurveyMetaChip(
                icon: Icons.format_list_numbered_rounded,
                label: l10n.surveyQuestionCount('${survey.questionCount}'),
              ),
              SurveyMetaChip(
                icon: Icons.schedule_rounded,
                label: l10n.surveyEstimatedMinutes('${survey.estimatedMinutes}'),
              ),
              if (survey.rewardExp > 0 && !survey.hasSubmitted &&
                  survey.status == SurveyStatus.open)
                SurveyMetaChip(
                  icon: Icons.stars_rounded,
                  label: '${l10n.xpSubmit} +${survey.rewardExp} EXP',
                ),
              SurveyMetaChip(
                icon: Icons.people_outline_rounded,
                label: l10n.surveyParticipantCount('${survey.responseCount}'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard(
    BuildContext context,
    SurveyQuestion q,
    int displayNumber,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final isError = _highlightedQuestionId == q.id;
    final isAnswered = SurveyQuestion.isAnswerFilled(_answers[q.id]);
    final numLabel = displayNumber.toString().padLeft(2, '0');

    return AnimatedContainer(
      duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
        border: Border.all(
          color: isError
              ? scheme.error
              : q.isConditional
                  ? scheme.primary.withValues(alpha: 0.25)
                  : Colors.transparent,
          width: isError ? 1.6 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (q.isConditional)
              Container(width: 4, color: scheme.primary),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedContainer(
                          duration: AppDesignTokens.motion(
                            context,
                            AppDesignTokens.fastMotion,
                          ),
                          width: 28,
                          height: 28,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: isAnswered
                                ? scheme.primary
                                : AppSurfaces.inset(context),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            numLabel,
                            style: AppTheme.number(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: isAnswered
                                  ? scheme.onPrimary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              SurveyQuestionTypeBadge(type: q.type),
                              if (q.required)
                                AppBadge(
                                  text: l10n.surveyRequiredBadge,
                                  background: scheme.errorContainer
                                      .withValues(alpha: 0.72),
                                  foreground: scheme.onErrorContainer,
                                  numeric: false,
                                  fontSize: 10.5,
                                ),
                              if (q.isConditional)
                                AppBadge(
                                  text: l10n.surveyFollowUpBadge,
                                  background: scheme.primaryContainer,
                                  foreground: scheme.onPrimaryContainer,
                                  numeric: false,
                                  fontSize: 10.5,
                                ),
                              if (q.type == SurveyQuestionType.multiple &&
                                  q.maxSelect != null)
                                Text(
                                  l10n.surveyMaxSelectHint('${q.maxSelect}'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      q.title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                        height: 1.38,
                      ),
                    ),
                    if (q.description.isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        q.description,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.48,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    _buildQuestionControl(context, q),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuestionControl(BuildContext context, SurveyQuestion q) {
    switch (q.type) {
      case SurveyQuestionType.single:
        final selectedIds = SurveyQuestion.selectedOptionIds(_answers[q.id]);
        final currentId = selectedIds.isEmpty ? null : selectedIds.first;
        final songMap = _matchedSongs[q.id];
        return Column(
          children: [
            for (var i = 0; i < q.options.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              () {
                final opt = q.options[i];
                final matchedSong = songMap?[opt.id];
                final artistText = matchedSong?.basicInfo.artist.trim() ?? '';
                final showArtist = artistText.isNotEmpty &&
                    !opt.label.toLowerCase().contains(artistText.toLowerCase());
                return SurveyChoiceTile(
                  label: opt.label,
                  subtitle: showArtist ? artistText : null,
                  leading: matchedSong == null
                      ? null
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CoverUtil.buildCoverWidget(matchedSong.id, 44),
                        ),
                  trailing: matchedSong == null
                      ? null
                      : IconButton(
                          tooltip: context.l10n.surveyOpenSongDetail,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _openSongDetail(matchedSong),
                          icon: const Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                          ),
                        ),
                  selected: currentId == opt.id,
                  enabled: !_submitting,
                  showOtherInput: opt.allowOther,
                  otherController: _textControllers['other:${q.id}'],
                  onOtherChanged: (text) {
                    _updateAnswer(q.id, {
                      'optionId': opt.id,
                      'otherText': text,
                    });
                  },
                  onTap: () {
                    if (opt.allowOther) {
                      final other =
                          _textControllers['other:${q.id}']?.text.trim() ?? '';
                      _updateAnswer(
                        q.id,
                        other.isEmpty
                            ? opt.id
                            : {'optionId': opt.id, 'otherText': other},
                      );
                    } else {
                      _updateAnswer(q.id, opt.id);
                    }
                  },
                );
              }(),
            ],
          ],
        );

      case SurveyQuestionType.multiple:
        final selectedList =
            SurveyQuestion.selectedOptionIds(_answers[q.id]).toList();
        final songMap = _matchedSongs[q.id];
        return Column(
          children: [
            for (var i = 0; i < q.options.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              () {
                final opt = q.options[i];
                final isSelected = selectedList.contains(opt.id);
                final matchedSong = songMap?[opt.id];
                final artistText = matchedSong?.basicInfo.artist.trim() ?? '';
                final showArtist = artistText.isNotEmpty &&
                    !opt.label.toLowerCase().contains(artistText.toLowerCase());
                return SurveyChoiceTile(
                  label: opt.label,
                  subtitle: showArtist ? artistText : null,
                  leading: matchedSong == null
                      ? null
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CoverUtil.buildCoverWidget(matchedSong.id, 44),
                        ),
                  trailing: matchedSong == null
                      ? null
                      : IconButton(
                          tooltip: context.l10n.surveyOpenSongDetail,
                          visualDensity: VisualDensity.compact,
                          onPressed: () => _openSongDetail(matchedSong),
                          icon: const Icon(
                            Icons.open_in_new_rounded,
                            size: 18,
                          ),
                        ),
                  selected: isSelected,
                  multiple: true,
                  enabled: !_submitting,
                  showOtherInput: opt.allowOther,
                  otherController: _textControllers['other:${q.id}'],
                  onOtherChanged: (text) {
                    final next = List<String>.of(selectedList);
                    if (!next.contains(opt.id)) next.add(opt.id);
                    _updateAnswer(q.id, {
                      'optionIds': next,
                      'otherText': text,
                    });
                  },
                  onTap: () {
                    final next = List<String>.of(selectedList);
                    if (isSelected) {
                      next.remove(opt.id);
                    } else {
                      if (q.maxSelect != null && next.length >= q.maxSelect!) {
                        AppToast.show(
                          context.l10n.surveyMaxSelectHint('${q.maxSelect}'),
                          tone: AppToastTone.warning,
                        );
                        return;
                      }
                      next.add(opt.id);
                    }
                    if (next.isEmpty) {
                      _updateAnswer(q.id, null);
                      return;
                    }
                    final hasOther = q.options
                        .any((o) => o.allowOther && next.contains(o.id));
                    final other =
                        _textControllers['other:${q.id}']?.text.trim() ?? '';
                    _updateAnswer(
                      q.id,
                      hasOther && other.isNotEmpty
                          ? {'optionIds': next, 'otherText': other}
                          : next,
                    );
                  },
                );
              }(),
            ],
          ],
        );

      case SurveyQuestionType.rating:
        final raw = _answers[q.id];
        final currentVal = raw is num ? raw.toInt() : int.tryParse('$raw');
        return SurveyScaleSelector(
          min: q.scaleMin,
          max: q.scaleMax,
          value: currentVal,
          minLabel: q.minLabel,
          midLabel: q.midLabel,
          maxLabel: q.maxLabel,
          enabled: !_submitting,
          onChanged: (score) => _updateAnswer(q.id, score),
        );

      case SurveyQuestionType.text:
        return TextField(
          controller: _textControllers[q.id],
          enabled: !_submitting,
          maxLines: 1,
          maxLength: q.maxLength,
          scrollPadding: const EdgeInsets.only(bottom: 120),
          onChanged: (val) => _updateAnswer(q.id, val),
          decoration: const InputDecoration().insetLabel(context).copyWith(
                hintText: q.placeholder.isEmpty ? null : q.placeholder,
              ),
        );

      case SurveyQuestionType.textarea:
        return TextField(
          controller: _textControllers[q.id],
          enabled: !_submitting,
          minLines: 4,
          maxLines: 8,
          maxLength: q.maxLength,
          keyboardType: TextInputType.multiline,
          scrollPadding: const EdgeInsets.only(bottom: 120),
          onChanged: (val) => _updateAnswer(q.id, val),
          decoration: const InputDecoration().insetLabel(context).copyWith(
                hintText: q.placeholder.isEmpty ? null : q.placeholder,
                alignLabelWithHint: true,
              ),
        );
    }
  }

  Widget _buildIdentityCard(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.issueIdentityTitle,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          if (_identity.nickname != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  IssueAuthorAvatar(avatarId: _identity.avatarId, size: 28),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.issueIdentityLoggedIn(_identity.nickname!),
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: TextField(
                controller: _nicknameController,
                enabled: !_submitting,
                maxLines: 1,
                maxLength: 40,
                scrollPadding: const EdgeInsets.only(bottom: 110),
                decoration: const InputDecoration().insetLabel(context).copyWith(
                      labelText: l10n.issueIdentityAnonymousHint,
                      counterText: '',
                    ),
              ),
            ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _includeEnvironment,
            onChanged: _submitting
                ? null
                : (v) => setState(() => _includeEnvironment = v),
            title: Text(
              l10n.issueEnvToggleTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: _envInfo == null
                ? null
                : Text(
                    _envInfo!.displayText,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context, AppSurveyDetail detail) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final openPalette = AppColors.surveyStatusColors(
      'open',
      Theme.of(context).brightness,
    );
    final endText = detail.survey.endMessage.isNotEmpty
        ? detail.survey.endMessage
        : l10n.surveyDefaultEndMessage;
    final canViewResult = detail.survey.showResults || _isAdmin;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDesignTokens.gutter),
        child: EntranceAnimation(
          duration: const Duration(milliseconds: 380),
          scaleFrom: 0.96,
          child: EmphasisCard(
            padding: const EdgeInsets.fromLTRB(22, 30, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: openPalette.background,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 36,
                    color: openPalette.foreground,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  detail.updated
                      ? l10n.surveyUpdateSuccessTitle
                      : l10n.surveySubmitSuccessTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  endText,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.6,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                if (canViewResult) ...[
                  PressScale(
                    scale: 0.97,
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _openResults,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusMedium,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.bar_chart_rounded, size: 19),
                        label: Text(
                          l10n.surveyActionViewResult,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                PressScale(
                  scale: 0.97,
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(detail),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(46),
                        side: BorderSide(color: scheme.outlineVariant),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusMedium,
                          ),
                        ),
                      ),
                      child: Text(
                        l10n.surveyBackToList,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
