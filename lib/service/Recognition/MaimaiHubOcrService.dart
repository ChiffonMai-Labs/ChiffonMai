import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';

import '../../api/ApiUrls.dart';
import '../../entity/Score/MaimaiHubOcrResult.dart';
import '../../manager/DivingFish/DivingFishProbeManager.dart';
import '../../utils/ApiClient.dart';
import '../../utils/OcrImageCropUtil.dart';

/// 异步识别任务进度快照，供调用方按需展示状态。
@immutable
class MaimaiHubOcrProgress {
  /// `queued` / `processing` / `completed` / `failed`
  final String status;
  final int completedImages;
  final int totalImages;

  const MaimaiHubOcrProgress({
    required this.status,
    required this.completedImages,
    required this.totalImages,
  });
}

/// 预处理后的待上传图片数据。
class _PreparedOcrImage {
  final String filename;
  final String contentType;
  final Uint8List bytes;

  const _PreparedOcrImage({
    required this.filename,
    required this.contentType,
    required this.bytes,
  });
}

class _OcrUploadGrant {
  final int index;
  final String filename;
  final String contentType;
  final String objectKey;
  final String uploadUrl;
  final Map<String, String> fields;

  const _OcrUploadGrant({
    required this.index,
    required this.filename,
    required this.contentType,
    required this.objectKey,
    required this.uploadUrl,
    required this.fields,
  });
}

class _OcrJobCreated {
  final String jobId;
  final String status;
  final int totalImages;
  final int completedImages;

  const _OcrJobCreated({
    required this.jobId,
    required this.status,
    required this.totalImages,
    required this.completedImages,
  });
}

/// maimai Score Hub 结算画面识别（阿里云 OSS 直传 + 异步任务轮询）
///
/// 输入是**对着机台结算页面拍的照片**（不是手机截图），文案统一用「拍摄」。
///
/// ## 识别链路
/// 1. 优先走阿里云 OSS 直传（减轻 Score Hub 出口带宽压力）：
///    - `POST /me/ocr/upload-grants`（单张 ≤4 MiB，1..20 张）
///    - 并发直传 OSS `grant.uploadUrl`（不带 Score Hub 的 Authorization 头，`file` 放表单末尾）
///    - `POST /me/ocr/jobs/from-oss` 提交对象并拿到 `jobId`
///    - `GET  /me/ocr/jobs/:jobId` 轮询至 `completed` / `failed`
/// 2. 兼容回退：
///    - `upload-grants` 返回 404/501 或响应格式不兼容，或单图压缩后仍超过 4 MiB 时，
///      回退 `POST /me/ocr/jobs`（multipart，字段名 `images`）再轮询结果。
///    - 若 `/me/ocr/jobs` 返回 404，进一步兜底旧同步接口 `POST /me/ocr/recognize`。
///
/// 识别只需要有效的 maimai Score Hub 登录 token，不依赖用户先完成一次成绩同步；
/// 识别结果是否再上传到水鱼或落雪由页面上的可选按钮单独决定。
class MaimaiHubOcrService {
  MaimaiHubOcrService._();
  static final MaimaiHubOcrService instance = MaimaiHubOcrService._();

  /// 阿里云 OSS 直传单张上限 4 MiB（对应服务端 OCR_DIRECT_UPLOAD_MAX_BYTES）
  static const int maxDirectUploadBytes = 4 * 1024 * 1024;

  /// 单张图最大 8 MiB（输入与 multipart 回退路径硬限制）
  static const int maxImageBytes = 8 * 1024 * 1024;

  /// 一批最多 20 张（服务端硬限制，超了返回 400）
  static const int maxImagesPerBatch = 20;

  static const int _ossUploadConcurrency = 4;
  static const int _maxFilenameLength = 200;
  static const Duration _controlTimeout = Duration(seconds: 30);
  static const Duration _ossUploadTimeout = Duration(seconds: 60);
  static const Duration _multipartTimeout = Duration(seconds: 90);
  static const Duration _pollRequestTimeout = Duration(seconds: 15);
  static const Duration _defaultPollInterval = Duration(milliseconds: 700);
  static const Duration _defaultMaxPollDuration = Duration(seconds: 210);
  static const int _maxConsecutivePollErrors = 5;

  /// 仅供单元测试注入登录 token，避免依赖安全存储。
  @visibleForTesting
  Future<String?> Function()? debugTokenProvider;

  /// 仅供单元测试缩短轮询间隔。
  @visibleForTesting
  Duration? debugPollInterval;

  /// 仅供单元测试缩短轮询总超时。
  @visibleForTesting
  Duration? debugMaxPollDuration;

  Future<String?> _getToken() =>
      debugTokenProvider?.call() ?? DivingFishProbeManager().ensureAuthToken();

  /// 当前是否有可用的 maimai Score Hub 登录态。
  ///
  /// 该接口必须带用户 token，未登录时直接返回 false，调用方应引导去登录
  /// （见系统页的 maimai Score Hub 扫码登录入口）。
  Future<bool> isAvailable() async => await _getToken() != null;

  /// 识别一张或多张结算画面图片。
  ///
  /// [imageFiles] 1..20 张，格式 JPEG/PNG/WebP，单张 ≤8 MiB（大于 4 MiB 会先尝试自动压缩走 OSS 直传）。
  /// 未登录或 token 失效时抛 [MaimaiHubOcrException]（`loginRequired == true`），
  /// 调用方通过 [isCancelled] 取消时抛 `cancelled == true` 的异常。
  Future<MaimaiHubOcrBatch> recognize(
    List<File> imageFiles, {
    void Function(MaimaiHubOcrProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    if (imageFiles.isEmpty) {
      throw MaimaiHubOcrException(appL10n.svcChooseAtLeastOneResultScreenImage);
    }
    if (imageFiles.length > maxImagesPerBatch) {
      throw MaimaiHubOcrException(appL10n.svcUpToP0ImagesCanBeRecognized(
        maxImagesPerBatch.toString(),
        imageFiles.length.toString(),
      ));
    }

    for (final f in imageFiles) {
      if (!await f.exists()) {
        throw MaimaiHubOcrException(appL10n.svcFileNotFoundP0(f.path));
      }
      final len = await f.length();
      if (len <= 0) {
        throw MaimaiHubOcrException(appL10n.svcFileNotFoundP0(f.path));
      }
      if (len > maxImageBytes) {
        throw MaimaiHubOcrException(appL10n.svcP0ExceedsThe8MiBLimitP1(
          f.uri.pathSegments.last,
          (len / 1024 / 1024).toStringAsFixed(1),
        ));
      }
    }

    final token = await _getToken();
    if (token == null || token.isEmpty) {
      throw MaimaiHubOcrException(
        appL10n.svcNotSignedInToMaimaiScoreHub2,
        loginRequired: true,
      );
    }

    try {
      _checkCancelled(isCancelled);
      final prepared = await _prepareImages(imageFiles, isCancelled: isCancelled);
      _checkCancelled(isCancelled);

      final ossJob = await _tryCreateJobViaOss(
        token: token,
        images: prepared,
        isCancelled: isCancelled,
      );
      if (ossJob != null) {
        return await _pollJob(
          token: token,
          created: ossJob,
          onProgress: onProgress,
          isCancelled: isCancelled,
        );
      }

      _checkCancelled(isCancelled);
      final fallbackJob = await _createMultipartJobOrSyncRecognize(
        token: token,
        images: prepared,
        isCancelled: isCancelled,
      );
      if (fallbackJob.batch != null) {
        return fallbackJob.batch!;
      }
      return await _pollJob(
        token: token,
        created: fallbackJob.created!,
        onProgress: onProgress,
        isCancelled: isCancelled,
      );
    } on MaimaiHubOcrException {
      rethrow;
    } catch (e) {
      if (isCancelled?.call() == true) {
        throw MaimaiHubOcrException('OCR 识别已取消', cancelled: true);
      }
      throw MaimaiHubOcrException(
        appL10n.svcRecognitionRequestFailedP0(e.toString()),
      );
    }
  }

  void _checkCancelled(bool Function()? isCancelled) {
    if (isCancelled?.call() == true) {
      throw MaimaiHubOcrException('OCR 识别已取消', cancelled: true);
    }
  }

  Future<List<_PreparedOcrImage>> _prepareImages(
    List<File> imageFiles, {
    bool Function()? isCancelled,
  }) async {
    final result = <_PreparedOcrImage>[];
    for (final file in imageFiles) {
      _checkCancelled(isCancelled);
      var bytes = await file.readAsBytes();
      var contentType = _detectMimeType(bytes, file.path);
      var filename = _normalizeFilename(
        file.uri.pathSegments.isNotEmpty ? file.uri.pathSegments.last : '',
        contentType,
      );

      // OSS 直传单张上限为 4 MiB；超限时先在后台 isolate 自动压成 JPEG。
      if (bytes.length > maxDirectUploadBytes) {
        final compressed = await OcrImageCropUtil.compressForOcrAsync(
          bytes,
          maxBytes: maxDirectUploadBytes,
        );
        if (compressed != null && compressed.length <= maxDirectUploadBytes) {
          bytes = compressed;
          contentType = 'image/jpeg';
          filename = _replaceExtension(filename, '.jpg');
        }
      }

      result.add(
        _PreparedOcrImage(
          filename: filename,
          contentType: contentType,
          bytes: bytes,
        ),
      );
    }
    return result;
  }

  /// 优先根据文件头魔数识别 MIME，识别不出再按扩展名兜底。
  String _detectMimeType(Uint8List bytes, String path) {
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4E &&
        bytes[3] == 0x47) {
      return 'image/png';
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46 &&
        bytes[8] == 0x57 &&
        bytes[9] == 0x45 &&
        bytes[10] == 0x42 &&
        bytes[11] == 0x50) {
      return 'image/webp';
    }
    if (bytes.length >= 3 &&
        bytes[0] == 0xFF &&
        bytes[1] == 0xD8 &&
        bytes[2] == 0xFF) {
      return 'image/jpeg';
    }
    final lower = path.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    return 'image/jpeg';
  }

  String _extensionForMime(String contentType) {
    switch (contentType) {
      case 'image/png':
        return '.png';
      case 'image/webp':
        return '.webp';
      default:
        return '.jpg';
    }
  }

  String _normalizeFilename(String rawName, String contentType) {
    final trimmed = rawName.trim();
    final fallback = 'image${_extensionForMime(contentType)}';
    if (trimmed.isEmpty) return fallback;
    if (trimmed.length <= _maxFilenameLength) return trimmed;
    final dot = trimmed.lastIndexOf('.');
    if (dot > 0 && trimmed.length - dot <= 10) {
      final ext = trimmed.substring(dot);
      return '${trimmed.substring(0, _maxFilenameLength - ext.length)}$ext';
    }
    return trimmed.substring(0, _maxFilenameLength);
  }

  String _replaceExtension(String filename, String ext) {
    final dot = filename.lastIndexOf('.');
    final stem = dot > 0 ? filename.substring(0, dot) : filename;
    final maxStem = _maxFilenameLength - ext.length;
    final safeStem = stem.length > maxStem ? stem.substring(0, maxStem) : stem;
    return '${safeStem.isEmpty ? 'image' : safeStem}$ext';
  }

  /// 尝试走 OSS 直传并提交异步识别任务；返回 `null` 表示应回退 multipart 上传。
  Future<_OcrJobCreated?> _tryCreateJobViaOss({
    required String token,
    required List<_PreparedOcrImage> images,
    bool Function()? isCancelled,
  }) async {
    if (images.any(
      (img) => img.bytes.isEmpty || img.bytes.length > maxDirectUploadBytes,
    )) {
      return null;
    }

    final grantResp = await ApiClient.post(
      Uri.parse(ApiUrls.MaimaiHubOcrUploadGrantsUrl),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'files': [
          for (final img in images)
            {
              'filename': img.filename,
              'contentType': img.contentType,
              'sizeBytes': img.bytes.length,
            },
        ],
      }),
      timeout: _controlTimeout,
    );

    // 服务端未开启 OSS 直传时自动回退 multipart。
    if (grantResp.statusCode == 404 || grantResp.statusCode == 501) {
      return null;
    }
    if (grantResp.statusCode < 200 || grantResp.statusCode >= 300) {
      throw MaimaiHubOcrException(
        _describeError(grantResp.statusCode, _decodeBody(grantResp)),
        loginRequired: grantResp.statusCode == 401,
      );
    }

    final parsedGrants = _parseUploadGrants(_decodeBody(grantResp), images.length);
    if (parsedGrants == null) {
      // 响应结构不符合预期时按上游约定回退 multipart。
      return null;
    }

    await _uploadAllToOss(
      grants: parsedGrants.grants,
      images: images,
      isCancelled: isCancelled,
    );

    _checkCancelled(isCancelled);
    final commitResp = await ApiClient.post(
      Uri.parse(ApiUrls.MaimaiHubOcrJobsFromOssUrl),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'jobId': parsedGrants.jobId,
        'objects': [
          for (final g in parsedGrants.grants)
            {
              'index': g.index,
              'filename': g.filename,
              'contentType': g.contentType,
              'objectKey': g.objectKey,
            },
        ],
      }),
      timeout: _controlTimeout,
    );
    final commitText = _decodeBody(commitResp);
    if (commitResp.statusCode < 200 || commitResp.statusCode >= 300) {
      throw MaimaiHubOcrException(
        _describeError(commitResp.statusCode, commitText),
        loginRequired: commitResp.statusCode == 401,
      );
    }
    return _parseJobCreated(commitText);
  }

  ({String jobId, List<_OcrUploadGrant> grants})? _parseUploadGrants(
    String rawBody,
    int imageCount,
  ) {
    final decoded = _tryDecodeMap(rawBody);
    if (decoded == null) return null;
    final jobId = decoded['jobId'];
    final rawGrants = decoded['grants'];
    if (jobId is! String || jobId.isEmpty || rawGrants is! List || rawGrants.isEmpty) {
      return null;
    }

    final grants = <_OcrUploadGrant>[];
    final seenIndices = <int>{};
    for (final entry in rawGrants) {
      if (entry is! Map) return null;
      final index = (entry['index'] as num?)?.toInt();
      final filename = entry['filename'];
      final contentType = entry['contentType'];
      final objectKey = entry['objectKey'];
      final uploadUrl = entry['uploadUrl'];
      final rawFields = entry['fields'];
      if (index == null ||
          index < 0 ||
          index >= imageCount ||
          !seenIndices.add(index) ||
          filename is! String ||
          filename.isEmpty ||
          contentType is! String ||
          contentType.isEmpty ||
          objectKey is! String ||
          objectKey.isEmpty ||
          uploadUrl is! String ||
          uploadUrl.isEmpty ||
          rawFields is! Map) {
        return null;
      }
      final uri = Uri.tryParse(uploadUrl);
      if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
        return null;
      }
      final fields = <String, String>{};
      for (final kv in rawFields.entries) {
        if (kv.key is! String || kv.value is! String) return null;
        fields[kv.key as String] = kv.value as String;
      }
      grants.add(
        _OcrUploadGrant(
          index: index,
          filename: filename,
          contentType: contentType,
          objectKey: objectKey,
          uploadUrl: uploadUrl,
          fields: fields,
        ),
      );
    }
    return (jobId: jobId, grants: grants);
  }

  Future<void> _uploadAllToOss({
    required List<_OcrUploadGrant> grants,
    required List<_PreparedOcrImage> images,
    bool Function()? isCancelled,
  }) async {
    var cursor = 0;
    final workerCount = math.min(_ossUploadConcurrency, grants.length);
    await Future.wait(
      List.generate(workerCount, (_) async {
        while (cursor < grants.length) {
          _checkCancelled(isCancelled);
          final grant = grants[cursor++];
          final image = images[grant.index];
          // 严禁把 Score Hub 的 Authorization 头带给阿里云 OSS。
          final resp = await ApiClient.postMultipart(
            Uri.parse(grant.uploadUrl),
            fields: grant.fields,
            byteFiles: [
              (
                field: 'file',
                bytes: image.bytes,
                filename: grant.filename,
                contentType: MediaType.parse(grant.contentType),
              ),
            ],
            timeout: _ossUploadTimeout,
          );
          if (resp.statusCode < 200 || resp.statusCode >= 300) {
            final ossDetail = _extractOssError(_decodeBody(resp));
            final suffix = ossDetail.isEmpty ? '' : '：$ossDetail';
            // OSS 的 403/401 代表上传凭证问题，绝不能误标为 Score Hub 登录过期。
            throw MaimaiHubOcrException(
              appL10n.svcRecognitionFailedHTTPP0P1(
                resp.statusCode.toString(),
                suffix,
              ),
              loginRequired: false,
            );
          }
        }
      }),
    );
  }

  /// OSS 未启用或文件超 4 MiB 时回退 multipart 任务接口；若该接口不存在（404）再兜底旧同步接口。
  Future<({_OcrJobCreated? created, MaimaiHubOcrBatch? batch})>
      _createMultipartJobOrSyncRecognize({
    required String token,
    required List<_PreparedOcrImage> images,
    bool Function()? isCancelled,
  }) async {
    final byteFiles = [
      for (final img in images)
        (
          field: 'images',
          bytes: img.bytes,
          filename: img.filename,
          contentType: MediaType.parse(img.contentType),
        ),
    ];
    final jobResp = await ApiClient.postMultipart(
      Uri.parse(ApiUrls.MaimaiHubOcrJobsUrl),
      byteFiles: byteFiles,
      headers: {'Authorization': 'Bearer $token'},
      timeout: _multipartTimeout,
    );

    if (jobResp.statusCode == 404) {
      _checkCancelled(isCancelled);
      final syncResp = await ApiClient.postMultipart(
        Uri.parse(ApiUrls.MaimaiHubOcrRecognizeUrl),
        byteFiles: byteFiles,
        headers: {'Authorization': 'Bearer $token'},
        timeout: _multipartTimeout,
      );
      final syncText = _decodeBody(syncResp);
      if (syncResp.statusCode < 200 || syncResp.statusCode >= 300) {
        throw MaimaiHubOcrException(
          _describeError(syncResp.statusCode, syncText),
          loginRequired: syncResp.statusCode == 401,
        );
      }
      final body = _tryDecodeMap(syncText);
      if (body == null) {
        throw MaimaiHubOcrException(
          appL10n.svcCouldNotParseTheRecognitionResultJSON('invalid JSON'),
        );
      }
      return (created: null, batch: MaimaiHubOcrBatch.fromJson(body));
    }

    final jobText = _decodeBody(jobResp);
    if (jobResp.statusCode < 200 || jobResp.statusCode >= 300) {
      throw MaimaiHubOcrException(
        _describeError(jobResp.statusCode, jobText),
        loginRequired: jobResp.statusCode == 401,
      );
    }
    return (created: _parseJobCreated(jobText), batch: null);
  }

  _OcrJobCreated _parseJobCreated(String rawBody) {
    final decoded = _tryDecodeMap(rawBody);
    final jobId = decoded?['jobId'];
    final status = decoded?['status'];
    final totalImages = (decoded?['totalImages'] as num?)?.toInt();
    final completedImages = (decoded?['completedImages'] as num?)?.toInt() ?? 0;
    if (jobId is! String ||
        jobId.isEmpty ||
        status is! String ||
        status.isEmpty ||
        totalImages == null ||
        totalImages <= 0) {
      throw MaimaiHubOcrException(appL10n.svcTheOCRServiceReturnedAResultThat);
    }
    return _OcrJobCreated(
      jobId: jobId,
      status: status,
      totalImages: totalImages,
      completedImages: completedImages,
    );
  }

  Future<MaimaiHubOcrBatch> _pollJob({
    required String token,
    required _OcrJobCreated created,
    void Function(MaimaiHubOcrProgress progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    onProgress?.call(
      MaimaiHubOcrProgress(
        status: created.status,
        completedImages: created.completedImages,
        totalImages: created.totalImages,
      ),
    );

    final pollInterval = debugPollInterval ?? _defaultPollInterval;
    final maxDuration = debugMaxPollDuration ?? _defaultMaxPollDuration;
    final deadline = DateTime.now().add(maxDuration);
    final jobUri = Uri.parse(
      '${ApiUrls.MaimaiHubOcrJobsUrl}/${Uri.encodeComponent(created.jobId)}',
    );
    var consecutiveErrors = 0;

    while (DateTime.now().isBefore(deadline)) {
      _checkCancelled(isCancelled);
      await Future<void>.delayed(pollInterval);
      _checkCancelled(isCancelled);

      final http.Response resp;
      try {
        resp = await ApiClient.get(
          jobUri,
          headers: {'Authorization': 'Bearer $token'},
          timeout: _pollRequestTimeout,
        );
      } catch (e) {
        _checkCancelled(isCancelled);
        consecutiveErrors += 1;
        if (consecutiveErrors >= _maxConsecutivePollErrors) {
          throw MaimaiHubOcrException(
            appL10n.svcRecognitionRequestFailedP0(e.toString()),
          );
        }
        continue;
      }

      if (resp.statusCode == 502 ||
          resp.statusCode == 503 ||
          resp.statusCode == 504) {
        consecutiveErrors += 1;
        if (consecutiveErrors >= _maxConsecutivePollErrors) {
          throw MaimaiHubOcrException(
            _describeError(resp.statusCode, _decodeBody(resp)),
          );
        }
        continue;
      }

      final text = _decodeBody(resp);
      if (resp.statusCode < 200 || resp.statusCode >= 300) {
        throw MaimaiHubOcrException(
          _describeError(resp.statusCode, text),
          loginRequired: resp.statusCode == 401,
        );
      }

      consecutiveErrors = 0;
      final body = _tryDecodeMap(text);
      final status = body?['status'];
      final completedImages = (body?['completedImages'] as num?)?.toInt() ?? 0;
      final totalImages =
          (body?['totalImages'] as num?)?.toInt() ?? created.totalImages;
      if (body == null || status is! String || status.isEmpty) {
        throw MaimaiHubOcrException(appL10n.svcTheOCRServiceReturnedAResultThat);
      }

      onProgress?.call(
        MaimaiHubOcrProgress(
          status: status,
          completedImages: completedImages,
          totalImages: totalImages,
        ),
      );

      if (status == 'completed') {
        if (body['results'] is! List) {
          throw MaimaiHubOcrException(appL10n.svcTheOCRServiceReturnedAResultThat);
        }
        return MaimaiHubOcrBatch.fromJson({'results': body['results']});
      }
      if (status == 'failed') {
        final errText = body['error'];
        throw MaimaiHubOcrException(
          errText is String && errText.trim().isNotEmpty
              ? errText.trim()
              : _describeError(502, ''),
        );
      }
    }

    throw MaimaiHubOcrException(appL10n.svcOCRRecognitionTimedOutTryAgainLater);
  }

  String _decodeBody(http.Response resp) =>
      utf8.decode(resp.bodyBytes, allowMalformed: true);

  Map<String, dynamic>? _tryDecodeMap(String raw) {
    if (raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
    return null;
  }

  /// 从阿里云 OSS XML 错误响应中提取 `<Code>` 与 `<Message>`。
  String _extractOssError(String body) {
    final trimmed = body.trim();
    if (trimmed.isEmpty) return '';
    final codeMatch = RegExp(r'<Code>([^<]+)</Code>').firstMatch(trimmed);
    final msgMatch = RegExp(r'<Message>([^<]+)</Message>').firstMatch(trimmed);
    final parts = <String>[
      if (codeMatch != null) codeMatch.group(1)!.trim(),
      if (msgMatch != null) msgMatch.group(1)!.trim(),
    ].where((s) => s.isNotEmpty).toList();
    if (parts.isNotEmpty) return parts.join(': ');
    return trimmed.length > 120 ? '${trimmed.substring(0, 120)}…' : trimmed;
  }

  /// 把 HTTP 状态码翻译成可读文案
  String _describeError(int status, String body) {
    final detail = _extractMessage(body);
    switch (status) {
      case 400:
        return appL10n.svcNoImagesOrTooManyImagesP0(
          detail.isEmpty ? '' : '：$detail',
        );
      case 401:
        return appL10n.svcYourSignInHasExpiredSignIn;
      case 413:
        return appL10n.svcAnImageExceedsThe8MiBLimit;
      case 415:
        return appL10n.svcUnsupportedImageFormatOnlyJPEGPNGWebP;
      case 429:
        return detail.isEmpty
            ? appL10n.svcTooManyRequestsTryAgainLater
            : detail;
      case 502:
        return appL10n.svcTheOCRServiceReturnedAResultThat;
      case 503:
        return appL10n.svcTheOCRServiceIsUnavailableTryAgain;
      case 504:
        return appL10n.svcOCRRecognitionTimedOutTryAgainLater;
      default:
        return appL10n.svcRecognitionFailedHTTPP0P1(
          status.toString(),
          detail.isEmpty ? '' : '：$detail',
        );
    }
  }

  /// 从后端错误体里取可读信息（NestJS 用 message，FastAPI 用 detail）
  String _extractMessage(String body) {
    if (body.isEmpty) return '';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        final m = decoded['message'] ?? decoded['detail'];
        if (m is String) return m;
        if (m is List && m.isNotEmpty) return m.first.toString();
      }
    } catch (_) {
      // 非 JSON，截断原始文本
    }
    return body.length > 120 ? '${body.substring(0, 120)}…' : body;
  }
}

class MaimaiHubOcrException implements Exception {
  final String message;

  /// 登录态缺失或失效；页面据此刷新登录提示，不再按文案判断。
  final bool loginRequired;

  /// 调用方通过 `isCancelled` 主动取消本次识别（例如离页、重置或换图）。
  final bool cancelled;

  MaimaiHubOcrException(
    this.message, {
    this.loginRequired = false,
    this.cancelled = false,
  });

  @override
  String toString() => 'MaimaiHubOcrException: $message';
}
