import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/widgets/ExportSuccessDialog.dart';
import 'package:flutter/services.dart';
import 'package:archive/archive_io.dart';
import 'package:image/image.dart' as img;
import '../../utils/CoverUtil.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ExportPathUtil.dart';
import '../../service/ChartPlay/SongMaidataPageService.dart';
import '../../service/Media/AwmcCoverService.dart';
import '../../service/Media/DxRatingCoverService.dart';
import '../../service/Media/SongMediaCache.dart';
import '../../api/ApiUrls.dart';
import '../../manager/Song/MaidataManager.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import 'ChartPlaybackPicker.dart';
import 'package:my_first_flutter_app/utils/ApiClient.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppSwitch.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ErrorMessageDialog.dart';
import '../../utils/AppError.dart';
import '../../utils/ChartCodeFontPreference.dart';
import '../../utils/MaidataDecodeUtil.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class SongMaidataPage extends StatefulWidget {
  final String songId;
  final String songTitle;
  final String genre;
  final String songType;
  final int difficultyIndex;

  const SongMaidataPage({
    super.key,
    required this.songId,
    required this.songTitle,
    required this.genre,
    required this.songType,
    required this.difficultyIndex,
  });

  @override
  State<SongMaidataPage> createState() => _SongMaidataPageState();
}

class _SongMaidataPageState extends State<SongMaidataPage> {
  bool _isLoading = true;
  bool _isExporting = false;
  // iOS 暂停分发 PV，保留本地预览和其他平台原有的导出设置。
  bool _includePvInExport = !Platform.isIOS;
  bool _openingChartPlayback = false;
  String _maidataContent = '';
  String? _errorMessage;
  AppError? _loadError;
  List<String> _inoteList = [];
  String? _selectedInote;
  String? _displayedInote; // 当前显示的难度

  /// 公开目录不可写时，记录实际落盘的私有路径，用于在成功弹窗里提示用户
  String? _fallbackPath;
  final ScrollController _scrollController = ScrollController();

  late SongMaidataPageService _service;

  @override
  void initState() {
    super.initState();
    _service = SongMaidataPageService(
      songId: widget.songId,
      songTitle: widget.songTitle,
      genre: widget.genre,
      songType: widget.songType,
    );
    _loadCodeOptions();
    _loadMaidata();
  }

  /// 记住的谱面代码字体；读取完成前先用默认字体 Inconsolata。
  ChartCodeFont _codeFont = ChartCodeFont.inconsolata;
  bool _highlightCode = true;
  bool _codeOptionsLoaded = false;
  String? _highlightedCode;
  Brightness? _highlightBrightness;
  TextSpan? _highlightedSpan;

  Future<void> _loadCodeOptions() async {
    final options = await ChartCodeFontPreference.loadOptions();
    if (!mounted) return;
    setState(() {
      _codeFont = options.font;
      _highlightCode = options.highlight;
      _codeOptionsLoaded = true;
    });
  }

  Future<void> _setCodeHighlight(bool enabled) async {
    setState(() => _highlightCode = enabled);
    if (!await ChartCodeFontPreference.saveHighlight(enabled) && mounted) {
      AppToast.showError(
        AppError(
          code: 'DATA-PREF-SAVE',
          userMessage: context.l10n.chartCodeHighlightSaveFailed,
          stage: '保存谱面代码设置',
        ),
        stage: '保存谱面代码设置',
      );
    }
  }

  Widget _buildCode(ColorScheme scheme) {
    final code = _getFilteredMaidata();
    final style = _codeFont.apply(TextStyle(
      fontSize: 12,
      color: scheme.onSurface,
      height: 1.4,
    ));
    if (!_highlightCode) {
      return SelectionArea(child: Text(code, style: style));
    }
    if (_highlightedCode != code || _highlightBrightness != scheme.brightness) {
      final palette = AppColors.chartCodeNoteColors(scheme.brightness);
      final spans = <TextSpan>[];
      var offset = 0;
      final fields = MaidataDecodeUtil.fixedOptionField.allMatches(code).iterator;
      var pending = fields.moveNext();
      void appendUntil(int end) {
        while (pending && fields.current.start < end) {
          final field = fields.current;
          final valueStart = field.end - field[2]!.length;
          spans.add(TextSpan(text: code.substring(offset, field.start)));
          spans.add(TextSpan(
            text: code.substring(field.start, valueStart),
            style: TextStyle(color: scheme.primary, fontWeight: FontWeight.w600),
          ));
          spans.add(TextSpan(
            text: field[2],
            style: TextStyle(color: scheme.tertiary),
          ));
          offset = field.end;
          pending = fields.moveNext();
        }
        if (end > offset) spans.add(TextSpan(text: code.substring(offset, end)));
      }

      for (final note in MaidataDecodeUtil.inoteNoteSpans(code)) {
        appendUntil(note.start);
        spans.add(TextSpan(
          text: code.substring(note.start, note.end),
          style: TextStyle(color: palette[note.type.index]),
        ));
        offset = note.end;
      }
      appendUntil(code.length);
      _highlightedCode = code;
      _highlightBrightness = scheme.brightness;
      _highlightedSpan = TextSpan(children: spans);
    }
    return SelectionArea(
      child: Text.rich(_highlightedSpan!, style: style),
    );
  }

  Future<void> _chooseCodeFont() async {
    FocusManager.instance.primaryFocus?.unfocus();
    var highlight = _highlightCode;
    final picked = await showDialog<ChartCodeFont>(
      context: context,
      builder: (ctx) => AppAlertDialog(
        title: Text(ctx.l10n.chartCodeFont),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final font in ChartCodeFont.values)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AppDialogOption(
                  title: font.displayName,
                  // 选项标题用对应字体预览效果。
                  titleWidget: Text(
                    font.displayName,
                    style: font.apply(const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w600)),
                  ),
                  selected: font == _codeFont,
                  leading: Icon(font == _codeFont
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded),
                  onTap: () => Navigator.pop(ctx, font),
                ),
              ),
            StatefulBuilder(
              builder: (context, setDialogState) => SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                title: Text(ctx.l10n.chartCodeSyntaxHighlight),
                value: highlight,
                onChanged: (enabled) {
                  setDialogState(() => highlight = enabled);
                  _setCodeHighlight(enabled);
                },
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.l10n.featureClose)),
        ],
      ),
    );
    if (picked == null || !mounted || picked == _codeFont) return;
    setState(() => _codeFont = picked);
    if (!await ChartCodeFontPreference.save(picked) && mounted) {
      AppToast.showError(
        AppError(
          code: 'DATA-PREF-SAVE',
          userMessage: context.l10n.chartCodeFontSaveFailed,
          stage: '保存谱面代码设置',
        ),
        stage: '保存谱面代码设置',
      );
    }
  }

  Future<void> _loadMaidata() async {
    // 单曲页面按需读取，不因缺少全量缓存而先下载整个谱面库。
    await MaidataManager().initialize();
    if (!mounted) return;
    await _fetchMaidata();
  }

  Future<void> _fetchMaidata() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _loadError = null;
    });

    try {
      String? content = await _service.fetchMaidata(
        onInoteParsed: (inoteList) {
          if (!mounted) return;
          setState(() {
            _inoteList = inoteList;
            _selectedInote = null;
          });
        },
      );

      if (!mounted) return;
      if (content != null) {
        setState(() {
          _maidataContent = content;
        });
      } else {
        final err = AppError(
          code: 'DATA-MAIDATA-EMPTY',
          userMessage: appL10n.flowNoMatchingChartCodeFound,
          stage: '获取谱面代码',
          source: 'local',
        );
        setState(() {
          _loadError = err;
          _errorMessage = err.userMessage;
        });
      }
    } catch (e, stack) {
      if (!mounted) return;
      final err = AppErrorMapper.from(
        e,
        stack: stack,
        stage: '获取谱面代码',
        source: 'local',
      );
      setState(() {
        _loadError = err;
        _errorMessage = err.userMessage;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _copyToClipboard() {
    if (_maidataContent.isEmpty) return;

    Clipboard.setData(ClipboardData(text: _maidataContent));

    AppToast.show(context.l10n.flowCopiedToClipboard,
        tone: AppToastTone.success);
  }

  /// 谱面导出：先让用户选择是否附带 PV 及目标格式
  Future<void> _showExportOptions() async {
    if (_maidataContent.isEmpty || _isExporting) return;

    var includePv = _includePvInExport;
    final choice = await showModalBottomSheet<({String format, bool includePv})>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: StatefulBuilder(
          builder: (ctx, setSheetState) {
            final l10n = ctx.l10n;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!Platform.isIOS)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(ctx),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMedium),
                      ),
                      child: ClipRRect(
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusMedium),
                        child: Theme(
                          data: Theme.of(ctx).copyWith(
                            splashFactory: NoSplash.splashFactory,
                            highlightColor: Colors.transparent,
                          ),
                          child: AppSwitchListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                            title: Text(
                              l10n.chartExportIncludePv,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              l10n.chartExportIncludePvSubtitle,
                              style: const TextStyle(fontSize: 12),
                            ),
                            value: includePv,
                            onChanged: (value) {
                              setSheetState(() => includePv = value);
                              _includePvInExport = value;
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                Theme(
                  data: Theme.of(ctx).copyWith(
                    splashFactory: NoSplash.splashFactory,
                    highlightColor: Colors.transparent,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.folder_zip_outlined),
                        title: Text(l10n.flowExportZIPZip),
                        subtitle: Text(l10n.flowMaidataTxtCoverArtAndAudioIn),
                        onTap: () => Navigator.of(ctx)
                            .pop((format: 'zip', includePv: includePv)),
                      ),
                      ListTile(
                        leading: const Icon(Icons.sports_esports_outlined),
                        title: Text(l10n.flowExportAstroDXChartAdx),
                        subtitle: Text(l10n.flowOpenInAstroDXToInstallTheChart),
                        onTap: () => Navigator.of(ctx)
                            .pop((format: 'adx', includePv: includePv)),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            );
          },
        ),
      ),
    );

    if (!mounted || choice == null) return;
    _includePvInExport = !Platform.isIOS && choice.includePv;
    if (choice.format == 'zip') {
      await _exportToZip(includePv: _includePvInExport);
    } else if (choice.format == 'adx') {
      await _exportAstroDx(includePv: _includePvInExport);
    }
  }

  /// 收集谱面导出素材：maidata 文本、曲绘、音源及可选 PV（仅在 [includePv] 为 true 时获取）
  Future<_ChartExportAssets> _collectExportAssets({
    required bool includePv,
  }) async {
    // 必须用 utf8.encode，不能用 codeUnits。
    // codeUnits 返回的是 UTF-16 码元，日文/中文标题会被写成乱码字节，
    // 导出的 maidata.txt 到别的工具里就是一堆问号。
    final maidataBytes = Uint8List.fromList(utf8.encode(_maidataContent));
    final results = await Future.wait<Object?>([
      _getCoverBytes(),
      _getAudioFile(),
      if (includePv) _getPvFile() else Future<File?>.value(null),
    ]);
    final rawCoverBytes = results[0] as Uint8List?;
    // 本地曲绘资源通常是 WebP，网络兜底也可能返回 PNG/JPEG。
    // 导出文件名固定为 bg.jpg 时必须同步转码，否则只是改后缀，
    // AstroDX 和文件管理器会按 JPEG 解码失败。
    final coverBytes =
        rawCoverBytes == null ? null : _encodeCoverAsJpeg(rawCoverBytes);
    final audioFile = results[1] as File?;
    final pvFile = results[2] as File?;
    return _ChartExportAssets(
      maidataBytes: maidataBytes,
      coverBytes: coverBytes,
      audioFile: audioFile,
      pvFile: pvFile,
      includePv: includePv,
    );
  }

  /// 导出通用 zip 压缩包（素材平铺在压缩包根目录）
  Future<void> _exportToZip({required bool includePv}) async {
    if (_maidataContent.isEmpty || _isExporting) return;
    if (!await ExportPathUtil.prepareForExport(context,
        subDir: '谱面',
        title: context.l10n.flowChooseWhereToSaveTheChartPackage)) {
      return;
    }
    await _runExport(() async {
      final assets = await _collectExportAssets(includePv: includePv);
      final safeName =
          ExportPathUtil.sanitizeFileName(widget.songTitle, fallback: 'chart');
      final file = await ExportPathUtil.writeExportUsingTempFile(
        fileName: '$safeName.zip',
        subDir: '谱面',
        onFallback: (p) => _fallbackPath = p,
        write: (tempPath) => _encodeChartArchive(
          tempPath: tempPath,
          prefix: '',
          assets: assets,
        ),
      );
      return (file.path, '$safeName.zip', assets.missingHint);
    });
  }

  /// 导出 AstroDX 谱面包（.adx）
  ///
  /// `.adx` 本质就是「改了后缀的 zip」：AstroDX 会扫描压缩包内容，
  /// 找到包含 maidata.txt 的谱面文件夹后自动安装。
  /// 因此素材必须套在一层以曲名命名的文件夹里，
  /// 而不能像通用 zip 那样平铺在压缩包根目录。
  Future<void> _exportAstroDx({required bool includePv}) async {
    if (_maidataContent.isEmpty || _isExporting) return;
    if (!await ExportPathUtil.prepareForExport(context,
        subDir: '谱面',
        title: context.l10n.flowChooseWhereToSaveTheAstroDXChart)) {
      return;
    }
    await _runExport(() async {
      final assets = await _collectExportAssets(includePv: includePv);
      final safeName =
          ExportPathUtil.sanitizeFileName(widget.songTitle, fallback: 'chart');
      final file = await ExportPathUtil.writeExportUsingTempFile(
        fileName: '$safeName.adx',
        subDir: '谱面',
        onFallback: (p) => _fallbackPath = p,
        write: (tempPath) => _encodeChartArchive(
          tempPath: tempPath,
          prefix: '$safeName/',
          assets: assets,
        ),
      );
      return (file.path, '$safeName.adx', assets.missingHint);
    });
  }

  /// 在后台 Isolate 中流式写入压缩包，避免大体积 `pv.mp4` 占用双倍内存或阻塞界面。
  Future<void> _encodeChartArchive({
    required String tempPath,
    required String prefix,
    required _ChartExportAssets assets,
  }) {
    final maidataBytes = assets.maidataBytes;
    final coverBytes = assets.coverBytes;
    final audioPath = assets.audioFile?.path;
    final pvPath = assets.pvFile?.path;
    return Isolate.run(() => _writeChartArchiveToFile(
          tempPath: tempPath,
          prefix: prefix,
          maidataBytes: maidataBytes,
          coverBytes: coverBytes,
          audioPath: audioPath,
          pvPath: pvPath,
        ));
  }

  /// 统一的导出流程：进度弹窗 → 执行 → 成功/失败提示
  Future<void> _runExport(
    Future<(String path, String fileName, String? warning)> Function() job,
  ) async {
    if (!mounted || _isExporting || ModalRoute.of(context)?.isCurrent == false) {
      return;
    }
    final page = ModalRoute.of(context);
    setState(() => _isExporting = true);
    _fallbackPath = null;

    final progress = showAppProgressDialog(context,
        title: context.l10n.flowPleaseWait, message: context.l10n.flowExporting2);

    try {
      final (path, fileName, warning) = await job();

      dismissAppProgressDialog(progress);
      if (mounted && page?.isCurrent != false) {
        await _showExportSuccessDialog(path, fileName, warning: warning);
      }
    } catch (e, stack) {
      dismissAppProgressDialog(progress);
      if (mounted && page?.isCurrent != false) {
        await showErrorMessageDialog(
          context,
          error: e,
          stack: stack,
          title: context.l10n.flowCouldNotExportP0('谱面包'),
          stage: '导出谱面包',
        );
      }
      debugPrint('[DEBUG][SongMaidataPage] 导出失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  /// 显示导出成功对话框：展示导出路径并提供复制按钮
  Future<void> _showExportSuccessDialog(
    String filePath,
    String fileName, {
    String? warning,
  }) {
    return showExportSuccessDialog(
      context,
      filePath: filePath,
      fileName: fileName,
      fallbackPath: _fallbackPath,
      warning: warning,
    );
  }

  /// 获取曲绘字节数据（优先本地资源，兜底网络下载）
  Future<Uint8List?> _getCoverBytes() async {
    final songId = widget.songId.trim();
    if (CoverUtil.isSupplementedSongId(songId)) {
      try {
        final response = await ApiClient.get(
          Uri.parse(ApiUrls.arcadeCoverUrl(songId)),
          timeout: const Duration(seconds: 8),
        );
        if (response.statusCode == 200) return response.bodyBytes;
      } catch (e) {
        debugPrint('[SongMaidataPage] 增量曲绘请求失败: ${e.runtimeType}');
      }
      return null;
    }

    // 尝试从本地assets加载（依次尝试多种路径）
    final coverPaths = [
      CoverUtil.buildCoverPath(songId),
      CoverUtil.getLocalCoverPath(songId),
      CoverUtil.getLocalCoverPathRetry1(songId),
      CoverUtil.getLocalCoverPathRetry2(songId),
    ];

    for (final path in coverPaths) {
      try {
        final byteData = await rootBundle.load(path);
        return byteData.buffer.asUint8List();
      } catch (_) {
        // 当前路径失败，尝试下一个
      }
    }

    // 本地加载失败，从网络下载
    try {
      final networkUrl = CoverUtil.getNetworkCoverUrl(songId);
      debugPrint('[DEBUG][SongMaidataPage] 从网络获取曲绘: $networkUrl');
      final response = await ApiClient.get(Uri.parse(networkUrl));
      if (response.statusCode == 200) {
        return response.bodyBytes;
      }
    } catch (e) {
      debugPrint('[DEBUG][SongMaidataPage] 网络获取曲绘失败: $e');
    }

    final awmc = AwmcCoverService.instance;
    final legacy = DxRatingCoverService.instance;
    await Future.wait([awmc.ensureLoaded(), legacy.ensureLoaded(allowNetwork: false)]);
    for (final url in [
      ...awmc.coverUrlsFor(songId),
      legacy.coverUrlFor(songId),
      if (RegExp(r'^[1-9]\d{0,7}$').hasMatch(songId))
        ApiUrls.arcadeCoverUrl(songId),
    ]) {
      if (url == null) continue;
      try {
        final response = await ApiClient.get(Uri.parse(url), timeout: const Duration(seconds: 6));
        if (response.statusCode == 200) return response.bodyBytes;
      } catch (e) {
        debugPrint('[SongMaidataPage] 曲绘请求失败: ${e.runtimeType}');
      }
    }

    return null;
  }

  /// 将任意支持的曲绘格式统一编码为 JPEG，确保导出内容与 `bg.jpg` 扩展名一致。
  Uint8List? _encodeCoverAsJpeg(Uint8List bytes) {
    try {
      final image = img.decodeImage(bytes);
      if (image == null) {
        debugPrint('[DEBUG][SongMaidataPage] 曲绘无法解码，跳过导出');
        return null;
      }
      return Uint8List.fromList(img.encodeJpg(image, quality: 95));
    } catch (e) {
      debugPrint('[DEBUG][SongMaidataPage] 曲绘转 JPEG 失败，跳过导出: $e');
      return null;
    }
  }

  /// 获取音源缓存文件（导出时流式写入 ZIP）
  Future<File?> _getAudioFile() async {
    try {
      final id = SongMediaCache.audioIdFor(widget.songId);
      return await SongMediaCache.instance.ensureAudio(
        widget.songId,
        urls: ApiUrls.songAudioUrls(widget.songId, lxnsAudioId: id),
      );
    } catch (error) {
      debugPrint('导出谱面包时准备音源失败: $error');
      return null;
    }
  }

  /// 获取 PV 缓存文件（有 PV 则一并打包；无 PV 或下载失败时跳过，不阻断导出）
  Future<File?> _getPvFile() async {
    final songId = widget.songId.trim();
    if (!RegExp(r'^\d+$').hasMatch(songId)) return null;
    try {
      return await SongMediaCache.instance.ensurePv(
        songId,
        url: ApiUrls.wmcPvUrl(songId),
      );
    } catch (error) {
      debugPrint('导出谱面包时准备 PV 失败（跳过 pv.mp4）: $error');
      return null;
    }
  }

  Future<void> _navigateToChartPlay() async {
    if (_openingChartPlayback || _maidataContent.isEmpty) return;
    _openingChartPlayback = true;
    try {
      await showChartPlayback(
        context,
        song: _service,
        content: _maidataContent,
        inotes: _inoteList,
      );
    } finally {
      _openingChartPlayback = false;
    }
  }

  String _getInoteDifficulty(String inote) =>
      chartInoteLabel(_service, _inoteList, inote);

  Color _getInoteColor(String inote) => chartInoteColor(context, _service, inote);

  void _scrollToInote(String inoteNum) {
    setState(() {
      _selectedInote = inoteNum;
      // ALL选项显示全部内容，其他选项显示对应难度
      _displayedInote = inoteNum == 'ALL' ? null : inoteNum;
    });

    // 切换难度时自动滚动到最顶端
    Future.delayed(const Duration(milliseconds: 100), () {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    });
  }

  // 提取单个难度的maidata内容
  String _getFilteredMaidata() {
    if (_displayedInote == null || _maidataContent.isEmpty) {
      return _maidataContent;
    }

    String targetInote = '&inote_${_displayedInote}';
    String nextInote = '';

    // 找到下一个难度的起始位置
    for (String inote in _inoteList) {
      if (inote != _displayedInote) {
        String candidate = '&inote_$inote';
        int targetIndex = _maidataContent.indexOf(targetInote);
        int candidateIndex = _maidataContent.indexOf(candidate);

        if (candidateIndex > targetIndex) {
          if (nextInote.isEmpty ||
              candidateIndex < _maidataContent.indexOf('&inote_$nextInote')) {
            nextInote = inote;
          }
        }
      }
    }

    int startIndex = _maidataContent.indexOf(targetInote);
    if (startIndex == -1) {
      return _maidataContent;
    }

    int endIndex = nextInote.isEmpty
        ? _maidataContent.length
        : _maidataContent.indexOf('&inote_$nextInote');

    if (endIndex == -1) {
      endIndex = _maidataContent.length;
    }

    final section = _maidataContent.substring(startIndex, endIndex);
    if (_displayedInote != '7') return section;
    final options = MaidataDecodeUtil.fixedOptionField
        .allMatches(_maidataContent.substring(0, startIndex))
        .map((m) => m[0]!)
        .join('\n');
    return options.isEmpty ? section : '$options\n\n$section';
  }

  Widget _buildDsDisplay() {
    final scheme = Theme.of(context).colorScheme;
    return FutureBuilder<List<String>>(
      future: _service.getSongDsList(),
      builder: (context, snapshot) {
        return Text(
          snapshot.hasData
              ? snapshot.data!.join(' / ')
              : context.l10n.flowFetchingChartConstants,
          style: AppTheme.number(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant,
          ),
        );
      },
    );
  }

  /// 难度切换胶囊：选中时填充该难度的颜色。
  Widget _buildInotePill(String inote, String label, Color color) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: FilterPill(
        label: label,
        selected: _selectedInote == inote,
        selectedColor: color,
        selectedForeground:
            ThemeData.estimateBrightnessForColor(color) == Brightness.dark
                ? Colors.white
                : Colors.black87,
        onTap: () => _scrollToInote(inote),
      ),
    );
  }

  Widget _buildHeaderCard() {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                child: CoverUtil.buildCoverWidgetWithContext(
                    context, widget.songId.toString(), 68),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SongTypeBadge(
                            songId: widget.songId, type: widget.songType),
                        const SizedBox(width: 6),
                        Expanded(
                          child: MarqueeText(
                            text: widget.songTitle,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: scheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.flowSongIDP0((widget.songId).toString()),
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    _buildDsDisplay(),
                  ],
                ),
              ),
            ],
          ),
          if (_inoteList.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildInotePill('ALL', 'ALL', scheme.primary),
                  for (final inote in _inoteList)
                    _buildInotePill(inote, _getInoteDifficulty(inote),
                        _getInoteColor(inote)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasCode = !_isLoading && _maidataContent.isNotEmpty;

    return BackgroundPageScaffold(
      title: context.l10n.flowChartCode,
      actions: [
        IconButton(
          tooltip: context.l10n.chartCodeFont,
          icon: const Icon(Icons.text_fields_rounded),
          onPressed: _codeOptionsLoaded ? _chooseCodeFont : null,
        ),
      ],
      contentPadding: hasCode
          ? EdgeInsets.zero
          : EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter, 4, AppDesignTokens.gutter, 10),
          child: _buildHeaderCard(),
        ),
        Expanded(
            child: _isLoading
                ? const Center(
                    child: ExpressiveLoadingIndicator.contained(size: 48),
                  )
                : _errorMessage != null
                    ? Center(
                        child: EmptyState(
                          icon: Icons.error_outline,
                          error: _loadError ??
                              AppErrorMapper.fromMessage(
                                _errorMessage!,
                                stage: '获取谱面代码',
                                source: 'local',
                              ),
                          message: _errorMessage,
                          actionLabel: context.l10n.flowRetry,
                          actionIcon: Icons.refresh,
                          onAction: _fetchMaidata,
                        ),
                      )
                    : _maidataContent.isEmpty
                        ? Center(
                            child: Text(context.l10n.flowNoChartCodeAvailable),
                          )
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(
                                AppDesignTokens.gutter,
                                0,
                                AppDesignTokens.gutter,
                                12),
                            child: AppCard(
                              radius: AppDesignTokens.radiusMedium,
                              padding: EdgeInsets.zero,
                              child: SizedBox.expand(
                                child: SingleChildScrollView(
                                  controller: _scrollController,
                                  padding: const EdgeInsets.all(14),
                                  child: _buildCode(scheme),
                                ),
                              ),
                            ),
                          )),
        // 操作放到底部，带文字，比顶部三个小图标好认
        if (hasCode)
          BottomActionBar(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _copyToClipboard,
                  icon: const Icon(Icons.copy, size: 18),
                  label: Text(context.l10n.flowCopy),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _isExporting ? null : _showExportOptions,
                  icon: Icon(
                    _isExporting ? Icons.hourglass_empty : Icons.download,
                    size: 18,
                  ),
                  label: Text(_isExporting
                      ? context.l10n.flowExporting
                      : context.l10n.flowExport),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _navigateToChartPlay,
                  icon: const Icon(Icons.play_circle_outline, size: 18),
                  label: Text(context.l10n.flowRender),
                ),
              ),
            ],
          ),
      ]),
    );
  }
}

/// 将谱面素材流式编码到目标压缩包文件；媒体文件已压缩，统一以 store 方式写入。
Future<void> _writeChartArchiveToFile({
  required String tempPath,
  required String prefix,
  required Uint8List maidataBytes,
  Uint8List? coverBytes,
  String? audioPath,
  String? pvPath,
}) async {
  final encoder = ZipFileEncoder();
  encoder.create(tempPath);
  try {
    encoder.addArchiveFile(
      ArchiveFile.bytes('${prefix}maidata.txt', maidataBytes),
    );
    if (coverBytes != null) {
      encoder.addArchiveFile(
        ArchiveFile.noCompress(
          '${prefix}bg.jpg',
          coverBytes.length,
          coverBytes,
        ),
      );
    }
    if (audioPath != null) {
      await encoder.addFile(
        File(audioPath),
        '${prefix}track.mp3',
        ZipFileEncoder.store,
      );
    }
    if (pvPath != null) {
      await encoder.addFile(
        File(pvPath),
        '${prefix}pv.mp4',
        ZipFileEncoder.store,
      );
    }
  } finally {
    await encoder.close();
  }
}

/// 一次导出需要的素材（PV 由用户在导出面板中自主开关）
class _ChartExportAssets {
  final Uint8List maidataBytes;
  final Uint8List? coverBytes;
  final File? audioFile;
  final File? pvFile;
  final bool includePv;

  _ChartExportAssets({
    required this.maidataBytes,
    this.coverBytes,
    this.audioFile,
    this.pvFile,
    required this.includePv,
  });

  /// 缺件提示。缺少音源/曲绘时 AstroDX 仍能装谱，但游玩体验不完整，
  /// 所以这里不阻断导出，只在成功弹窗里提醒；用户主动勾选了 PV 但未获取到时也补充温和说明。
  String? get missingHint {
    final hints = <String>[];
    final missing = <String>[];
    if (coverBytes == null) missing.add(appL10n.flowCoverArt);
    if (audioFile == null) missing.add(appL10n.flowAudio);
    if (missing.isNotEmpty) {
      hints.add(appL10n
          .flowCouldNotFetchP0ThePackageOnly((missing.join('、')).toString()));
    }
    if (includePv && pvFile == null) {
      hints.add(appL10n.chartExportPvUnavailableHint);
    }
    return hints.isEmpty ? null : hints.join('\n');
  }
}
