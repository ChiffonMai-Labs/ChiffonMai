import 'dart:async';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/entity/chongxi/MaimaiServerStatusModel.dart';
import 'package:my_first_flutter_app/service/chongxi/MaimaiServerStatusService.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ExternalLaunchUtil.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/SettingsGroupUi.dart';
import '../../utils/AppDesignTokens.dart';

/// 舞萌服务器状态页面。
///
/// 数据来自 mai.chongxi.us 的机器人状态接口，页面直接展示接口提供的总览、
/// 各服务状态与延迟。
class MaimaiServerStatusPage extends StatefulWidget {
  const MaimaiServerStatusPage({super.key});

  @override
  State<MaimaiServerStatusPage> createState() => _MaimaiServerStatusPageState();
}

class _MaimaiServerStatusPageState extends State<MaimaiServerStatusPage> {
  MaimaiServerStatusEntity? _serverStatus;
  bool _isLoading = false;
  Timer? _expiry;

  @override
  void initState() {
    super.initState();
    _loadServerStatus();
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }

  Future<void> _loadServerStatus() async {
    if (!mounted || _isLoading) return;
    setState(() => _isLoading = true);
    final status = await MaimaiServerStatusService.getServerStatus(refresh: true);
    if (!mounted) return;
    _expiry?.cancel();
    setState(() {
      _serverStatus = status;
      _isLoading = false;
    });
    if (status != null) {
      _expiry = Timer(MaimaiServerStatusService.remaining(status), () {
        if (!mounted) return;
        setState(() => _serverStatus = null);
        _loadServerStatus();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundPageScaffold(
      title: context.l10n.featureServerStatus,
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: AnimatedSwitcher(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: !_isLoading && _serverStatus == null
            ? KeyedSubtree(
                key: const ValueKey('server-status-error'),
                child: _buildErrorState(),
              )
            : KeyedSubtree(
                key: ValueKey(_isLoading && _serverStatus == null
                    ? 'server-status-loading'
                    : 'server-status-loaded'),
                child: _buildServerStatusContent(),
              ),
      ),
    );
  }

  Widget _buildErrorState() {
    final last = MaimaiServerStatusService.lastTimestamp;
    return EmptyState(
      icon: Icons.cloud_off_outlined,
      title: context.l10n.featureStatusUnknown,
      message: [
        context.l10n.flowServerStatusIsTemporarilyUnavailable,
        if (last != null) context.l10n.flowUpdatedP02(last),
      ].join('\n'),
      actionLabel: context.l10n.flowRetry,
      actionIcon: Icons.refresh_rounded,
      onAction: _loadServerStatus,
    );
  }

  Widget _buildServerStatusContent() {
    final status = _serverStatus;
    if (status == null) return _buildLoadingContent();

    return RefreshIndicator(
      onRefresh: _loadServerStatus,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          24,
        ),
        children: [
          TextButton.icon(
            onPressed: () => ExternalLaunchUtil.open(
              Uri.parse('https://mai.chongxi.us/'),
            ),
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: Text(context.l10n.flowDataFromIsMaiDownByChongxi),
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            ),
          ),
          const SizedBox(height: 4),
          _buildOverviewCard(status),
          const SizedBox(height: AppDesignTokens.sectionGap),
          SettingsGroup(
            title: context.l10n.flowServiceStatus,
            children: [
              for (final service in status.services) _buildServiceRow(service),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingContent() {
    return SkeletonPulse(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          0,
          AppDesignTokens.gutter,
          24,
        ),
        children: [
          TextButton.icon(
            onPressed: null,
            icon: const Icon(Icons.open_in_new_rounded, size: 16),
            label: Text(context.l10n.flowDataFromIsMaiDownByChongxi),
            style: TextButton.styleFrom(
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            ),
          ),
          const SizedBox(height: 4),
          const AppCard(
            padding: EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SkeletonBox(width: 32, height: 32, radius: 10),
                    SizedBox(width: 12),
                    Expanded(child: SkeletonBox(height: 20)),
                    SizedBox(width: 12),
                    SkeletonBox(
                      width: 60,
                      height: 28,
                      radius: AppDesignTokens.radiusPill,
                    ),
                  ],
                ),
                SizedBox(height: 12),
                SkeletonBox(height: 14),
                SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    SkeletonBox(width: 92, height: 28, radius: 999),
                    SkeletonBox(width: 80, height: 28, radius: 999),
                    SkeletonBox(width: 74, height: 28, radius: 999),
                  ],
                ),
                SizedBox(height: 12),
                SkeletonBox(width: 140, height: 12),
              ],
            ),
          ),
          const SizedBox(height: AppDesignTokens.sectionGap),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
            child: Text(
              context.l10n.flowServiceStatus,
              style: SettingsTypography.groupLabel(context),
            ),
          ),
          AppCard(
            radius: AppDesignTokens.radiusCard,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < 3; i++) ...[
                  if (i > 0) const SettingsDivider(),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        SkeletonBox(width: 32, height: 32, radius: 10),
                        SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SkeletonBox(width: 120, height: 14),
                              SizedBox(height: 6),
                              SkeletonBox(width: 76, height: 11),
                            ],
                          ),
                        ),
                        SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SkeletonBox(width: 44, height: 13),
                            SizedBox(height: 6),
                            SkeletonBox(width: 52, height: 11),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(MaimaiServerStatusEntity status) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final color = _statusColor(status.status);
    final latency = status.latency.currentMs;
    final reports = status.reports;
    final statusLabel = status.statusText.isEmpty
        ? (status.isHealthy
            ? context.l10n.flowHealthy
            : context.l10n.flowUnhealthy)
        : status.statusText;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SettingsIconTile(icon: Icons.dns_outlined, color: color),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  status.verdictText,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              AppBadge(
                text: statusLabel,
                background: color.withValues(alpha: 0.14),
                foreground: color,
                numeric: false,
                fontSize: 12,
              ),
            ],
          ),
          if (status.summary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              status.summary,
              style: SettingsTypography.rowSubtitle(context),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildMetricChip(
                Icons.speed_outlined,
                latency == null
                    ? context.l10n.flowLatency
                    : context.l10n.flowLatencyP0Ms((latency).toString()),
                _latencyColor(latency),
              ),
              if (status.latency.loadText.isNotEmpty)
                _buildMetricChip(
                  Icons.swap_vert_rounded,
                  status.latency.loadText,
                  scheme.primary,
                ),
              _buildMetricChip(
                Icons.check_circle_outline,
                context.l10n.flowHealthyP0((reports.normalCount).toString()),
                AppColors.successGreen(brightness),
              ),
              _buildMetricChip(
                Icons.warning_amber_rounded,
                context.l10n.flowIssuesP0((reports.anomalyCount).toString()),
                AppColors.warningOrange(brightness),
              ),
            ],
          ),
          if (status.timestamp.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              context.l10n.flowUpdatedP02((status.timestamp).toString()),
              style: SettingsTypography.rowSubtitle(context),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildServiceRow(MaimaiServiceStatus service) {
    final color = _statusColor(service.state);
    final icon = switch (service.state) {
      'ok' || 'normal' || 'up' => Icons.check_circle_outline_rounded,
      'warning' || 'degraded' => Icons.warning_amber_rounded,
      _ => Icons.error_outline_rounded,
    };
    return SettingsActionRow(
      icon: icon,
      iconColor: color,
      title: service.name.isEmpty ? service.key : service.name,
      subtitle: service.durationText.isEmpty ? null : service.durationText,
      showChevron: false,
      trailing: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            service.stateText,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          if (service.latency != null) ...[
            const SizedBox(height: 2),
            Text(
              '${service.latency} ms',
              style: AppTheme.number(
                fontSize: 11.5,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricChip(IconData icon, String text, Color color) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 5),
            Text(
              text,
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String state) {
    switch (state) {
      case 'ok':
      case 'normal':
      case 'up':
        return AppColors.successGreen(Theme.of(context).brightness);
      case 'warning':
      case 'degraded':
        return AppColors.warningOrange(Theme.of(context).brightness);
      default:
        return AppColors.errorRed(Theme.of(context).brightness);
    }
  }

  Color _latencyColor(int? latency) {
    if (latency == null) return Theme.of(context).colorScheme.onSurfaceVariant;
    if (latency < 50) {
      return AppColors.successGreen(Theme.of(context).brightness);
    }
    if (latency < 100) {
      return AppColors.warningOrange(Theme.of(context).brightness);
    }
    return AppColors.errorRed(Theme.of(context).brightness);
  }
}
