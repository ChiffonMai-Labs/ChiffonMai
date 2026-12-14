/// 谱面预览、游玩与视频导出时的音符视觉样式（按官机顺序排列，首项为默认）：
/// - [simple]：简洁（シンプル，官方 `_00` 贴图，默认项）
/// - [arcade]：经典（クラシック，官方 `_01` 贴图）
/// - [bear]：迪拉熊（でらっくま，官方 `_02` TAP 贴图）
/// - [bar]：条状（バー，官方 `_03` 横向条状 TAP 贴图）
/// - [tapKun]：Tap君（タップくん，官方 `_04` TAP 贴图）
enum SimaiNoteStyle {
  simple('简洁', '简洁'),
  arcade('经典', '经典'),
  bear('迪拉熊', '迪拉熊'),
  bar('条状', '条状'),
  tapKun('Tap君', 'Tap君');

  const SimaiNoteStyle(this.label, this.shortLabel);

  /// 界面下拉选择器展示的完整中文名称。
  final String label;

  /// 分段按钮等紧凑控件使用的短名称。
  final String shortLabel;

  /// 是否启用精细视觉特效（现全部官方贴图样式均启用）。
  bool get usesEnhancedVisuals => true;

  /// TAP 可选样式列表。
  static const List<SimaiNoteStyle> tapValues = values;

  /// HOLD 可选样式列表（仅简洁、经典）。
  static const List<SimaiNoteStyle> holdValues = <SimaiNoteStyle>[
    SimaiNoteStyle.simple,
    SimaiNoteStyle.arcade,
  ];

  /// SLIDE 头部 TAP / 滑星可选样式列表（仅简洁、经典）。
  static const List<SimaiNoteStyle> slideValues = <SimaiNoteStyle>[
    SimaiNoteStyle.simple,
    SimaiNoteStyle.arcade,
  ];

  /// 将样式规范化为 HOLD 允许的取值（非简洁/经典时回退至 [fallback]）。
  static SimaiNoteStyle normalizeForHold(
    SimaiNoteStyle style, {
    SimaiNoteStyle fallback = SimaiNoteStyle.simple,
  }) {
    if (style == SimaiNoteStyle.simple || style == SimaiNoteStyle.arcade) {
      return style;
    }
    return (fallback == SimaiNoteStyle.simple ||
            fallback == SimaiNoteStyle.arcade)
        ? fallback
        : SimaiNoteStyle.simple;
  }

  /// 将样式规范化为 SLIDE 头部 TAP 允许的取值（非简洁/经典时回退至 [fallback]）。
  static SimaiNoteStyle normalizeForSlide(
    SimaiNoteStyle style, {
    SimaiNoteStyle fallback = SimaiNoteStyle.simple,
  }) =>
      normalizeForHold(style, fallback: fallback);

  /// 解析 HOLD 样式名称，未知或不支持的取值回退至 [fallback]。
  static SimaiNoteStyle fromHoldName(
    Object? raw, {
    SimaiNoteStyle fallback = SimaiNoteStyle.simple,
  }) {
    final safeFallback = normalizeForHold(fallback);
    if (raw == null) return safeFallback;
    return normalizeForHold(
      fromName(raw, fallback: safeFallback),
      fallback: safeFallback,
    );
  }

  /// 解析 SLIDE 头部 TAP 样式名称，未知或不支持的取值回退至 [fallback]。
  static SimaiNoteStyle fromSlideName(
    Object? raw, {
    SimaiNoteStyle fallback = SimaiNoteStyle.simple,
  }) {
    final safeFallback = normalizeForSlide(fallback);
    if (raw == null) return safeFallback;
    return normalizeForSlide(
      fromName(raw, fallback: safeFallback),
      fallback: safeFallback,
    );
  }

  /// 解析枚举名称，兼容历史 `'classic'` 映射到 [arcade]，未知或缺失值默认回退至 [fallback]。
  static SimaiNoteStyle fromName(
    Object? raw, {
    SimaiNoteStyle fallback = SimaiNoteStyle.simple,
  }) {
    if (raw is SimaiNoteStyle) return raw;
    if (raw is String) {
      if (raw == 'classic') return SimaiNoteStyle.arcade;
      for (final value in values) {
        if (value.name == raw) return value;
      }
    } else if (raw is int && raw >= 0 && raw < values.length) {
      return values[raw];
    }
    return fallback;
  }
}
