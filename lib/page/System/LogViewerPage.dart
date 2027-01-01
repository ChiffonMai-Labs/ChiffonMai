import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/LocalizationsExtension.dart';
import '../../service/System/LogExportService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../utils/ExportPathUtil.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/ExportSuccessDialog.dart';
import '../../widgets/NoRipple.dart';

/// 轻量应用内日志查看页。
///
/// 打开时捕获一份固定快照，避免日志持续写入导致阅读位置跳动；
/// 正文按行懒加载，兼容无外部存储写入权限时的排障与复制场景。
class LogViewerPage extends StatefulWidget {
  const LogViewerPage({super.key});

  @override
  State<LogViewerPage> createState() => _LogViewerPageState();
}

class _LogViewerPageState extends State<LogViewerPage> {
  LogReportSnapshot? _snapshot;
  bool _loading = true;
  bool _saving = false;
  bool _copyingSummary = false;
  int _sessionIndex = 0; // 0: 本次会话，1: 上次会话
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadSnapshot();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadSnapshot() async {
    setState(() => _loading = true);
    try {
      final snapshot = await LogExportService.instance.buildReportSnapshot();
      if (!mounted) return;
      setState(() {
        _snapshot = snapshot;
        _loading = false;
      });
    } catch (e, st) {
      if (!mounted) return;
      setState(() => _loading = false);
      AppToast.showError(
        e,
        stack: st,
        title: context.l10n.logViewerTitle,
        stage: '读取日志快照',
      );
    }
  }

  List<String> get _activeLines {
    final snap = _snapshot;
    if (snap == null) return const [];
    return _sessionIndex == 0
        ? snap.currentSessionLines
        : snap.previousSessionLines;
  }

  Future<void> _copySummary() async {
    if (_copyingSummary) return;
    setState(() => _copyingSummary = true);
    try {
      final summary =
          await LogExportService.instance.buildRecentDiagnosticSnippet();
      if (!mounted) return;
      final text = summary.trim().isNotEmpty
          ? summary
          : (_snapshot?.headerLines.join('\n') ?? '');
      if (text.isEmpty) {
        AppToast.show(context.l10n.logViewerEmpty, tone: AppToastTone.info);
        return;
      }
      await Clipboard.setData(ClipboardData(text: text));
      if (!mounted) return;
      AppToast.show(
        context.l10n.logViewerSummaryCopied,
        tone: AppToastTone.success,
      );
    } catch (e, st) {
      if (mounted) {
        AppToast.showError(e, stack: st, stage: '复制诊断摘要');
      }
    } finally {
      if (mounted) setState(() => _copyingSummary = false);
    }
  }

  Future<void> _copyCurrentLogs() async {
    final snap = _snapshot;
    final lines = _activeLines;
    if (snap == null || lines.isEmpty) {
      AppToast.show(context.l10n.logViewerEmpty, tone: AppToastTone.info);
      return;
    }
    final compactedLines = LogExportService.filterAndCompactLines(
      lines,
      maxStackFrames: 8,
    );
    final payload = [
      ...snap.headerLines,
      _sessionIndex == 0 ? '--- 本次最近日志（已精简） ---' : '--- 上次会话末尾日志（已精简） ---',
      ...compactedLines,
    ].join('\n');
    await Clipboard.setData(ClipboardData(text: payload));
    if (!mounted) return;
    AppToast.show(
      context.l10n.logViewerCurrentCopied,
      tone: AppToastTone.info,
      duration: const Duration(seconds: 4),
    );
  }

  Future<void> _saveLogs() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final confirmed = await ExportPathUtil.prepareForExport(
        context,
        subDir: '日志',
        title: context.l10n.flowChooseWhereToSaveLogs,
        allowPrivateFallback: false,
      );
      if (!confirmed || !mounted) return;
      final file = await LogExportService.instance.export();
      if (!mounted) return;
      final displayFileName = file.path.startsWith('content://')
          ? _extractDisplayFileName(file.path)
          : file.uri.pathSegments.last;
      await showExportSuccessDialog(
        context,
        title: context.l10n.flowLogsExported,
        filePath: file.path,
        fileName: displayFileName,
      );
    } catch (e, st) {
      if (mounted) {
        AppToast.showError(
          e,
          stack: st,
          title: context.l10n.featureExportLogs,
          stage: '导出完整日志',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static String _extractDisplayFileName(String path) {
    final decoded = Uri.decodeFull(path);
    final last = decoded.split('/').last;
    if (last.toLowerCase().endsWith('.txt')) return last;
    return 'chiffonmai-log.txt';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final lines = _activeLines;
    final snap = _snapshot;

    return BackgroundPageScaffold(
      title: l10n.logViewerTitle,
      actionsEndInset: 4,
      actions: [
        IconButton(
          tooltip: l10n.flowRefresh,
          onPressed: _loading ? null : _loadSnapshot,
          icon: const Icon(Icons.refresh_rounded, size: 22),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              6,
              AppDesignTokens.gutter,
              10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NoRipple(
                  child: SegmentedTabs(
                    height: 40,
                    items: [
                      SegmentedTabItem(
                        l10n.logViewerCurrentSession,
                        caption: snap == null
                            ? null
                            : '${snap.currentSessionLines.length}',
                      ),
                      SegmentedTabItem(
                        l10n.logViewerPreviousSession,
                        caption: snap == null
                            ? null
                            : '${snap.previousSessionLines.length}',
                      ),
                    ],
                    selectedIndex: _sessionIndex,
                    onChanged: (idx) {
                      if (idx == _sessionIndex) return;
                      setState(() => _sessionIndex = idx);
                      if (_scrollController.hasClients) {
                        _scrollController.jumpTo(0);
                      }
                    },
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: theme.brightness == Brightness.dark ? 0.14 : 0.08,
                    ),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    border: Border.all(
                      color: scheme.outlineVariant,
                      width: 0.75,
                    ),
                  ),
                  child: Text(
                    l10n.logViewerPrivacyHint,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : lines.isEmpty
                    ? Center(
                        child: Text(
                          l10n.logViewerEmpty,
                          style: TextStyle(
                            fontSize: 14,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : Container(
                        margin: const EdgeInsets.symmetric(
                          horizontal: AppDesignTokens.gutter,
                        ),
                        decoration: BoxDecoration(
                          color: AppSurfaces.card(context),
                          borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusMedium,
                          ),
                          border: Border.all(
                            color: scheme.outlineVariant,
                            width: 0.8,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(12),
                          itemCount: lines.length,
                          itemBuilder: (_, index) {
                            final line = lines[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: SelectableText(
                                line,
                                style: AppTheme.number(
                                  fontSize: 11.5,
                                  color: scheme.onSurface,
                                ).copyWith(height: 1.4),
                              ),
                            );
                          },
                        ),
                      ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppDesignTokens.gutter,
              10,
              AppDesignTokens.gutter,
              12 + MediaQuery.paddingOf(context).bottom,
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: _copyingSummary ? null : _copySummary,
                  icon: const Icon(Icons.summarize_outlined, size: 16),
                  label: Text(l10n.logViewerCopySummary),
                ),
                OutlinedButton.icon(
                  onPressed: (_loading || lines.isEmpty) ? null : _copyCurrentLogs,
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: Text(l10n.logViewerCopyCurrent),
                ),
                FilledButton.icon(
                  onPressed: _saving ? null : _saveLogs,
                  icon: const Icon(Icons.save_alt_rounded, size: 16),
                  label: Text(l10n.errExportFullLogs),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
