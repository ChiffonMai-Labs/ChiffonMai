import 'package:flutter/material.dart';
import 'package:simai_flutter/simai_flutter.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/Song/MaidataManager.dart';
import '../../service/ChartPlay/ChartRiskJudge.dart';
import '../../service/ChartPlay/SlideRiskCore.dart';
import '../../service/ChartPlay/SlideRiskService.dart';
import '../../service/ChartPlay/SlideTailTimings.dart' show slideTimingLicense;
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ChartDifficulty.dart';
import '../../utils/CoverUtil.dart';
import '../../utils/SlideRiskFormatter.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/ChartPlayMetronome.dart' show ChartRiskLevel;
import '../../widgets/EmptyState.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import 'ChartPlayPage.dart';

/// 从风险报告页跳转回播放页的参数。
typedef RiskJump = ({
  int start,
  int end,
  bool loop,
  ChartRiskReport results,
});

typedef _Song = ({String id, String title, String type});

/// 语义风险色成对访问器（浅色/深色/纯黑自动平衡）。
({Color bg, Color fg}) _levelColors(BuildContext context, ChartRiskLevel level) {
  final b = Theme.of(context).brightness;
  return switch (level) {
    ChartRiskLevel.high => (
        bg: AppColors.dangerSurface(b),
        fg: AppColors.dangerForeground(b),
      ),
    ChartRiskLevel.warning => (
        bg: AppColors.warningSurface(b),
        fg: AppColors.warningForeground(b),
      ),
    ChartRiskLevel.caution => (
        bg: AppColors.infoSurface(b),
        fg: AppColors.infoForeground(b),
      ),
  };
}

/// 风险报告卡片顶行统一等高胶囊（24px，圆角 7），消除时间、徽章与路径之间的高度差。
class _RiskMetaChip extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final bool numeric;

  const _RiskMetaChip({
    required this.text,
    required this.background,
    required this.foreground,
    this.numeric = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = numeric
        ? AppTheme.number(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: foreground,
            height: 1.0,
          )
        : AppTheme.font(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: foreground,
            height: 1.0,
          );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
        ),
      ),
    );
  }
}

/// 等宽时间胶囊（如 `0:42.18`），与其他顶行标签等高对齐。
class _ClockPill extends StatelessWidget {
  final int tick;
  final ChartRiskLevel? level;

  const _ClockPill({required this.tick, this.level});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = level == null
        ? (
            bg: scheme.primaryContainer.withValues(alpha: 0.65),
            fg: scheme.onPrimaryContainer,
          )
        : _levelColors(context, level!);
    return _RiskMetaChip(
      text: SlideRiskFormatter.formatClock(tick),
      background: colors.bg,
      foreground: colors.fg,
      numeric: true,
    );
  }
}

/// 紧凑的「跳过去看 / 循环」胶囊按钮，无波纹、轻按压缩放。
class _JumpButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool primary;

  const _JumpButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = primary
        ? scheme.primaryContainer.withValues(alpha: 0.72)
        : AppSurfaces.inset(context);
    final fg = primary ? scheme.onPrimaryContainer : scheme.onSurfaceVariant;
    return PressScale(
      scale: 0.95,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 凹槽统计小格（用于结论卡与逐星统计）。
class _MetricBox extends StatelessWidget {
  final String label;
  final int value;
  final Color? valueColor;

  const _MetricBox({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: AppTheme.number(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: valueColor ?? scheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 本地已缓存谱面选择页。
class SlideRiskLibrary extends StatefulWidget {
  const SlideRiskLibrary({super.key});

  @override
  State<SlideRiskLibrary> createState() => _LibraryState();
}

class _LibraryState extends State<SlideRiskLibrary> {
  final _searchController = TextEditingController();
  List<_Song>? _songs;
  String _query = '';
  bool _failed = false;
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _failed = false;
      _songs = null;
    });
    try {
      final manager = MaidataManager();
      await manager.initialize();
      final library = await MaimaiMusicDataManager().getCachedSongs();
      final ids = manager.cachedSongIds;
      final songs = <_Song>[];
      if (library != null) {
        for (final s in library) {
          if (ids.remove(s.id)) {
            songs.add((id: s.id, title: s.title, type: s.type));
          }
        }
      }
      for (final id in ids) {
        songs.add((id: id, title: '#$id', type: ''));
      }
      songs.sort((a, b) => a.title.compareTo(b.title));
      if (mounted) setState(() => _songs = songs);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _open(_Song song) async {
    if (_opening) return;
    _opening = true;
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final content = await MaidataManager().readCachedMaidata(song.id);
      if (content == null) throw const FormatException();
      final file = SimaiFile(content);
      final entries = <int, String>{};
      for (int i = 1; i <= 7; i++) {
        final text = file.getValue('inote_$i');
        if (text != null && text.trim().isNotEmpty && text.trim() != 'E') {
          entries[i] = text;
        }
      }
      if (entries.isEmpty) throw const FormatException();
      if (!mounted) return;
      final choice = await _showDifficultySheet(song, file, entries);
      if (!mounted || choice == null) return;
      final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type);
      final diffIndex =
          isUtage ? ChartDifficulty.utage : ChartDifficulty.fromMaidataIndex(choice);
      final jump = await Navigator.push<RiskJump>(
        context,
        MaterialPageRoute(
          builder: (_) => SlideRiskPage(
            text: entries[choice]!,
            title: song.title,
            songId: song.id,
            songType: song.type,
            levelText: file.getValue('lv_$choice'),
            difficultyIndex: diffIndex,
          ),
        ),
      );
      if (!mounted || jump == null) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChartPlayPage(
            maidataContent: content,
            songTitle: song.title,
            songType: song.type,
            songId: song.id,
            selectedInote: '$choice',
            riskJump: jump,
            loadAudio: false,
          ),
        ),
      );
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      _opening = false;
    }
  }

  Future<int?> _showDifficultySheet(
    _Song song,
    SimaiFile file,
    Map<int, String> entries,
  ) {
    final isUtage = ChartDifficulty.isUtageSong(song.id, type: song.type);
    return showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: AppSurfaces.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final l = ctx.l10n;
        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(ctx).height * 0.72,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CoverUtil.buildCoverWidgetWithContextRRect(ctx, song.id, 46),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MarqueeText(
                            text: song.title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            l.riskPickDifficulty,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final i in entries.keys) ...[
                          PressScale(
                            scale: 0.98,
                            child: Material(
                              color: AppSurfaces.inset(ctx),
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => Navigator.pop(ctx, i),
                                splashFactory: NoSplash.splashFactory,
                                highlightColor: Colors.transparent,
                                hoverColor: Colors.transparent,
                                focusColor: Colors.transparent,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 13),
                                  child: Row(
                                    children: [
                                      ChartDifficultyBadge(
                                        levelIndex: isUtage
                                            ? ChartDifficulty.utage
                                            : (ChartDifficulty.fromMaidataIndex(i) ?? 0),
                                        songId: isUtage ? '100000' : song.id,
                                        label: ChartDifficulty.maidataLabelOf(i),
                                        fontSize: 12,
                                      ),
                                      const Spacer(),
                                      if ((file.getValue('lv_$i') ?? '').isNotEmpty)
                                        Text(
                                          'Lv.${file.getValue('lv_$i')}',
                                          style: AppTheme.number(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      const SizedBox(width: 6),
                                      Icon(
                                        Icons.chevron_right_rounded,
                                        size: 20,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final rows = _songs
        ?.where((s) =>
            s.title.toLowerCase().contains(_query) || s.id.contains(_query))
        .toList();

    return BackgroundPageScaffold(
      title: l.riskTitle,
      actions: [
        IconButton(
          onPressed: _songs == null && !_failed ? null : _load,
          tooltip: l.flowRefresh,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              4,
              AppDesignTokens.gutter,
              10,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v.toLowerCase().trim()),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppSurfaces.card(context),
                hintText: l.riskSearch,
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: scheme.onSurfaceVariant,
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: l.riskResetSearch,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                        onPressed: _clearSearch,
                      ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  borderSide: BorderSide(color: scheme.primary, width: 1.5),
                ),
              ),
            ),
          ),
          Expanded(
            child: _failed
                ? EmptyState(
                    icon: Icons.error_outline_rounded,
                    title: l.riskError,
                    message: l.riskErrorHint,
                    actionLabel: l.riskRetry,
                    actionIcon: Icons.refresh_rounded,
                    onAction: _load,
                  )
                : rows == null
                    ? SkeletonPulse(
                        child: ListView.separated(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppDesignTokens.gutter,
                            vertical: 4,
                          ),
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: 6,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 8),
                          itemBuilder: (_, __) => const SkeletonBox(
                            height: 66,
                            radius: 18,
                          ),
                        ),
                      )
                    : rows.isEmpty
                        ? EmptyState(
                            icon: _query.isEmpty
                                ? Icons.library_music_outlined
                                : Icons.search_off_rounded,
                            title: _query.isEmpty
                                ? l.riskEmpty
                                : l.riskSearchEmpty,
                            message: _query.isEmpty
                                ? l.riskEmptyHint
                                : l.riskSearchEmptyHint,
                            actionLabel:
                                _query.isEmpty ? l.flowRefresh : l.riskResetSearch,
                            actionIcon: _query.isEmpty
                                ? Icons.refresh_rounded
                                : Icons.close_rounded,
                            onAction: _query.isEmpty ? _load : _clearSearch,
                          )
                        : ListView.separated(
                            padding: EdgeInsets.fromLTRB(
                              AppDesignTokens.gutter,
                              2,
                              AppDesignTokens.gutter,
                              MediaQuery.paddingOf(context).bottom + 20,
                            ),
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: rows.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, i) {
                              final s = rows[i];
                              final card = AppCard(
                                radius: 18,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                onTap: () => _open(s),
                                child: Row(
                                  children: [
                                    CoverUtil.buildCoverWidgetWithContextRRect(
                                      context,
                                      s.id,
                                      46,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          MarqueeText(
                                            text: s.title,
                                            style: const TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              if (s.type.isNotEmpty) ...[
                                                SongTypeBadge(
                                                  songId: s.id,
                                                  type: s.type,
                                                ),
                                                const SizedBox(width: 6),
                                              ],
                                              Text(
                                                '#${s.id}',
                                                style: AppTheme.number(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color:
                                                      scheme.onSurfaceVariant,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ],
                                ),
                              );
                              if (i < 8) {
                                return EntranceAnimation(
                                  index: i,
                                  stagger: const Duration(milliseconds: 30),
                                  duration: const Duration(milliseconds: 280),
                                  offset: const Offset(0, 8),
                                  child: card,
                                );
                              }
                              return card;
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

/// 谱面风险分析报告页（风险总览 / 防蹭解法 / 逐星明细）。
class SlideRiskPage extends StatefulWidget {
  final String text;
  final String title;
  final String? songId;
  final String? songType;
  final String? levelText;
  final int? difficultyIndex;
  final MaiChart? chart;
  final ChartRiskReport? initial;
  final ValueChanged<ChartRiskReport>? onAnalyzed;

  const SlideRiskPage({
    super.key,
    required this.text,
    required this.title,
    this.songId,
    this.songType,
    this.levelText,
    this.difficultyIndex,
    this.chart,
    this.initial,
    this.onAnalyzed,
  });

  @override
  State<SlideRiskPage> createState() => _ReportState();
}

class _ReportState extends State<SlideRiskPage> {
  ChartRiskReport? _results;
  int _tab = 0; // 0 总览 · 1 解法 · 2 逐星
  int _planFilter = 0; // 0 推荐调整 · 1 仍有冲突 · 2 未能分配 · 3 全部动作
  int _starFilter = 0; // 0 仅风险星 · 1 含容错提醒 · 2 全部星星
  MuriKind? _kindFilter;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _results = widget.initial;
    if (_results == null) _load();
  }

  Future<void> _load() async {
    setState(() {
      _failed = false;
      _results = null;
    });
    try {
      final results = await SlideRiskService.report(
        widget.text,
        () => !mounted,
        parsed: widget.chart,
      );
      if (mounted) {
        widget.onAnalyzed?.call(results);
        setState(() => _results = results);
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _jump(int start, int end, bool loop) {
    final report = _results;
    if (report == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop<RiskJump>(
      context,
      (start: start, end: end, loop: loop, results: report),
    );
  }

  void _showLicenses() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(ctx.l10n.riskSourceLicenses),
        scrollable: true,
        content: const SelectableText(
          'Minepig/MaiMuriDX\n'
          'Starrah/VisualMaimai-Integration-MaiMuriDX\n'
          'Moying-moe/maimaiMuriDetector\n\n'
          '$slideTimingLicense',
          style: TextStyle(fontSize: 12.5, height: 1.5),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).closeButtonLabel),
          ),
        ],
      ),
    );
  }

  Widget _buildSongInfoCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final b = Theme.of(context).brightness;
    final diffIndex = widget.difficultyIndex;
    final songId = (widget.songId ?? '').trim();
    final songType = (widget.songType ?? '').trim();
    final levelText = (widget.levelText ?? '').trim();
    final isUtage = diffIndex == ChartDifficulty.utage ||
        ChartDifficulty.isUtageSong(songId, type: songType);
    final showTypeBadge = songType.isNotEmpty || isUtage;
    final tint = AppColors.featureTint('谱面风险分析', b);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        2,
        AppDesignTokens.gutter,
        10,
      ),
      child: AppCard(
        radius: 20,
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            if (songId.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: CoverUtil.buildCoverWidgetWithContext(context, songId, 52),
              )
            else
              Container(
                width: 52,
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tint.background,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(
                  Icons.music_note_rounded,
                  size: 24,
                  color: tint.foreground,
                ),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  MarqueeText(
                    text: widget.title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (diffIndex != null)
                        ChartDifficultyBadge(
                          levelIndex: diffIndex,
                          songId: isUtage ? '100000' : songId,
                          fontSize: 11,
                        ),
                      if (showTypeBadge)
                        SongTypeBadge(
                          songId: songId,
                          type: songType,
                          fontSize: 10.5,
                        ),
                      if (levelText.isNotEmpty)
                        AppBadge(
                          text: 'Lv.$levelText',
                          background: AppSurfaces.inset(context),
                          foreground: scheme.onSurface,
                          fontSize: 10.5,
                        ),
                      if (songId.isNotEmpty)
                        Text(
                          '#$songId',
                          style: AppTheme.number(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final report = _results;

    return BackgroundPageScaffold(
      title: l.riskTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.info_outline_rounded),
          tooltip: l.riskSourceLicenses,
          onPressed: _showLicenses,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 独立歌曲信息区
          _buildSongInfoCard(context),
          if (_failed)
            Expanded(
              child: EmptyState(
                icon: Icons.error_outline_rounded,
                title: l.riskError,
                message: l.riskErrorHint,
                actionLabel: l.riskRetry,
                actionIcon: Icons.refresh_rounded,
                onAction: _load,
              ),
            )
          else if (report == null)
            Expanded(child: _buildLoadingSkeleton(context))
          else ...[
            Builder(
              builder: (context) {
                final summary = SlideRiskFormatter.summarize(report);
                final totalIssues = summary.highCount + summary.warnCount;
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDesignTokens.gutter,
                  ),
                  child: SegmentedTabs(
                    height: 46,
                    inlineCaption: true,
                    selectedIndex: _tab,
                    onChanged: (i) => setState(() {
                      _tab = i;
                      _kindFilter = null;
                    }),
                    items: [
                      SegmentedTabItem(
                        l.riskTabOverview,
                        caption: totalIssues > 0 ? '$totalIssues' : null,
                      ),
                      SegmentedTabItem(
                        l.riskTabSolutions,
                        caption: summary.fixCount > 0
                            ? '${summary.fixCount}'
                            : null,
                      ),
                      SegmentedTabItem(
                        l.riskTabStars,
                        caption: report.stars.isNotEmpty
                            ? '${report.stars.length}'
                            : null,
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Expanded(
              child: FadeSwitcher(
                value: _tab,
                alignment: Alignment.topCenter,
                child: switch (_tab) {
                  0 => _buildOverviewTab(context, report),
                  1 => _buildSolutionsTab(context, report),
                  _ => _buildStarsTab(context, report),
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        2,
        AppDesignTokens.gutter,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l.riskAnalyzing,
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SkeletonPulse(
          child: Column(
            children: [
              SkeletonBox(height: 46, radius: 16),
              SizedBox(height: 12),
              SkeletonBox(height: 146, radius: 22),
              SizedBox(height: 10),
              SkeletonBox(height: 118, radius: 20),
              SizedBox(height: 10),
              SkeletonBox(height: 118, radius: 20),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildOverviewTab(BuildContext context, ChartRiskReport report) {
    final l = context.l10n;
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final summary = SlideRiskFormatter.summarize(report);
    final issues = SlideRiskFormatter.buildOverviewIssues(l, report);
    final primary = issues.primary;
    final secondary = issues.secondary;

    final kindsCount = <MuriKind, int>{};
    for (final item in primary) {
      final k = item.kind;
      if (k != null) kindsCount[k] = (kindsCount[k] ?? 0) + 1;
    }
    final filtered = _kindFilter == null
        ? primary
        : primary.where((e) => e.kind == _kindFilter).toList(growable: false);

    final (Color badgeBg, Color badgeFg, IconData icon, String heading, String sub) =
        summary.highCount > 0
            ? (
                AppColors.dangerSurface(b),
                AppColors.dangerForeground(b),
                Icons.warning_amber_rounded,
                l.riskFoundTitle(summary.highCount + summary.warnCount),
                l.riskFoundSummary,
              )
            : summary.warnCount > 0
                ? (
                    AppColors.warningSurface(b),
                    AppColors.warningForeground(b),
                    Icons.radar_rounded,
                    l.riskFoundTitle(summary.warnCount),
                    l.riskFoundSummary,
                  )
                : (
                    AppColors.successSurface(b),
                    AppColors.successForeground(b),
                    Icons.verified_rounded,
                    l.riskClearTitle,
                    secondary.isEmpty
                        ? l.riskClearSummary
                        : l.riskClearWithHints(secondary.length),
                  );

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        0,
        AppDesignTokens.gutter,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        // 体检结论卡
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                    child: Icon(icon, size: 24, color: badgeFg),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          heading,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          sub,
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatConflicts,
                      value: summary.highCount + summary.warnCount,
                      valueColor: summary.highCount > 0
                          ? AppColors.dangerForeground(b)
                          : summary.warnCount > 0
                              ? AppColors.warningForeground(b)
                              : AppColors.successForeground(b),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatRiskyStars,
                      value: summary.riskyStarCount,
                      valueColor: summary.riskyStarCount > 0
                          ? AppColors.warningForeground(b)
                          : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatFixes,
                      value: summary.fixCount,
                      valueColor: summary.fixCount > 0
                          ? scheme.primary
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (kindsCount.length >= 2) ...[
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterPill(
                  label: '${l.riskAll} · ${primary.length}',
                  selected: _kindFilter == null,
                  onTap: () => setState(() => _kindFilter = null),
                ),
                for (final entry in kindsCount.entries) ...[
                  const SizedBox(width: 8),
                  FilterPill(
                    label:
                        '${SlideRiskFormatter.kindTitle(l, entry.key)} · ${entry.value}',
                    selected: _kindFilter == entry.key,
                    onTap: () => setState(() => _kindFilter =
                        _kindFilter == entry.key ? null : entry.key),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (filtered.isEmpty && secondary.isEmpty)
          AppCard(
            child: EmptyState(
              icon: Icons.verified_rounded,
              title: l.riskClearTitle,
              message: l.riskClearSummary,
            ),
          )
        else ...[
          for (final item in filtered) ...[
            _IssueCard(
              issue: item,
              onJump: (loop) => _jump(item.startTick, item.endTick, loop),
            ),
            const SizedBox(height: 10),
          ],
        ],
        if (secondary.isNotEmpty) ...[
          const SizedBox(height: 2),
          CollapsibleCard(
            title: l.riskSecondaryTitle,
            subtitle: l.riskSecondarySubtitle(secondary.length),
            child: Column(
              children: [
                for (var i = 0; i < secondary.length; i++) ...[
                  _SecondaryIssueRow(
                    issue: secondary[i],
                    onJump: (loop) =>
                        _jump(secondary[i].startTick, secondary[i].endTick, loop),
                  ),
                  if (i < secondary.length - 1) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSolutionsTab(BuildContext context, ChartRiskReport report) {
    final l = context.l10n;
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final steps = report.plan.steps;
    final changed =
        steps.where((s) => s.move != MoveKind.normal).toList(growable: false);
    final unassigned = steps.where((s) => s.hand == 0).toList(growable: false);
    final remainingEvents = report.plan.remaining;
    final remainingIssues = [
      for (final e in remainingEvents)
        SlideRiskIssue(
          startTick: e.tick,
          endTick: e.tick,
          displayTick: e.tick,
          level: ChartRiskLevel.high,
          kind: e.kind,
          hands: e.hands,
          starNumber: e.star,
          title: SlideRiskFormatter.kindTitle(l, e.kind),
          headline: switch (e.kind) {
            MuriKind.slideTooFast =>
              l.riskDetailAffected(SlideRiskFormatter.formatNoteName(l, e.affected)),
            MuriKind.slideHeadTap =>
              l.riskHeadlineOuter(SlideRiskFormatter.formatNoteName(l, e.affected)),
            MuriKind.tapOnSlide =>
              l.riskHeadlineTail(SlideRiskFormatter.formatNoteName(l, e.affected)),
            MuriKind.multiTouch => l.riskHeadlineHands(e.hands),
            MuriKind.overlap =>
              l.riskHeadlineOverlap(SlideRiskFormatter.formatNoteName(l, e.affected)),
          },
          detail: e.source.isEmpty
              ? ''
              : l.riskDetailTrigger(SlideRiskFormatter.formatNoteName(l, e.source)),
          suggestions: const [],
        ),
    ];

    final isRemaining = _planFilter == 1;
    final stepRows = switch (_planFilter) {
      0 => changed,
      2 => unassigned,
      _ => steps,
    };

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        0,
        AppDesignTokens.gutter,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.lightbulb_outline_rounded,
                size: 19,
                color: scheme.primary,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l.muriPlanHelp,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterPill(
                label: '${l.muriAdjusted} · ${changed.length}',
                selected: _planFilter == 0,
                onTap: () => setState(() => _planFilter = 0),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: '${l.muriUnsolved} · ${remainingIssues.length}',
                selected: _planFilter == 1,
                onTap: () => setState(() => _planFilter = 1),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: '${l.muriUnassigned} · ${unassigned.length}',
                selected: _planFilter == 2,
                onTap: () => setState(() => _planFilter = 2),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: '${l.muriAll} · ${steps.length}',
                selected: _planFilter == 3,
                onTap: () => setState(() => _planFilter = 3),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (isRemaining) ...[
          if (remainingIssues.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.verified_rounded,
                title: l.riskNoRemaining,
              ),
            )
          else
            for (final issue in remainingIssues) ...[
              _IssueCard(
                issue: issue,
                onJump: (loop) => _jump(issue.startTick, issue.endTick, loop),
              ),
              const SizedBox(height: 10),
            ],
        ] else if (stepRows.isEmpty)
          AppCard(
            child: EmptyState(
              icon: _planFilter == 2
                  ? Icons.verified_rounded
                  : Icons.auto_fix_high_rounded,
              title: _planFilter == 2 ? l.riskNoUnassigned : l.riskNoFixes,
              message: _planFilter == 2 ? null : l.riskNoFixesHint,
            ),
          )
        else
          for (final step in stepRows) ...[
            _HandStepCard(
              step: step,
              brightness: b,
              onJump: (loop) => _jump(step.start, step.end, loop),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  Widget _buildStarsTab(BuildContext context, ChartRiskReport report) {
    final l = context.l10n;
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final stars = report.stars;

    if (stars.isEmpty) {
      return ListView(
        padding: EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          MediaQuery.paddingOf(context).bottom + 24,
        ),
        children: [
          AppCard(
            child: EmptyState(
              icon: Icons.linear_scale_rounded,
              title: l.riskNoStars,
            ),
          ),
        ],
      );
    }

    final highCount = stars.where((s) => s.severity == 3).length;
    final nearCount = stars.where((s) => s.severity == 2).length;
    final lowCount = stars.where((s) => s.severity == 1).length;
    final tailCount = stars.where((s) => s.tails.isNotEmpty).length;
    final primaryStars = stars.where((s) => s.primary).toList(growable: false);
    final withExtraStars = stars
        .where((s) => s.primary || s.severity > 0)
        .toList(growable: false);
    final rows = switch (_starFilter) {
      0 => primaryStars,
      1 => withExtraStars,
      _ => stars,
    };

    return ListView(
      padding: EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        0,
        AppDesignTokens.gutter,
        MediaQuery.paddingOf(context).bottom + 24,
      ),
      children: [
        AppCard(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatTotalStars,
                      value: stars.length,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatHigh,
                      value: highCount,
                      valueColor: highCount > 0
                          ? AppColors.dangerForeground(b)
                          : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatTail,
                      value: tailCount,
                      valueColor: tailCount > 0
                          ? AppColors.warningForeground(b)
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatNear,
                      value: nearCount,
                      valueColor: nearCount > 0
                          ? AppColors.warningForeground(b)
                          : scheme.onSurface,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetricBox(
                      label: l.riskStatLow,
                      value: lowCount,
                      valueColor: lowCount > 0
                          ? AppColors.infoForeground(b)
                          : scheme.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterPill(
                label: '${l.riskOnlyRisky} · ${primaryStars.length}',
                selected: _starFilter == 0,
                onTap: () => setState(() => _starFilter = 0),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: '${l.riskIncludeTight} · ${withExtraStars.length}',
                selected: _starFilter == 1,
                onTap: () => setState(() => _starFilter = 1),
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: '${l.riskAll} · ${stars.length}',
                selected: _starFilter == 2,
                onTap: () => setState(() => _starFilter = 2),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (rows.isEmpty)
          AppCard(
            child: EmptyState(
              icon: Icons.verified_rounded,
              title: l.riskNoRiskyStars,
            ),
          )
        else
          for (final star in rows) ...[
            _StarCard(
              star: star,
              onJump: (loop) => _jump(star.start, star.end, loop),
            ),
            const SizedBox(height: 10),
          ],
        const SizedBox(height: 4),
        CollapsibleCard(
          title: l.riskModelInfoTitle,
          child: Text(
            l.riskHint,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}

/// 核心风险卡片（支持原地展开判定细节）。
class _IssueCard extends StatefulWidget {
  final SlideRiskIssue issue;
  final ValueChanged<bool> onJump;

  const _IssueCard({required this.issue, required this.onJump});

  @override
  State<_IssueCard> createState() => _IssueCardState();
}

class _IssueCardState extends State<_IssueCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final issue = widget.issue;
    final colors = _levelColors(context, issue.level);
    final badgeLabel = issue.hands > 0
        ? '${issue.title} · ${l.riskHandsCount(issue.hands)}'
        : issue.title;

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ClockPill(tick: issue.displayTick, level: issue.level),
              const SizedBox(width: 6),
              Flexible(
                child: _RiskMetaChip(
                  text: badgeLabel,
                  background: colors.bg,
                  foreground: colors.fg,
                ),
              ),
              if (issue.starNumber > 0) ...[
                const SizedBox(width: 6),
                _RiskMetaChip(
                  text: l.riskStarBadge(issue.starNumber),
                  background: AppSurfaces.inset(context),
                  foreground: scheme.onSurfaceVariant,
                  numeric: true,
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            issue.headline,
            style: TextStyle(
              fontSize: 14,
              height: 1.38,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          if (issue.detail.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              issue.detail,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (issue.suggestions.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.primaryContainer.withValues(alpha: 0.42),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 15,
                    color: scheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.riskPracticeTip,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        const SizedBox(height: 2),
                        for (final tip in issue.suggestions)
                          Padding(
                            padding: const EdgeInsets.only(top: 1.5),
                            child: Text(
                              issue.suggestions.length > 1 ? '· $tip' : tip,
                              style: TextStyle(
                                fontSize: 12,
                                height: 1.35,
                                fontWeight: FontWeight.w500,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (issue.technicalLines.isNotEmpty)
            AnimatedSize(
              duration:
                  AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
              curve: AppDesignTokens.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Container(
                      width: double.infinity,
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final line in issue.technicalLines)
                            Text(
                              line,
                              style: AppTheme.number(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: scheme.onSurfaceVariant,
                                height: 1.45,
                              ),
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (issue.technicalLines.isNotEmpty)
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _expanded ? l.riskHideDetails : l.riskViewDetails,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        Icon(
                          _expanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              const Spacer(),
              _JumpButton(
                icon: Icons.play_arrow_rounded,
                label: l.riskJump,
                primary: true,
                onTap: () => widget.onJump(false),
              ),
              const SizedBox(width: 6),
              _JumpButton(
                icon: Icons.repeat_rounded,
                label: l.riskLoop,
                onTap: () => widget.onJump(true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 收纳在「补充预警与容错提示」折叠卡内的紧凑子项。
class _SecondaryIssueRow extends StatelessWidget {
  final SlideRiskIssue issue;
  final ValueChanged<bool> onJump;

  const _SecondaryIssueRow({required this.issue, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final colors = _levelColors(context, issue.level);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ClockPill(tick: issue.displayTick, level: issue.level),
              const SizedBox(width: 6),
              _RiskMetaChip(
                text: issue.title,
                background: colors.bg,
                foreground: colors.fg,
              ),
              const Spacer(),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l.riskJump,
                onPressed: () => onJump(false),
                icon: Icon(Icons.play_arrow_rounded,
                    size: 19, color: scheme.primary),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: l.riskLoop,
                onPressed: () => onJump(true),
                icon: Icon(Icons.repeat_rounded,
                    size: 17, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            issue.headline,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
          if (issue.detail.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              issue.detail,
              style: TextStyle(
                fontSize: 12,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 手序与防蹭解法卡片。
class _HandStepCard extends StatelessWidget {
  final HandStep step;
  final Brightness brightness;
  final ValueChanged<bool> onJump;

  const _HandStepCard({
    required this.step,
    required this.brightness,
    required this.onJump,
  });

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final handLabel = [
      l.muriUnassigned,
      l.muriLeft,
      l.muriRight,
      l.muriBoth,
    ][step.hand.clamp(0, 3)];
    final (Color handBg, Color handFg) = switch (step.hand) {
      0 => (
          AppColors.dangerSurface(brightness),
          AppColors.dangerForeground(brightness),
        ),
      1 => (
          AppColors.infoSurface(brightness),
          AppColors.infoForeground(brightness),
        ),
      2 => (
          AppColors.warningSurface(brightness),
          AppColors.warningForeground(brightness),
        ),
      _ => (
          scheme.primaryContainer.withValues(alpha: 0.72),
          scheme.onPrimaryContainer,
        ),
    };
    final moveBadge = SlideRiskFormatter.formatMoveBadge(l, step);
    final advice = SlideRiskFormatter.formatStepAdvice(l, step);

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ClockPill(tick: step.start),
              const SizedBox(width: 6),
              _RiskMetaChip(
                text: handLabel,
                background: handBg,
                foreground: handFg,
              ),
              if (moveBadge.isNotEmpty) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: _RiskMetaChip(
                    text: moveBadge,
                    background: AppColors.successSurface(brightness),
                    foreground: AppColors.successForeground(brightness),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Text(
            SlideRiskFormatter.formatNoteName(l, step.name),
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          if (advice.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              advice,
              style: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
          if (step.via.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                step.via,
                style: AppTheme.number(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _JumpButton(
                icon: Icons.play_arrow_rounded,
                label: l.riskJump,
                primary: true,
                onTap: () => onJump(false),
              ),
              const SizedBox(width: 6),
              _JumpButton(
                icon: Icons.repeat_rounded,
                label: l.riskLoop,
                onTap: () => onJump(true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 逐星明细卡片。
class _StarCard extends StatelessWidget {
  final SlideFinding star;
  final ValueChanged<bool> onJump;

  const _StarCard({required this.star, required this.onJump});

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final (Color badgeBg, Color badgeFg, Color barColor) =
        star.severity >= 3
            ? (
                AppColors.dangerSurface(b),
                AppColors.dangerForeground(b),
                AppColors.dangerForeground(b),
              )
            : (star.severity == 2 || star.warning || star.tails.isNotEmpty)
                ? (
                    AppColors.warningSurface(b),
                    AppColors.warningForeground(b),
                    AppColors.warningForeground(b),
                  )
                : star.severity == 1
                    ? (
                        AppColors.infoSurface(b),
                        AppColors.infoForeground(b),
                        AppColors.infoForeground(b),
                      )
                    : (
                        AppColors.successSurface(b),
                        AppColors.successForeground(b),
                        AppColors.successForeground(b),
                      );
    final ratio = star.trials > 0
        ? (star.failures / star.trials).clamp(0.0, 1.0)
        : 0.0;

    return AppCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _ClockPill(tick: star.at),
              const SizedBox(width: 6),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _RiskMetaChip(
                    text: '${l.riskStarBadge(star.number)}  ${star.path}',
                    background: AppSurfaces.inset(context),
                    foreground: scheme.onSurface,
                    numeric: true,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              _RiskMetaChip(
                text: SlideRiskFormatter.starLevelLabel(l, star),
                background: badgeBg,
                foreground: badgeFg,
              ),
            ],
          ),
          for (final (lane, ms) in star.tails) ...[
            const SizedBox(height: 6),
            Text(
              l.riskDetailTailAreas(lane, ms),
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.warningForeground(b),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (star.severity > 0) ...[
            const SizedBox(height: 6),
            Text(
              star.early
                  ? '${l.riskDetailEarlyMs(star.earlyMs)} · ±${star.windowMs} ms'
                  : l.riskExtra,
              style: TextStyle(
                fontSize: 12.5,
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (star.cause.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                l.riskDetailTrigger(
                  SlideRiskFormatter.formatNoteName(l, star.cause),
                ),
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (star.trials > 0) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: SmoothLinearProgressIndicator(
                      value: ratio,
                      minHeight: 6,
                      color: barColor,
                      backgroundColor: AppSurfaces.inset(context),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${star.failures}/${star.trials}',
                    style: AppTheme.number(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ],
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _JumpButton(
                icon: Icons.play_arrow_rounded,
                label: l.riskJump,
                primary: true,
                onTap: () => onJump(false),
              ),
              const SizedBox(width: 6),
              _JumpButton(
                icon: Icons.repeat_rounded,
                label: l.riskLoop,
                onTap: () => onJump(true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// 歌曲详情页的独立风险分析卡片（仅读取本地缓存，点击后再启动分析）。
class SlideRiskTile extends StatefulWidget {
  final String text;
  final String id;
  final String title;
  final String type;
  final int index;
  final String? levelText;

  const SlideRiskTile({
    super.key,
    required this.text,
    required this.id,
    required this.title,
    required this.type,
    required this.index,
    this.levelText,
  });

  @override
  State<SlideRiskTile> createState() => _TileState();
}

class _TileState extends State<SlideRiskTile> {
  ChartRiskReport? _results;

  @override
  void initState() {
    super.initState();
    SlideRiskService.cached(widget.text).then((value) {
      if (mounted && _results == null && value != null) {
        setState(() => _results = value);
      }
    });
  }

  Future<void> _show() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final jump = await Navigator.push<RiskJump>(
      context,
      MaterialPageRoute(
        builder: (_) => SlideRiskPage(
          title: widget.title,
          songId: widget.id,
          songType: widget.type,
          levelText: widget.levelText,
          difficultyIndex: widget.index,
          text: widget.text,
          initial: _results,
          onAnalyzed: (v) {
            if (mounted) setState(() => _results = v);
          },
        ),
      ),
    );
    if (!mounted || jump == null) return;
    final num = ChartDifficulty.toMaidataIndex(widget.index);
    if (num == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChartPlayPage(
          maidataContent: '&inote_$num=\n${widget.text}\n',
          songTitle: widget.title,
          songId: widget.id,
          songType: widget.type,
          selectedInote: '$num',
          riskJump: jump,
          loadAudio: false,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final b = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final report = _results;

    final Color iconBg;
    final Color iconFg;
    final IconData icon;
    final String subtitle;
    String? badgeText;
    Color? badgeBg;
    Color? badgeFg;

    if (report == null) {
      final tint = AppColors.featureTint('谱面风险分析', b);
      iconBg = tint.background;
      iconFg = tint.foreground;
      icon = Icons.radar_rounded;
      subtitle = l.riskSubtitle;
    } else {
      final summary = SlideRiskFormatter.summarize(report);
      if (summary.highCount > 0) {
        iconBg = AppColors.dangerSurface(b);
        iconFg = AppColors.dangerForeground(b);
        icon = Icons.warning_amber_rounded;
        subtitle = summary.warnCount > 0
            ? l.riskTileFoundBoth(summary.highCount, summary.warnCount)
            : l.riskTileFound(summary.highCount);
        badgeText =
            l.riskTileBadgeCount(summary.highCount + summary.warnCount);
        badgeBg = iconBg;
        badgeFg = iconFg;
      } else if (summary.warnCount > 0) {
        iconBg = AppColors.warningSurface(b);
        iconFg = AppColors.warningForeground(b);
        icon = Icons.radar_rounded;
        subtitle = l.riskTileWarn(summary.warnCount);
        badgeText = l.riskTileBadgeCount(summary.warnCount);
        badgeBg = iconBg;
        badgeFg = iconFg;
      } else {
        iconBg = AppColors.successSurface(b);
        iconFg = AppColors.successForeground(b);
        icon = Icons.verified_rounded;
        subtitle = l.riskTileSafe;
        badgeText = l.riskTileBadgeSafe;
        badgeBg = iconBg;
        badgeFg = iconFg;
      }
    }

    return AppCard(
      onTap: _show,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Icon(icon, size: 20, color: iconFg),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.riskTitle,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (badgeText != null && badgeBg != null && badgeFg != null) ...[
            const SizedBox(width: 8),
            AppBadge(
              text: badgeText,
              background: badgeBg,
              foreground: badgeFg,
              numeric: false,
              fontSize: 11,
            ),
          ],
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: scheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
