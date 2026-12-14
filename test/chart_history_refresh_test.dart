import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_first_flutter_app/manager/Song/ChartConstantHistoryManager.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Paths extends PathProviderPlatform {
  final String path;
  _Paths(this.path);
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  late DateTime now;
  late ChartConstantHistoryManager manager;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp();
    final original = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _Paths(dir.path);
    now = DateTime.now();
    manager = ChartConstantHistoryManager.forTesting(() => now);
    addTearDown(() async {
      ApiClient.debugClient = null;
      PathProviderPlatform.instance = original;
      await dir.delete(recursive: true);
    });
  });
  test('聚合历史先返回本地数据，后台更新后通知当前页面', () async {
    final file = File('${dir.path}/chart_constant_history_v1.json');
    await file.writeAsString('{"updatedAt":"old"}');
    now = now.add(const Duration(hours: 7));
    final response = Completer<http.Response>();
    ApiClient.debugClient = MockClient((_) => response.future);
    final changed = Completer<String>();
    manager.catalogRevision
        .addListener(() => changed.complete(manager.cachedUnified!.updatedAt));
    expect((await manager.loadUnified())?.updatedAt, 'old');
    response.complete(http.Response('{"updatedAt":"new"}', 200));
    expect(await changed.future.timeout(const Duration(seconds: 5)), 'new');
    expect((await manager.loadUnified())?.updatedAt, 'new');
    final meta = File('${dir.path}/chart_constant_history_v1_meta.json');
    for (int i = 0; i < 100 && !await meta.exists(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(await meta.exists(), isTrue);
  });
  test('国服内存缓存沿用磁盘文件的剩余有效期', () async {
    final file = File('${dir.path}/chart_constant_history_cn_v1.json');
    await file.writeAsString('{"updatedAt":"old"}');
    now = (await file.lastModified()).add(const Duration(hours: 23));
    expect((await manager.loadCnFallback())?.updatedAt, 'old');
    expect(manager.cachedCnFallback, isNotNull);
    now = now.add(const Duration(hours: 1));
    expect(manager.cachedCnFallback, isNull);
    await file.writeAsString('{"updatedAt":"new"}');
    await file.setLastModified(now);
    expect((await manager.loadCnFallback())?.updatedAt, 'new');
  });
}
