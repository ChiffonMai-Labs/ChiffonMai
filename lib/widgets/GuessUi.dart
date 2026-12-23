import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';

import '../constant/VersionListConstant.dart';
import '../entity/DivingFish/Song.dart';
import '../entity/GuessChartGame/GuessSong.dart';
import '../l10n/app_localizations.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/StringUtil.dart';
import 'AppUi.dart';
import 'GuessBpmHistoryFields.dart';
import 'GuessCoverImage.dart';
import 'MarqueeText.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
/// 猜歌玩法共用的界面组件：色块、猜测卡片、贴底输入栏。
///
/// 色块颜色由各玩法的 Service 算好（[AppColors.guessCorrectBg] 等），
/// 这里只负责显示；文字颜色按底色深浅自动选。

/// 一个比对色块：小标签 + 值 + 方向箭头，出现时翻转进场。
class GuessCell extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final String? arrow;

  /// 翻转进场的错开序号。
  final int index;

  const GuessCell({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    this.arrow,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final fg = ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : const Color(0xFF2B2F2E);
    final valueStyle = AppTheme.font(
      fontSize: 12,
      fontWeight: FontWeight.w700,
      color: fg,
    );
    return GuessFlipIn(
      index: index,
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label,
                  maxLines: 1,
                  style: TextStyle(
                      fontSize: 9, color: fg.withValues(alpha: 0.85))),
            ),
            Row(
              children: [
                // 曲名、曲师这类长文本横向滚动，不截断
                Expanded(child: MarqueeText(text: value, style: valueStyle)),
                if (arrow != null) ...[
                  const SizedBox(width: 2),
                  Text(arrow!, style: valueStyle),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 翻转进场：沿 X 轴从 -90° 转到 0°，按 [index] 错开。
class GuessFlipIn extends StatefulWidget {
  final Widget child;
  final int index;

  const GuessFlipIn({super.key, required this.child, this.index = 0});

  @override
  State<GuessFlipIn> createState() => _GuessFlipInState();
}

class _GuessFlipInState extends State<GuessFlipIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _started = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final delay = 90 * widget.index;
    final total = delay + 500;
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: total),
    );
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(delay / total, 1, curve: AppDesignTokens.emphasizedCurve),
    );
    _controller.addStatusListener(_onStatusChanged);
  }

  void _onStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_completed && mounted) {
      setState(() => _completed = true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final delay = 90 * widget.index;
    final total = delay + 500;
    final duration = AppDesignTokens.motion(
      context,
      Duration(milliseconds: total),
    );
    if (duration == Duration.zero) {
      _controller.value = 1;
      _completed = true;
    } else {
      _controller.duration = duration;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_completed) return widget.child;
    return FadeTransition(
      opacity: _progress,
      child: AnimatedBuilder(
        animation: _progress,
        child: widget.child,
        builder: (context, child) => Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 1 / 300)
            ..rotateX((1 - _progress.value) * -1.5708),
          child: child,
        ),
      ),
    );
  }
}

/// 一次猜测：序号 + 曲绘 + 全部比对项。
class GuessHistoryCard extends StatelessWidget {
  final GuessSong guessSong;
  final int index;
  final String? targetSongId;

  /// 这个玩法是否比对 BPM 变化（部分玩法没有）。
  final bool showBpmHistory;

  /// 多人房间里是谁猜的。
  final String? playerName;

  const GuessHistoryCard({
    super.key,
    required this.guessSong,
    required this.index,
    this.targetSongId,
    this.showBpmHistory = true,
    this.playerName,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final s = guessSong;
    const gap = SizedBox(width: 4);
    const rowGap = SizedBox(height: 4);
    Widget cell(int flex, int order, String label, String value, Color? color,
            {String? arrow}) =>
        Expanded(
          flex: flex,
          child: GuessCell(
            index: order,
            label: label,
            value: value,
            color: color ?? Colors.grey,
            arrow: arrow,
          ),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        radius: 18,
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (playerName != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(2, 0, 2, 6),
                child: MarqueeText(
                  text: playerName!,
                  style: TextStyle(
                      fontSize: 11, color: scheme.onSurfaceVariant),
                ),
              ),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: GuessCoverImage(
                      songId: s.songId.toString(), size: 44),
                ),
                const SizedBox(width: 8),
                Text('#${index + 1}',
                    style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant)),
                const SizedBox(width: 8),
                cell(1, 0, context.l10n.flowTitle2, s.title, s.titleBgColor),
              ],
            ),
            rowGap,
            Row(
              children: [
                cell(1, 1, context.l10n.flowType, s.type == 'SD' ? 'ST' : s.type, s.typeBgColor),
                gap,
                cell(1, 2, 'BPM', s.bpm.toString(), s.bpmBgColor,
                    arrow: s.bpmArrow),
                gap,
                cell(2, 3, context.l10n.flowArtist, s.artist, s.artistBgColor),
              ],
            ),
            if (showBpmHistory) ...[
              rowGap,
              GuessBpmHistoryFields(
                  songId: s.songId.toString(), targetSongId: targetSongId),
            ],
            rowGap,
            Row(
              children: [
                cell(2, 4, context.l10n.flowMASTERConstant, s.masterDs, s.masterLevelBgColor,
                    arrow: s.masterLevelArrow),
                gap,
                cell(3, 5, context.l10n.flowMASTERChartDesigner, s.masterCharter,
                    s.masterCharterBgColor),
              ],
            ),
            rowGap,
            Row(
              children: [
                cell(
                    2,
                    6,
                    context.l10n.flowReMASTERConstant,
                    s.remasterDs.isNotEmpty ? s.remasterDs : '-',
                    s.remasterLevelBgColor,
                    arrow: s.remasterLevelArrow),
                gap,
                cell(
                    3,
                    7,
                    context.l10n.flowReMASTERChartDesigner,
                    s.remasterCharter.isNotEmpty ? s.remasterCharter : '-',
                    s.remasterCharterBgColor),
              ],
            ),
            rowGap,
            Row(
              children: [
                cell(3, 8, context.l10n.flowGenre, s.genre, s.genreBgColor),
                gap,
                cell(4, 9, context.l10n.flowVersion, StringUtil.formatVersion2(s.version),
                    s.versionBgColor,
                    arrow: s.versionArrow),
              ],
            ),
            if (s.masterTags?.isNotEmpty ?? false) ...[
              const SizedBox(height: 10),
              Text(context.l10n.flowMASTERTags,
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                children: [
                  for (var i = 0; i < s.masterTags!.length; i++)
                    _GuessTag(
                      text: s.masterTags![i],
                      color: s.tagBgColors?[i] ?? Colors.grey,
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _GuessTag extends StatelessWidget {
  final String text;
  final Color color;

  const _GuessTag({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    final fg = ThemeData.estimateBrightnessForColor(color) == Brightness.dark
        ? Colors.white
        : const Color(0xFF2B2F2E);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(text, style: TextStyle(color: fg, fontSize: 12)),
    );
  }
}

/// 「猜测历史」标题行：右边切换排序方向。
class GuessHistoryHeader extends StatelessWidget {
  final bool ascending;
  final VoidCallback onToggleSort;
  final int? count;

  const GuessHistoryHeader({
    super.key,
    required this.ascending,
    required this.onToggleSort,
    this.count,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    Widget legend(Color color, String text) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
            const SizedBox(width: 4),
            Text(text, style: TextStyle(fontSize: 11, color: muted)),
          ],
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 0, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(count == null ? context.l10n.flowGuessHistory : context.l10n.flowGuessHistoryP0((count).toString()),
                    style: const TextStyle(
                        fontSize: 15, fontWeight: FontWeight.w700)),
              ),
              TextButton.icon(
                onPressed: onToggleSort,
                icon: Icon(
                  ascending
                      ? Icons.arrow_downward_rounded
                      : Icons.arrow_upward_rounded,
                  size: 16,
                ),
                label: Text(ascending ? context.l10n.flowOldestFirst : context.l10n.flowNewestFirst,
                    style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 4,
            children: [
              legend(AppColors.guessCorrectBg(brightness), context.l10n.flowMatch),
              legend(AppColors.guessCloseBg(brightness), context.l10n.flowCloseArrowsPointToTheAnswer),
              legend(AppColors.guessWrongBg(brightness), context.l10n.flowNoMatch),
            ],
          ),
        ],
      ),
    );
  }
}

/// 变速变调音频的倍率标签文字：1.23×、1.5×、2×。
String guessAudioRateLabel(double rate) {
  final text = rate
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0+$'), '')
      .replaceFirst(RegExp(r'\.$'), '');
  return '$text×';
}

/// 搜索框的前置图标：搜索时原地换成转圈，不占版面、不挡搜索结果，
/// 也不会把上方内容顶来顶去。
class GuessSearchIcon extends StatelessWidget {
  final bool searching;

  const GuessSearchIcon({super.key, required this.searching});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedSwitcher(
      duration: AppDesignTokens.motion(
          context, const Duration(milliseconds: 180)),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.7, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: searching
          ? SizedBox.square(
              key: const ValueKey('searching'),
              dimension: 18,
              child: Padding(
                padding: const EdgeInsets.all(1),
                child: ExpressiveLoadingIndicator.contained(size: 48, color: scheme.primary),
              ),
            )
          : Icon(Icons.search_rounded,
              key: const ValueKey('idle'),
              size: 18,
              color: scheme.onSurfaceVariant),
    );
  }
}

/// 贴底输入栏：搜索框 + 投降；结束后换成「新游戏」。搜索结果弹在输入栏上方。
class GuessInputBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final String hintText;
  final bool isGameOver;
  final VoidCallback? onSurrender;
  final VoidCallback onNewGame;
  final bool showResults;

  /// 正在搜索时，输入框的搜索图标换成转圈。
  final bool searching;
  final int resultCount;
  final IndexedWidgetBuilder resultBuilder;

  /// 还不能作答时（等服务端确认、时间到）禁用输入框。
  final bool enabled;

  /// 有内容时显示清空键。
  final VoidCallback? onClear;

  const GuessInputBar({
    super.key,
    required this.controller,
    required this.onChanged,
    required this.hintText,
    required this.isGameOver,
    required this.onSurrender,
    required this.onNewGame,
    required this.showResults,
    this.searching = false,
    required this.resultCount,
    required this.resultBuilder,
    this.enabled = true,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showResults && resultCount > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: EntranceAnimation(
              duration: const Duration(milliseconds: 300),
              offset: const Offset(0, 8),
              scaleFrom: 0.96,
              child: Container(
                constraints: BoxConstraints(maxHeight: media.size.height * 0.3),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppSurfaces.card(context),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: scheme.shadow.withValues(alpha: 0.18),
                      blurRadius: 30,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: ListView.builder(
                  // 去掉 ListView 默认把状态栏安全区算进列表顶部的空白
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  shrinkWrap: true,
                  itemCount: resultCount,
                  itemBuilder: resultBuilder,
                ),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppSurfaces.card(context),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(alpha: 0.08),
                blurRadius: 20,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: Padding(
            // 页面不随键盘缩放（§18），输入栏自己让出键盘和手势条。
            padding: EdgeInsets.fromLTRB(
              16,
              10,
              16,
              10 +
                  (media.viewInsets.bottom > 0
                      ? media.viewInsets.bottom
                      : media.padding.bottom),
            ),
            child: isGameOver
                ? SizedBox(
                    height: 50,
                    child: FilledButton(
                      onPressed: onNewGame,
                      child:  Text(context.l10n.flowNewGame,
                          style: TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700)),
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          onChanged: onChanged,
                          enabled: enabled,
                          decoration: InputDecoration(
                            hintText: hintText,
                            isDense: true,
                            suffixIcon:
                                onClear == null || controller.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: context.l10n.featureClear,
                                        onPressed: onClear,
                                        icon: const Icon(Icons.close_rounded,
                                            size: 18),
                                      ),
                            prefixIcon: GuessSearchIcon(searching: searching),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 15),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(
                                  AppDesignTokens.radiusMedium),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                      ),
                      if (onSurrender != null) ...[
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 50,
                          child: FilledButton(
                            onPressed: onSurrender,
                            style: FilledButton.styleFrom(
                              backgroundColor: scheme.errorContainer,
                              foregroundColor: scheme.onErrorContainer,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            child:  Text(context.l10n.flowSurrender,
                                style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// 猜歌绿色本局答案卡片：统一用于单人与多人猜歌的题面揭晓区域。
class GuessAnswerCard extends StatelessWidget {
  final Song song;
  final bool isWon;
  final String? headerText;
  final VoidCallback? onTap;
  final Widget? footer;
  final Widget? cover;
  final EdgeInsetsGeometry margin;

  /// 上方舞台已原地揭晓完整曲绘时隐藏左侧缩略图，避免双图重复。
  final bool hideCover;

  /// 猜中时展示第几次命中。
  final int? guessCount;

  const GuessAnswerCard({
    super.key,
    required this.song,
    this.isWon = false,
    this.headerText,
    this.onTap,
    this.footer,
    this.cover,
    this.margin = const EdgeInsets.only(top: 16),
    this.hideCover = false,
    this.guessCount,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final accent = AppColors.successForeground(brightness);
    final topColor = AppColors.guessAnswerCardBg(brightness);
    final bottomColor =
        Color.lerp(topColor, AppSurfaces.card(context), 0.35) ?? topColor;
    final surfacePillBg = AppSurfaces.card(context)
        .withValues(alpha: brightness == Brightness.dark ? 0.65 : 0.85);
    final versionLabel =
        StringUtil.formatVersion2WithFlag(song.basicInfo.from, song.isExtra);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, bottomColor],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: accent.withValues(alpha: brightness == Brightness.dark ? 0.42 : 0.35),
          width: 1.2,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(
                            alpha: brightness == Brightness.dark ? 0.18 : 0.12,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isWon
                                  ? Icons.emoji_events_rounded
                                  : Icons.check_circle_rounded,
                              size: 15,
                              color: accent,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              headerText ??
                                  (isWon
                                      ? (guessCount != null && guessCount! > 0
                                          ? '${context.l10n.flowYouGotIt} · ${context.l10n.guessHitOnAttempt(guessCount!)}'
                                          : context.l10n.flowYouGotIt)
                                      : context.l10n.flowThisGameSAnswer),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (onTap != null)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              context.l10n.guessDetailsShort,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              size: 18,
                              color: accent.withValues(alpha: 0.85),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (!hideCover) ...[
                        Container(
                          width: 66,
                          height: 66,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: accent.withValues(alpha: 0.25),
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(11),
                            child: cover ??
                                GuessCoverImage(songId: song.id, size: 66),
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                SongTypeBadge(
                                  songId: song.id,
                                  type: song.type,
                                  fontSize: 10,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: MarqueeText(
                                    text: song.basicInfo.title,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: scheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              song.basicInfo.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 5,
                              runSpacing: 5,
                              children: [
                                if (song.ds.length > 3)
                                  ChartDifficultyBadge(
                                    levelIndex: 3,
                                    songId: song.id,
                                    label: 'MAS ${song.ds[3]}',
                                    fontSize: 10,
                                  ),
                                if (song.ds.length > 4)
                                  ChartDifficultyBadge(
                                    levelIndex: 4,
                                    songId: song.id,
                                    label: 'Re:MAS ${song.ds[4]}',
                                    fontSize: 10,
                                  ),
                                if (song.basicInfo.genre.isNotEmpty)
                                  AppBadge(
                                    text: song.basicInfo.genre,
                                    background: surfacePillBg,
                                    foreground: scheme.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                                if (versionLabel.isNotEmpty)
                                  AppBadge(
                                    text: versionLabel,
                                    background: surfacePillBg,
                                    foreground: scheme.onSurfaceVariant,
                                    fontSize: 10,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: 10),
                    footer!,
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 猜歌搜索下拉列表的单曲卡：统一用于所有猜歌模式与多人房间的联想列表。
class GuessSearchResultTile extends StatelessWidget {
  final Song song;
  final List<String> aliases;
  final VoidCallback onTap;
  final bool showDivider;
  final Widget? cover;

  const GuessSearchResultTile({
    super.key,
    required this.song,
    this.aliases = const [],
    required this.onTap,
    this.showDivider = true,
    this.cover,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final aliasText = aliases.join(' · ');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: 0.45),
                        width: 0.8,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(9.2),
                      child: cover ?? GuessCoverImage(songId: song.id, size: 48),
                    ),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            SongTypeBadge(
                              songId: song.id,
                              type: song.type,
                              fontSize: 9.5,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                song.basicInfo.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          song.basicInfo.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        if (aliasText.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Icon(
                                Icons.sell_outlined,
                                size: 11.5,
                                color: scheme.primary.withValues(alpha: 0.85),
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  aliasText,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w500,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.north_west_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.5),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 0.7,
            indent: 70,
            endIndent: 12,
            color: scheme.outlineVariant.withValues(alpha: 0.45),
          ),
      ],
    );
  }
}

/// 统一的单人猜歌题面舞台白卡片。
class GuessPromptStageCard extends StatelessWidget {
  final String badge;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;
  final EdgeInsetsGeometry padding;

  const GuessPromptStageCard({
    super.key,
    required this.badge,
    this.subtitle,
    this.trailing,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(
              alpha: brightness == Brightness.dark ? 0.28 : 0.06,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Text(
                    badge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              if (trailing != null) ...[
                const SizedBox(width: 8),
                const Spacer(),
                trailing!,
              ],
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

/// 聚合线索中的单个胶囊数据。
class GuessClueChip {
  final String label;
  final bool exact;

  const GuessClueChip({required this.label, required this.exact});
}

/// 从已猜记录自动推导精确锁定项和数值/版本区间。
class GuessClueSummary {
  GuessClueSummary._();

  static List<GuessClueChip> fromHistory(
    List<GuessSong> history,
    Brightness brightness,
    AppLocalizations l10n,
  ) {
    final correct = AppColors.guessCorrectBg(brightness);
    final versions = VersionListConstant.versionOrderList;

    String? lockedType;
    String? lockedGenre;
    String? lockedArtist;
    int? bpmExact;
    int? bpmMin;
    int? bpmMax;
    double? masExact;
    double? masMin;
    double? masMax;
    String? verExact;
    int? verMin;
    int? verMax;
    final matchedTags = <String>{};

    for (final g in history) {
      if (g.typeBgColor == correct) {
        lockedType = g.type == 'SD' ? 'ST' : g.type;
      }
      if (g.genreBgColor == correct && g.genre.isNotEmpty) {
        lockedGenre = g.genre;
      }
      if (g.artistBgColor == correct && g.artist.isNotEmpty) {
        lockedArtist = g.artist;
      }

      final bpm = g.bpm.round();
      if (g.bpmBgColor == correct) {
        bpmExact = bpm;
      } else if (g.bpmArrow == '↑') {
        final nextMin = bpm + 1;
        bpmMin = bpmMin == null ? nextMin : (nextMin > bpmMin ? nextMin : bpmMin);
      } else if (g.bpmArrow == '↓') {
        final nextMax = bpm - 1;
        bpmMax = bpmMax == null ? nextMax : (nextMax < bpmMax ? nextMax : bpmMax);
      }

      final mas = double.tryParse(g.masterDs);
      if (mas != null) {
        if (g.masterLevelBgColor == correct) {
          masExact = mas;
        } else if (g.masterLevelArrow == '↑') {
          masMin = masMin == null ? mas : (mas > masMin ? mas : masMin);
        } else if (g.masterLevelArrow == '↓') {
          masMax = masMax == null ? mas : (mas < masMax ? mas : masMax);
        }
      }

      if (g.versionBgColor == correct && g.version.isNotEmpty) {
        verExact = StringUtil.formatVersion2(g.version);
      } else {
        final idx = versions.indexOf(g.version);
        if (idx >= 0) {
          if (g.versionArrow == '猜早了' || g.versionArrow == '↑') {
            final nextMin = (idx + 1).clamp(0, versions.length - 1);
            verMin = verMin == null ? nextMin : (nextMin > verMin ? nextMin : verMin);
          } else if (g.versionArrow == '猜晚了' || g.versionArrow == '↓') {
            final nextMax = (idx - 1).clamp(0, versions.length - 1);
            verMax = verMax == null ? nextMax : (nextMax < verMax ? nextMax : verMax);
          }
        }
      }

      final tags = g.masterTags;
      final colors = g.tagBgColors;
      if (tags != null && colors != null) {
        final len = tags.length < colors.length ? tags.length : colors.length;
        for (var i = 0; i < len; i++) {
          if (colors[i] == correct && tags[i].isNotEmpty) {
            matchedTags.add(tags[i]);
          }
        }
      }
    }

    final chips = <GuessClueChip>[];
    if (lockedType != null) {
      chips.add(GuessClueChip(label: '${l10n.flowType} $lockedType', exact: true));
    }
    if (bpmExact != null) {
      chips.add(GuessClueChip(label: 'BPM $bpmExact', exact: true));
    } else if (bpmMin != null || bpmMax != null) {
      if (bpmMin != null && bpmMax != null && bpmMin == bpmMax) {
        chips.add(GuessClueChip(label: 'BPM $bpmMin', exact: true));
      } else {
        chips.add(GuessClueChip(
          label: 'BPM ${bpmMin ?? '?'}–${bpmMax ?? '?'}',
          exact: false,
        ));
      }
    }
    if (masExact != null) {
      chips.add(GuessClueChip(
        label: 'MAS ${masExact.toStringAsFixed(1)}',
        exact: true,
      ));
    } else if (masMin != null || masMax != null) {
      chips.add(GuessClueChip(
        label:
            'MAS ${masMin?.toStringAsFixed(1) ?? '?'}–${masMax?.toStringAsFixed(1) ?? '?'}',
        exact: false,
      ));
    }
    if (verExact != null) {
      chips.add(GuessClueChip(
        label: '${l10n.flowVersion} $verExact',
        exact: true,
      ));
    } else if (verMin != null || verMax != null) {
      final left = verMin != null
          ? StringUtil.formatVersion2(versions[verMin])
          : '?';
      final right = verMax != null
          ? StringUtil.formatVersion2(versions[verMax])
          : '?';
      chips.add(GuessClueChip(
        label: verMin != null && verMax != null && verMin == verMax
            ? '${l10n.flowVersion} $left'
            : '${l10n.flowVersion} $left–$right',
        exact: verMin != null && verMax != null && verMin == verMax,
      ));
    }
    if (lockedGenre != null) {
      chips.add(GuessClueChip(
        label: '${l10n.flowGenre} $lockedGenre',
        exact: true,
      ));
    }
    if (lockedArtist != null) {
      chips.add(GuessClueChip(
        label: '${l10n.flowArtist} $lockedArtist',
        exact: true,
      ));
    }
    if (matchedTags.isNotEmpty) {
      chips.add(GuessClueChip(
        label: '${l10n.flowMASTERTags}：${matchedTags.join(' · ')}',
        exact: true,
      ));
    }
    return chips;
  }
}

/// 已锁定线索聚合条：支持独立可折叠白卡片，或内嵌进无提示猜歌舞台。
class GuessLockedCluesBar extends StatefulWidget {
  final List<GuessSong> history;
  final bool embedded;

  const GuessLockedCluesBar({
    super.key,
    required this.history,
    this.embedded = false,
  });

  @override
  State<GuessLockedCluesBar> createState() => _GuessLockedCluesBarState();
}

class _GuessLockedCluesBarState extends State<GuessLockedCluesBar> {
  bool _expanded = true;

  Widget _buildChipWrap(
    BuildContext context,
    List<GuessClueChip> chips,
  ) {
    final brightness = Theme.of(context).brightness;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final chip in chips)
          Builder(
            builder: (context) {
              final bg = chip.exact
                  ? AppColors.guessCorrectBg(brightness)
                  : AppColors.guessCloseBg(brightness);
              final fg =
                  ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
                      ? Colors.white
                      : const Color(0xFF2B2F2E);
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusPill),
                ),
                child: Text(
                  chip.label,
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final chips =
        GuessClueSummary.fromHistory(widget.history, theme.brightness, l10n);

    if (widget.embedded) {
      if (chips.isEmpty) {
        return Text(
          l10n.guessNoLockedCluesYet,
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
        );
      }
      return _buildChipWrap(context, chips);
    }

    if (chips.isEmpty) return const SizedBox.shrink();

    final motion =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PressScale(
            scale: 0.99,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 15,
                      color: scheme.primary,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        l10n.guessLockedClues(chips.length),
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: motion,
                      curve: AppDesignTokens.emphasizedCurve,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ClipRect(
            child: AnimatedSize(
              duration: motion,
              curve: AppDesignTokens.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: _buildChipWrap(context, chips),
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}

/// 将单人猜歌的筛选条件格式化为一行紧凑摘要。
String formatGuessFilterSummary(
  BuildContext context, {
  required List<String> selectedVersions,
  required double masterMinDx,
  required double masterMaxDx,
  required List<String> selectedGenres,
}) {
  final l10n = context.l10n;
  final verText = selectedVersions.isEmpty
      ? l10n.guessAllVersions
      : selectedVersions.length == 1
          ? StringUtil.formatVersion2(selectedVersions.first)
          : '${StringUtil.formatVersion2(selectedVersions.first)} +${selectedVersions.length - 1}';
  final masText =
      'MAS ${masterMinDx.toStringAsFixed(1)}–${masterMaxDx.toStringAsFixed(1)}';
  final genreText = selectedGenres.isEmpty
      ? l10n.guessAllGenres
      : selectedGenres.length == 1
          ? selectedGenres.first
          : '${selectedGenres.first} +${selectedGenres.length - 1}';
  return '$verText · $masText · $genreText';
}
