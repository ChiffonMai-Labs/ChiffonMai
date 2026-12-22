// 把偏好里的大缓存（DXRating 标签、随身听曲库、AWMC 单谱标签）迁到独立文件的回归测试：
// 迁移成功、迁移中断后旧数据仍可读、文件读失败不被清空、备份往返。
import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:my_first_flutter_app/constant/CacheKeyConstant.dart';
import 'package:my_first_flutter_app/manager/DXRating/MaiTagsManager.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcChartTagService.dart';
import 'package:my_first_flutter_app/service/Backup/DataBackupService.dart';
import 'package:my_first_flutter_app/service/Portable/PortableSongLibrary.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:my_first_flutter_app/utils/LargeCacheStore.dart';

class _Paths extends PathProviderPlatform {
  _Paths(this.root);
  final String root;
  @override
  Future<String> getApplicationDocumentsPath() async => '$root/documents';
  @override
  Future<String> getApplicationSupportPath() async => '$root/support';
}

const _portableKey =
    '${CacheKeyConstant.portableSongLibraryPrefix}${PortableSongLibrary.cacheVersion}';
const _chart = '8:standard:5';
const _legacyChartKey = '${AwmcChartTagService.cachePrefix}$_chart';

final _portableJson = jsonEncode({
  'version': 1,
  'songs': [
    {'lxnsId': 8, 'divingFishId': '8', 'audioId': 8, 'title': 'True Love Song'}
  ],
});

final _tagsJson = jsonEncode({
  'tags': [
    {
      'id': 3,
      'localized_name': {'en': 's', 'ja': '回転', 'ko': 'k', 'zh-Hans': '转圈'},
      'localized_description': {'en': 'a\nb', 'ja': '', 'ko': '', 'zh-Hans': ''},
      'group_id': 1,
    }
  ],
  'tagGroups': [],
  'tagSongs': [],
});

String _chartRaw(String label, {int ageDays = 0}) => jsonEncode({
      'savedAt': DateTime.now().millisecondsSinceEpoch -
          Duration(days: ageDays).inMilliseconds,
      'tags': {
        'radarTags': [
          {'label': label, 'score': 60}
        ],
        // 换行与制表符必须能原样往返，它们也是合集文件的分隔符。
        'note': '第一行\n第二行\t完',
      },
    });

Set<String> _labels(Map<String, List<Map<String, String>>>? groups) => {
      for (final items in groups!.values)
        for (final item in items) item['name']!
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late PathProviderPlatform originalPaths;
  var requests = 0;

  Directory cacheDir() => Directory('${root.path}/support/large_cache');
  File bundleFile() => File(
      '${cacheDir().path}/${CacheKeyConstant.awmcChartTagsBundle}.cache');

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('chiffonmai_prefs_migrate_');
    originalPaths = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _Paths(root.path);
    requests = 0;
    // 默认断网，确保读到的内容来自本地。
    ApiClient.debugClient = MockClient((_) async {
      requests++;
      return http.Response('{}', 500);
    });
    AwmcChartTagService.debugResetChartCache();
    MaiTagsManager().resetForTesting();
  });

  tearDown(() async {
    ApiClient.debugClient = null;
    AwmcChartTagService.debugResetChartCache();
    MaiTagsManager().resetForTesting();
    await PortableSongLibrary().clearCache();
    PathProviderPlatform.instance = originalPaths;
    await root.delete(recursive: true);
  });

  /// 让迁移写文件必然失败：缓存目录的位置被一个普通文件占住。
  Future<void> blockCacheDir() async {
    await Directory('${root.path}/support').create(recursive: true);
    await File(cacheDir().path).writeAsString('占位');
  }

  test('旧偏好中的三类缓存迁到文件后内容不变，旧键被删除', () async {
    SharedPreferences.setMockInitialValues({
      CacheKeyConstant.maiTagsCache: _tagsJson,
      CacheKeyConstant.maiTagsCacheTimestamp:
          DateTime.now().millisecondsSinceEpoch,
      _portableKey: _portableJson,
      _legacyChartKey: _chartRaw('转圈'),
      '${AwmcChartTagService.cachePrefix}100:dx:6': _chartRaw('纵连'),
      '${AwmcChartTagService.cachePrefix}bad': '不是 JSON',
    });
    final prefs = await SharedPreferences.getInstance();

    expect(await MaiTagsManager().hasCachedData(), isTrue);
    expect((await MaiTagsManager().getServerTags())?.tags.single.id, 3);
    expect((await PortableSongLibrary().load()).single.title, 'True Love Song');
    expect(_labels(await AwmcChartTagService.load(_chart)), {'转圈'});
    await pumpEventQueue();

    expect(prefs.getKeys(), {CacheKeyConstant.maiTagsCacheTimestamp});
    expect(await LargeCacheStore.readString(CacheKeyConstant.maiTagsCache),
        _tagsJson);
    expect(await LargeCacheStore.readString(_portableKey), _portableJson);

    // 相当于重启：只剩文件，仍能读到全部谱面。
    AwmcChartTagService.debugResetChartCache();
    expect(_labels(await AwmcChartTagService.load('100:dx:6')), {'纵连'});
    expect(requests, 0);
  });

  test('迁移写文件失败时旧键保留且仍可读，恢复后再完成迁移', () async {
    SharedPreferences.setMockInitialValues({
      CacheKeyConstant.maiTagsCache: _tagsJson,
      CacheKeyConstant.maiTagsCacheTimestamp:
          DateTime.now().millisecondsSinceEpoch,
      _portableKey: _portableJson,
      _legacyChartKey: _chartRaw('转圈'),
    });
    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getKeys();
    await blockCacheDir();

    expect((await MaiTagsManager().getServerTags())?.tags.single.id, 3);
    expect((await PortableSongLibrary().load()).single.title, 'True Love Song');
    expect(_labels(await AwmcChartTagService.load(_chart)), {'转圈'});
    await pumpEventQueue();
    expect(prefs.getKeys(), before);

    await File(cacheDir().path).delete();
    AwmcChartTagService.debugResetChartCache();
    expect(_labels(await AwmcChartTagService.load(_chart)), {'转圈'});
    expect(await LargeCacheStore.readString(CacheKeyConstant.maiTagsCache),
        _tagsJson);
    await pumpEventQueue();
    expect(prefs.containsKey(_legacyChartKey), isFalse);
    expect(prefs.containsKey(CacheKeyConstant.maiTagsCache), isFalse);
  });

  test('旧键只删了一部分时重新合并，不让旧值盖掉文件里更新的内容', () async {
    SharedPreferences.setMockInitialValues({});
    await LargeCacheStore.writeString(CacheKeyConstant.awmcChartTagsBundle,
        '$_chart\t${_chartRaw('新标签')}');
    SharedPreferences.setMockInitialValues({
      _legacyChartKey: _chartRaw('旧标签', ageDays: 3),
      '${AwmcChartTagService.cachePrefix}100:dx:6': _chartRaw('纵连'),
    });
    expect(_labels(await AwmcChartTagService.load(_chart)), {'新标签'});
    expect(_labels(await AwmcChartTagService.load('100:dx:6')), {'纵连'});
  });

  test('并发写入的谱面全部落盘，重启后不再请求', () async {
    SharedPreferences.setMockInitialValues({});
    ApiClient.debugClient = MockClient((request) async {
      requests++;
      final key = request.url.pathSegments[3];
      return http.Response.bytes(
          utf8.encode(jsonEncode({
            'tags': {
              'radarTags': [
                {'label': '标签$key', 'score': 1}
              ]
            }
          })),
          200);
    });
    final keys = [for (var i = 1; i <= 12; i++) '$i:standard:5'];
    expect(await AwmcChartTagService.prefetchMissing(keys), 12);
    AwmcChartTagService.debugResetChartCache();
    for (final key in keys) {
      expect(_labels(await AwmcChartTagService.load(key)), {'标签$key'});
    }
    expect(requests, 12);
    expect((await SharedPreferences.getInstance()).getKeys(), isEmpty);
  });

  test('合集文件读不出时，后续保存不会覆盖原文件', () async {
    SharedPreferences.setMockInitialValues({});
    await cacheDir().create(recursive: true);
    // 非法 UTF-8，读取必定抛错。
    const broken = [0xff, 0xfe, 0xff];
    await bundleFile().writeAsBytes(broken);
    ApiClient.debugClient = MockClient((_) async => http.Response(
        jsonEncode({
          'tags': {
            'radarTags': [
              {'label': 'x', 'score': 1}
            ]
          }
        }),
        200));
    expect(_labels(await AwmcChartTagService.load(_chart)), {'x'});
    expect(await bundleFile().readAsBytes(), broken);
  });

  test('备份不含这些缓存；旧备份带有它们时仍可导入用户数据', () async {
    final exportRoot = '${root.path}/export';
    SharedPreferences.setMockInitialValues({
      'export_custom_root': exportRoot,
      'chart_notes_data': '[]',
      CacheKeyConstant.maiTagsCache: _tagsJson,
      _portableKey: _portableJson,
      _legacyChartKey: _chartRaw('转圈'),
    });
    final path = await DataBackupService().exportToFile();
    final backup =
        jsonDecode(await File(path!).readAsString()) as Map<String, dynamic>;
    final data = backup['data'] as Map<String, dynamic>;
    expect(data.keys, containsAll(['chart_notes_data', 'export_custom_root']));
    expect(
        data.keys.where((k) =>
            LargeCacheStore.isManagedKey(k) ||
            k.startsWith(AwmcChartTagService.cachePrefix)),
        isEmpty);

    // 旧版本导出的备份会带上随身听曲库。
    data[_portableKey] = {'type': 'String', 'value': '过期内容'};
    await LargeCacheStore.writeString(_portableKey, _portableJson);
    await DataBackupService().restoreBackup(backup);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('chart_notes_data'), '[]');
    expect(prefs.containsKey(_portableKey), isFalse);
    expect(await LargeCacheStore.readString(_portableKey), isNull);
  });
}
