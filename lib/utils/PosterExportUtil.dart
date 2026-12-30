import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/AppMessages.dart';
import 'AppError.dart';
import 'AppTaskActivity.dart';
import 'CoverUtil.dart';
import 'ExportDiagnostics.dart';
import 'ExportImageTheme.dart';
import 'ExportPathUtil.dart';
import 'ExportUserInfoWidget.dart';
import 'ImageEncodeUtil.dart';
import 'PhotoLibrary.dart';

class GallerySaveResult {
  /// iOS 返回逻辑文件名，Android 可能返回内容 URI，不保证能通过文件系统读取。
  final File file;
  final bool savedToGallery;
  final bool usedPrivateFallback;

  const GallerySaveResult(
    this.file, {
    required this.savedToGallery,
    required this.usedPrivateFallback,
  });
}

/// 通用长图海报离线渲染与相册/目录保存工具，供各模块图片导出服务共用。
class PosterExportUtil {
  PosterExportUtil._();

  static ExportImageTheme themeFor(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? ExportImageTheme.dark
          : ExportImageTheme.light;

  /// 兼容已有导出流程，返回读取权限状态。Android 10 起可直接写入自己的图片。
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
    try {
      for (final permission in permissions) {
        if (await permission.status.isGranted) return true;
      }
      final results = await permissions.request();
      return results.values.any((status) => status.isGranted);
    } catch (e) {
      debugPrint('[PosterExport] 无法获取存储权限状态: $e');
      return false;
    }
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

  /// 直接保存图片并报告实际去向。iOS 由照片图库管理文件，临时副本会被清理。
  static Future<GallerySaveResult> saveGalleryImage(
    Uint8List bytes, {
    required String fileName,
    String logTag = 'GallerySave',
    ExportDiagnostics? log,
  }) =>
      AppTaskActivity.run(() async {
        if (Platform.isIOS) {
          try {
            await PhotoLibrary.saveBytes(bytes, fileName);
          } catch (e) {
            throw AppError(
              code: 'EXP-PHOTO-LIBRARY',
              stage: '保存到照片图库',
              userMessage: PhotoLibrary.failureMessage(e),
            );
          }
          return GallerySaveResult(File(fileName),
              savedToGallery: true, usedPrivateFallback: false);
        }
        return _saveGalleryOrFile(bytes, fileName, true, logTag, log);
      });

  /// 保存到系统相册，失败时直接写 `Pictures` 目录，仍不可写再写应用文档目录。
  ///
  /// 与 [saveImageBytes] 只差回退位置：这些导出一直以 `Pictures` 兜底，iOS 上存在
  /// 文档根目录，供后台导出服务稍后写入照片图库。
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
    final result =
        await _saveGalleryOrFile(bytes, fileName, hasPermission, logTag, log);
    return result.file;
  }

  static Future<GallerySaveResult> _saveGalleryOrFile(
    Uint8List bytes,
    String fileName,
    bool hasPermission,
    String logTag,
    ExportDiagnostics? log,
  ) async {
    final saved = await _saveViaMediaStore(bytes, fileName, hasPermission,
        logTag: logTag, log: log);
    if (saved != null) {
      return GallerySaveResult(saved,
          savedToGallery: true, usedPrivateFallback: false);
    }

    Future<GallerySaveResult> write(Directory directory, bool gallery) async {
      if (!await directory.exists()) await directory.create(recursive: true);
      final file = File('${directory.path}${Platform.pathSeparator}$fileName');
      await _step(log, '备用路径文件写入', () => file.writeAsBytes(bytes, flush: true));
      if (gallery) {
        await _step(log, '相册扫描 MediaScanner',
            () => ExportPathUtil.notifyMediaScanner(file));
      }
      return GallerySaveResult(file,
          savedToGallery: gallery, usedPrivateFallback: !gallery);
    }

    if (Platform.isAndroid) {
      try {
        final pictures = await _writablePictures(logTag, log);
        if (pictures != null) return await write(pictures, true);
      } catch (e) {
        debugPrint('[$logTag] Pictures 写入失败: $e');
      }
    }
    try {
      final directory = await _privateDirectory(logTag);
      if (directory != null) return await write(directory, false);
    } catch (e) {
      debugPrint('[$logTag] 应用目录写入失败: $e');
    }
    throw AppError(
      code: 'EXP-NO-STORAGE-DIR',
      stage: '保存图片',
      userMessage: appL10n.errExportNoStorageDir,
      suggestion: appL10n.errSuggestionCheckStorage,
    );
  }

  static String _timestampedName(String prefix, String extension) =>
      '${prefix}_${DateTime.now().millisecondsSinceEpoch}.$extension';

  static Future<T> _step<T>(
          ExportDiagnostics? log, String stage, Future<T> Function() action) =>
      log == null ? action() : log.step(stage, action);

  /// 保留旧权限参数以兼容调用方，是否可写由 MediaStore 判定。
  static Future<File?> _saveViaMediaStore(
    Uint8List bytes,
    String fileName,
    bool hasPermission, {
    required String logTag,
    ExportDiagnostics? log,
  }) async {
    if (!Platform.isAndroid) return null;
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
    if (galleryPath == null || galleryPath.trim().isEmpty) return null;
    final file = File(galleryPath);
    if (galleryPath.startsWith('content://')) return file;
    await _step(log, '相册扫描 MediaScanner',
        () => ExportPathUtil.notifyMediaScanner(file));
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
