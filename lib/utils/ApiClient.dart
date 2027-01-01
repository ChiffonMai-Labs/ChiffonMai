import 'dart:async';
import 'dart:convert';
import 'dart:io' show GZipCodec, HttpClient;
import 'dart:math' show Random;
import 'package:flutter/foundation.dart' show debugPrint, visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart' show IOClient;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'package:my_first_flutter_app/api/ApiUrls.dart';
import 'AppError.dart';
import 'QuotaRetryHint.dart';
import '../l10n/AppMessages.dart';
import 'SensitiveRedactor.dart';

/// 带超时和连接池复用的 HTTP 客户端，所有 API 调用统一使用此类。
///
/// 使用共享的 [IOClient] 实例来复用 TCP 连接（keep-alive），
/// 避免每次请求都重新建立 TLS 握手，在高并发场景下（如获取 1000+ maidata.txt）
/// 可将网络耗时从数分钟降低到数十秒。
class ApiClient {
  static const _defaultTimeout = Duration(seconds: 15);
  static const _publicDataSources = {
    ApiUrls.DXDataApi: 'dxdata',
    ApiUrls.MusicDataApi: 'waterfish-songs',
    ApiUrls.DiffMusicDataApi: 'waterfish-chart-stats',
    ApiUrls.UnionMusicDataApi: 'union-songs',
    ApiUrls.UnionApi: 'union-metadata',
    ApiUrls.LuoXueSongsApi: 'lxns-songs',
    ApiUrls.AwmcNetMusicDataApi: 'awmc-net-songs',
    ApiUrls.SongAliasApi: 'yuzuchan-aliases',
    ApiUrls.ServerStatusApi: 'cabinet-status',
  };

  /// 共享的 HTTP 客户端，复用 TCP 连接
  static http.Client? _sharedClient;
  @visibleForTesting
  static http.Client? debugClient;

  static http.Client get _client {
    if (debugClient != null) return debugClient!;
    if (_sharedClient != null) return _sharedClient!;
    // 使用较大的连接池，支持高并发批量请求
    final ioClient = HttpClient()
      ..maxConnectionsPerHost = 100
      ..idleTimeout = const Duration(seconds: 30);
    _sharedClient = IOClient(ioClient);
    return _sharedClient!;
  }

  /// 在应用退出或需要释放资源时调用
  static void dispose() {
    _sharedClient?.close();
    _sharedClient = null;
  }

  static final Random _requestIdRandom = Random();

  /// 生成符合服务端 `X-Request-Id` 校验规则的短追踪编号。
  static String generateRequestId() {
    final r = _requestIdRandom.nextInt(0x1000000).toRadixString(16).padLeft(6, '0');
    final t = (DateTime.now().millisecondsSinceEpoch & 0xFFFF)
        .toRadixString(16)
        .padLeft(4, '0');
    return 'cm-$r-$t';
  }

  /// 从响应头或 JSON 响应体读取服务端请求编号。
  static String? requestIdOf(http.Response response) {
    for (final entry in response.headers.entries) {
      if (entry.key.toLowerCase() == 'x-request-id' && entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        final rid = decoded['requestId'] ?? decoded['request_id'];
        if (rid is String && rid.trim().isNotEmpty) return rid.trim();
      }
    } catch (_) {}
    return null;
  }

  /// 从 HTTP 错误响应解析结构化 [AppError]，兼容新版诊断字段与旧版响应结构。
  static AppError parseError(
    http.Response response, {
    String? title,
    String? stage,
    String? source,
    String? fallbackCode,
  }) {
    final requestId = requestIdOf(response);
    final urlSummary = SensitiveRedactor.redactUrl(response.request?.url);
    Map<String, dynamic>? jsonBody;
    String rawBodyText = '';
    try {
      rawBodyText = utf8.decode(response.bodyBytes, allowMalformed: true).trim();
      final decoded = jsonDecode(rawBodyText);
      if (decoded is Map<String, dynamic>) {
        jsonBody = decoded;
      } else if (decoded is Map) {
        jsonBody = Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}

    final serverErrorCode = jsonBody?['errorCode']?.toString().trim();
    final legacyCode = jsonBody?['code']?.toString().trim();
    final legacyError = jsonBody?['error']?.toString().trim();
    final serverStage = jsonBody?['stage']?.toString().trim();
    final serverUserMessage = jsonBody?['userMessage']?.toString().trim();
    final serverMessage = jsonBody?['message']?.toString().trim();

    final rawMsg = (serverUserMessage != null && serverUserMessage.isNotEmpty)
        ? serverUserMessage
        : (serverMessage != null && serverMessage.isNotEmpty)
            ? serverMessage
            : (legacyError != null && legacyError.isNotEmpty)
                ? legacyError
                : 'HTTP ${response.statusCode}';

    // 旧接口有时只给 error。仅识别已知代号，不能将任意响应写进错误码。
    final legacyOnly = switch (legacyError) {
      'image_too_large' || 'empty_image' || 'unsupported_image_format' ||
      'survey_expired' || 'survey_closed' || 'survey_not_found' || 'missing_client_token' ||
      'already_submitted' || 'qr_invalid' || 'fish_consent_required' ||
      'awmc_oauth_required' || 'rate_limited' || 'quota_exceeded' ||
      'upstream_unavailable' => 'SRV-${legacyError!.toUpperCase().replaceAll('_', '-')}',
      _ => null,
    };
    final code = (serverErrorCode != null && serverErrorCode.isNotEmpty)
        ? serverErrorCode
        : (legacyCode != null && legacyCode.isNotEmpty)
            ? 'SRV-${legacyCode.toUpperCase().replaceAll('_', '-')}'
            : (legacyOnly ?? fallbackCode ?? 'NET-HTTP-${response.statusCode}');

    final detailParts = <String>[
      if (urlSummary.isNotEmpty) '接口: $urlSummary',
      '状态: HTTP ${response.statusCode}',
      if (serverUserMessage != null || serverMessage != null)
        'message=${serverUserMessage ?? serverMessage}',
      if (legacyCode != null && legacyCode.isNotEmpty) 'legacyCode=$legacyCode',
      if (legacyError != null && legacyError.isNotEmpty) 'legacyError=$legacyError',
      if (jsonBody == null && rawBodyText.isNotEmpty)
        'body=${rawBodyText.length > 240 ? '${rawBodyText.substring(0, 240)}…' : rawBodyText}',
    ];

    final mapped = AppErrorMapper.fromMessage(
      rawMsg,
      title: title,
      stage: (serverStage != null && serverStage.isNotEmpty) ? serverStage : stage,
      source: source,
      code: code,
      requestId: requestId,
      httpStatus: response.statusCode,
      technicalDetail: SensitiveRedactor.redact(detailParts.join('\n')),
    );
    if (response.statusCode == 429 || response.statusCode == 503) {
      final hint = retryTimeHint(jsonBody ?? const {}, retryAfter: response.headers['retry-after']);
      if (hint != null) {
        final reason = response.statusCode == 429
            ? appL10n.helpRetryLimit : appL10n.helpServiceTitle;
        return mapped.copyWith(userMessage: '$reason\n$hint');
      }
    }
    return mapped;
  }

  /// 合并默认请求头。
  /// 对自家后端（chiffonmai.cloud）附加网关/OAuth 代理鉴权头 `x-prober-key` 与 `X-Request-Id`。
  static Map<String, String> _mergeHeaders(
      Uri url, Map<String, String>? headers) {
    final merged = <String, String>{
      'Accept-Encoding': 'gzip',
    };
    final isOwnBackend = url.host == 'chiffonmai.cloud';
    if (isOwnBackend && ApiUrls.BackendApiKey.isNotEmpty) {
      merged['x-prober-key'] = ApiUrls.BackendApiKey;
    }
    if (headers != null) {
      merged.addAll(headers);
    }
    if (isOwnBackend) {
      String? existingRequestId;
      for (final entry in merged.entries) {
        if (entry.key.toLowerCase() == 'x-request-id' && entry.value.trim().isNotEmpty) {
          existingRequestId = entry.value.trim();
          break;
        }
      }
      final requestId = existingRequestId ?? generateRequestId();
      if (existingRequestId == null) {
        merged['X-Request-Id'] = requestId;
      }
      AppErrorRegistry.noteOutboundRequest(url.host, url.path, requestId);
    }
    return merged;
  }

  static String? _requestIdFromHeaders(Map<String, String> headers) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == 'x-request-id' &&
          entry.value.trim().isNotEmpty) {
        return entry.value.trim();
      }
    }
    return null;
  }

  /// 仅记录 4xx/5xx 与网络异常的精简脱敏摘要，避免正常请求刷屏。
  static Future<http.Response> _trackHttp(
    String method,
    Uri url,
    Map<String, String> mergedHeaders,
    Future<http.Response> Function() run,
  ) async {
    final reqId = _requestIdFromHeaders(mergedHeaders);
    final sw = Stopwatch()..start();
    try {
      final response = await run();
      sw.stop();
      if (response.statusCode >= 400) {
        final respReqId = requestIdOf(response) ?? reqId;
        final suffix = respReqId != null ? ', req=$respReqId' : '';
        debugPrint(
          SensitiveRedactor.redact(
            '[HTTP] $method ${SensitiveRedactor.redactUrl(url)} '
            '-> HTTP ${response.statusCode} (${sw.elapsedMilliseconds}ms$suffix)',
          ),
        );
      }
      return response;
    } catch (error) {
      sw.stop();
      final raw = '$error'.replaceAll(RegExp(r'\s+'), ' ').trim();
      final truncated = raw.length > 140 ? '${raw.substring(0, 140)}…' : raw;
      final summary = truncated.isEmpty
          ? '${error.runtimeType}'
          : '${error.runtimeType}: $truncated';
      final suffix = reqId != null ? ', req=$reqId' : '';
      debugPrint(
        SensitiveRedactor.redact(
          '[HTTP] $method ${SensitiveRedactor.redactUrl(url)} '
          '-> $summary (${sw.elapsedMilliseconds}ms$suffix)',
        ),
      );
      rethrow;
    }
  }

  static Future<http.Response> get(
    Uri url, {
    Map<String, String>? headers,
    Duration timeout = _defaultTimeout,
  }) =>
      _read('GET', url, headers, timeout);

  static Future<http.Response> _read(
    String method,
    Uri url,
    Map<String, String>? headers,
    Duration timeout,
  ) async {
    final source = _publicDataSources[url.toString()];
    // 公共快照只接受条件请求头；带用户上下文的请求沿用原路由。
    final mayProxy = source != null &&
        (headers?.keys.every((name) => const {
                  'if-none-match',
                  'content-type',
                  'accept'
                }.contains(name.toLowerCase())) ??
            true);
    if (mayProxy) {
      final proxy = Uri.parse('${ApiUrls.PublicDataUrl}/$source');
      final proxyTimeout =
          Duration(seconds: source == 'dxdata' && method == 'GET' ? 12 : 5);
      try {
        final response = await _readAbortable(
          method,
          proxy,
          {
            for (final header
                in headers?.entries ?? const <MapEntry<String, String>>[])
              if (header.key.toLowerCase() == 'if-none-match')
                header.key: header.value,
          },
          timeout < proxyTimeout ? timeout : proxyTimeout,
          followRedirects: false,
          logFailure: false,
        );
        if (response.headers.containsKey('x-public-data-cache') &&
            (response.statusCode == 304 ||
                (response.statusCode == 200 &&
                    response.headers['content-type']
                            ?.startsWith('application/json') ==
                        true))) {
          return response;
        }
      } on Exception {
        // 自家快照无法使用时，请求原数据源。
      }
    }
    final mergedHeaders = _mergeHeaders(url, headers);
    return _trackHttp(method, url, mergedHeaders, () {
      final original = method == 'HEAD'
          ? _client.head(url, headers: mergedHeaders)
          : _client.get(url, headers: mergedHeaders);
      return original.timeout(timeout);
    });
  }

  /// 批量下载超时时终止底层请求，避免占用连接继续排队。
  static Future<http.Response> getAbortable(
    Uri url, {
    Duration timeout = _defaultTimeout,
  }) =>
      _readAbortable('GET', url, null, timeout);

  static Future<http.Response> _readAbortable(
    String method,
    Uri url,
    Map<String, String>? headers,
    Duration timeout, {
    bool followRedirects = true,
    bool logFailure = true,
  }) async {
    final abort = Completer<void>();
    final mergedHeaders = _mergeHeaders(url, headers);
    final request =
        http.AbortableRequest(method, url, abortTrigger: abort.future)
          ..followRedirects = followRedirects
          ..headers.addAll(mergedHeaders);
    Future<http.Response> execute() async {
      try {
        return await _client
            .send(request)
            .then(http.Response.fromStream)
            .timeout(timeout);
      } on TimeoutException {
        abort.complete();
        rethrow;
      }
    }
    return logFailure
        ? _trackHttp(method, url, mergedHeaders, execute)
        : execute();
  }

  /// 音源等大文件按流读取，避免先把完整文件加载进内存。
  static Future<http.StreamedResponse> getStream(
    Uri url, {
    Map<String, String>? headers,
    Duration timeout = _defaultTimeout,
  }) {
    final request = http.Request('GET', url)
      ..headers.addAll(_mergeHeaders(url, headers));
    return _client.send(request).timeout(timeout);
  }

  /// HEAD：只要响应头，不要正文。
  ///
  /// 目前用于 dxdata 目录的新鲜度探测（`HEAD /dxdata` 会返回 ETag 与
  /// Content-Length，但不加载也不返回 4MB 正文），所以它比 [get] 便宜几个数量级。
  static Future<http.Response> head(
    Uri url, {
    Map<String, String>? headers,
    Duration timeout = _defaultTimeout,
  }) =>
      _read('HEAD', url, headers, timeout);

  /// 可中止的 HEAD 请求，超时时主动终止底层连接，适合短超时资源可用性探测。
  static Future<http.Response> headAbortable(
    Uri url, {
    Map<String, String>? headers,
    Duration timeout = _defaultTimeout,
    bool followRedirects = true,
  }) =>
      _readAbortable(
        'HEAD',
        url,
        headers,
        timeout,
        followRedirects: followRedirects,
      );

  static Future<http.Response> post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration timeout = _defaultTimeout,
  }) {
    final mergedHeaders = _mergeHeaders(url, headers);
    return _trackHttp(
      'POST',
      url,
      mergedHeaders,
      () => _client
          .post(url, headers: mergedHeaders, body: body, encoding: encoding)
          .timeout(timeout),
    );
  }

  static Future<http.Response> postGzip(
    Uri url, {
    required Map<String, dynamic> body,
    Map<String, String>? headers,
    Duration timeout = _defaultTimeout,
  }) {
    final compressed = GZipCodec().encode(utf8.encode(json.encode(body)));
    final mergedHeaders = _mergeHeaders(url, {
      ...?headers,
      'Content-Type': 'application/json',
      'Content-Encoding': 'gzip',
    });
    return _trackHttp(
      'POST',
      url,
      mergedHeaders,
      () => _client
          .post(url, headers: mergedHeaders, body: compressed)
          .timeout(timeout),
    );
  }

  static Future<http.Response> put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration timeout = _defaultTimeout,
  }) {
    final mergedHeaders = _mergeHeaders(url, headers);
    return _trackHttp(
      'PUT',
      url,
      mergedHeaders,
      () => _client
          .put(url, headers: mergedHeaders, body: body, encoding: encoding)
          .timeout(timeout),
    );
  }

  static Future<http.Response> patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration timeout = _defaultTimeout,
  }) {
    final mergedHeaders = _mergeHeaders(url, headers);
    return _trackHttp(
      'PATCH',
      url,
      mergedHeaders,
      () => _client
          .patch(url, headers: mergedHeaders, body: body, encoding: encoding)
          .timeout(timeout),
    );
  }

  static Future<http.Response> delete(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
    Encoding? encoding,
    Duration timeout = _defaultTimeout,
  }) {
    final mergedHeaders = _mergeHeaders(url, headers);
    return _trackHttp(
      'DELETE',
      url,
      mergedHeaders,
      () => _client
          .delete(url, headers: mergedHeaders, body: body, encoding: encoding)
          .timeout(timeout),
    );
  }

  /// 发送 multipart/form-data POST 请求。
  /// 用于图片上传等需要带二进制文件的场景（如 OCR 直传 OSS 或表单上传）。
  ///
  /// [fields] 为普通表单字段；[files] 为 (字段名, 本地文件路径, mimeType) 三元组列表；
  /// [byteFiles] 为内存字节文件列表。
  ///
  /// 注意：`fields` 会先于 `files` / `byteFiles` 写入请求体，
  /// 满足阿里云 OSS `PostObject` 要求 `file` 位于表单末尾的约束。
  static Future<http.Response> postMultipart(
    Uri url, {
    Map<String, String>? fields,
    List<({String field, String filePath, MediaType contentType})>? files,
    List<
            ({
              String field,
              List<int> bytes,
              String filename,
              MediaType contentType,
            })>?
        byteFiles,
    Map<String, String>? headers,
    Duration timeout = _defaultTimeout,
  }) async {
    final request = http.MultipartRequest('POST', url);
    final merged = _mergeHeaders(url, headers);
    request.headers.addAll(merged);
    if (fields != null) request.fields.addAll(fields);
    if (files != null) {
      for (final f in files) {
        request.files.add(
          await http.MultipartFile.fromPath(
            f.field,
            f.filePath,
            contentType: f.contentType,
          ),
        );
      }
    }
    if (byteFiles != null) {
      for (final f in byteFiles) {
        request.files.add(
          http.MultipartFile.fromBytes(
            f.field,
            f.bytes,
            filename: f.filename,
            contentType: f.contentType,
          ),
        );
      }
    }
    return _trackHttp(
      'POST',
      url,
      merged,
      () => _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(timeout),
    );
  }
}
