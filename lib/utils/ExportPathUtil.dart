import 'dart:convert';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'AppTaskActivity.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:media_scanner/media_scanner.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/AppDialogs.dart';
import '../widgets/AppToast.dart';
import '../utils/AppError.dart';

/// 统一的「公开导出目录」工具。
///
/// 目标：导出产物必须能被系统自带的文件管理器直接搜到，
/// 而不是丢在 Android/data/<包名>/files 这类私有沙箱里。
///
/// 目录策略（按优先级）：
///   1. 外部存储 `Download/ChiffonMai`（Android 最常见、最好找）
///   2. 外部存储 `Documents/ChiffonMai`
///   3. Android 字节与文本导出尝试系统下载集合，桌面端使用系统下载目录
///   4. 兜底：应用文档目录 `ChiffonMai`（iOS / 权限全部失败时）
class ExportPathUtil {
  ExportPathUtil._();

  static bool get supportsOpeningFolder =>
      Platform.isAndroid ||
      Platform.isWindows ||
      Platform.isMacOS ||
      Platform.isLinux;

  /// 打开实际保存位置的父目录，保留用户自定义的导出路径。
  static Future<bool> openContainingFolder(String filePath) async {
    if (!supportsOpeningFolder || filePath.startsWith('content://')) {
      return false;
    }
    final folder = File(filePath).absolute.parent;
    try {
      if (Platform.isAndroid) {
        return await const MethodChannel('com.example.app/export_files')
                .invokeMethod<bool>('openFolder', {'path': folder.path}) ??
            false;
      }
      return await launchUrl(folder.uri, mode: LaunchMode.externalApplication);
    } on Exception catch (error) {
      debugPrint('[ExportPathUtil] 打开文件夹失败: $error');
      return false;
    }
  }

  /// 所有导出产物统一收纳在这个名字的文件夹下，避免污染用户 Download 根目录。
  static const String appFolderName = 'ChiffonMai';

  /// 探测用临时文件名，写完即删。
  static const String _probeFileName = '.chiffonmai_write_probe';
  static const String _customRootKey = 'export_custom_root';

  static Directory? _cachedRoot;
  static String? _customRoot;
  static bool _customRootLoaded = false;

  /// 清缓存：目录探测结果在应用生命周期内复用，权限变化后可手动重置。
  static void resetCache() => _cachedRoot = null;

  static Future<void> _loadCustomRoot() async {
    if (_customRootLoaded) return;
    final prefs = await SharedPreferences.getInstance();
    _customRoot = prefs.getString(_customRootKey);
    _customRootLoaded = true;
  }

  static Future<void> _saveCustomRoot(String? path) async {
    final prefs = await SharedPreferences.getInstance();
    _customRoot = path;
    _customRootLoaded = true;
    if (path == null || path.isEmpty) {
      await prefs.remove(_customRootKey);
    } else {
      await prefs.setString(_customRootKey, path);
    }
    resetCache();
  }

  /// 在一次下载/导出前让用户确认保存位置。
  ///
  /// 默认位置仍是应用的公开目录；用户选择的目录会记住，下一次打开时可以
  /// 直接继续使用，也可以在这里恢复为应用默认目录。
  static Future<bool> prepareForExport(
    BuildContext context, {
    String? subDir,
    String title = '选择保存位置',
    bool allowPrivateFallback = true,
  }) async {
    final choice = await showDialog<_ExportPathChoice>(
      context: context,
      builder: (_) => _ExportPathPickerDialog(
        title: title,
        subDir: subDir,
        allowPrivateFallback: allowPrivateFallback,
      ),
    );
    if (choice == null) return false;
    if (choice.path != null) {
      final dir = Directory(choice.path!);
      if (!await _isWritable(dir)) {
        if (context.mounted) {
          AppToast.show(context.l10n.flowThisFolderIsNotWritableChooseAnother,
              tone: AppToastTone.warning);
        }
        return false;
      }
      await _saveCustomRoot(choice.path);
    } else {
      await _saveCustomRoot(null);
    }
    return true;
  }

  /// 返回可写的「公开根目录」（尚未拼接 ChiffonMai 子目录）。
  ///
  /// 注意这里**不包含** `getExternalStorageDirectory()`：它在 Android 上返回的是
  /// `Android/data/<包名>/files`，属于应用私有沙箱，恰恰是本次要摆脱的位置。
  /// 把它当公开目录用会让 [resolveExportDir] 以为成功了，从而吞掉给用户的提示。
  static Future<Directory?> _resolvePublicRoot() async {
    // 1) Android 外部存储固定路径：文件管理器里最直观的位置
    if (Platform.isAndroid) {
      for (final candidate in const [
        '/storage/emulated/0/Download',
        '/sdcard/Download',
        '/storage/emulated/0/Documents',
      ]) {
        final dir = Directory(candidate);
        // 只复用已存在的目录，绝不凭空创建外部存储根目录
        try {
          if (!await dir.exists()) continue;
          if (await _isWritable(dir)) return dir;
        } catch (_) {
          continue;
        }
      }
      // Android 的 path_provider 下载目录可能属于应用私有存储。
      return null;
    }

    // 2) 桌面端 / 其他平台：交给 path_provider 决定系统下载目录
    try {
      final downloads = await getDownloadsDirectory();
      if (downloads != null && await _isWritable(downloads)) return downloads;
    } catch (e) {
      debugPrint('[ExportPathUtil] getDownloadsDirectory 不可用: $e');
    }

    return null;
  }

  /// 实际写入一个探针文件来判断目录是否真的可写。
  ///
  /// Android 11+ 的分区存储会让「目录存在」和「可写」变成两回事，
  /// 只靠 exists() 判断会得到一个随后写入失败的目录。
  static Future<bool> _isWritable(Directory dir) async {
    try {
      final probe = File('${dir.path}${Platform.pathSeparator}$_probeFileName');
      await probe.writeAsString('probe', flush: true);
      await probe.delete();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// 返回导出目录（`<公开根>/ChiffonMai[/subDir]`），保证已创建。
  ///
  /// [subDir] 用于再分一层，例如 `谱面` / `收藏夹`。
  /// 公开目录全部不可写时退化为应用文档目录，并通过 [onFallback] 告知调用方，
  /// 以便在 UI 上提示用户「这个路径可能需要在文件管理器里手动找」。
  static Future<Directory> resolveExportDir({
    String? subDir,
    void Function(String fallbackPath)? onFallback,
    bool allowPrivateFallback = true,
  }) async {
    return await _resolveDirectDir(subDir) ??
        await _fallbackDir(subDir, onFallback, allowPrivateFallback);
  }

  static Directory _appDir(Directory root, String? subDir) => Directory([
        root.path,
        appFolderName,
        if (subDir != null && subDir.isNotEmpty) subDir,
      ].join(Platform.pathSeparator));

  static Future<Directory?> _resolveDirectDir(String? subDir) async {
    await _loadCustomRoot();
    if (_customRoot != null) {
      final custom = Directory(_customRoot!);
      final dir = subDir == null || subDir.isEmpty
          ? custom
          : Directory('${custom.path}${Platform.pathSeparator}$subDir');
      try {
        if (!await dir.exists()) await dir.create(recursive: true);
        if (await _isWritable(dir)) return dir;
      } catch (e) {
        debugPrint('[ExportPathUtil] 自定义目录不可写，恢复应用默认目录: $e');
      }
      await _saveCustomRoot(null);
    }

    _cachedRoot ??= await _resolvePublicRoot();

    if (_cachedRoot != null) {
      final dir = _appDir(_cachedRoot!, subDir);
      try {
        if (!await dir.exists()) await dir.create(recursive: true);
        if (await _isWritable(dir)) return dir;
      } catch (e) {
        debugPrint('[ExportPathUtil] 公开目录创建/写入失败: $e');
      }
      // 缓存失效（权限被回收等），下次重新探测
      _cachedRoot = null;
    }

    return null;
  }

  static Future<Directory> _fallbackDir(
    String? subDir,
    void Function(String)? onFallback,
    bool allowPrivateFallback,
  ) async {
    if (!allowPrivateFallback) {
      throw AppError(
        code: 'EXP-PUBLIC-DIR-UNWRITABLE',
        stage: '解析公开导出目录',
        userMessage: appL10n.flowPublicExportDirectoryIsNotWritableWriting,
        suggestion: appL10n.errSuggestionCheckStorage,
      );
    }
    final docs = await getApplicationDocumentsDirectory();
    final fallback = _appDir(docs, subDir);
    if (!await fallback.exists()) await fallback.create(recursive: true);
    // Android 的应用文档目录位于 Android/data/<包名>/files 下，文件管理器一般看不到，
    // 所以必须提示用户；iOS 的 Documents 本身就能通过「文件」App 访问，不算异常。
    if (Platform.isAndroid) onFallback?.call(fallback.path);
    return fallback;
  }

  /// Android 10 及以上通过系统下载集合写入，返回路径也可能是内容 URI。
  static Future<File?> saveToAndroidDownloads({
    required List<int> bytes,
    required String fileName,
    String? subDir,
    String? mimeType,
  }) async {
    if (!Platform.isAndroid) return null;
    try {
      const channel = MethodChannel('com.example.app/export_files');
      final path = await channel.invokeMethod<String>('saveToDownloads', {
        'bytes': bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
        'fileName': fileName,
        'subDir': subDir,
        'mimeType': mimeType,
      });
      return path == null || path.trim().isEmpty ? null : File(path);
    } catch (e) {
      debugPrint('[ExportPathUtil] 系统下载目录保存失败: $e');
      return null;
    }
  }

  /// 把字节写进公开导出目录，并通知系统媒体库刷新。
  ///
  /// 直接写文件时覆盖同名文件，系统下载集合可能自动重命名。
  static Future<File> writeExportFile({
    required String fileName,
    required List<int> bytes,
    String? subDir,
    void Function(String fallbackPath)? onFallback,
    bool allowPrivateFallback = true,
  }) =>
      AppTaskActivity.run(() async {
        var dir = await _resolveDirectDir(subDir);
        if (dir == null && Platform.isAndroid && _customRoot == null) {
          final saved = await saveToAndroidDownloads(
            bytes: bytes,
            fileName: fileName,
            subDir: subDir,
          );
          if (saved != null) {
            await notifyMediaScanner(saved);
            return saved;
          }
        }
        dir ??= await _fallbackDir(subDir, onFallback, allowPrivateFallback);
        final file = File('${dir.path}${Platform.pathSeparator}$fileName');
        await file.writeAsBytes(bytes, flush: true);
        await notifyMediaScanner(file);
        debugPrint('[ExportPathUtil] 导出成功 → ${file.path}');
        return file;
      });

  /// 按流导出大文件，失败时删除临时文件，完整写入后才发布最终文件。
  static Future<File> writeExportStream({
    required String fileName,
    required Stream<List<int>> stream,
    String? subDir,
    void Function(String fallbackPath)? onFallback,
    bool allowPrivateFallback = true,
  }) =>
      AppTaskActivity.run(() async {
        final dir = await resolveExportDir(
          subDir: subDir,
          onFallback: onFallback,
          allowPrivateFallback: allowPrivateFallback,
        );
        final target = File('${dir.path}${Platform.pathSeparator}$fileName');
        final temporary = File(
            '${target.path}.${DateTime.now().microsecondsSinceEpoch}.part');
        final sink = temporary.openWrite();
        // 立即监听文件系统错误，防止流尚在下载时出现未处理的异步异常。
        final sinkDone = sink.done.then<Object?>((_) => null,
            onError: (Object error, StackTrace _) => error);
        try {
          await sink.addStream(stream);
          await sink.flush();
          await sink.close();
          final writeError = await sinkDone;
          if (writeError != null) throw writeError;
          final file = await temporary.rename(target.path);
          await notifyMediaScanner(file);
          return file;
        } catch (_) {
          try {
            await sink.close();
          } catch (_) {}
          if (await temporary.exists()) await temporary.delete();
          rethrow;
        }
      });

  /// 同 [writeExportFile]，但由调用方直接把大文件写入 `.part` 临时路径。
  ///
  /// 适用于含大视频的流式 ZIP 打包：避免把整包读入内存，完整写入后才原子重命名，
  /// 失败时自动清理临时文件。
  static Future<File> writeExportUsingTempFile({
    required String fileName,
    required Future<void> Function(String tempPath) write,
    String? subDir,
    void Function(String fallbackPath)? onFallback,
    bool allowPrivateFallback = true,
  }) =>
      AppTaskActivity.run(() async {
        final dir = await resolveExportDir(
          subDir: subDir,
          onFallback: onFallback,
          allowPrivateFallback: allowPrivateFallback,
        );
        final target = File('${dir.path}${Platform.pathSeparator}$fileName');
        final temporary = File(
            '${target.path}.${DateTime.now().microsecondsSinceEpoch}.part');
        try {
          await write(temporary.path);
          final file = await temporary.rename(target.path);
          await notifyMediaScanner(file);
          debugPrint('[ExportPathUtil] 导出成功 → ${file.path}');
          return file;
        } catch (_) {
          try {
            if (await temporary.exists()) await temporary.delete();
          } catch (_) {}
          rethrow;
        }
      });

  /// 同 [writeExportFile]，但写入文本。
  static Future<File> writeExportTextFile({
    required String fileName,
    required String content,
    String? subDir,
    void Function(String fallbackPath)? onFallback,
    bool allowPrivateFallback = true,
  }) =>
      writeExportFile(
        fileName: fileName,
        bytes: utf8.encode(content),
        subDir: subDir,
        onFallback: onFallback,
        allowPrivateFallback: allowPrivateFallback,
      );

  /// 通知系统扫描新文件，否则部分文件管理器要等重启才能看到。
  static Future<void> notifyMediaScanner(File file) async {
    if (file.path.startsWith('content://')) return;
    if (!Platform.isAndroid) return;
    try {
      await MediaScanner.loadMedia(path: file.path);
    } catch (e) {
      debugPrint('[ExportPathUtil] 媒体扫描通知失败（不影响文件已落盘）: $e');
    }
  }

  /// 清理文件名中的非法字符。
  static String sanitizeFileName(String raw, {String fallback = 'export'}) {
    final cleaned = raw
        .replaceAll(RegExp(r'[\\/:*?"<>|\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    // Windows/部分文件系统不允许结尾的点或空格
    final trimmed = cleaned.replaceAll(RegExp(r'[. ]+$'), '');
    if (trimmed.isEmpty) return fallback;
    // 防御超长文件名（多数文件系统上限 255 字节）
    return trimmed.length > 80 ? trimmed.substring(0, 80) : trimmed;
  }
}

class _ExportPathChoice {
  final String? path;
  const _ExportPathChoice.defaultPath() : path = null;
  const _ExportPathChoice.custom(this.path);
}

/// 导出保存位置选择弹窗：先立即展示弹窗，再在内部异步解析当前有效导出路径。
class _ExportPathPickerDialog extends StatefulWidget {
  final String title;
  final String? subDir;
  final bool allowPrivateFallback;

  const _ExportPathPickerDialog({
    required this.title,
    required this.allowPrivateFallback,
    this.subDir,
  });

  @override
  State<_ExportPathPickerDialog> createState() =>
      _ExportPathPickerDialogState();
}

class _ExportPathPickerDialogState extends State<_ExportPathPickerDialog> {
  String? _currentPath;

  @override
  void initState() {
    super.initState();
    _resolveCurrentPath();
  }

  Future<void> _resolveCurrentPath() async {
    final sub = widget.subDir;
    final suffix =
        sub == null || sub.isEmpty ? '' : '${Platform.pathSeparator}$sub';
    String? path;
    try {
      await ExportPathUtil._loadCustomRoot();
      final custom = ExportPathUtil._customRoot;
      if (custom != null && custom.isNotEmpty) {
        path = '$custom$suffix';
      } else {
        final root = await ExportPathUtil._resolvePublicRoot();
        if (root != null) path = ExportPathUtil._appDir(root, sub).path;
      }
    } catch (e) {
      debugPrint('[ExportPathUtil] 解析公开保存位置失败: $e');
    }
    if (path == null && Platform.isAndroid) {
      path = 'Download/${ExportPathUtil.appFolderName}$suffix (MediaStore)';
    } else if (path == null && widget.allowPrivateFallback) {
      try {
        final docs = await getApplicationDocumentsDirectory();
        path = ExportPathUtil._appDir(docs, sub).path;
      } catch (e) {
        debugPrint('[ExportPathUtil] 读取文档目录失败: $e');
      }
    }
    if (!mounted) return;
    setState(() => _currentPath = path ?? '暂无法访问默认公开目录，请选择其他文件夹');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return AppAlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.flowCurrentSaveLocation,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 6),
          AppDialogCodeBlock(_currentPath ?? l10n.flowLoading2),
          const SizedBox(height: 10),
          Text(l10n.flowUseTheDefaultPublicDirectoryOrChoose),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () async {
            final l10nSnapshot = context.l10n;
            try {
              final selected = await FilePicker.getDirectoryPath(
                dialogTitle: widget.title,
              );
              if (selected != null && selected.trim().isNotEmpty && mounted) {
                Navigator.of(context)
                    .pop(_ExportPathChoice.custom(selected.trim()));
              }
            } catch (e) {
              if (mounted) {
                AppToast.showError(e,
                    stage: '选择导出目录',
                    summary: l10nSnapshot.flowCouldNotChooseSaveFolderP0);
              }
            }
          },
          child: Text(l10n.flowChooseAnotherFolder),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(const _ExportPathChoice.defaultPath()),
          child: Text(l10n.flowUseDefaultPath),
        ),
      ],
    );
  }
}
