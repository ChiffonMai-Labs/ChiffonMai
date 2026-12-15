import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';

import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcGatewaySettings.dart';
import '../../service/AWMC/AwmcPlayCountStore.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/QrQuickFillButtons.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';

/// 独立读取机台游玩次数的结果。
class AwmcPlayCountSyncOutcome {
  final bool cancelled;
  final bool ok;
  final int cachedRecords;
  final String? message;

  const AwmcPlayCountSyncOutcome({
    this.cancelled = false,
    this.ok = false,
    this.cachedRecords = 0,
    this.message,
  });

  static const userCancelled = AwmcPlayCountSyncOutcome(cancelled: true);
}

/// 游玩次数独立功能：一张二维码只发出一次上游 `/v1/user/music` 请求。
class AwmcPlayCountSyncFlow {
  AwmcPlayCountSyncFlow._();

  static Future<AwmcPlayCountSyncOutcome> run(
    BuildContext context, {
    void Function(String label)? onBusy,
    VoidCallback? onIdle,
  }) async {
    final l10n = context.l10n;
    // 先立即弹出二维码输入弹窗，网关探活在弹窗内部并发执行，避免最长 15s 无窗口反馈。
    final qrCode = await _askQrCode(context);
    if (qrCode == null) return AwmcPlayCountSyncOutcome.userCancelled;

    onBusy?.call(l10n.flowReadingCabinetPlayCount);
    try {
      final source = AwmcPlayCountStore.activeSource;
      final result = await AwmcPlayCountStore.refreshFromGateway(
        token: '',
        qrcode: qrCode,
        source: source,
      );
      await AwmcAuditLog.record(result, note: l10n.flowReadPlayCountsSeparately);
      if (!result.ok) {
        return AwmcPlayCountSyncOutcome(message: result.displayMessage);
      }
      return AwmcPlayCountSyncOutcome(
        ok: true,
        cachedRecords: AwmcPlayCountStore.size,
      );
    } catch (error) {
      return AwmcPlayCountSyncOutcome(message: '$error');
    } finally {
      onIdle?.call();
    }
  }

  static Future<String?> _askQrCode(BuildContext context) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PlayCountQrDialog(),
    );
  }
}

/// 游玩次数二维码输入弹窗：进入即异步探活 AWMC 网关，用户输入与探活并发进行。
class _PlayCountQrDialog extends StatefulWidget {
  const _PlayCountQrDialog();

  @override
  State<_PlayCountQrDialog> createState() => _PlayCountQrDialogState();
}

class _PlayCountQrDialogState extends State<_PlayCountQrDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _checkingGateway = true;
  String? _gatewayError;

  @override
  void initState() {
    super.initState();
    _checkGateway(fromInit: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkGateway({bool fromInit = false}) async {
    final note = appL10n.flowGatewayCheckBeforeReadingPlayCounts;
    if (!fromInit) {
      setState(() {
        _checkingGateway = true;
        _gatewayError = null;
      });
    }
    try {
      final probeTimeout = await AwmcGatewaySettings.loadProbeTimeout();
      final health = await AwmcApiService.health(
        token: '',
        timeout: probeTimeout,
      );
      await AwmcAuditLog.record(health, note: note);
      if (!mounted) return;
      if (health.ok) {
        setState(() {
          _checkingGateway = false;
          _gatewayError = null;
        });
      } else {
        setState(() {
          _checkingGateway = false;
          _gatewayError = health.maintenance
              ? health.displayMessage
              : context.l10n.flowAWMCGatewayUnavailableP0(health.displayMessage);
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _checkingGateway = false;
        _gatewayError = context.l10n.flowAWMCGatewayUnavailableP0('$e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final gatewayReady = !_checkingGateway && _gatewayError == null;

    return AppAlertDialog(
      title: Row(
        children: [
          const Icon(Icons.numbers_rounded, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(l10n.featureRefreshCabinetPlayCount)),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_checkingGateway) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Row(
                  children: [
                    const ExpressiveLoadingIndicator(size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.flowCheckingAWMCGateway2,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ] else if (_gatewayError != null) ...[
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.errorContainer.withValues(alpha: 0.45),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  border: Border.all(
                      color: scheme.error.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded,
                        size: 16, color: scheme.error),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _gatewayError!,
                        style: TextStyle(fontSize: 12, color: scheme.error),
                      ),
                    ),
                    TextButton(
                      onPressed: _checkGateway,
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: Text(l10n.flowRetry),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              l10n.flowThisReadsOnlyTheActiveAccountPlay,
              style: TextStyle(
                fontSize: 13,
                color: AppColors.greyHint(brightness),
              ),
            ),
            const SizedBox(height: 12),
            QrQuickFillButtons(
              controller: _controller,
              compact: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: l10n.flowMaimaiDXCHUNITHMLoginQRSGWCMAID2,
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: !gatewayReady
                  ? null
                  : () {
                      final qr = _controller.text.trim();
                      if (qr.isEmpty || !qr.startsWith('SGWCMAID')) {
                        AppToast.show(
                            l10n.flowEnterAValidSGWCMAIDCabinetLoginQR,
                            tone: AppToastTone.warning);
                        return;
                      }
                      Navigator.of(context).pop(qr);
                    },
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.flowReadPlayCount),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.featureCancel),
        ),
      ],
    );
  }
}
