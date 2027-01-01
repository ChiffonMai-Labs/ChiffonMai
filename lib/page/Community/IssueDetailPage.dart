import 'dart:async';

import 'package:flutter/material.dart';

import '../../entity/Community/AppIssue.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssueModerationStore.dart';
import '../../service/Community/IssuesService.dart';
import '../../service/Community/IssueUnreadService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CommentTextValidator.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/BlockedContentToast.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import 'IssueContentMenu.dart';
import 'IssueCreatePage.dart';
import 'IssueUiWidgets.dart';

/// 问题反馈 / 功能许愿详情页：展示实时处理进度时间线、讨论区与官方回复。
class IssueDetailPage extends StatefulWidget {
  final int issueId;
  final AppIssueSummary? initialSummary;
  final bool isAdmin;

  const IssueDetailPage({
    super.key,
    required this.issueId,
    this.initialSummary,
    this.isAdmin = false,
  });

  @override
  State<IssueDetailPage> createState() => _IssueDetailPageState();
}

class _IssueDetailPageState extends State<IssueDetailPage> {
  final _commentController = TextEditingController();
  final _commentFocusNode = FocusNode();
  final _scrollController = ScrollController();
  final Map<int, GlobalKey> _commentKeys = <int, GlobalKey>{};

  AppIssueDetail? _detail;
  AppIssueComment? _replyingTo;
  IssueContentFilter _filter = const IssueContentFilter();
  IssueReadCursor? _initialReadCursor;
  String? _myPlayerId;
  bool _loading = true;
  AppError? _loadError;
  bool _voting = false;
  bool _sendingComment = false;
  int? _deletingCommentId;
  bool _updatingState = false;
  bool _replyAsOfficial = false;
  bool _isAdmin = false;
  bool _pickingImages = false;
  final List<PickedIssueImage> _pendingImages = <PickedIssueImage>[];

  @override
  void initState() {
    super.initState();
    _isAdmin = widget.isAdmin;
    _replyAsOfficial = widget.isAdmin;
    if (widget.initialSummary != null) {
      _detail = AppIssueDetail(issue: widget.initialSummary!);
    }
    _syncAdminAndLoad();
  }

  Future<void> _syncAdminAndLoad() async {
    final key = await IssuesService.instance.loadAdminKey();
    if (mounted) {
      setState(() {
        _isAdmin = key != null;
        if (!_isAdmin) _replyAsOfficial = false;
      });
    }
    final filter = await IssueModerationStore.load();
    final readCursor =
        await IssueUnreadService.instance.cursorFor(widget.issueId);
    String? myPlayerId;
    try {
      myPlayerId =
          (await IssuesService.instance.resolveReporterIdentity()).playerId;
    } catch (_) {
      // 身份只用于隐藏自己回复上的菜单，读取失败不影响加载详情。
    }
    if (!mounted) return;
    setState(() {
      _filter = filter;
      _initialReadCursor = readCursor;
      _myPlayerId = myPlayerId;
    });
    await _loadDetail();
  }

  /// 屏蔽作者或隐藏内容后刷新：反馈本身被隐藏就返回列表，否则只收起对应回复。
  Future<void> _onModerated() async {
    final filter = await IssueModerationStore.load();
    if (!mounted) return;
    final issue = _detail?.issue;
    if (issue != null && !_isAdmin && filter.hidesIssue(issue)) {
      _popWithResult(true);
      return;
    }
    setState(() => _filter = filter);
  }

  List<IssueTimelineEntry> _visibleTimeline(AppIssueDetail detail) => _isAdmin
      ? detail.timeline
      : detail.timeline
          .where((e) => e.comment == null || !_filter.hidesComment(e.comment!))
          .toList();

  @override
  void dispose() {
    _commentController.dispose();
    _commentFocusNode.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final detail = await IssuesService.instance.fetchIssueDetail(widget.issueId);
      if (!mounted) return;
      setState(() {
        _detail = detail;
        _loading = false;
      });
      // 仅在详情成功加载并完成首帧展示后再推进本地已读游标。
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(IssueUnreadService.instance.markDetailRead(detail));
      });
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '加载反馈详情',
                source: 'chiffonmai',
              );
      });
    }
  }

  void _popWithResult([bool deleted = false]) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).pop(deleted ? 'deleted' : _detail?.issue);
  }

  Future<void> _toggleUpvote() async {
    final current = _detail?.issue;
    if (current == null || _voting) return;
    final optimisticHas = !current.hasUpvoted;
    final optimisticCount =
        (current.upvoteCount + (optimisticHas ? 1 : -1)).clamp(0, 999999);

    setState(() {
      _voting = true;
      _detail = AppIssueDetail(
        issue: current.copyWith(
          hasUpvoted: optimisticHas,
          upvoteCount: optimisticCount,
        ),
        comments: _detail!.comments,
        events: _detail!.events,
      );
    });

    try {
      final res = await IssuesService.instance.toggleUpvote(current.id);
      if (!mounted) return;
      setState(() {
        _detail = AppIssueDetail(
          issue: _detail!.issue.copyWith(
            hasUpvoted: res.hasUpvoted,
            upvoteCount: res.upvoteCount,
          ),
          comments: _detail!.comments,
          events: _detail!.events,
        );
      });
    } catch (e, stack) {
      if (!mounted) return;
      setState(() {
        _detail = AppIssueDetail(
          issue: current,
          comments: _detail!.comments,
          events: _detail!.events,
        );
      });
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '同求投票',
                source: 'chiffonmai',
              ),
      );
    } finally {
      if (mounted) setState(() => _voting = false);
    }
  }

  Future<void> _toggleAuthorState() async {
    final issue = _detail?.issue;
    if (issue == null || _updatingState) return;
    final l10n = context.l10n;
    final closing = issue.status != IssueStatus.closed;
    if (closing) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppAlertDialog(
          title: Text(l10n.issueAuthorCloseConfirmTitle),
          content: Text(l10n.issueAuthorCloseConfirmBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.featureCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.issueAuthorClose),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _updatingState = true);
    try {
      final next = closing ? IssueStatus.closed : IssueStatus.open;
      final updated =
          await IssuesService.instance.updateAuthorState(issue.id, next);
      if (!mounted) return;
      setState(() => _detail = updated);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '更新反馈状态',
                source: 'chiffonmai',
              ),
      );
    } finally {
      if (mounted) setState(() => _updatingState = false);
    }
  }

  Future<void> _pickCommentImages() async {
    if (_sendingComment || _pickingImages) return;
    setState(() => _pickingImages = true);
    try {
      final added = await pickIssueImages(
        context,
        currentCount: _pendingImages.length,
      );
      if (!mounted || added.isEmpty) return;
      setState(() => _pendingImages.addAll(added));
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        AppErrorMapper.from(
          e,
          stack: stack,
          stage: '选取图片',
          source: 'chiffonmai',
        ),
      );
    } finally {
      if (mounted) setState(() => _pickingImages = false);
    }
  }

  Future<void> _editMyIssue() async {
    final issue = _detail?.issue;
    if (issue == null || _updatingState) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final updated = await Navigator.of(context).push<AppIssueDetail?>(
      MaterialPageRoute(
        builder: (_) => IssueCreatePage(editingIssue: issue),
      ),
    );
    if (!mounted || updated == null) return;
    setState(() => _detail = updated);
  }

  Future<void> _deleteMyIssue() async {
    final issue = _detail?.issue;
    if (issue == null || _updatingState) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.issueAuthorDeleteConfirmTitle),
        content: Text(l10n.issueAuthorDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: Text(l10n.issueAuthorDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _updatingState = true);
    try {
      await IssuesService.instance.deleteMyIssue(
        issue.id,
        anonymousAuthor: issue.isMine && issue.authorPlayerId == null,
      );
      if (!mounted) return;
      AppToast.show(l10n.issueAuthorDeletedToast, tone: AppToastTone.success);
      _popWithResult(true);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '删除反馈',
                source: 'chiffonmai',
              ),
      );
    } finally {
      if (mounted) setState(() => _updatingState = false);
    }
  }

  void _startReply(AppIssueComment comment) {
    setState(() => _replyingTo = comment);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _commentFocusNode.canRequestFocus) {
        _commentFocusNode.requestFocus();
      }
    });
  }

  Future<void> _jumpToComment(int commentId) async {
    final key = _commentKeys[commentId];
    final targetContext = key?.currentContext;
    if (targetContext == null) return;
    await Scrollable.ensureVisible(
      targetContext,
      duration: AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
      curve: Curves.easeOutCubic,
      alignment: 0.25,
    );
  }

  Future<void> _deleteMyComment(AppIssueComment cmt) async {
    final issue = _detail?.issue;
    if (issue == null || _deletingCommentId != null || _sendingComment) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.issueCommentDeleteConfirmTitle),
        content: Text(l10n.issueCommentDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            child: Text(l10n.flowDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deletingCommentId = cmt.id);
    try {
      final updated = await IssuesService.instance.deleteMyComment(
        issue.id,
        cmt.id,
        anonymousAuthor: cmt.isMine && cmt.authorPlayerId == null,
      );
      if (!mounted) return;
      setState(() {
        _detail = updated;
        if (_replyingTo?.id == cmt.id) _replyingTo = null;
      });
      AppToast.show(l10n.issueCommentDeletedToast, tone: AppToastTone.success);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e,
        stack: stack,
        stage: '删除评论',
      );
    } finally {
      if (mounted) setState(() => _deletingCommentId = null);
    }
  }

  Future<void> _sendComment() async {
    final issue = _detail?.issue;
    if (issue == null || _sendingComment) return;
    final text = _commentController.text.trim();
    final imagesSnapshot = List<PickedIssueImage>.of(_pendingImages);
    final replyToId = _replyingTo?.id;
    if (text.isEmpty && imagesSnapshot.isEmpty) return;

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _sendingComment = true);
    try {
      if (!(_isAdmin && _replyAsOfficial) && text.isNotEmpty) {
        final err = await CommentTextValidator.validate(
          text,
          allowWhereQuestion: true,
          allowCommunityMetaTerms: true,
        );
        if (err != null) {
          if (mounted) {
            showBlockedContentToast(context, {context.l10n.flowComments: err});
          }
          return;
        }
      }

      final uploadedUrls = <String>[];
      for (final img in imagesSnapshot) {
        final url = await IssuesService.instance.uploadIssueImage(img.bytes);
        uploadedUrls.add(url);
      }

      if (_isAdmin && _replyAsOfficial) {
        final updated = await IssuesService.instance.adminPostComment(
          issue.id,
          body: text,
          images: uploadedUrls,
          replyToCommentId: replyToId,
        );
        if (!mounted) return;
        _commentController.clear();
        setState(() {
          _pendingImages.clear();
          _replyingTo = null;
          _detail = updated;
        });
      } else {
        final created = await IssuesService.instance.postComment(
          issue.id,
          text,
          ownIssue: issue.isMine,
          anonymousAuthor: issue.isMine && issue.authorPlayerId == null,
          images: uploadedUrls,
          replyToCommentId: replyToId,
        );
        if (!mounted) return;
        _commentController.clear();
        setState(() {
          _pendingImages.clear();
          _replyingTo = null;
          final current = _detail!;
          _detail = AppIssueDetail(
            issue: current.issue.copyWith(
              commentCount: current.issue.commentCount + 1,
              updatedAt: created.createdAt ?? DateTime.now(),
            ),
            comments: [...current.comments, created],
            events: current.events,
          );
        });
      }
      if (mounted && _scrollController.hasClients) {
        unawaited(
          Future<void>.delayed(const Duration(milliseconds: 60)).then((_) {
            if (mounted && _scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: AppDesignTokens.motion(
                    context, AppDesignTokens.mediumMotion),
                curve: Curves.easeOutCubic,
              );
            }
          }),
        );
      }
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '发表评论',
                source: 'chiffonmai',
              ),
      );
    } finally {
      if (mounted) setState(() => _sendingComment = false);
    }
  }

  Future<void> _openAdminSheet() async {
    final issue = _detail?.issue;
    if (issue == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final result = await showModalBottomSheet<Object?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AdminManageSheet(issue: issue),
    );
    if (!mounted || result == null) return;
    if (result == 'deleted') {
      _popWithResult(true);
    } else if (result is AppIssueDetail) {
      setState(() => _detail = result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final viewInsetBottom = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final detail = _detail;
    final issue = detail?.issue;
    final timeline = detail == null
        ? const <IssueTimelineEntry>[]
        : _visibleTimeline(detail);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _popWithResult();
      },
      child: BackgroundPageScaffold(
        title: '#${widget.issueId}',
        resizeToAvoidBottomInset: false,
        onBack: _popWithResult,
        actions: [
          if (_isAdmin && issue != null)
            IconButton(
              tooltip: l10n.issueAdminActionButton,
              onPressed: _openAdminSheet,
              icon: const Icon(Icons.admin_panel_settings_outlined),
            ),
          IconButton(
            tooltip: l10n.flowRetry,
            onPressed: _loading ? null : _loadDetail,
            icon: (_loading || _updatingState) && detail != null
                ? const ExpressiveLoadingIndicator(size: 20)
                : const Icon(Icons.refresh_rounded),
          ),
        ],
        child: Column(
          children: [
            Expanded(
              child: detail == null && _loadError != null
                  ? Center(
                      child: EmptyState(
                        error: _loadError,
                        actionLabel: l10n.flowRetry,
                        onAction: _loadDetail,
                      ),
                    )
                  : detail == null
                      ? SkeletonPulse(
                          child: ListView(
                            padding: const EdgeInsets.fromLTRB(
                              AppDesignTokens.gutter,
                              6,
                              AppDesignTokens.gutter,
                              24,
                            ),
                            physics: const NeverScrollableScrollPhysics(),
                            children: [
                              const AppCard(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        SkeletonBox(
                                          width: 64,
                                          height: 22,
                                          radius: AppDesignTokens.radiusPill,
                                        ),
                                        SizedBox(width: 8),
                                        SkeletonBox(
                                          width: 52,
                                          height: 22,
                                          radius: AppDesignTokens.radiusPill,
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 12),
                                    SkeletonBox(height: 18),
                                    SizedBox(height: 8),
                                    SkeletonBox(width: 210, height: 18),
                                    SizedBox(height: 12),
                                    Row(
                                      children: [
                                        SkeletonBox(
                                            width: 24, height: 24, radius: 12),
                                        SizedBox(width: 8),
                                        SkeletonBox(width: 92, height: 12),
                                        SizedBox(width: 10),
                                        SkeletonBox(width: 72, height: 11),
                                      ],
                                    ),
                                    SizedBox(height: 16),
                                    SkeletonBox(height: 13),
                                    SizedBox(height: 8),
                                    SkeletonBox(height: 13),
                                    SizedBox(height: 8),
                                    SkeletonBox(width: 180, height: 13),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Padding(
                                padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
                                child: SkeletonBox(width: 110, height: 15),
                              ),
                              for (var i = 0; i < 3; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                const AppCard(
                                  radius: AppDesignTokens.radiusMedium,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          SkeletonBox(
                                              width: 24,
                                              height: 24,
                                              radius: 12),
                                          SizedBox(width: 8),
                                          SkeletonBox(width: 88, height: 12),
                                          Spacer(),
                                          SkeletonBox(width: 56, height: 11),
                                        ],
                                      ),
                                      SizedBox(height: 10),
                                      SkeletonBox(height: 12),
                                      SizedBox(height: 6),
                                      SkeletonBox(width: 160, height: 12),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadDetail,
                          child: ListView(
                            controller: _scrollController,
                            padding: EdgeInsets.fromLTRB(
                              AppDesignTokens.gutter,
                              6,
                              AppDesignTokens.gutter,
                              16,
                            ),
                            children: [
                              _buildIssueHeaderCard(context, detail.issue),
                              const SizedBox(height: 16),
                              AppSectionHeader(
                                title: l10n.issueTimelineTitle(
                                    '${timeline.length}'),
                                padding:
                                    const EdgeInsets.fromLTRB(4, 0, 4, 8),
                              ),
                              if (timeline.isEmpty && _loading)
                                SkeletonPulse(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (var i = 0; i < 2; i++) ...[
                                        if (i > 0) const SizedBox(height: 10),
                                        const AppCard(
                                          radius: AppDesignTokens.radiusMedium,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                children: [
                                                  SkeletonBox(
                                                      width: 24,
                                                      height: 24,
                                                      radius: 12),
                                                  SizedBox(width: 8),
                                                  SkeletonBox(
                                                      width: 88, height: 12),
                                                ],
                                              ),
                                              SizedBox(height: 10),
                                              SkeletonBox(height: 12),
                                              SizedBox(height: 6),
                                              SkeletonBox(
                                                  width: 150, height: 12),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                )
                              else if (timeline.isEmpty && !_loading)
                                AppCard(
                                  color: AppSurfaces.inset(context),
                                  child: Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    child: Text(
                                      l10n.issueCommentEmptyTip,
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                ..._buildTimelineWidgets(context, timeline),
                            ],
                          ),
                        ),
            ),
            if (issue != null)
              AnimatedPadding(
                duration: AppDesignTokens.motion(
                    context, AppDesignTokens.fastMotion),
                curve: Curves.easeOutCubic,
                padding: EdgeInsets.only(bottom: viewInsetBottom),
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    AppDesignTokens.gutter,
                    8,
                    AppDesignTokens.gutter,
                    8 + (viewInsetBottom > 0 ? 0 : safeBottom),
                  ),
                  decoration: BoxDecoration(
                    color: AppSurfaces.card(context),
                    border: Border(
                      top: BorderSide(color: scheme.outlineVariant),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_isAdmin)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              FilterPill(
                                label: l10n.issueAdminOfficialReplyToggle,
                                selected: _replyAsOfficial,
                                onTap: () => setState(
                                    () => _replyAsOfficial = !_replyAsOfficial),
                              ),
                            ],
                          ),
                        ),
                      if (_pendingImages.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (var i = 0; i < _pendingImages.length; i++)
                                  Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Stack(
                                      clipBehavior: Clip.none,
                                      children: [
                                        GestureDetector(
                                          onTap: () {
                                            FocusManager.instance.primaryFocus
                                                ?.unfocus();
                                            showIssueImageGallery(
                                              context,
                                              providers: [
                                                for (final item
                                                    in _pendingImages)
                                                  MemoryImage(item.bytes),
                                              ],
                                              initialIndex: i,
                                              sourceLabel:
                                                  l10n.issueImagesFromComment,
                                            );
                                          },
                                          child: Container(
                                            width: 52,
                                            height: 52,
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                AppDesignTokens.radiusSmall,
                                              ),
                                              border: Border.all(
                                                color: scheme.outlineVariant,
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: Image.memory(
                                              _pendingImages[i].bytes,
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: -6,
                                          right: -6,
                                          child: GestureDetector(
                                            onTap: _sendingComment
                                                ? null
                                                : () => setState(() =>
                                                    _pendingImages.removeAt(i)),
                                            child: Container(
                                              width: 20,
                                              height: 20,
                                              decoration: BoxDecoration(
                                                color: scheme.errorContainer,
                                                shape: BoxShape.circle,
                                                border: Border.all(
                                                  color:
                                                      AppSurfaces.card(context),
                                                  width: 1.5,
                                                ),
                                              ),
                                              child: Icon(
                                                Icons.close_rounded,
                                                size: 12,
                                                color: scheme.onErrorContainer,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      AnimatedSize(
                        duration: AppDesignTokens.motion(
                          context,
                          AppDesignTokens.fastMotion,
                        ),
                        curve: AppDesignTokens.emphasizedCurve,
                        alignment: Alignment.topCenter,
                        child: AnimatedSwitcher(
                          duration: AppDesignTokens.motion(
                            context,
                            AppDesignTokens.fastMotion,
                          ),
                          child: _replyingTo == null
                              ? const SizedBox.shrink()
                              : Padding(
                                  key: ValueKey('reply-${_replyingTo!.id}'),
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                      10,
                                      6,
                                      4,
                                      6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppSurfaces.inset(context),
                                      borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusSmall,
                                      ),
                                      border: Border(
                                        left: BorderSide(
                                          color: scheme.primary,
                                          width: 3,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                l10n.issueCommentReplyBanner(
                                                  _replyingTo!.authorNickname,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: scheme.primary,
                                                ),
                                              ),
                                              Text(
                                                _replyingTo!.body
                                                        .trim()
                                                        .isNotEmpty
                                                    ? _replyingTo!.body
                                                        .replaceAll('\n', ' ')
                                                        .trim()
                                                    : l10n
                                                        .issueCommentReplyImageFallback,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          tooltip: l10n.featureCancel,
                                          visualDensity: VisualDensity.compact,
                                          iconSize: 17,
                                          onPressed: _sendingComment
                                              ? null
                                              : () => setState(
                                                    () => _replyingTo = null,
                                                  ),
                                          icon: const Icon(Icons.close_rounded),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                        ),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: l10n.issueAddImage,
                            onPressed: _sendingComment ||
                                    _pickingImages ||
                                    _pendingImages.length >=
                                        IssuesService.maxImagesPerItem
                                ? null
                                : _pickCommentImages,
                            icon: _pickingImages
                                ? const ExpressiveLoadingIndicator(size: 18)
                                : const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 22,
                                  ),
                          ),
                          Expanded(
                            child: TextField(
                              controller: _commentController,
                              focusNode: _commentFocusNode,
                              enabled: !_sendingComment,
                              minLines: 1,
                              maxLines: 4,
                              maxLength: _replyAsOfficial ? 2000 : 1000,
                              keyboardType: TextInputType.multiline,
                              textInputAction: TextInputAction.newline,
                              decoration: InputDecoration(
                                hintText: l10n.issueCommentHint,
                                hintMaxLines: 1,
                                counterText: '',
                                isDense: true,
                                filled: true,
                                fillColor: AppSurfaces.inset(context),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusMedium),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PressScale(
                            scale: 0.94,
                            child: IconButton.filled(
                              onPressed: _sendingComment ? null : _sendComment,
                              icon: _sendingComment
                                  ? ExpressiveLoadingIndicator(
                                      size: 18,
                                      color: scheme.onPrimary,
                                    )
                                  : const Icon(Icons.send_rounded, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildIssueHeaderCard(BuildContext context, AppIssueSummary issue) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              IssueStatusBadge(status: issue.status, fontSize: 12),
              Text(
                '#${issue.id}',
                style: AppTheme.number(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              IssueTypeBadge(type: issue.type, fontSize: 12),
              if (issue.verificationStatus ==
                      IssueVerificationStatus.verified ||
                  issue.status == IssueStatus.resolved ||
                  issue.status == IssueStatus.partial)
                IssueVerificationBadge(
                  status: issue.verificationStatus,
                  fontSize: 11.5,
                ),
              if (issue.isPinned)
                AppBadge(
                  text: l10n.issuePinned,
                  background: scheme.primaryContainer,
                  foreground: scheme.onPrimaryContainer,
                  numeric: false,
                  fontSize: 11,
                ),
              if (issue.isHidden)
                AppBadge(
                  text: l10n.issueHiddenTag,
                  background: scheme.errorContainer,
                  foreground: scheme.onErrorContainer,
                  numeric: false,
                  fontSize: 11,
                ),
              if (issue.targetVersion != null)
                AppBadge(
                  text: l10n.issueTargetVersionBadge(issue.targetVersion!),
                  background: scheme.secondaryContainer,
                  foreground: scheme.onSecondaryContainer,
                  numeric: false,
                  fontSize: 11,
                ),
            ],
          ),
          const SizedBox(height: 12),
          SelectableText(
            issue.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 17.5,
                  fontWeight: FontWeight.w800,
                  color: scheme.onSurface,
                ),
          ),
          const SizedBox(height: 10),
          SelectableText(
            issue.body,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 14,
                  height: 1.55,
                  color: scheme.onSurface,
                ),
          ),
          if (issue.images.isNotEmpty) ...[
            const SizedBox(height: 12),
            IssueAttachmentStrip(
              images: issue.images,
              sourceLabel: l10n.issueImagesFromIssue,
            ),
          ],
          if (issue.labels.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final key in issue.labels)
                  AppBadge(
                    text: issueLabelText(context, key),
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurfaceVariant,
                    numeric: false,
                    fontSize: 11,
                  ),
              ],
            ),
          ],
          if (issue.appVersion != null || issue.platform != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.devices_outlined,
                      size: 14, color: scheme.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      [
                        if (issue.appVersion != null) issue.appVersion!,
                        if (issue.platform != null) issue.platform!,
                      ].join(' · '),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (_isAdmin && issue.contactPrivate != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.tertiaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: SelectableText(
                l10n.issuePrivateContactDisplay(issue.contactPrivate!),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onTertiaryContainer,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Divider(height: 1, color: scheme.outlineVariant),
          const SizedBox(height: 12),
          Row(
            children: [
              IssueAuthorAvatar(avatarId: issue.authorAvatarId, size: 26),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      issue.authorNickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    Text(
                      formatIssueRelativeTime(context, issue.createdAt),
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              IssueUpvoteButton(
                count: issue.upvoteCount,
                hasUpvoted: issue.hasUpvoted,
                busy: _voting,
                label: issue.hasUpvoted
                    ? l10n.issueUpvotedAction
                    : l10n.issueUpvoteAction,
                onTap: _toggleUpvote,
              ),
              if (!issue.isMine) ...[
                const SizedBox(width: 4),
                IssueContentMenu.issue(issue, onModerated: _onModerated),
              ],
            ],
          ),
          if (issue.isMine || _isAdmin) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (issue.isMine) ...[
                  OutlinedButton.icon(
                    onPressed: _updatingState ? null : _editMyIssue,
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                    label: Text(
                      l10n.issueEditAction,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _updatingState ? null : _toggleAuthorState,
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    icon: Icon(
                      issue.status == IssueStatus.closed
                          ? Icons.replay_rounded
                          : Icons.check_circle_outline_rounded,
                      size: 16,
                    ),
                    label: Text(
                      issue.status == IssueStatus.closed
                          ? l10n.issueAuthorReopen
                          : l10n.issueAuthorClose,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _updatingState ? null : _deleteMyIssue,
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      foregroundColor: scheme.error,
                      side: BorderSide(
                        color: scheme.error.withValues(alpha: 0.55),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 16),
                    label: Text(
                      l10n.issueAuthorDelete,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
                ],
                if (_isAdmin)
                  FilledButton.tonalIcon(
                    onPressed: _openAdminSheet,
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.tune_rounded, size: 16),
                    label: Text(
                      l10n.issueAdminActionButton,
                      style: const TextStyle(fontSize: 12.5),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildTimelineWidgets(
    BuildContext context,
    List<IssueTimelineEntry> entries,
  ) {
    final widgets = <Widget>[];
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      if (entry.isEvent) {
        widgets.add(_buildEventRow(context, entry.event!));
      } else {
        widgets.add(_buildCommentCard(context, entry.comment!));
      }
      if (i < entries.length - 1) {
        widgets.add(const SizedBox(height: 10));
      }
    }
    return widgets;
  }

  Widget _buildEventRow(BuildContext context, AppIssueEvent ev) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;

    String description;
    IconData icon;
    Color iconBg = AppSurfaces.inset(context);
    Color iconFg = scheme.onSurfaceVariant;

    switch (ev.eventType) {
      case 'status_change':
        final status = IssueStatus.fromApi(ev.toValue);
        final palette = AppColors.issueStatusColors(
            status.apiValue, Theme.of(context).brightness);
        iconBg = palette.background;
        iconFg = palette.foreground;
        icon = Icons.sync_alt_rounded;
        description = l10n.issueEventStatusChanged(
          ev.actorName,
          issueStatusLabel(context, status),
        );
      case 'verification_change':
        final fromStatus = IssueVerificationStatus.fromApi(ev.fromValue);
        final toStatus = IssueVerificationStatus.fromApi(ev.toValue);
        final palette = AppColors.issueVerificationColors(
          toStatus.apiValue,
          Theme.of(context).brightness,
        );
        iconBg = palette.background;
        iconFg = palette.foreground;
        icon = toStatus == IssueVerificationStatus.verified
            ? Icons.verified_outlined
            : Icons.hourglass_bottom_rounded;
        description = l10n.issueVerificationEventLabel(
          issueVerificationLabel(context, fromStatus),
          issueVerificationLabel(context, toStatus),
        );
      case 'version_set':
        icon = Icons.sell_outlined;
        if (ev.toValue != null && ev.toValue!.isNotEmpty) {
          iconBg = scheme.secondaryContainer;
          iconFg = scheme.onSecondaryContainer;
          description = l10n.issueEventVersionSet(ev.actorName, ev.toValue!);
        } else {
          description = l10n.issueEventVersionCleared(ev.actorName);
        }
      case 'pinned':
        icon = Icons.push_pin_rounded;
        iconBg = scheme.primaryContainer;
        iconFg = scheme.onPrimaryContainer;
        description = l10n.issueEventPinned(ev.actorName);
      case 'unpinned':
        icon = Icons.push_pin_outlined;
        description = l10n.issueEventUnpinned(ev.actorName);
      case 'closed_by_author':
        icon = Icons.check_circle_outline_rounded;
        description = l10n.issueEventClosedByAuthor(ev.actorName);
      case 'reopened':
        icon = Icons.replay_rounded;
        final openPalette =
            AppColors.issueStatusColors('open', Theme.of(context).brightness);
        iconBg = openPalette.background;
        iconFg = openPalette.foreground;
        description = l10n.issueEventReopened(ev.actorName);
      default:
        icon = Icons.timeline_rounded;
        description = '${ev.actorName} · ${ev.eventType}';
    }

    final isNewProgress = _initialReadCursor != null &&
        ev.isOfficial &&
        AppIssueDetail.isOfficialProgressEventType(ev.eventType) &&
        ev.id > _initialReadCursor!.readProgressEventId;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: iconBg,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: iconFg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (isNewProgress)
                      AppBadge(
                        text: l10n.issueUnreadNewTag,
                        background: scheme.errorContainer,
                        foreground: scheme.onErrorContainer,
                        numeric: false,
                        fontSize: 10,
                      ),
                  ],
                ),
                if (ev.note != null && ev.note!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(context),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                    child: Text(
                      ev.note!,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  formatIssueRelativeTime(context, ev.createdAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentCard(BuildContext context, AppIssueComment cmt) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final quote = cmt.replyTo;
    return KeyedSubtree(
      key: _commentKeys.putIfAbsent(cmt.id, GlobalKey.new),
      child: AppCard(
        outlined: cmt.isOfficial,
        color: cmt.isOfficial
            ? Color.alphaBlend(
                scheme.primaryContainer.withValues(alpha: 0.25),
                AppSurfaces.card(context),
              )
            : null,
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                // 左侧整体用 Expanded 承接剩余空间，保证右侧时间始终贴齐卡片右缘。
                Expanded(
                  child: Row(
                    children: [
                      IssueAuthorAvatar(
                        avatarId: cmt.authorAvatarId,
                        isOfficial: cmt.isOfficial,
                        size: 26,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          cmt.authorNickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                      if (cmt.isOfficial) ...[
                        const SizedBox(width: 6),
                        AppBadge(
                          text: l10n.issueOfficialBadge,
                          background: scheme.primaryContainer,
                          foreground: scheme.onPrimaryContainer,
                          numeric: false,
                          fontSize: 10.5,
                        ),
                        if (_initialReadCursor != null &&
                            cmt.id > _initialReadCursor!.readReplyId) ...[
                          const SizedBox(width: 4),
                          AppBadge(
                            text: l10n.issueUnreadNewTag,
                            background: scheme.errorContainer,
                            foreground: scheme.onErrorContainer,
                            numeric: false,
                            fontSize: 10,
                          ),
                        ],
                      ] else if (cmt.isAuthor) ...[
                        const SizedBox(width: 6),
                        AppBadge(
                          text: l10n.issueAuthorBadge,
                          background: scheme.secondaryContainer,
                          foreground: scheme.onSecondaryContainer,
                          numeric: false,
                          fontSize: 10.5,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatIssueRelativeTime(context, cmt.createdAt),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (!cmt.isOfficial &&
                    !cmt.isMine &&
                    (cmt.authorPlayerId == null ||
                        cmt.authorPlayerId != _myPlayerId)) ...[
                  const SizedBox(width: 4),
                  IssueContentMenu.comment(cmt, onModerated: _onModerated),
                ],
              ],
            ),
            if (quote != null) ...[
              const SizedBox(height: 8),
              Material(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  onTap: () => _jumpToComment(quote.id),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(
                          color: scheme.primary.withValues(alpha: 0.75),
                          width: 3,
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.issueCommentReplyingTo(quote.authorNickname),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          quote.body.trim().isNotEmpty
                              ? quote.body
                              : l10n.issueCommentReplyImageFallback,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (cmt.body.trim().isNotEmpty) ...[
              const SizedBox(height: 8),
              SelectableText(
                cmt.body,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: scheme.onSurface,
                ),
              ),
            ],
            if (cmt.images.isNotEmpty) ...[
              const SizedBox(height: 10),
              IssueAttachmentStrip(
                images: cmt.images,
                sourceLabel: l10n.issueImagesFromComment,
              ),
            ],
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (cmt.isMine && !cmt.isOfficial) ...[
                  TextButton.icon(
                    onPressed: (_deletingCommentId != null || _sendingComment)
                        ? null
                        : () => _deleteMyComment(cmt),
                    style: TextButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      foregroundColor: scheme.error,
                      splashFactory: NoSplash.splashFactory,
                      overlayColor: Colors.transparent,
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, size: 15),
                    label: Text(
                      l10n.flowDelete,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                TextButton.icon(
                  onPressed: (_sendingComment || _deletingCommentId == cmt.id)
                      ? null
                      : () => _startReply(cmt),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    minimumSize: Size.zero,
                    foregroundColor: scheme.onSurfaceVariant,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: Colors.transparent,
                  ),
                  icon: const Icon(Icons.reply_rounded, size: 15),
                  label: Text(
                    l10n.issueCommentReplyAction,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 开发者管理底部面板：独立 StatefulWidget 持有控制器并在 dispose 释放。
class _AdminManageSheet extends StatefulWidget {
  final AppIssueSummary issue;

  const _AdminManageSheet({required this.issue});

  @override
  State<_AdminManageSheet> createState() => _AdminManageSheetState();
}

class _AdminManageSheetState extends State<_AdminManageSheet> {
  late IssueStatus _status;
  late IssueVerificationStatus _verificationStatus;
  late bool _isPinned;
  late bool _isHidden;
  late final TextEditingController _versionController;
  late final TextEditingController _noteController;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _status = widget.issue.status;
    _verificationStatus = widget.issue.verificationStatus;
    _isPinned = widget.issue.isPinned;
    _isHidden = widget.issue.isHidden;
    _versionController =
        TextEditingController(text: widget.issue.targetVersion ?? '');
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _versionController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final updated = await IssuesService.instance.adminUpdateIssue(
        widget.issue.id,
        status: _status,
        verificationStatus: _verificationStatus,
        targetVersion: _versionController.text.trim(),
        isPinned: _isPinned,
        isHidden: _isHidden,
        note: _noteController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(updated);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '保存开发者处理',
                source: 'chiffonmai',
              ),
      );
      setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(l10n.issueAdminDeleteConfirmTitle('${widget.issue.id}')),
        content: Text(l10n.issueAdminDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.issueAdminDelete),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await IssuesService.instance.adminDeleteIssue(widget.issue.id);
      if (!mounted) return;
      Navigator.of(context).pop('deleted');
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(
        e is AppError
            ? e
            : AppErrorMapper.from(
                e,
                stack: stack,
                stage: '删除反馈',
                source: 'chiffonmai',
              ),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 16, 20, 20 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.issueAdminPanelTitle('${widget.issue.id}'),
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final s in IssueStatus.values)
                  FilterPill(
                    label: issueStatusLabel(context, s),
                    selected: _status == s,
                    onTap: _saving ? null : () => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              l10n.issueVerificationChangeTitle,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilterPill(
                  label: l10n.issueVerificationUnverified,
                  selected:
                      _verificationStatus == IssueVerificationStatus.unverified,
                  onTap: _saving
                      ? null
                      : () => setState(() => _verificationStatus =
                          IssueVerificationStatus.unverified),
                ),
                FilterPill(
                  label: l10n.issueVerificationVerified,
                  selected:
                      _verificationStatus == IssueVerificationStatus.verified,
                  onTap: _saving
                      ? null
                      : () => setState(() => _verificationStatus =
                          IssueVerificationStatus.verified),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _versionController,
              enabled: !_saving,
              maxLines: 1,
              maxLength: 32,
              scrollPadding: const EdgeInsets.only(bottom: 80),
              decoration: const InputDecoration()
                  .insetLabel(context)
                  .copyWith(
                    labelText: l10n.issueAdminTargetVersionLabel,
                    hintText: l10n.issueAdminTargetVersionHint,
                    hintMaxLines: 1,
                    counterText: '',
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _noteController,
              enabled: !_saving,
              maxLength: 240,
              minLines: 2,
              maxLines: 3,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              scrollPadding: const EdgeInsets.only(bottom: 80),
              decoration: const InputDecoration()
                  .insetLabel(context)
                  .copyWith(
                    labelText: l10n.issueAdminNoteLabel,
                    hintText: l10n.issueAdminNoteHint,
                    hintMaxLines: 1,
                    counterText: '',
                  ),
            ),
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _isPinned,
              onChanged: _saving ? null : (v) => setState(() => _isPinned = v),
              title: Text(l10n.issueAdminPinLabel),
            ),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: _isHidden,
              onChanged: _saving ? null : (v) => setState(() => _isHidden = v),
              title: Text(l10n.issueAdminHideLabel),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                OutlinedButton.icon(
                  onPressed: _saving ? null : _delete,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.error,
                    side: BorderSide(color: scheme.error.withValues(alpha: 0.6)),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: Text(l10n.issueAdminDelete),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: Text(l10n.issueAdminSave),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
