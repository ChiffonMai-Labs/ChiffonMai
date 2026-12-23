import 'dart:async';

import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/entity/Multiplayer/GameType.dart';
import 'package:my_first_flutter_app/entity/Multiplayer/RoomEntity.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/manager/Multiplayer/MultiplayerManager.dart';
import 'package:my_first_flutter_app/page/Multiplayer/GameRoomPage.dart';
import 'package:my_first_flutter_app/page/Multiplayer/RoomCreatePage.dart';
import 'package:my_first_flutter_app/page/Multiplayer/RoomJoinPage.dart';
import 'package:my_first_flutter_app/widgets/BackgroundPageScaffold.dart';

import '../../utils/AppDesignTokens.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';

class MultiplayerLobbyPage extends StatefulWidget {
  const MultiplayerLobbyPage({super.key, this.manager});

  /// 可注入的管理器（默认用单例）。
  ///
  /// 存在的意义是可测：这个页面一进来就会 `initialize()`（为了把断线宽限期内的
  /// 原座位要回来），而那条链路会连 WebSocket、留下心跳/重连/超时定时器 ——
  /// widget test 的 fake async 收不掉它们。测试注入一个不联网的实现即可。
  final MultiplayerManager? manager;

  @override
  State<MultiplayerLobbyPage> createState() => _MultiplayerLobbyPageState();
}

class _MultiplayerLobbyPageState extends State<MultiplayerLobbyPage> {
  late final MultiplayerManager _manager = widget.manager ?? MultiplayerManager();
  bool _isCreating = false;
  bool _isJoining = false;
  bool _returning = false;
  StreamSubscription<RoomEntity?>? _roomSubscription;

  @override
  void initState() {
    super.initState();
    // 进大厅就连一次：进程被杀后重开时，只有连上并带本机身份 initialize，
    // 服务端才可能把我们接回断线宽限期内的原座位（见 MultiplayerManager.currentRoom）。
    _tryResumeRoom();
    _roomSubscription = _manager.roomStream.listen((room) {
      if (!mounted) return;
      // 房间出现 / 消失都要刷新：出现时显示「回到房间」入口，
      // 消失（宽限期过了、被踢、房间散了）时把入口收掉。
      setState(() {});
    });
  }

  @override
  void dispose() {
    _roomSubscription?.cancel();
    super.dispose();
  }

  Future<void> _tryResumeRoom() async {
    try {
      await _manager.initialize();
      if (!mounted) return;
      // initialize 之前可能已经推过 room_joined（那时还没订阅），这里补一次刷新
      setState(() {});
    } catch (e) {
      debugPrint('[MultiplayerLobby] 初始化连接失败（忽略，用户仍可建房/加入）: $e');
    }
  }

  void _enterRoom(RoomEntity room) {
    if (_returning) return;
    _returning = true;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => GameRoomPage(room: room)),
    ).whenComplete(() => _returning = false);
  }

  /// 建房/加入之前先把还留着的旧座位退掉，否则服务端会同时记着两个房间
  /// （旧房间里留下一个不再操作的「幽灵座位」）。
  Future<void> _leaveResidualRoom() async {
    if (_manager.currentRoom == null) return;
    await _manager.leaveRoom();
  }

  void _handleCreateRoom() async {
    if (_isCreating) return;
    setState(() => _isCreating = true);
    try {
      await _leaveResidualRoom();
      if (!mounted) return;
      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => const RoomCreatePage()),
      );
      if (!mounted) return;
      if (result is RoomEntity) {
        await Navigator.push(context,
            MaterialPageRoute(builder: (context) => GameRoomPage(room: result)));
      }
    } catch (error, stack) {
      if (mounted) {
        AppToast.showError(error, stack: stack, stage: '创建联机房间');
      }
    } finally {
      if (mounted) setState(() => _isCreating = false);
    }
  }

  void _handleJoinRoom() async {
    if (_isJoining) return;
    setState(() => _isJoining = true);
    try {
      await _leaveResidualRoom();
      if (!mounted) return;
      FocusManager.instance.primaryFocus?.unfocus();
      final roomId = await Navigator.push<String>(context,
          MaterialPageRoute(builder: (context) => const RoomJoinPage()));
      if (!mounted || roomId == null) return;
      final room = await _manager.joinRoom(roomId);
      if (!mounted) return;
      if (room == null) {
        throw AppError(
          code: 'SRV-WS-ROOM-NOT-FOUND',
          userMessage: context.l10n.flowRoomDoesNotExistOrCannotBe,
          stage: '加入联机房间',
          source: 'multiplayer',
        ).asStateError();
      }
      await Navigator.push(context,
          MaterialPageRoute(builder: (context) => GameRoomPage(room: room)));
    } catch (error, stack) {
      if (mounted) {
        AppToast.showError(error, stack: stack, stage: '加入联机房间');
      }
    } finally {
      if (mounted) setState(() => _isJoining = false);
    }
  }

  /// 「你还在房间 XXXXXX 里，点击返回」——进程被杀后重开时用得上。
  Widget _buildReturnRoomBanner(RoomEntity room) {
    final scheme = Theme.of(context).colorScheme;
    return PressScale(
      scale: 0.98,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _enterRoom(room),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: scheme.onPrimaryContainer.withValues(alpha: 0.12),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                child: Icon(
                  Icons.meeting_room_outlined,
                  color: scheme.onPrimaryContainer,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.flowYouAreStillInRoomP0(room.roomCode),
                      style: AppTheme.number(
                        color: scheme.onPrimaryContainer,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.l10n.flowP0P1PlayersTapToReturn(
                        room.gameType.localizedName,
                        room.players.length.toString(),
                      ),
                      style: TextStyle(
                        color:
                            scheme.onPrimaryContainer.withValues(alpha: 0.82),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onPrimaryContainer.withValues(alpha: 0.85),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 主入口卡：创建房间（主色背景 + 几何双圆环装饰 + 人数/模式微胶囊）。
  Widget _buildCreateEntryCard() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
    return PressScale(
      scale: 0.98,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleCreateRoom,
        child: Container(
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusLarge),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withValues(
                  alpha: brightness == Brightness.dark ? 0.42 : 0.16,
                ),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              // 右下角低透明双圆环纯几何装饰
              Positioned(
                right: -28,
                bottom: -28,
                child: IgnorePointer(
                  child: CustomPaint(
                    size: const Size(140, 140),
                    painter: _LobbyRingsPainter(
                      color: scheme.onPrimary.withValues(alpha: 0.14),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: scheme.onPrimary.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusMedium),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 28,
                        color: scheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.flowCreateRoom,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    color: scheme.onPrimary,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color:
                                    scheme.onPrimary.withValues(alpha: 0.85),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.flowChooseAModeAndRulesThenInvite,
                            style: TextStyle(
                              fontSize: 12.5,
                              height: 1.45,
                              color: scheme.onPrimary.withValues(alpha: 0.86),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _HeroPill(
                                text: l10n.mpLobbyPlayersRange,
                                color: scheme.onPrimary,
                              ),
                              _HeroPill(
                                text: l10n.mpLobbyModesCount(
                                    GameType.values.length),
                                color: scheme.onPrimary,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 次入口卡：加入房间（白卡片 + 细描边）。
  Widget _buildJoinEntryCard() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
    return PressScale(
      scale: 0.98,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _handleJoinRoom,
        child: Container(
          padding: const EdgeInsets.all(20),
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
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusMedium),
                ),
                child: Icon(
                  Icons.group_add_outlined,
                  size: 25,
                  color: scheme.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.flowJoinRoom,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      l10n.flowEnterARoomCodeSharedByA,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 支持玩法一览卡片。
  Widget _buildSupportedModesCard() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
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
            children: [
              Expanded(
                child: Text(
                  l10n.mpLobbySupportedModes,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                  ),
                ),
              ),
              Text(
                l10n.mpLobbyModesCount(GameType.values.length),
                style: AppTheme.number(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final type in GameType.values)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppSurfaces.inset(context),
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Text(
                    type.localizedName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    const gap = SizedBox(height: AppDesignTokens.cardGap);

    return BackgroundPageScaffold(
      title: l10n.featureMultiplayerSongQuiz,
      contentPadding:
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 10),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          4,
          AppDesignTokens.gutter,
          AppDesignTokens.gutter,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_manager.currentRoom != null) ...[
              _buildReturnRoomBanner(_manager.currentRoom!),
              gap,
            ],
            _buildCreateEntryCard(),
            gap,
            _buildJoinEntryCard(),
            gap,
            _buildSupportedModesCard(),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Icon(
                    Icons.schedule_rounded,
                    size: 16,
                    color: scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.mpLobbyReconnectHint,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  double get screenHeight => MediaQuery.of(context).size.height;
}

class _HeroPill extends StatelessWidget {
  final String text;
  final Color color;

  const _HeroPill({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}

class _LobbyRingsPainter extends CustomPainter {
  final Color color;

  const _LobbyRingsPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final outer = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    final inner = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6;
    canvas.drawCircle(center, size.width * 0.39, outer);
    canvas.drawCircle(center, size.width * 0.21, inner);
  }

  @override
  bool shouldRepaint(covariant _LobbyRingsPainter oldDelegate) =>
      oldDelegate.color != color;
}
