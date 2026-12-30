import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constant/AppLinks.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../service/Account/AccountDeletionService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/SettingsGroupUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';

/// 删除 App 内的账号数据。
///
/// 只删 ChiffonMai 本机数据与自家服务端的评论/评分/排行，第三方平台账号保留；
/// 服务端删除是尽力而为，失败项提供邮件申请入口。
class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  List<DeletionAccount> _accounts = const [];
  bool _loading = true;
  bool _running = false;
  String _progress = '';
  AccountDeletionReport? _report;

  /// 完成后账号列表已清空，邮件里仍要带上刚删过的身份。
  List<String> _lastAccounts = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final accounts = await AccountDeletionService.loadAccounts();
    if (!mounted) return;
    setState(() {
      _accounts = accounts;
      _loading = false;
    });
  }

  Future<void> _start() async {
    if (_running || _accounts.isEmpty) return;
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AppDialog(
        title: l10n.deleteAccountConfirmTitle,
        tone: AppDialogTone.warning,
        icon: Icons.delete_forever_outlined,
        content: Text(l10n.deleteAccountConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.flowDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _running = true;
      _report = null;
      _lastAccounts = _accounts.map((e) => e.playerId).toList();
      _progress = l10n.deleteAccountProgressHint;
    });
    try {
      final report = await AccountDeletionService.deleteAll(
        _accounts,
        onProgress: (label) {
          if (!mounted) return;
          setState(() => _progress = label);
        },
      );
      if (!mounted) return;
      setState(() {
        _report = report;
        _accounts = const [];
      });
    } catch (error) {
      if (!mounted) return;
      AppToast.show(context.l10n.deleteAccountFailed, tone: AppToastTone.error);
      debugPrint('[DeleteAccount] $error');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  Future<void> _open(Uri uri) async {
    if (await ExternalLaunchUtil.open(uri)) return;
    if (!mounted) return;
    await ExternalLaunchUtil.copyFallback(context, uri.toString());
  }

  Future<void> _email() async {
    final l10n = context.l10n;
    final accounts = _lastAccounts;
    final body = [
      l10n.deleteAccountEmailIntro,
      if (accounts.isNotEmpty) ...accounts,
      if (_report?.failures.isNotEmpty == true) ...[
        '',
        l10n.deleteAccountResultFailures,
        ..._report!.failures,
      ],
      '',
      'App: ChiffonMai',
    ].join('\n');
    final uri = Uri(
      scheme: 'mailto',
      path: AppLinks.supportEmail,
      queryParameters: {
        'subject': l10n.deleteAccountEmailSubject,
        'body': body,
      },
    );
    if (await ExternalLaunchUtil.open(uri)) return;
    await Clipboard.setData(ClipboardData(text: body));
    if (!mounted) return;
    AppToast.show(
      context.l10n.commentReportCopied,
      tone: AppToastTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return PopScope(
      canPop: !_running,
      child: BackgroundPageScaffold(
        title: l10n.deleteAccountTitle,
        onBack: _running ? () {} : null,
        child: _loading
            ? const Center(child: ExpressiveLoadingIndicator.contained(size: 48))
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppDesignTokens.gutter,
                  8,
                  AppDesignTokens.gutter,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 顶部紧凑风险提示条
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: scheme.error.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(
                          AppDesignTokens.radiusCard,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SettingsIconTile(
                            icon: Icons.delete_forever_outlined,
                            color: scheme.error,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.deleteAccountHero,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.5,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDesignTokens.sectionGap),
                    if (_running)
                      SettingsGroup(
                        children: [
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.deleteAccountProgressTitle,
                                  style: SettingsTypography.rowTitle(context),
                                ),
                                const SizedBox(height: 10),
                                const SmoothLinearProgressIndicator(value: null),
                                const SizedBox(height: 10),
                                Text(
                                  _progress,
                                  style: SettingsTypography.rowSubtitle(context),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else if (_report != null)
                      _buildResult(context)
                    else ...[
                      _buildAccountsGroup(context),
                      const SizedBox(height: AppDesignTokens.sectionGap),
                      _buildScopeAndLinksGroup(context),
                      const SizedBox(height: AppDesignTokens.sectionGap),
                      FilledButton.icon(
                        onPressed: _accounts.isEmpty ? null : _start,
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: Text(l10n.deleteAccountButton),
                        style: FilledButton.styleFrom(
                          backgroundColor: scheme.error,
                          foregroundColor: scheme.onError,
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildAccountsGroup(BuildContext context) {
    final l10n = context.l10n;
    return SettingsGroup(
      title: l10n.deleteAccountAccountsHeader,
      children: [
        if (_accounts.isEmpty)
          SettingsActionRow(
            icon: Icons.account_circle_outlined,
            title: l10n.deleteAccountEmpty,
            subtitle: l10n.deleteAccountBackupHint,
            showChevron: false,
            enabled: false,
          )
        else ...[
          for (var i = 0; i < _accounts.length; i++)
            SettingsActionRow(
              icon: Icons.account_circle_outlined,
              title: '${_accounts[i].source.displayName} · ${_accounts[i].label}',
              subtitle:
                  i == _accounts.length - 1 ? l10n.deleteAccountBackupHint : null,
              showChevron: false,
            ),
        ],
      ],
    );
  }

  Widget _buildScopeAndLinksGroup(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return SettingsGroup(
      title: l10n.deleteAccountWillDelete,
      children: [
        SettingsActionRow(
          icon: Icons.phone_iphone_rounded,
          iconColor: scheme.error,
          title: l10n.deleteAccountLocal,
          showChevron: false,
        ),
        SettingsActionRow(
          icon: Icons.cloud_outlined,
          iconColor: scheme.error,
          title: l10n.deleteAccountServer,
          showChevron: false,
        ),
        SettingsActionRow(
          icon: Icons.autorenew_rounded,
          iconColor: scheme.error,
          title: l10n.deleteAccountAutoSync,
          showChevron: false,
        ),
        SettingsActionRow(
          icon: Icons.public_rounded,
          title: l10n.deleteAccountKeep,
          subtitle: '${l10n.deleteAccountKeepExternal}\n${l10n.deleteAccountKeepLocal}',
          showChevron: false,
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.deleteAccountExternalHint,
                style: SettingsTypography.rowSubtitle(context),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  SettingsInlinePillButton(
                    label: l10n.deleteAccountOpenFish,
                    onTap: () =>
                        _open(Uri.parse(AppLinks.divingFishRegistrationUrl)),
                  ),
                  SettingsInlinePillButton(
                    label: l10n.deleteAccountOpenLxns,
                    onTap: () =>
                        _open(Uri.parse(AppLinks.luoXueRegistrationUrl)),
                  ),
                  SettingsInlinePillButton(
                    label: l10n.deleteAccountOpenAwmc,
                    onTap: () => _open(Uri.parse(AppLinks.awmcNetUrl)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResult(BuildContext context) {
    final l10n = context.l10n;
    final report = _report!;
    final scheme = Theme.of(context).colorScheme;
    return SettingsGroup(
      children: [
        SettingsActionRow(
          icon: Icons.check_circle_outline_rounded,
          title: l10n.deleteAccountResultTitle,
          subtitle: l10n.deleteAccountResultCounts(
            report.comments,
            report.ratings,
            report.rankings,
          ),
          showChevron: false,
          footer: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (report.hasFailures) ...[
                Text(
                  l10n.deleteAccountResultFailures,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: scheme.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                for (final failure in report.failures)
                  Text(
                    '• $failure',
                    style: SettingsTypography.rowSubtitle(context),
                  ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                onPressed: _email,
                icon: const Icon(Icons.mail_outline_rounded),
                label: Text(l10n.deleteAccountEmailButton),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.deleteAccountDone),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
