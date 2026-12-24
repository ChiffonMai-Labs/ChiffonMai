import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constant/AppLinks.dart';
import '../../entity/Community/AppIssue.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/CommentBlockStore.dart';
import '../../service/Community/IssueModerationStore.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';

/// 反馈和回复的更多菜单：举报，以及屏蔽作者（匿名内容改为隐藏该条）。
class IssueContentMenu extends StatelessWidget {
  final String contentKey;
  final String contentLabel;
  final String content;
  final List<String> images;
  final String? authorPlayerId;
  final String authorNickname;
  final VoidCallback onModerated;

  IssueContentMenu.issue(
    AppIssueSummary issue, {
    super.key,
    required this.onModerated,
  })  : contentKey = IssueModerationStore.issueKey(issue.id),
        contentLabel = '反馈 #${issue.id}',
        content = '${issue.title}\n${issue.body}',
        images = issue.images,
        authorPlayerId = issue.authorPlayerId,
        authorNickname = issue.authorNickname;

  IssueContentMenu.comment(
    AppIssueComment comment, {
    super.key,
    required this.onModerated,
  })  : contentKey = IssueModerationStore.commentKey(comment.id),
        contentLabel = '反馈 #${comment.issueId} 的回复 ${comment.id}',
        content = comment.body,
        images = comment.images,
        authorPlayerId = comment.authorPlayerId,
        authorNickname = comment.authorNickname;

  Future<void> _report(BuildContext context) async {
    final l10n = context.l10n;
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _ReportReasonDialog(),
    );
    if (reason == null) return;
    final body = [
      '${l10n.issueReportTitle}：$reason',
      '',
      '内容：$contentLabel',
      '作者：$authorNickname（${authorPlayerId ?? '匿名'}）',
      '',
      content,
      ...images,
    ].join('\n');
    // 手动编码：queryParameters 会把空格写成加号，邮件 App 会原样显示。
    final uri = Uri(
      scheme: 'mailto',
      path: AppLinks.supportEmail,
      query: 'subject=${Uri.encodeComponent('${l10n.issueReportTitle}：$contentLabel')}'
          '&body=${Uri.encodeComponent(body)}',
    );
    try {
      if (await ExternalLaunchUtil.open(uri)) return;
    } catch (_) {}
    await Clipboard.setData(
        ClipboardData(text: '${AppLinks.supportEmail}\n\n$body'));
    AppToast.show(l10n.commentReportCopied, tone: AppToastTone.success);
  }

  Future<void> _hide(BuildContext context, BlockedCommentUser? author) async {
    final l10n = context.l10n;
    if (author != null) {
      await CommentBlockStore.block(author);
      AppToast.show(l10n.commentBlockToast, tone: AppToastTone.success);
    } else {
      await IssueModerationStore.hide(contentKey);
      AppToast.show(l10n.issueContentHiddenToast, tone: AppToastTone.success);
    }
    onModerated();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final author =
        IssueModerationStore.authorOf(authorPlayerId, authorNickname);
    return PopupMenuButton<String>(
      tooltip: l10n.issueContentActions,
      onSelected: (value) =>
          value == 'report' ? _report(context) : _hide(context, author),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'report',
          child: Row(
            children: [
              const Icon(Icons.flag_outlined, size: 18),
              const SizedBox(width: 8),
              Text(l10n.commentReport),
            ],
          ),
        ),
        PopupMenuItem(
          value: 'hide',
          child: Row(
            children: [
              Icon(
                author != null
                    ? Icons.block_outlined
                    : Icons.visibility_off_outlined,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(author != null ? l10n.commentBlock : l10n.issueHideContent),
            ],
          ),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(Icons.more_horiz_rounded,
            size: 20, color: scheme.onSurfaceVariant),
      ),
    );
  }
}

class _ReportReasonDialog extends StatefulWidget {
  const _ReportReasonDialog();

  @override
  State<_ReportReasonDialog> createState() => _ReportReasonDialogState();
}

class _ReportReasonDialogState extends State<_ReportReasonDialog> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reasons = [
      l10n.commentReasonAd,
      l10n.commentReasonAbuse,
      l10n.issueReasonInappropriate,
      l10n.commentReasonOther,
    ];
    return AppAlertDialog(
      title: Text(l10n.issueReportTitle),
      subtitle: l10n.issueReportHint,
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (i, reason) in reasons.indexed) ...[
            if (i > 0) const SizedBox(height: 8),
            AppDialogOption(
              title: reason,
              selected: _selected == i,
              trailing: _selected == i
                  ? Icon(Icons.check_rounded,
                      color: Theme.of(context).colorScheme.primary)
                  : null,
              onTap: () => setState(() => _selected = i),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(reasons[_selected]),
          child: Text(l10n.commentReportSubmit),
        ),
      ],
    );
  }
}
