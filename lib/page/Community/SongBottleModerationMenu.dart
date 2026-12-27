import 'package:flutter/material.dart';

import '../../entity/Community/SongBottle.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/SongBottleService.dart';
import '../../utils/AppError.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';

enum BottleAction { report, block, hide, delete }

class SongBottleModerationMenu extends StatelessWidget {
  final bool mine;
  final bool anonymous;
  final ValueChanged<BottleAction>? onSelected;

  const SongBottleModerationMenu({
    super.key,
    required this.mine,
    required this.anonymous,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    PopupMenuItem<BottleAction> option(
            BottleAction action, IconData icon, String label) =>
        PopupMenuItem(
            value: action,
            child: Row(children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Flexible(child: Text(label)),
            ]));
    return PopupMenuButton<BottleAction>(
      tooltip: l10n.issueContentActions,
      enabled: onSelected != null,
      onSelected: onSelected,
      icon: const Icon(Icons.more_horiz_rounded, size: 20),
      itemBuilder: (_) => mine
          ? [
              option(
                  BottleAction.delete, Icons.delete_outline, l10n.flowDelete),
            ]
          : [
              option(
                  BottleAction.report, Icons.flag_outlined, l10n.commentReport),
              option(BottleAction.block, Icons.block_outlined,
                  l10n.bottleBlockAuthor),
              if (anonymous)
                option(BottleAction.hide, Icons.visibility_off_outlined,
                    l10n.issueHideContent),
            ],
    );
  }
}

Future<String?> chooseBottleReportReason(BuildContext context) =>
    showDialog<String>(
        context: context, builder: (_) => const _BottleReportReasonDialog());

class _BottleReportReasonDialog extends StatefulWidget {
  const _BottleReportReasonDialog();

  @override
  State<_BottleReportReasonDialog> createState() =>
      _BottleReportReasonDialogState();
}

class _BottleReportReasonDialogState extends State<_BottleReportReasonDialog> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final reasons = [
      l10n.commentReasonAd,
      l10n.commentReasonAbuse,
      l10n.bottleSafetyReason,
      l10n.issueReasonInappropriate,
      l10n.commentReasonOther,
    ];
    return AppAlertDialog(
      title: Text(l10n.bottleReportTitle),
      subtitle: l10n.bottleReportHint,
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
                  ? Icon(
                      Icons.check_rounded,
                      color: Theme.of(context).colorScheme.primary,
                    )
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

/// 名单仅使用服务端提供的屏蔽编号和时间，避免把匿名作者与公开身份关联。
class SongBottleBlocksDialog extends StatefulWidget {
  final VoidCallback onChanged;
  const SongBottleBlocksDialog({super.key, required this.onChanged});

  @override
  State<SongBottleBlocksDialog> createState() => _SongBottleBlocksDialogState();
}

class _SongBottleBlocksDialogState extends State<SongBottleBlocksDialog> {
  List<SongBottleBlock>? _blocks;
  AppError? _error;
  int? _removing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final blocks = await SongBottleService.instance.fetchBlocks();
      if (mounted) setState(() => _blocks = blocks);
    } catch (e, stack) {
      if (!mounted) return;
      setState(() => _error = e is AppError
          ? e
          : AppErrorMapper.from(e,
              stack: stack,
              stage: context.l10n.blockedUsersTitle,
              source: 'chiffonmai'));
    }
  }

  Future<void> _unblock(int id) async {
    if (_removing != null) return;
    final changed = widget.onChanged;
    final l10n = context.l10n;
    setState(() => _removing = id);
    try {
      await SongBottleService.instance.unblock(id);
      changed();
      if (!mounted) return;
      setState(() => _blocks!.removeWhere((item) => item.id == id));
      AppToast.show(l10n.commentUnblockToast, tone: AppToastTone.success);
    } catch (e, stack) {
      if (!mounted) return;
      AppToast.showError(e is AppError
          ? e
          : AppErrorMapper.from(e,
              stack: stack, stage: l10n.commentUnblock, source: 'chiffonmai'));
    } finally {
      if (mounted) setState(() => _removing = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final blocks = _blocks;
    final local = MaterialLocalizations.of(context);
    return AppAlertDialog(
      title: Text(l10n.blockedUsersTitle),
      scrollable: true,
      content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.bottleBlocksHint),
            const SizedBox(height: 12),
            if (_error != null)
              EmptyState(
                  error: _error, actionLabel: l10n.flowRetry, onAction: _load)
            else if (blocks == null)
              const Center(child: ExpressiveLoadingIndicator(size: 28))
            else if (blocks.isEmpty)
              Text(l10n.blockedUsersEmpty)
            else
              SizedBox(
                  width: double.maxFinite,
                  height: MediaQuery.sizeOf(context).height * .34,
                  child: ListView.builder(
                      primary: false,
                      itemCount: blocks.length,
                      itemBuilder: (ctx, index) {
                        final block = blocks[index];
                        final date = block.createdAt;
                        return Row(children: [
                          Expanded(
                              child: Text('#${block.id}' +
                                  (date == null
                                      ? ''
                                      : '\n${local.formatShortDate(date)} · ${TimeOfDay.fromDateTime(date).format(context)}'))),
                          TextButton(
                              onPressed: _removing == null
                                  ? () => _unblock(block.id)
                                  : null,
                              child: _removing == block.id
                                  ? const ExpressiveLoadingIndicator(size: 18)
                                  : Text(l10n.commentUnblock)),
                        ]);
                      })),
          ]),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l10n.confirm))
      ],
    );
  }
}
