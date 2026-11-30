import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/service/ChartPlay/ChartPlayCustomAssetsService.dart';
import 'package:simai_flutter/simai_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const picker = MethodChannel('miguelruivo.flutter.plugins.filepicker');
  const pathProvider = MethodChannel('plugins.flutter.io/path_provider');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory documents;
  late File zip;
  const current = SimaiCustomNoteSkin.empty;

  setUp(() async {
    documents = await Directory.systemTemp.createTemp('chiffonmai-skin-');
    zip = File('${documents.path}${Platform.pathSeparator}notes.zip');
    messenger.setMockMethodCallHandler(picker, (call) async {
      expect(call.method, 'custom');
      expect(call.arguments['withData'], false);
      return [
        {'name': 'notes.zip', 'path': zip.path, 'size': await zip.length()},
      ];
    });
    messenger.setMockMethodCallHandler(pathProvider, (call) async {
      expect(call.method, 'getApplicationDocumentsDirectory');
      return documents.path;
    });
  });

  tearDown(() async {
    messenger.setMockMethodCallHandler(picker, null);
    messenger.setMockMethodCallHandler(pathProvider, null);
    await documents.delete(recursive: true);
  });

  Future<void> writeZip(List<ArchiveFile> entries) {
    final archive = Archive();
    entries.forEach(archive.addFile);
    return zip.writeAsBytes(ZipEncoder().encode(archive));
  }

  test('皮肤 ZIP 保留清单映射和标准文件名导入', () async {
    await writeZip([
      ArchiveFile.string('theme/skin.json', '{"tap":"circle.png"}'),
      ArchiveFile.bytes('theme/circle.png', [1, 2, 3]),
      ArchiveFile.bytes('theme/star.png', [4, 5]),
    ]);

    final result = (await ChartPlayCustomAssetsService.pickAndImportNoteSkinZip(
      current,
    ))!;

    expect(result.importedCount, 2);
    expect(await File(result.skin.pathFor('tap_normal')!).readAsBytes(),
        [1, 2, 3]);
    expect(
        await File(result.skin.pathFor('star_normal')!).readAsBytes(), [4, 5]);
  });

  test('皮肤 ZIP 忽略超限清单和单张超限贴图', () async {
    await writeZip([
      ArchiveFile.bytes(
        'skin.json',
        utf8.encode('{"tap":"circle.png"}${' ' * (64 * 1024)}'),
      ),
      ArchiveFile.bytes('circle.png', [1, 2, 3]),
      ArchiveFile.bytes(
        'tap.png',
        Uint8List(ChartPlayCustomAssetsService.maxImageFileBytes + 1),
      ),
      ArchiveFile.bytes('star.png', [4, 5]),
    ]);

    final result = (await ChartPlayCustomAssetsService.pickAndImportNoteSkinZip(
      current,
    ))!;

    expect(result.importedCount, 1);
    expect(result.skin.pathFor('tap_normal'), isNull);
    expect(
        await File(result.skin.pathFor('star_normal')!).readAsBytes(), [4, 5]);
  });

  test('皮肤 ZIP 按实际文件大小拒绝超限输入', () async {
    final file = await zip.open(mode: FileMode.write);
    try {
      await file.truncate(ChartPlayCustomAssetsService.maxZipFileBytes + 1);
    } finally {
      await file.close();
    }
    messenger.setMockMethodCallHandler(picker, (call) async {
      return [
        {'name': 'notes.zip', 'path': zip.path, 'size': 1},
      ];
    });

    await expectLater(
      ChartPlayCustomAssetsService.pickAndImportNoteSkinZip(current),
      throwsA(isA<FormatException>().having(
        (error) => error.message,
        'message',
        contains('不能超过 32 MB'),
      )),
    );
  });
}
