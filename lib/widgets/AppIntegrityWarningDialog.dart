import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../constant/AppLinks.dart';
import '../l10n/LocalizationsExtension.dart';
import '../service/System/AppIntegrityService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/ExternalLaunchUtil.dart';
import 'AppDialogs.dart';

/// 弹出不可直接关闭的 5 秒硬控安全警告弹窗，提示安装包可能已被修改。
Future<void> showAppIntegrityWarningDialog(
  BuildContext context,
  AppIntegrityReport report,
) {
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _AppIntegrityWarningDialog(report: report),
  );
}

class _AppIntegrityWarningDialog extends StatefulWidget {
  final AppIntegrityReport report;

  const _AppIntegrityWarningDialog({required this.report});

  @override
  State<_AppIntegrityWarningDialog> createState() =>
      _AppIntegrityWarningDialogState();
}

class _AppIntegrityWarningDialogState
    extends State<_AppIntegrityWarningDialog> {
  static const int _initialCountdownSeconds = 5;

  int _remainingSeconds = _initialCountdownSeconds;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() => _remainingSeconds = 0);
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _openUrl(String url) async {
    final opened = await ExternalLaunchUtil.openString(url);
    if (!opened && mounted) {
      await ExternalLaunchUtil.copyFallback(
        context,
        url,
        message: context.l10n.integrityWarningLinkCopied,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final report = widget.report;
    final isIos = Platform.isIOS || report.platform == 'ios';
    final primaryUrl = isIos ? AppLinks.appStoreUrl : AppLinks.officialSite;
    final primaryLabel = isIos
        ? l10n.integrityWarningDownloadAppStore
        : l10n.integrityWarningDownloadOfficial;

    final reasons = <String>[
      if (!report.packageValid)
        l10n.integrityWarningPackageMismatch(
          report.actualPackageName.isEmpty ? '-' : report.actualPackageName,
          report.expectedPackageName,
        ),
      if (!report.signatureValid) l10n.integrityWarningSignatureMismatch,
      if (report.packageValid && report.signatureValid)
        l10n.integrityWarningUnknownFailure,
    ];

    return PopScope(
      canPop: false,
      child: AppAlertDialog(
        icon: appDialogIconTile(Icons.gpp_maybe_rounded, scheme.error),
        title: Text(l10n.integrityWarningTitle),
        scrollable: true,
        actionColumns: 1,
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.45),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                border: Border.all(
                  color: scheme.error.withValues(alpha: 0.35),
                ),
              ),
              child: Text(
                l10n.integrityWarningSummary,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.5,
                  color: scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (idx, reason) in reasons.indexed) ...[
                    if (idx > 0) const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 15,
                            color: scheme.error,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            reason,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.4,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            if (!isIos) ...[
              const SizedBox(height: 10),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _openUrl(AppLinks.latestReleaseUrl),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(l10n.integrityWarningDownloadGithub),
                ),
              ),
            ],
          ],
        ),
        actions: [
          FilledButton.icon(
            onPressed: () => _openUrl(primaryUrl),
            icon: Icon(
              isIos ? Icons.storefront_rounded : Icons.download_rounded,
              size: 18,
            ),
            label: Text(primaryLabel),
          ),
          OutlinedButton(
            onPressed: _remainingSeconds > 0
                ? null
                : () => Navigator.of(context).pop(),
            child: Text(
              _remainingSeconds > 0
                  ? l10n.integrityWarningContinueCountdown('$_remainingSeconds')
                  : l10n.integrityWarningContinue,
            ),
          ),
        ],
      ),
    );
  }
}
