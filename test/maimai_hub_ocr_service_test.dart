import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'package:my_first_flutter_app/service/Recognition/MaimaiHubOcrService.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';

/// 最小合法 1x1 JPEG 文件字节（魔数 `FF D8 FF`）。
Uint8List _sampleJpegBytes() => Uint8List.fromList(const [
      0xFF, 0xD8, 0xFF, 0xE0, 0x00, 0x10, 0x4A, 0x46, 0x49, 0x46, 0x00, 0x01,
      0x01, 0x01, 0x00, 0x48, 0x00, 0x48, 0x00, 0x00, 0xFF, 0xD9,
    ]);

Map<String, dynamic> _sampleCompletedJob(String jobId) => {
      'jobId': jobId,
      'status': 'completed',
      'totalImages': 1,
      'completedImages': 1,
      'results': [
        {
          'index': 0,
          'filename': 'score.jpg',
          'status': 'ok',
          'candidates': [
            {
              'title': 'METATRON',
              'confidence': 0.9999,
              'sources': ['cover', 'title'],
            },
          ],
          'achievement': 100.8039,
          'dxScore': 2575,
          'difficulty': 'master',
          'level': '14',
          'isDx': false,
          'fc': 'fcp',
          'fs': null,
          'error': null,
        },
      ],
      'error': null,
      'createdAt': '2026-12-22T00:00:00.000Z',
      'updatedAt': '2026-12-22T00:00:02.000Z',
      'completedAt': '2026-12-22T00:00:02.000Z',
    };

http.Response _jsonResp(Object body, {int status = 200}) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;
  late File sampleFile;
  final service = MaimaiHubOcrService.instance;

  setUp(() async {
    binding.platformDispatcher.localesTestValue = const [Locale('zh')];
    tempDir = await Directory.systemTemp.createTemp('chiffonmai_ocr_test_');
    sampleFile = File('${tempDir.path}/score.jpg');
    await sampleFile.writeAsBytes(_sampleJpegBytes());
    service.debugTokenProvider = () async => 'test-hub-token';
    service.debugPollInterval = const Duration(milliseconds: 5);
    service.debugMaxPollDuration = const Duration(seconds: 2);
  });

  tearDown(() async {
    ApiClient.debugClient = null;
    service.debugTokenProvider = null;
    service.debugPollInterval = null;
    service.debugMaxPollDuration = null;
    binding.platformDispatcher.clearLocalesTestValue();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('OSS 直传 + 异步轮询成功：表单字段顺序、请求头与结果解析正确', () async {
    final steps = <String>[];
    var pollCount = 0;

    ApiClient.debugClient = MockClient((req) async {
      final url = req.url.toString();
      if (url == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
        steps.add('grant');
        expect(req.method, 'POST');
        expect(req.headers['Authorization'], 'Bearer test-hub-token');
        final payload = jsonDecode(req.body) as Map<String, dynamic>;
        final files = payload['files'] as List<dynamic>;
        expect(files, hasLength(1));
        final first = files.first as Map<String, dynamic>;
        expect(first['filename'], 'score.jpg');
        expect(first['contentType'], 'image/jpeg');
        expect(first['sizeBytes'], _sampleJpegBytes().length);
        return _jsonResp({
          'jobId': 'job-oss-1',
          'expiresAt': '2026-12-22T00:01:30.000Z',
          'grants': [
            {
              'index': 0,
              'filename': 'score.jpg',
              'contentType': 'image/jpeg',
              'objectKey': 'ocr-tmp/u1/job-oss-1/0.jpg',
              'uploadUrl': 'https://example-bucket.oss-cn-shanghai.aliyuncs.com/',
              'fields': {
                'key': 'ocr-tmp/u1/job-oss-1/0.jpg',
                'policy': 'base64-policy',
                'OSSAccessKeyId': 'ak-test',
                'signature': 'sig-test',
                'Content-Type': 'image/jpeg',
                'success_action_status': '200',
              },
              'expiresAt': '2026-12-22T00:01:30.000Z',
            },
          ],
        });
      }
      if (url == 'https://example-bucket.oss-cn-shanghai.aliyuncs.com/') {
        steps.add('oss');
        expect(req.method, 'POST');
        // 严禁携带 Score Hub 的鉴权头给阿里云 OSS
        expect(
          req.headers.keys.map((k) => k.toLowerCase()),
          isNot(contains('authorization')),
        );
        final bodyText = latin1.decode(req.bodyBytes);
        final filePos = bodyText.indexOf('name="file"');
        expect(filePos, greaterThan(0));
        for (final fieldName in const [
          'key',
          'policy',
          'OSSAccessKeyId',
          'signature',
          'Content-Type',
          'success_action_status',
        ]) {
          final pos = bodyText.indexOf('name="$fieldName"');
          expect(pos, greaterThanOrEqualTo(0), reason: '缺少表单字段 $fieldName');
          expect(pos, lessThan(filePos), reason: '$fieldName 必须在 file 之前');
        }
        return http.Response('', 200);
      }
      if (url == ApiUrls.MaimaiHubOcrJobsFromOssUrl) {
        steps.add('commit');
        expect(req.method, 'POST');
        expect(req.headers['Authorization'], 'Bearer test-hub-token');
        final payload = jsonDecode(req.body) as Map<String, dynamic>;
        expect(payload['jobId'], 'job-oss-1');
        expect(payload['objects'], [
          {
            'index': 0,
            'filename': 'score.jpg',
            'contentType': 'image/jpeg',
            'objectKey': 'ocr-tmp/u1/job-oss-1/0.jpg',
          },
        ]);
        return _jsonResp(
          {
            'jobId': 'job-oss-1',
            'status': 'queued',
            'totalImages': 1,
            'completedImages': 0,
            'createdAt': '2026-12-22T00:00:00.000Z',
          },
          status: 202,
        );
      }
      if (url == '${ApiUrls.MaimaiHubOcrJobsUrl}/job-oss-1') {
        steps.add('poll-${++pollCount}');
        expect(req.method, 'GET');
        expect(req.headers['Authorization'], 'Bearer test-hub-token');
        if (pollCount == 1) {
          return _jsonResp({
            'jobId': 'job-oss-1',
            'status': 'processing',
            'totalImages': 1,
            'completedImages': 0,
            'results': [],
            'createdAt': '2026-12-22T00:00:00.000Z',
            'updatedAt': '2026-12-22T00:00:01.000Z',
          });
        }
        return _jsonResp(_sampleCompletedJob('job-oss-1'));
      }
      return http.Response('unexpected $url', 500);
    });

    final progresses = <String>[];
    final batch = await service.recognize(
      [sampleFile],
      onProgress: (p) => progresses.add(p.status),
    );

    expect(steps, ['grant', 'oss', 'commit', 'poll-1', 'poll-2']);
    expect(progresses, ['queued', 'processing', 'completed']);
    expect(batch.okCount, 1);
    final item = batch.results.single;
    expect(item.bestCandidate?.title, 'METATRON');
    expect(item.achievement, 100.8039);
    expect(item.dxScore, 2575);
    expect(item.difficulty, 'master');
    expect(item.fc, 'fcp');
  });

  for (final disableStatus in const [501, 404, 400]) {
    final stage = disableStatus == 400 ? 'OSS 表单被拒' : 'upload-grants';
    test('$stage 返回 $disableStatus 时自动回退 multipart 任务接口', () async {
      final calledUrls = <String>[];
      ApiClient.debugClient = MockClient((req) async {
        final url = req.url.toString();
        calledUrls.add('${req.method} $url');
        if (url == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
          if (disableStatus == 400) {
            return _jsonResp({
              'jobId': 'job-rejected',
              'grants': [{
                'index': 0, 'filename': 'score.jpg', 'contentType': 'image/jpeg',
                'objectKey': 'tmp/score.jpg',
                'uploadUrl': 'https://example-bucket.oss-cn-shanghai.aliyuncs.com/',
                'fields': {'key': 'tmp/score.jpg', 'policy': 'p'},
              }],
            });
          }
          return _jsonResp({'message': 'not enabled'}, status: disableStatus);
        }
        if (req.url.host == 'example-bucket.oss-cn-shanghai.aliyuncs.com') {
          expect(req.headers['Authorization'], isNull);
          return http.Response('<Error><Code>MalformedPOSTRequest</Code></Error>', 400);
        }
        if (url == ApiUrls.MaimaiHubOcrJobsUrl) {
          expect(req.headers['Authorization'], 'Bearer test-hub-token');
          final bodyText = latin1.decode(req.bodyBytes);
          expect(bodyText, contains('name="images"'));
          return _jsonResp(
            {
              'jobId': 'job-mp-$disableStatus',
              'status': 'queued',
              'totalImages': 1,
              'completedImages': 0,
              'createdAt': '2026-12-22T00:00:00.000Z',
            },
            status: 202,
          );
        }
        if (url == '${ApiUrls.MaimaiHubOcrJobsUrl}/job-mp-$disableStatus') {
          return _jsonResp(_sampleCompletedJob('job-mp-$disableStatus'));
        }
        return http.Response('unexpected $url', 500);
      });

      final batch = await service.recognize([sampleFile]);
      expect(batch.okCount, 1);
      expect(calledUrls, [
        'POST ${ApiUrls.MaimaiHubOcrUploadGrantsUrl}',
        if (disableStatus == 400) 'POST https://example-bucket.oss-cn-shanghai.aliyuncs.com/',
        'POST ${ApiUrls.MaimaiHubOcrJobsUrl}',
        'GET ${ApiUrls.MaimaiHubOcrJobsUrl}/job-mp-$disableStatus',
      ]);
    });
  }

  test('轮询遇到 503 临时错误时可重试恢复，连续 5 次则失败', () async {
    var pollCount = 0;
    ApiClient.debugClient = MockClient((req) async {
      final url = req.url.toString();
      if (url == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
        return _jsonResp({'message': 'disabled'}, status: 501);
      }
      if (url == ApiUrls.MaimaiHubOcrJobsUrl) {
        return _jsonResp(
          {
            'jobId': 'job-retry',
            'status': 'queued',
            'totalImages': 1,
            'completedImages': 0,
            'createdAt': '2026-12-22T00:00:00.000Z',
          },
          status: 202,
        );
      }
      pollCount++;
      if (pollCount <= 2) {
        return _jsonResp({'message': 'busy'}, status: 503);
      }
      return _jsonResp(_sampleCompletedJob('job-retry'));
    });

    final okBatch = await service.recognize([sampleFile]);
    expect(okBatch.okCount, 1);
    expect(pollCount, 3);

    var alwaysFailPolls = 0;
    ApiClient.debugClient = MockClient((req) async {
      final url = req.url.toString();
      if (url == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
        return _jsonResp({'message': 'disabled'}, status: 501);
      }
      if (url == ApiUrls.MaimaiHubOcrJobsUrl) {
        return _jsonResp(
          {
            'jobId': 'job-fail-503',
            'status': 'queued',
            'totalImages': 1,
            'completedImages': 0,
            'createdAt': '2026-12-22T00:00:00.000Z',
          },
          status: 202,
        );
      }
      alwaysFailPolls++;
      return _jsonResp({'message': 'offline'}, status: 503);
    });

    await expectLater(
      () => service.recognize([sampleFile]),
      throwsA(
        isA<MaimaiHubOcrException>().having((e) => e.loginRequired, 'login', false),
      ),
    );
    expect(alwaysFailPolls, 5);
  });

  test('状态码语义：429 透传中文限流、401 标记登录过期、OSS 403 不误标登录过期', () async {
    // 429 限流
    ApiClient.debugClient = MockClient((_) async => _jsonResp(
          {'message': '图片识别上传过于频繁，请 1 分钟后再试'},
          status: 429,
        ));
    await expectLater(
      () => service.recognize([sampleFile]),
      throwsA(
        isA<MaimaiHubOcrException>()
            .having((e) => e.message, 'message', '图片识别上传过于频繁，请 1 分钟后再试')
            .having((e) => e.loginRequired, 'loginRequired', false),
      ),
    );

    // 401 登录失效
    ApiClient.debugClient = MockClient((_) async => _jsonResp(
          {'message': 'Invalid token'},
          status: 401,
        ));
    await expectLater(
      () => service.recognize([sampleFile]),
      throwsA(
        isA<MaimaiHubOcrException>()
            .having((e) => e.loginRequired, 'loginRequired', true),
      ),
    );

    // OSS 403 XML 错误
    ApiClient.debugClient = MockClient((req) async {
      if (req.url.toString() == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
        return _jsonResp({
          'jobId': 'job-oss-403',
          'expiresAt': '2026-12-22T00:01:30.000Z',
          'grants': [
            {
              'index': 0,
              'filename': 'score.jpg',
              'contentType': 'image/jpeg',
              'objectKey': 'ocr-tmp/u1/job-oss-403/0.jpg',
              'uploadUrl': 'https://example-bucket.oss-cn-shanghai.aliyuncs.com/',
              'fields': {
                'key': 'ocr-tmp/u1/job-oss-403/0.jpg',
                'policy': 'p',
              },
              'expiresAt': '2026-12-22T00:01:30.000Z',
            },
          ],
        });
      }
      return http.Response(
        '<?xml version="1.0" encoding="UTF-8"?>'
        '<Error><Code>AccessDenied</Code><Message>Policy expired</Message></Error>',
        403,
        headers: const {'content-type': 'application/xml'},
      );
    });
    await expectLater(
      () => service.recognize([sampleFile]),
      throwsA(
        isA<MaimaiHubOcrException>()
            .having((e) => e.loginRequired, 'loginRequired', false)
            .having((e) => e.message, 'message', allOf(contains('图片'), isNot(contains('AccessDenied')))),
      ),
    );
  });

  test('isCancelled 在轮询期间变为 true 时立即中止并抛 cancelled 异常', () async {
    var cancelled = false;
    var pollCount = 0;

    ApiClient.debugClient = MockClient((req) async {
      final url = req.url.toString();
      if (url == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
        return _jsonResp({'message': 'disabled'}, status: 501);
      }
      if (url == ApiUrls.MaimaiHubOcrJobsUrl) {
        return _jsonResp(
          {
            'jobId': 'job-cancel',
            'status': 'queued',
            'totalImages': 1,
            'completedImages': 0,
            'createdAt': '2026-12-22T00:00:00.000Z',
          },
          status: 202,
        );
      }
      pollCount++;
      cancelled = true;
      return _jsonResp({
        'jobId': 'job-cancel',
        'status': 'processing',
        'totalImages': 1,
        'completedImages': 0,
        'results': [],
        'createdAt': '2026-12-22T00:00:00.000Z',
        'updatedAt': '2026-12-22T00:00:01.000Z',
      });
    });

    await expectLater(
      () => service.recognize(
        [sampleFile],
        isCancelled: () => cancelled,
      ),
      throwsA(
        isA<MaimaiHubOcrException>()
            .having((e) => e.cancelled, 'cancelled', true),
      ),
    );
    expect(pollCount, 1);
  });

  test('超过 4 MiB 的 PNG 自动压缩为不超过 4 MiB 的 JPEG 并走 OSS 直传', () async {
    final bigImage = img.Image(width: 1400, height: 1400);
    for (var y = 0; y < bigImage.height; y++) {
      final r = (y * 255) ~/ bigImage.height;
      for (var x = 0; x < bigImage.width; x++) {
        bigImage.setPixelRgb(x, y, r, (x * 255) ~/ bigImage.width, 128);
      }
    }
    final bigPngBytes = img.encodePng(bigImage, level: 0);
    expect(bigPngBytes.length, greaterThan(MaimaiHubOcrService.maxDirectUploadBytes));
    expect(bigPngBytes.length, lessThanOrEqualTo(MaimaiHubOcrService.maxImageBytes));

    final bigPngFile = File('${tempDir.path}/large_score.png');
    await bigPngFile.writeAsBytes(bigPngBytes);

    Map<String, dynamic>? grantedFile;
    ApiClient.debugClient = MockClient((req) async {
      final url = req.url.toString();
      if (url == ApiUrls.MaimaiHubOcrUploadGrantsUrl) {
        final payload = jsonDecode(req.body) as Map<String, dynamic>;
        grantedFile = (payload['files'] as List<dynamic>).first as Map<String, dynamic>;
        return _jsonResp({
          'jobId': 'job-compressed',
          'expiresAt': '2026-12-22T00:01:30.000Z',
          'grants': [
            {
              'index': 0,
              'filename': grantedFile!['filename'],
              'contentType': grantedFile!['contentType'],
              'objectKey': 'ocr-tmp/u1/job-compressed/0.jpg',
              'uploadUrl': 'https://example-bucket.oss-cn-shanghai.aliyuncs.com/',
              'fields': {
                'key': 'ocr-tmp/u1/job-compressed/0.jpg',
                'policy': 'p',
              },
              'expiresAt': '2026-12-22T00:01:30.000Z',
            },
          ],
        });
      }
      if (url == 'https://example-bucket.oss-cn-shanghai.aliyuncs.com/') {
        return http.Response('', 200);
      }
      if (url == ApiUrls.MaimaiHubOcrJobsFromOssUrl) {
        return _jsonResp(
          {
            'jobId': 'job-compressed',
            'status': 'queued',
            'totalImages': 1,
            'completedImages': 0,
            'createdAt': '2026-12-22T00:00:00.000Z',
          },
          status: 202,
        );
      }
      return _jsonResp(_sampleCompletedJob('job-compressed'));
    });

    final batch = await service.recognize([bigPngFile]);
    expect(batch.okCount, 1);
    expect(grantedFile, isNotNull);
    expect(grantedFile!['filename'], 'large_score.jpg');
    expect(grantedFile!['contentType'], 'image/jpeg');
    expect(
      grantedFile!['sizeBytes'] as int,
      lessThanOrEqualTo(MaimaiHubOcrService.maxDirectUploadBytes),
    );
  });
}
