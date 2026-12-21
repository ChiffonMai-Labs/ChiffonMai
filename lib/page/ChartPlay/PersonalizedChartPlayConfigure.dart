import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:archive/archive_io.dart';
import 'package:charset/charset.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/MaidataDecodeUtil.dart';
import 'package:my_first_flutter_app/service/ChartPlay/ChartPackageHistoryStore.dart';
import 'package:path_provider/path_provider.dart';
import 'ChartPlayPage.dart';
import 'ChartPlaybackPicker.dart';
import '../../service/ChartPlay/ChartPlaySettingsStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
// ─────────────────────────────────────────────────────────
// 谱面包导入（.adx / .zip）
//
// .adx 就是改了后缀的 zip（见 AGENTS.md §3），AstroDX 会扫描压缩包、
// 找到含 maidata.txt 的谱面文件夹后安装。所以两种后缀用同一套解压流程。
//
// 压缩包结构有两种，都要支持：
//   平铺：maidata.txt / bg.png / track.mp3
//   套一层文件夹：<曲名>/maidata.txt / <曲名>/bg.png / <曲名>/track.mp3
// ─────────────────────────────────────────────────────────

const _kChartImageExtensions = <String>[
  'png',
  'jpg',
  'jpeg',
  'webp',
  'bmp',
  'gif',
];

/// 按优先级排列：靠前的扩展名优先被选中
const _kChartAudioExtensions = <String>[
  'mp3',
  'wav',
  'ogg',
  'm4a',
  'aac',
  'flac',
];

/// 按优先级排列：靠前的视频格式优先被选中
const _kChartVideoExtensions = <String>[
  'mp4',
  'm4v',
  'mov',
  'webm',
  'mkv',
];

/// 常用背景视频主文件名优先级（命中者优先于其他视频）
const _kChartVideoPreferredStems = <String>['pv', 'bg', 'mv'];

enum _ExtractPackageStatus { ok, invalidArchive, noMaidata, badEncoding }

/// 后台 isolate 解压请求：只传递路径字符串，不跨 isolate 传递大视频字节数组。
class _ExtractPackageRequest {
  final String archivePath;
  final String stagingDirPath;
  final int stamp;

  const _ExtractPackageRequest({
    required this.archivePath,
    required this.stagingDirPath,
    required this.stamp,
  });
}

/// 流式解压到暂存目录后的结果元数据。
class _ExtractedChartFiles {
  final _ExtractPackageStatus status;
  final String? maidataContent;
  final String? imageStagingPath;
  final String? imageExt;
  final String? audioStagingPath;
  final String? audioExt;
  final String? videoStagingPath;
  final String? videoExt;

  const _ExtractedChartFiles({
    required this.status,
    this.maidataContent,
    this.imageStagingPath,
    this.imageExt,
    this.audioStagingPath,
    this.audioExt,
    this.videoStagingPath,
    this.videoExt,
  });
}

/// 顶层后台 isolate 函数：基于文件流解压谱面包并分块落盘到暂存目录。
_ExtractedChartFiles _extractChartPackageToStaging(_ExtractPackageRequest req) {
  final input = InputFileStream(req.archivePath);
  try {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeStream(input);
    } catch (_) {
      return const _ExtractedChartFiles(
        status: _ExtractPackageStatus.invalidArchive,
      );
    }

    final allFiles =
        archive.files.where((f) => f.isFile && f.name.trim().isNotEmpty).toList();
    if (allFiles.isEmpty) {
      return const _ExtractedChartFiles(
        status: _ExtractPackageStatus.noMaidata,
      );
    }

    // 先按完整文件名精确匹配，再退回「任意以 maidata 开头的文本文件」。
    ArchiveFile? maidataEntry;
    for (final f in allFiles) {
      if (f.name.split('/').last.toLowerCase() == 'maidata.txt') {
        maidataEntry = f;
        break;
      }
    }
    maidataEntry ??= () {
      for (final f in allFiles) {
        final lower = f.name.toLowerCase();
        if (lower.endsWith('.txt') &&
            lower.split('/').last.startsWith('maidata')) {
          return f;
        }
      }
      return null;
    }();
    if (maidataEntry == null) {
      return const _ExtractedChartFiles(
        status: _ExtractPackageStatus.noMaidata,
      );
    }

    final maidataBytes = maidataEntry.readBytes();
    if (maidataBytes == null) {
      return const _ExtractedChartFiles(
        status: _ExtractPackageStatus.noMaidata,
      );
    }

    final String maidataContent;
    try {
      maidataContent = _decodeMaidataBytes(maidataBytes);
    } catch (_) {
      return const _ExtractedChartFiles(
        status: _ExtractPackageStatus.badEncoding,
      );
    }

    final maidataDir = maidataEntry.name.contains('/')
        ? maidataEntry.name.substring(0, maidataEntry.name.lastIndexOf('/') + 1)
        : '';

    List<ArchiveFile> siblingsIn(String dir, bool Function(String) test) =>
        allFiles
            .where((f) =>
                f.name.startsWith(dir) &&
                !f.name.substring(dir.length).contains('/') &&
                test(f.name))
            .toList();

    List<ArchiveFile> pickFrom(bool Function(String) test) {
      final inDir = siblingsIn(maidataDir, test);
      if (inDir.isNotEmpty) return inDir;
      return allFiles.where((f) => test(f.name)).toList();
    }

    final imageEntry = _pickArchiveFile(
      pickFrom((n) => _kChartImageExtensions.contains(_extensionOf(n))),
      _kChartImageExtensions,
    );
    final audioEntry = _pickArchiveFile(
      pickFrom((n) => _kChartAudioExtensions.contains(_extensionOf(n))),
      _kChartAudioExtensions,
    );
    final videoEntry = _pickArchiveFile(
      pickFrom((n) => _kChartVideoExtensions.contains(_extensionOf(n))),
      _kChartVideoExtensions,
      preferredStems: _kChartVideoPreferredStems,
    );

    Directory(req.stagingDirPath).createSync(recursive: true);

    String? writeEntry(ArchiveFile? entry, String prefix) {
      if (entry == null) return null;
      final ext = _extensionOf(entry.name);
      final destPath =
          '${req.stagingDirPath}/${prefix}_${req.stamp}${ext.isEmpty ? '' : '.$ext'}';
      final output = OutputFileStream(destPath);
      try {
        entry.writeContent(output, freeMemory: true);
      } finally {
        output.closeSync();
      }
      return destPath;
    }

    final imagePath = writeEntry(imageEntry, 'bg');
    final audioPath = writeEntry(audioEntry, 'audio');
    final videoPath = writeEntry(videoEntry, 'pv');

    return _ExtractedChartFiles(
      status: _ExtractPackageStatus.ok,
      maidataContent: maidataContent,
      imageStagingPath: imagePath,
      imageExt: imageEntry == null ? null : _extensionOf(imageEntry.name),
      audioStagingPath: audioPath,
      audioExt: audioEntry == null ? null : _extensionOf(audioEntry.name),
      videoStagingPath: videoPath,
      videoExt: videoEntry == null ? null : _extensionOf(videoEntry.name),
    );
  } finally {
    input.closeSync();
  }
}

String _extensionOf(String path) {
  final base = path.split('/').last;
  final dot = base.lastIndexOf('.');
  if (dot < 0 || dot == base.length - 1) return '';
  return base.substring(dot + 1).toLowerCase();
}

String _stemOf(String path) {
  final base = path.split('/').last;
  final dot = base.lastIndexOf('.');
  return (dot < 0 ? base : base.substring(0, dot)).toLowerCase();
}

/// 在所有候选里挑一个：可选先按常用主文件名排序，再按扩展名优先级，最后按路径深度浅的优先。
ArchiveFile? _pickArchiveFile(
  List<ArchiveFile> candidates,
  List<String> preferredExtensions, {
  List<String> preferredStems = const <String>[],
}) {
  if (candidates.isEmpty) return null;
  final sorted = [...candidates]..sort((a, b) {
      if (preferredStems.isNotEmpty) {
        final asi = preferredStems.indexOf(_stemOf(a.name));
        final bsi = preferredStems.indexOf(_stemOf(b.name));
        final asr = asi < 0 ? preferredStems.length : asi;
        final bsr = bsi < 0 ? preferredStems.length : bsi;
        if (asr != bsr) return asr.compareTo(bsr);
      }
      final ai = preferredExtensions.indexOf(_extensionOf(a.name));
      final bi = preferredExtensions.indexOf(_extensionOf(b.name));
      final ar = ai < 0 ? preferredExtensions.length : ai;
      final br = bi < 0 ? preferredExtensions.length : bi;
      if (ar != br) return ar.compareTo(br);
      final ad = '/'.allMatches(a.name).length;
      final bd = '/'.allMatches(b.name).length;
      if (ad != bd) return ad.compareTo(bd);
      return a.name.compareTo(b.name);
    });
  return sorted.first;
}

/// 在后台 isolate 中解压指定谱面包文件至暂存目录。
Future<_ExtractedChartFiles> extractChartPackageFileForTest(
  String archivePath,
  String stagingDirPath, {
  int? stamp,
}) {
  return compute(
    _extractChartPackageToStaging,
    _ExtractPackageRequest(
      archivePath: archivePath,
      stagingDirPath: stagingDirPath,
      stamp: stamp ?? DateTime.now().millisecondsSinceEpoch,
    ),
  );
}

/// 与单文件选择同一套编码策略：先 UTF-8，出现替换字符或抛错则退回 Shift-JIS。
/// 日谱社区大量使用 Shift-JIS，直接按 UTF-8 读会得到一片乱码。
String _decodeMaidataBytes(Uint8List bytes) {
  try {
    final text = utf8.decode(bytes);
    if (text.contains('\uFFFD')) {
      throw const FormatException(
          'UTF-8 decode produced replacement characters');
    }
    return text;
  } catch (_) {
    return shiftJis.decode(bytes);
  }
}

class PersonalizedChartPlayConfigure extends StatefulWidget {
  const PersonalizedChartPlayConfigure({super.key});

  @override
  State<PersonalizedChartPlayConfigure> createState() =>
      _PersonalizedChartPlayConfigureState();
}

class _PersonalizedChartPlayConfigureState
    extends State<PersonalizedChartPlayConfigure> {
  String? _maidataContent;
  String? _bgImagePath; // 已复制到应用内部目录的路径
  String? _bgVideoPath; // 已复制到应用内部目录或用户选中的背景视频路径
  String? _audioFilePath; // 已复制到应用内部目录的路径
  bool _loadAudio = true;
  bool _loadAudioTouched = false;
  bool _loadBgVideo = true;
  List<String> _inoteList = [];
  Directory? _workDir;

  /// 正在解压导入谱面包（.adx / .zip）
  bool _isImporting = false;

  /// 最近解析过的谱面包（最多 10 条，见 ChartPackageHistoryStore）
  List<ChartPackageHistoryEntry> _history = [];

  /// 正在从历史里重新解析的那一条（用于只让被点的那条显示 loading）
  String? _historyBusyPath;

  @override
  void initState() {
    super.initState();
    _loadAudioPreference();
    _loadHistory();
  }

  Future<void> _loadAudioPreference() async {
    final value = await ChartPlayAudioPreference.load();
    // 防止异步偏好回调覆盖用户已手动修改的开关状态。
    if (mounted && !_loadAudioTouched) setState(() => _loadAudio = value);
  }

  Future<void> _loadHistory() async {
    final store = ChartPackageHistoryStore();
    await store.load();
    if (!mounted) return;
    setState(() {
      // 顺手剔除归档文件已经不在了的记录（用户可能清理过应用目录）
      _history = store.entries.where(store.exists).toList();
    });
  }

  static const Map<String, String> inoteDifficultyMap =
      ChartDifficulty.maidataLabels;

  static const Map<String, int> inoteColorMap = {
    '2': 0xFF4CAF50,
    '3': 0xFFFF9800,
    '4': 0xFFF44336,
    '5': 0xFF9C27B0,
    '6': 0xFFCE93D8,
    '7': 0xFFFF4081,
  };

  List<String> _parseInoteList(String content) {
    List<String> inoteList = [];
    RegExp regex = RegExp(r'&inote_(\d+)');
    Iterable<Match> matches = regex.allMatches(content);
    for (Match match in matches) {
      String inoteNum = match.group(1)!;
      if (inoteDifficultyMap.containsKey(inoteNum) &&
          !inoteList.contains(inoteNum)) {
        inoteList.add(inoteNum);
      }
    }
    inoteList.sort((a, b) => int.parse(a).compareTo(int.parse(b)));
    return inoteList;
  }

  /// 获取（或创建）解压工作目录，与 archives 历史归档分开。
  /// 再次导入或清空选择时只清理 work，不能删除它们共用的父目录。
  Future<Directory> _getWorkDir() async {
    if (_workDir != null) return _workDir!;
    final appDir = await getApplicationDocumentsDirectory();
    _workDir = Directory('${appDir.path}/custom_chart_play/work');
    if (!_workDir!.existsSync()) {
      _workDir!.createSync(recursive: true);
    }
    return _workDir!;
  }

  /// 将用户选择的文件复制到应用内部目录，避免 Android scoped storage 限制
  Future<String> _copyToAppDir(File sourceFile, String prefix) async {
    final workDir = await _getWorkDir();
    final ext = sourceFile.path.split('.').last;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final destPath = '${workDir.path}/${prefix}_$timestamp.$ext';
    final destFile = File(destPath);
    await sourceFile.copy(destFile.path);
    return destPath;
  }

  Future<void> _selectMaidataFile() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt'],
      );
      if (result != null) {
        final file = File(result.files.single.path!);
        try {
          final bytes = await file.readAsBytes();
          // 编码策略与谱面包导入共用 _decodeMaidataBytes：先 UTF-8，
          // 出现替换字符或抛错则退回 Shift-JIS（日谱社区常用编码）。
          final content = _decodeMaidataBytes(bytes);

          setState(() {
            _maidataContent = content;
            _inoteList = _parseInoteList(content);
          });
          AppToast.show(
              context.l10n.flowLoadedMaidataWithP0Difficulties(
                  (_inoteList.length).toString()),
              tone: AppToastTone.success);
        } catch (e, stack) {
          if (mounted) {
            AppToast.showError(
              AppError(
                code: 'DATA-MAIDATA-ENCODING',
                userMessage: context.l10n.flowUnsupportedEncodingUseUTF8OrShift,
                stage: '读取 maidata 文本',
                technicalDetail: '$e\n$stack',
              ),
              stage: '读取 maidata 文本',
            );
          }
          debugPrint('maidata read error: $e');
        }
      }
    } catch (e, stack) {
      debugPrint('文件选择失败: $e');
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '选择 maidata 文件');
      }
    }
  }

  Future<void> _selectBgImage() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.image,
      );
      if (result != null && mounted) {
        final sourceFile = File(result.files.single.path!);
        try {
          final appPath = await _copyToAppDir(sourceFile, 'bg');
          setState(() => _bgImagePath = appPath);
          AppToast.show(context.l10n.flowCoverArtSelected,
              tone: AppToastTone.success);
        } catch (e) {
          debugPrint('bg image copy error: $e');
          // fallback：直接使用原始路径
          setState(() => _bgImagePath = sourceFile.path);
          AppToast.show(context.l10n.flowCoverArtSelectedUsingItsOriginalPath,
              tone: AppToastTone.success);
        }
      }
    } catch (e, stack) {
      debugPrint('图片选择失败: $e');
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '选择曲绘背景');
      }
    }
  }

  Future<void> _selectAudioFile() async {
    try {
      FilePickerResult? result = await FilePicker.pickFiles(
        type: FileType.audio,
      );
      if (result != null && mounted) {
        final sourceFile = File(result.files.single.path!);
        try {
          final appPath = await _copyToAppDir(sourceFile, 'audio');
          setState(() => _audioFilePath = appPath);
          AppToast.show(context.l10n.flowAudioSelected,
              tone: AppToastTone.success);
        } catch (e) {
          debugPrint('audio file copy error: $e');
          // fallback：直接使用原始路径
          setState(() => _audioFilePath = sourceFile.path);
          AppToast.show(context.l10n.flowAudioSelectedUsingItsOriginalPath,
              tone: AppToastTone.success);
        }
      }
    } catch (e, stack) {
      debugPrint('音频选择失败: $e');
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '选择音频文件');
      }
    }
  }

  /// 清理应用工作目录中的旧文件，避免反复替换大体积视频时占满空间。
  void _deleteIfInWorkDir(String? path) {
    final workDir = _workDir;
    if (path == null || path.isEmpty || workDir == null) return;
    final normalizedPath = path.replaceAll('\\', '/');
    final normalizedWorkDir = workDir.path.replaceAll('\\', '/');
    if (!normalizedPath.startsWith('$normalizedWorkDir/')) return;
    try {
      final file = File(path);
      if (file.existsSync()) file.deleteSync();
    } catch (e) {
      debugPrint('清理旧工作目录文件失败: $e');
    }
  }

  Future<void> _selectBgVideo() async {
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.video,
        // 视频文件体积较大，避免经 MethodChannel 传 ByteArray 引发内存崩溃。
        withData: false,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final pickedPath = result.files.single.path;
      if (pickedPath == null || pickedPath.isEmpty) {
        AppToast.show(context.l10n.flowCouldNotReadThisFileTryAnother,
            tone: AppToastTone.warning);
        return;
      }
      final sourceFile = File(pickedPath);
      final previousPath = _bgVideoPath;
      try {
        final appPath = await _copyToAppDir(sourceFile, 'pv');
        if (!mounted) return;
        _deleteIfInWorkDir(previousPath);
        setState(() {
          _bgVideoPath = appPath;
          _loadBgVideo = true;
        });
        AppToast.show(context.l10n.customChartBgVideoSelected,
            tone: AppToastTone.success);
      } catch (e) {
        debugPrint('bg video copy error: $e');
        if (!mounted) return;
        _deleteIfInWorkDir(previousPath);
        setState(() {
          _bgVideoPath = sourceFile.path;
          _loadBgVideo = true;
        });
        AppToast.show(context.l10n.customChartBgVideoSelectedOriginal,
            tone: AppToastTone.success);
      }
    } catch (e, stack) {
      debugPrint('视频选择失败: $e');
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '选择背景视频');
      }
    }
  }

  void _removeBgVideo() {
    final previousPath = _bgVideoPath;
    if (previousPath == null) return;
    _deleteIfInWorkDir(previousPath);
    setState(() => _bgVideoPath = null);
    AppToast.show(context.l10n.customChartBgVideoCleared,
        tone: AppToastTone.success);
  }

  /// 从历史记录里一键重新解析某个谱面包。
  Future<void> _reparseFromHistory(ChartPackageHistoryEntry entry) async {
    if (_isImporting || _historyBusyPath != null) return;
    setState(() => _historyBusyPath = entry.archivedPath);
    try {
      final file = File(entry.archivedPath);
      if (!file.existsSync()) {
        // 归档文件被清掉了：从历史里移除这条并刷新列表，别让用户点了没反应
        await ChartPackageHistoryStore().remove(entry);
        if (!mounted) return;
        setState(() =>
            _history.removeWhere((e) => e.archivedPath == entry.archivedPath));
        AppToast.show(
          context.l10n
              .flowTheFileForP0IsMissingAnd((entry.displayName).toString()),
          tone: AppToastTone.warning,
        );
        return;
      }
      // 直接按归档路径流式解压，避免大视频压缩包整包读入内存。
      await _importChartPackageFromFile(entry.archivedPath, entry.displayName);
    } catch (e, stack) {
      debugPrint('从历史重新解析失败: $e');
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '重新解析历史谱面包');
      }
    } finally {
      if (mounted) setState(() => _historyBusyPath = null);
    }
  }

  /// 长按历史条目：删除这条记录及其归档文件
  Future<void> _confirmRemoveHistory(ChartPackageHistoryEntry entry) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(context.l10n.flowDeleteThisRecord),
        content: Text(context.l10n.flowRemoveP0FromRecentlyParsedChartsAnd(
            (entry.displayName).toString())),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.featureCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.flowDelete),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ChartPackageHistoryStore().remove(entry);
    if (!mounted) return;
    setState(() =>
        _history.removeWhere((e) => e.archivedPath == entry.archivedPath));
  }

  /// 选择一个谱面包（.adx / .zip），解压后把三件套一次性填进表单。
  ///
  /// 相比分别选三个文件，这样用户只要从文件管理器里挑一个包就行。
  Future<void> _pickChartPackage() async {
    if (_isImporting) return;
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['adx', 'zip'],
        // 不要让 file_picker 在原生选择器返回后把整个压缩包再复制一份到
        // MethodChannel 的 ByteArray。澎湃 4 的系统选择器对大文件尤其容易在
        // 这个阶段触发原生内存崩溃；插件已经会把 content:// 文件缓存到 path。
        withData: false,
      );
      if (result == null || result.files.isEmpty) return;

      final picked = result.files.single;
      if (!mounted) return;

      // 优先直接使用本地缓存路径流式解压；仅在平台未返回 path 时落盘临时文件。
      String? sourcePath = picked.path;
      File? tempSourceFile;
      if (sourcePath == null || sourcePath.isEmpty) {
        final bytes = picked.bytes;
        if (bytes == null) {
          AppToast.show(context.l10n.flowCouldNotReadThisFileTryAnother,
              tone: AppToastTone.warning);
          return;
        }
        final workDir = await _getWorkDir();
        final ext = _extensionOf(picked.name);
        tempSourceFile = File(
          '${workDir.parent.path}/temp_import_${DateTime.now().millisecondsSinceEpoch}${ext.isEmpty ? '' : '.$ext'}',
        );
        await tempSourceFile.writeAsBytes(bytes, flush: true);
        sourcePath = tempSourceFile.path;
        if (!mounted) {
          try {
            if (tempSourceFile.existsSync()) tempSourceFile.deleteSync();
          } catch (_) {}
          return;
        }
      }

      try {
        // 归档由 _importChartPackageFromFile 在解压成功后才做：
        // 选到无效压缩包时不该在「最近解析」里留一条坏记录。
        await _importChartPackageFromFile(
          sourcePath,
          picked.name,
          archiveAs: picked.name,
        );
      } finally {
        if (tempSourceFile != null) {
          try {
            if (tempSourceFile.existsSync()) tempSourceFile.deleteSync();
          } catch (_) {}
        }
      }
    } catch (e, stack) {
      debugPrint('谱面包导入失败: $e');
      if (mounted) {
        AppToast.showError(e, stack: stack, stage: '导入自制谱面包');
      }
    }
  }

  Future<String?> _moveToWorkDir(
    String? stagingPath,
    Directory workDir,
    String prefix,
    String? ext,
    int stamp,
  ) async {
    if (stagingPath == null) return null;
    final src = File(stagingPath);
    if (!src.existsSync()) return null;
    final suffix = (ext != null && ext.isNotEmpty) ? '.$ext' : '';
    final destPath = '${workDir.path}/${prefix}_$stamp$suffix';
    try {
      await src.rename(destPath);
    } catch (_) {
      await src.copy(destPath);
      await src.delete();
    }
    return destPath;
  }

  void _deleteDirQuietly(Directory dir) {
    try {
      if (dir.existsSync()) dir.deleteSync(recursive: true);
    } catch (e) {
      debugPrint('清理临时目录失败: $e');
    }
  }

  /// 后台流式解压至暂存目录，全部准备完成后再替换 work 中的旧文件。
  /// [archiveAs] 非空时，直接复制源文件到「最近解析」历史归档。
  Future<void> _importChartPackageFromFile(
    String sourcePath,
    String fileName, {
    String? archiveAs,
  }) async {
    setState(() => _isImporting = true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final workDir = await _getWorkDir();
    final stagingDir = Directory('${workDir.parent.path}/staging_$stamp');
    final newPaths = <String>{};
    try {
      final extracted = await compute(
        _extractChartPackageToStaging,
        _ExtractPackageRequest(
          archivePath: sourcePath,
          stagingDirPath: stagingDir.path,
          stamp: stamp,
        ),
      );
      if (!mounted) return;
      switch (extracted.status) {
        case _ExtractPackageStatus.invalidArchive:
        case _ExtractPackageStatus.noMaidata:
          AppToast.show(
            context.l10n.flowNoMaidataTxtFoundThisIsNot,
            tone: AppToastTone.error,
          );
          return;
        case _ExtractPackageStatus.badEncoding:
          AppToast.show(
            context.l10n.flowUnsupportedMaidataTxtEncodingUseAUTF,
            tone: AppToastTone.warning,
          );
          return;
        case _ExtractPackageStatus.ok:
          break;
      }

      final maidataContent = extracted.maidataContent!;
      final bgPath = await _moveToWorkDir(
        extracted.imageStagingPath,
        workDir,
        'bg',
        extracted.imageExt,
        stamp,
      );
      final audioPath = await _moveToWorkDir(
        extracted.audioStagingPath,
        workDir,
        'audio',
        extracted.audioExt,
        stamp,
      );
      final videoPath = await _moveToWorkDir(
        extracted.videoStagingPath,
        workDir,
        'pv',
        extracted.videoExt,
        stamp,
      );
      if (bgPath != null) newPaths.add(bgPath.replaceAll('\\', '/'));
      if (audioPath != null) newPaths.add(audioPath.replaceAll('\\', '/'));
      if (videoPath != null) newPaths.add(videoPath.replaceAll('\\', '/'));

      // 所有新文件均已就绪后，再清理 workDir 中上一批旧文件。
      try {
        for (final entity in workDir.listSync()) {
          final normalized = entity.path.replaceAll('\\', '/');
          if (!newPaths.contains(normalized)) {
            entity.deleteSync(recursive: true);
          }
        }
      } catch (e) {
        debugPrint('清理旧工作目录文件失败: $e');
      }

      if (!mounted) return;
      setState(() {
        _maidataContent = maidataContent;
        _inoteList = _parseInoteList(maidataContent);
        _bgImagePath = bgPath;
        _bgVideoPath = videoPath;
        if (videoPath != null) _loadBgVideo = true;
        _audioFilePath = audioPath;
      });

      // 解压成功才归档进「最近解析」——直接复制源文件避免内存峰值。
      if (archiveAs != null) {
        try {
          final store = ChartPackageHistoryStore();
          await store.archiveFile(sourcePath, archiveAs);
          if (mounted) {
            setState(
                () => _history = store.entries.where(store.exists).toList());
          }
        } catch (e) {
          // 归档失败不影响本次解析结果，只是没法记进历史
          debugPrint('谱面包归档失败: $e');
        }
      }

      final missing = <String>[
        if (bgPath == null) context.l10n.flowCoverArt,
        if (audioPath == null) context.l10n.flowAudio,
      ];
      if (!mounted) return;
      AppToast.show(
          missing.isEmpty
              ? (videoPath != null
                  ? context.l10n.customChartImportedWithVideo(
                      fileName, (_inoteList.length).toString())
                  : context.l10n.flowImportedAllThreeFilesFromP0Found(
                      (fileName).toString(), (_inoteList.length).toString()))
              : context.l10n.flowImportedMaidataP0DifficultiesNoP1In(
                  (_inoteList.length).toString(),
                  (missing.join(context.l10n.flowAnd)).toString()),
          tone: AppToastTone.success);
    } finally {
      _deleteDirQuietly(stagingDir);
      // 页面已销毁时 _isImporting 随 State 一起消失，不必再赋值
      if (mounted) setState(() => _isImporting = false);
    }
  }

  /// 兼容 Android/iOS 的 `/` 与 Windows 的 `\` 提取文件名。
  static String _fileBaseName(String path) =>
      path.split(RegExp(r'[/\\]')).last;

  bool get _hasAnySelection =>
      _maidataContent != null ||
      _bgImagePath != null ||
      _bgVideoPath != null ||
      _audioFilePath != null;

  /// 「使用说明」弹窗（替代旧版页面底部大段说明卡片）。
  void _showInstructionsDialog() {
    showDialog<void>(
      context: context,
      builder: (ctx) {
        final variantStyle = TextStyle(
          fontSize: 13.5,
          height: 1.5,
          color: Theme.of(ctx).colorScheme.onSurfaceVariant,
        );
        final lines = [
          ctx.l10n.flowOption1SelectAnAdxOrZip,
          ctx.l10n.flowOption2TapARecentlyParsedEntry,
          ctx.l10n.flowOption3SelectMaidataTxtCoverArt,
          ctx.l10n.flow1MaidataTxtIsRequiredTheOther,
          ctx.l10n.flow2DifficultiesAreDetectedAutomatically,
          ctx.l10n.flow3SelectADifficultyThenStartPlayback,
        ];
        return AppAlertDialog(
          title: Text(ctx.l10n.flowInstructions),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < lines.length; i++) ...[
                if (i > 0) const SizedBox(height: 6),
                Text(lines[i], style: variantStyle),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(ctx.l10n.featureClose),
            ),
          ],
        );
      },
    );
  }

  /// 当前已选谱面的就绪状态卡片（含曲绘预览、曲名、三件套徽章与难度徽章）。
  Widget _buildReadySummaryCard() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final successColor = AppColors.successGreen(brightness);
    final extractedTitle = _maidataContent != null
        ? MaidataDecodeUtil.quickExtractTitle(_maidataContent!)
        : null;
    final title = (extractedTitle != null && extractedTitle.trim().isNotEmpty)
        ? extractedTitle.trim()
        : context.l10n.flowCustomChart2;

    Widget statusBadge(String label, bool ready) => AppBadge(
          text: label,
          numeric: false,
          centered: true,
          fontSize: 11,
          background: ready
              ? successColor.withValues(alpha: 0.14)
              : AppSurfaces.inset(context),
          foreground: ready ? successColor : scheme.onSurfaceVariant,
        );

    Widget thumbPlaceholder() => Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          ),
          child: Icon(
            Icons.music_note_rounded,
            size: 26,
            color: scheme.onPrimaryContainer,
          ),
        );

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: _bgImagePath != null
                    ? Image.file(
                        File(_bgImagePath!),
                        width: 56,
                        height: 56,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => thumbPlaceholder(),
                      )
                    : thumbPlaceholder(),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        statusBadge('maidata.txt', _maidataContent != null),
                        statusBadge(
                            context.l10n.flowCoverArt, _bgImagePath != null),
                        statusBadge(
                            context.l10n.flowAudio, _audioFilePath != null),
                        statusBadge(context.l10n.customChartBgVideo,
                            _bgVideoPath != null),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (_maidataContent != null && _inoteList.isNotEmpty) ...[
            Divider(
              height: 22,
              thickness: 1,
              color: AppSurfaces.hairline(context),
            ),
            Text(
              context.l10n.flowParsedDifficulties,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _inoteList.map((inote) {
                final difficultyName = inoteDifficultyMap[inote] ?? inote;
                final inoteColor = Color(inoteColorMap[inote] ?? 0xFF9E9E9E);
                return AppBadge(
                  text: difficultyName,
                  background: inoteColor,
                  foreground: Colors.white,
                  numeric: false,
                  centered: true,
                  fontSize: 12,
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  /// 「最近解析」卡片：列出最近 10 个谱面包，点击即一键重新解析，长按可删除。
  Widget _buildHistoryCard(Brightness brightness) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppSectionHeader(
            title: context.l10n.flowRecentlyParsed,
            subtitle: context.l10n.flowTapToParseTheArchivedFilesAgain,
            padding: const EdgeInsets.only(bottom: 8),
            trailing: AppBadge(
              text: '${_history.length}/${ChartPackageHistoryStore.maxEntries}',
              background: AppSurfaces.inset(context),
              foreground: scheme.onSurfaceVariant,
              fontSize: 11,
            ),
          ),
          for (var i = 0; i < _history.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 44,
                color: AppSurfaces.hairline(context),
              ),
            Builder(builder: (_) {
              final entry = _history[i];
              final busy = _historyBusyPath == entry.archivedPath;
              return InkWell(
                onTap: busy ? null : () => _reparseFromHistory(entry),
                onLongPress: busy ? null : () => _confirmRemoveHistory(entry),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: busy
                            ? ExpressiveLoadingIndicator(
                                size: 18,
                                color: scheme.primary,
                              )
                            : Icon(
                                Icons.folder_zip_outlined,
                                size: 18,
                                color: scheme.primary,
                              ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              entry.displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                color: scheme.onSurface,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              _formatHistoryTime(entry.importedAt),
                              style: TextStyle(
                                fontSize: 11.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.replay_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  /// 相对时间：刚刚 / N 分钟前 / N 小时前 / N 天前 / 具体日期
  String _formatHistoryTime(DateTime t) {
    final diff = DateTime.now().difference(t);
    if (diff.inMinutes < 1) return context.l10n.flowJustNow;
    if (diff.inMinutes < 60)
      return context.l10n.flowP0MinutesAgo((diff.inMinutes).toString());
    if (diff.inHours < 24)
      return context.l10n.flowP0HoursAgo((diff.inHours).toString());
    if (diff.inDays < 30)
      return context.l10n.flowP0DaysAgo((diff.inDays).toString());
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  }

  Future<void> _startPlayback() async {
    if (_maidataContent == null || _maidataContent!.isEmpty) {
      AppToast.show(context.l10n.flowSelectAMaidataFileFirst,
          tone: AppToastTone.warning);
      return;
    }
    if (_inoteList.isEmpty) {
      AppToast.show(context.l10n.flowNoValidDifficultiesFound,
          tone: AppToastTone.warning);
      return;
    }

    // 播放页要显示的曲名取自 maidata 的 &title，而不是写死一个「自定义谱面」：
    // maidata 里没有 &title 时才退回这个名字。
    final songTitle = MaidataDecodeUtil.quickExtractTitle(_maidataContent!) ??
        context.l10n.flowCustomChart2;

    final hasLocalVideo =
        _bgVideoPath != null && _bgVideoPath!.trim().isNotEmpty;
    Future<void>? pendingAudioSave;
    final choice = await showChartDifficultyDialog(
      context,
      songTitle: songTitle,
      maidataContent: _maidataContent!,
      inotes: _inoteList,
      labelBuilder: (inote) => inoteDifficultyMap[inote] ?? inote,
      colorBuilder: (_, inote) => Color(inoteColorMap[inote] ?? 0xFF9E9E9E),
      initialLoadAudio: _loadAudio,
      onLoadAudioChanged: (value) {
        _loadAudioTouched = true;
        _loadAudio = value;
        pendingAudioSave = ChartPlayAudioPreference.save(value);
      },
      showPvOption: hasLocalVideo,
      initialLoadPv: _loadBgVideo,
      onLoadPvChanged: (value) => _loadBgVideo = value,
      pvOptionTitle: context.l10n.customChartLoadBgVideo,
      pvOptionSubtitle: context.l10n.customChartLoadBgVideoSubtitle,
      pvCellularWarning: false,
      showCredit: false,
    );
    if (pendingAudioSave != null) {
      await pendingAudioSave;
    }
    if (choice == null || !mounted) return;
    final hasLocalAudio =
        _audioFilePath != null && _audioFilePath!.trim().isNotEmpty;
    // 本地谱面未选择音频文件时关闭音频加载，避免远端误查 custom。
    final shouldLoadAudio = choice.loadAudio && hasLocalAudio;
    final shouldLoadPv = hasLocalVideo && choice.loadPv;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChartPlayPage(
          maidataContent: _maidataContent!,
          songTitle: songTitle,
          songId: 'custom',
          songType: 'custom',
          selectedInote: choice.inote,
          bgImagePath: _bgImagePath,
          bgVideoPath: shouldLoadPv ? _bgVideoPath : null,
          audioFilePath: shouldLoadAudio ? _audioFilePath : null,
          loadAudio: shouldLoadAudio,
          loadPv: shouldLoadPv,
        ),
      ),
    );
  }

  void _clearSelection() {
    setState(() {
      _maidataContent = null;
      _bgImagePath = null;
      _bgVideoPath = null;
      _audioFilePath = null;
      _inoteList = [];
      _isImporting = false;
    });
    // 只清理解压工作目录，历史记录及其归档文件继续保留。
    if (_workDir != null && _workDir!.existsSync()) {
      try {
        _workDir!.deleteSync(recursive: true);
        _workDir = null;
      } catch (e) {
        debugPrint('cleanup work dir error: $e');
      }
    }
    AppToast.show(context.l10n.flowSelectionCleared,
        tone: AppToastTone.success);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    return BackgroundPageScaffold(
      title: context.l10n.featureCustomChartPlayback,
      resizeToAvoidBottomInset: false,
      actions: [
        IconButton(
          tooltip: context.l10n.flowInstructions,
          onPressed: _showInstructionsDialog,
          icon: const Icon(Icons.help_outline_rounded),
        ),
      ],
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.gutter,
                8,
                AppDesignTokens.gutter,
                AppDesignTokens.gutter,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 顶部主卡片：一键导入 .adx / .zip 谱面包
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: scheme.primaryContainer,
                                borderRadius: BorderRadius.circular(
                                    AppDesignTokens.radiusSmall),
                              ),
                              child: Icon(
                                Icons.folder_zip_outlined,
                                size: 22,
                                color: scheme.primary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    context.l10n.flowImportAChartPackage,
                                    style: TextStyle(
                                      color: scheme.onSurface,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    context.l10n.flowSelectAnAdxOrZipPackageTo,
                                    style: TextStyle(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 12.5,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          onPressed: _isImporting ? null : _pickChartPackage,
                          icon: _isImporting
                              ? ExpressiveLoadingIndicator(
                                  size: 18,
                                  color: scheme.onPrimary,
                                )
                              : const Icon(Icons.unarchive_outlined, size: 18),
                          label: Text(_isImporting
                              ? context.l10n.flowExtracting
                              : context.l10n.flowSelectChartPackage),
                          style: FilledButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 当前谱面就绪状态（有任一已选文件时平滑展开）
                  AnimatedSize(
                    duration: AppDesignTokens.motion(
                        context, AppDesignTokens.mediumMotion),
                    curve: AppDesignTokens.emphasizedCurve,
                    alignment: Alignment.topCenter,
                    child: AnimatedSwitcher(
                      duration: AppDesignTokens.motion(
                          context, AppDesignTokens.mediumMotion),
                      child: _hasAnySelection
                          ? Padding(
                              key: const ValueKey('ready-summary'),
                              padding: const EdgeInsets.only(
                                  top: AppDesignTokens.cardGap),
                              child: _buildReadySummaryCard(),
                            )
                          : const SizedBox(
                              key: ValueKey('no-summary'),
                              width: double.infinity,
                            ),
                    ),
                  ),

                  // 最近解析历史
                  if (_history.isNotEmpty) ...[
                    const SizedBox(height: AppDesignTokens.cardGap),
                    _buildHistoryCard(brightness),
                  ],

                  // 分别选择文件（单张聚合卡片 + 细分隔线）
                  const SizedBox(height: AppDesignTokens.cardGap),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        AppSectionHeader(
                          title: context.l10n.customChartSelectFilesSeparately,
                          padding: const EdgeInsets.only(bottom: 6),
                        ),
                        _buildFileSelectorRow(
                          title: context.l10n.flowSelectMaidataTxt,
                          description: context
                              .l10n.flowRequiredATextFileContainingChartData,
                          icon: Icons.description_outlined,
                          selectedFile: _maidataContent != null
                              ? context.l10n.flowMaidataFileSelected
                              : null,
                          onPressed: _selectMaidataFile,
                          required: true,
                        ),
                        Divider(
                          height: 1,
                          indent: 48,
                          color: AppSurfaces.hairline(context),
                        ),
                        _buildFileSelectorRow(
                          title: context.l10n.flowSelectCoverArt,
                          description: context
                              .l10n.flowOptionalChartBackgroundImagePNGJPG,
                          icon: Icons.image_outlined,
                          selectedFile: _bgImagePath != null
                              ? _fileBaseName(_bgImagePath!)
                              : null,
                          onPressed: _selectBgImage,
                          required: false,
                        ),
                        Divider(
                          height: 1,
                          indent: 48,
                          color: AppSurfaces.hairline(context),
                        ),
                        _buildFileSelectorRow(
                          title: context.l10n.flowSelectAudio,
                          description:
                              context.l10n.flowOptionalChartMusicMP3WAVOGG,
                          icon: Icons.audio_file_outlined,
                          selectedFile: _audioFilePath != null
                              ? _fileBaseName(_audioFilePath!)
                              : null,
                          onPressed: _selectAudioFile,
                          required: false,
                        ),
                        Divider(
                          height: 1,
                          indent: 48,
                          color: AppSurfaces.hairline(context),
                        ),
                        _buildFileSelectorRow(
                          title: context.l10n.customChartSelectBgVideo,
                          description: context.l10n.customChartBgVideoDesc,
                          icon: Icons.videocam_outlined,
                          selectedFile: _bgVideoPath != null
                              ? _fileBaseName(_bgVideoPath!)
                              : null,
                          onPressed: _selectBgVideo,
                          onClear: _bgVideoPath != null ? _removeBgVideo : null,
                          required: false,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 贴底操作栏（完全跟随主题配色方案）
          BottomActionBar(
            children: [
              OutlinedButton(
                onPressed: _hasAnySelection ? _clearSelection : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                ),
                child: Text(context.l10n.flowClearSelection),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _startPlayback,
                  icon: const Icon(Icons.play_arrow_rounded, size: 20),
                  label: Text(context.l10n.flowStartPlayback),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 聚合卡片内的单行文件选择器（遵循主题配色方案）。
  Widget _buildFileSelectorRow({
    required String title,
    required String description,
    required IconData icon,
    String? selectedFile,
    required VoidCallback onPressed,
    VoidCallback? onClear,
    required bool required,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = scheme.brightness;
    final isSelected = selectedFile != null;
    final successColor = AppColors.successGreen(brightness);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected
                  ? successColor.withValues(alpha: 0.14)
                  : AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Icon(
              isSelected ? Icons.check_circle_outline_rounded : icon,
              size: 19,
              color: isSelected ? successColor : scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (required)
                      Text(
                        ' *',
                        style: TextStyle(
                          color: scheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  isSelected
                      ? context.l10n.flowSelectedP0(selectedFile)
                      : description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isSelected ? successColor : scheme.onSurfaceVariant,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (isSelected) ...[
            if (onClear != null) ...[
              IconButton(
                tooltip: context.l10n.flowRemove,
                onPressed: onClear,
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 2),
            ],
            OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(context.l10n.flowChooseAgain2),
            ),
          ] else
            FilledButton.tonal(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(context.l10n.flowChooseFile),
            ),
        ],
      ),
    );
  }
}
