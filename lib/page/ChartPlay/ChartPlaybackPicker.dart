import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../../constant/AppLinks.dart';
import '../../service/ChartPlay/ChartPlaySettingsStore.dart';
import '../../service/ChartPlay/SongMaidataPageService.dart';
import '../../service/Media/SongMediaCache.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../utils/NetworkTypeUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppSwitch.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import 'ChartPlayPage.dart';

class ChartPlaybackChoice {
  final String inote;
  final bool loadAudio;
  final bool loadPv;

  const ChartPlaybackChoice({
    required this.inote,
    required this.loadAudio,
    required this.loadPv,
  });
}

String? _extractInoteLevel(String maidataContent, String inote) {
  final match = RegExp(
    '^&lv_${RegExp.escape(inote)}\\s*=\\s*(.+)\\r?\$',
    multiLine: true,
  ).firstMatch(maidataContent);
  final raw = match?.group(1)?.trim();
  if (raw == null || raw.isEmpty) return null;
  return raw;
}

/// 统一的谱面播放前难度与资源选择对话框。
Future<ChartPlaybackChoice?> showChartDifficultyDialog(
  BuildContext context, {
  required String songTitle,
  required String maidataContent,
  required List<String> inotes,
  required String Function(String inote) labelBuilder,
  required Color Function(BuildContext dialogContext, String inote) colorBuilder,
  required bool initialLoadAudio,
  required ValueChanged<bool> onLoadAudioChanged,
  bool showPvOption = false,
  bool initialLoadPv = false,
  ValueChanged<bool>? onLoadPvChanged,
  String? pvOptionTitle,
  String? pvOptionSubtitle,
  bool pvCellularWarning = false,
  bool showCredit = true,
  Future<({bool loadAudio, bool loadPv, bool pvCellularWarning})> Function()?
      loadInitialOptions,
}) {
  return showDialog<ChartPlaybackChoice>(
    context: context,
    builder: (_) => _ChartDifficultyDialog(
      songTitle: songTitle,
      maidataContent: maidataContent,
      inotes: inotes,
      labelBuilder: labelBuilder,
      colorBuilder: colorBuilder,
      initialLoadAudio: initialLoadAudio,
      onLoadAudioChanged: onLoadAudioChanged,
      showPvOption: showPvOption,
      initialLoadPv: initialLoadPv,
      onLoadPvChanged: onLoadPvChanged,
      pvOptionTitle: pvOptionTitle,
      pvOptionSubtitle: pvOptionSubtitle,
      pvCellularWarning: pvCellularWarning,
      showCredit: showCredit,
      loadInitialOptions: loadInitialOptions,
    ),
  );
}

class _ChartDifficultyDialog extends StatefulWidget {
  final String songTitle;
  final String maidataContent;
  final List<String> inotes;
  final String Function(String inote) labelBuilder;
  final Color Function(BuildContext dialogContext, String inote) colorBuilder;
  final bool initialLoadAudio;
  final ValueChanged<bool> onLoadAudioChanged;
  final bool showPvOption;
  final bool initialLoadPv;
  final ValueChanged<bool>? onLoadPvChanged;
  final String? pvOptionTitle;
  final String? pvOptionSubtitle;
  final bool pvCellularWarning;
  final bool showCredit;
  final Future<({bool loadAudio, bool loadPv, bool pvCellularWarning})>
      Function()? loadInitialOptions;

  const _ChartDifficultyDialog({
    required this.songTitle,
    required this.maidataContent,
    required this.inotes,
    required this.labelBuilder,
    required this.colorBuilder,
    required this.initialLoadAudio,
    required this.onLoadAudioChanged,
    required this.showPvOption,
    required this.initialLoadPv,
    required this.onLoadPvChanged,
    this.pvOptionTitle,
    this.pvOptionSubtitle,
    required this.pvCellularWarning,
    required this.showCredit,
    this.loadInitialOptions,
  });

  @override
  State<_ChartDifficultyDialog> createState() => _ChartDifficultyDialogState();
}

class _ChartDifficultyDialogState extends State<_ChartDifficultyDialog> {
  late bool _loadAudio = widget.initialLoadAudio;
  late bool _loadPv = widget.initialLoadPv;
  late bool _pvCellularWarning = widget.pvCellularWarning;
  bool _audioTouched = false;
  bool _pvTouched = false;
  bool _loadingOptions = false;
  bool _isConfirming = false;
  Future<void>? _optionsFuture;

  @override
  void initState() {
    super.initState();
    final loader = widget.loadInitialOptions;
    if (loader != null) {
      _loadingOptions = true;
      _optionsFuture = _resolveInitialOptions(loader);
    }
  }

  Future<void> _resolveInitialOptions(
    Future<({bool loadAudio, bool loadPv, bool pvCellularWarning})> Function()
        loader,
  ) async {
    try {
      final resolved = await loader();
      if (!mounted) return;
      setState(() {
        if (!_audioTouched) _loadAudio = resolved.loadAudio;
        if (!_pvTouched) _loadPv = resolved.loadPv;
        _pvCellularWarning = resolved.pvCellularWarning;
        _loadingOptions = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingOptions = false);
    }
  }

  Future<void> _onSelectDifficulty(String inote) async {
    if (_isConfirming) return;
    _isConfirming = true;
    try {
      if (_optionsFuture != null) {
        await _optionsFuture;
        if (!mounted) return;
      }
      var finalLoadPv = _loadPv;
      if (widget.showPvOption && _loadPv && _pvCellularWarning) {
        final decision = await _confirmCellularPvPlayback(context);
        if (decision == null || !mounted) return;
        finalLoadPv = decision;
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        ChartPlaybackChoice(
          inote: inote,
          loadAudio: _loadAudio,
          loadPv: finalLoadPv,
        ),
      );
    } finally {
      _isConfirming = false;
    }
  }

  Widget _optionRow(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onToggle,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onToggle(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: scheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.35,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            AppSwitch(value: value, onChanged: onToggle),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return AppAlertDialog(
      icon: appDialogIconTile(
        Icons.play_circle_outline_rounded,
        scheme.primary,
      ),
      title: Text(l10n.flowSelectDifficulty),
      subtitle: widget.songTitle,
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.chartPlayDifficultySection,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          for (final (index, inote) in widget.inotes.indexed) ...[
            if (index > 0) const SizedBox(height: 8),
            Builder(
              builder: (itemContext) {
                final color = widget.colorBuilder(itemContext, inote);
                final level = _extractInoteLevel(widget.maidataContent, inote);
                return PressScale(
                  child: Material(
                    color: color,
                    borderRadius: BorderRadius.circular(
                      AppDesignTokens.radiusSmall,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      onTap: () => _onSelectDifficulty(inote),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  widget.labelBuilder(inote),
                                  style: AppTheme.font(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              if (level != null) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusPill,
                                    ),
                                  ),
                                  child: Text(
                                    'Lv.$level',
                                    style: AppTheme.number(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                              ],
                              const Icon(
                                Icons.play_arrow_rounded,
                                size: 20,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                l10n.chartPlayOptionsSection,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              if (_loadingOptions) ...[
                const SizedBox(width: 8),
                const ExpressiveLoadingIndicator(size: 12),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(
                AppDesignTokens.radiusMedium,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _optionRow(
                  context,
                  icon: Icons.music_note_rounded,
                  title: l10n.flowLoadAudio,
                  subtitle: l10n.flowTurnOffToLoadTheChartWithout,
                  value: _loadAudio,
                  onToggle: (value) {
                    setState(() {
                      _audioTouched = true;
                      _loadAudio = value;
                    });
                    widget.onLoadAudioChanged(value);
                  },
                ),
                if (widget.showPvOption) ...[
                  Divider(
                    height: 1,
                    indent: 14,
                    endIndent: 14,
                    color: scheme.outlineVariant.withValues(alpha: 0.5),
                  ),
                  _optionRow(
                    context,
                    icon: Icons.ondemand_video_rounded,
                    title: widget.pvOptionTitle ?? l10n.chartPlayLoadPv,
                    subtitle:
                        widget.pvOptionSubtitle ?? l10n.chartPlayLoadPvSubtitle,
                    value: _loadPv,
                    onToggle: (value) {
                      setState(() {
                        _pvTouched = true;
                        _loadPv = value;
                      });
                      widget.onLoadPvChanged?.call(value);
                    },
                  ),
                ],
              ],
            ),
          ),
          if (widget.showPvOption && _loadPv && _pvCellularWarning) ...[
            const SizedBox(height: 10),
            Builder(
              builder: (bannerContext) {
                final warningColor = AppColors.warningOrange(
                  Theme.of(bannerContext).brightness,
                );
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: warningColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(
                      AppDesignTokens.radiusSmall,
                    ),
                    border: Border.all(
                      color: warningColor.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.signal_cellular_alt_rounded,
                        size: 18,
                        color: warningColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.chartPlayCellularPvBanner,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            fontWeight: FontWeight.w600,
                            color: warningColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          const SizedBox(height: 12),
          Text(
            l10n.flowRenderedChartsAreForReferenceAndMay,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (widget.showCredit) ...[
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  LinkPill(
                    label: '${AppLinks.simaiFlutterCreditName} · MIT',
                    onTap: () => _openChartCreditUrl(
                      context,
                      AppLinks.simaiFlutterProjectUrl,
                    ),
                  ),
                  LinkPill(
                    label: l10n.chartPlayLxnsNoteStyleCreditPill,
                    onTap: () => _openChartCreditUrl(
                      context,
                      AppLinks.lxnsChartEngineProjectUrl,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.featureCancel),
        ),
      ],
    );
  }
}

bool _isUtage(SongMaidataPageService song) =>
    song.genre == '宴会場' ||
    song.songType == 'UTAGE' ||
    (song.songId.length == 6 && int.tryParse(song.songId) != null);

String chartInoteLabel(
    SongMaidataPageService song, List<String> inotes, String inote) {
  if (!_isUtage(song)) {
    return SongMaidataPageService.inoteDifficultyMap[inote] ?? inote;
  }
  final index = inotes.indexOf(inote);
  return inotes.length > 1 && index >= 0
      ? '${ChartDifficulty.utageLabel} ${index + 1}'
      : ChartDifficulty.utageLabel;
}

Color chartInoteColor(
    BuildContext context, SongMaidataPageService song, String inote) {
  if (_isUtage(song)) {
    return AppColors.utageAccent(brightness: Theme.of(context).brightness);
  }
  return Color(SongMaidataPageService.inoteColorMap[inote] ?? 0xFF9E9E9E);
}

/// 移动网络下未缓存 PV 时弹出二次确认：true=继续下载，false=不加载 PV 进入，null=取消。
Future<bool?> _confirmCellularPvPlayback(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (ctx) {
      final l10n = ctx.l10n;
      final scheme = Theme.of(ctx).colorScheme;
      final warningColor = AppColors.warningOrange(Theme.of(ctx).brightness);
      return AppAlertDialog(
        icon: appDialogIconTile(Icons.warning_amber_rounded, warningColor),
        title: Text(l10n.chartPlayCellularPvDialogTitle),
        scrollable: true,
        actionColumns: 1,
        content: Text(
          l10n.chartPlayCellularPvDialogBody,
          style: TextStyle(
            fontSize: 14,
            height: 1.45,
            color: scheme.onSurfaceVariant,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: Text(l10n.featureCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.chartPlayCellularEnterWithoutPv),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.chartPlayCellularContinueDownload),
          ),
        ],
      );
    },
  );
}

/// 谱面代码和歌曲详情共用同一个播放入口。
Future<void> showChartPlayback(
  BuildContext context, {
  required SongMaidataPageService song,
  required String content,
  required List<String> inotes,
}) async {
  if (content.isEmpty) return;
  final route = ModalRoute.of(context);
  final trimmedSongId = song.songId.trim();
  final hasNumericSongId = RegExp(r'^\d+$').hasMatch(trimmedSongId);

  Future<({bool loadAudio, bool loadPv, bool pvCellularWarning})>
      loadPrechecks() async {
    final prechecks = await Future.wait<Object?>([
      ChartPlayAudioPreference.load(),
      ChartPlayPvPreference.load(),
      NetworkTypeUtil.isCellularNetwork(),
      if (hasNumericSongId)
        SongMediaCache.instance.existingPv(trimmedSongId)
      else
        Future<Object?>.value(null),
    ]);
    final audio = prechecks[0]! as bool;
    final pv = prechecks[1]! as bool;
    final isCellular = prechecks[2]! as bool;
    final cachedPv = prechecks[3];
    return (
      loadAudio: audio,
      loadPv: pv,
      pvCellularWarning: isCellular && hasNumericSongId && cachedPv == null,
    );
  }

  FocusManager.instance.primaryFocus?.unfocus();
  String? selectedInote;
  var loadAudio = true;
  var loadPv = false;
  if (inotes.isNotEmpty) {
    Future<void>? pendingAudioSave;
    Future<void>? pendingPvSave;
    // 先立即弹出难度选择对话框，再在对话框内部异步读取偏好与蜂窝状态。
    final choice = await showChartDifficultyDialog(
      context,
      songTitle: song.songTitle,
      maidataContent: content,
      inotes: inotes,
      labelBuilder: (inote) => chartInoteLabel(song, inotes, inote),
      colorBuilder: (dialogContext, inote) =>
          chartInoteColor(dialogContext, song, inote),
      initialLoadAudio: loadAudio,
      onLoadAudioChanged: (value) {
        pendingAudioSave = ChartPlayAudioPreference.save(value);
      },
      showPvOption: true,
      initialLoadPv: loadPv,
      onLoadPvChanged: (value) {
        pendingPvSave = ChartPlayPvPreference.save(value);
      },
      loadInitialOptions: loadPrechecks,
      showCredit: true,
    );
    // 内存缓存已在 save() 内同步更新，这里再等落盘完成，避免退出前丢盘。
    await Future.wait<void>([
      if (pendingAudioSave != null) pendingAudioSave!,
      if (pendingPvSave != null) pendingPvSave!,
    ]);
    if (choice == null || !context.mounted || route?.isCurrent == false) {
      return;
    }
    selectedInote = choice.inote;
    loadAudio = choice.loadAudio;
    loadPv = choice.loadPv;
  } else {
    final prechecks = await loadPrechecks();
    if (!context.mounted || route?.isCurrent == false) return;
    loadAudio = prechecks.loadAudio;
    loadPv = prechecks.loadPv;
    if (loadPv && prechecks.pvCellularWarning) {
      final decision = await _confirmCellularPvPlayback(context);
      if (decision == null || !context.mounted || route?.isCurrent == false) {
        return;
      }
      loadPv = decision;
    }
  }
  await Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (_) => ChartPlayPage(
        maidataContent: content,
        songTitle: song.songTitle,
        songId: song.songId,
        songType: song.songType,
        selectedInote: selectedInote,
        loadAudio: loadAudio,
        loadPv: loadPv,
      ),
    ),
  );
}

Future<void> _openChartCreditUrl(BuildContext context, String url) async {
  final opened = await ExternalLaunchUtil.openString(url);
  if (!opened && context.mounted) {
    AppToast.show(
      context.l10n.flowCouldNotOpenLinkP0(url),
      tone: AppToastTone.error,
    );
  }
}
