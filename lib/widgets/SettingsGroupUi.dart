import 'package:flutter/material.dart';

import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import 'AnimatedChoiceBar.dart';
import 'AppSwitch.dart';
import 'AppUi.dart';

/// 系统设置页统一文字标尺（4 档层级，消除页面内零散字号与字重）。
class SettingsTypography {
  SettingsTypography._();

  /// 卡片外分组小标：12.5px / w700。
  static TextStyle groupLabel(BuildContext context) => TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.15,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      );

  /// 所有设置行主标题：14.5px / w600。
  static TextStyle rowTitle(BuildContext context, {bool enabled = true}) {
    final color = Theme.of(context).colorScheme.onSurface;
    return TextStyle(
      fontSize: 14.5,
      fontWeight: FontWeight.w600,
      height: 1.3,
      color: enabled ? color : color.withValues(alpha: 0.45),
    );
  }

  /// 所有设置行副标题 / 说明文字：12px / w400 / 行高 1.45。
  static TextStyle rowSubtitle(BuildContext context, {bool enabled = true}) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      height: 1.45,
      color: enabled ? color : color.withValues(alpha: 0.45),
    );
  }

  /// 右侧当前值文本：13px / w600（数值型使用等宽数字）。
  static TextStyle rowValue(
    BuildContext context, {
    bool accent = false,
    bool numeric = false,
    bool enabled = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final baseColor = accent ? scheme.primary : scheme.onSurfaceVariant;
    final color = enabled ? baseColor : baseColor.withValues(alpha: 0.45);
    if (numeric) {
      return AppTheme.number(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: color,
      );
    }
    return TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: color,
    );
  }
}

/// 统一左侧图标底块：固定 32×32，圆角 10，跟随主色自适应明暗。
class SettingsIconTile extends StatelessWidget {
  const SettingsIconTile({
    super.key,
    required this.icon,
    this.enabled = true,
    this.color,
  });

  final IconData icon;
  final bool enabled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent = color ?? scheme.primary;
    final bgAlpha = dark ? 0.16 : 0.11;
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: enabled ? bgAlpha : 0.06),
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: Icon(
        icon,
        size: 17,
        color: enabled ? accent : scheme.onSurfaceVariant.withValues(alpha: 0.45),
      ),
    );
  }
}

/// 统一细分隔线：默认左缩进 60dp 与标题文字起点对齐。
class SettingsDivider extends StatelessWidget {
  const SettingsDivider({super.key, this.indented = true});

  final bool indented;

  @override
  Widget build(BuildContext context) => Container(
        height: 0.75,
        margin: EdgeInsets.only(
          left: indented ? 60 : 16,
          right: indented ? 14 : 16,
        ),
        color: AppSurfaces.hairline(context),
      );
}

/// 将多个设置行合并到同一张白卡片内，并在行间自动插入缩进分隔线。
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({
    super.key,
    this.title,
    this.trailing,
    required this.children,
  });

  final String? title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final visible = children;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null && title!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(title!, style: SettingsTypography.groupLabel(context)),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
        AppCard(
          radius: AppDesignTokens.radiusCard,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < visible.length; i++) ...[
                  if (i > 0) const SettingsDivider(),
                  visible[i],
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 统一开关行：单行最小高度 56dp，带副标题 64dp，零扩散波纹。
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    this.subtitle,
    this.badge,
    this.footer,
    required this.value,
    required this.onChanged,
    this.onRowTap,
  });

  final IconData icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? badge;
  final Widget? footer;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onRowTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final leadingWidget = leading ??
        SettingsIconTile(
          icon: icon,
          color: iconColor,
          enabled: enabled || onRowTap != null,
        );
    final rowTap = onRowTap ?? (enabled ? () => onChanged!(!value) : null);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        onTap: rowTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: hasSubtitle ? 64 : 56),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  footer != null ? 6 : 10,
                ),
                child: Row(
                  children: [
                    leadingWidget,
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                title,
                                style: SettingsTypography.rowTitle(
                                  context,
                                  enabled: enabled || onRowTap != null,
                                ),
                              ),
                              if (badge != null) badge!,
                            ],
                          ),
                          if (hasSubtitle) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: SettingsTypography.rowSubtitle(
                                context,
                                enabled: enabled || onRowTap != null,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    AppSwitch(
                      value: value,
                      onChanged: onChanged,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ],
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                child: footer!,
              ),
          ],
        ),
      ),
    );
  }
}

/// 统一选值 / 跳转 / 只读行：单行最小高度 54dp，带副标题 62dp，零扩散波纹。
class SettingsActionRow extends StatelessWidget {
  const SettingsActionRow({
    super.key,
    this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    this.titleColor,
    this.subtitle,
    this.footer,
    this.valueText,
    this.valueNumeric = false,
    this.valueAccent = false,
    this.valueBadge,
    this.trailing,
    this.showChevron = true,
    this.enabled = true,
    this.onTap,
  });

  final IconData? icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final Color? titleColor;
  final String? subtitle;
  final Widget? footer;
  final String? valueText;
  final bool valueNumeric;
  final bool valueAccent;
  final String? valueBadge;
  final Widget? trailing;
  final bool showChevron;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasSubtitle = subtitle != null && subtitle!.trim().isNotEmpty;
    final interactive = enabled && onTap != null;
    final leadingWidget = leading ??
        (icon != null
            ? SettingsIconTile(icon: icon!, color: iconColor, enabled: enabled)
            : null);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        splashFactory: NoSplash.splashFactory,
        highlightColor: Colors.transparent,
        onTap: interactive ? onTap : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(minHeight: hasSubtitle ? 62 : 54),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  10,
                  16,
                  footer != null ? 6 : 10,
                ),
                child: Row(
                  children: [
                    if (leadingWidget != null) ...[
                      leadingWidget,
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            style: SettingsTypography.rowTitle(
                              context,
                              enabled: enabled,
                            ).copyWith(
                              color: enabled && titleColor != null
                                  ? titleColor
                                  : null,
                            ),
                          ),
                          if (hasSubtitle) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              style: SettingsTypography.rowSubtitle(
                                context,
                                enabled: enabled,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (valueBadge != null) ...[
                      const SizedBox(width: 8),
                      AppBadge(
                        text: valueBadge!,
                        background: scheme.primary.withValues(alpha: 0.12),
                        foreground: scheme.primary,
                        fontSize: 12.5,
                      ),
                    ] else if (valueText != null && valueText!.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 132),
                        child: Text(
                          valueText!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: SettingsTypography.rowValue(
                            context,
                            accent: valueAccent,
                            numeric: valueNumeric,
                            enabled: enabled,
                          ),
                        ),
                      ),
                    ],
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      trailing!,
                    ],
                    if (showChevron) ...[
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant.withValues(
                          alpha: enabled ? 0.9 : 0.4,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: EdgeInsets.fromLTRB(
                  leadingWidget != null ? 60 : 16,
                  0,
                  16,
                  12,
                ),
                child: footer!,
              ),
          ],
        ),
      ),
    );
  }
}

/// 统一分段切换行：顶部 32×32 图标 + 14.5px 标题，下方统一 medium（约 38–40dp）分段条。
class SettingsSegmentRow<T extends Object> extends StatelessWidget {
  const SettingsSegmentRow({
    super.key,
    required this.icon,
    required this.title,
    required this.values,
    required this.value,
    required this.label,
    required this.onChanged,
    this.hint,
  });

  final IconData icon;
  final String title;
  final List<T> values;
  final T value;
  final String Function(T) label;
  final ValueChanged<T>? onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SettingsIconTile(icon: icon, enabled: enabled),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: SettingsTypography.rowTitle(context, enabled: enabled),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          AnimatedChoiceBar<T>(
            size: AnimatedChoiceBarSize.medium,
            values: values,
            value: value,
            label: label,
            onChanged: onChanged,
          ),
          if (hint != null && hint!.trim().isNotEmpty) ...[
            const SizedBox(height: 7),
            Text(
              hint!,
              style: SettingsTypography.rowSubtitle(context, enabled: enabled),
            ),
          ],
        ],
      ),
    );
  }
}

/// 统一滑条行：顶部图标 + 标题 + 右侧等宽数值，中间紧凑滑条，底部可选说明与操作。
class SettingsSliderRow extends StatelessWidget {
  const SettingsSliderRow({
    super.key,
    required this.icon,
    required this.title,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.onChanged,
    this.hint,
    this.footer,
  });

  final IconData icon;
  final String title;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final ValueChanged<double>? onChanged;
  final String? hint;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SettingsIconTile(icon: icon, enabled: enabled),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: SettingsTypography.rowTitle(context, enabled: enabled),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                valueText,
                style: SettingsTypography.rowValue(
                  context,
                  accent: true,
                  numeric: true,
                  enabled: enabled,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
            ),
            child: Slider(
              value: value.clamp(min, max),
              min: min,
              max: max,
              divisions: divisions,
              label: valueText,
              onChanged: onChanged,
            ),
          ),
          if (hint != null && hint!.trim().isNotEmpty)
            Text(
              hint!,
              style: SettingsTypography.rowSubtitle(context, enabled: enabled),
            ),
          if (footer != null) ...[
            const SizedBox(height: 8),
            footer!,
          ],
        ],
      ),
    );
  }
}

/// 统一折叠分组卡片：卡片外小标题 + 56dp 折叠头 + 平滑展开内部统一行列表。
class SettingsCollapsibleGroup extends StatefulWidget {
  const SettingsCollapsibleGroup({
    super.key,
    this.groupTitle,
    required this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    this.initiallyExpanded = false,
    this.expanded,
    this.onToggle,
    required this.children,
  });

  final String? groupTitle;
  final IconData icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final bool initiallyExpanded;
  final bool? expanded;
  final VoidCallback? onToggle;
  final List<Widget> children;

  @override
  State<SettingsCollapsibleGroup> createState() =>
      _SettingsCollapsibleGroupState();
}

class _SettingsCollapsibleGroupState extends State<SettingsCollapsibleGroup> {
  late bool _expanded = widget.initiallyExpanded;

  bool get _isExpanded => widget.expanded ?? _expanded;

  void _toggle() {
    if (widget.onToggle != null) {
      widget.onToggle!();
    } else {
      setState(() => _expanded = !_expanded);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final motion =
        AppDesignTokens.motion(context, const Duration(milliseconds: 240));
    final hasSubtitle =
        widget.subtitle != null && widget.subtitle!.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.groupTitle != null && widget.groupTitle!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: Semantics(
              header: true,
              child: Text(
                widget.groupTitle!,
                style: SettingsTypography.groupLabel(context),
              ),
            ),
          ),
        AppCard(
          radius: AppDesignTokens.radiusCard,
          padding: EdgeInsets.zero,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  button: true,
                  expanded: _isExpanded,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      splashFactory: NoSplash.splashFactory,
                      highlightColor: Colors.transparent,
                      onTap: _toggle,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: hasSubtitle ? 62 : 56,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              SettingsIconTile(
                                icon: widget.icon,
                                color: widget.iconColor,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      widget.title,
                                      style:
                                          SettingsTypography.rowTitle(context),
                                    ),
                                    if (hasSubtitle) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        widget.subtitle!,
                                        style: SettingsTypography.rowSubtitle(
                                          context,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              AnimatedRotation(
                                turns: _isExpanded ? 0.5 : 0.0,
                                duration: motion,
                                curve: AppDesignTokens.emphasizedCurve,
                                child: Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 20,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: motion,
                  curve: AppDesignTokens.emphasizedCurve,
                  alignment: Alignment.topCenter,
                  child: !_isExpanded
                      ? const SizedBox.shrink()
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < widget.children.length; i++) ...[
                              SettingsDivider(indented: i > 0),
                              widget.children[i],
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 紧凑右侧轻量胶囊按钮（用于「更换」「恢复」等设置行内次操作，支持主色强调态）。
class SettingsInlinePillButton extends StatelessWidget {
  const SettingsInlinePillButton({
    super.key,
    required this.label,
    this.onTap,
    this.loading = false,
    this.emphasized = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool loading;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null && !loading;
    final bgColor = emphasized
        ? (enabled
            ? scheme.primary
            : scheme.onSurfaceVariant.withValues(alpha: 0.16))
        : scheme.primary.withValues(alpha: enabled ? 0.12 : 0.06);
    final fgColor = emphasized
        ? (enabled
            ? scheme.onPrimary
            : scheme.onSurfaceVariant.withValues(alpha: 0.55))
        : (enabled
            ? scheme.primary
            : scheme.onSurfaceVariant.withValues(alpha: 0.45));
    return PressScale(
      scale: 0.94,
      child: Material(
        color: bgColor,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: enabled ? onTap : null,
          child: SizedBox(
            height: 32,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Center(
                widthFactor: 1.0,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fgColor,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
