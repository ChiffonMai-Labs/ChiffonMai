import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:my_first_flutter_app/service/System/LogExportService.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import 'package:my_first_flutter_app/utils/AppError.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final logService = LogExportService.instance;

  setUp(() {
    logService.resetForTest();
    TestWidgetsFlutterBinding.instance.platformDispatcher.localesTestValue =
        const [Locale('zh')];
  });

  tearDown(() {
    ApiClient.debugClient = null;
    logService.resetForTest();
    TestWidgetsFlutterBinding.instance.platformDispatcher
        .clearLocalesTestValue();
  });

  test('过滤安全区与窗口常规噪声，保留网络与页面错误', () async {
    logService.appendForTest('[HTTP] GET https://chiffonmai.cloud/api/test -> HTTP 502 (320ms, req=cm-112233-4455)');
    logService.appendForTest('[FlutterError] RenderFlex overflowed');
    for (var i = 0; i < 15; i++) {
      logService.appendForTest('[Window] 安全区变化 padding=(top:48,bottom:24)');
    }
    logService.appendForTest('[Window] 窗口变化 size=1080x2400 framesEnabled=true');
    logService.appendForTest('[Window] 生命周期 AppLifecycleState.resumed');
    // 包含异常关键字的窗口日志不应被误删
    logService.appendForTest('[Window] 窗口变化异常 Exception: surface lost');

    final lines = logService.recentDiagnosticLines(maxLines: 20);
    expect(lines.any((l) => l.contains('[HTTP]')), isTrue);
    expect(lines.any((l) => l.contains('[FlutterError]')), isTrue);
    expect(lines.any((l) => l.contains('安全区变化')), isFalse);
    expect(lines.any((l) => l.contains('framesEnabled=true')), isFalse);
    expect(lines.any((l) => l.contains('生命周期')), isFalse);
    expect(lines.any((l) => l.contains('surface lost')), isTrue);

    final snippet = await logService.buildRecentDiagnosticSnippet(maxLines: 20);
    expect(snippet, contains('[HTTP]'));
    expect(snippet, contains('[FlutterError]'));
    expect(snippet, isNot(contains('安全区变化')));
  });

  test('折叠连续重复日志并截断超长调用栈', () {
    logService.appendForTest('[HTTP] GET https://chiffonmai.cloud/api/sync -> HTTP 500 (100ms, req=cm-aabbcc-1122)');
    logService.appendForTest('[AppError] code=NET-TIMEOUT msg=请求超时');
    logService.appendForTest('[AppError] code=NET-TIMEOUT msg=请求超时');
    logService.appendForTest('[AppError] code=NET-TIMEOUT msg=请求超时');

    final stackLines = [
      '[FlutterError] boom',
      for (var i = 0; i < 12; i++)
        '#$i      Cls.fn$i (package:my_first_flutter_app/page/Demo.dart:$i:1)',
    ].join('\n');
    logService.appendForTest(stackLines);

    final compacted = logService.recentDiagnosticLines(maxLines: 20);
    expect(compacted.any((l) => l.contains('(重复 3 次)')), isTrue);
    expect(compacted.any((l) => l.contains('省略其余 8 帧')), isTrue);
    expect(compacted.any((l) => l.contains('[HTTP]')), isTrue);
  });

  test('超出上限时按时间顺序优先保留网络与错误行', () {
    logService.appendForTest('[AppError] code=SRV-500 msg=关键报错');
    logService.appendForTest('[HTTP] POST https://chiffonmai.cloud/api/x -> HTTP 503 (50ms, req=cm-010203-0405)');
    for (var i = 0; i < 20; i++) {
      logService.appendForTest('[Info] 普通提示 $i');
    }

    final selected = logService.recentDiagnosticLines(maxLines: 8);
    expect(selected.length, 8);
    final errIdx = selected.indexWhere((l) => l.contains('[AppError]'));
    final httpIdx = selected.indexWhere((l) => l.contains('[HTTP]'));
    expect(errIdx, greaterThanOrEqualTo(0));
    expect(httpIdx, greaterThan(errIdx));
    expect(selected.last, contains('普通提示 19'));
  });

  test('AppError.buildDiagnosticText 使用精简后的诊断日志', () {
    logService.appendForTest('[HTTP] GET https://chiffonmai.cloud/api/a -> HTTP 504 (15000ms, req=cm-998877-6655)');
    for (var i = 0; i < 15; i++) {
      logService.appendForTest('[Window] 安全区变化 padding=(top:44)');
    }

    final text = AppError(
      code: 'NET-TIMEOUT',
      userMessage: '请求超时',
      stage: '加载数据',
    ).buildDiagnosticText(appVersion: '3.2.5+70', dataSource: 'awmc');

    expect(text, contains('[HTTP]'));
    expect(text, isNot(contains('安全区变化')));
  });

  test('ApiClient 仅记录 4xx/5xx 与网络异常并脱敏查询参数', () async {
    final captured = <String>[];
    final originalPrint = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) captured.add(message);
    };
    addTearDown(() => debugPrint = originalPrint);

    ApiClient.debugClient = MockClient((request) async {
      if (request.url.path == '/ok') {
        return http.Response('ok', 200);
      }
      if (request.url.path == '/fail') {
        return http.Response(
          'error',
          500,
          headers: {'x-request-id': 'req-srv-500'},
        );
      }
      throw TimeoutException('request timed out');
    });

    await ApiClient.get(Uri.parse('https://example.com/ok'));
    expect(captured, isEmpty);

    await ApiClient.get(
      Uri.parse('https://example.com/fail?code=secret999&safe=1'),
    );
    expect(captured.length, 1);
    expect(captured.first, contains('[HTTP] GET'));
    expect(captured.first, contains('HTTP 500'));
    expect(captured.first, contains('req=req-srv-500'));
    expect(captured.first, isNot(contains('secret999')));

    await expectLater(
      ApiClient.get(Uri.parse('https://example.com/timeout?token=tok123')),
      throwsA(isA<TimeoutException>()),
    );
    expect(captured.length, 2);
    expect(captured.last, contains('TimeoutException'));
    expect(captured.last, isNot(contains('tok123')));
  });
}
