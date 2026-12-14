import 'dart:async';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_first_flutter_app/utils/LargeCacheStore.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UserPlayDataManager.dart';
import 'package:my_first_flutter_app/constant/CacheKeyConstant.dart';

class _SlowFile implements File {
  final File f;
  final Completer<void> started, finish;
  _SlowFile(this.f, this.started, this.finish);
  @override
  Future<bool> exists() => f.exists();
  @override
  Future<String> readAsString({Object? encoding}) async {
    final value = await f.readAsString();
    started.complete();
    await finish.future;
    return value;
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() => UserPlayDataManager().invalidateCache());
  test('切换账号后不复用旧读取，旧请求也不能返回已失效的成绩', () async {
    final tmp = Directory.systemTemp.createTempSync('review_pending_');
    try {
      LargeCacheStore.debugDirectoryOverride = tmp.path;
      SharedPreferences.setMockInitialValues({});
      const key = CacheKeyConstant.userPlayData;
      await LargeCacheStore.writeString(key, '{"rating":11111,"records":[]}');
      final m = UserPlayDataManager();
      final file = tmp.listSync().whereType<File>().single;
      final start = Completer<void>(), resume = Completer<void>();
      final a = IOOverrides.runZoned(() => m.getCachedUserPlayData(),
          createFile: (p) => _SlowFile(file, start, resume));
      await start.future;
      await LargeCacheStore.remove(key);
      await LargeCacheStore.writeString(key, '{"rating":22222,"records":[]}');
      final b = m.getCachedUserPlayData();
      resume.complete();
      expect(await a, isNull);
      expect((await b)?['rating'], 22222);
    } finally {
      LargeCacheStore.debugDirectoryOverride = null;
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    }
  });

  test('覆盖恢复后不再返回内存中的旧账号成绩', () async {
    final tmp = Directory.systemTemp.createTempSync('chiffon_review');
    try {
      LargeCacheStore.debugDirectoryOverride = tmp.path;
      SharedPreferences.setMockInitialValues({});
      const key = CacheKeyConstant.userPlayData;
      await LargeCacheStore.writeString(key, '{"rating":15000,"records":[]}');
      final m = UserPlayDataManager();
      expect((await m.getCachedUserPlayData())?['rating'], 15000);
      await (await SharedPreferences.getInstance()).clear();
      await LargeCacheStore.clearAllManaged();
      expect(await LargeCacheStore.readString(key), isNull);
      expect(await m.getCachedUserPlayData(), isNull);
    } finally {
      LargeCacheStore.debugDirectoryOverride = null;
      if (tmp.existsSync()) tmp.deleteSync(recursive: true);
    }
  });
  test('目录不可用时保留持久化数据，目录恢复后迁移并覆盖旧文件', () async {
    const key = CacheKeyConstant.userPlayData;
    SharedPreferences.setMockInitialValues({});
    final tmp = Directory.systemTemp.createTempSync();
    addTearDown(() {
      LargeCacheStore.debugDirectoryOverride = null;
      tmp.deleteSync(recursive: true);
    });
    LargeCacheStore.debugDirectoryOverride = tmp.path;
    await LargeCacheStore.writeString(key, 'old');
    LargeCacheStore.debugDirectoryOverride = null;
    await LargeCacheStore.writeString(key, 'new');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(key), 'new');
    LargeCacheStore.debugDirectoryOverride = tmp.path;
    expect(await LargeCacheStore.readString(key), 'new');
    expect(prefs.containsKey(key), isFalse);
    expect(await LargeCacheStore.readString(key), 'new');
  });
  test('目录恢复后不会重新读出已删除的账号成绩', () async {
    const key = CacheKeyConstant.userPlayData;
    SharedPreferences.setMockInitialValues({});
    final tmp = Directory.systemTemp.createTempSync();
    addTearDown(() {
      LargeCacheStore.debugDirectoryOverride = null;
      tmp.deleteSync(recursive: true);
    });
    for (final clear in [false, true]) {
      LargeCacheStore.debugDirectoryOverride = tmp.path;
      await LargeCacheStore.writeString(key, 'old');
      LargeCacheStore.debugDirectoryOverride = null;
      if (clear) {
        await LargeCacheStore.clearAllManaged();
      } else {
        await LargeCacheStore.remove(key);
      }
      LargeCacheStore.debugDirectoryOverride = tmp.path;
      expect(await LargeCacheStore.hasNonEmpty(key), isFalse);
      expect(await LargeCacheStore.readString(key), isNull);
    }
  });
}
