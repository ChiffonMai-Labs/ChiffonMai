import '../service/System/AppRemoteConfigService.dart';

/// 全局统一的单曲 Rating 计算口径。
///
/// 规则：所有 `+1` 仅作用于**单张谱面的 RA 计算**，任何汇总（B35、B15、Total、
/// 理论 B50 等）均由实际入池谱面逐张求和得出，不在汇总层硬编码 +35/+15/+50。
class RatingFormula {
  RatingFormula._();

  /// 舞萌 DX 达成率-评级-乘数对照表（按达成率降序）。
  static const List<Map<String, dynamic>> maimaiRatingMultiplier = [
    {"completion": 100.5, "rating": "SSS+", "multiplier": 0.224},
    {"completion": 100.4999, "rating": "SSS", "multiplier": 0.222},
    {"completion": 100.0, "rating": "SSS", "multiplier": 0.216},
    {"completion": 99.9999, "rating": "SS+", "multiplier": 0.214},
    {"completion": 99.5, "rating": "SS+", "multiplier": 0.211},
    {"completion": 99.0, "rating": "SS", "multiplier": 0.208},
    {"completion": 98.9999, "rating": "S+", "multiplier": 0.206},
    {"completion": 98.0, "rating": "S+", "multiplier": 0.203},
    {"completion": 97.0, "rating": "S", "multiplier": 0.200},
    {"completion": 96.9999, "rating": "AAA", "multiplier": 0.176},
    {"completion": 94.0, "rating": "AAA", "multiplier": 0.168},
    {"completion": 90.0, "rating": "AA", "multiplier": 0.152},
    {"completion": 80.0, "rating": "A", "multiplier": 0.136},
    {"completion": 79.9999, "rating": "BBB", "multiplier": 0.128},
    {"completion": 75.0, "rating": "BBB", "multiplier": 0.120},
    {"completion": 70.0, "rating": "BB", "multiplier": 0.112},
    {"completion": 60.0, "rating": "B", "multiplier": 0.096},
    {"completion": 50.0, "rating": "C", "multiplier": 0.080},
    {"completion": 40.0, "rating": "D", "multiplier": 0.064},
    {"completion": 30.0, "rating": "D", "multiplier": 0.048},
    {"completion": 20.0, "rating": "D", "multiplier": 0.032},
    {"completion": 10.0, "rating": "D", "multiplier": 0.016},
  ];

  static const Set<String> _apComboCodes = {'ap', 'app', 'ap+'};

  /// 当前是否开启 DX 2027 AP / AP+ 额外 +1 规则。
  static bool get apBonusEnabled =>
      AppRemoteConfigService.instance.apRatingBonusEnabled;

  /// 判断连击标志是否为 AP 或 AP+。
  static bool isApCombo(String? fc) =>
      fc != null && _apComboCodes.contains(fc.trim().toLowerCase());

  /// 根据达成率查找对应的评级、乘数与档位下标（> 100.5 按 100.5 查表）。
  static ({String rating, double multiplier, int row}) lookupTier(
      double completion) {
    final adjusted = completion > 100.5 ? 100.5 : completion;
    for (var i = 0; i < maimaiRatingMultiplier.length; i++) {
      final item = maimaiRatingMultiplier[i];
      if (adjusted >= (item['completion'] as num).toDouble()) {
        return (
          rating: item['rating'] as String,
          multiplier: (item['multiplier'] as num).toDouble(),
          row: i,
        );
      }
    }
    return (rating: 'D', multiplier: 0.016, row: -1);
  }

  /// 计算单张谱面的 Rating。
  ///
  /// 当开启 AP 额外加分（默认读取远程配置，isolate/预演场景可通过 [apBonusEnabled]
  /// 显式覆盖）且满足 AP/AP+ 时额外 +1。定数或达成率无效（≤ 0 或非有限）时直接返回 0。
  static int singleChartRa(
    double difficulty,
    double completion, {
    String? fc,
    bool? isAp,
    bool? apBonusEnabled,
  }) {
    if (!difficulty.isFinite ||
        difficulty <= 0 ||
        !completion.isFinite ||
        completion <= 0) {
      return 0;
    }
    final adjusted = completion > 100.5 ? 100.5 : completion;
    final tier = lookupTier(adjusted);
    final base = (difficulty * tier.multiplier * adjusted).floor();
    final bonus = (apBonusEnabled ?? RatingFormula.apBonusEnabled) &&
            (isAp ?? isApCombo(fc))
        ? 1
        : 0;
    return base + bonus;
  }

  /// 计算单张谱面的理论满 Rating（100.5% SSS+，默认视作 AP+）。
  static int theoreticalChartRa(double difficulty, {bool? apBonusEnabled}) =>
      singleChartRa(
        difficulty,
        100.5,
        isAp: true,
        apBonusEnabled: apBonusEnabled,
      );
}
