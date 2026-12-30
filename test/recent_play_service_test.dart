import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_first_flutter_app/service/History/LxnsLocalHistory.dart';
import 'package:my_first_flutter_app/service/History/RecentPlayService.dart';
import 'package:my_first_flutter_app/utils/AppError.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';

class _Paths extends PathProviderPlatform {
  final Directory root;
  _Paths(this.root);
  @override
  Future<String> getApplicationSupportPath() async => root.path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  final original = PathProviderPlatform.instance;
  setUp(() async {
    root = await Directory.systemTemp.createTemp();
    PathProviderPlatform.instance = _Paths(root);
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() async {
    PathProviderPlatform.instance = original;
    await root.delete(recursive: true);
  });

  const code = '123';
  const recent = RecentPlayMode.recent50;
  final token = Random.secure().nextInt(1 << 30).toString();
  http.Response reply(Map<String, dynamic> body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);
  Matcher error(String code) =>
      isA<AppError>().having((e) => e.code, '错误码', code);

  test('谱面类型与编号归一化，缓存往返不重复偏移', () {
    for (final (type, label, id) in [
      ('standard', 'ST', 1),
      ('SD', 'ST', 1),
      ('ST', 'ST', 1),
      ('dx', 'DX', 10001),
      ('utage', '宴', 100001)
    ]) {
      final record = RecentPlayRecord.fromLxnsJson({
        'song_id': 1,
        'title': '测试',
        'type': type,
        'dxScore': 50,
        'ra': 12.5
      });
      expect(record.songId, id);
      expect(record.rawSongId, 1);
      expect(record.songType, label);
      expect(record.isUtage, label == '宴');
      expect(record.toJson()['type'], label);
      expect(RecentPlayRecord.fromLxnsJson(record.toJson()).songId, id);
    }
  });
  test('代理刷新、时间排序、缓存隔离与损坏降级', () async {
    final service = RecentPlayService(proxyGet: (uri) async {
      expect(uri.path, '/api/luoxue/recents');
      expect(uri.queryParameters, {'friend_code': code, 'refresh': '1'});
      return reply({
        'success': true,
        'cached': true,
        'fetchedAt': '2026-12-30T00:00:00Z',
        'data': [
          {'id': 1, 'play_time': '2026-12-01', 'upload_time': '2026-12-30'},
          {
            'id': 2,
            'upload_time': '2026-12-02',
            'song_name': '测试',
            'type': 'dx'
          },
        ]
      });
    });
    await expectLater(service.fetch(friendCode: '01', mode: recent),
        throwsA(error('INVALID_FRIEND_CODE')));
    final result =
        await service.fetch(friendCode: code, mode: recent, forceRefresh: true);
    expect(result.fromServerCache, isTrue);
    expect(result.records.first.songId, 10002);
    final local = await service.readLocalCache(code, recent);
    expect(local!.fromLocalCache, isTrue);
    expect(local.records.first.songName, '测试');
    expect(
        await service.readLocalCache(code, RecentPlayMode.fullHistory), isNull);
    await File('${root.path}/recent_plays/123_recent50.json')
        .writeAsString('{');
    expect(await service.readLocalCache(code, recent), isNull);
  });

  test('代理未配置才回退共用密钥，无密钥与隐私受限保留错误码', () async {
    var missing = true;
    var calls = 0;
    final service = RecentPlayService(
        proxyGet: (_) async => missing
            ? reply({'code': 'LXNS_DEV_KEY_UNCONFIGURED'}, 503)
            : reply({'errorCode': 'LXNS_PRIVACY_DENIED'}, 403),
        directClient: MockClient((request) async {
          calls++;
          expect(request.headers['Authorization'] == token, isTrue);
          expect(request.url.path.endsWith('/score/history'), isTrue);
          expect(request.url.queryParameters, {
            'song_id': '42',
            'song_type': 'dx',
            'level_index': '3',
          });
          return reply({'data': []});
        }));
    await expectLater(
      service.fetch(friendCode: code, mode: RecentPlayMode.fullHistory),
      throwsA(error('INVALID_SCORE_FILTER')),
    );
    Future<RecentPlayResult> fetch() => service.fetch(
          friendCode: code,
          mode: RecentPlayMode.fullHistory,
          songId: 42,
          songType: 'DX',
          levelIndex: 3,
        );
    await expectLater(fetch(), throwsA(error('LXNS_DEV_KEY_UNCONFIGURED')));
    await service.savePersonalKey(code, token);
    expect(await LxnsLocalHistory(code).key() == token, isTrue);
    expect((await fetch()).usedPersonalKey, isTrue);
    missing = false;
    await expectLater(fetch(), throwsA(error('LXNS_PRIVACY_DENIED')));
    expect(calls, 1);
    await service.clearPersonalKey(code);
    expect(await service.readSavedKey(code), isNull);
  });

  test('指定密钥直接查询，区分空记录、访问受限与限流', () async {
    var status = 404;
    final service = RecentPlayService(
        proxyGet: (_) async => fail('不应请求代理'),
        directClient: MockClient((request) async {
          expect(request.headers['Authorization'] == token, isTrue);
          expect(request.headers.containsKey('x-prober-key'), isFalse);
          expect(request.followRedirects, isFalse);
          expect(request.url.path.endsWith('/123/recents'), isTrue);
          return reply({'message': 'score not found'}, status);
        }));
    Future<RecentPlayResult> fetch() => service.fetch(
        friendCode: code, mode: recent, personalKeyOverride: token);
    expect((await fetch()).records, isEmpty);
    status = 403;
    await expectLater(fetch(), throwsA(error('LXNS_PRIVACY_DENIED')));
    status = 429;
    await expectLater(fetch(), throwsA(error('LXNS_RATE_LIMITED')));
  });
}
