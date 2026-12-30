import 'dart:async';

import 'package:flutter/material.dart';

import '../../service/Attendance/NextPlayQueueStore.dart';
import '../../service/Favorite/FavoriteFolderService.dart';
import '../../service/Portable/PortablePlayerController.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppModePreferences.dart';
import '../../utils/FavoriteFeaturesNotifier.dart';
import '../../widgets/FriendLinkUi.dart';
import 'AttendanceHubPage.dart';
import 'HubComponents.dart';
import 'PlayHubPage.dart';

/// 主导航「游玩」：将出勤与休闲收敛为同一个纵向卡片视图，减少顶部切换层级。
///
/// - 常规模式：将每日推荐、收藏夹与下次想玩、猜歌挑战、随身听与自定义谱面播放、
///   机厅地图及友链轮播顺次呈现于同一 [HubPageScaffold]。
/// - 简洁模式：隐藏友链轮播，按顺序合并原有出勤与休闲分组列表。
class PlayZoneHubPage extends StatefulWidget {
  final bool showHeader;
  final int? initialSection;

  const PlayZoneHubPage({
    super.key,
    this.showHeader = true,
    this.initialSection,
  });

  @override
  State<PlayZoneHubPage> createState() => PlayZoneHubPageState();
}

class PlayZoneHubPageState extends State<PlayZoneHubPage> {
  static const String _title = '游玩';
  static const String _subtitle = '选曲出勤、猜歌挑战与音乐谱面播放';

  final GlobalKey _attendanceKey = GlobalKey();
  final GlobalKey _leisureKey = GlobalKey();
  final FavoriteFolderService _favoriteService = FavoriteFolderService();
  final NextPlayQueueStore _queueStore = NextPlayQueueStore.instance;
  final PortablePlayerController _player = PortablePlayerController();
  late final Listenable _listenable = Listenable.merge([
    FavoriteFeaturesNotifier.instance,
    _queueStore,
    _player,
  ]);

  int _favoriteLoadGen = 0;
  int _folderCount = 0;
  int _favoriteChartCount = 0;
  List<String> _favoriteCoverIds = const [];

  @override
  void initState() {
    super.initState();
    _favoriteService.revision.addListener(_onFavoritesChanged);
    _favoriteService.imports.addListener(_onFavoritesChanged);
    unawaited(_loadFavoriteSummary());
    unawaited(_queueStore.ensureLoaded());
    if (widget.initialSection == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) showSection(1);
      });
    }
  }

  @override
  void dispose() {
    _favoriteService.revision.removeListener(_onFavoritesChanged);
    _favoriteService.imports.removeListener(_onFavoritesChanged);
    super.dispose();
  }

  void _onFavoritesChanged() {
    unawaited(_loadFavoriteSummary());
  }

  Future<void> _loadFavoriteSummary() async {
    final gen = ++_favoriteLoadGen;
    try {
      final summary = await loadFavoriteFolderSummary(_favoriteService);
      if (!mounted || gen != _favoriteLoadGen) return;
      setState(() {
        _folderCount = summary.folderCount;
        _favoriteChartCount = summary.chartCount;
        _favoriteCoverIds = summary.coverIds;
      });
    } catch (e) {
      debugPrint('读取收藏夹摘要失败: $e');
    }
  }

  /// 定位到出勤（0）或休闲（1）区块；供首页「去玩点别的」等外部入口复用。
  void showSection(int section) {
    FocusManager.instance.primaryFocus?.unfocus();
    final targetKey = section == 1 ? _leisureKey : _attendanceKey;
    final targetContext = targetKey.currentContext;
    if (targetContext == null) return;
    unawaited(Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: 0.04,
    ));
  }

  Widget _buildSimpleMode() {
    return ValueListenableBuilder<FavoritesPayload>(
      valueListenable: FavoriteFeaturesNotifier.instance,
      builder: (context, payload, _) {
        final attendanceSections = buildAttendanceHubSections(context);
        final playSections = buildPlayHubSections(context);
        return HubPageScaffold(
          title: _title,
          subtitle: _subtitle,
          showHeader: widget.showHeader,
          icon: Icons.sports_esports_rounded,
          children: [
            if (attendanceSections.isNotEmpty) ...[
              KeyedSubtree(
                key: _attendanceKey,
                child: attendanceSections.first,
              ),
              ...attendanceSections.skip(1),
            ],
            const SizedBox(height: 24),
            if (playSections.isNotEmpty) ...[
              KeyedSubtree(
                key: _leisureKey,
                child: playSections.first,
              ),
              ...playSections.skip(1),
            ],
          ],
        );
      },
    );
  }

  Widget _buildStandardMode() {
    return ListenableBuilder(
      listenable: _listenable,
      builder: (context, _) => HubPageScaffold(
        title: _title,
        subtitle: _subtitle,
        showHeader: widget.showHeader,
        icon: Icons.sports_esports_rounded,
        children: [
          KeyedSubtree(
            key: _attendanceKey,
            child: buildAttendanceDailyRecommendCard(context),
          ),
          const SizedBox(height: AppDesignTokens.cardGap),
          buildAttendancePersonalListsRow(
            context,
            folderCount: _folderCount,
            favoriteChartCount: _favoriteChartCount,
            favoriteCoverIds: _favoriteCoverIds,
            queueEntries: _queueStore.entries,
          ),
          const SizedBox(height: AppDesignTokens.cardGap),
          KeyedSubtree(
            key: _leisureKey,
            child: buildPlayGuessHeroCard(context),
          ),
          const SizedBox(height: AppDesignTokens.cardGap),
          buildPlayMediaRow(context, _player),
          const SizedBox(height: AppDesignTokens.cardGap),
          buildPlayRiskCard(context),
          const SizedBox(height: AppDesignTokens.cardGap),
          buildAttendanceMapsCard(context),
          const SizedBox(height: AppDesignTokens.cardGap),
          const FriendLinkCarousel(),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (AppModeScope.isSimpleOf(context)) {
      return _buildSimpleMode();
    }
    return _buildStandardMode();
  }
}
