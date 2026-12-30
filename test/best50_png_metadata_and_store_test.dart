import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:my_first_flutter_app/service/Best50/Best50SnapshotStore.dart';
import 'package:my_first_flutter_app/service/Best50/Best50PngMetadata.dart';

class _Paths extends PathProviderPlatform {
  final Directory root;
  _Paths(this.root);
  @override
  Future<String> getApplicationSupportPath() async => root.path;
}

Uint8List png() => base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=');

Map<String, dynamic> payload(int rating) =>
    Best50PngMetadata.buildCompactPayload(
        rating: rating,
        sdSongs: [
          {'type': 'SD', 'song_id': 1, 'title': '测试', 'fc': null, 'extra': true}
        ],
        dxSongs: [],
        date: '2026-12-30 12:00',
        timestamp: 123);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  final original = PathProviderPlatform.instance;
  setUp(() async {
    root = await Directory.systemTemp.createTemp();
    PathProviderPlatform.instance = _Paths(root);
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(() async {
    PathProviderPlatform.instance = original;
    await root.delete(recursive: true);
  });

  test('PNG 快照往返，替换旧块并保留图片', () async {
    final raw = png();
    final first = Best50PngMetadata.embed(raw, payload(1));
    expect(Best50PngMetadata.extract(first), payload(1));
    final second = Best50PngMetadata.embed(first, payload(2));
    expect(second, Best50PngMetadata.embed(raw, payload(2)));
    expect(Best50PngMetadata.extract(second), payload(2));
    expect(payload(1)['charts']['sd'].single,
        {'song_id': 1, 'title': '测试', 'type': 'ST'});
    final file = await File('${root.path}/test.png').writeAsBytes(second);
    expect(await Best50SnapshotStore.inspectImageFile(file), payload(2));
  });
  test('普通图片、截断、校验失败与超限安全降级', () {
    final raw = png();
    expect(Best50PngMetadata.extract(raw), isNull);
    expect(Best50PngMetadata.extract(Uint8List.fromList([255, 216, 255, 217])),
        isNull);
    final bytes = Best50PngMetadata.embed(raw, payload(3));
    expect(
        Best50PngMetadata.extract(bytes.sublist(0, bytes.length - 1)), isNull);
    bytes.last ^= 1;
    expect(Best50PngMetadata.extract(bytes), isNull);
    expect(Best50PngMetadata.embed(bytes, payload(1)), same(bytes));
    expect(Best50PngMetadata.embed(raw, payload(1)..['note'] = 'a' * 524288),
        same(raw));
  });
  const account = 'lx__123';
  Future<List<Map<String, dynamic>>> save(int rating) =>
      Best50SnapshotStore.saveStructured(account,
          rating: rating, sdSongs: [], dxSongs: []);
  test('保留旧记录顺序，结构化保存和 JSON 导入导出', () async {
    final old = payload(100)..remove('v');
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('b50_snapshots_$account', jsonEncode([old]));
    final rows = await save(200);
    expect(rows.last, old);
    expect(rows.first['kind'], 'structured');
    final text = Best50SnapshotStore.exportToJson(rows.first);
    expect(jsonDecode(text), rows.first);
    for (final value in [
      text,
      jsonEncode({'data': rows.first}),
      jsonEncode({'snapshot': rows.first})
    ]) {
      expect((await Best50SnapshotStore.importFromJson(account, value)).first,
          rows.first);
    }
    await expectLater(Best50SnapshotStore.importFromJson(account, '{}'),
        throwsFormatException);
    expect((await Best50SnapshotStore.deleteAt(account, -1)).length, 5);
  });
  test('图片副本删除与第 31 条淘汰，原图保留', () async {
    final file = await File('${root.path}/original.png').writeAsBytes(png());
    Future<File> archive() async {
      final rows = await Best50SnapshotStore.saveImageArchive(account,
          sourceFile: file, date: '2026-12-30');
      expect(Best50SnapshotStore.isImageArchive(rows.first), isTrue);
      return File(rows.first['imagePath']);
    }

    final copy = await archive();
    expect(await copy.readAsBytes(), png());
    await Best50SnapshotStore.deleteAt(account, 0);
    expect(await copy.exists(), isFalse);
    final oldest = await archive();
    for (var i = 1; i <= 30; i++) {
      await save(i);
    }
    final rows = await Best50SnapshotStore.load(account);
    expect(rows.length, 30);
    expect(rows.first['rating'], 30);
    expect(await oldest.exists(), isFalse);
    expect(await file.exists(), isTrue);
  });
}
