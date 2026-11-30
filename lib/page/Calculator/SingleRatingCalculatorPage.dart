import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/RatingFormula.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';

/// 单曲 Rating 计算。
///
/// 2026-11 重构：输入合法时**实时出结果**（不再需要点「计算」），
/// 并提供常用达成率快捷填入与 AP / AP+（+1）预演开关；乘数表统一复用 [RatingFormula]。
class SingleRatingCalculator extends StatefulWidget {
  const SingleRatingCalculator({super.key});

  @override
  State<SingleRatingCalculator> createState() => _SingleRatingCalculatorState();
}

class _SingleRatingCalculatorState extends State<SingleRatingCalculator> {
  late final TextEditingController _difficultyController =
      TextEditingController();
  late final TextEditingController _completionController =
      TextEditingController();

  String? _difficultyError;
  String? _completionError;
  bool _isAp = false;

  bool get _canPreviewAp {
    final completion = double.tryParse(_completionController.text);
    return completion != null && completion >= 100.5 && completion <= 101;
  }

  static const List<Map<String, dynamic>> maimaiRatingMultiplier =
      RatingFormula.maimaiRatingMultiplier;

  static const List<String> _quickCompletions = [
    '100.5',
    '100.0',
    '99.5',
    '99.0',
    '98.0',
    '97.0',
  ];

  @override
  void dispose() {
    _difficultyController.dispose();
    _completionController.dispose();
    super.dispose();
  }

  String? _validate(String text, double min, double max, String label) {
    if (text.trim().isEmpty) return null;
    final value = double.tryParse(text);
    if (value == null || !value.isFinite) return context.l10n.flowEnterAValidP0((label).toString());
    if (value < min || value > max) return context.l10n.flowP0MustBeBetweenP1AndP2((label).toString(), (min).toString(), (max).toString());
    return null;
  }

  void _onInputChanged() {
    setState(() {
      _difficultyError = _validate(_difficultyController.text, 1, 15, context.l10n.flowSongConstant);
      _completionError = _validate(_completionController.text, 0, 101, context.l10n.flowAchievement2);
      if (!_canPreviewAp) _isAp = false;
    });
  }

  void _fillCompletion(String value) {
    _completionController.text = value;
    _completionController.selection =
        TextSelection.collapsed(offset: value.length);
    _onInputChanged();
  }

  /// 输入完整且合法时返回 (评级, 乘数, 单曲 Rating, 命中行下标)。
  ({String rating, double multiplier, double singleRating, int row})?
      _result() {
    if (_difficultyError != null || _completionError != null) return null;
    final difficulty = double.tryParse(_difficultyController.text);
    final completion = double.tryParse(_completionController.text);
    if (difficulty == null || completion == null) return null;

    final tier = RatingFormula.lookupTier(completion);
    final singleRating = RatingFormula.singleChartRa(
      difficulty,
      completion,
      isAp: _isAp,
      apBonusEnabled: _isAp,
    ).toDouble();
    return (
      rating: tier.rating,
      multiplier: tier.multiplier,
      singleRating: singleRating,
      row: tier.row,
    );
  }

  /// 等效定数对照（与旧版一致：超过 15.0 的不显示；开启 AP +1 预演时扣除 1 分再换算）。
  List<String> _equivalents(double singleRating) {
    const tiers = [
      ('100.5%', 0.224, 100.5),
      ('100.0%', 0.216, 100.0),
      ('99.5%', 0.211, 99.5),
      ('99.0%', 0.208, 99.0),
    ];
    final baseRating = (_isAp && singleRating > 0) ? singleRating - 1 : singleRating;
    if (baseRating <= 0) return const [];
    final out = <String>[];
    for (final (label, multiplier, completion) in tiers) {
      final equivalent = baseRating / (multiplier * completion);
      if (equivalent > 15.0) continue;
      out.add(context.l10n.flowP1ForP0(
          (equivalent.toStringAsFixed(1)).toString(), (label).toString()));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final result = _result();
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return BackgroundPageScaffold(
      title: context.l10n.featureSongRatingCalculator,
      resizeToAvoidBottomInset: true,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: ListView(
          padding: EdgeInsets.fromLTRB(AppDesignTokens.gutter, 4,
              AppDesignTokens.gutter, 24 + bottomInset),
          children: [
            _buildResultCard(result),
            const SizedBox(height: AppDesignTokens.cardGap),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildNumberField(
                    label: context.l10n.flowSongConstant,
                    hint: '1.0 – 15.0',
                    controller: _difficultyController,
                    error: _difficultyError,
                    pattern: r'^\d*\.?\d{0,1}',
                  ),
                  const SizedBox(height: 16),
                  _buildNumberField(
                    label: context.l10n.flowAchievement2,
                    hint: '0 – 101',
                    suffix: '%',
                    controller: _completionController,
                    error: _completionError,
                    pattern: r'^\d*\.?\d{0,4}',
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final v in _quickCompletions)
                        _QuickChip(
                          label: v,
                          selected: _completionController.text == v,
                          onTap: () => _fillCompletion(v),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FilterPill(
                    label: context.l10n.ratingApBonusOption,
                    selected: _isAp,
                    onTap: _canPreviewAp
                        ? () => setState(() => _isAp = !_isAp)
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDesignTokens.cardGap),
            _buildMultiplierTable(result?.row),
          ],
        ),
      ),
    );
  }

  Widget _buildNumberField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required String? error,
    required String pattern,
    String? suffix,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: scheme.onSurfaceVariant)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          onChanged: (_) => _onInputChanged(),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(pattern))],
          style: AppTheme.number(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                fontSize: 15, color: scheme.onSurfaceVariant.withValues(alpha: 0.7)),
            suffixText: suffix,
            errorText: error,
            filled: true,
            fillColor: AppSurfaces.inset(context),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              borderSide: BorderSide(color: scheme.primary, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultCard(
      ({String rating, double multiplier, double singleRating, int row})?
          result) {
    final scheme = Theme.of(context).colorScheme;
    final onCard = scheme.onSurface;
    final muted = onCard.withValues(alpha: 0.72);
    final equivalents = result != null && result.singleRating > 0
        ? _equivalents(result.singleRating)
        : const <String>[];

    return EmphasisCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.l10n.flowSongRating, style: TextStyle(fontSize: 12, color: muted)),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                result == null ? '—' : result.singleRating.toInt().toString(),
                style: AppTheme.number(
                    fontSize: 48,
                    fontWeight: FontWeight.w700,
                    color: onCard,
                    height: 1),
              ),
              const SizedBox(width: 12),
              if (result != null) RankBadge(rank: result.rating, fontSize: 16),
              const Spacer(),
              if (result != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(context.l10n.flowMultiplier, style: TextStyle(fontSize: 11, color: muted)),
                    Text(result.multiplier.toString(),
                        style: AppTheme.number(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: onCard)),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            result == null
                ? context.l10n.flowEnterConstantAndAchievementToCalculateSong
                : (_isAp
                    ? context.l10n.ratingApBonusFormulaHint
                    : context.l10n
                        .flowSongRatingConstantMultiplierAchievementRoundedDown),
            style: TextStyle(fontSize: 12, color: muted),
          ),
          if (equivalents.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(context.l10n.flowEquivalentConstants, style: TextStyle(fontSize: 12, color: muted)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in equivalents)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: onCard.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                    child: Text(context.l10n.flowEquivalentToP0((e).toString()),
                        style: TextStyle(fontSize: 12, color: onCard)),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMultiplierTable(int? highlightRow) {
    final scheme = Theme.of(context).colorScheme;
    TextStyle head() => TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: scheme.onSurfaceVariant);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
         AppSectionHeader(
          title: context.l10n.flowMultiplierTable,
          subtitle: context.l10n.flowUseTheMultiplierWhenAchievementMeetsThe,
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Row(
                  children: [
                    Expanded(child: Text(context.l10n.flowAchievement4, style: head())),
                    Expanded(child: Text(context.l10n.flowGrade, style: head())),
                    Expanded(
                        child: Text(context.l10n.flowMultiplier,
                            style: head(), textAlign: TextAlign.end)),
                  ],
                ),
              ),
              for (var i = 0; i < maimaiRatingMultiplier.length; i++)
                AnimatedContainer(
                  duration: AppDesignTokens.motion(
                      context, AppDesignTokens.fastMotion),
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: i == highlightRow
                        ? scheme.primaryContainer
                        : Colors.transparent,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${maimaiRatingMultiplier[i]['completion']}',
                          style: AppTheme.number(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: i == highlightRow
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface),
                        ),
                      ),
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: RankBadge(
                              rank: maimaiRatingMultiplier[i]['rating']
                                  as String,
                              fontSize: 11),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '${maimaiRatingMultiplier[i]['multiplier']}',
                          textAlign: TextAlign.end,
                          style: AppTheme.number(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: i == highlightRow
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurface),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _QuickChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer : AppSurfaces.inset(context),
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          child: Text(
            '$label%',
            style: AppTheme.number(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? scheme.onPrimaryContainer : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
