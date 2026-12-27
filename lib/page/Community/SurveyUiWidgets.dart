import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'package:flutter/material.dart';

import '../../entity/Community/AppSurvey.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Community/SurveysService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

/// 问卷状态本地化文案。
String surveyStatusLabel(BuildContext context, SurveyStatus status) {
  final l10n = context.l10n;
  return switch (status) {
    SurveyStatus.open => l10n.surveyStatusOpen,
    SurveyStatus.draft => l10n.surveyStatusDraft,
    SurveyStatus.closed => l10n.surveyStatusClosed,
  };
}

/// 题型本地化文案。
String surveyQuestionTypeLabel(BuildContext context, SurveyQuestionType type) {
  final l10n = context.l10n;
  return switch (type) {
    SurveyQuestionType.single => l10n.surveyTypeSingle,
    SurveyQuestionType.multiple => l10n.surveyTypeMultiple,
    SurveyQuestionType.rating => l10n.surveyTypeRating,
    SurveyQuestionType.text => l10n.surveyTypeText,
    SurveyQuestionType.textarea => l10n.surveyTypeTextarea,
  };
}

/// 简洁日期时间格式（同年份省略年份）。
String formatSurveyDateTime(DateTime? dt) {
  if (dt == null) return '';
  final now = DateTime.now();
  final mm = dt.month.toString().padLeft(2, '0');
  final dd = dt.day.toString().padLeft(2, '0');
  final hh = dt.hour.toString().padLeft(2, '0');
  final mi = dt.minute.toString().padLeft(2, '0');
  return dt.year == now.year ? '$mm-$dd $hh:$mi' : '${dt.year}-$mm-$dd $hh:$mi';
}

/// 问卷状态胶囊徽章（带圆点，对齐 IssueStatusBadge）。
class SurveyStatusBadge extends StatelessWidget {
  final SurveyStatus status;
  final double fontSize;

  const SurveyStatusBadge({
    super.key,
    required this.status,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    final palette = AppColors.surveyStatusColors(
      status.apiValue,
      Theme.of(context).brightness,
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: palette.dot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            surveyStatusLabel(context, status),
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: palette.foreground,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// 问卷题型小徽章。
class SurveyQuestionTypeBadge extends StatelessWidget {
  final SurveyQuestionType type;

  const SurveyQuestionTypeBadge({super.key, required this.type});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final icon = switch (type) {
      SurveyQuestionType.single => Icons.radio_button_checked_rounded,
      SurveyQuestionType.multiple => Icons.check_box_outlined,
      SurveyQuestionType.rating => Icons.tune_rounded,
      SurveyQuestionType.text => Icons.short_text_rounded,
      SurveyQuestionType.textarea => Icons.notes_rounded,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            surveyQuestionTypeLabel(context, type),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: scheme.onSurfaceVariant,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// 紧凑元信息胶囊（题数、预计耗时、已参与勾标等）。
class SurveyMetaChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? background;
  final Color? foreground;

  const SurveyMetaChip({
    super.key,
    required this.icon,
    required this.label,
    this.background,
    this.foreground,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = background ?? AppSurfaces.inset(context);
    final fg = foreground ?? scheme.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: AppTheme.number(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fg,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// 顶部粘性答题进度条卡片。
class SurveyProgressBanner extends StatelessWidget {
  final int answeredCount;
  final int totalCount;

  const SurveyProgressBanner({
    super.key,
    required this.answeredCount,
    required this.totalCount,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final ratio = totalCount <= 0 ? 0.0 : (answeredCount / totalCount).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppDesignTokens.gutter,
        2,
        AppDesignTokens.gutter,
        8,
      ),
      child: AppCard(
        radius: AppDesignTokens.radiusMedium,
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Icon(
                  ratio >= 1
                      ? Icons.check_circle_rounded
                      : Icons.edit_note_rounded,
                  size: 16,
                  color: ratio >= 1 ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.surveyProgressLabel('$answeredCount', '$totalCount'),
                    style: AppTheme.number(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                RollingNumber(
                  value: percent,
                  suffix: '%',
                  style: AppTheme.number(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SmoothLinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              color: scheme.primary,
              backgroundColor: AppSurfaces.track(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
            ),
          ],
        ),
      ),
    );
  }
}

/// 单选 / 多选选项条目：凹槽底块，选中平滑高亮并可选展开「其他」输入框。
class SurveyChoiceTile extends StatelessWidget {
  final String label;
  final bool selected;
  final bool multiple;
  final bool enabled;
  final VoidCallback? onTap;
  final bool showOtherInput;
  final TextEditingController? otherController;
  final ValueChanged<String>? onOtherChanged;
  final String? otherLabel;
  final Widget? leading;
  final String? subtitle;
  final Widget? trailing;

  const SurveyChoiceTile({
    super.key,
    required this.label,
    required this.selected,
    this.multiple = false,
    this.enabled = true,
    this.onTap,
    this.showOtherInput = false,
    this.otherController,
    this.onOtherChanged,
    this.otherLabel,
    this.leading,
    this.subtitle,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    final bg = selected
        ? scheme.primaryContainer.withValues(alpha: 0.72)
        : AppSurfaces.inset(context);
    final borderColor = selected ? scheme.primary : Colors.transparent;
    final fg = selected ? scheme.onPrimaryContainer : scheme.onSurface;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PressScale(
          scale: 0.985,
          child: Semantics(
            button: true,
            selected: selected,
            enabled: enabled,
            label: label,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? onTap : null,
              child: AnimatedContainer(
                duration: duration,
                curve: AppDesignTokens.emphasizedCurve,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: borderColor, width: 1.5),
                ),
                child: Row(
                  children: [
                    AnimatedContainer(
                      duration: duration,
                      curve: AppDesignTokens.emphasizedCurve,
                      width: 21,
                      height: 21,
                      decoration: BoxDecoration(
                        color: selected ? scheme.primary : Colors.transparent,
                        shape: multiple ? BoxShape.rectangle : BoxShape.circle,
                        borderRadius: multiple ? BorderRadius.circular(6) : null,
                        border: Border.all(
                          color: selected ? scheme.primary : scheme.outline,
                          width: selected ? 0 : 1.6,
                        ),
                      ),
                      child: selected
                          ? Icon(
                              multiple
                                  ? Icons.check_rounded
                                  : Icons.circle,
                              size: multiple ? 14 : 9,
                              color: scheme.onPrimary,
                            )
                          : null,
                    ),
                    if (leading != null) ...[
                      const SizedBox(width: 10),
                      leading!,
                    ],
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            label,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: fg,
                              height: 1.35,
                            ),
                          ),
                          if (subtitle != null && subtitle!.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: selected
                                    ? fg.withValues(alpha: 0.78)
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 6),
                      trailing!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        if (showOtherInput && otherController != null)
          AnimatedReveal(
            visible: selected,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(4, 8, 4, 2),
              child: TextField(
                controller: otherController,
                enabled: enabled,
                maxLines: 1,
                maxLength: 200,
                onChanged: onOtherChanged,
                scrollPadding: const EdgeInsets.only(bottom: 110),
                decoration: const InputDecoration()
                    .insetLabel(context)
                    .copyWith(
                      labelText: otherLabel ?? context.l10n.surveyOtherInputLabel,
                      counterText: '',
                    ),
              ),
            ),
          ),
      ],
    );
  }
}

/// 评分选择器：支持 1–5 单行或 1–10 两行 5×2 圆角方块，低分到当前分值柔和递增着色。
class SurveyScaleSelector extends StatelessWidget {
  final int min;
  final int max;
  final int? value;
  final String minLabel;
  final String midLabel;
  final String maxLabel;
  final bool enabled;
  final ValueChanged<int> onChanged;

  const SurveyScaleSelector({
    super.key,
    required this.min,
    required this.max,
    required this.value,
    this.minLabel = '',
    this.midLabel = '',
    this.maxLabel = '',
    this.enabled = true,
    required this.onChanged,
  });

  Widget _buildCell(BuildContext context, int score) {
    final scheme = Theme.of(context).colorScheme;
    final duration = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    final isSelected = value == score;
    final isBelow = value != null && score < value!;
    final bg = isSelected
        ? scheme.primary
        : isBelow
            ? scheme.primaryContainer.withValues(alpha: 0.78)
            : AppSurfaces.inset(context);
    final fg = isSelected
        ? scheme.onPrimary
        : isBelow
            ? scheme.onPrimaryContainer
            : scheme.onSurface;

    return Expanded(
      child: PressScale(
        scale: 0.92,
        child: Semantics(
          button: true,
          selected: isSelected,
          label: '$score',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: enabled ? () => onChanged(score) : null,
            child: AnimatedContainer(
              duration: duration,
              curve: AppDesignTokens.emphasizedCurve,
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bg,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: isSelected
                      ? scheme.primary
                      : isBelow
                          ? scheme.primary.withValues(alpha: 0.25)
                          : scheme.outlineVariant.withValues(alpha: 0.45),
                  width: isSelected ? 1.5 : 1,
                ),
              ),
              child: Text(
                '$score',
                style: AppTheme.number(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, List<int> scores) => Row(
        children: [
          for (var i = 0; i < scores.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildCell(context, scores[i]),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final scores = [for (var s = min; s <= max; s++) s];
    final twoRows = scores.length > 6;
    final splitIndex = (scores.length / 2).ceil();
    final hasAnchors =
        minLabel.isNotEmpty || midLabel.isNotEmpty || maxLabel.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (twoRows) ...[
          _buildRow(context, scores.sublist(0, splitIndex)),
          const SizedBox(height: 8),
          _buildRow(context, scores.sublist(splitIndex)),
        ] else
          _buildRow(context, scores),
        if (hasAnchors || value != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  minLabel.isEmpty ? '$min' : '$min · $minLabel',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              if (midLabel.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    midLabel,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              Expanded(
                child: Text(
                  maxLabel.isEmpty ? '$max' : '$max · $maxLabel',
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (value != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FadeSwitcher(
              value: value!,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
                ),
                child: Text(
                  l10n.surveyRatingSelected('$value'),
                  style: AppTheme.number(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: scheme.onPrimaryContainer,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// 开发者管理密钥解锁对话框（控制器归属 State.dispose 释放，遵守 §15）。
class SurveyAdminUnlockDialog extends StatefulWidget {
  const SurveyAdminUnlockDialog({super.key});

  @override
  State<SurveyAdminUnlockDialog> createState() =>
      _SurveyAdminUnlockDialogState();
}

class _SurveyAdminUnlockDialogState extends State<SurveyAdminUnlockDialog> {
  final _keyController = TextEditingController();
  bool _verifying = false;
  bool _obscure = true;
  String? _errorText;

  @override
  void dispose() {
    _keyController.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final key = _keyController.text.trim();
    if (key.isEmpty || _verifying) return;
    setState(() {
      _verifying = true;
      _errorText = null;
    });
    try {
      await SurveysService.instance.verifyAndSaveAdminKey(key);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e, stack) {
      if (!mounted) return;
      final err = e is AppError
          ? e
          : AppErrorMapper.from(
              e,
              stack: stack,
              stage: '验证开发者密钥',
              source: 'chiffonmai',
            );
      setState(() {
        _verifying = false;
        _errorText = err.httpStatus == 403 || err.httpStatus == 401
            ? context.l10n.helpAdminKey
            : ErrorRecovery.summary(err.userMessage, context.l10n.helpLoad);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AppAlertDialog(
      title: Text(l10n.issueAdminKeyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _keyController,
            enabled: !_verifying,
            obscureText: _obscure,
            autofocus: true,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _verify(),
            decoration: const InputDecoration().insetLabel(context).copyWith(
                  labelText: l10n.issueAdminKeyHint,
                  errorText: _errorText,
                  errorMaxLines: 5,
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 18,
                    ),
                  ),
                ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _verifying ? null : () => Navigator.of(context).pop(false),
          child: Text(l10n.featureCancel),
        ),
        FilledButton(
          onPressed: _verifying ? null : _verify,
          child: _verifying
              ? const ExpressiveLoadingIndicator(size: 16)
              : Text(l10n.issueAdminMode),
        ),
      ],
    );
  }
}

/// 辅助函数：统一的已参与提示操作。
void showSurveyToast(String message, {AppToastTone tone = AppToastTone.info}) {
  AppToast.show(message, tone: tone);
}
