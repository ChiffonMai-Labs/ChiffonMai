import 'package:flutter/cupertino.dart' as ios;
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/AppDesignTokens.dart';
import '../utils/AppModePreferences.dart';
import '../utils/AppTheme.dart';
import '../utils/ChartDifficulty.dart';
import 'MarqueeText.dart';

/// 2026-11 UI 重构（B 方案）的公共组件。
///
/// 设计语言：页面底 → 无描边的白卡片（[AppCard]）→ 卡内凹槽（[AppSurfaces.inset]）；
/// 数字用 [AppTheme.number]（Outfit 等宽数字），中文用全局思源黑体。
/// 颜色全部取自 ColorScheme / [AppColors]，跟随用户的主题色、深色与纯黑模式。
///
/// 新页面优先用这里的组件；需要新组件时也加在这个文件里，别在页面里各写一份。

// ---------------------------------------------------------------------------
// 卡片
// ---------------------------------------------------------------------------

/// 主内容卡片。默认无描边；放在用户自定义背景图上、需要更强边界时传 [outlined]。
///
/// 底色与水波纹画在自己这层 [Material] 上（原因见 `HubQuickAction` 的注释：
/// 用 Ink 会被画到滚动变换之外）。
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;
  final Color? color;
  final bool outlined;

  const AppCard({
    super.key,
    required this.child,
    this.padding = AppDesignTokens.cardPadding,
    this.onTap,
    this.radius = AppDesignTokens.radiusCard,
    this.color,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final content = Padding(padding: padding, child: child);
    if (onTap != null) {
      return PressScale(
        scale: 0.98,
        child: Material(
          color: color ?? AppSurfaces.card(context),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
            side: outlined
                ? BorderSide(color: scheme.outlineVariant)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onTap,
            // 外层已有 PressScale(0.98) 缩放反馈，关闭按压遮罩避免双重反馈（§19）。
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: content,
          ),
        ),
      );
    }
    return Material(
      color: color ?? AppSurfaces.card(context),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: outlined
            ? BorderSide(color: scheme.outlineVariant)
            : BorderSide.none,
      ),
      child: content,
    );
  }
}

/// 卡片 / 分组上方的小标题行：标题 + 可选说明 + 右侧操作。
class AppSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  const AppSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(4, 0, 4, 8),
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 徽章
// ---------------------------------------------------------------------------

/// 小号圆角徽章。[numeric] 为 true 时用数字字体（评级、FC 这类拉丁缩写）。
class AppBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color foreground;
  final bool numeric;
  final double fontSize;

  /// 宽度至少能放下这段文字，[text] 在其中居中。
  final String? minWidthText;

  /// 短标签在徽章里显式水平、垂直居中：按字形中线摆放，不受回落字体行高影响。
  final bool centered;

  const AppBadge({
    super.key,
    required this.text,
    required this.background,
    required this.foreground,
    this.numeric = true,
    this.fontSize = 12,
    this.minWidthText,
    this.centered = false,
  });

  @override
  Widget build(BuildContext context) {
    // 列表里的小徽章贴着文字；结果卡上的大徽章（字号 ≥ 14）撑开一些。
    final large = fontSize >= 14;
    final minWidth = minWidthText;
    final textStyle = numeric
        ? AppTheme.number(
            fontSize: fontSize,
            fontWeight: FontWeight.w800,
            color: foreground,
          )
        : TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: foreground,
          );
    Widget label(String value) => Text(
          value,
          maxLines: 1,
          textAlign: centered ? TextAlign.center : null,
          style: textStyle,
        );
    // 按字形中线摆放，消除中文（思源黑体）与数字/符号回落字体导致的视觉偏上。
    Widget centeredLabel() {
      final size = MediaQuery.textScalerOf(context).scale(fontSize);
      final height = size * 1.43;
      final midline = numeric ? 0.37 : 0.39;
      return Center(
        widthFactor: 1,
        heightFactor: 1,
        child: SizedBox(
          height: height,
          child: Baseline(
            baseline: height / 2 + size * midline,
            baselineType: TextBaseline.alphabetic,
            child: label(text),
          ),
        ),
      );
    }

    return Container(
      padding: EdgeInsets.symmetric(
          horizontal: large ? 10 : 5, vertical: large ? 3 : 0),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(large ? 10 : 5),
      ),
      child: centered
          ? centeredLabel()
          : minWidth == null
          ? label(text)
          : Stack(
              alignment: Alignment.center,
              children: [
                ExcludeSemantics(
                    child: Opacity(opacity: 0, child: label(minWidth))),
                label(text),
              ],
            ),
    );
  }
}

/// 评级徽章（SSS+ / SS / S+ …），颜色见 [AppColors.rankBadge]。
class RankBadge extends StatelessWidget {
  final String rank;
  final double fontSize;

  /// 短评级（S、SS…）也撑到 SSS 的宽度，切难度时标签大小不跳。
  final bool uniformWidth;

  const RankBadge({
    super.key,
    required this.rank,
    this.fontSize = 12,
    this.uniformWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = AppColors.rankBadge(rank, Theme.of(context).brightness);
    return AppBadge(
      text: rank,
      background: c.background,
      foreground: c.foreground,
      fontSize: fontSize,
      minWidthText: uniformWidth ? 'SSS' : null,
    );
  }
}

/// 连击（FC/AP）或同步（FS/FDX）徽章。
class ComboBadge extends StatelessWidget {
  final String text;
  final bool sync;

  const ComboBadge({super.key, required this.text, this.sync = false});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final c = sync
        ? AppColors.syncBadge(brightness)
        : AppColors.comboBadge(text, brightness);
    return AppBadge(
      text: text.toUpperCase(),
      background: c.background,
      foreground: c.foreground,
    );
  }
}

// ---------------------------------------------------------------------------
// 数字
// ---------------------------------------------------------------------------

/// 「标签 + 大数字」统计块。[card] 为 true 时自带白卡片底。
class StatTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool card;
  final double valueSize;

  /// 紧跟在数值右边的内容（DX 分数达成率右边的星级）。
  final Widget? trailing;

  /// 自定义数值部件（数字滚动），优先于 [value] 的默认文字。
  final Widget? valueWidget;

  /// 标签和数值水平居中，默认靠左。这种格子通常并排摆放，所以行高也固定：
  /// 内容变长只缩小文字，格子不会跟着变矮。
  final bool centered;

  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.valueColor,
    this.card = false,
    this.valueSize = 17,
    this.trailing,
    this.valueWidget,
    this.centered = false,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // 放不下时等比缩小，重要数据和说明都不用省略号截断。
    final scaler = MediaQuery.textScalerOf(context);
    Widget fit(Widget child, double fontSize) {
      final fitted = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: centered ? Alignment.center : Alignment.centerLeft,
        child: child,
      );
      return centered
          ? SizedBox(height: scaler.scale(fontSize) * 1.35, child: fitted)
          : fitted;
    }

    final valueText = valueWidget ??
        Text(
          value,
          maxLines: 1,
          style: AppTheme.number(
            fontSize: valueSize,
            fontWeight: FontWeight.w700,
            color: valueColor ?? scheme.onSurface,
          ),
        );
    final body = Column(
      crossAxisAlignment:
          centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        fit(
            FadeSwitcher(
              value: label,
              alignment: centered
                  ? AlignmentDirectional.center
                  : AlignmentDirectional.centerStart,
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ),
            11),
        const SizedBox(height: 2),
        fit(
            trailing == null
                ? valueText
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    // 字号不同的两段文字底部平齐
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      valueText,
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                  ),
            valueSize),
      ],
    );
    if (!card) return body;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      ),
      child: body,
    );
  }
}

/// 两段占比条（例：B35 / B15 占总 Rating 的比例）。数值变化时平滑过渡。
class SplitBar extends StatelessWidget {
  final double fraction;
  final Color primary;
  final Color secondary;
  final double height;

  const SplitBar({
    super.key,
    required this.fraction,
    required this.primary,
    required this.secondary,
    this.height = 10,
  });

  @override
  Widget build(BuildContext context) {
    final target =
        fraction.isFinite ? fraction.clamp(0.0, 1.0).toDouble() : 0.0;
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: target),
        duration: AppDesignTokens.motion(context, AppDesignTokens.slowMotion),
        curve: AppDesignTokens.emphasizedCurve,
        builder: (context, value, _) {
          final left = (value * 1000).round().clamp(1, 999).toInt();
          return SizedBox(
            height: height,
            child: Row(
              // 没有 child 的 DecoratedBox 高度取约束下限，不拉伸就是 0 高。
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: left,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(height / 2),
                    ),
                  ),
                ),
                const SizedBox(width: 3),
                Expanded(
                  flex: 1000 - left,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: secondary,
                      borderRadius: BorderRadius.circular(height / 2),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 分段切换
// ---------------------------------------------------------------------------

class SegmentedTabItem {
  final String label;

  /// 第二行的小数字（例：该音符类型的数量）。
  final String? caption;

  const SegmentedTabItem(this.label, {this.caption});
}

/// 带滑动指示块的分段切换。系统开启「减少动态效果」时直接跳到目标位置。
class SegmentedTabs extends StatelessWidget {
  final List<SegmentedTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final double height;

  /// 数值放在名称右边（Best50 的 `B35 10670`），默认放在下面。
  final bool inlineCaption;

  const SegmentedTabs({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
    this.height = 48,
    this.inlineCaption = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (theme.platform == TargetPlatform.iOS && items.length > 1) {
      return ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: ios.CupertinoSlidingSegmentedControl<int>(
          groupValue: selectedIndex,
          onValueChanged: (index) {
            if (index != null && index != selectedIndex) onChanged(index);
          },
          children: {
            for (var i = 0; i < items.length; i++)
              i: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  [
                    items[i].label,
                    if (items[i].caption != null) items[i].caption!
                  ].join(inlineCaption ? ' · ' : '\n'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: scheme.onSurface),
                ),
              ),
          },
        ),
      );
    }
    final dark = theme.brightness == Brightness.dark;
    final selectedColor =
        dark ? scheme.secondaryContainer : AppSurfaces.card(context);
    final selectedText = dark ? scheme.onSecondaryContainer : scheme.onSurface;
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    return RepaintBoundary(
      child: Container(
        height: height,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppSurfaces.track(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth / items.length;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: w,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: selectedIndex.toDouble()),
                    duration: duration,
                    curve: AppDesignTokens.emphasizedCurve,
                    child: RepaintBoundary(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: selectedColor,
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusSmall),
                          boxShadow: [
                            BoxShadow(
                              color: scheme.shadow.withValues(alpha: 0.08),
                              blurRadius: 4,
                              offset: const Offset(0, 1),
                            ),
                          ],
                        ),
                      ),
                    ),
                    builder: (context, position, child) => Transform.translate(
                      offset: Offset(position * w, 0),
                      child: child,
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < items.length; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == selectedIndex,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              if (i != selectedIndex) onChanged(i);
                            },
                            child: Center(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Flex(
                                  direction: inlineCaption
                                      ? Axis.horizontal
                                      : Axis.vertical,
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Text(
                                      items[i].label,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: i == selectedIndex
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                        color: i == selectedIndex
                                            ? selectedText
                                            : scheme.onSurfaceVariant,
                                      ),
                                    ),
                                    if (inlineCaption &&
                                        items[i].caption != null)
                                      const SizedBox(width: 6),
                                    if (items[i].caption != null)
                                      Text(
                                        items[i].caption!,
                                        maxLines: 1,
                                        style: AppTheme.number(
                                          fontSize: inlineCaption ? 15 : 13,
                                          fontWeight: FontWeight.w600,
                                          color: i == selectedIndex
                                              ? selectedText
                                              : scheme.onSurfaceVariant,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 一排独立的选项块（选中用主题容器色）：名称 + 数值，用于计算器的音符类型。
class PillTabs extends StatelessWidget {
  final List<SegmentedTabItem> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const PillTabs({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selectedIndex,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  if (i != selectedIndex) onChanged(i);
                },
                child: AnimatedContainer(
                  duration: duration,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: i == selectedIndex
                        ? scheme.primaryContainer
                        : AppSurfaces.card(context),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Builder(builder: (context) {
                    final fg = i == selectedIndex
                        ? scheme.onPrimaryContainer
                        : scheme.onSurfaceVariant;
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(items[i].label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                                color: fg)),
                        if (items[i].caption != null)
                          Text(items[i].caption!,
                              maxLines: 1,
                              style: AppTheme.number(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: fg)),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 数量输入
// ---------------------------------------------------------------------------

/// 「− 数字 +」计数输入：既能点按加减，也能直接点数字打字。
///
/// 受控组件：数值由页面持有，[onChanged] 回调后页面 setState 即可。
/// 打字过程中允许暂时为空，失焦时空值补回 0（与旧表格输入的行为一致）。
class CountField extends StatefulWidget {
  final int value;
  final ValueChanged<int> onChanged;
  final int max;

  /// 读屏用的名字，例如「TAP GREAT 数量」。
  final String semanticLabel;

  const CountField({
    super.key,
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    this.max = 99999,
  });

  @override
  State<CountField> createState() => _CountFieldState();
}

class _CountFieldState extends State<CountField> {
  late final TextEditingController _controller =
      TextEditingController(text: '${widget.value}');
  final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  @override
  void didUpdateWidget(covariant CountField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shown = int.tryParse(_controller.text);
    final editingEmpty = _controller.text.isEmpty && _focus.hasFocus;
    if (!editingEmpty && shown != widget.value) {
      _controller.text = '${widget.value}';
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onFocusChanged() {
    if (_focus.hasFocus) {
      if (widget.value == 0) {
        _controller.clear();
      } else {
        _controller.selection =
            TextSelection(baseOffset: 0, extentOffset: _controller.text.length);
      }
    } else if (_controller.text.isEmpty) {
      _controller.text = '0';
      if (widget.value != 0) widget.onChanged(0);
    }
  }

  void _step(int delta) {
    final next = (widget.value + delta).clamp(0, widget.max).toInt();
    if (next == widget.value) return;
    _controller.text = '$next';
    widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepButton(
            icon: Icons.remove_rounded,
            tooltip: context.l10n.flowDecreaseP0ByOne((widget.semanticLabel).toString()),
            onPressed: widget.value > 0 ? () => _step(-1) : null,
          ),
          SizedBox(
            width: 58,
            child: Semantics(
              label: widget.semanticLabel,
              textField: true,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                style: AppTheme.number(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: widget.value == 0
                      ? scheme.onSurfaceVariant
                      : scheme.onSurface,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(vertical: 10),
                ),
                onChanged: (text) {
                  final parsed = int.tryParse(text) ?? 0;
                  widget.onChanged(parsed.clamp(0, widget.max).toInt());
                },
              ),
            ),
          ),
          _StepButton(
            icon: Icons.add_rounded,
            tooltip: context.l10n.flowIncreaseP0ByOne((widget.semanticLabel).toString()),
            onPressed: widget.value < widget.max ? () => _step(1) : null,
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return PressScale(
      scale: 0.9,
      child: SizedBox(
        width: 44,
        height: 44,
        child: IconButton(
          tooltip: tooltip,
          onPressed: onPressed,
          padding: EdgeInsets.zero,
          iconSize: 20,
          // 这里的底色由外层凹槽提供，不继承顶部栏等处的圆形按钮样式
          style: IconButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Theme.of(context).colorScheme.onSurface,
            minimumSize: const Size(44, 44),
          ),
          icon: Icon(icon),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 判定行
// ---------------------------------------------------------------------------

/// 计算器里的一行：左侧判定色条 + 名称 + 说明，右侧数量输入。
class JudgeCountRow extends StatelessWidget {
  final String label;
  final String? detail;
  final Color? detailColor;
  final Color color;
  final int value;
  final ValueChanged<int> onChanged;
  final bool showDivider;

  const JudgeCountRow({
    super.key,
    required this.label,
    required this.color,
    required this.value,
    required this.onChanged,
    this.detail,
    this.detailColor,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: showDivider
            ? Border(top: BorderSide(color: AppSurfaces.hairline(context)))
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 6, 8, 6),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 32,
              decoration: BoxDecoration(
                color: color,
                borderRadius:
                    const BorderRadius.horizontal(right: Radius.circular(3)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: detailColor ?? scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
            CountField(
              value: value,
              onChanged: onChanged,
              semanticLabel: context.l10n.flowP0Count((label).toString()),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 底部操作栏
// ---------------------------------------------------------------------------

/// 按屏宽比例算尺寸时用的宽度。手机竖屏就是屏宽；折叠屏展开、平板等宽屏
/// 固定按普通手机的 393 算，字号、图标和间距不会跟着屏宽放大。
double phoneLayoutWidth(BuildContext context) {
  final width = MediaQuery.sizeOf(context).width;
  return width > 480 ? 393 : width;
}

/// 贴底操作栏：白底 + 顶部柔和阴影，自动让出系统手势条。
class BottomActionBar extends StatelessWidget {
  final List<Widget> children;

  const BottomActionBar({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return CustomPaint(
      painter: _BottomBarPainter(
        color: AppSurfaces.card(context),
        shadow: BoxShadow(
          color: scheme.shadow.withValues(alpha: 0.08),
          blurRadius: 20,
          offset: const Offset(0, -6),
        ),
        bleed: MediaQuery.sizeOf(context).width,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, 12 + bottom),
        // 底色铺满，按钮在宽屏上限宽居中。
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(children: children),
          ),
        ),
      ),
    );
  }
}

/// 贴底操作栏的底色和投影。页面正文在 iPad 上限宽居中，底色要向两侧延伸到屏幕边缘。
class _BottomBarPainter extends CustomPainter {
  const _BottomBarPainter({
    required this.color,
    required this.shadow,
    required this.bleed,
  });

  final Color color;
  final BoxShadow shadow;
  final double bleed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect =
        Rect.fromLTRB(-bleed, 0, size.width + bleed, size.height);
    canvas.drawRect(rect.shift(shadow.offset), shadow.toPaint());
    canvas.drawRect(rect, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_BottomBarPainter oldDelegate) =>
      color != oldDelegate.color ||
      shadow != oldDelegate.shadow ||
      bleed != oldDelegate.bleed;
}

/// 计算结果这类「强调卡片」：大圆角卡片，配色跟随明暗模式。
class EmphasisCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const EmphasisCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusLarge),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: scheme.onSurface),
        child: IconTheme.merge(
          data: IconThemeData(color: scheme.onSurface),
          child: child,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Rating / 星级徽章
// ---------------------------------------------------------------------------

/// Rating 段位小标签（渐变底），首页总览卡与 Best50 汇总卡共用。
class RatingTierChip extends StatelessWidget {
  final int rating;

  const RatingTierChip({super.key, required this.rating});

  @override
  Widget build(BuildContext context) {
    final tier = AppColors.ratingTier(rating);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: tier.colors),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(
        tier.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: tier.foreground,
        ),
      ),
    );
  }
}

/// 星级徽章（`✦5` 这类）：配色见 [AppColors.starBadge]，浅色保留游戏内星级配色，
/// 深色采用低饱和深底浅字；无星级时回落至凹槽中性色。
class StarBadge extends StatelessWidget {
  final String stars;
  final double fontSize;

  const StarBadge({super.key, required this.stars, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.starBadge(stars, Theme.of(context).brightness);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1),
      decoration: BoxDecoration(
        color: c?.background ?? AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(
        stars,
        style: AppTheme.number(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: c?.foreground ?? Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 功能入口
// ---------------------------------------------------------------------------

/// 首页「常用」里的一格：彩色圆角图标块 + 标题。
///
/// 颜色按标题取（[AppColors.featureTint]），同一功能在各页同色。
class FeatureIconTile extends StatelessWidget {
  final String title;
  final String? displayTitle;
  final IconData icon;
  final VoidCallback? onTap;

  /// 任务进行中：图标换成进度圈，[progress] 为空时是不定进度。
  final bool loading;
  final double? progress;

  /// 标题颜色，默认正文色（「发现新版本」用绿色）。
  final Color? titleColor;
  final bool blocked;
  final String? blockedReason;
  final int badgeCount;

  const FeatureIconTile({
    super.key,
    required this.title,
    this.displayTitle,
    required this.icon,
    required this.onTap,
    this.loading = false,
    this.progress,
    this.titleColor,
    this.blocked = false,
    this.blockedReason,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = AppColors.featureTint(title, theme.brightness);
    final tile = Semantics(
      button: true,
      enabled: onTap != null && !loading && !blocked,
      label: displayTitle ?? title,
      hint: blockedReason,
      onTap: loading || blocked ? null : onTap,
      excludeSemantics: true,
      child: AnimatedOpacity(
        opacity: blocked || (onTap == null && !loading) ? 0.5 : 1,
        duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
        child: InkWell(
          onTap: loading || blocked ? null : onTap,
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                PressScale(
                  scale: 0.9,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tint.background,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: loading
                            ? SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  value: progress,
                                  strokeWidth: 2.5,
                                  color: tint.foreground,
                                ),
                              )
                            : Icon(blocked ? Icons.lock_outline_rounded : icon,
                                size: 26, color: tint.foreground),
                      ),
                      if (badgeCount > 0 && !loading)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: IgnorePointer(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5, vertical: 1.5),
                              constraints: const BoxConstraints(
                                  minWidth: 18, minHeight: 18),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.error,
                                borderRadius: BorderRadius.circular(
                                    AppDesignTokens.radiusPill),
                                border: Border.all(
                                  color: AppSurfaces.card(context),
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                badgeCount > 99 ? '99+' : '$badgeCount',
                                style: AppTheme.number(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onError,
                                  height: 1.0,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 30 * MediaQuery.textScalerOf(context).scale(1),
                  child: DefaultTextStyle.merge(
                    textAlign: TextAlign.center,
                    child: MarqueeText(
                      text: displayTitle ?? title,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.25,
                        fontWeight: FontWeight.w500,
                        color: titleColor ?? theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final reason = blockedReason;
    return reason == null
        ? tile
        : Tooltip(message: reason, excludeFromSemantics: true, child: tile);
  }
}

/// 展开 / 收起一块内容：高度和透明度一起过渡，子树一直保留，不会重新入场。
class AnimatedReveal extends StatefulWidget {
  final bool visible;
  final Curve curve;
  final Widget child;

  const AnimatedReveal({
    super.key,
    required this.visible,
    this.curve = AppDesignTokens.emphasizedCurve,
    required this.child,
  });

  @override
  State<AnimatedReveal> createState() => _AnimatedRevealState();
}

class _AnimatedRevealState extends State<AnimatedReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDesignTokens.mediumMotion,
    value: widget.visible ? 1 : 0,
  );
  late final CurvedAnimation _curve = CurvedAnimation(
    parent: _controller,
    curve: widget.curve,
  );

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatusChanged);
  }

  void _onStatusChanged(AnimationStatus status) {
    if ((status == AnimationStatus.dismissed ||
            status == AnimationStatus.completed) &&
        mounted) {
      setState(() {});
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    _controller.duration = duration;
    if (duration == Duration.zero) {
      _controller.value = widget.visible ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    _curve.curve = widget.curve;
    if (widget.visible == oldWidget.visible) return;
    if (_controller.duration == Duration.zero) {
      _controller.value = widget.visible ? 1 : 0;
    } else if (widget.visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_onStatusChanged);
    _curve.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hidden = !widget.visible && _controller.isDismissed;
    return Offstage(
      offstage: hidden,
      child: IgnorePointer(
        ignoring: !widget.visible,
        child: ExcludeFocus(
          excluding: !widget.visible,
          child: ExcludeSemantics(
            excluding: !widget.visible,
            child: SizeTransition(
              sizeFactor: _curve,
              axisAlignment: -1.0,
              child: FadeTransition(
                opacity: _curve,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 下划线样式的标签栏（歌曲详情的谱面 / 数据 / 社区 / 工具）。
class UnderlineTabs extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  /// 下划线和选中文字的颜色，默认 onSurface。
  final Color? indicatorColor;

  const UnderlineTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onChanged,
    this.indicatorColor,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = indicatorColor ?? scheme.onSurface;
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    return RepaintBoundary(
      child: SizedBox(
        height: 44,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth / labels.length;
            return Stack(
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child:
                      Container(height: 1, color: AppSurfaces.hairline(context)),
                ),
                Positioned(
                  left: 0,
                  width: w,
                  bottom: 0,
                  height: 3,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: selectedIndex.toDouble()),
                    duration: duration,
                    curve: AppDesignTokens.emphasizedCurve,
                    child: RepaintBoundary(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    builder: (context, position, child) => Transform.translate(
                      offset: Offset(position * w, 0),
                      child: child,
                    ),
                  ),
                ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: i == selectedIndex,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (i != selectedIndex) onChanged(i);
                          },
                          child: Center(
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: i == selectedIndex
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: i == selectedIndex
                                    ? accent
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
      ),
    );
  }
}

/// 按数量分配分段条的宽度：不足最小宽度的段固定为最小宽度，其余按比例分剩下的
/// 宽度，1700 条里的 1 条也看得见；分完可能又有段变小，所以循环到稳定。
List<double> stackedBarWidths(
  List<int> counts,
  double total, {
  double gap = 3,
  double minWidth = 6,
}) {
  final widths = List<double>.filled(counts.length, 0);
  final nonEmpty = [
    for (var i = 0; i < counts.length; i++)
      if (counts[i] > 0) i
  ];
  if (nonEmpty.isEmpty) return widths;
  final available = total - gap * (nonEmpty.length - 1);
  if (available <= 0) return widths;
  if (nonEmpty.length * minWidth >= available) {
    final equal = available / nonEmpty.length;
    for (final i in nonEmpty) {
      widths[i] = equal;
    }
    return widths;
  }
  final pinned = <int>{};
  while (true) {
    final free = available - pinned.length * minWidth;
    final rest = nonEmpty.where((i) => !pinned.contains(i)).toList();
    final sum = rest.fold<int>(0, (s, i) => s + counts[i]);
    final tooSmall =
        rest.where((i) => free * counts[i] / sum < minWidth).toList();
    if (tooSmall.isEmpty || tooSmall.length == rest.length) {
      for (final i in nonEmpty) {
        widths[i] = pinned.contains(i) || tooSmall.contains(i)
            ? minWidth
            : free * counts[i] / sum;
      }
      return widths;
    }
    pinned.addAll(tooSmall);
  }
}

/// 只读的分段条（胜 / 平 / 负这类），段宽变化带过渡。
class StackedBar extends StatelessWidget {
  final List<({int count, Color color})> segments;
  final double height;
  final double gap;

  const StackedBar({
    super.key,
    required this.segments,
    this.height = 10,
    this.gap = 3,
  });

  @override
  Widget build(BuildContext context) {
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);
    return SizedBox(
      height: height,
      child: LayoutBuilder(builder: (context, constraints) {
        final widths = stackedBarWidths(
            [for (final s in segments) s.count], constraints.maxWidth,
            gap: gap);
        var left = 0.0;
        return Stack(
          children: [
            for (var i = 0; i < segments.length; i++)
              () {
                final position = left;
                if (widths[i] > 0) left += widths[i] + gap;
                return AnimatedPositioned(
                  key: ValueKey(i),
                  duration: duration,
                  curve: AppDesignTokens.emphasizedCurve,
                  left: position,
                  top: 0,
                  bottom: 0,
                  width: widths[i],
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: segments[i].color,
                      borderRadius: BorderRadius.circular(height / 2),
                    ),
                  ),
                );
              }(),
          ],
        );
      }),
    );
  }
}

/// 一首歌全部难度的定数，每个定数一个带难度色的小标签。
class ChartConstantBadges extends StatelessWidget {
  final List<num> constants;
  final bool isUtage;

  const ChartConstantBadges({
    super.key,
    required this.constants,
    this.isUtage = false,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    return Wrap(
      spacing: 3,
      runSpacing: 3,
      children: [
        for (var i = 0; i < constants.length; i++)
          () {
            final c = AppColors.difficultyBadge(isUtage ? 2 : i, brightness);
            // 不用 Container.alignment：它会把方块撑满 Wrap 的宽度
            return Container(
              constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
              padding: const EdgeInsets.symmetric(horizontal: 3),
              decoration: BoxDecoration(
                color: c.background,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Text(
                  constants[i].toStringAsFixed(1),
                  style: AppTheme.number(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: c.foreground,
                  ),
                ),
              ),
            );
          }(),
      ],
    );
  }
}

/// 可折叠的白卡片：默认收起的次要内容（详细统计等）。
class CollapsibleCard extends StatefulWidget {
  final String title;

  /// 标题下的一行说明，收起时也显示。
  final String? subtitle;
  final Widget child;
  final bool initiallyExpanded;

  const CollapsibleCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
    this.initiallyExpanded = false,
  });

  @override
  State<CollapsibleCard> createState() => _CollapsibleCardState();
}

class _CollapsibleCardState extends State<CollapsibleCard> {
  late bool _expanded = widget.initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            expanded: _expanded,
            child: InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title,
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w700)),
                          if (widget.subtitle != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(widget.subtitle!,
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant)),
                            ),
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: AppDesignTokens.motion(
                          context, AppDesignTokens.fastMotion),
                      child: Icon(Icons.expand_more_rounded,
                          color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration:
                AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
            curve: AppDesignTokens.emphasizedCurve,
            alignment: Alignment.topCenter,
            child: _expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: widget.child,
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// 框内标签用的边框：外观仍是圆角描边，只是让框架把标签排在框内。
///
/// 框架靠 [isOutline] 决定标签骑在边框上还是排在框内，同时一直给边框传标签宽度的
/// 缺口，所以绘制时要忽略缺口，过渡中也要保持这个类型。
class InsetLabelInputBorder extends OutlineInputBorder {
  const InsetLabelInputBorder({super.borderSide, super.borderRadius});

  @override
  bool get isOutline => false;

  @override
  InsetLabelInputBorder copyWith({
    BorderSide? borderSide,
    BorderRadius? borderRadius,
    double? gapPadding,
  }) =>
      InsetLabelInputBorder(
        borderSide: borderSide ?? this.borderSide,
        borderRadius: borderRadius ?? this.borderRadius,
      );

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => a is OutlineInputBorder
      ? InsetLabelInputBorder(
          borderSide: BorderSide.lerp(a.borderSide, borderSide, t),
          borderRadius: BorderRadius.lerp(a.borderRadius, borderRadius, t)!,
        )
      : super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => b is OutlineInputBorder
      ? InsetLabelInputBorder(
          borderSide: BorderSide.lerp(borderSide, b.borderSide, t),
          borderRadius: BorderRadius.lerp(borderRadius, b.borderRadius, t)!,
        )
      : super.lerpTo(b, t);

  @override
  void paint(
    Canvas canvas,
    Rect rect, {
    double? gapStart,
    double gapExtent = 0.0,
    double gapPercentage = 0.0,
    TextDirection? textDirection,
  }) =>
      super.paint(canvas, rect, textDirection: textDirection);
}

extension InsetLabelDecoration on InputDecoration {
  /// 标签固定在框内、不再上浮，占位提示也一直显示。带 `labelText` 的输入框都用它。
  InputDecoration insetLabel(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    InsetLabelInputBorder border(BorderSide side) => InsetLabelInputBorder(
          borderSide: side,
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        );
    return copyWith(
      floatingLabelBehavior: FloatingLabelBehavior.always,
      border: border(BorderSide.none),
      enabledBorder: border(BorderSide.none),
      disabledBorder: border(BorderSide.none),
      focusedBorder: border(BorderSide(color: scheme.primary, width: 2)),
      errorBorder: border(BorderSide(color: scheme.error)),
      focusedErrorBorder: border(BorderSide(color: scheme.error, width: 2)),
    );
  }
}

/// 筛选胶囊：名称 + 下拉箭头；有筛选值时高亮并显示当前值。
class FilterPill extends StatelessWidget {
  final String label;
  final String? value;
  final VoidCallback? onTap;

  /// 开关型胶囊（仅 DX、只搜歌名）：直接给选中状态，不显示下拉箭头。
  final bool? selected;

  /// 下面的筛选面板是否展开，箭头跟着转。
  final bool expanded;

  /// 选中时的底色和文字色，不传时用次级容器色。
  final Color? selectedColor;
  final Color? selectedForeground;
  final int badgeCount;

  const FilterPill({
    super.key,
    required this.label,
    required this.onTap,
    this.value,
    this.selected,
    this.expanded = false,
    this.selectedColor,
    this.selectedForeground,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasValue = value != null && value!.isNotEmpty;
    final active = selected ?? (hasValue || expanded);
    final fg = onTap == null
        ? scheme.onSurface.withValues(alpha: 0.38)
        : active
            ? (selectedForeground ?? scheme.onSecondaryContainer)
            : scheme.onSurfaceVariant;
    final duration =
        AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    final text = hasValue ? '$label：$value' : label;
    return RepaintBoundary(
      child: Semantics(
        button: true,
        enabled: onTap != null,
        selected: active,
        label: text,
        onTap: onTap,
        excludeSemantics: true,
        child: PressScale(
          scale: 0.95,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOut,
              padding: const EdgeInsets.fromLTRB(12, 7, 10, 7),
              decoration: BoxDecoration(
                color: active
                    ? (selectedColor ?? scheme.secondaryContainer)
                    : AppSurfaces.track(context),
                borderRadius: BorderRadius.circular(10),
              ),
              child: AnimatedSize(
                duration: duration,
                curve: Curves.easeOut,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 胶囊排在横向滚动里，已选条件再长也完整显示
                    TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: fg),
                      duration: duration,
                      curve: Curves.easeOut,
                      builder: (context, color, _) => Text(
                        text,
                        maxLines: 1,
                        softWrap: false,
                        style: AppTheme.font(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: color ?? fg,
                        ),
                      ),
                    ),
                    if (badgeCount > 0) ...[
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 5, vertical: 1),
                        constraints:
                            const BoxConstraints(minWidth: 16, minHeight: 16),
                        decoration: BoxDecoration(
                          color: scheme.error,
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          badgeCount > 99 ? '99+' : '$badgeCount',
                          style: AppTheme.number(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: scheme.onError,
                            height: 1.0,
                          ),
                        ),
                      ),
                    ],
                    if (selected == null) ...[
                      const SizedBox(width: 4),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: duration,
                        curve: Curves.easeOut,
                        child: Icon(Icons.keyboard_arrow_down_rounded,
                            size: 16, color: fg),
                      ),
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

/// 一排胶囊入口里的一个（Best50 变体、排行榜）。
class LinkPill extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool emphasized;
  final EdgeInsetsGeometry? padding;
  final int badgeCount;

  const LinkPill({
    super.key,
    required this.label,
    required this.onTap,
    this.emphasized = false,
    this.padding,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    final fillColor = emphasized && enabled
        ? scheme.primary
        : AppSurfaces.inset(context);
    final labelColor = emphasized && enabled
        ? scheme.onPrimary
        : enabled
            ? null
            : scheme.onSurface.withValues(alpha: 0.45);
    return Material(
      color: fillColor,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 30),
          child: Padding(
            padding:
                padding ?? const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: labelColor,
                    )),
                if (badgeCount > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 5, vertical: 1),
                    constraints:
                        const BoxConstraints(minWidth: 16, minHeight: 16),
                    decoration: BoxDecoration(
                      color: scheme.error,
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusPill),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      badgeCount > 99 ? '99+' : '$badgeCount',
                      style: AppTheme.number(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: scheme.onError,
                        height: 1.0,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 接口里的 `fc` / `fs` 值 → 显示文字（`fcp` → `FC+`）。空值返回 null。
String? comboLabelOf(String raw) {
  switch (raw.toLowerCase()) {
    case '':
      return null;
    case 'app':
    case 'ap+':
      return 'AP+';
    case 'ap':
      return 'AP';
    case 'fcp':
    case 'fc+':
      return 'FC+';
    case 'fc':
      return 'FC';
    case 'fsp':
    case 'fs+':
      return 'FS+';
    case 'fs':
      return 'FS';
    case 'fsdp':
    case 'fdx+':
      return 'FDX+';
    case 'fsd':
    case 'fdx':
      return 'FDX';
    case 'sync':
      return 'SYNC';
    default:
      return raw.toUpperCase();
  }
}

/// 连击 / 同步徽章：FC 绿、AP 橙、FS 蓝、FDX 橙、SYNC 冰青，颜色见
/// [AppColors.achievementBackground]。尺寸与 [RankBadge] 相同。
class ComboLabelBadge extends StatelessWidget {
  /// 接口原值（`fcp`、`fsd`……）或显示文字都可以。
  final String raw;
  final double fontSize;

  const ComboLabelBadge({super.key, required this.raw, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    final label = comboLabelOf(raw);
    if (label == null) return const SizedBox.shrink();
    final brightness = Theme.of(context).brightness;
    return AppBadge(
      text: label,
      background: AppColors.achievementBackground(label, brightness: brightness),
      foreground: AppColors.achievementForeground(label, brightness: brightness),
      fontSize: fontSize,
    );
  }
}

/// 谱面类型徽章：UT（6 位 id 的宴谱）/ DX / ST。
class SongTypeBadge extends StatelessWidget {
  final String songId;
  final String type;
  final double fontSize;

  const SongTypeBadge({
    super.key,
    required this.songId,
    required this.type,
    this.fontSize = 10,
  });

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final isUtage = ChartDifficulty.isUtageSong(songId, type: type);
    final colors = isUtage
        ? AppColors.difficultyBadge(2, brightness)
        : (type == 'DX'
            ? AppColors.difficultyBadge(1, brightness)
            : AppColors.syncBadge(brightness));
    return AppBadge(
      text: isUtage ? 'UT' : (type == 'DX' ? 'DX' : 'ST'),
      background: colors.background,
      foreground: colors.foreground,
      fontSize: fontSize,
    );
  }
}

/// 难度徽章（BASIC ~ Re:MASTER / 宴），配色见 [AppColors.difficultyBadge]。
class ChartDifficultyBadge extends StatelessWidget {
  final int levelIndex;
  final String songId;

  /// 不传时按 [levelIndex] 取显示名。
  final String? label;
  final double fontSize;

  const ChartDifficultyBadge({
    super.key,
    required this.levelIndex,
    required this.songId,
    this.label,
    this.fontSize = 10,
  });

  @override
  Widget build(BuildContext context) {
    final isUtage = songId.length >= 6;
    final colors = AppColors.difficultyBadge(
        isUtage ? 2 : levelIndex.clamp(0, 4).toInt(),
        Theme.of(context).brightness);
    return AppBadge(
      text: label ?? ChartDifficulty.labelOf(levelIndex, isUtage: isUtage),
      background: colors.background,
      foreground: colors.foreground,
      fontSize: fontSize,
    );
  }
}

/// 列表底部的翻页条：上一页 / 页码 / 下一页。
class PagerBar extends StatelessWidget {
  final int page;
  final int totalPages;

  /// 为 null 时对应按钮置灰。
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  const PagerBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPrevious,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter, 4, AppDesignTokens.gutter, 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: AppSurfaces.card(context),
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: context.l10n.flowPrevious,
              onPressed: onPrevious,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                '$page / $totalPages',
                textAlign: TextAlign.center,
                style: AppTheme.number(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            IconButton(
              tooltip: context.l10n.flowNext,
              onPressed: onNext,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

/// 识别功能准备页的引导卡片：图标、说明和操作步骤。
class RecognitionGuideCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final List<String> steps;

  const RecognitionGuideCard({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.steps,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
              ),
              child: Icon(icon, size: 34, color: scheme.onPrimaryContainer),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
              child: Row(
                children: [
                  Container(
                    width: 22,
                    height: 22,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppSurfaces.inset(context),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${i + 1}',
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      steps[i],
                      style: TextStyle(fontSize: 13, color: scheme.onSurface),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 动效
// ---------------------------------------------------------------------------

/// 入场动画：淡入 + 位移 + 可选缩放，列表项按 [index] 错开。
///
/// 只在首次挂载时播放；想重播就换外层的 Key。系统开了「减少动态效果」时不播放。
/// 错开用 [Interval] 实现，不用定时器。
class EntranceAnimation extends StatefulWidget {
  final Widget child;
  final int index;
  final Duration stagger;
  final Duration baseDelay;
  final int maxStaggerIndex;
  final Duration duration;
  final Offset offset;
  final double scaleFrom;

  const EntranceAnimation({
    super.key,
    required this.child,
    this.index = 0,
    this.stagger = const Duration(milliseconds: 28),
    this.baseDelay = Duration.zero,
    this.maxStaggerIndex = 14,
    this.duration = const Duration(milliseconds: 420),
    this.offset = const Offset(0, 14),
    this.scaleFrom = 1,
    this.enabled = true,
  });

  /// 为 false 时直接显示。放在同一个位置切换，不会因为换了部件类型而重建子树。
  final bool enabled;

  @override
  State<EntranceAnimation> createState() => _EntranceAnimationState();
}

class _EntranceAnimationState extends State<EntranceAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;
  bool _started = false;
  bool _completed = false;

  @override
  void initState() {
    super.initState();
    final steps = widget.index.clamp(0, widget.maxStaggerIndex).toInt();
    final delay = widget.baseDelay + widget.stagger * steps;
    final total = delay + widget.duration;
    _controller = AnimationController(vsync: this, duration: total);
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Interval(
        delay.inMicroseconds / total.inMicroseconds,
        1,
        curve: AppDesignTokens.emphasizedCurve,
      ),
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
    if (!widget.enabled ||
        AppModePreferences.instance.isSimple ||
        MediaQuery.maybeDisableAnimationsOf(context) == true) {
      _controller.value = 1;
      _completed = true;
    } else {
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
    // 完成或无需播放动画时直接返回子树，避免长驻 Opacity / Transform 包装层。
    if (_completed || !widget.enabled) {
      return widget.child;
    }
    final hasTransform =
        widget.offset != Offset.zero || widget.scaleFrom != 1.0;
    final animatedChild = hasTransform
        ? AnimatedBuilder(
            animation: _progress,
            child: widget.child,
            builder: (context, child) {
              final t = _progress.value;
              Widget current = child!;
              if (widget.scaleFrom != 1.0) {
                current = Transform.scale(
                  scale: widget.scaleFrom + (1 - widget.scaleFrom) * t,
                  child: current,
                );
              }
              if (widget.offset != Offset.zero) {
                current = Transform.translate(
                  offset: widget.offset * (1 - t),
                  child: current,
                );
              }
              return current;
            },
          )
        : widget.child;
    // 用 FadeTransition 走合成层透明度，避免每帧触发 Opacity 的离屏 saveLayer。
    return FadeTransition(
      opacity: _progress,
      child: animatedChild,
    );
  }
}

/// 懒构建列表的首屏入场动画控制器。
///
/// `ListView.builder` / `SliverList.builder` / `SliverGrid.builder` 会在滚动时不断新建
/// 或回收重建条目；本控制器**仅对批次切换后首帧内可见的前 [maxAnimatedIndex] 个条目**
/// 播放一次入场动画，首帧结束后无论向下滚动还是滚回顶部，都保持普通滑动列表直接显示。
class ListEntrance {
  static const _defaultMaxAnimatedIndex = 14;

  Object? _token;
  DateTime _shownAt = DateTime.now();
  bool _sealed = false;
  bool _sealScheduled = false;
  final Set<int> _initialIndices = <int>{};

  void _scheduleSeal() {
    if (_sealScheduled || _sealed) return;
    _sealScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _sealed = true;
      _sealScheduled = false;
    });
  }

  Widget wrap(
    Object? token,
    int index,
    Widget child, {
    Key? key,
    bool enabled = true,
    int maxAnimatedIndex = _defaultMaxAnimatedIndex,
    Duration duration = const Duration(milliseconds: 300),
    Offset offset = const Offset(0, 8),
    double scaleFrom = 1,
  }) {
    if (token != _token) {
      _token = token;
      _shownAt = DateTime.now();
      _sealed = false;
      _sealScheduled = false;
      _initialIndices.clear();
    }

    if (!_sealed) {
      _scheduleSeal();
      if (enabled && index >= 0 && index < maxAnimatedIndex) {
        _initialIndices.add(index);
        return EntranceAnimation(
          key: key,
          index: index,
          enabled: true,
          duration: duration,
          offset: offset,
          scaleFrom: scaleFrom,
          child: child,
        );
      }
    }

    // 首帧结束后未纳入首屏集合的条目一律直接透传，滚动滑到时保持普通列表行为。
    if (!_initialIndices.contains(index)) {
      return key == null ? child : KeyedSubtree(key: key, child: child);
    }

    // 首帧条目在短暂播完窗口内保留 EntranceAnimation，避免父级刷新打断过渡；
    // 窗口过后再次滚回顶部重建时传 enabled: false 直接显示，不再重播动画。
    final settleWindow = duration +
        const Duration(milliseconds: 30) * maxAnimatedIndex +
        const Duration(milliseconds: 150);
    final stillSettling =
        enabled && DateTime.now().difference(_shownAt) < settleWindow;
    return EntranceAnimation(
      key: key,
      index: index,
      enabled: stillSettling,
      duration: duration,
      offset: offset,
      scaleFrom: scaleFrom,
      child: child,
    );
  }
}

/// 数字滚动：值变化时从旧值滚到新值，首次显示不滚动。
class RollingNumber extends StatelessWidget {
  final num value;
  final int fractionDigits;
  final String prefix;
  final String suffix;
  final TextStyle style;

  const RollingNumber({
    super.key,
    required this.value,
    required this.style,
    this.fractionDigits = 0,
    this.prefix = '',
    this.suffix = '',
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: value.toDouble()),
      duration: AppDesignTokens.motion(context, AppDesignTokens.slowMotion),
      curve: AppDesignTokens.emphasizedCurve,
      builder: (context, v, _) => Text(
        '$prefix${v.toStringAsFixed(fractionDigits)}$suffix',
        maxLines: 1,
        style: style,
      ),
    );
  }
}

/// [value] 变化时淡入淡出切换内容（文字说明、徽章）。
class FadeSwitcher extends StatelessWidget {
  final Object value;
  final Widget child;
  final AlignmentGeometry alignment;

  /// 为 true 时高度只看新内容，旧内容叠在上面淡出。放在 AnimatedSize 里用：
  /// 默认情况下要等旧内容淡完高度才变，渐隐和收起就成了先后两步。
  final bool sizeFollowsCurrent;

  const FadeSwitcher({
    super.key,
    required this.value,
    required this.child,
    this.alignment = AlignmentDirectional.centerStart,
    this.sizeFollowsCurrent = false,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        clipBehavior: sizeFollowsCurrent ? Clip.none : Clip.hardEdge,
        children: [
          for (final old in previous)
            sizeFollowsCurrent
                ? Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: IgnorePointer(
                      child: ExcludeFocus(child: ExcludeSemantics(child: old)),
                    ),
                  )
                : old,
          if (current != null) current,
        ],
      ),
      child: KeyedSubtree(key: ValueKey(value), child: child),
    );
  }
}

/// 按下时轻微缩小。点击事件仍由 [child] 自己处理。
class PressScale extends StatefulWidget {
  final Widget child;
  final double scale;

  const PressScale({super.key, required this.child, this.scale = 0.95});

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool pressed) {
    if (_pressed != pressed) setState(() => _pressed = pressed);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1,
        duration:
            AppDesignTokens.motion(context, const Duration(milliseconds: 150)),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 异步加载骨架占位
// ---------------------------------------------------------------------------

class _SkeletonPulseScope extends InheritedWidget {
  final Animation<double> animation;

  const _SkeletonPulseScope({
    required this.animation,
    required super.child,
  });

  static Animation<double>? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SkeletonPulseScope>()?.animation;

  @override
  bool updateShouldNotify(_SkeletonPulseScope oldWidget) =>
      oldWidget.animation != animation;
}

/// 异步加载骨架的共享呼吸脉冲容器：整块区域共用一个 ticker，
/// 并在系统开启「减少动态效果」时停止动画。
class SkeletonPulse extends StatefulWidget {
  final Widget child;

  const SkeletonPulse({super.key, required this.child});

  @override
  State<SkeletonPulse> createState() => _SkeletonPulseState();
}

class _SkeletonPulseState extends State<SkeletonPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    lowerBound: 0.45,
    upperBound: 1.0,
    value: 1.0,
    duration: const Duration(milliseconds: 800),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      if (_controller.isAnimating) {
        _controller.stop();
        _controller.value = 1.0;
      }
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.flowLoading4,
      child: _SkeletonPulseScope(
        animation: _controller,
        child: widget.child,
      ),
    );
  }
}

/// 通用骨架占位块。处于 [SkeletonPulse] 内时自动跟随呼吸脉冲；
/// 置于凹槽底（[AppSurfaces.inset]）之上时传 [onInset]: true。
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double? radius;
  final bool onInset;
  final Color? color;

  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius,
    this.onInset = false,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: color ??
            (onInset ? AppSurfaces.track(context) : AppSurfaces.inset(context)),
        borderRadius: BorderRadius.circular(radius ?? height / 2),
      ),
    );
    final pulse = _SkeletonPulseScope.maybeOf(context);
    if (pulse == null) return box;
    return FadeTransition(opacity: pulse, child: box);
  }
}
