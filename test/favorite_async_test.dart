import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/entity/Favorite/FavoriteFolder.dart';
import 'package:my_first_flutter_app/service/Favorite/FavoriteFolderService.dart';
import 'package:my_first_flutter_app/utils/FavoriteFeaturesNotifier.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

const _foldersKey = 'flutter.favorite_folders_data';

class _ControlledPreferences extends InMemorySharedPreferencesStore {
  _ControlledPreferences() : super.withData({});

  final writes = <String>[];
  Completer<void>? started;
  Completer<bool>? response;

  @override
  Future<bool> setValue(String type, String key, Object value) async {
    writes.add(key);
    final gate = response;
    if (gate != null) {
      response = null;
      started!.complete();
      if (!await gate.future) return false;
    }
    return super.setValue(type, key, value);
  }
}

FavoriteChart _chart(String id) => FavoriteChart(
    songId: id, levelIndex: 3, songTitle: id, level: '13', ds: 13);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final service = FavoriteFolderService();
  late _ControlledPreferences prefs;

  setUp(() async {
    await service.waitForWrites();
    SharedPreferences.setMockInitialValues({});
    prefs = _ControlledPreferences();
    SharedPreferencesStorePlatform.instance = prefs;
    service.invalidateCache();
    await FavoriteFeaturesNotifier.load();
  });

  test('新建并收藏在写盘前发布心形状态，只持久化一次', () async {
    final chart = _chart('1');
    final observed = Completer<List<String>>();
    void onChange() async {
      observed
          .complete(await service.findFoldersContainingChart(chart.uniqueKey));
    }

    service.revision.addListener(onChange);
    addTearDown(() => service.revision.removeListener(onChange));
    prefs.started = Completer<void>();
    final gate = prefs.response = Completer<bool>();
    final save = service.createFolder('测试', initialChart: chart);
    final ids = await observed.future;
    expect(ids, hasLength(1));
    await prefs.started!.future;
    expect((await prefs.getAll()).containsKey(_foldersKey), isFalse);
    gate.complete(true);
    expect((await save).id, ids.single);
    expect(prefs.writes, [_foldersKey]);
  });

  test('写入返回 false 会撤回收藏，后续写入仍可执行', () async {
    final folder = await service.createFolder('测试');
    final chart = _chart('2');
    prefs.started = Completer<void>();
    final gate = prefs.response = Completer<bool>();
    final save = service.addChartToFolder(folder.id, chart);
    final failed = expectLater(save, throwsStateError);
    await prefs.started!.future;
    expect(
        await service.findFoldersContainingChart(chart.uniqueKey), [folder.id]);
    gate.complete(false);
    await failed;
    expect(await service.findFoldersContainingChart(chart.uniqueKey), isEmpty);
    expect(await service.addChartToFolder(folder.id, chart), isTrue);
    expect(
        await service.findFoldersContainingChart(chart.uniqueKey), [folder.id]);
  });

  test('旧的排序只重排仍存在的谱面，最新排序方式依次写入', () async {
    final old = [_chart('1'), _chart('2'), _chart('3')];
    final newChart = _chart('4');
    final folder = await service.createFolder('测试', initialChart: old.first);
    for (final chart in old.skip(1)) {
      await service.addChartToFolder(folder.id, chart);
    }
    await service.removeChartFromFolder(folder.id, old.first.uniqueKey);
    await service.addChartToFolder(folder.id, newChart);
    prefs.started = Completer<void>();
    final gate = prefs.response = Completer<bool>();
    final custom = service.setFolderSortOption(
      folder.id,
      FavoriteSortOption.custom,
      chartKeys: old.reversed.map((chart) => chart.uniqueKey).toList(),
    );
    await prefs.started!.future;
    final latest =
        service.setFolderSortOption(folder.id, FavoriteSortOption.byTitle);
    gate.complete(true);
    await Future.wait([custom, latest]);
    final saved =
        jsonDecode((await prefs.getAll())[_foldersKey] as String) as List;
    final result =
        FavoriteFolder.fromJson(saved.single as Map<String, dynamic>);
    expect(result.charts.map((chart) => chart.songId), ['3', '2', '4']);
    expect(result.sortOption, FavoriteSortOption.byTitle);
  });

  test('覆盖导入失败保留旧收藏夹，并且不会通知导入成功', () async {
    final original = await service.createFolder('旧收藏夹');
    final revision = service.imports.value;
    prefs.started = Completer<void>();
    final gate = prefs.response = Completer<bool>();
    final incoming = [FavoriteFolder(name: '新收藏夹')];
    final restore = service.importFolders(incoming, replaceAll: true);
    final failed = expectLater(restore, throwsStateError);
    await prefs.started!.future;
    gate.complete(false);
    await failed;
    expect((await service.getFolders()).single.id, original.id);
    expect(service.imports.value, revision);
    await service.importFolders(incoming, replaceAll: true);
    expect((await service.getFolders()).single.name, '新收藏夹');
    expect(service.imports.value, revision + 1);
  });

  test('功能星标即时更新，写盘失败后恢复', () async {
    prefs.started = Completer<void>();
    final gate = prefs.response = Completer<bool>();
    final save = FavoriteFeaturesNotifier.toggle('测试功能');
    expect(FavoriteFeaturesNotifier.titles, {'测试功能'});
    await prefs.started!.future;
    gate.complete(false);
    expect(await save, isFalse);
    expect(FavoriteFeaturesNotifier.titles, isEmpty);
    expect(prefs.writes, ['flutter.${CacheKeyConstant.favoriteFeatures}']);
  });
}
