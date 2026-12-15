import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/service/Collection/CollectionProgressService.dart';
import 'package:my_first_flutter_app/utils/AppDesignTokens.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';

class CollectionExtraHint extends StatelessWidget {
  final List<CollectionExtraRule> extras;

  const CollectionExtraHint({super.key, required this.extras});

  String _extraText(BuildContext context) {
    final l = context.l10n;
    final lines = extras.map((rule) {
      final (kind, value) = rule;
      return switch (kind) {
        CollectionExtra.credit => l.extraCredit,
        CollectionExtra.repeat => l.extraRepeat(value),
        CollectionExtra.plays => l.extraPlays(value),
        CollectionExtra.sonic => l.extraSpeed,
        CollectionExtra.stars => l.extraStars(value),
        CollectionExtra.miss => l.extraMiss(value),
        CollectionExtra.players => l.extraPlayers(value),
        CollectionExtra.minimum => l.extraMinimum(value),
        CollectionExtra.side => l.extraSide(value),
        CollectionExtra.matching => l.extraMatch,
        CollectionExtra.win => l.extraWin,
        CollectionExtra.loss => l.extraLoss,
        CollectionExtra.title => l.extraTitle(value),
        CollectionExtra.partner => l.extraPartner(value),
        CollectionExtra.dark => l.extraDark,
        CollectionExtra.bright => l.extraBright,
        CollectionExtra.unknown => value,
      };
    });
    return [...lines, l.extraReference].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final orange = AppColors.warningOrange(Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: orange.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      ),
      child: Row(
        children: [
          Icon(Icons.tips_and_updates_outlined, size: 16, color: orange),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _extraText(context),
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: orange,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
