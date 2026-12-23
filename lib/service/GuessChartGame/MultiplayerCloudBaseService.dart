import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../Multiplayer/WebSocketBroadcastService.dart';
import 'MultiplayerGameService.dart';
import '../../entity/Multiplayer/RoomEntity.dart';
import '../../entity/Multiplayer/PlayerEntity.dart';
import '../../entity/Multiplayer/GameStateEntity.dart';
import '../../entity/Multiplayer/GuessRecord.dart';
import '../../entity/Multiplayer/GameType.dart';
import '../Community/CommunityAvatarStore.dart';
import '../../utils/AppError.dart';
import '../../utils/CommunityProfileUtil.dart';

class MultiplayerCloudBaseService {
  static final MultiplayerCloudBaseService _instance =
      MultiplayerCloudBaseService._internal();
  factory MultiplayerCloudBaseService() => _instance;
  MultiplayerCloudBaseService._internal();

  final WebSocketBroadcastService _wsBroadcast = WebSocketBroadcastService();
  StreamController<MultiplayerEvent>? _eventController;

  final Map<String, RoomEntity> _rooms = {};

  StreamController<MultiplayerEvent> get _controller {
    if (_eventController == null || _eventController!.isClosed) {
      _eventController = StreamController.broadcast();
    }
    return _eventController!;
  }

  String? currentPlayerId;
  String? currentNickname;
  String? currentRoomId;
  String? _envId;
  Future<void>? _initializing;
  Future<void>? _leavingRoom;
  bool _listeningToAvatar = false;
  int _avatarId = CommunityProfileUtil.defaultAvatarId;

  void _onCommunityAvatarChanged() {
    _avatarId = CommunityProfileUtil.normalizeAvatarId(
        CommunityAvatarStore.instance.value.avatarId);
    _wsBroadcast.sendUpdateAvatar(_avatarId);
  }

  /// 本机保存的玩家 ID（prefs）。切后台/掉线重连时带着它，服务端才能把
  /// 断线宽限期内的座位还给我们 —— 见 [WebSocketBroadcastService.sendInitialize]。
  static const String _kSavedPlayerIdKey = 'multiplayer_player_id';

  /// 本机保存的「上次所在房间」。只有它也在时才会带 resumePlayerId：
  /// 没有房间就没有座位可复位，硬带一个陌生 ID 只会变成幽灵座位。
  static const String _kSavedRoomIdKey = 'multiplayer_last_room_id';

  /// 本次连接是否由服务端「接回原座位」（`initialized.resumed == true`）。
  bool _resumedThisSession = false;

  Future<String?> _loadPref(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final v = prefs.getString(key);
      return (v == null || v.isEmpty) ? null : v;
    } catch (e) {
      debugPrint('[DEBUG][CloudService] 读取本机身份失败（忽略）: $e');
      return null;
    }
  }

  Future<void> _savePref(String key, String? value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (value == null || value.isEmpty) {
        await prefs.remove(key);
      } else {
        await prefs.setString(key, value);
      }
    } catch (e) {
      debugPrint('[DEBUG][CloudService] 保存本机身份失败（忽略）: $e');
    }
  }

  /// 记下「我在这个房间里」：切后台回来时靠它判断值不值得做身份复位。
  Future<void> _rememberRoom(String? roomId) =>
      _savePref(_kSavedRoomIdKey, roomId);

  /// 主动退房 / 被服务端移除：清掉房间记忆，下次不再尝试复位。
  Future<void> _forgetRoom() => _savePref(_kSavedRoomIdKey, null);

  Stream<MultiplayerEvent> get events => _controller.stream;

  // 初始化连接（带超时等待）
  Future<void> initialize({
    required String envId,
    String? nickname,
  }) async {
    if (_initializing != null) return _initializing!;
    if (_wsBroadcast.isConnected &&
        currentPlayerId != null &&
        (nickname == null || nickname == currentNickname)) return;
    final pending =
        _initializeConnection(envId, nickname, waitForResponse: true);
    _initializing = pending;
    try {
      await pending;
    } finally {
      if (identical(_initializing, pending)) _initializing = null;
    }
  }

  // 初始化连接（不带超时等待，用于页面进入时快速建立连接）
  Future<void> initializeConnectionOnly({
    required String envId,
    String? nickname,
  }) async {
    await _initializeConnection(envId, nickname, waitForResponse: false);
  }

  // 内部初始化方法
  Future<void> _initializeConnection(
    String envId,
    String? nickname, {
    bool waitForResponse = true,
  }) async {
    debugPrint(
        '[DEBUG][CloudService] _initializeConnection 方法被调用, waitForResponse=$waitForResponse');
    debugPrint('[DEBUG][CloudService] 当前 currentPlayerId: $currentPlayerId');
    debugPrint(
        '[DEBUG][CloudService] 当前 WebSocket 连接状态: ${_wsBroadcast.isConnected}');

    // 保存 envId 以便后续使用
    _envId = envId;

    debugPrint('[DEBUG][CloudService] 开始初始化流程...');

    try {
      String cachedNickname = await PlayerEntity.getCachedNickname();
      // 此偏好由社区装扮 Store 按当前账号维护，不读取游戏资料的源头像。
      final prefs = await SharedPreferences.getInstance();
      _avatarId = CommunityProfileUtil.normalizeAvatarId(
          prefs.getInt('selectedAvatarId'));
      if (!_listeningToAvatar) {
        CommunityAvatarStore.instance.addListener(_onCommunityAvatarChanged);
        _listeningToAvatar = true;
      }
      debugPrint('[DEBUG][CloudService] 缓存中的昵称: "$cachedNickname"');

      String? finalNickname = nickname ??
          (cachedNickname.isEmpty || cachedNickname == '玩家'
              ? null
              : cachedNickname);
      currentNickname = finalNickname;

      // 设置重连回调，用于重连后恢复状态
      _setupReconnectCallback();
      debugPrint('[DEBUG][CloudService] 重连回调已设置');

      // 先设置消息处理器，确保不会丢失服务器的响应
      _setupMessageHandler();
      debugPrint('[DEBUG][CloudService] 消息处理器已设置');

      await _wsBroadcast.initialize(host: envId);
      debugPrint('[DEBUG][CloudService] WebSocket 连接成功');

      // 发送初始化消息获取玩家ID
      // 带上本机保存的 playerId：如果是「切后台把 socket 掐了」这种情况，
      // 服务端会认出我们并把这条连接接回原座位（断线宽限期 120s）。
      // 只有「上次确实在某个房间里」才带 —— 否则没有座位可复位。
      debugPrint('[DEBUG][CloudService] 发送初始化消息获取玩家ID...');
      currentPlayerId = null;
      _resumedThisSession = false;
      final savedPlayerId = await _loadPref(_kSavedPlayerIdKey);
      final savedRoomId = await _loadPref(_kSavedRoomIdKey);
      await _wsBroadcast.sendInitialize(
        finalNickname,
        resumePlayerId: savedRoomId == null ? null : savedPlayerId,
        avatarId: _avatarId,
      );

      if (waitForResponse) {
        debugPrint('[DEBUG][CloudService] 等待初始化响应...');
        await _waitForInitialization();
      } else {
        debugPrint('[DEBUG][CloudService] 不等待响应，连接已建立');
      }
    } catch (e, stackTrace) {
      debugPrint('[DEBUG][CloudService] 初始化失败 $e');
      debugPrint('[DEBUG][CloudService] 堆栈跟踪: $stackTrace');
      _controller.add(MultiplayerEvent.connectionError(error: e));
      rethrow;
    }
  }

  Future<void> _waitForInitialization() async {
    if (currentPlayerId != null) return;
    Completer<void> completer = Completer();
    StreamSubscription? subscription;

    subscription = events.listen((event) {
      if (completer.isCompleted) return;
      if (event.type == MultiplayerEventType.initialized) {
        debugPrint('[DEBUG][CloudService] 收到初始化响应，playerId: $currentPlayerId');
        completer.complete();
        subscription?.cancel();
      } else if (event.type == MultiplayerEventType.error) {
        if (event is ErrorEvent) {
          completer.completeError(event.appError ?? Exception(event.message));
        } else {
          completer.completeError(Exception(appL10n.flowInitializationFailed));
        }
        subscription?.cancel();
      }
    });

    // 设置超时
    final timer = Timer(const Duration(seconds: 10), () {
      if (!completer.isCompleted) {
        completer.completeError(Exception(appL10n.flowInitializationTimedOut));
        subscription?.cancel();
      }
    });

    try {
      await completer.future;
    } finally {
      timer.cancel();
      await subscription.cancel();
    }
  }

  void _setupReconnectCallback() {
    _wsBroadcast.onReconnected = () {
      debugPrint('[DEBUG][CloudService] 收到重连成功回调');
      // 重连后自动恢复状态
      restoreStateAfterReconnect();
    };
  }

  void _setupMessageHandler() {
    _wsBroadcast.subscribe(channel: 'global', onMessage: _handleServerMessage);
  }

  void _handleServerMessage(Map<String, dynamic> data) {
    try {
      String action = data['action'] ?? '';

      debugPrint('[DEBUG][CloudService] 收到服务器消息: $action');

      switch (action) {
        case 'initialized':
          _handleInitialized(data['payload']);
          break;
        case 'room_created':
          _handleRoomCreated(data['payload']);
          break;
        case 'room_joined':
          _handleRoomJoined(data['payload']);
          break;
        case 'join_failed':
          _handleJoinFailed(data['payload']);
          break;
        case 'room_updated':
          _handleRoomUpdated(data['payload']);
          break;
        case 'player_joined':
          _handlePlayerJoined(data['payload']);
          break;
        case 'player_left':
          _handlePlayerLeft(data['payload']);
          break;
        case 'player_ready':
          _handlePlayerReady(data['payload']);
          break;
        case 'player_surrendered':
          _handlePlayerSurrendered(data['payload']);
          break;
        case 'host_changed':
          _handleHostChanged(data['payload']);
          break;
        case 'round_start':
          _handleRoundStart(data['payload']);
          break;
        case 'round_over':
          _handleRoundOver(data['payload']);
          break;
        case 'game_over':
          _handleGameOver(data['payload']);
          break;
        case 'game_state_updated':
          _handleGameStateUpdated(data['payload']);
          break;
        case 'guess_received':
          _handleGuessReceived(data['payload']);
          break;
        case 'ready_updated':
          _handleReadyUpdated(data['payload']);
          break;
        case 'error':
          _handleError(data['payload']);
          break;
        case 'left_room':
          _handleLeftRoom(data['payload'] ?? const <String, dynamic>{});
          break;
        case 'rooms_list':
          _handleRoomList(data['payload']);
          break;
        case 'room_info':
          _handleRoomInfo(data['payload']);
          break;
        case 'heartbeat':
          _handleHeartbeat(data['payload']);
          break;
        case 'upload_songs_response':
          _handleUploadSongsResponse(data['payload']);
          break;
        case 'letter_opened':
          _handleLetterOpened(data['payload']);
          break;
        case 'song_count_response':
          _handleSongCountResponse(data['payload']);
          break;
        default:
          debugPrint('[DEBUG][CloudService] 未知消息类型: $action');
      }
    } catch (e) {
      debugPrint('[DEBUG][CloudService] 消息处理错误: $e');
    }
  }

  void _handleRoomList(Map<String, dynamic> payload) {
    List<RoomEntity> rooms =
        (payload['rooms'] as List).map((e) => RoomEntity.fromJson(e)).toList();
    final activeRoom = _rooms[currentRoomId];
    _rooms.clear();
    if (activeRoom != null) _rooms[activeRoom.roomId] = activeRoom;
    for (var room in rooms) {
      _rooms[room.roomId] = room;
    }
  }

  void _handleInitialized(Map<String, dynamic> payload) {
    currentPlayerId = payload['playerId'];
    currentNickname = payload['nickname'] ?? currentNickname;
    _resumedThisSession = payload['resumed'] == true;
    // 本机记住这个身份：下次断线/切后台重连时带回去，服务端据此把座位还给我们
    _savePref(_kSavedPlayerIdKey, currentPlayerId);

    debugPrint('[DEBUG][CloudService] 初始化完成，玩家ID: $currentPlayerId'
        '${_resumedThisSession ? '（已接回原座位）' : ''}');
    debugPrint('[DEBUG][CloudService] 当前玩家昵称: $currentNickname');

    _controller.add(MultiplayerEvent.initialized());
  }

  void _handleRoomCreated(Map<String, dynamic> payload) {
    final room = RoomEntity.fromJson(payload['room']);
    currentRoomId = room.roomId;
    _rememberRoom(currentRoomId);
    // 席位和房主身份以服务端为准，不能在本地添加或替换玩家。
    _rooms[room.roomId] = room;
    _controller.add(MultiplayerEvent.roomCreated(room: room));
  }

  void _handleRoomJoined(Map<String, dynamic> payload) {
    RoomEntity room = RoomEntity.fromJson(payload['room']);
    PlayerEntity player = PlayerEntity.fromJson(payload['player']);
    String? previousRoomId = currentRoomId;
    currentRoomId = room.roomId;
    _rooms[room.roomId] = room;
    // 记下「我在这个房间里」：切后台回来时服务端才能把座位还给我们
    // （断线复位时服务端也会补发 room_joined，这里顺带把记忆刷新一遍）
    _rememberRoom(currentRoomId);

    debugPrint('[DEBUG][CloudService] ====== 加入房间 ======');
    debugPrint('[DEBUG][CloudService] 房间ID: ${room.roomId}');
    debugPrint('[DEBUG][CloudService] 房间码: ${room.roomCode}');
    debugPrint('[DEBUG][CloudService] 之前的房间ID: $previousRoomId');
    debugPrint('[DEBUG][CloudService] 当前玩家ID: ${player.playerId}');
    debugPrint('[DEBUG][CloudService] 当前玩家昵称: ${player.nickname}');

    _controller.add(MultiplayerEvent.roomJoined(room: room, player: player));
  }

  void _handleJoinFailed(Map<String, dynamic> payload) {
    String reason = payload['reason'] ?? 'unknown';
    debugPrint('[DEBUG][CloudService] 加入房间失败: $reason');
    _controller.add(MultiplayerEvent.joinFailed(reason: reason));
  }

  void _handleRoomUpdated(Map<String, dynamic> payload) {
    final roomData = payload['room'];
    debugPrint('[DEBUG][CloudService] ====== 房间更新 ======');
    debugPrint(
        '[DEBUG][CloudService] 服务器返回的game_type: ${roomData?['game_type']}, gameType: ${roomData?['gameType']}');

    RoomEntity room = RoomEntity.fromJson(roomData);

    debugPrint('[DEBUG][CloudService] ====== 房间更新 ======');
    debugPrint('[DEBUG][CloudService] 收到更新的房间ID: ${room.roomId}');
    debugPrint('[DEBUG][CloudService] 当前房间ID: $currentRoomId');
    debugPrint('[DEBUG][CloudService] 房间码: ${room.roomCode}');

    // 验证房间ID是否有效且与当前房间匹配
    if (room.roomId.isEmpty) {
      debugPrint('[DEBUG][CloudService] 房间更新失败：房间ID为空');
      return;
    }

    // 如果当前有房间，验证更新的房间是否匹配
    if (currentRoomId == null || room.roomId != currentRoomId) {
      debugPrint(
          '[DEBUG][CloudService] 房间更新失败：房间ID不匹配，当前房间: $currentRoomId，更新房间: ${room.roomId}');
      return;
    }

    // 更新缓存中的房间数据
    _rooms[room.roomId] = room;
    debugPrint('[DEBUG][CloudService] 缓存已更新房间: ${room.roomId}');
    // 打印玩家准备状态信息
    String playerStatus = room.players
        .map((p) =>
            '${p.nickname}: isReady=${p.isReady}, isHost=${p.isHost}, isSurrendered=${p.isSurrendered}')
        .join(', ');
    debugPrint('[DEBUG][CloudService] 房间玩家状态: $playerStatus');
    _controller.add(MultiplayerEvent.roomUpdated(room: room));
  }

  void _handlePlayerJoined(Map<String, dynamic> payload) {
    PlayerEntity player = PlayerEntity.fromJson(payload['player']);
    _controller.add(MultiplayerEvent.playerJoined(player: player));
  }

  void _handlePlayerLeft(Map<String, dynamic> payload) {
    String playerId = payload['playerId'];
    _controller.add(MultiplayerEvent.playerLeft(playerId: playerId));

    // 主动更新本地缓存的房间数据，移除离开的玩家
    if (currentRoomId != null && _rooms.containsKey(currentRoomId)) {
      RoomEntity room = _rooms[currentRoomId]!;
      List<PlayerEntity> updatedPlayers =
          room.players.where((p) => p.playerId != playerId).toList();

      if (updatedPlayers.length != room.players.length) {
        RoomEntity updatedRoom = room.copyWith(players: updatedPlayers);
        _rooms[currentRoomId!] = updatedRoom;
        debugPrint(
            '[DEBUG][CloudService] 玩家离开，更新房间玩家列表: ${updatedRoom.players.map((p) => p.nickname).join(', ')}');
        _controller.add(MultiplayerEvent.roomUpdated(room: updatedRoom));
      }
    }
  }

  void _handlePlayerReady(Map<String, dynamic> payload) {
    String playerId = payload['playerId'];
    bool ready = payload['ready'] ?? false;
    _controller
        .add(MultiplayerEvent.playerReady(playerId: playerId, ready: ready));
  }

  void _handleLetterOpened(Map<String, dynamic> payload) {
    // 服务端会把新的掩码通过 game_state_updated 广播，这里仅作回执记录
    debugPrint('[DEBUG][CloudService] 开字母成功: ${payload['letter']}');
  }

  void _handleGuessReceived(Map<String, dynamic> payload) {
    GuessRecord guess = GuessRecord.fromJson(payload['guess']);
    _controller.add(MultiplayerEvent.guessResult(guess: guess));
  }

  void _handleRoundOver(Map<String, dynamic> payload) {
    GameStateEntity gameState = GameStateEntity.fromJson(payload['gameState']);
    _controller.add(MultiplayerEvent.roundOver(gameState: gameState));
  }

  void _handleGameOver(Map<String, dynamic> payload) {
    GameStateEntity gameState = GameStateEntity.fromJson(payload['gameState']);
    _controller.add(MultiplayerEvent.gameOver(gameState: gameState));
  }

  void _emitMappedError(
    Object error,
    StackTrace stack, {
    required String stage,
    String? fallbackCode,
  }) {
    final mapped = AppErrorMapper.from(
      error,
      stack: stack,
      stage: stage,
      source: 'multiplayer',
      fallbackCode: fallbackCode,
    );
    _controller.add(MultiplayerEvent.error(
      message: mapped.userMessage,
      appError: mapped,
    ));
  }

  void _handleError(Map<String, dynamic> payload) {
    final rawMessage =
        (payload['userMessage'] ?? payload['message'] ?? appL10n.featureUnknownError)
            .toString();
    final message = AppErrorMapper.cleanText(rawMessage);
    final code = payload['errorCode']?.toString().trim();
    final reqId = payload['requestId']?.toString().trim();
    final retryable = payload['retryable'] == true;
    final err = AppError(
      code: (code != null && code.isNotEmpty) ? code : 'SRV-WS-ERROR',
      userMessage: message.isEmpty ? appL10n.featureUnknownError : message,
      stage: '多人联机',
      source: 'multiplayer',
      requestId: (reqId != null && reqId.isNotEmpty) ? reqId : null,
      retryable: retryable,
    );
    _controller.add(MultiplayerEvent.error(
      message: err.userMessage,
      appError: err,
    ));
  }

  void _handleLeftRoom(Map<String, dynamic> payload) {
    _rooms.remove(currentRoomId);
    currentRoomId = null;
    // 已经不在房间里了：别再尝试身份复位（否则会变成幽灵座位）
    _forgetRoom();
    _controller.add(MultiplayerEvent.leftRoom());
  }

  Future<void> createRoom({
    required GameType gameType,
    int maxPlayers = 4,
    int timeLimit = 60,
    int maxGuesses = 10,
    int totalRounds = 5,
    List<String> selectedVersions = const [],
    double masterMinDx = 1.0,
    double masterMaxDx = 15.0,
    List<String> selectedGenres = const [],
    int blurLevel = 50,
    int pixelationLevel = 50,
    int playDuration = 5,
    double audioRate = 1.25,
    int songCount = 3,
    int nonEnglishCharThreshold = 50,
    int flashDurationMs = 300,
    int tileCount = 1000,
    int tileRevealIntervalMs = 1500,
    int peekDurationSeconds = 8,
    List<String> peekDifficulties = const ['4'],
    double peekFlowSpeed = RoomEntity.defaultPeekFlowSpeed,
    double peekTouchSpeed = RoomEntity.defaultPeekTouchSpeed,
    double peekSlideDisplayTiming = RoomEntity.defaultPeekSlideDisplayTiming,
    double peekPlaybackRate = RoomEntity.defaultPeekPlaybackRate,
    String peekMirror = RoomEntity.defaultPeekMirror,
    String peekNoteStyle = RoomEntity.defaultPeekNoteStyle,
    String peekHoldStyle = RoomEntity.defaultPeekHoldStyle,
    String peekBackgroundMode = RoomEntity.defaultPeekBackgroundMode,
  }) async {
    try {
      debugPrint('[DEBUG][CloudService] 开始创建房间...');

      // 如果当前没有玩家ID或WebSocket刚重连，需要重新初始化获取新的玩家ID
      if (currentPlayerId == null || !_wsBroadcast.isConnected) {
        debugPrint('[DEBUG][CloudService] 当前没有玩家ID或连接断开，尝试重新初始化...');
        if (_envId == null) {
          final err = AppError(
            code: 'CFG-MP-ENV-MISSING',
            userMessage: appL10n.flowCouldNotCreateRoomEnvironmentIDIs,
            stage: '创建房间',
            source: 'multiplayer',
            retryable: false,
          );
          _controller.add(MultiplayerEvent.error(
            message: err.userMessage,
            appError: err,
          ));
          return;
        }
        // 清除旧的玩家ID，确保重新初始化能获取新的ID
        currentPlayerId = null;
        await initialize(envId: _envId!, nickname: currentNickname);
      }

      if (currentPlayerId == null) {
        final err = AppError(
          code: 'AUTH-MP-PLAYER-MISSING',
          userMessage: appL10n.flowCouldNotCreateRoomNotSignedIn,
          stage: '创建房间',
          source: 'multiplayer',
          retryable: true,
        );
        _controller.add(MultiplayerEvent.error(
          message: err.userMessage,
          appError: err,
        ));
        return;
      }

      debugPrint('[DEBUG][CloudService] 发送创建房间请求 - gameType: ${gameType.name}');
      await _wsBroadcast.sendCreateRoom({
        'gameType': gameType.apiKey,
        'maxPlayers': maxPlayers,
        'timeLimit': timeLimit,
        'maxGuesses': maxGuesses,
        'totalRounds': totalRounds,
        'nickname': currentNickname,
        'selectedVersions': selectedVersions,
        'masterMinDx': masterMinDx,
        'masterMaxDx': masterMaxDx,
        'selectedGenres': selectedGenres,
        'blurLevel': blurLevel,
        'pixelationLevel': pixelationLevel,
        'playDuration': playDuration,
        'audioRate': audioRate,
        'songCount': songCount,
        'nonEnglishCharThreshold': nonEnglishCharThreshold,
        'flashDurationMs': flashDurationMs,
        'tileCount': tileCount,
        'tileRevealIntervalMs': tileRevealIntervalMs,
        'peekDurationSeconds': peekDurationSeconds,
        'peekDifficulties': peekDifficulties,
        'peekFlowSpeed': peekFlowSpeed,
        'peekTouchSpeed': peekTouchSpeed,
        'peekSlideDisplayTiming': peekSlideDisplayTiming,
        'peekPlaybackRate': peekPlaybackRate,
        'peekMirror': peekMirror,
        'peekNoteStyle': peekNoteStyle,
        'peekHoldStyle': peekHoldStyle,
        'peekBackgroundMode': peekBackgroundMode,
      });
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '创建房间', fallbackCode: 'NET-MP-CREATE');
    }
  }

  Future<void> joinRoom(String roomId) async {
    try {
      if (currentPlayerId == null) {
        _controller.add(MultiplayerEvent.joinFailed(reason: 'not_initialized'));
        return;
      }

      // 由服务端按房间码或 ID 原子加入，不能依赖可能过期的房间列表缓存。
      await _wsBroadcast.sendJoinRoom(roomId.trim(), currentNickname);
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '加入房间', fallbackCode: 'NET-MP-JOIN');
    }
  }

  Future<void> leaveRoom() async {
    if (_leavingRoom != null) return _leavingRoom!;
    final pending = _leaveRoomAndWait();
    _leavingRoom = pending;
    try {
      await pending;
    } finally {
      if (identical(_leavingRoom, pending)) _leavingRoom = null;
    }
  }

  Future<void> _leaveRoomAndWait() async {
    if (currentRoomId == null) return;
    final acknowledged = Completer<void>();
    // 必须先订阅，再发送，不能漏掉本机或低延迟服务器立即返回的确认。
    final subscription = events.listen((event) {
      if (acknowledged.isCompleted) return;
      if (event.type == MultiplayerEventType.leftRoom) {
        acknowledged.complete();
      } else if (event is ErrorEvent) {
        acknowledged.completeError(
          (event.appError ??
                  AppError(
                    code: 'SRV-WS-LEAVE',
                    userMessage: event.message,
                    stage: '离开房间',
                    source: 'multiplayer',
                  ))
              .asStateError(),
        );
      }
    });
    try {
      await _wsBroadcast.sendLeaveRoom();
      await acknowledged.future.timeout(const Duration(seconds: 8));
      await _forgetRoom();
    } finally {
      await subscription.cancel();
    }
  }

  // 重连后恢复状态
  Future<void> restoreStateAfterReconnect() async {
    debugPrint('[DEBUG][CloudService] 重连后尝试恢复状态');

    // 服务端已经把我们接回原座位（initialize 带了 resumePlayerId 且命中宽限期）：
    // 房间与对局状态由服务端补发（room_joined + game_state_updated），
    // 这里**不能**再 joinRoom —— 那会撞上「您已在房间中」，还会把状态搅乱。
    if (_resumedThisSession || _wsBroadcast.lastInitResumed) {
      _resumedThisSession = true;
      debugPrint('[DEBUG][CloudService] 服务端已接回原座位，跳过重新加入房间');
      return;
    }

    if (currentRoomId != null && _rooms.containsKey(currentRoomId)) {
      String roomId = currentRoomId!;
      debugPrint('[DEBUG][CloudService] 尝试重新加入房间: $roomId');
      try {
        await joinRoom(roomId);
      } catch (e) {
        debugPrint('[DEBUG][CloudService] 重新加入房间失败: $e');
        // 如果重新加入失败，清除房间状态
        currentRoomId = null;
        _rooms.remove(roomId);
      }
    }
  }

  /// 重新加入房间并重试操作
  Future<void> _rejoinAndRetry(Future<void> Function() operation) async {
    try {
      if (currentRoomId == null) {
        debugPrint('[DEBUG][CloudService] _rejoinAndRetry: 当前房间ID为空');
        return;
      }

      debugPrint(
          '[DEBUG][CloudService] _rejoinAndRetry: 尝试重新加入房间 $currentRoomId');

      // 等待短暂时间确保WebSocket连接稳定
      await Future.delayed(const Duration(milliseconds: 300));

      // 重新加入房间
      await joinRoom(currentRoomId!);

      // 等待短暂时间确保加入成功
      await Future.delayed(const Duration(milliseconds: 500));

      // 重试原始操作
      debugPrint('[DEBUG][CloudService] _rejoinAndRetry: 重新加入成功，重试操作');
      await operation();
    } catch (e, stack) {
      debugPrint('[DEBUG][CloudService] _rejoinAndRetry 失败: $e');
      _emitMappedError(e, stack, stage: '重连恢复房间', fallbackCode: 'NET-MP-REJOIN');
      // 清除房间状态
      currentRoomId = null;
    }
  }

  Future<void> setReady(bool ready) async {
    try {
      // 如果不在房间中，先检查是否需要重新加入
      if (currentRoomId == null) {
        debugPrint('[DEBUG][CloudService] setReady: 当前不在房间中');
        return;
      }

      await _wsBroadcast.sendUpdateReady(ready);
    } catch (e, stack) {
      debugPrint('[DEBUG][CloudService] 设置准备状态失败: $e');
      // 如果是"不在房间中"的错误，尝试重新加入房间
      if (e.toString().contains('您不在任何房间中') ||
          e.toString().contains('不在房间中') ||
          e.toString().contains('not in room')) {
        debugPrint('[DEBUG][CloudService] 检测到不在房间中，尝试重新加入');
        await _rejoinAndRetry(() => setReady(ready));
      } else {
        _emitMappedError(e, stack, stage: '更新准备状态', fallbackCode: 'NET-MP-READY');
      }
    }
  }

  Future<void> setSurrendered(bool surrendered) async {
    try {
      if (currentPlayerId == null || currentRoomId == null) return;

      await _wsBroadcast.sendSurrender();
      // 等待服务端确认投降后再改变本地状态。
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '认输投降', fallbackCode: 'NET-MP-SURRENDER');
    }
  }

  Future<void> startGame() async {
    try {
      if (currentRoomId == null) return;

      await _wsBroadcast.sendStartGame();
    } catch (e, stack) {
      debugPrint('[DEBUG][CloudService] 开始游戏失败: $e');
      // 如果是"不在房间中"的错误，尝试重新加入房间
      if (e.toString().contains('您不在任何房间中') ||
          e.toString().contains('不在房间中') ||
          e.toString().contains('not in room')) {
        debugPrint('[DEBUG][CloudService] 检测到不在房间中，尝试重新加入');
        await _rejoinAndRetry(() => startGame());
      } else {
        _emitMappedError(e, stack, stage: '开始游戏', fallbackCode: 'NET-MP-START');
      }
    }
  }

  Future<void> startNextRound() async {
    try {
      if (currentRoomId == null) return;

      await _wsBroadcast.sendStartNextRound();
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '开始下一回合', fallbackCode: 'NET-MP-NEXT-ROUND');
    }
  }

  Future<void> submitGuess(String songId, String songName) async {
    try {
      if (currentPlayerId == null || currentRoomId == null) return;

      await _wsBroadcast.sendGuess(songId, songName);
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '提交猜测', fallbackCode: 'NET-MP-GUESS');
    }
  }

  Future<void> sendCoverPreparation(String action, String roomId, String roundId,
      {Map<String, double>? crop, bool failed = false}) async {
    if (currentRoomId != roomId) return;
    await _wsBroadcast.sendCoverPreparation(action, roomId, roundId,
        crop: crop, failed: failed);
  }

  /// 开字母（letters 模式，房间共享）
  Future<void> openLetter(String letter) async {
    try {
      if (currentPlayerId == null || currentRoomId == null) return;

      await _wsBroadcast.sendOpenLetter(letter);
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '开字母', fallbackCode: 'NET-MP-LETTER');
    }
  }

  void startListeningToRoom(String roomId) {
    debugPrint('[DEBUG][CloudService] 开始监听房间: $roomId');
  }

  StreamSubscription listen(void Function(MultiplayerEvent) onEvent) {
    return events.listen(onEvent);
  }

  void dispose() {
    if (_listeningToAvatar) {
      CommunityAvatarStore.instance.removeListener(_onCommunityAvatarChanged);
      _listeningToAvatar = false;
    }
    _wsBroadcast.disconnect();
    _controller.close();
  }

  List<RoomEntity> getWaitingRooms() {
    return _rooms.values.where((room) => room.status == 'waiting').toList();
  }

  RoomEntity? getRoomById(String roomId) {
    return _rooms[roomId];
  }

  void _handlePlayerSurrendered(Map<String, dynamic> payload) {
    String playerId = payload['playerId'] ?? '';
    bool surrendered = payload['surrendered'] ?? false;
    _controller.add(MultiplayerEvent.playerSurrender(
        playerId: playerId, surrendered: surrendered));
  }

  void _handleHostChanged(Map<String, dynamic> payload) {
    String newHostNickname = payload['newHostNickname'] ?? '';
    _controller
        .add(MultiplayerEvent.hostChanged(newHostNickname: newHostNickname));
  }

  void _handleRoundStart(Map<String, dynamic> payload) {
    GameStateEntity gameState = GameStateEntity.fromJson(payload['gameState']);
    _controller.add(MultiplayerEvent.roundStart(gameState: gameState));
  }

  void _handleGameStateUpdated(Map<String, dynamic> payload) {
    GameStateEntity gameState = GameStateEntity.fromJson(payload['gameState']);
    _controller.add(MultiplayerEvent.gameStateUpdated(gameState: gameState));
  }

  void _handleReadyUpdated(Map<String, dynamic> payload) {
    bool success = payload['success'] ?? false;
    bool ready = payload['ready'] ?? false;
    _controller
        .add(MultiplayerEvent.readyUpdated(success: success, ready: ready));
  }

  void _handleRoomInfo(Map<String, dynamic> payload) {
    final roomData = payload['room'];
    debugPrint('[DEBUG][CloudService] ====== 房间信息(room_info) ======');
    debugPrint(
        '[DEBUG][CloudService] game_type: ${roomData?['game_type']}, gameType: ${roomData?['gameType']}');

    RoomEntity room = RoomEntity.fromJson(roomData);

    if (room.roomId.isEmpty || room.roomId != currentRoomId) {
      debugPrint('[DEBUG][CloudService] 房间信息更新失败：房间ID为空');
      return;
    }

    _rooms[room.roomId] = room;
    debugPrint('[DEBUG][CloudService] 解析后的游戏类型: ${room.gameType.name}');
    _controller.add(MultiplayerEvent.roomUpdated(room: room));
  }

  void _handleHeartbeat(Map<String, dynamic> payload) {
    debugPrint('[DEBUG][CloudService] 收到心跳响应');
  }

  void _handleUploadSongsResponse(Map<String, dynamic> payload) {
    bool success = payload['success'] ?? false;
    String message = payload['message'] ?? '';
    int totalSongs = payload['totalSongs'] ?? 0;
    debugPrint(
        '[DEBUG][CloudService] 歌曲上传响应: success=$success, message=$message, totalSongs=$totalSongs');
  }

  void _handleSongCountResponse(Map<String, dynamic> payload) {
    int count = payload['count'] ?? 0;
    debugPrint('[DEBUG][CloudService] 服务器歌曲数量: $count');
  }

  Future<void> surrender() async {
    try {
      if (currentPlayerId == null || currentRoomId == null) return;

      await _wsBroadcast.sendSurrender();
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '认输投降', fallbackCode: 'NET-MP-SURRENDER');
    }
  }

  // 上传歌曲数据到服务器
  Future<void> uploadSongs(List<Map<String, dynamic>> songs) async {
    try {
      await _wsBroadcast.sendUploadSongs(songs);
      debugPrint('[DEBUG][CloudService] 已发送上传歌曲请求，数量: ${songs.length}');
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '上传歌曲列表', fallbackCode: 'NET-MP-UPLOAD-SONGS');
    }
  }

  // 获取服务器歌曲数量
  Future<void> getSongCount() async {
    try {
      await _wsBroadcast.sendGetSongCount();
    } catch (e, stack) {
      _emitMappedError(e, stack, stage: '查询歌曲数量', fallbackCode: 'NET-MP-SONG-COUNT');
    }
  }
}
