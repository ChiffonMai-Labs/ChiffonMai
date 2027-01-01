import 'package:flutter/material.dart';

import '../l10n/LocalizationsExtension.dart';
import '../service/Account/AccountStore.dart';
import '../service/History/ChartLastPlayService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import '../widgets/AppUi.dart';

/// 谱面详情页的本地「上次游玩记录」卡片（仅读本机缓存，无记录时不占位）。
class ChartLastPlayStrip extends StatefulWidget {
  const ChartLastPlayStrip({
    super.key,
    required this.songId,
    required this.levelIndex,
  });

  final int songId;
  final int levelIndex;

  @override
  State<ChartLastPlayStrip> createState() => _ChartLastPlayStripState();
}

class _ChartLastPlayStripState extends State<ChartLastPlayStrip> {
  List<ChartLastPlayEntry> _entries = const [];
  bool _expanded = false;
  int _loadGen = 0;

  @override
  void initState() {
    super.initState();
    CurrentDataSourceNotifier.instance.addListener(_reload);
    AccountStore.revision.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    CurrentDataSourceNotifier.instance.removeListener(_reload);
    AccountStore.revision.removeListener(_reload);
    super.dispose();
  }

  @override
  void didUpdateWidget(ChartLastPlayStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songId != widget.songId ||
        oldWidget.levelIndex != widget.levelIndex) {
      _expanded = false;
      _reload();
    }
  }

  Future<void> _reload() async {
    final gen = ++_loadGen;
    if (widget.songId <= 0 || widget.levelIndex < 0) {
      if (mounted) setState(() => _entries = const []);
      return;
    }
    try {
      String? lxnsCode;
      if (CurrentDataSourceNotifier.instance.value ==
          RefreshDataSource.luoxue) {
        lxnsCode =
            await AccountStore.activeAccountIdOf(RefreshDataSource.luoxue);
      }
      final entries = await ChartLastPlayService.instance.loadForChart(
        songId: widget.songId,
        levelIndex: widget.levelIndex,
        lxnsFriendCode: lxnsCode,
      );
      if (!mounted || gen != _loadGen) return;
      setState(() => _entries = entries);
    } catch (_) {
      if (!mounted || gen != _loadGen) return;
      setState(() => _entries = const []);
    }
  }

  String _sourceLabel(BuildContext context, String source) {
    final l10n = context.l10n;
    return switch (source) {
      'recent' => l10n.lastPlaySourceRecent,
      'lxns_history' => l10n.lastPlaySourceLxnsHistory,
      'manual' => l10n.lastPlaySourceManual,
      _ => l10n.lastPlaySourceLocalHistory,
    };
  }

  String _formatTime(DateTime? dt) {
    if (dt == null) return '—';
    final local = dt.toLocal();
    final mm = local.month.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final mi = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$mm-$dd $hh:$mi';
  }

  @override
  Widget build(BuildContext context) {
    if (_entries.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final shown = _expanded ? _entries : _entries.take(1).toList();
    final moreCount = _entries.length - 1;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.history_rounded, size: 16, color: scheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.lastPlaySectionTitle,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  l10n.lastPlayCoverageHint,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            AnimatedSize(
              duration: AppDesignTokens.motion(
                context,
                AppDesignTokens.fastMotion,
              ),
              curve: AppDesignTokens.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  for (final (index, entry) in shown.indexed) ...[
                    if (index > 0) ...[
                      const SizedBox(height: 6),
                      Divider(height: 1, color: scheme.outlineVariant),
                      const SizedBox(height: 6),
                    ],
                    _buildEntryRow(context, entry),
                  ],
                ],
              ),
            ),
            if (moreCount > 0) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => setState(() => _expanded = !_expanded),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: Icon(
                    _expanded
                        ? Icons.expand_less_rounded
                        : Icons.expand_more_rounded,
                    size: 16,
                  ),
                  label: Text(
                    _expanded
                        ? l10n.lastPlayCollapse
                        : l10n.lastPlayExpandMore('$moreCount'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildEntryRow(BuildContext context, ChartLastPlayEntry entry) {
    final scheme = Theme.of(context).colorScheme;
    final fc = entry.fc?.trim() ?? '';
    final fs = entry.fs?.trim() ?? '';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    _formatTime(entry.playedAt),
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 6),
                  AppBadge(
                    text: _sourceLabel(context, entry.source),
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurfaceVariant,
                    numeric: false,
                    fontSize: 10,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  if (entry.dxScore != null && entry.dxScore! > 0) ...[
                    Text(
                      'DX ${entry.dxScore}',
                      style: AppTheme.number(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  if (fc.isNotEmpty) ...[
                    AppBadge(
                      text: fc.toUpperCase(),
                      background: AppSurfaces.inset(context),
                      foreground: scheme.onSurfaceVariant,
                      numeric: false,
                      fontSize: 10,
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (fs.isNotEmpty)
                    AppBadge(
                      text: fs.toUpperCase(),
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
        const SizedBox(width: 8),
        Text(
          '${entry.achievements.toStringAsFixed(4)}%',
          style: AppTheme.number(
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
      ],
    );
  }
}
