import 'package:flutter/material.dart';

import '../utils/AppTheme.dart';
import '../utils/CurrentDataSourceNotifier.dart';
import '../utils/ExternalLaunchUtil.dart';
import 'AppDialogs.dart';
import 'RefreshDataDialog.dart' show launchUrlFallback;

/// 浏览器 OAuth 登录态沿用（防串授权）操作前提示条。
///
/// 当用户在「添加同源新账号」或「重新授权/换号」时，系统浏览器里往往还留着上一个账号的
/// Cookie。尤其水鱼认证中心在同浏览器已登录时会跳过确认页，直接把原账号回传给 App。
Widget buildOAuthCrossAccountTip(
  BuildContext context, {
  required RefreshDataSource source,
  required bool addingNewAccount,
}) {
  final scheme = Theme.of(context).colorScheme;
  final brightness = Theme.of(context).brightness;
  final warning = AppColors.warningOrange(brightness);
  final accent = addingNewAccount ? warning : scheme.primary;
  final siteName = switch (source) {
    RefreshDataSource.shuiyu => '水鱼（auth.diving-fish.com）',
    RefreshDataSource.luoxue => '落雪（maimai.lxns.net）',
    RefreshDataSource.awmc => 'AWMC 论坛（bbs.wmc.pub）',
  };
  final text = addingNewAccount
      ? (source == RefreshDataSource.shuiyu
          ? '添加水鱼新账号防串号提示：若系统浏览器已登录其他水鱼账号，授权中心会静默沿用原账号。请先在浏览器退出 $siteName，或点击下方「复制链接」后粘贴到无痕/隐私窗口打开。'
          : '添加新账号防串号提示：若浏览器当前已登录原账号，授权时可能直接沿用旧账号。请先在 $siteName 切换账号，或点击「复制链接」粘贴到无痕/隐私窗口完成授权。')
      : (source == RefreshDataSource.shuiyu
          ? '如需切换水鱼账号：请先在浏览器退出 $siteName，或复制授权链接到无痕/隐私窗口登录目标账号，避免静默沿用原账号。'
          : '如需切换绑定账号：请先在浏览器退出当前 $siteName 登录态，或使用无痕/隐私窗口打开授权链接。');

  return Container(
    width: double.infinity,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: accent.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: addingNewAccount
            ? accent.withValues(alpha: 0.35)
            : scheme.outlineVariant,
      ),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          addingNewAccount
              ? Icons.warning_amber_rounded
              : Icons.privacy_tip_outlined,
          size: 16,
          color: accent,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              color: addingNewAccount ? accent : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    ),
  );
}

/// 检测到「添加同源新账号」却返回了本机已存在账号时的排查与一键恢复弹窗。
/// 返回 `true` 表示用户希望重新发起授权流程。
Future<bool> showCrossAccountDetectedDialog(
  BuildContext context, {
  required RefreshDataSource source,
  required String accountId,
  String displayName = '',
}) async {
  final idLabel = source.idIsQQ ? 'QQ $accountId' : 'ID $accountId';
  final who =
      displayName.trim().isNotEmpty ? '${displayName.trim()}（$idLabel）' : idLabel;
  final (primaryUrl, primaryLabel, secondaryUrl, secondaryLabel) =
      switch (source) {
    RefreshDataSource.shuiyu => (
        'https://auth.diving-fish.com/logout',
        '退出浏览器水鱼登录',
        'https://auth.diving-fish.com/apps',
        '查看水鱼已授权应用',
      ),
    RefreshDataSource.luoxue => (
        'https://maimai.lxns.net/',
        '打开落雪查分器切换账号',
        null,
        null,
      ),
    RefreshDataSource.awmc => (
        'https://bbs.wmc.pub/',
        '打开 AWMC 论坛切换账号',
        null,
        null,
      ),
  };

  Future<void> openPage(BuildContext dialogCtx, String url) async {
    try {
      if (await ExternalLaunchUtil.openString(url)) return;
    } catch (_) {}
    if (!dialogCtx.mounted) return;
    launchUrlFallback(url, dialogCtx);
  }

  final retry = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) {
      final brightness = Theme.of(dialogCtx).brightness;
      final scheme = Theme.of(dialogCtx).colorScheme;
      final warning = AppColors.warningOrange(brightness);
      return AppAlertDialog(
        title: Row(
          children: [
            Icon(Icons.manage_accounts_outlined, size: 22, color: warning),
            const SizedBox(width: 8),
            const Expanded(child: Text('检测到授权仍返回已有账号')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '本次浏览器授权回传的是本机已保存的 ${source.displayName} 账号：$who（已为你刷新并保留该账号的授权令牌）。',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: warning.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: Text(
                  source == RefreshDataSource.shuiyu
                      ? '常见原因：系统浏览器仍保持原水鱼账号登录态，因此再次授权会直接静默沿用原账号。\n\n解决步骤：\n1. 点击下方「退出浏览器水鱼登录」清掉网页登录态；\n2. 回到本弹窗点击「重新发起授权」（或复制新链接到无痕窗口）登录另一个水鱼账号。'
                      : '常见原因：系统浏览器仍保留原账号登录态，授权时直接沿用了当前网页账号。\n\n解决步骤：\n1. 点击下方按钮前往网页退出当前账号；\n2. 回到本弹窗点击「重新发起授权」（或使用无痕/隐私窗口）授权另一个账号。',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => openPage(dialogCtx, primaryUrl),
                    icon: const Icon(Icons.logout_rounded, size: 16),
                    label: Text(primaryLabel),
                  ),
                  if (secondaryUrl != null && secondaryLabel != null)
                    OutlinedButton.icon(
                      onPressed: () => openPage(dialogCtx, secondaryUrl),
                      icon: const Icon(Icons.apps_outlined, size: 16),
                      label: Text(secondaryLabel),
                    ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('我知道了'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('重新发起授权'),
          ),
        ],
      );
    },
  );
  return retry == true;
}
