import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/AppMessages.dart';
import 'AppError.dart';
import 'CoverUtil.dart';
import 'ExportDiagnostics.dart';
import 'ExportImageTheme.dart';
import 'ExportPathUtil.dart';
import 'ExportUserInfoWidget.dart';
import 'ImageEncodeUtil.dart';

/// 通用长图海报离线渲染与相册/目录保存工具，供各模块图片导出服务共用。
class PosterExportUtil {
  PosterExportUtil._();

  static ExportImageTheme themeFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? ExportImageTheme.dark
          : ExportImageTheme.light;

  /// 任意一项权限已授予或本次获准，就可以写相册。
  ///
  /// iOS 固定返回 false：先存到应用文档，再由 `BackgroundExport` 写入照片图库。
  /// [includeVideos] 为 true 时一并申请视频权限（Best50、成绩进度、歌曲信息等导出沿用）。
  static Future<bool> requestStoragePermission(
      {bool includeVideos = false}) async {
    if (Platform.isIOS) return false;
    final permissions = [
      Permission.storage,
      Permission.photos,
      if (includeVideos) Permission.videos,
    ];
    for (final permission in permissions) {
      if (await permission.status.isGranted) return true;
    }
    final results = await permissions.request();
    return results.values.any((status) => status.isGranted);
  }

  static Future<void> precacheCovers(
      BuildContext context, Iterable<String> songIds) async {
    final ids = {
      for (final id in songIds)
        if (id.trim().isNotEmpty) id.trim(),
    };
    await Future.wait([
      ExportUserInfoWidget.precacheFrame(context),
      for (final id in ids)
        CoverUtil.resolveCoverProvider(id)
            .then((provider) =>
                context.mounted ? precacheImage(provider, context) : null)
            .catchError((_) {}),
    ]).timeout(const Duration(seconds: 6), onTimeout: () => const []);
  }

  static Future<File?> captureAndSave(
    BuildContext context, {
    required double width,
    required String filePrefix,
    required String subDir,
    required Iterable<String> songIds,
    required WidgetBuilder builder,
    Best50ExportBackground background = Best50ExportBackground.none,
    int? jpegQuality,
    Duration settle = const Duration(milliseconds: 500),
    String logTag = 'PosterExport',
  }) async {
    OverlayEntry? overlayEntry;
    var overlayInserted = false;
    try {
      final hasPermission = await requestStoragePermission();
      if (context.mounted) {
        await Future.wait([
          precacheCovers(context, songIds),
          background.precache(context),
        ]);
      }
      if (!context.mounted) return null;

      final globalKey = GlobalKey();
      overlayEntry = OverlayEntry(
        builder: (overlayContext) => Positioned(
          left: -9999,
          top: -9999,
          width: width,
          child: Material(
            type: MaterialType.transparency,
            child: RepaintBoundary(
              key: globalKey,
              child: builder(overlayContext),
            ),
          ),
        ),
      );
      Overlay.of(context).insert(overlayEntry);
      overlayInserted = true;
      await ImageEncodeUtil.waitForRender(settle: settle);

      final boundary = globalKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        overlayEntry.remove();
        overlayInserted = false;
        return null;
      }
      final encoded = await ImageEncodeUtil.encodeBoundary(
        boundary,
        jpegQuality: jpegQuality,
      );
      overlayEntry.remove();
      overlayInserted = false;
      return await saveImageBytes(
        encoded.bytes,
        hasPermission,
        filePrefix: filePrefix,
        subDir: subDir,
        extension: encoded.extension,
        logTag: logTag,
      );
    } catch (e) {
      debugPrint('[$logTag] 导出失败: $e');
      if (overlayInserted) overlayEntry?.remove();
      return null;
    }
  }

  /// 保存到系统相册，失败时写入公开导出目录 `Download/ChiffonMai/<subDir>`。
  static Future<File> saveImageBytes(
    Uint8List bytes,
    bool hasPermission, {
    required String filePrefix,
    required String subDir,
    String extension = 'png',
    String logTag = 'PosterExport',
  }) async {
    final fileName = _timestampedName(filePrefix, extension);
    return await _saveViaMediaStore(bytes, fileName, hasPermission,
            logTag: logTag) ??
        await ExportPathUtil.writeExportFile(
          fileName: fileName,
          bytes: bytes,
          subDir: subDir,
        );
  }

  /// 保存到系统相册，失败时直接写 `Pictures` 目录，仍不可写再写应用文档目录。
  ///
  /// 与 [saveImageBytes] 只差回退位置：这些导出一直以 `Pictures` 兜底，iOS 上存在
  /// 文档根目录。没有任何可用目录时抛 `EXP-NO-STORAGE-DIR`，写文件失败原样抛出。
  /// [log] 非空时记录各保存阶段，供导出诊断定位卡点。
  static Future<File> saveImageToGallery(
    Uint8List bytes,
    bool hasPermission, {
    required String filePrefix,
    String extension = 'png',
    String logTag = 'PosterExport',
    ExportDiagnostics? log,
  }) async {
    final fileName = _timestampedName(filePrefix, extension);
    final saved = await _saveViaMediaStore(bytes, fileName, hasPermission,
        logTag: logTag, log: log);
    if (saved != null) return saved;

    final directory =
        (hasPermission ? await _writablePictures(logTag, log) : null) ??
            await _privateDirectory(logTag);
    if (directory == null) {
      throw AppError(
        code: 'EXP-NO-STORAGE-DIR',
        stage: '选择导出目录',
        userMessage: appL10n.errExportNoStorageDir,
        suggestion: appL10n.errSuggestionCheckStorage,
      );
    }
    if (!directory.existsSync()) directory.createSync(recursive: true);
    final file = File('${directory.path}/$fileName');
    await _step(log, '备用路径文件写入', () => file.writeAsBytes(bytes));
    await _step(
        log, '相册扫描 MediaScanner', () => ExportPathUtil.notifyMediaScanner(file));
    debugPrint('[$logTag] 图片已写入文件: ${file.path}');
    return file;
  }

  static String _timestampedName(String prefix, String extension) =>
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$extension';

  static Future<T> _step<T>(
          ExportDiagnostics? log, String stage, Future<T> Function() action) =>
      log == null ? action() : log.step(stage, action);

  /// 通过 MediaStore 写入相册并通知扫描；非 Android、无权限或写入失败时返回 null。
  static Future<File?> _saveViaMediaStore(
    Uint8List bytes,
    String fileName,
    bool hasPermission, {
    required String logTag,
    ExportDiagnostics? log,
  }) async {
    if (!Platform.isAndroid || !hasPermission) return null;
    String? galleryPath;
    try {
      const channel = MethodChannel('com.example.app/media_store');
      galleryPath = await _step(
          log,
          'MediaStore相册写入',
          () => channel.invokeMethod<String>('saveImage', {
                'imageBytes': bytes,
                'fileName': fileName,
              }));
    } catch (e) {
      debugPrint('[$logTag] MediaStore 保存失败: $e');
    }
    log?.note('MediaStore写入返回=${galleryPath ?? "空，改走文件写入"}');
    if (galleryPath == null) return null;
    final file = File(galleryPath);
    await _step(
        log, '相册扫描 MediaScanner', () => ExportPathUtil.notifyMediaScanner(file));
    return file;
  }

  /// 系统 `Pictures` 目录，不可用时返回 null。
  static Future<Directory?> _writablePictures(
      String logTag, ExportDiagnostics? log) async {
    try {
      final pictures = Directory('/storage/emulated/0/Pictures');
      if (!pictures.existsSync()) pictures.createSync(recursive: true);
      // 目录存在不代表可写，用探针文件实测。
      await _step(log, '探测Pictures目录可写性', () async {
        final probe = File('${pictures.path}/'
            'test_write_${DateTime.now().millisecondsSinceEpoch}.tmp');
        await probe.writeAsString('test');
        await probe.delete();
      });
      return pictures;
    } catch (e) {
      debugPrint('[$logTag] Pictures 目录不可用: $e');
      return null;
    }
  }

  /// 应用文档目录，取不到时退到应用外部存储目录。
  static Future<Directory?> _privateDirectory(String logTag) async {
    try {
      return await getApplicationDocumentsDirectory();
    } catch (e) {
      debugPrint('[$logTag] 应用文档目录不可用: $e');
    }
    try {
      return await getExternalStorageDirectory();
    } catch (e) {
      debugPrint('[$logTag] 外部存储目录不可用: $e');
      return null;
    }
  }
}
