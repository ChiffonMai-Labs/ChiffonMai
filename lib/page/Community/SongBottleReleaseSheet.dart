import 'package:flutter/material.dart';

import '../../entity/Community/SongBottle.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CommentTextValidator.dart';
import '../../utils/CoverUtil.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BlockedContentToast.dart';
import '../../widgets/MarqueeText.dart';

/// 「写感想并放回海洋」底部面板结果。
class SongBottleReleaseInput {
  final String message;
  final bool isAnonymous;

  const SongBottleReleaseInput({
    required this.message,
    required this.isAnonymous,
  });
}

Future<SongBottleReleaseInput?> showSongBottleReleaseSheet(
  BuildContext context, {
  required SongBottle bottle,
}) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showModalBottomSheet<SongBottleReleaseInput>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SongBottleReleaseSheet(bottle: bottle),
  );
}

class _SongBottleReleaseSheet extends StatefulWidget {
  final SongBottle bottle;

  const _SongBottleReleaseSheet({required this.bottle});

  @override
  State<_SongBottleReleaseSheet> createState() =>
      _SongBottleReleaseSheetState();
}

class _SongBottleReleaseSheetState extends State<_SongBottleReleaseSheet> {
  final _messageController = TextEditingController();
  bool _isAnonymous = false;
  bool _validating = false;

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitWithMessage() async {
    if (_validating) return;
    final l10n = context.l10n;
    final text = _messageController.text.trim();
    if (text.characters.length < 2) {
      AppToast.show(l10n.bottleReleaseMsgTooShort, tone: AppToastTone.warning);
      return;
    }
    setState(() => _validating = true);
    try {
      final err =
          await CommentTextValidator.validate(text, allowWhereQuestion: true);
      if (!mounted) return;
      if (err != null) {
        showBlockedContentToast(context, {l10n.flowComments: err});
        return;
      }
      Navigator.of(context).pop(
        SongBottleReleaseInput(message: text, isAnonymous: _isAnonymous),
      );
    } finally {
      if (mounted) setState(() => _validating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final b = widget.bottle;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.bottleReleaseSheetTitle,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  onPressed:
                      _validating ? null : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: CoverUtil.buildCoverWidget(b.songId, 42),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MarqueeText(
                          text: b.songTitle,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            SongTypeBadge(
                              songId: b.songId,
                              type: b.songType,
                              fontSize: 9.5,
                            ),
                            ChartDifficultyBadge(
                              songId: b.songId,
                              levelIndex: b.levelIndex,
                              label:
                                  '${ChartDifficulty.labelOf(b.levelIndex, isUtage: b.isUtage)}${b.displayDifficultySuffix}',
                              fontSize: 9.5,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _messageController,
              enabled: !_validating,
              minLines: 3,
              maxLines: 5,
              maxLength: 240,
              keyboardType: TextInputType.multiline,
              textInputAction: TextInputAction.newline,
              scrollPadding: const EdgeInsets.only(bottom: 80),
              decoration: const InputDecoration()
                  .insetLabel(context)
                  .copyWith(
                    hintText: l10n.bottleReleaseHint,
                    alignLabelWithHint: true,
                  ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _isAnonymous,
                onChanged: _validating
                    ? null
                    : (v) => setState(() => _isAnonymous = v),
                title: Text(
                  l10n.bottleReleaseAnonTitle,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  l10n.bottleReleaseAnonSubtitle,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _validating
                        ? null
                        : () => Navigator.of(context).pop(
                              const SongBottleReleaseInput(
                                message: '',
                                isAnonymous: false,
                              ),
                            ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: Text(l10n.bottleReleaseSubmitPlain),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: _validating ? null : _submitWithMessage,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: Text(l10n.bottleReleaseSubmitWithMsg),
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
