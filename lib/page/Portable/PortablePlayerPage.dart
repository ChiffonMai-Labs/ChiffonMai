import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/widgets/AppSwitch.dart';
/*
 * 随身听 —— 曲库列表页。
 *
 * 列表本身**不碰音源**：每一行只用本地 `assets/cover` + 水鱼元数据渲染。
 * 只有用户**点了某一行**，才为那一首去取音源（见 [PortablePlayerController.playQueue]）。
 * 这是明确的需求：全量批量取音源会把落雪 CDN 打爆，也会让进页面卡住。
 *
 * 通知权限（Android 13+ 的 POST_NOTIFICATIONS）在进入本页时申请：
 * 用户此刻正在期待播放器，同意率最高。拒绝也不阻断播放，之后再次进入本页时
 * 仍会重新请求，只提示一句「不会显示通知栏播放器，音乐仍可后台播放」。
 */
import 'dart:async';

import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/ExportSuccessDialog.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../entity/Portable/PortableSong.dart';
import '../../service/Portable/PortablePlayerController.dart';
import '../../service/Portable/PortableSongLibrary.dart';
import '../../service/Portable/PortableSongDownloadService.dart';
import '../Attendance/NextPlayQueuePage.dart';
import '../song_info/SongInfoPage.dart';
import '../../widgets/NextPlayAddDialog.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/ExportPathUtil.dart';
import '../../utils/ListSwipePreferences.dart';
import '../../utils/PortablePlayerScope.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/PortablePlaybackModeButton.dart';
import '../../widgets/PortablePlayerBadge.dart';
import 'PortableNowPlayingPage.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/WavyLinearProgressIndicator.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/SwipeActionRow.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class PortablePlayerPage extends StatefulWidget {
  const PortablePlayerPage({super.key});

  @override
  State<PortablePlayerPage> createState() => _PortablePlayerPageState();
}

class _PortablePlayerPageState extends State<PortablePlayerPage> {
  final PortableSongLibrary _library = PortableSongLibrary();
  final PortablePlayerController _player = PortablePlayerController();
  final TextEditingController _searchController = TextEditingController();

  List<PortableSong> _all = const <PortableSong>[];
  List<PortableSong> _filtered = const <PortableSong>[];
  bool _loading = true;

  /// 列表刚加载好时为 true：只有这一小段时间里出现的行才播入场，
  /// 之后滚动回收重建的行直接显示，不然每滑一下都会重播。
  bool _playListEntrance = false;
  Timer? _entranceTimer;
  String? _error;

  /// 搜索防抖定时器 —— 与乐曲查询页一致（1000ms）。
  ///
  /// 为什么不像原来那样「每敲一个字就过滤一遍」：随身听的匹配要走别名表，
  /// 而 [PortableSongLibrary.search] 每次都要查一遍 `SongAliasManager`，
  /// 逐字符过滤在 1200+ 首上会明显掉帧。乐曲查询页用 1s 防抖，这里照搬。
  Timer? _searchTimer;

  StreamSubscription<PortablePlayerEvent>? _eventSub;
  final List<StreamSubscription<dynamic>> _playerSubs =
      <StreamSubscription<dynamic>>[];

  /// 点了但还没开始响的那一首（用于行内 loading）。
  int? _pendingLxnsId;
  int? _downloadingLxnsId;
  double? _downloadProgress;
  double? _downloadSpeedBytesPerSecond;
  bool _executingSwipeAction = false;

  /// 拖动进度条时的临时值（0~1）。拖动期间以它为准，松手 seek 完再交还给
  /// positionStream —— 否则 200ms 一跳的流会把拇指拽回旧位置。
  double? _dragValue;

  /// 曲库列表的滚动控制器：给「定位到正在播放」用。
  final ScrollController _listController = ScrollController();

  @override
  void initState() {
    super.initState();
    unawaited(PortablePlayerScope.loadPreferences());
    ListSwipePreferences.instance.load();
    // 重新进入随身听是唤起悬浮球的明确入口。
    PortablePlayerScope.wakeBall();
    // 告诉 AppShell 收掉悬浮球：这一页自己就是播放入口，不用球再来一个
    PortablePlayerScope.isLibraryPageOpen.value = true;
    _player.addListener(_safeSetState);
    _eventSub = _player.events.listen(_onPlayerEvent);
    // 播放状态变化（切歌/暂停）要刷新「正在播放」那一行的样子
    _playerSubs.add(_player.currentIndexStream.listen((_) => _safeSetState()));
    _playerSubs.add(_player.playingStream.listen((_) => _safeSetState()));
    // 缓冲状态（loading / buffering → ready）也要刷：行内的 loading 靠它收尾
    _playerSubs
        .add(_player.processingStateStream.listen((_) => _safeSetState()));
    _loadLibrary();
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _maybeAskNotification());
  }

  @override
  void dispose() {
    PortablePlayerScope.isLibraryPageOpen.value = false;
    if (PortablePlayerScope.showBallOnLibraryExit.value) {
      PortablePlayerScope.wakeBall();
    } else {
      PortablePlayerScope.hideBall();
    }
    _searchTimer?.cancel();
    _entranceTimer?.cancel();
    _eventSub?.cancel();
    _player.removeListener(_safeSetState);
    for (final sub in _playerSubs) {
      sub.cancel();
    }
    _listController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _safeSetState() {
    if (mounted) setState(() {});
  }

  // ── 数据 ────────────────────────────────────────────────────────────────

  Future<void> _loadLibrary({bool force = false}) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (force) await _library.clearCache();
      final songs = await _library.load();
      if (!mounted) return;
      setState(() {
        _all = songs;
        _filtered = _applyFilter(songs);
        _loading = false;
        _playListEntrance = true;
        if (songs.isEmpty) {
          _error = appL10n.flowTheLibraryIsNotReadyRefreshData;
        }
      });
      _entranceTimer?.cancel();
      _entranceTimer = Timer(const Duration(milliseconds: 800), () {
        _playListEntrance = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ErrorRecovery.inline(e, appL10n,
            fallback: appL10n.helpReadError, steps: appL10n.helpCatalog);
      });
    }
  }

  /// 按当前输入框内容过滤（规则见 `PortableSongLibrary.search`）。
  List<PortableSong> _applyFilter(List<PortableSong> source) {
    return _library.search(_searchController.text);
  }

  /// 搜索防抖：与乐曲查询页同款 1000ms。
  void _onSearchChanged(String query) {
    // 先刷一次「清除」按钮的显示状态（这个不涉及过滤，代价可忽略），
    // 真正的结果过滤走下面的防抖 —— 否则输了字、清除按钮要等 1 秒才出现。
    _safeSetState();
    _searchTimer?.cancel();
    if (query.trim().isEmpty) {
      // 清空输入框时立刻恢复完整列表，别让用户等 1 秒
      _applySearchNow();
      return;
    }
    _searchTimer = Timer(const Duration(milliseconds: 1000), _applySearchNow);
  }

  void _applySearchNow() {
    if (!mounted) return;
    setState(() {
      _filtered = _applyFilter(_all);
    });
  }

  // ── 通知权限 ────────────────────────────────────────────────────────────

  Future<void> _maybeAskNotification() async {
    try {
      // Android 13 以下没有这个权限，request() 会直接返回 granted，无副作用
      var status = await Permission.notification.status;
      if (status.isGranted) return;
      if (status.isDenied) {
        status = await Permission.notification.request();
      }
      if (!mounted) return;
      // 用 !isGranted 而不是 isDenied：request() 的 Future 若在用户操作前就完成，
      // 返回的是「还没问」的初始状态（isDenied/isPermanentlyDenied 都为 false），
      // 那种情况下用户其实没有拒绝，不该报提示。
      if (!status.isGranted) {
        _showHint(context
            .l10n.flowNotificationPermissionWasNotGrantedBackgroundPlayback);
      }
    } catch (e) {
      debugPrint('[Portable] 申请通知权限失败: $e');
    }
  }

  // ── 交互 ────────────────────────────────────────────────────────────────

  Future<void> _onTapSong(PortableSong song) async {
    final index = _filtered.indexWhere((s) => s.lxnsId == song.lxnsId);
    if (index < 0) return;
    setState(() => _pendingLxnsId = song.lxnsId);
    try {
      // 音源就在这一步才被请求
      await _player.playQueue(_filtered, index);
    } finally {
      if (mounted) setState(() => _pendingLxnsId = null);
    }
  }

  void _onPlayerEvent(PortablePlayerEvent event) {
    if (!mounted) return;
    if (event.isError) {
      _showHint(event.message);
    }
  }

  void _showHint(String message, {AppToastTone tone = AppToastTone.warning}) {
    if (!mounted) return;
    AppToast.show(message, tone: tone, duration: const Duration(seconds: 3));
  }

  Future<void> _downloadSong(PortableSong song) async {
    if (_downloadingLxnsId != null) return;
    if (!await ExportPathUtil.prepareForExport(context,
        subDir: '歌曲', title: context.l10n.flowChooseWhereToSaveTheSong)) {
      return;
    }
    setState(() {
      _downloadingLxnsId = song.lxnsId;
      _downloadProgress = null;
      _downloadSpeedBytesPerSecond = null;
    });
    String? fallbackPath;
    try {
      final file = await PortableSongDownloadService.instance.download(
        song,
        onProgress: (progress) {
          if (mounted && _downloadingLxnsId == song.lxnsId) {
            setState(() => _downloadProgress = progress);
          }
        },
        onSpeed: (speed) {
          if (mounted && _downloadingLxnsId == song.lxnsId) {
            setState(() => _downloadSpeedBytesPerSecond = speed);
          }
        },
        onFallback: (path) => fallbackPath = path,
      );
      if (mounted) {
        await showExportSuccessDialog(
          context,
          filePath: file.path,
          fileName: song.title,
          title: context.l10n.flowDownloaded,
          successPrefix: context.l10n.flowDownloaded2,
          fallbackPath: fallbackPath,
        );
      }
    } on AudioDownloadSourceException catch (e) {
      if (mounted) AppToast.showError(e, stage: '下载音频');
    } catch (e) {
      if (mounted) {
        AppToast.showError(e, stage: '下载音频', summary: context.l10n.flowDownloadFailedP02);
      }
    } finally {
      if (mounted && _downloadingLxnsId == song.lxnsId) {
        setState(() {
          _downloadingLxnsId = null;
          _downloadProgress = null;
          _downloadSpeedBytesPerSecond = null;
        });
      }
    }
  }

  void _openNowPlaying() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PortableNowPlayingPage()),
    );
  }

  Future<void> _addSongToNextPlay(PortableSong song) async {
    if (_executingSwipeAction) return;
    _executingSwipeAction = true;
    try {
      final added = await showNextPlayAddDialog(
        context,
        songId: song.divingFishId,
        title: song.title,
        artist: song.artist,
        type: song.hasDx ? 'DX' : 'SD',
        coverId: song.audioId,
        difficulties: NextPlayDifficultyOption.standard(
          count: song.difficultyConstants.isEmpty
              ? 5
              : song.difficultyConstants.length,
          constants: song.difficultyConstants
              .map((value) => value.toStringAsFixed(1))
              .toList(),
        ),
      );
      if (mounted && added) {
        AppToast.show(context.l10n.flowAddedToPlayNext,
            tone: AppToastTone.success);
      }
    } finally {
      _executingSwipeAction = false;
    }
  }

  Future<void> _openSongDetail(PortableSong song) async {
    if (_executingSwipeAction) return;
    _executingSwipeAction = true;
    try {
      FocusManager.instance.primaryFocus?.unfocus();
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SongInfoPage(songId: song.divingFishId),
        ),
      );
    } finally {
      _executingSwipeAction = false;
    }
  }

  /// 把「正在播放」那一行滚进视野（顶部栏的小定位按钮）。
  ///
  /// 定位用「固定行高 × 下标」：行高由文字、操作按钮和内边距决定，
  /// [_rowExtentOf] 同时用于列表布局与定位。比
  /// `Scrollable.ensureVisible` 稳 —— 后者要求目标行**已经**被 build 出来，
  /// 而 1200 首的列表里目标行通常还在屏幕外。
  Future<void> _locateCurrentSong() async {
    final current = _player.currentSong;
    if (current == null) return;
    var index = _filtered.indexWhere((s) => s.lxnsId == current.lxnsId);
    if (index < 0) {
      // 播放页可能刚刚通过 AWMC 兜底拿到一首尚未进入列表的歌曲；重新读取
      // 共享曲库，接上播放入口刚记住的这条索引。
      final latest = await _library.load();
      if (!mounted) return;
      if (latest.length != _all.length) {
        setState(() {
          _all = latest;
          _filtered = _applyFilter(latest);
        });
      }
      index = _filtered.indexWhere((s) => s.lxnsId == current.lxnsId);
    }
    if (index < 0 && _searchController.text.isNotEmpty) {
      // 当前曲目被搜索过滤掉了：先清搜索，否则怎么找都找不到那一行
      _searchTimer?.cancel();
      _searchController.clear();
      _applySearchNow(); // 同步 setState 重建 _filtered
      index = _filtered.indexWhere((s) => s.lxnsId == current.lxnsId);
    }
    if (index < 0) {
      if (!_loading) _showHint(context.l10n.flowTheCurrentSongIsNotInThis);
      return;
    }
    // 清除搜索后等列表完成布局，再使用新的滚动范围。
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !_listController.hasClients) return;
    final extent = _rowExtentOf(context);
    final position = _listController.position;
    // 让目标行落在视口上方 1/4 处，别贴着顶边
    final target = (4 + index * extent - position.viewportDimension * 0.25)
        .clamp(0.0, position.maxScrollExtent);
    _listController.jumpTo(target.toDouble());
  }

  /// 列表行的估算高度（= 定位时的步长）。
  ///
  /// 行高 = max(操作按钮 48, 两行文字) + 上下 padding 8×2 + 分隔线 1。
  /// 固定行高让跨千首定位只构建目标附近的行，不必逐行测量途经内容。
  /// 系统字体放大后按缩放后的行高算，定位照样对得上（缩放会让默认字号那档
  /// 失效，所以才要跟着 [MediaQuery.textScalerOf] 走）。
  double _rowExtentOf(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final textHeight = scaler.scale(14.5) * 1.35 + 2 + scaler.scale(12) * 1.35;
    return math.max(48.0, textHeight) + 24;
  }

  // ── UI ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return BackgroundPageScaffold(
      title: context.l10n.featureMusicPlayer,
      actions: [
        IconButton(
          icon: const Icon(Icons.my_location),
          tooltip: context.l10n.flowGoToCurrentSong,
          onPressed:
              _player.hasSong ? () => unawaited(_locateCurrentSong()) : null,
        ),
        IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: context.l10n.flowRebuildLibrary,
          onPressed: _loading ? null : () => _loadLibrary(force: true),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: context.l10n.flowMusicPlayerSettings,
          onPressed: _showPortableSettings,
        ),
        IconButton(
          icon: const Icon(Icons.queue_music),
          tooltip: context.l10n.featurePlayNext,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NextPlayQueuePage()),
          ),
        ),
      ],
      resizeToAvoidBottomInset: false,
      contentPadding:
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 10),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppDesignTokens.maxContentWidth,
          ),
          child: Column(
            children: [
              EntranceAnimation(
                offset: const Offset(0, 10),
                duration: const Duration(milliseconds: 350),
                child: _buildSearchBar(scheme),
              ),
              Expanded(child: _buildBody(scheme)),
              // 「正在播放」钉在**最下面**：单手够得着进度条，
              // 而且不再压着列表（原来贴顶要吃掉约 110px 的滚动高度）
              if (_player.hasSong)
                EntranceAnimation(
                  baseDelay: const Duration(milliseconds: 80),
                  offset: const Offset(0, 16),
                  child: _buildCurrentBar(scheme),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPortableSettings() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AppAlertDialog(
          title: Text(context.l10n.flowMusicPlayerSettings),
          content: AppSwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: PortablePlayerScope.showBallOnLibraryExit.value,
            title:
                Text(context.l10n.flowShowFloatingPlayerAfterLeavingThisPage),
            subtitle: Text(context.l10n.flowWhenOffLeavingTheMusicPlayerWill),
            onChanged: (value) {
              unawaited(PortablePlayerScope.setShowBallOnLibraryExit(value));
              setDialogState(() {});
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(context.l10n.featureDone),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter, 4, AppDesignTokens.gutter, 10),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          isDense: true,
          hintText: context.l10n.flowSearchTitleArtistGenreAliasBPMID,
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () {
                    _searchController.clear();
                    _searchTimer?.cancel();
                    _applySearchNow();
                  },
                ),
          filled: true,
          fillColor: AppSurfaces.card(context),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  /// 底部固定的「正在播放」条：点一下进全屏播放页，进度条可拖动。
  Widget _buildCurrentBar(ColorScheme scheme) {
    final song = _player.currentSong;
    if (song == null) return const SizedBox.shrink();
    // 封面边长 = 右侧「曲名 + 状态 + 播放条」三行的总高。
    // 1.5 是这两档字号的行高比上限（实测本机字体 13→19.0 / 11→16.0，
    // 即 ≈1.46，取 1.5 留余量，免得字大的机型把列撑爆）；
    // 第三行（进度条 + 时间）固定 20；最后 6 由 spaceBetween 平分成两段行距。
    final scaler = MediaQuery.textScalerOf(context);
    final coverSide = math.max(
      52.0,
      scaler.scale(13) * 1.5 + scaler.scale(11) * 1.5 + 20 + 6,
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter, 4, AppDesignTokens.gutter, 0),
      child: Material(
        color: scheme.primaryContainer,
        elevation: 3,
        shadowColor: scheme.shadow.withValues(alpha: 0.3),
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusCard),
        child: InkWell(
          onTap: _openNowPlaying,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 6, 10),
            child: Row(
              children: [
                // 封面撑满右侧三行的高度；右边那一列被钉成同一个高度，
                // 用 `spaceBetween` 把三行铺开 —— 字号缩放时也对得上。
                SizedBox(
                  width: coverSide,
                  height: coverSide,
                  child: PortableCover(
                    song: song,
                    size: coverSide,
                    radius: AppDesignTokens.radiusSmall,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: coverSide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        MarqueeText(
                          text: song.title,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                        Text(
                          _player.isPlaying
                              ? context.l10n.flowNowPlaying
                              : context.l10n.flowPaused,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.primary,
                          ),
                        ),
                        // 第三行：仅这一行随 200ms positionStream 局部刷新。
                        SizedBox(
                          height: 20,
                          child: StreamBuilder<Duration>(
                            stream: _player.positionStream,
                            initialData: _player.position,
                            builder: (context, snapshot) {
                              final duration = _player.duration;
                              final totalMs = duration?.inMilliseconds ?? 0;
                              // 拖动中显示手指的位置，其余时候显示真实播放位置
                              final shown = _dragValue != null && totalMs > 0
                                  ? Duration(
                                      milliseconds:
                                          (_dragValue! * totalMs).round())
                                  : (snapshot.data ?? Duration.zero);
                              final value = totalMs > 0
                                  ? (shown.inMilliseconds / totalMs)
                                      .clamp(0.0, 1.0)
                                  : 0.0;
                              return Row(
                                children: [
                                  Expanded(
                                    child: WavyExpressiveSlider(
                                      value: value,
                                      isPlaying: _player.isPlaying,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 4,
                                      ),
                                      onChanged: totalMs <= 0
                                          ? null
                                          : (v) =>
                                              setState(() => _dragValue = v),
                                      onChangeStart: totalMs <= 0
                                          ? null
                                          : (v) =>
                                              setState(() => _dragValue = v),
                                      onChangeEnd: totalMs <= 0
                                          ? null
                                          : (v) =>
                                              unawaited(_seekToFraction(v)),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '${_fmtClock(shown)} / ${_fmtClock(duration)}',
                                    style: AppTheme.number(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                      color: scheme.onPrimaryContainer,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(
                    _player.isPlaying ? Icons.pause : Icons.play_arrow,
                    color: scheme.primary,
                  ),
                  onPressed: () => _player.togglePlayPause(),
                ),
                const PortablePlaybackModeButton(
                  iconButtonKey: Key('portablePlaybackModeButton'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 进度条松手 → 真正 seek。
  ///
  /// 顺序有讲究：松手时 `_dragValue` 还留着，先按它显示（防拇指闪回旧位置），
  /// 等 seek 落地再清掉、把显示权交还给 positionStream。
  Future<void> _seekToFraction(double fraction) async {
    final totalMs = _player.duration?.inMilliseconds ?? 0;
    if (totalMs <= 0) return;
    await _player.seek(Duration(milliseconds: (fraction * totalMs).round()));
    if (mounted) setState(() => _dragValue = null);
  }

  Widget _buildBody(ColorScheme scheme) {
    if (_loading) {
      return const Center(child: ExpressiveLoadingIndicator.contained(size: 48));
    }
    if (_error != null) {
      return _buildMessage(Icons.music_off, _error!);
    }
    if (_filtered.isEmpty) {
      return _buildMessage(
        Icons.search_off,
        _all.isEmpty
            ? context.l10n.flowNoPlayableSongs
            : context.l10n.flowNoMatchingSongs,
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListenableBuilder(
            listenable: ListSwipePreferences.instance,
            builder: (context, _) {
              final swipeEnabled = ListSwipePreferences.instance.enabled;
              return ListView.builder(
                controller: _listController,
                itemExtent: _rowExtentOf(context),
                padding: const EdgeInsets.only(top: 4),
                itemCount: _filtered.length,
                itemBuilder: (context, index) {
                  final row = _buildRow(
                    _filtered[index],
                    scheme,
                    swipeEnabled: swipeEnabled,
                  );
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(
                        AppDesignTokens.gutter, 0, AppDesignTokens.gutter, 8),
                    child: _playListEntrance
                        ? EntranceAnimation(
                            index: index,
                            enabled: true,
                            offset: const Offset(0, 12),
                            duration: const Duration(milliseconds: 360),
                            child: row,
                          )
                        : row,
                  );
                },
              );
            },
          ),
        ),
        _buildFooter(scheme),
      ],
    );
  }

  Widget _buildMessage(IconData icon, String text) {
    return EmptyState(icon: icon, message: text);
  }

  Widget _buildFooter(ColorScheme scheme) {
    final skipped = _library.skippedCount;
    final utage = _library.excludedUtageCount;
    final buffer = StringBuffer(
        context.l10n.flowP0PlayableSongs((_filtered.length).toString()));
    final notes = <String>[
      if (utage > 0) context.l10n.flowExcludedP0UTAGESongs((utage).toString()),
      if (skipped > 0)
        context.l10n.flowP0SongsHaveNoDivingFishEntry((skipped).toString()),
    ];
    if (notes.isNotEmpty) {
      buffer.write(' · ${notes.join(' · ')}');
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
      child: Text(
        buffer.toString(),
        style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
      ),
    );
  }

  Widget _buildRow(
    PortableSong song,
    ColorScheme scheme, {
    required bool swipeEnabled,
  }) {
    final current = _player.currentSong;
    final isCurrent = current != null && current.lxnsId == song.lxnsId;
    final isPending = _pendingLxnsId == song.lxnsId;
    final cardColor =
        isCurrent ? scheme.primaryContainer : AppSurfaces.card(context);

    return SwipeActionRow(
      dismissKey: ValueKey('portable-swipe-${song.lxnsId}'),
      enabled: swipeEnabled,
      borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
      cardColor: cardColor,
      leftAction: SwipeRowAction.styled(
        context,
        styleKey: 'nextPlay',
        icon: Icons.playlist_add_rounded,
        label: context.l10n.songSearchSwipeActionNextPlay,
        onTrigger: () => _addSongToNextPlay(song),
      ),
      rightAction: SwipeRowAction.styled(
        context,
        styleKey: 'openDetail',
        icon: Icons.info_outline_rounded,
        label: context.l10n.songSearchSwipeActionOpenDetail,
        onTrigger: () => _openSongDetail(song),
      ),
      child: Material(
        color: cardColor,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
        child: InkWell(
        onTap: () => _onTapSong(song),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
          child: Row(
            children: [
              PortableCover(
                  song: song, size: 44, radius: AppDesignTokens.radiusSmall),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: MarqueeText(
                            text: song.title,
                            style: TextStyle(
                              fontSize: 14.5,
                              height: 1.35,
                              fontWeight:
                                  isCurrent ? FontWeight.w700 : FontWeight.w500,
                              color:
                                  isCurrent ? scheme.primary : scheme.onSurface,
                            ),
                          ),
                        ),
                        if (song.hasDx) ...[
                          const SizedBox(width: 6),
                          _badge('DX', scheme),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    MarqueeText(
                      text: song.artist.isEmpty
                          ? context.l10n.flowUnknownArtist
                          : song.artist,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: context.l10n.flowDownloadSong,
                visualDensity: VisualDensity.compact,
                icon: _downloadingLxnsId == song.lxnsId
                    ? _downloadProgressIndicator(scheme)
                    : const Icon(Icons.download_outlined, size: 21),
                onPressed: _downloadingLxnsId == null
                    ? () => _downloadSong(song)
                    : null,
              ),
              IconButton(
                tooltip: context.l10n.flowAddToPlayNext,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.playlist_add, size: 21),
                onPressed: () => _addSongToNextPlay(song),
              ),
              // 行内 loading：只在这一首「还在建源 / 还在缓冲」时转。
              // 别只看 `_player.isLoading` —— 见 playAt 的注释：`play()` 的
              // future 挂满整首歌，用它会出现「已经播了，右边还在转圈」。
              if (isPending ||
                  (isCurrent && (_player.isLoading || _player.isBuffering)))
                const ExpressiveLoadingIndicator(size: 22)
              else if (isCurrent && _player.isPlaying)
                Icon(Icons.graphic_eq, size: 22, color: scheme.primary)
              else
                Icon(
                  Icons.play_circle_outline,
                  size: 24,
                  color: scheme.onSurfaceVariant,
                ),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _downloadProgressIndicator(ColorScheme scheme) {
    return SizedBox(
      width: 50,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 21,
            height: 21,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: _downloadProgress,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _formatDownloadSpeed(_downloadSpeedBytesPerSecond),
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: TextStyle(fontSize: 8, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  static String _formatDownloadSpeed(double? bytesPerSecond) {
    if (bytesPerSecond == null || bytesPerSecond <= 0)
      return appL10n.flowCalculating;
    if (bytesPerSecond >= 1024 * 1024) {
      return '${(bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s';
    }
    return '${(bytesPerSecond / 1024).toStringAsFixed(0)} KB/s';
  }

  Widget _badge(String text, ColorScheme scheme) {
    final colors = AppColors.difficultyBadge(1, Theme.of(context).brightness);
    return AppBadge(
      text: text,
      background: colors.background,
      foreground: colors.foreground,
      fontSize: 10,
    );
  }

  /// mm:ss。时长还不知道时给 `--:--`。
  static String _fmtClock(Duration? d) {
    if (d == null) return '--:--';
    final minutes = d.inMinutes;
    final seconds = d.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
