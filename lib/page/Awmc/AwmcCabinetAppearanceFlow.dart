import '../../utils/AppError.dart';
import '../../service/RankingList/RankingUploadGuard.dart';
import 'package:flutter/material.dart';

import '../../entity/AWMC/AwmcCabinetAppearance.dart';
import '../../entity/LuoXue/Collection.dart';
import '../../l10n/LocalizationsExtension.dart';
import '../../manager/LuoXue/CollectionsManager.dart';
import '../../service/AWMC/AwmcApiService.dart';
import '../../service/AWMC/AwmcCabinetData.dart';
import '../../service/AWMC/AwmcStore.dart';
import '../../service/Community/CommunityAvatarStore.dart';
import '../../service/Community/CommunityTravelAppearanceStore.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ExpressiveLoadingIndicator.dart';
import '../../widgets/LxnsAssetImage.dart';
import '../../widgets/SyncDialogUi.dart';
import '../../widgets/TrophyTitleBadge.dart';
import '../Community/CommunityTravelAppearancePage.dart';

abstract final class AwmcCabinetAppearanceFlow {
  static Future<void> run(
    BuildContext context, {
    required ValueChanged<String> onProgress,
  }) async {
    final l10n = context.l10n;
    final store = CommunityAvatarStore.instance;
    final player = await store.cabinetImportPlayer();
    if (!context.mounted) return;
    if (player == null) {
      AppToast.show(l10n.cabinetAppearanceSignIn, tone: AppToastTone.warning);
      return;
    }
    try {
      await RankingUploadGuard.check(player);
    } on AppError catch (e) {
      if (context.mounted) AppToast.showError(e);
      return;
    }
    if (!context.mounted || store.value.playerId != player) return;
    // 立即弹出二维码输入框，同时并发同步云端装扮状态，避免先等网络请求再弹框。
    final syncFuture = store.sync(player);
    final cachedAppearance =
        await AwmcCabinetData.loadCachedCabinetAppearance(playerId: player);
    if (!context.mounted || store.value.playerId != player) return;
    final choice = await showDialog<({String? qr, bool useCached})>(
      context: context,
      builder: (_) => _CabinetAppearanceQrDialog(
        expectedPlayerId: player,
        initialSyncFuture: syncFuture,
        onRetrySync: () => store.sync(player),
        cachedUpdatedAtMs: cachedAppearance?.updatedAtMs,
      ),
    );
    if (choice == null || !context.mounted || store.value.playerId != player) {
      return;
    }
    if (store.value.level != AvatarSyncLevel.synced) {
      AppToast.show(l10n.cabinetAppearanceCouldNotCheckCloud,
          tone: AppToastTone.warning);
      return;
    }
    AwmcCabinetAppearance? cabinet;
    if (choice.useCached && cachedAppearance != null) {
      cabinet = cachedAppearance.appearance;
    } else {
      final qr = choice.qr;
      if (qr == null) return;
      onProgress(l10n.cabinetAppearanceReading);
      final response = await AwmcApiService.userData(token: '', qrcode: qr);
      await AwmcAuditLog.record(response, note: l10n.cabinetAppearanceSync);
      if (!context.mounted || store.value.playerId != player) return;
      if (!response.ok) {
        AppToast.showError(AppError(
          code: response.maintenance ? 'SRV-DX-MAINTENANCE' : 'DATA-CABINET-STYLE',
          httpStatus: response.httpStatus,
          userMessage: response.displayMessage,
          stage: '同步机台装扮',
        ));
        return;
      }
      cabinet =
          AwmcCabinetAppearance.fromBusinessData(response.businessData);
      if (cabinet != null && cabinet.hasImportableChoices) {
        await AwmcCabinetData.saveCachedCabinetAppearance(
          cabinet,
          playerId: player,
        );
        if (!context.mounted || store.value.playerId != player) return;
      }
    }
    if (cabinet == null || !cabinet.hasImportableChoices) {
      AppToast.show(l10n.cabinetAppearanceEmpty, tone: AppToastTone.warning);
      return;
    }
    final collections = CollectionsManager();
    final requested = <String, Iterable<int?>>{
      'icons': [cabinet.avatarId],
      'plates': [cabinet.plateId],
      'frames': [cabinet.frameId],
      'trophies': [cabinet.trophyId],
      'partners': [cabinet.partnerId],
      'travelBuddies': cabinet.travelSlots ?? const [],
    };
    final catalogs = Map.fromEntries(await Future.wait([
      for (final entry in requested.entries)
        if (entry.value.any((id) => id != null && id > 0))
          collections.fetchCatalog(entry.key).then((catalog) {
            return MapEntry(entry.key, {
              for (final item
                  in catalog?.entriesFor(entry.key) ?? <Collection>[])
                if (entry.value.contains(item.id)) item.id: item,
            });
          }),
    ]));
    if (!context.mounted || store.value.playerId != player) return;

    Collection? resolve(String catalog, int? id) => id == null || id <= 0
        ? null
        : catalogs[catalog]?[id] ?? Collection(id: id, name: '');
    final avatar = resolve('icons', cabinet.avatarId);
    final plate = resolve('plates', cabinet.plateId);
    final frame = resolve('frames', cabinet.frameId);
    final trophy = resolve('trophies', cabinet.trophyId);
    final partner = resolve('partners', cabinet.partnerId);
    final slots = cabinet.travelSlots
        ?.map((id) => resolve('travelBuddies', id))
        .toList(growable: false);
    final saved =
        CommunityTravelAppearanceStore.parseTeam(store.value.travelTeam);
    final progress = {
      for (final member in saved ?? <CommunityTravelMember>[])
        member.character.id: member,
    };
    final team = cabinet.hasCompleteTeam
        ? [
            for (final slot in slots!.cast<Collection>())
              CommunityTravelMember(slot,
                  level: progress[slot.id]?.level ?? 1,
                  superAwakening: progress[slot.id]?.superAwakening ?? 0),
          ]
        : null;
    final resolvedCabinet = cabinet;
    final confirmed = await showDialog<({List<CommunityTravelMember>? team})>(
      context: context,
      builder: (_) => _CabinetAppearanceReview(
        cabinet: resolvedCabinet,
        avatar: avatar,
        plate: plate,
        frame: frame,
        trophy: trophy,
        partner: partner,
        slots: slots,
        team: team,
      ),
    );
    if (!context.mounted || confirmed == null) return;
    onProgress(l10n.cabinetAppearanceSaving);
    final synced = await store.importCabinetAppearance(
      player,
      avatarId: avatar?.id,
      collectibles: {
        if (cabinet.plateId != null) 'nameplate': plate,
        if (cabinet.frameId != null) 'frame': frame,
        if (cabinet.trophyId != null) 'trophy': trophy,
      },
      members: confirmed.team,
      partner: partner,
    );
    if (!context.mounted) return;
    AppToast.show(
      switch (synced) {
        true => l10n.svcCommunityAppearanceSynced,
        false => l10n.svcAppearanceWaitingToSyncTapToRetry,
        null => l10n.cabinetAppearanceAccountChanged,
      },
      tone: synced == true ? AppToastTone.success : AppToastTone.warning,
    );
  }
}

class _CabinetAppearanceQrDialog extends StatefulWidget {
  final String expectedPlayerId;
  final Future<void> initialSyncFuture;
  final Future<void> Function() onRetrySync;
  final int? cachedUpdatedAtMs;

  const _CabinetAppearanceQrDialog({
    required this.expectedPlayerId,
    required this.initialSyncFuture,
    required this.onRetrySync,
    this.cachedUpdatedAtMs,
  });

  @override
  State<_CabinetAppearanceQrDialog> createState() =>
      _CabinetAppearanceQrDialogState();
}

class _CabinetAppearanceQrDialogState
    extends State<_CabinetAppearanceQrDialog> {
  final _controller = TextEditingController();
  bool _checkingCloud = true;
  bool _cloudReady = false;
  int _syncGeneration = 0;

  @override
  void initState() {
    super.initState();
    _awaitSync(widget.initialSyncFuture, fromInit: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _awaitSync(Future<void> future, {bool fromInit = false}) async {
    final gen = ++_syncGeneration;
    if (!fromInit) {
      setState(() {
        _checkingCloud = true;
        _cloudReady = false;
      });
    }
    try {
      await future;
    } catch (_) {
      // 由下方 store 状态判断是否已同步。
    }
    if (!mounted || gen != _syncGeneration) return;
    final current = CommunityAvatarStore.instance.value;
    final ok = current.playerId == widget.expectedPlayerId &&
        current.level == AvatarSyncLevel.synced;
    setState(() {
      _checkingCloud = false;
      _cloudReady = ok;
    });
  }

  String _formatCacheTime(int timestampMs) {
    final dt = DateTime.fromMillisecondsSinceEpoch(timestampMs).toLocal();
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final cachedTime = widget.cachedUpdatedAtMs;
    return AppAlertDialog(
      title: Text(l10n.cabinetAppearanceSync),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cachedTime != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.cabinetAppearanceCachedTitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    l10n.cabinetAppearanceCachedSubtitle(
                      _formatCacheTime(cachedTime),
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: !_cloudReady
                        ? null
                        : () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            Navigator.pop(
                              context,
                              (qr: null, useCached: true),
                            );
                          },
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      splashFactory: NoSplash.splashFactory,
                    ),
                    icon: const Icon(Icons.history_rounded, size: 16),
                    label: Text(l10n.cabinetAppearanceUseCached),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (_checkingCloud) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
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
                      l10n.cabinetAppearanceCheckingCloud,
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
          ] else if (!_cloudReady) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: scheme.errorContainer.withValues(alpha: 0.45),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                border:
                    Border.all(color: scheme.error.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline_rounded,
                      size: 16, color: scheme.error),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.cabinetAppearanceCouldNotCheckCloud,
                      style: TextStyle(fontSize: 12, color: scheme.error),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _awaitSync(widget.onRetrySync()),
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
          Text(l10n.cabinetAppearanceQrHint),
          const SizedBox(height: 12),
          SyncQrInput(
            controller: _controller,
            hintText: l10n.flowMaimaiDXCHUNITHMLoginQRSGWCMAID2,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: !_cloudReady
              ? null
              : () {
                  final qr = _controller.text.trim();
                  if (!AwmcCredentials.isValidQrcode(qr)) {
                    AppToast.show(l10n.flowEnterAValidSGWCMAIDCabinetLoginQR,
                        tone: AppToastTone.warning);
                    return;
                  }
                  FocusManager.instance.primaryFocus?.unfocus();
                  Navigator.pop(context, (qr: qr, useCached: false));
                },
          child: Text(l10n.cabinetAppearanceRead),
        ),
      ],
    );
  }
}

class _CabinetAppearanceReview extends StatefulWidget {
  final AwmcCabinetAppearance cabinet;
  final Collection? avatar, plate, frame, trophy, partner;
  final List<Collection?>? slots;
  final List<CommunityTravelMember>? team;

  const _CabinetAppearanceReview({
    required this.cabinet,
    required this.avatar,
    required this.plate,
    required this.frame,
    required this.trophy,
    required this.partner,
    required this.slots,
    required this.team,
  });

  @override
  State<_CabinetAppearanceReview> createState() =>
      _CabinetAppearanceReviewState();
}

class _CabinetAppearanceReviewState extends State<_CabinetAppearanceReview> {
  late final _team = widget.team?.toList();

  Future<void> _editProgress(int slot) async {
    final edited = await showDialog<CommunityTravelMember>(
      context: context,
      builder: (_) => TravelProgressDialog(member: _team![slot]),
    );
    if (mounted && edited != null) setState(() => _team![slot] = edited);
  }

  Widget _item(
    String label,
    Collection? item, {
    String Function(int)? image,
    IconData? placeholderIcon,
    String? empty,
    int? slot,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final member = slot == null ? null : _team?[slot];
    final fallback = empty ?? l10n.flowNotSet;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (image != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 36,
                width: 48,
                child: item != null
                    ? LxnsAssetImage(url: image(item.id))
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                        ),
                        child: Icon(
                          placeholderIcon ?? Icons.image_outlined,
                          size: 18,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.labelMedium),
                Text(
                  item == null
                      ? fallback
                      : [
                          if (item.name.isNotEmpty) item.name,
                          '#${item.id}',
                        ].join(' · '),
                  style: theme.textTheme.bodyMedium,
                ),
                if (member != null)
                  Text(
                    'Lv.${member.level} · ${l10n.communityTravelSuperCount} ${member.superAwakening}',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          if (member != null && slot != null)
            IconButton(
              tooltip: l10n.communityTravelEditLevel,
              onPressed: () => _editProgress(slot),
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
    );
  }

  /// 称号需展示宽幅底图与文字，使用独立凹槽容器以免打断上方左图右文列表的对齐轴线。
  Widget _trophyItem(
    String label,
    Collection? trophy, {
    String? empty,
  }) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fallback = empty ?? l10n.flowNotSet;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(label, style: theme.textTheme.labelMedium),
              ),
              if (trophy != null)
                Text(
                  '#${trophy.id}',
                  style: AppTheme.number(
                    fontSize: 11.5,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          if (trophy != null) ...[
            const SizedBox(height: 6),
            TrophyTitleBadge(
              name: trophy.name.isNotEmpty
                  ? trophy.name
                  : l10n.homeTrophyId(trophy.id.toString()),
              color: trophy.color,
              trophyId: trophy.id,
            ),
          ] else ...[
            const SizedBox(height: 2),
            Text(
              fallback,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final cabinet = widget.cabinet;
    final slots = widget.slots ?? const [];
    final unchanged = l10n.cabinetAppearanceKeepCurrent;
    return AppAlertDialog(
      icon: const Icon(Icons.fact_check_outlined),
      title: Text(l10n.cabinetAppearanceReview),
      subtitle: cabinet.userName.isEmpty ? null : cabinet.userName,
      scrollable: true,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          SyncNoticeCard(
            icon: Icons.info_outline_rounded,
            color: AppColors.warningOrange(theme.brightness),
            title: l10n.cabinetAppearanceCommunityOnly,
            child: Text(l10n.cabinetAppearanceNotice),
          ),
          const SizedBox(height: 14),
          _item(l10n.flowIconCollectible, widget.avatar,
              image: lxnsIconUrl,
              placeholderIcon: Icons.account_circle_outlined,
              empty: unchanged),
          _item(l10n.flowPlateCollectible, widget.plate,
              image: lxnsPlateUrl,
              placeholderIcon: Icons.badge_outlined,
              empty: cabinet.plateId == null ? unchanged : null),
          _item(l10n.flowFrameCollectible, widget.frame,
              image: lxnsFrameUrl,
              placeholderIcon: Icons.photo_outlined,
              empty: cabinet.frameId == null ? unchanged : null),
          _item(l10n.flowPartnerCollectible, widget.partner,
              image: partnerImageUrl,
              placeholderIcon: Icons.face_outlined,
              empty: unchanged),
          _trophyItem(l10n.flowTitleCollectible, widget.trophy,
              empty: cabinet.trophyId == null ? unchanged : null),
          const Divider(height: 24),
          Text(l10n.flowTravelBuddyCollectible,
              style: theme.textTheme.titleSmall),
          const SizedBox(height: 5),
          Text(
              _team == null
                  ? l10n.cabinetAppearanceKeepTeam
                  : l10n.cabinetAppearanceProgressDefaults,
              style: theme.textTheme.bodySmall),
          for (var slot = 0;
              slot < slots.length && slot < CommunityTravelMember.slotCount;
              slot++)
            _item(
              slot == 0
                  ? l10n.communityTravelLeader
                  : l10n.communityTravelSlot(slot),
              slots[slot],
              image: travelBuddyImageUrl,
              placeholderIcon: Icons.person_outline_rounded,
              slot: slot,
            ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(context, (team: _team,)),
          child: Text(l10n.cabinetAppearanceConfirm),
        ),
      ],
    );
  }
}
