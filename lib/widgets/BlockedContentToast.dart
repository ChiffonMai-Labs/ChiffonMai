import 'package:flutter/material.dart';

import '../l10n/LocalizationsExtension.dart';
import '../utils/CommentTextValidator.dart';
import 'AppDialogs.dart';
import 'AppToast.dart';

/// 原文仅在本次提交的详情弹窗中展示，不送入错误日志。
void showBlockedContentToast(
    BuildContext context, Map<String, BlockedContent> fields) {
  final l10n = context.l10n;
  if (fields.values.every((value) => value.isEmpty)) {
    AppToast.show(l10n.flowContentCannotBeEmpty, tone: AppToastTone.warning);
    return;
  }
  AppToast.show(
    l10n.blockedContentSummary,
    tone: AppToastTone.warning,
    actionLabel: l10n.errDetails,
    onAction: () {
      if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) {
        return;
      }
      showDialog<void>(
        context: context,
        builder: (ctx) {
          final theme = Theme.of(ctx);
          return AppDialog(
            title: l10n.blockedContentTitle,
            tone: AppDialogTone.warning,
            content: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final field in fields.entries) ...[
                  Text(field.key, style: theme.textTheme.titleMedium),
                  for (final group in {
                    l10n.blockedContentWords: field.value.words,
                    l10n.blockedContentPhones: field.value.phones,
                  }.entries)
                    if (group.value.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(group.key,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          )),
                      for (final snippet in group.value) Text(snippet),
                    ],
                  const SizedBox(height: 12),
                ],
              ],
            ),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.featureGotIt),
              ),
            ],
          );
        },
      );
    },
  );
}
