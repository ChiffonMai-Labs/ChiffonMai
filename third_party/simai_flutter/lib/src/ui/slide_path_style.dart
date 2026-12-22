/// 多段连接滑条（如 `2<1<8<7<6>5>4>3>2`、`1-4q7`）的箭头排布风格。
///
/// 仅影响滑条箭头视觉渲染，整条连接滑星的星头、移动星星、消除与游玩判定仍视为同一条星星。
enum SimaiSlidePathStyle {
  /// 经典（FESTiVAL 官机）：每段独立排布箭头并在衔接键位处留空缺口。
  classic('经典 (FESTiVAL)', '经典'),

  /// 衔接补全：每段独立排布，并在两段相交的衔接键位处补一颗箭头。
  medium('衔接补全', '补全'),

  /// 连续均匀：整条连接链合并为一条连续路径等距排布箭头。
  perfect('连续均匀', '均匀');

  const SimaiSlidePathStyle(this.label, this.shortLabel);

  final String label;
  final String shortLabel;

  static SimaiSlidePathStyle fromJson(Object? raw) {
    if (raw is String) {
      for (final value in values) {
        if (value.name == raw) return value;
      }
    } else if (raw is int && raw >= 0 && raw < values.length) {
      return values[raw];
    }
    return SimaiSlidePathStyle.classic;
  }
}
