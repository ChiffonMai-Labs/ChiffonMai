import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/service/Backup/DataBackupService.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ExportPathUtil.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/ExportSuccessDialog.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ErrorMessageDialog.dart';
import '../../widgets/SettingsGroupUi.dart';

class DataBackupPage extends StatefulWidget {
  const DataBackupPage({super.key});

  @override
  State<DataBackupPage> createState() => _DataBackupPageState();
}

class _DataBackupPageState extends State<DataBackupPage> {
  final DataBackupService _service = DataBackupService();

  bool _isExporting = false;
  bool _isImporting = false;

  /// 已经确认、正在往 prefs 里写的那一段。
  ///
  /// 恢复是「先清空再逐键写入」，几百个键会明显卡一下。这一段必须一直挂着
  /// loading 且禁用按钮：既不给用户「点了没反应、是不是卡死了」的错觉，
  /// 也避免他连点两次、让两轮写入交错在同一份 prefs 上。
  bool _isRestoring = false;
  String? _lastExportPath;

  /// 任一导入/导出在进行中：两个按钮都要禁用，避免互相踩。
  bool get _busy => _isExporting || _isImporting;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final okColor = AppColors.successForeground(brightness);
    final warnColor = AppColors.warningOrange(brightness);
    final errColor = AppColors.errorRed(brightness);

    return BackgroundPageScaffold(
      title: l10n.featureDataBackup,
      resizeToAvoidBottomInset: false,
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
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
            // 备份说明默认收起，保持首屏紧凑，点开可看完整原文。
            SettingsCollapsibleGroup(
              icon: Icons.info_outline_rounded,
              title: l10n.backupScopeTitle,
              subtitle: l10n.backupScopeSummary,
              initiallyExpanded: false,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                  child: Text(
                    l10n.flowBackupsExportFavoritesChartNotesAccountProfiles,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 12.5,
                      height: 1.6,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDesignTokens.sectionGap),

            // 统一本地 JSON 备份分组卡
            SettingsGroup(
              title: l10n.backupLocalJsonGroup,
              children: [
                SettingsActionRow(
                  icon: Icons.file_upload_outlined,
                  title: l10n.flowExportBackup,
                  subtitle: l10n.flowExportLocalDataAsAJSONFile,
                  showChevron: false,
                  enabled: !_busy,
                  trailing: SettingsInlinePillButton(
                    label: _isExporting
                        ? l10n.flowExporting3
                        : l10n.backupExportShort,
                    emphasized: true,
                    loading: _isExporting,
                    onTap: _busy ? null : _handleExport,
                  ),
                  footer: _lastExportPath == null
                      ? null
                      : Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: okColor.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.check_circle_outline_rounded,
                                  size: 16, color: okColor),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  l10n.flowExportedToP0(
                                    _lastExportPath.toString(),
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: okColor,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
                SettingsActionRow(
                  icon: Icons.file_download_outlined,
                  iconColor: warnColor,
                  title: l10n.flowImportBackup,
                  subtitle: l10n.flowRestoreDataFromAJSONBackup,
                  showChevron: false,
                  enabled: !_busy,
                  trailing: SettingsInlinePillButton(
                    label: _isRestoring
                        ? l10n.flowRestoringData
                        : (_isImporting
                            ? l10n.flowImporting
                            : l10n.backupChooseFileShort),
                    loading: _isImporting || _isRestoring,
                    onTap: _busy ? null : _handleImport,
                  ),
                  footer: Text(
                    l10n.flowImportClearsAllCurrentLocalDataBefore,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: errColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleExport() async {
    if (!await ExportPathUtil.prepareForExport(context,
        subDir: '备份', title: context.l10n.flowChooseWhereToSaveTheBackup)) {
      return;
    }
    setState(() => _isExporting = true);

    try {
      String? fallbackPath;
      final path = await _service.exportToFile(
        onFallback: (value) => fallbackPath = value,
      );
      if (path != null && mounted) {
        setState(() {
          _lastExportPath = path;
          _isExporting = false;
        });
        await showExportSuccessDialog(
          context,
          filePath: path,
          fileName: context.l10n.flowBackupFile,
          fallbackPath: fallbackPath,
        );
      } else {
        if (mounted) {
          setState(() => _isExporting = false);
          AppToast.show(
            context.l10n.flowExportCancelled,
            tone: AppToastTone.info,
          );
        }
      }
    } catch (e, stack) {
      if (mounted) {
        setState(() => _isExporting = false);
        await showErrorMessageDialog(
          context,
          title: context.l10n.featureDataBackup,
          error: e,
          stack: stack,
          stage: '导出本地备份',
        );
      }
    }
  }

  Future<void> _handleImport() async {
    setState(() => _isImporting = true);

    try {
      final backup = await _service.importFromFile();

      if (!mounted) return;
      setState(() => _isImporting = false);

      if (backup == null) {
        return; // 用户取消
      }

      // 显示确认对话框
      final exportedAt = backup['exportedAt'] ?? context.l10n.flowUnknown;
      final keyCount = backup['keyCount'] ?? 0;
      final version = backup['version'] ?? '?';
      final fileCount =
          backup['files'] is Map ? (backup['files'] as Map).length : 0;
      final skippedCacheKeys = backup['skippedCacheKeys'];

      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AppAlertDialog(
          scrollable: true,
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: AppColors.warningOrange(Theme.of(context).brightness),
                  size: 28),
              const SizedBox(width: 8),
              Text(context.l10n.flowConfirmRestore),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n
                  .flowRestoringOverwritesCurrentLocalSettingsAndProfiles),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.surface,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.flowBackupVersionVP0((version).toString()),
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      context.l10n.flowExportedP0((exportedAt).toString()),
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      context.l10n
                          .flowContainsP0DataItems((keyCount).toString()),
                      style: const TextStyle(fontSize: 13),
                    ),
                    Text(
                      context.l10n.flowUserFilesP0((fileCount).toString()),
                      style: const TextStyle(fontSize: 13),
                    ),
                    if (skippedCacheKeys != null)
                      Text(
                        context.l10n.flowExcludedP0CacheItems(
                          (skippedCacheKeys).toString(),
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.flowSongMaidataAndLeaderboardCachesAreExcluded,
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.flowThisCannotBeUndoneContinue,
                style: TextStyle(
                  color: AppColors.errorRed(Theme.of(context).brightness),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: Text(context.l10n.featureCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor:
                    AppColors.warningOrange(Theme.of(context).brightness),
                foregroundColor: Colors.white,
              ),
              child: Text(context.l10n.flowRestore),
            ),
          ],
        ),
      );

      if (confirm == true) {
        // 恢复期间一直挂 loading 并禁用按钮：这一段要逐键写 prefs，会明显卡一下，
        // 不给反馈的话用户会以为「导入卡死」，还可能连点触发第二轮写入。
        if (mounted) setState(() => _isRestoring = true);
        try {
          final count = await _service.restoreBackup(backup);
          // 把恢复到内存的各个单例重新读一遍：这些 Store 的保存都是整体写回，
          // 不重载的话用户恢复后随手改一下，就会用旧值把刚导入的数据盖掉。
          await _service.reloadAfterRestore();
          if (mounted) {
            AppToast.show(
              context.l10n.flowRestoredP0SettingsAndP1UserFiles(
                (count).toString(),
                (fileCount).toString(),
              ),
              tone: AppToastTone.success,
            );
          }
        } finally {
          if (mounted) setState(() => _isRestoring = false);
        }
      }
    } catch (e, stack) {
      if (mounted) {
        setState(() {
          _isImporting = false;
          _isRestoring = false;
        });
        await showErrorMessageDialog(
          context,
          title: context.l10n.flowImportFailed,
          error: e,
          stack: stack,
          stage: '导入并恢复备份',
        );
      }
    }
  }
}
