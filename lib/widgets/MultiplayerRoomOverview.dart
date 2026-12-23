import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';

import '../entity/Multiplayer/GameType.dart';
import '../entity/Multiplayer/PlayerEntity.dart';
import '../entity/Multiplayer/RoomEntity.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../widgets/AppToast.dart';
import 'AppUi.dart';
import 'CommunityAvatar.dart';
import 'MarqueeText.dart';
import 'SmoothLinearProgressIndicator.dart';

/// 房间身份与规则独立于对局内容，等待和游玩时都能快速找到房间码。
class MultiplayerRoomHeader extends StatelessWidget {
  const MultiplayerRoomHeader({
    super.key,
    required this.room,
    this.compact = false,
  });

  final RoomEntity room;
  final bool compact;

  Future<void> _copyCode(BuildContext context, {bool verbose = false}) async {
    await Clipboard.setData(ClipboardData(text: room.roomCode));
    if (!context.mounted) return;
    AppToast.show(
      verbose
          ? context.l10n.flowRoomCodeCopiedSendItToA
          : context.l10n.flowRoomCodeCopied,
      tone: AppToastTone.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
    if (compact) {
      return Row(children: [
        Expanded(
          child: Text.rich(
            TextSpan(children: [
              TextSpan(text: l10n.flowRoom),
              TextSpan(
                text: room.roomCode,
                style: AppTheme.number(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
              TextSpan(
                text: l10n.flowP0PlayersP1(
                  room.players.length.toString(),
                  room.status.displayName,
                ),
              ),
            ]),
            style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
          ),
        ),
        IconButton(
          tooltip: l10n.flowCopyRoomCode,
          icon: const Icon(Icons.copy_rounded, size: 18),
          onPressed: () => _copyCode(context),
        ),
      ]);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(
              alpha: brightness == Brightness.dark ? 0.28 : 0.06,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.flowRoomCode,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        room.roomCode,
                        style: AppTheme.number(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                          height: 1.1,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              PressScale(
                scale: 0.96,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _copyCode(context, verbose: true),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusSmall),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 15,
                          color: scheme.onPrimaryContainer,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.flowCopyRoomCode,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(height: 1, thickness: 1, color: AppSurfaces.hairline(context)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              _rulePill(context, room.gameType.localizedName, bold: true),
              _rulePill(context, '${room.players.length}/${room.maxPlayers}'),
              _rulePill(
                context,
                l10n.flowP0Rounds(room.totalRounds.toString()),
              ),
              _rulePill(
                context,
                room.maxGuesses > 0
                    ? l10n.flowP0SharedGuessesPerRound(
                        room.maxGuesses.toString(),
                      )
                    : l10n.flowUnlimitedGuesses,
              ),
              _rulePill(
                context,
                room.timeLimit > 0
                    ? l10n.flowP0SRound(room.timeLimit.toString())
                    : l10n.flowNoTimeLimit,
              ),
              _rulePill(
                context,
                l10n.flowConstantsP0P1(
                  room.masterMinDx.toStringAsFixed(1),
                  room.masterMaxDx.toStringAsFixed(1),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            room.gameType.localizedDescription,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.4,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _rulePill(BuildContext context, String text, {bool bold = false}) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(
        text,
        style: AppTheme.number(
          fontSize: 12,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
          color: bold ? scheme.onSurface : scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// 玩家席位网格（等待态）与横向玩家胶囊（宽屏对局态）。
class MultiplayerRoomPlayers extends StatelessWidget {
  const MultiplayerRoomPlayers({
    super.key,
    required this.room,
    required this.currentPlayerId,
    required this.playing,
    required this.displayName,
    required this.scoreOf,
  });

  final RoomEntity room;
  final String? currentPlayerId;
  final bool playing;
  final String Function(PlayerEntity) displayName;
  final int Function(PlayerEntity) scoreOf;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final ready = room.players.where((p) => p.isReady).length;
    if (playing) {
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(children: [
          for (final player in room.players)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _chip(context, player),
            ),
        ]),
      );
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Row(children: [
          Icon(Icons.people_outline_rounded,
              size: 18, color: scheme.onSurface),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              l10n.flowPlayerSlots,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          Text(
            l10n.flowP0P1PlayersP2(
              room.players.length.toString(),
              room.maxPlayers.toString(),
              l10n.flowP0Ready(ready.toString()),
            ),
            style: AppTheme.number(
              fontSize: 12,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ]),
      ),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, constraints) {
        final columns = constraints.maxWidth < 310 ||
                MediaQuery.textScalerOf(context).scale(14) > 21
            ? 1
            : 2;
        final width = (constraints.maxWidth - (columns - 1) * 10) / columns;
        return Wrap(spacing: 10, runSpacing: 10, children: [
          for (var i = 0; i < room.maxPlayers; i++)
            SizedBox(
              width: width,
              child: _seat(
                context,
                i < room.players.length ? room.players[i] : null,
              ),
            ),
        ]);
      }),
    ]);
  }

  Widget _chip(BuildContext context, PlayerEntity player) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final mine = player.playerId == currentPlayerId;
    final fg = mine ? scheme.onInverseSurface : scheme.onSurface;
    final status = !player.isOnline
        ? l10n.flowTemporarilyOffline
        : player.isSurrendered
            ? l10n.flowSurrendered
            : l10n.flowP0Points(scoreOf(player).toString());
    return Container(
      height: 48,
      padding: const EdgeInsets.fromLTRB(6, 0, 14, 0),
      decoration: BoxDecoration(
        color: mine
            ? (theme.brightness == Brightness.dark
                ? scheme.inverseSurface
                : scheme.onSurface)
            : AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.45),
        ),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        CommunityAvatar(avatarId: player.avatarId, size: 36),
        const SizedBox(width: 8),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (player.isHost) ...[
                Icon(Icons.workspace_premium_outlined, size: 12, color: fg),
                const SizedBox(width: 2),
              ],
              Text(
                displayName(player),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ]),
            Text(
              status,
              style: AppTheme.number(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
          ],
        ),
      ]),
    );
  }

  Widget _seat(BuildContext context, PlayerEntity? player) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
    if (player == null) {
      return Container(
        constraints: const BoxConstraints(minHeight: 68),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: AppSurfaces.inset(context).withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.6),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.person_add_alt_1_outlined,
              size: 17,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                l10n.flowWaitingForPlayers,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final mine = player.playerId == currentPlayerId;
    final positive = player.isOnline && (player.isReady || player.isHost);
    final statusText = !player.isOnline
        ? l10n.flowTemporarilyOffline
        : player.isReady
            ? l10n.flowReady2
            : l10n.flowWaitingToBeReady;
    final badgeBg = positive
        ? AppColors.guessAnswerCardBg(brightness)
        : AppSurfaces.inset(context);
    final badgeFg = positive
        ? AppColors.successForeground(brightness)
        : scheme.onSurfaceVariant;

    return Container(
      constraints: const BoxConstraints(minHeight: 68),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: mine ? scheme.primaryContainer : AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: mine
              ? scheme.primary.withValues(alpha: 0.45)
              : scheme.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Row(children: [
        CommunityAvatar(avatarId: player.avatarId, size: 36),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  if (player.isHost) ...[
                    Icon(
                      Icons.workspace_premium_outlined,
                      size: 13,
                      color: mine ? scheme.onPrimaryContainer : scheme.primary,
                    ),
                    const SizedBox(width: 2),
                  ],
                  Expanded(
                    child: MarqueeText(
                      text: '${displayName(player)}${mine ? l10n.flowMe2 : ''}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: mine
                            ? scheme.onPrimaryContainer
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusPill),
                ),
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ]),
    );
  }
}

/// 对局态单行紧凑联机 HUD（共享剩余次数进度条 + 倒计时 + 可展开玩家得分与房号）。
class MultiplayerRoundHud extends StatefulWidget {
  const MultiplayerRoundHud({
    super.key,
    required this.room,
    required this.maxGuesses,
    required this.currentGuesses,
    required this.timeLimit,
    required this.remainingTime,
    required this.isOver,
    required this.currentPlayerId,
    required this.displayName,
    required this.scoreOf,
  });

  final RoomEntity room;
  final int maxGuesses;
  final int currentGuesses;
  final int timeLimit;
  final int remainingTime;
  final bool isOver;
  final String? currentPlayerId;
  final String Function(PlayerEntity) displayName;
  final int Function(PlayerEntity) scoreOf;

  @override
  State<MultiplayerRoundHud> createState() => _MultiplayerRoundHudState();
}

class _MultiplayerRoundHudState extends State<MultiplayerRoundHud> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
    final motion =
        AppDesignTokens.motion(context, AppDesignTokens.mediumMotion);

    final unlimitedGuesses = widget.maxGuesses <= 0;
    final leftGuesses = unlimitedGuesses
        ? null
        : (widget.maxGuesses - widget.currentGuesses).clamp(0, widget.maxGuesses);
    final ratio = unlimitedGuesses
        ? 1.0
        : (leftGuesses! / widget.maxGuesses).clamp(0.0, 1.0);
    final accent = unlimitedGuesses
        ? scheme.primary
        : ratio < 0.25
            ? AppColors.errorRed(brightness)
            : ratio < 0.5
                ? AppColors.warningOrange(brightness)
                : scheme.primary;

    final timerUrgent = widget.timeLimit > 0 &&
        !widget.isOver &&
        widget.remainingTime <= 15;

    PlayerEntity? me;
    for (final p in widget.room.players) {
      if (p.playerId == widget.currentPlayerId) {
        me = p;
        break;
      }
    }
    final myScore = me != null ? widget.scoreOf(me) : 0;

    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.55),
        ),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(
              alpha: brightness == Brightness.dark ? 0.28 : 0.06,
            ),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                children: [
                  // 左：共享剩余次数 + 细进度条
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text.rich(
                        TextSpan(children: [
                          TextSpan(
                            text: '${l10n.mpRoomSharedLeft} ',
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                          TextSpan(
                            text: unlimitedGuesses ? '∞' : '$leftGuesses',
                            style: AppTheme.number(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: accent,
                            ),
                          ),
                          TextSpan(
                            text:
                                unlimitedGuesses ? '/∞' : '/${widget.maxGuesses}',
                            style: AppTheme.number(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ]),
                      ),
                      const SizedBox(height: 3),
                      SizedBox(
                        width: 64,
                        child: SmoothLinearProgressIndicator(
                          value: ratio,
                          minHeight: 5,
                          color: accent,
                          backgroundColor: AppSurfaces.track(context),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // 中：倒计时胶囊
                  if (widget.timeLimit > 0) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.inset(context),
                        borderRadius:
                            BorderRadius.circular(AppDesignTokens.radiusPill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 14,
                            color: timerUrgent
                                ? scheme.error
                                : scheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            widget.isOver
                                ? l10n.guessEndedTag
                                : '${widget.remainingTime}s',
                            style: AppTheme.number(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: timerUrgent
                                  ? scheme.error
                                  : scheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                  ],
                  // 右：人数 + 我的分数 + 展开箭头
                  PressScale(
                    scale: 0.96,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _expanded = !_expanded),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${widget.room.players.length} · $myScore',
                              style: AppTheme.number(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 2),
                            AnimatedRotation(
                              turns: _expanded ? 0.5 : 0,
                              duration: motion,
                              curve: AppDesignTokens.emphasizedCurve,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 16,
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          ClipRect(
            child: AnimatedSize(
              duration: motion,
              curve: AppDesignTokens.emphasizedCurve,
              alignment: Alignment.topCenter,
              child: _expanded
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: AppSurfaces.hairline(context),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                          child: Column(
                            children: [
                              for (final p in widget.room.players) ...[
                                Container(
                                  margin: const EdgeInsets.only(bottom: 6),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: p.playerId == widget.currentPlayerId
                                        ? scheme.primaryContainer
                                            .withValues(alpha: 0.65)
                                        : AppSurfaces.inset(context),
                                    borderRadius: BorderRadius.circular(
                                        AppDesignTokens.radiusSmall),
                                  ),
                                  child: Row(
                                    children: [
                                      CommunityAvatar(
                                        avatarId: p.avatarId,
                                        size: 26,
                                      ),
                                      const SizedBox(width: 8),
                                      if (p.isHost) ...[
                                        Icon(
                                          Icons.workspace_premium_outlined,
                                          size: 13,
                                          color: scheme.primary,
                                        ),
                                        const SizedBox(width: 3),
                                      ],
                                      Expanded(
                                        child: Text(
                                          '${widget.displayName(p)}${!p.isOnline ? ' · ${l10n.flowTemporarilyOffline}' : p.isSurrendered ? ' · ${l10n.flowSurrendered}' : ''}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        l10n.flowP0Points(
                                          widget.scoreOf(p).toString(),
                                        ),
                                        style: AppTheme.number(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: scheme.primary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text.rich(
                                      TextSpan(children: [
                                        TextSpan(text: l10n.flowRoom),
                                        TextSpan(
                                          text: widget.room.roomCode,
                                          style: AppTheme.number(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: scheme.onSurface,
                                          ),
                                        ),
                                      ]),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  TextButton.icon(
                                    style: TextButton.styleFrom(
                                      visualDensity: VisualDensity.compact,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                      ),
                                    ),
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(
                                          text: widget.room.roomCode));
                                      if (context.mounted) {
                                        AppToast.show(
                                          l10n.flowRoomCodeCopied,
                                          tone: AppToastTone.success,
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.copy_rounded,
                                        size: 14),
                                    label: Text(
                                      l10n.flowCopyRoomCode,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    )
                  : const SizedBox(width: double.infinity),
            ),
          ),
        ],
      ),
    );
  }
}

/// 等待阶段的操作固定在底部，不让开始与准备按钮被玩家列表挤到屏幕外。
class MultiplayerRoomReadyBar extends StatelessWidget {
  const MultiplayerRoomReadyBar({
    super.key,
    required this.room,
    required this.player,
    required this.onReady,
    required this.onStart,
    this.busy = false,
  });

  final RoomEntity room;
  final PlayerEntity? player;
  final VoidCallback onReady, onStart;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final missing =
        room.players.where((p) => !p.isReady || !p.isOnline).length;
    final canStart = room.players.length >= 2 && missing == 0;
    final ready = player?.isReady == true;
    final hint = player == null
        ? l10n.flowConfirmingPlayerIdentity
        : room.players.length < 2
            ? l10n.flowShareTheCodeAndInviteAtLeast
            : missing > 0
                ? l10n.flowP0PlayersAreNotReadyYet(missing.toString())
                : player!.isHost
                    ? l10n.flowEveryoneIsReadyYouCanStart
                    : l10n.flowEveryoneIsReadyWaitingForTheHost;
    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        border: Border(top: BorderSide(color: AppSurfaces.hairline(context))),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: SafeArea(
        top: false,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(
            busy ? l10n.flowWaitingForServerConfirmation : hint,
            textAlign: TextAlign.center,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, constraints) {
            final host = player?.isHost == true;
            final stacked = constraints.maxWidth < 320 ||
                MediaQuery.textScalerOf(context).scale(14) > 21;
            final width = host && !stacked
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            final shape = RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            );
            return Wrap(spacing: 12, runSpacing: 8, children: [
              SizedBox(
                width: width,
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: shape,
                    splashFactory: NoSplash.splashFactory,
                    overlayColor: Colors.transparent,
                  ),
                  onPressed: player == null || busy ? null : onReady,
                  icon: Icon(
                    ready
                        ? Icons.check_circle_rounded
                        : Icons.check_circle_outline_rounded,
                    size: 20,
                  ),
                  label: Text(ready ? l10n.flowNotReady : l10n.flowReady),
                ),
              ),
              if (host)
                SizedBox(
                  width: width,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 48),
                      shape: shape,
                    ),
                    onPressed: canStart && !busy ? onStart : null,
                    icon: const Icon(Icons.play_arrow_rounded, size: 22),
                    label: Text(l10n.flowStartGame),
                  ),
                ),
            ]);
          }),
        ]),
      ),
    );
  }
}

/// 回合/终局结算贴底操作栏：房主操作下一轮/再来一局，成员展示等待提示。
class MultiplayerPostRoundBar extends StatelessWidget {
  const MultiplayerPostRoundBar({
    super.key,
    required this.isHost,
    required this.busy,
    required this.actionLabel,
    required this.onAction,
  });

  final bool isHost;
  final bool busy;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return Container(
      decoration: BoxDecoration(
        color: AppSurfaces.card(context),
        border: Border(top: BorderSide(color: AppSurfaces.hairline(context))),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: SafeArea(
        top: false,
        child: isHost
            ? SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: busy ? null : onAction,
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusMedium),
                    ),
                  ),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            : Container(
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusMedium),
                ),
                child: Text(
                  l10n.mpRoomWaitingForHostAction(actionLabel),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
      ),
    );
  }
}
