import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import '../entity/DivingFish/Song.dart';
import 'ChartDifficulty.dart';

/// 浮点比较容差，避免 `13.7` 等十进制小数因二进制表示误差匹配失败。
const double kConstantEpsilon = 1e-6;

/// 将定数转换为「×10」后的整数刻度（如 `13.7 -> 137`），便于安全去重和分组。
int toConstantTenths(num value) => (value * 10).round();

/// 将「×10」整数刻度格式化为一位小数定数文本（如 `137 -> '13.7'`）。
String formatConstantTenths(int tenths) => (tenths / 10.0).toStringAsFixed(1);

/// 单个定数或两端都包含的定数区间；空输入由筛选器处理。
class DifficultyConstantRange {
  final double minimum;
  final double maximum;

  const DifficultyConstantRange._(this.minimum, this.maximum);

  /// 构造单一定数区间。
  factory DifficultyConstantRange.single(double value) =>
      DifficultyConstantRange.of(value, value);

  /// 构造闭区间（调用方需保证正值与上下限顺序合法）。
  factory DifficultyConstantRange.of(double minimum, double maximum) {
    if (!minimum.isFinite ||
        !maximum.isFinite ||
        minimum <= 0 ||
        maximum <= 0) {
      throw FormatException(appL10n.flowConstantMustBeAFiniteNumberGreater);
    }
    if (minimum > maximum + kConstantEpsilon) {
      throw FormatException(appL10n.flowLowerBoundCannotExceedUpperBound);
    }
    return DifficultyConstantRange._(minimum, maximum);
  }

  factory DifficultyConstantRange.parse(String input) {
    final normalized = String.fromCharCodes(input.runes.map(
            (code) => code >= 0xff10 && code <= 0xff19 ? code - 0xfee0 : code))
        .replaceAll('．', '.')
        .replaceAll(RegExp(r'[‐‑‒–—−－~～〜至]'), '-')
        .trim();
    final match =
        RegExp(r'^(\d+(?:\.\d+)?|\.\d+)\s*(?:-\s*(\d+(?:\.\d+)?|\.\d+))?$')
            .firstMatch(normalized);
    if (match == null) {
      throw FormatException(appL10n.flowEnterOneValueOrACompleteRange);
    }
    final minimum = double.parse(match.group(1)!);
    final maximum = double.parse(match.group(2) ?? match.group(1)!);
    if (!minimum.isFinite ||
        !maximum.isFinite ||
        minimum <= 0 ||
        maximum <= 0) {
      throw FormatException(appL10n.flowConstantMustBeAFiniteNumberGreater);
    }
    if (minimum > maximum) {
      throw FormatException(appL10n.flowLowerBoundCannotExceedUpperBound);
    }
    return DifficultyConstantRange._(minimum, maximum);
  }

  bool get isSingle => (maximum - minimum).abs() <= kConstantEpsilon;

  /// 判断两个定数区间是否具有相同的上下限（带浮点容差）。
  bool sameRange(DifficultyConstantRange other) =>
      (minimum - other.minimum).abs() <= kConstantEpsilon &&
      (maximum - other.maximum).abs() <= kConstantEpsilon;

  bool contains(num value) =>
      value.isFinite &&
      value > 0 &&
      value >= minimum - kConstantEpsilon &&
      value <= maximum + kConstantEpsilon;

  String format() {
    String fmt(double v) =>
        (v * 10 - (v * 10).round()).abs() <= kConstantEpsilon
            ? v.toStringAsFixed(1)
            : v.toString();
    return isSingle ? fmt(minimum) : '${fmt(minimum)}-${fmt(maximum)}';
  }
}

/// 曲库中某个难度（或全部适用谱面）的动态定数边界与可选定数列表。
class ChartConstantBound {
  final int minTenths;
  final int maxTenths;
  final List<int> availableTenths;

  ChartConstantBound({
    required this.minTenths,
    required this.maxTenths,
    required List<int> availableTenths,
  }) : availableTenths = List.unmodifiable(availableTenths);

  double get min => minTenths / 10.0;
  double get max => maxTenths / 10.0;
  String get minText => formatConstantTenths(minTenths);
  String get maxText => formatConstantTenths(maxTenths);

  bool containsValue(double value) =>
      value.isFinite &&
      value >= min - kConstantEpsilon &&
      value <= max + kConstantEpsilon;

  /// 按整数部分分组展示（如 `13 -> [130, 131, ...]`），键与值均为升序。
  Map<int, List<int>> get groupedByInteger {
    final grouped = <int, List<int>>{};
    for (final tenths in availableTenths) {
      final whole = tenths ~/ 10;
      (grouped[whole] ??= <int>[]).add(tenths);
    }
    return grouped;
  }
}

/// 基于当前曲库动态统计的各难度定数范围（无任何硬编码上下限）。
class LibraryConstantStats {
  final ChartConstantBound? allCharts;
  final Map<int, ChartConstantBound> byDifficulty;

  LibraryConstantStats._({
    required this.allCharts,
    required Map<int, ChartConstantBound> byDifficulty,
  }) : byDifficulty = Map.unmodifiable(byDifficulty);

  ChartConstantBound? forDifficulty(int index) => byDifficulty[index];

  factory LibraryConstantStats.fromSongs(Iterable<Song> songs) {
    final allTenths = <int>{};
    final diffTenths = <int, Set<int>>{
      for (final index in ChartDifficulty.indices) index: <int>{},
    };
    for (final song in songs) {
      final isUtage =
          ChartDifficulty.isUtageSong(song.id, type: song.type);
      final count = song.ds.length < song.charts.length
          ? song.ds.length
          : song.charts.length;
      for (var i = 0; i < count; i++) {
        final ds = song.ds[i];
        if (!ds.isFinite || ds <= 0) continue;
        final tenths = toConstantTenths(ds);
        if (tenths <= 0) continue;
        allTenths.add(tenths);
        if (isUtage) {
          diffTenths[ChartDifficulty.utage]!.add(tenths);
        } else if (ChartDifficulty.isStandard(i)) {
          diffTenths[i]!.add(tenths);
        }
      }
    }

    ChartConstantBound? toBound(Set<int> values) {
      if (values.isEmpty) return null;
      final sorted = values.toList()..sort();
      return ChartConstantBound(
        minTenths: sorted.first,
        maxTenths: sorted.last,
        availableTenths: sorted,
      );
    }

    final map = <int, ChartConstantBound>{};
    for (final entry in diffTenths.entries) {
      final bound = toBound(entry.value);
      if (bound != null) map[entry.key] = bound;
    }
    return LibraryConstantStats._(
      allCharts: toBound(allTenths),
      byDifficulty: map,
    );
  }
}

/// 单个难度（或任意难度模式）的定数多选集合：多个独立值与区间之间采用 OR（或）逻辑。
class ConstantSelection {
  final List<DifficultyConstantRange> ranges;

  ConstantSelection._(List<DifficultyConstantRange> ranges)
      : ranges = List.unmodifiable(ranges);

  /// 统一全角数字/小数点/逗号/区间分隔符，便于解析及未完成态检测。
  static String normalizeInput(String input) =>
      String.fromCharCodes(input.runes.map(
              (code) => code >= 0xff10 && code <= 0xff19 ? code - 0xfee0 : code))
          .replaceAll('．', '.')
          .replaceAll(RegExp(r'[，、;；]'), ',')
          .replaceAll(RegExp(r'[‐‑‒–—−－~～〜至]'), '-')
          .trim();

  /// 判断用户输入是否处于编辑中途（如 `13.`、`13.7,`、`13.4-`、`13.4-1`），避免打字过程中误报最终错误。
  static bool isPotentiallyIncomplete(String input) {
    final normalized = normalizeInput(input);
    if (normalized.isEmpty) return false;
    if (normalized.endsWith('.') ||
        normalized.endsWith(',') ||
        normalized.endsWith('-')) {
      return true;
    }
    final parts = normalized.split(',');
    final last = parts.last.trim();
    final rangeParts = last.split('-');
    if (rangeParts.length == 2) {
      final left = rangeParts[0].trim();
      final right = rangeParts[1].trim();
      final leftVal = double.tryParse(left);
      final rightVal = double.tryParse(right);
      if (leftVal != null &&
          rightVal != null &&
          rightVal > 0 &&
          rightVal < leftVal &&
          right.split('.').first.length < left.split('.').first.length) {
        return true;
      }
    }
    return false;
  }

  /// 解析单个定数、逗号分隔列表或区间组合（兼容中英文逗号与空格），自动去重并仅合并真正重叠的区间。
  factory ConstantSelection.parse(String input) {
    final normalized = normalizeInput(input);
    if (normalized.isEmpty) {
      throw FormatException(appL10n.songConstantInvalidExpression);
    }
    final rawParts = normalized.split(',');
    final parsed = <DifficultyConstantRange>[];
    for (final rawPart in rawParts) {
      final part = rawPart.trim();
      if (part.isEmpty) {
        throw FormatException(appL10n.songConstantInvalidExpression);
      }
      parsed.add(DifficultyConstantRange.parse(part));
    }
    parsed.sort((a, b) {
      final byMin = a.minimum.compareTo(b.minimum);
      return byMin != 0 ? byMin : a.maximum.compareTo(b.maximum);
    });
    // 仅合并真正重叠或相等的区间，绝不把 13.7 和 13.9 合并为 13.7-13.9。
    final merged = <DifficultyConstantRange>[];
    for (final current in parsed) {
      if (merged.isEmpty) {
        merged.add(current);
        continue;
      }
      final prev = merged.last;
      if (current.minimum <= prev.maximum + kConstantEpsilon) {
        final maxVal =
            current.maximum > prev.maximum ? current.maximum : prev.maximum;
        merged[merged.length - 1] =
            DifficultyConstantRange._(prev.minimum, maxVal);
      } else {
        merged.add(current);
      }
    }
    return ConstantSelection._(merged);
  }

  bool contains(num value) => ranges.any((range) => range.contains(value));

  bool exceedsBound(ChartConstantBound bound) => ranges.any((range) =>
      range.minimum < bound.min - kConstantEpsilon ||
      range.maximum > bound.max + kConstantEpsilon);

  /// 找出给定曲库可用定数（×10）中所有被命中的项，供可视化多选面板同步选中态。
  Set<int> matchedTenths(Iterable<int> availableTenths) {
    final matched = <int>{};
    for (final tenths in availableTenths) {
      if (contains(tenths / 10.0)) matched.add(tenths);
    }
    return matched;
  }

  /// 提取输入中所有合法的定数或区间片段（自动忽略空片段及编辑中途的残缺/非法片段）。
  static List<DifficultyConstantRange> parseValidTokens(String input) {
    final normalized = normalizeInput(input);
    if (normalized.isEmpty) return const [];
    final result = <DifficultyConstantRange>[];
    for (final rawPart in normalized.split(',')) {
      final part = rawPart.trim();
      if (part.isEmpty) continue;
      try {
        result.add(DifficultyConstantRange.parse(part));
      } on FormatException {
        // 跳过编辑中途或非法的片段，避免影响快捷选项的高亮与切换。
      }
    }
    return result;
  }

  /// 判断输入中是否已包含与目标上下限一致的定数或区间项。
  static bool containsRangeToken(String input, DifficultyConstantRange target) =>
      parseValidTokens(input).any((range) => range.sameRange(target));

  /// 在逗号分隔的定数文本中切换目标区间：已存在则移除（含重复项），不存在则按原顺序追加。
  static String toggleRangeToken(String input, String tokenText) {
    final target = DifficultyConstantRange.parse(tokenText);
    final tokens = parseValidTokens(input);
    final kept = <String>[];
    var removed = false;
    for (final range in tokens) {
      if (range.sameRange(target)) {
        removed = true;
        continue;
      }
      kept.add(range.format());
    }
    if (!removed) {
      kept.add(target.format());
    }
    return kept.join(', ');
  }

  /// 格式化已选离散定数列表（如 `13.7, 13.9, 14.2`）。
  static String formatTenthsList(Iterable<int> tenths) {
    final sorted = tenths.toSet().toList()..sort();
    return sorted.map(formatConstantTenths).join(', ');
  }

  /// 生成可读的区间文本（如 `13.7, 14.0-14.3`）。
  String format() => ranges.map((range) => range.format()).join(', ');

  /// 估计所选独立项数量（供筛选胶囊决定直接展示值还是「已选 N 项」）。
  int displayCount(Iterable<int>? availableTenths) {
    if (availableTenths != null &&
        ranges.every((range) => !range.isSingle)) {
      return ranges.length;
    }
    if (ranges.every((range) => range.isSingle)) return ranges.length;
    if (availableTenths != null) {
      final matched = matchedTenths(availableTenths);
      if (matched.isNotEmpty) return matched.length;
    }
    return ranges.length;
  }
}

/// 同一首歌内，不同普通难度之间必须全部满足（AND），同一难度内部多个定数/区间为或（OR）；
/// 宴谱按实际的 0/1 等索引匹配。解析结果不可变，可直接作为一次异步搜索使用的条件快照。
class DifficultyConstantFilter {
  final Map<int, ConstantSelection> selections;
  final Map<int, DifficultyConstantRange> ranges;
  final Map<int, String> errors;
  final Map<int, String> outOfRangeWarnings;
  final Set<int> incompleteDifficulties;
  final Set<int> activeDifficulties;

  DifficultyConstantFilter._(
    this.selections,
    this.ranges,
    this.errors,
    this.outOfRangeWarnings,
    this.incompleteDifficulties,
    this.activeDifficulties,
  );

  factory DifficultyConstantFilter.fromInputs(
    Map<int, String> inputs, {
    LibraryConstantStats? stats,
  }) {
    final selections = <int, ConstantSelection>{};
    final ranges = <int, DifficultyConstantRange>{};
    final errors = <int, String>{};
    final warnings = <int, String>{};
    final incomplete = <int>{};
    final active = <int>{};
    for (final entry in inputs.entries) {
      if (entry.value.trim().isEmpty) continue;
      active.add(entry.key);
      if (!ChartDifficulty.isValid(entry.key)) {
        errors[entry.key] = appL10n.flowUnknownDifficulty;
        continue;
      }
      try {
        final selection = ConstantSelection.parse(entry.value);
        selections[entry.key] = selection;
        // 兼容旧的 single-range getter：仅单区间时直接放入 ranges。
        if (selection.ranges.length == 1) {
          ranges[entry.key] = selection.ranges.first;
        }
        final bound = stats?.forDifficulty(entry.key);
        if (bound != null && selection.exceedsBound(bound)) {
          warnings[entry.key] = appL10n.songConstantOutOfDifficultyRange(
            ChartDifficulty.labelOf(entry.key),
            bound.minText,
            bound.maxText,
          );
        }
      } on FormatException catch (error) {
        if (ConstantSelection.isPotentiallyIncomplete(entry.value)) {
          incomplete.add(entry.key);
        }
        errors[entry.key] = error.message;
      }
    }
    if (active.contains(ChartDifficulty.utage) &&
        active.any(ChartDifficulty.isStandard)) {
      errors[ChartDifficulty.utage] =
          appL10n.flowUTAGECannotBeCombinedWithNormalDifficulties;
    }
    return DifficultyConstantFilter._(
      Map.unmodifiable(selections),
      Map.unmodifiable(ranges),
      Map.unmodifiable(errors),
      Map.unmodifiable(warnings),
      Set.unmodifiable(incomplete),
      Set.unmodifiable(active),
    );
  }

  bool get hasInput => activeDifficulties.isNotEmpty;
  bool get isValid => errors.isEmpty;
  bool get hasStandardInput =>
      activeDifficulties.any(ChartDifficulty.isStandard);
  bool get hasUtageInput => activeDifficulties.contains(ChartDifficulty.utage);

  bool matches(List<num> constants,
      {required int chartCount, required bool isUtage}) {
    if (!isValid) return false;
    if (!hasInput) return true;
    if (hasUtageInput) {
      return isUtage &&
          matchingChartIndices(constants, chartCount: chartCount, isUtage: true)
              .isNotEmpty;
    }
    if (isUtage) return false;
    return selections.entries.every((entry) =>
        entry.key < chartCount &&
        entry.key < constants.length &&
        entry.value.contains(constants[entry.key]));
  }

  /// 仅返回实际存在且命中集合的谱面，用于结果中的匹配说明。
  Iterable<int> matchingChartIndices(List<num> constants,
      {required int chartCount, required bool isUtage}) sync* {
    if (!isValid || !hasInput || isUtage != hasUtageInput) return;
    if (isUtage) {
      final selection = selections[ChartDifficulty.utage]!;
      for (var i = 0; i < constants.length && i < chartCount; i++) {
        if (selection.contains(constants[i])) yield i;
      }
    } else {
      for (final entry in selections.entries) {
        if (entry.key < constants.length &&
            entry.key < chartCount &&
            entry.value.contains(constants[entry.key])) yield entry.key;
      }
    }
  }
}
