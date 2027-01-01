import 'package:flutter/material.dart';

import '../l10n/LocalizationsExtension.dart';
import '../service/Account/AccountStore.dart';
import '../service/Score/RivalSnapshotStore.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../page/Score/FriendComparePage.dart';
import 'AppUi.dart';

/// 谱面详情页的离线对战好友对比条（无已启用或匹配的对战好友时返回空占位，绝不发起网络请求）。
class RivalChartStrip extends StatefulWidget {
  const RivalChartStrip({
    super.key,
    required this.songId,
    required this.levelIndex,
    this.myAchievements,
    this.myDxScore,
  });

  final int songId;
  final int levelIndex;
  final double? myAchievements;
  final int? myDxScore;

  @override
  State<RivalChartStrip> createState() => _RivalChartStripState();
}

class _RivalChartStripState extends State<RivalChartStrip> {
  List<RivalChartMatch> _matches = const [];
  int _loadGen = 0;

  @override
  void initState() {
    super.initState();
    RivalSnapshotStore.instance.revision.addListener(_reload);
    AccountStore.revision.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    RivalSnapshotStore.instance.revision.removeListener(_reload);
    AccountStore.revision.removeListener(_reload);
    super.dispose();
  }

  @override
  void didUpdateWidget(RivalChartStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songId != widget.songId ||
        oldWidget.levelIndex != widget.levelIndex) {
      _reload();
    }
  }

  Future<void> _reload() async {
    final gen = ++_loadGen;
    if (widget.songId <= 0 || widget.levelIndex < 0) {
      if (mounted) setState(() => _matches = const []);
      return;
    }
    try {
      final matches = await RivalSnapshotStore.instance.lookupChart(
        widget.songId,
        widget.levelIndex,
      );
      if (!mounted || gen != _loadGen) return;
      setState(() => _matches = matches);
    } catch (_) {
      if (!mounted || gen != _loadGen) return;
      setState(() => _matches = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_matches.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final mine = widget.myAchievements;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        onTap: () {
          FocusManager.instance.primaryFocus?.unfocus();
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const FriendComparePage()),
          );
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.people_outline_rounded,
                    size: 16, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.rivalSectionTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  l10n.rivalSnapshotHint,
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final (index, match) in _matches.indexed) ...[
              if (index > 0) ...[
                const SizedBox(height: 6),
                Divider(height: 1, color: scheme.outlineVariant),
                const SizedBox(height: 6),
              ],
              _buildRow(context, match, mine, brightness),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRow(
    BuildContext context,
    RivalChartMatch match,
    double? mine,
    Brightness brightness,
  ) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final score = match.score;
    final hasMine = mine != null && mine > 0;
    final diff = hasMine ? mine - score.achievements : 0.0;
    final Color diffColor;
    final String diffText;
    if (!hasMine) {
      diffColor = scheme.onSurfaceVariant;
      diffText = '';
    } else if (diff.abs() < 0.00005) {
      diffColor = AppColors.warningOrange(brightness);
      diffText = l10n.rivalTie;
    } else if (diff > 0) {
      diffColor = AppColors.successGreen(brightness);
      diffText = '${l10n.rivalAhead} +${diff.toStringAsFixed(4)}%';
    } else {
      diffColor = AppColors.errorRed(brightness);
      diffText = '${l10n.rivalBehind} ${diff.toStringAsFixed(4)}%';
    }

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                match.nickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  if (score.dxScore > 0) ...[
                    Text(
                      'DX ${score.dxScore}',
                      style: AppTheme.number(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (score.fc.isNotEmpty) ...[
                    AppBadge(
                      text: score.fc.toUpperCase(),
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      numeric: false,
                      fontSize: 10,
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (score.fs.isNotEmpty)
                    AppBadge(
                      text: score.fs.toUpperCase(),
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      numeric: false,
                      fontSize: 10,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${score.achievements.toStringAsFixed(4)}%',
              style: AppTheme.number(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                color: scheme.onSurface,
              ),
            ),
            if (diffText.isNotEmpty)
              Text(
                diffText,
                style: AppTheme.number(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: diffColor,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
