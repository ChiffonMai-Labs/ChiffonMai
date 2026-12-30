import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../entity/Community/AppIssue.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/IssuesService.dart';
import '../../service/System/LogExportService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../utils/CommentTextValidator.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/BlockedContentToast.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/CharterWidgets.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import 'IssueUiWidgets.dart';

/// 提交新问题反馈或功能许愿页面；传入 [editingIssue] 时进入编辑模式。
class IssueCreatePage extends StatefulWidget {
  const IssueCreatePage({
    super.key,
    this.charterProposal = false,
    this.reviewAccount,
    this.editingIssue,
  });

  final String? reviewAccount;
  final bool charterProposal;
  final AppIssueSummary? editingIssue;
  static const charterPrefix = '[Charter]';

  @override
  State<IssueCreatePage> createState() => _IssueCreatePageState();
}

class _IssueCreatePageState extends State<IssueCreatePage> {
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _contactController = TextEditingController();

  IssueType _type = IssueType.bug;
  final Set<String> _selectedLabels = <String>{};
  bool _includeEnvironment = true;
  // 私密排查日志仅在内存持有且默认关闭，不持久化、不进入公开正文。
  bool _includeDiagnostics = false;
  bool _loadingDiagnostics = false;
  String? _diagnosticLogSnapshot;
  String? _diagnosticInlineError;
  int _diagnosticsLoadGen = 0;
  bool _submitting = false;
  bool _pickingImages = false;
  final List<String> _existingImages = <String>[];
  final List<PickedIssueImage> _pendingImages = <PickedIssueImage>[];

  IssueReporterIdentity _identity = const IssueReporterIdentity();
  IssueEnvironmentInfo? _envInfo;

  bool get _isEditing => widget.editingIssue != null;
  bool get _canAttachDiagnostics =>
      !_isEditing &&
      _type == IssueType.bug &&
      widget.reviewAccount == null &&
      !widget.charterProposal;
  int get _totalImageCount => _existingImages.length + _pendingImages.length;

  @override
  void initState() {
    super.initState();
    final editing = widget.editingIssue;
    if (editing != null) {
      _type = editing.type;
      _titleController.text = editing.title;
      _bodyController.text = editing.body;
      _selectedLabels.addAll(editing.labels);
      _existingImages.addAll(editing.images);
      _includeEnvironment = false;
      return;
    }
    if (widget.reviewAccount != null) {
      _contactController.text = widget.reviewAccount!;
    }
    if (widget.charterProposal || widget.reviewAccount != null) {
      _type = IssueType.other;
      _includeEnvironment = false;
    }
    _loadContextInfo();
  }

  Future<void> _loadContextInfo() async {
    final identityFuture = widget.reviewAccount == null
        ? IssuesService.instance.resolveReporterIdentity()
        : Future.value(const IssueReporterIdentity());
    final envFuture = IssuesService.instance.collectEnvironmentInfo();
    final identity = await identityFuture;
    final env = await envFuture;
    if (!mounted) return;
    setState(() {
      _identity = identity;
      _envInfo = env;
      if (identity.nickname != null &&
          _nicknameController.text.trim().isEmpty) {
        _nicknameController.text = identity.nickname!;
      }
    });
  }

  @override
  void dispose() {
    _diagnosticsLoadGen++;
    _diagnosticLogSnapshot = null;
    _titleController.dispose();
    _bodyController.dispose();
    _nicknameController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  void _clearDiagnostics() {
    _diagnosticsLoadGen++;
    setState(() {
      _includeDiagnostics = false;
      _loadingDiagnostics = false;
      _diagnosticLogSnapshot = null;
      _diagnosticInlineError = null;
    });
  }

  void _onTypeChanged(IssueType next) {
    if (_submitting || _type == next) return;
    setState(() => _type = next);
    if (next != IssueType.bug) {
      _clearDiagnostics();
    }
  }

  Future<void> _toggleDiagnostics(bool enabled) async {
    if (_submitting || !_canAttachDiagnostics) return;
    if (!enabled) {
      _clearDiagnostics();
      return;
    }
    final gen = ++_diagnosticsLoadGen;
    setState(() {
      _includeDiagnostics = true;
      _loadingDiagnostics = true;
      _diagnosticLogSnapshot = null;
      _diagnosticInlineError = null;
    });
    try {
      final snippet =
          await LogExportService.instance.buildRecentDiagnosticSnippet();
      if (!mounted ||
          gen != _diagnosticsLoadGen ||
          !_canAttachDiagnostics ||
          !_includeDiagnostics) {
        return;
      }
      if (snippet.isEmpty) {
        setState(() {
          _includeDiagnostics = false;
          _loadingDiagnostics = false;
          _diagnosticLogSnapshot = null;
          _diagnosticInlineError = context.l10n.issueDiagnosticsEmpty;
        });
        return;
      }
      setState(() {
        _loadingDiagnostics = false;
        _diagnosticLogSnapshot = snippet;
        _diagnosticInlineError = null;
      });
    } catch (_) {
      if (!mounted || gen != _diagnosticsLoadGen) return;
      setState(() {
        _includeDiagnostics = false;
        _loadingDiagnostics = false;
        _diagnosticLogSnapshot = null;
        _diagnosticInlineError = context.l10n.issueDiagnosticsLoadFailed;
      });
    }
  }

  Future<void> _showDiagnosticsPreview() async {
    final snapshot = _diagnosticLogSnapshot;
    if (snapshot == null || snapshot.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = context.l10n;
    final lineCount = snapshot.split('\n').length;
    final kb = (utf8.encode(snapshot).length / 1024).toStringAsFixed(1);
    final keep = await showDialog<bool>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        return AppAlertDialog(
          title: Text(l10n.issueDiagnosticsPreviewTitle),
          subtitle: l10n.issueDiagnosticsSummary('$lineCount', kb),
          content: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.52,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer.withValues(alpha: 0.45),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: Text(
                    l10n.issueDiagnosticsPreviewNotice,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: scheme.onSecondaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(ctx),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: SingleChildScrollView(
                      child: SelectableText(
                        snapshot,
                        style: AppTheme.number(
                          fontSize: 11.5,
                          height: 1.45,
                          color: scheme.onSurface,
                        ).copyWith(fontFamily: 'monospace'),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(l10n.issueDiagnosticsRemoveButton),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(l10n.issueDiagnosticsKeepButton),
            ),
          ],
        );
      },
    );
    if (!mounted || keep != false) return;
    _clearDiagnostics();
  }

  void _toggleLabel(String key) {
    setState(() {
      if (_selectedLabels.contains(key)) {
        _selectedLabels.remove(key);
      } else if (_selectedLabels.length < 3) {
        _selectedLabels.add(key);
      }
    });
  }

  Future<void> _pickImages() async {
    if (_submitting || _pickingImages) return;
    setState(() => _pickingImages = true);
    try {
      final added = await pickIssueImages(
        context,
        currentCount: _totalImageCount,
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

  Future<void> _submit() async {
    if (_submitting) return;
    FocusManager.instance.primaryFocus?.unfocus();

    final l10n = context.l10n;
    final summary = _titleController.text.trim();
    final title = widget.charterProposal
        ? '${IssueCreatePage.charterPrefix} $summary'
        : summary;
    final body = _bodyController.text.trim();
    if (summary.characters.length < 3) {
      AppToast.show(l10n.issueTitleTooShort, tone: AppToastTone.warning);
      return;
    }
    if (body.characters.length < 5) {
      AppToast.show(l10n.issueBodyTooShort, tone: AppToastTone.warning);
      return;
    }

    final attachingDiagnostics = _canAttachDiagnostics &&
        _includeDiagnostics &&
        (_diagnosticLogSnapshot?.trim().isNotEmpty ?? false);
    final diagnosticsSnapshot =
        attachingDiagnostics ? _diagnosticLogSnapshot : null;
    if (_loadingDiagnostics) {
      AppToast.show(l10n.issueDiagnosticsLoading, tone: AppToastTone.info);
      return;
    }

    setState(() => _submitting = true);
    try {
      final nick = _nicknameController.text.trim();
      final fields = {
        l10n.flowTitle: title,
        l10n.blockedContentDescription: body,
        if (nick.isNotEmpty) l10n.flowNickname: nick,
      };
      final blocked = <String, BlockedContent>{};
      for (final field in fields.entries) {
        final result = await CommentTextValidator.validate(
          field.value,
          allowWhereQuestion: true,
          allowCommunityMetaTerms: true,
        );
        if (!mounted) return;
        if (result != null) blocked[field.key] = result;
      }
      if (blocked.isNotEmpty) {
        showBlockedContentToast(context, blocked);
        return;
      }

      final uploadedUrls = <String>[];
      for (final img in _pendingImages) {
        final url = await IssuesService.instance.uploadIssueImage(img.bytes);
        uploadedUrls.add(url);
      }

      if (_isEditing) {
        final editing = widget.editingIssue!;
        final updated = await IssuesService.instance.updateMyIssue(
          editing.id,
          type: _type,
          title: title,
          body: body,
          labels: _selectedLabels.toList(growable: false),
          images: [..._existingImages, ...uploadedUrls],
          previousType: editing.type,
          anonymousAuthor: editing.isMine && editing.authorPlayerId == null,
        );
        if (!mounted) return;
        AppToast.show(l10n.issueEditSuccess, tone: AppToastTone.success);
        Navigator.of(context).pop(updated);
        return;
      }

      final detail = await IssuesService.instance.createIssue(
        type: _type,
        title: title,
        body: body,
        labels: _selectedLabels.toList(growable: false),
        images: uploadedUrls,
        nickname: nick.isEmpty ? null : nick,
        contact: _contactController.text.trim(),
        includeEnvironment: _includeEnvironment,
        includeDiagnostics: attachingDiagnostics,
        diagnosticLog: diagnosticsSnapshot,
        accountReview: widget.reviewAccount != null,
      );
      if (!mounted) return;
      _diagnosticLogSnapshot = null;
      AppToast.show(
        l10n.issueSubmitSuccess('${detail.issue.id}'),
        tone: AppToastTone.success,
      );
      Navigator.of(context).pop(detail);
    } catch (e, stack) {
      if (!mounted) return;
      final appError = e is AppError
          ? e
          : AppErrorMapper.from(
              e,
              stack: stack,
              stage: _isEditing ? '编辑反馈' : '提交反馈',
              source: 'chiffonmai',
            );
      if (!_isEditing && attachingDiagnostics && appError.httpStatus == 400) {
        setState(() {
          _diagnosticInlineError = appError.userMessage.isNotEmpty
              ? appError.userMessage
              : l10n.issueDiagnosticsLoadFailed;
        });
      }
      AppToast.showError(
        appError,
        title: _isEditing
            ? l10n.issueEditTitle
            : widget.reviewAccount != null
                ? l10n.participationAppeal
                : widget.charterProposal
                    ? l10n.charterNew
                    : l10n.issueCreateTitle,
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    final bodyHint = widget.charterProposal ? l10n.charterEvidence : switch (_type) {
      IssueType.bug => l10n.issueBodyHintBug,
      IssueType.feature => l10n.issueBodyHintFeature,
      IssueType.other => l10n.issueBodyHintOther,
    };

    return BackgroundPageScaffold(
      title: _isEditing
          ? l10n.issueEditTitle
          : widget.reviewAccount != null
              ? l10n.participationAppeal
              : widget.charterProposal
                  ? l10n.charterNew
                  : l10n.issueCreateTitle,
      resizeToAvoidBottomInset: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            AppDesignTokens.gutter,
            6,
            AppDesignTokens.gutter,
            20 + (bottomInset > 0 ? 0 : safeBottom),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.reviewAccount != null)
                Text(l10n.participationPrivacy)
              else if (widget.charterProposal)
                CharterProposalNoticeCard(message: l10n.charterReview)
              else
                AnimatedChoiceBar<IssueType>(
                  values: IssueType.values,
                  value: _type,
                  label: (t) => issueTypeLabel(context, t),
                  onChanged: _submitting ? null : _onTypeChanged,
                ),
              const SizedBox(height: AppDesignTokens.cardGap),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _titleController,
                      enabled: !_submitting,
                      maxLines: 1,
                      maxLength: widget.charterProposal ? 120 - IssueCreatePage.charterPrefix.length - 1 : 120,
                      scrollPadding: const EdgeInsets.only(bottom: 96),
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration()
                          .insetLabel(context)
                          .copyWith(
                            labelText: l10n.issueTitleLabel,
                            hintText: widget.charterProposal ? l10n.charterProposalTitle : l10n.issueTitleHint,
                            hintMaxLines: 1,
                          ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _bodyController,
                      enabled: !_submitting,
                      maxLength: 2000,
                      minLines: 5,
                      maxLines: 10,
                      scrollPadding: const EdgeInsets.only(bottom: 96),
                      keyboardType: TextInputType.multiline,
                      textInputAction: TextInputAction.newline,
                      decoration: const InputDecoration()
                          .insetLabel(context)
                          .copyWith(
                            labelText: l10n.issueBodyLabel,
                            hintText: bodyHint,
                            hintMaxLines: 1,
                            alignLabelWithHint: true,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDesignTokens.cardGap),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.issueLabelsTitle,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final key in IssueLabelKeys.all)
                          FilterPill(
                            label: issueLabelText(context, key),
                            selected: _selectedLabels.contains(key),
                            onTap:
                                _submitting ? null : () => _toggleLabel(key),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDesignTokens.cardGap),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.issueImagesSectionTitle,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                        if (_totalImageCount < IssuesService.maxImagesPerItem)
                          OutlinedButton.icon(
                            onPressed: (_submitting || _pickingImages)
                                ? null
                                : _pickImages,
                            style: OutlinedButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              side: BorderSide(color: scheme.outlineVariant),
                            ),
                            icon: _pickingImages
                                ? const ExpressiveLoadingIndicator(size: 15)
                                : const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 16,
                                  ),
                            label: Text(
                              l10n.issueAddImage,
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          ),
                      ],
                    ),
                    if (_existingImages.isNotEmpty ||
                        _pendingImages.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (var i = 0; i < _existingImages.length; i++)
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                PressScale(
                                  scale: 0.95,
                                  child: GestureDetector(
                                    onTap: () {
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                      showIssueImageGallery(
                                        context,
                                        providers: [
                                          for (final url in _existingImages)
                                            CachedNetworkImageProvider(url),
                                          for (final item in _pendingImages)
                                            MemoryImage(item.bytes),
                                        ],
                                        initialIndex: i,
                                        sourceLabel: l10n.issueImagesFromIssue,
                                      );
                                    },
                                    child: Container(
                                      width: 76,
                                      height: 76,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          AppDesignTokens.radiusSmall,
                                        ),
                                        border: Border.all(
                                          color: scheme.outlineVariant,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: CachedNetworkImage(
                                        imageUrl: _existingImages[i],
                                        fit: BoxFit.cover,
                                        placeholder: (_, __) => Container(
                                          color: AppSurfaces.inset(context),
                                          child: const Center(
                                            child: ExpressiveLoadingIndicator(
                                              size: 16,
                                            ),
                                          ),
                                        ),
                                        errorWidget: (_, __, ___) => Container(
                                          color: AppSurfaces.inset(context),
                                          child: Icon(
                                            Icons.broken_image_outlined,
                                            size: 18,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: -6,
                                  right: -6,
                                  child: GestureDetector(
                                    onTap: _submitting
                                        ? null
                                        : () => setState(
                                              () => _existingImages.removeAt(i),
                                            ),
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: scheme.errorContainer,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppSurfaces.card(context),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 13,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          for (var i = 0; i < _pendingImages.length; i++)
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                PressScale(
                                  scale: 0.95,
                                  child: GestureDetector(
                                    onTap: () {
                                      FocusManager.instance.primaryFocus
                                          ?.unfocus();
                                      showIssueImageGallery(
                                        context,
                                        providers: [
                                          for (final url in _existingImages)
                                            CachedNetworkImageProvider(url),
                                          for (final item in _pendingImages)
                                            MemoryImage(item.bytes),
                                        ],
                                        initialIndex:
                                            _existingImages.length + i,
                                        sourceLabel: l10n.issueImagesFromIssue,
                                      );
                                    },
                                    child: Container(
                                      width: 76,
                                      height: 76,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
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
                                ),
                                Positioned(
                                  top: -6,
                                  right: -6,
                                  child: GestureDetector(
                                    onTap: _submitting
                                        ? null
                                        : () => setState(
                                              () => _pendingImages.removeAt(i),
                                            ),
                                    child: Container(
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: scheme.errorContainer,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: AppSurfaces.card(context),
                                          width: 1.5,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 13,
                                        color: scheme.onErrorContainer,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (!_isEditing) ...[
                const SizedBox(height: AppDesignTokens.cardGap),
                AppCard(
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
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Row(
                            children: [
                              IssueAuthorAvatar(
                                avatarId: _identity.avatarId,
                                size: 26,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  l10n.issueIdentityLoggedIn(_identity.nickname!),
                                  style: TextStyle(
                                    fontSize: 13,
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
                          padding: const EdgeInsets.only(bottom: 10),
                          child: TextField(
                            controller: _nicknameController,
                            enabled: !_submitting,
                            maxLines: 1,
                            maxLength: 40,
                            scrollPadding: const EdgeInsets.only(bottom: 96),
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration()
                                .insetLabel(context)
                                .copyWith(
                                  labelText: l10n.issueIdentityAnonymousHint,
                                  hintMaxLines: 1,
                                  counterText: '',
                                ),
                          ),
                        ),
                      TextField(
                        controller: _contactController,
                        enabled: !_submitting,
                        maxLines: 1,
                        maxLength: 120,
                        scrollPadding: const EdgeInsets.only(bottom: 96),
                        textInputAction: TextInputAction.done,
                        decoration: const InputDecoration()
                            .insetLabel(context)
                            .copyWith(
                              labelText: l10n.issueContactLabel,
                              hintText: l10n.issueContactHint,
                              hintMaxLines: 1,
                              counterText: '',
                            ),
                      ),
                      const SizedBox(height: 6),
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
                ),
                AnimatedReveal(
                  visible: _canAttachDiagnostics,
                  child: Padding(
                    padding: const EdgeInsets.only(top: AppDesignTokens.cardGap),
                    child: _buildDiagnosticsCard(context),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              PressScale(
                scale: 0.98,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusMedium),
                    ),
                  ),
                  icon: _submitting
                      ? ExpressiveLoadingIndicator(
                          size: 18,
                          color: scheme.onPrimary,
                        )
                      : Icon(
                          _isEditing ? Icons.check_rounded : Icons.send_rounded,
                          size: 18,
                        ),
                  label: Text(
                    _isEditing ? l10n.issueSaveChanges : l10n.issueSubmitButton,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiagnosticsCard(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final snapshot = _diagnosticLogSnapshot;
    final lineCount = snapshot == null ? 0 : snapshot.split('\n').length;
    final kb = snapshot == null
        ? '0.0'
        : (utf8.encode(snapshot).length / 1024).toStringAsFixed(1);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            value: _includeDiagnostics,
            onChanged: _submitting ? null : _toggleDiagnostics,
            title: Text(
              l10n.issueDiagnosticsToggleTitle,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                l10n.issueDiagnosticsToggleSubtitle,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Text(
            l10n.issueDiagnosticsPrivacyNote,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (_loadingDiagnostics) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const ExpressiveLoadingIndicator(size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.issueDiagnosticsLoading,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (snapshot != null && !_loadingDiagnostics) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
                border: Border.all(color: scheme.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          l10n.issueDiagnosticsSummary('$lineCount', kb),
                          style: AppTheme.number(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _submitting ? null : _showDiagnosticsPreview,
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          side: BorderSide(color: scheme.outlineVariant),
                        ),
                        icon: const Icon(Icons.visibility_outlined, size: 15),
                        label: Text(
                          l10n.issueDiagnosticsPreviewButton,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: _submitting ? null : _clearDiagnostics,
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          foregroundColor: scheme.error,
                        ),
                        child: Text(
                          l10n.issueDiagnosticsRemoveButton,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          if (_diagnosticInlineError != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 16,
                    color: scheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _diagnosticInlineError!,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
