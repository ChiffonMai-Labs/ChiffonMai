import '../l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';

import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/ChartDifficulty.dart';
import '../utils/ColorUtil.dart';
import '../utils/SongDetailPreferences.dart';
import 'AppUi.dart';
import 'AppDialogs.dart';
import 'SettingsGroupUi.dart';

/// 弹出「管理难度记忆」对话框（供系统设置页统一行入口直接调用）。
Future<void> showSongDetailDifficultyMemoryDialog(BuildContext context) =>
    showDialog<void>(
      context: context,
      builder: (_) => const _DifficultyMemoryDialog(),
    );

/// 可直接放入 [SettingsGroup] 的「默认打开难度」统一行（2×2 统一 42dp 按钮）。
class SongDetailDifficultySettings extends StatefulWidget {
  const SongDetailDifficultySettings({super.key});

  @override
  State<SongDetailDifficultySettings> createState() =>
      _SongDetailDifficultySettingsState();
}

/// 可直接放入 [SettingsGroup] 的「难度记忆」开关与管理入口行。
class SongDetailDifficultyMemorySettings extends StatelessWidget {
  const SongDetailDifficultyMemorySettings({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = SongDetailPreferences.instance;
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: preferences,
      builder: (context, _) {
        final count = preferences.remembered.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SettingsSwitchRow(
              icon: Icons.history_rounded,
              title: l10n.songDifficultyMemory,
              subtitle: l10n.songDifficultyMemoryHint,
              value: preferences.rememberEnabled,
              onChanged:
                  preferences.loaded ? preferences.setRememberEnabled : null,
            ),
            if (preferences.memorySaveFailed)
              const Padding(
                padding: EdgeInsets.fromLTRB(56, 0, 16, 8),
                child: _DifficultyMemorySaveError(),
              ),
            const SettingsDivider(),
            SettingsActionRow(
              icon: Icons.list_alt_outlined,
              title: l10n.songDifficultyMemoryManage,
              valueText: '$count',
              valueNumeric: true,
              enabled: preferences.loaded,
              onTap: preferences.loaded
                  ? () => showSongDetailDifficultyMemoryDialog(context)
                  : null,
            ),
          ],
        );
      },
    );
  }
}

class _DifficultyMemoryDialog extends StatefulWidget {
  const _DifficultyMemoryDialog();

  @override
  State<_DifficultyMemoryDialog> createState() =>
      _DifficultyMemoryDialogState();
}

class _DifficultyMemoryDialogState extends State<_DifficultyMemoryDialog> {
  final _preferences = SongDetailPreferences.instance;
  final _selected = <String>{};

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AppAlertDialog(
        title: Text(context.l10n.flowClearAll),
        content: Text(context.l10n.songDifficultyMemoryClearAllConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.featureCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.flowClearAll),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await _clear(_preferences.remembered.keys.toSet());
    }
  }

  Future<void> _clear(Set<String> songIds) async {
    setState(_selected.clear);
    await _preferences.clearRememberedDifficulties(songIds);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) {
        final songs = _preferences.remembered;
        final ids = songs.keys.toList().reversed.toList();
        return AppAlertDialog(
          icon: const Icon(Icons.history_rounded),
          title: Text(l10n.songDifficultyMemoryManage),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: songs.isEmpty
                    ? SingleChildScrollView(
                        child: AppDialogEmpty(
                          icon: Icons.history_rounded,
                          message: l10n.songDifficultyMemoryEmpty,
                        ),
                      )
                    : ListView.separated(
                        shrinkWrap: true,
                        padding: EdgeInsets.zero,
                        itemCount: ids.length,
                        separatorBuilder: (_, __) => const Divider(),
                        itemBuilder: (context, index) {
                          final id = ids[index];
                          final song = songs[id]!;
                          final isUtage =
                              ChartDifficulty.isUtageSong(id, type: song.type);
                          return CheckboxListTile(
                            key: ValueKey(id),
                            contentPadding: EdgeInsets.zero,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: Text(song.title),
                            subtitle: Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                SongTypeBadge(songId: id, type: song.type),
                                ChartDifficultyBadge(
                                  songId: id,
                                  levelIndex: song.index,
                                  label: isUtage
                                      ? '${ChartDifficulty.utageLabel} ${song.index + 1}'
                                      : null,
                                ),
                              ],
                            ),
                            value: _selected.contains(id),
                            onChanged: (selected) => setState(() {
                              if (selected == true) {
                                _selected.add(id);
                              } else {
                                _selected.remove(id);
                              }
                            }),
                          );
                        },
                      ),
              ),
              if (_preferences.memorySaveFailed)
                const _DifficultyMemorySaveError(),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l10n.featureClose),
            ),
            if (songs.isNotEmpty) ...[
              TextButton(
                onPressed: _clearAll,
                child: Text(l10n.flowClearAll),
              ),
              FilledButton(
                onPressed: _selected.any(songs.containsKey)
                    ? () => _clear(Set.of(_selected))
                    : null,
                child: Text(l10n.songDifficultyMemoryClearSelected),
              ),
            ],
          ],
        );
      },
    );
  }
}

class _DifficultyMemorySaveError extends StatelessWidget {
  const _DifficultyMemorySaveError();

  @override
  Widget build(BuildContext context) => Align(
        alignment: AlignmentDirectional.centerStart,
        child: TextButton.icon(
          onPressed: SongDetailPreferences.instance.retryMemorySave,
          icon: const Icon(Icons.error_outline, size: 16),
          style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error),
          label: Text(context.l10n.settingSaveFailed),
        ),
      );
}

class _SongDetailDifficultySettingsState
    extends State<SongDetailDifficultySettings> {
  final _preferences = SongDetailPreferences.instance;

  @override
  void initState() {
    super.initState();
    _preferences.load();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: _preferences,
      builder: (context, _) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const SettingsIconTile(icon: Icons.layers_outlined),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.l10n.defaultDifficulty,
                    style: SettingsTypography.rowTitle(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            for (final pair in const [
              [ChartDifficulty.basic, ChartDifficulty.advanced],
              [ChartDifficulty.expert, ChartDifficulty.master],
            ]) ...[
              Row(children: [
                Expanded(child: _choice(context, pair[0])),
                const SizedBox(width: 8),
                Expanded(child: _choice(context, pair[1])),
              ]),
              if (pair[0] == ChartDifficulty.basic) const SizedBox(height: 8),
            ],
            const SizedBox(height: 8),
            Text(
              context.l10n.defaultDifficultyNote,
              style: SettingsTypography.rowSubtitle(context),
            ),
            if (_preferences.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  context.l10n.settingSaveFailed,
                  style: TextStyle(fontSize: 12, color: scheme.error),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _choice(BuildContext context, int difficulty) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final selected = _preferences.difficulty == difficulty;
    final palette = AppColors.difficultyBadge(difficulty, brightness);
    final color = palette.foreground;
    final accent = ColorUtil.getCardColor(difficulty);
    final label = ChartDifficulty.labelOf(difficulty);
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: AnimatedContainer(
          duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
          height: 42,
          decoration: BoxDecoration(
            color: selected
                ? Color.alphaBlend(
                    accent.withValues(alpha: .14),
                    AppSurfaces.card(context),
                  )
                : AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            border: Border.all(
              color: selected ? accent : scheme.outlineVariant,
              width: selected ? 1.5 : 0.75,
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              splashFactory: NoSplash.splashFactory,
              highlightColor: Colors.transparent,
              onTap: !_preferences.loaded ||
                      (selected && _preferences.error == null)
                  ? null
                  : () => _preferences.setDifficulty(difficulty),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected
                            ? color
                            : accent.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? color : scheme.onSurface,
                          ),
                        ),
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 4),
                      Icon(Icons.check_rounded, size: 15, color: color),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
