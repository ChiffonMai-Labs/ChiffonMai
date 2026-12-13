import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../System/AppFontService.dart';

class _DigestAccumulator implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}

class _FontAssetSpec {
  const _FontAssetSpec({
    required this.familyName,
    required this.fileName,
    required this.url,
  });

  final String familyName;
  final String fileName;
  final String url;
}

/// 副屏搭配预览专用机台字体（FOT-NewRodin Pro EB.otf + SEGA_MARUGOTHICDB.ttf）的
/// 按需下载与持久化服务。
///
/// 字体文件由自家后端托管，不随 APK/IPA 打包；用户首次使用本页面时询问是否下载，
/// 拒绝或下载前自动回退 App 主题字体（Outfit + 思源黑体）。
class SubMonitorFontService extends ChangeNotifier {
  SubMonitorFontService._();
  static final SubMonitorFontService instance = SubMonitorFontService._();

  static const String familyName = 'SubMonitorRodin';
  static const String fileName = 'FOT-NewRodin-Pro-EB.otf';
  static const String maruFamilyName = 'SubMonitorMaruGothic';
  static const String maruFileName = 'SEGA-MaruGothicDB.ttf';

  static const String promptedPrefKey = 'submonitor_rodin_font_prompted_v1';
  static const int minValidBytes = 1024 * 1024;
  static const int maxValidBytes = 32 * 1024 * 1024;

  static const _rodinSpec = _FontAssetSpec(
    familyName: familyName,
    fileName: fileName,
    url: ApiUrls.SubMonitorRodinFontUrl,
  );
  static const _maruSpec = _FontAssetSpec(
    familyName: maruFamilyName,
    fileName: maruFileName,
    url: ApiUrls.SubMonitorMaruGothicFontUrl,
  );

  bool _rodinLoaded = false;
  bool _maruLoaded = false;
  bool _downloading = false;
  double? _downloadProgress;
  Future<bool>? _inFlight;

  bool get isLoaded => _rodinLoaded && _maruLoaded;
  bool get isPartiallyLoaded => _rodinLoaded || _maruLoaded;
  bool get isRodinLoaded => _rodinLoaded;
  bool get isMaruLoaded => _maruLoaded;
  bool get isDownloading => _downloading;
  double? get downloadProgress => _downloadProgress;

  /// 已加载时返回机台标题粗体字体家族名，否则返回 null（由画布回退至 App 字体）。
  String? get effectiveFontFamily => _rodinLoaded ? familyName : null;

  /// 已加载时返回机台圆体（昵称/称号/CREDIT/版本/圈子）家族名；
  /// 若暂缺圆体则优先回退到机台粗体或 App 字体。
  String? get effectiveMaruFontFamily =>
      _maruLoaded ? maruFamilyName : effectiveFontFamily;

  Future<File> _resolveTargetFile(String targetFileName) async {
    final base = await getApplicationSupportDirectory();
    return File('${base.path}/fonts/$targetFileName');
  }

  Future<bool> hasPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(promptedPrefKey) ?? false;
  }

  Future<void> markPrompted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(promptedPrefKey, true);
  }

  Future<bool> _validateAndRegister(
    File file,
    String targetFamily, {
    String? expectedSha256,
    int? expectedSize,
  }) async {
    if (!await file.exists()) return false;
    final stat = await file.stat();
    if (stat.size < minValidBytes || stat.size > maxValidBytes) {
      return false;
    }
    if (expectedSize != null && stat.size != expectedSize) {
      return false;
    }

    final bytes = await file.readAsBytes();
    if (bytes.length < minValidBytes ||
        bytes.length > maxValidBytes ||
        !AppFontService.hasValidFontMagic(bytes)) {
      return false;
    }

    if (expectedSha256 != null && expectedSha256.isNotEmpty) {
      final digestSink = _DigestAccumulator();
      final input = sha256.startChunkedConversion(digestSink);
      input.add(bytes);
      input.close();
      final actualSha = digestSink.value?.toString().toLowerCase();
      if (actualSha != expectedSha256.toLowerCase()) {
        return false;
      }
    }

    final loader = FontLoader(targetFamily);
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
    return true;
  }

  Future<bool> _loadCachedSpec(_FontAssetSpec spec) async {
    try {
      final file = await _resolveTargetFile(spec.fileName);
      if (!await file.exists()) return false;
      final ok = await _validateAndRegister(file, spec.familyName);
      if (ok) return true;
      await file.delete().catchError((_) => file);
    } catch (e) {
      debugPrint('[SubMonitorFont] 读取本地缓存字体失败(${spec.fileName}): $e');
    }
    return false;
  }

  /// 仅检查本地已缓存的机台字体；存在且有效时立即注册。仅当两套字体都就绪时返回 true。
  Future<bool> loadCachedIfPresent() async {
    var changed = false;
    if (!_rodinLoaded) {
      final ok = await _loadCachedSpec(_rodinSpec);
      if (ok) {
        _rodinLoaded = true;
        changed = true;
      }
    }
    if (!_maruLoaded) {
      final ok = await _loadCachedSpec(_maruSpec);
      if (ok) {
        _maruLoaded = true;
        changed = true;
      }
    }
    if (changed) notifyListeners();
    return isLoaded;
  }

  /// 从自家服务器补全下载缺失的机台字体（FOT-NewRodin Pro EB + SEGA_MARUGOTHICDB），校验后持久化并注册。
  Future<bool> downloadAndLoad() {
    if (isLoaded) return Future.value(true);
    final running = _inFlight;
    if (running != null) return running;
    final task = _doDownloadAll();
    _inFlight = task;
    return task.whenComplete(() {
      if (identical(_inFlight, task)) {
        _inFlight = null;
      }
    });
  }

  Future<bool> _downloadSingle(
    _FontAssetSpec spec, {
    required int stepIndex,
    required int totalSteps,
  }) async {
    File? tempFile;
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 15)
      ..autoUncompress = true;

    try {
      final target = await _resolveTargetFile(spec.fileName);
      await target.parent.create(recursive: true);
      tempFile = File('${target.path}.tmp');
      if (await tempFile.exists()) {
        await tempFile.delete();
      }

      final uri = Uri.parse(spec.url);
      final request = await client.getUrl(uri).timeout(
            const Duration(seconds: 15),
          );
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'gzip');
      request.headers
          .set(HttpHeaders.userAgentHeader, 'ChiffonMai-SubMonitorFont');
      final apiKey = ApiUrls.BackendApiKey;
      if (apiKey.isNotEmpty) {
        request.headers.set('x-prober-key', apiKey);
      }

      final response = await request.close().timeout(
            const Duration(seconds: 60),
          );
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: uri);
      }

      final expectedSize =
          int.tryParse(response.headers.value('x-font-uncompressed-size') ?? '');
      final expectedSha256 =
          response.headers.value('x-font-sha256')?.trim().toLowerCase();
      final totalHint = expectedSize ??
          (response.contentLength > 0 ? response.contentLength : null);

      final sink = tempFile.openWrite();
      var received = 0;
      try {
        await for (final chunk
            in response.timeout(const Duration(seconds: 60))) {
          received += chunk.length;
          if (received > maxValidBytes) {
            throw const FormatException('Font payload exceeded size limit');
          }
          sink.add(chunk);
          if (totalHint != null && totalHint > 0) {
            final localProgress = (received / totalHint).clamp(0.0, 1.0);
            final combined =
                ((stepIndex + localProgress) / totalSteps).clamp(0.0, 1.0);
            if (_downloadProgress == null ||
                (combined - _downloadProgress!).abs() >= 0.02 ||
                combined >= 1.0) {
              _downloadProgress = combined;
              notifyListeners();
            }
          }
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      final valid = await _validateAndRegister(
        tempFile,
        spec.familyName,
        expectedSha256: expectedSha256,
        expectedSize: expectedSize,
      );
      if (!valid) {
        throw const FormatException('Downloaded font failed validation');
      }

      if (await target.exists()) {
        await target.delete();
      }
      await tempFile.rename(target.path);
      tempFile = null;
      return true;
    } catch (e) {
      debugPrint('[SubMonitorFont] 下载或注册机台字体失败(${spec.fileName}): $e');
      return false;
    } finally {
      client.close(force: true);
      if (tempFile != null && await tempFile.exists()) {
        await tempFile.delete().catchError((_) => tempFile!);
      }
    }
  }

  Future<bool> _doDownloadAll() async {
    _downloading = true;
    _downloadProgress = null;
    notifyListeners();

    try {
      final pending = <_FontAssetSpec>[
        if (!_rodinLoaded) _rodinSpec,
        if (!_maruLoaded) _maruSpec,
      ];
      for (var i = 0; i < pending.length; i++) {
        final spec = pending[i];
        final ok = await _downloadSingle(
          spec,
          stepIndex: i,
          totalSteps: pending.length,
        );
        if (ok) {
          if (spec.familyName == familyName) _rodinLoaded = true;
          if (spec.familyName == maruFamilyName) _maruLoaded = true;
        }
      }
      if (isLoaded) {
        _downloadProgress = 1.0;
      }
      return isLoaded;
    } finally {
      _downloading = false;
      notifyListeners();
    }
  }
}
