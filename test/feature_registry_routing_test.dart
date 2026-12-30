import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/utils/FeatureRegistry.dart';

void main() {
  test('所有目录功能均可解析为唯一且双向一致的 FeatureId', () {
    for (final loggedIn in const [false, true]) {
      final categories = FeatureRegistry.allCategories(loggedIn);
      final seenIds = <FeatureId>{};
      for (final category in categories) {
        for (final item in category.items) {
          final id = FeatureRegistry.idForTitle(item.title);
          expect(id, isNotNull, reason: '未映射 FeatureId: ${item.title}');
          expect(
            seenIds.add(id!),
            isTrue,
            reason: '重复映射 FeatureId($id): ${item.title}',
          );
          expect(FeatureRegistry.titleForId(id), item.title);
          expect(
            FeatureRegistry.itemForId(id, isDivingFishLoggedIn: loggedIn)?.title,
            item.title,
          );
        }
      }
    }
  });

  test('全部 FeatureId 均在 titlesById 中注册并支持历史别名解析', () {
    for (final id in FeatureId.values) {
      final title = FeatureRegistry.titleForId(id);
      expect(title, isNotEmpty, reason: '空的规范标题: $id');
      expect(FeatureRegistry.idForTitle(title), id);
    }

    expect(FeatureRegistry.idForTitle('AWMC 机台查询'), FeatureId.awmcCabinet);
    expect(FeatureRegistry.idForTitle('发现新版本'), FeatureId.checkUpdate);
    expect(FeatureRegistry.idForTitle('登录水鱼'), FeatureId.divingFishLogin);
    expect(FeatureRegistry.idForTitle('登出水鱼账号'), FeatureId.divingFishLogout);
    expect(FeatureRegistry.idForTitle('登出账号'), FeatureId.divingFishLogout);
    expect(FeatureRegistry.idForTitle('刷新数据'), FeatureId.refreshData);
    expect(FeatureRegistry.idForTitle('主题与背景'), FeatureId.settings);
    expect(FeatureRegistry.idForTitle('不存在的功能'), isNull);
  });
}
