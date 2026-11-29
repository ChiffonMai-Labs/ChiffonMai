// 成绩录入的合法值校验（达成率 / DX / Rating / B35 / B15）。
//
// 规则本体在 `lib/utils/ScoreInputValidator.dart`，录入校验统一只使用计算出的
// 实际/理论上限，不再设置额外的预设兜底硬上限。
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/utils/ScoreInputValidator.dart';

void main() {
  group('数值输入校验', () {
    test('还没填：不算错，由调用方决定要不要提示"请输入"', () {
      final empty = checkNumberInput('   ');
      expect(empty.value, isNull);
      expect(empty.error, isNull);
    });

    test('非数字 / 非有限数 / 负数 / 0', () {
      expect(checkNumberInput('abc').error, '请输入数字');
      expect(checkNumberInput('12a').error, '请输入数字');
      expect(checkNumberInput('Infinity').error, '请输入数字');
      expect(checkNumberInput('-1').error, '不能为负数');
      expect(checkNumberInput('0').error, '必须大于 0');
      expect(checkNumberInput('0', allowZero: true).error, isNull,
          reason: 'B35 / B15 / DX 允许为 0');
    });

    test('语义上限：按计算出的上限校验；上限未知（0 或 null）时不设预设上限', () {
      final over = checkNumberInput('101.5', limit: 101, limitLabel: '谱面上限');
      expect(over.error, '不得超过 101（谱面上限）');
      expect(over.value, isNull);

      expect(
        checkNumberInput('101', limit: 101, limitLabel: '谱面上限').error,
        isNull,
        reason: '正好等于上限是合法的',
      );

      expect(checkNumberInput('10000', limit: 0).error, isNull,
          reason: '拿不到上限时不设人工预设上限，不能把人挡在录入外面');
      expect(checkNumberInput('12345').error, isNull,
          reason: '未提供上限时仅校验基础数值合法性');
    });

    test('达成率上限：普通曲 101%，宴会场按子谱数', () {
      expect(maxAchievementFor(isUtage: false, chartCount: 4), 101.0);
      expect(maxAchievementFor(isUtage: false, chartCount: 0), 101.0);
      expect(maxAchievementFor(isUtage: true, chartCount: 2), 202.0);
      expect(maxAchievementFor(isUtage: true, chartCount: 1), 101.0);
      expect(maxAchievementFor(isUtage: true, chartCount: 0), 101.0);
    });

    test('上限说明是"信息"，与拒绝输入的 errorText 不是同一句话', () {
      expect(limitHelperText(17000, '当前理论 Rating'), '上限 17000（当前理论 Rating）');
      expect(limitHelperText(0, '当前理论 Rating'), isNull);
      expect(formatLimit(101.0), '101');
      expect(formatLimit(999.9999), '999.9999');
      expect(formatLimit(3375), '3375');
    });
  });
}
