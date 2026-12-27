import 'dart:async';

import '../../l10n/LocalizationsExtension.dart';
import '../../l10n/FeatureLocalizations.dart';
import 'package:flutter/material.dart';
import 'HubComponents.dart';
import '../../service/Attendance/NextPlayQueueStore.dart';
import '../../service/Favorite/FavoriteFolderService.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppModePreferences.dart';
import '../../utils/AppTheme.dart';
import '../../utils/FavoriteFeaturesNotifier.dart';
import '../../utils/ExternalLaunchUtil.dart';
import '../Recommend/DailyRecommendPage.dart';
import '../Recommend/RandomChartPage.dart';
import '../Attendance/AttendanceWheelPage.dart';
import '../Community/SongBottlePage.dart';
import '../Recommend/GainRecommendPage.dart';
import '../Recommend/RecommendByTagsPage.dart';
import '../Recommend/RatingRecommendPage.dart';
import '../Recommend/DsRangeRecommendPage.dart';
import '../Attendance/FavoriteFolderPage.dart';
import '../Attendance/NextPlayQueuePage.dart';
import '../Attendance/GlobalArcadeMapPage.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/FavoriteStarButton.dart';
import '../../widgets/FriendLinkUi.dart';

void _openAttendancePage(BuildContext context, Widget page) {
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.push(context, MaterialPageRoute(builder: (_) => page));
}

bool _isAttendanceFavorited(String title) =>
    FavoriteFeaturesNotifier.titles.contains(title);

Future<void> _toggleAttendanceFavorite(String title) =>
    FavoriteFeaturesNotifier.toggle(title);

Future<void> _launchAttendanceExternal(
  BuildContext context,
  String url,
  String fallbackHint,
) async {
  final uri = Uri.parse(url);
  try {
    if (await ExternalLaunchUtil.open(uri)) {
      return;
    } else if (context.mounted) {
      AppToast.show(
        context.l10n.hubLinkUnavailable(context.featureText(fallbackHint)),
        tone: AppToastTone.error,
      );
    }
  } catch (e) {
    if (context.mounted) {
      AppToast.showError(e, stage: '打开链接', title: context.l10n.helpLink);
    }
  }
}

void _showRecommendSheet(BuildContext context) {
  HubActionTile tile(
    BuildContext sheetContext,
    String title,
    String subtitle,
    IconData icon,
    Widget page,
  ) =>
      HubActionTile(
        title: title,
        subtitle: subtitle,
        icon: icon,
        isFavorited: _isAttendanceFavorited(title),
        onToggleFavorite: () => _toggleAttendanceFavorite(title),
        onTap: () {
          Navigator.of(sheetContext).pop();
          _openAttendancePage(context, page);
        },
      );

  showHubGroupSheet(
    context,
    title: '选曲与推荐',
    subtitle: '每日推荐 · 吃分推谱 · 随机与定向筛选',
    itemsBuilder: (sheetContext) => [
      tile(sheetContext, '每日推荐', '今天打什么？交给推荐', Icons.today_rounded,
          const DailyRecommendPage()),
      tile(sheetContext, '吃分推荐', '按 B50 净收益挑谱 · AWMC 提供算法支持',
          Icons.rocket_launch_rounded, const GainRecommendPage()),
      tile(sheetContext, '随机乐曲', '自定义数量随机抽取歌曲', Icons.shuffle_rounded,
          const RandomChartPage()),
      tile(sheetContext, '出勤转盘', '等分转盘决定本次出勤选项', Icons.casino_outlined,
          const AttendanceWheelPage()),
      tile(sheetContext, '乐曲漂流瓶', '投递喜欢的谱面与心情，打捞陌生玩家的推荐',
          Icons.sailing_rounded, const SongBottlePage()),
      tile(sheetContext, '基于标签推荐', '基于你的游玩谱面标签推荐曲目',
          Icons.label_outline_rounded, const RecommendByTags()),
      tile(sheetContext, '基于目标 Rating 推荐', '寻找适合上分的谱面',
          Icons.trending_up_rounded, const RatingRecommendPage()),
      tile(sheetContext, '基于定数区间推荐', '按定数范围挑选谱面', Icons.tune_rounded,
          const DsRangeRecommendPage()),
    ],
  );
}

void _showMapsSheet(BuildContext context) {
  showHubGroupSheet(
    context,
    title: '机厅地图',
    subtitle: '查找国内与全球音游机厅',
    itemsBuilder: (sheetContext) => [
      HubActionTile(
        title: '全国音游地图',
        subtitle: '看看附近有哪些机厅与音游',
        icon: Icons.map_rounded,
        isFavorited: _isAttendanceFavorited('全国音游地图'),
        onToggleFavorite: () => _toggleAttendanceFavorite('全国音游地图'),
        onTap: () {
          Navigator.of(sheetContext).pop();
          _launchAttendanceExternal(
            context,
            'https://map.bemanicn.com/',
            '全国音游地图',
          );
        },
      ),
      HubActionTile(
        title: '全球音游街机地图',
        subtitle: '查看 NearCade 全球街机店铺',
        icon: Icons.public_rounded,
        isFavorited: _isAttendanceFavorited('全球音游街机地图'),
        onToggleFavorite: () => _toggleAttendanceFavorite('全球音游街机地图'),
        onTap: () {
          Navigator.of(sheetContext).pop();
          _openAttendancePage(context, const GlobalArcadeMapPage());
        },
      ),
    ],
  );
}

void _openMorePicksPage(BuildContext context) {
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.push<void>(
    context,
    MaterialPageRoute<void>(
      builder: (_) => HubSubPage(
        title: '选曲与推荐',
        builder: (pageContext) => [
          HubSection(
            title: '随机选曲',
            subtitle: '决定今天玩什么',
            icon: Icons.shuffle_rounded,
            children: [
              HubActionTile(
                title: '随机乐曲',
                subtitle: '自定义数量随机抽取歌曲',
                icon: Icons.shuffle_rounded,
                isFavorited: _isAttendanceFavorited('随机乐曲'),
                onToggleFavorite: () => _toggleAttendanceFavorite('随机乐曲'),
                onTap: () =>
                    _openAttendancePage(pageContext, const RandomChartPage()),
              ),
              HubActionTile(
                title: '出勤转盘',
                subtitle: '等分转盘决定本次出勤选项',
                icon: Icons.casino_outlined,
                isFavorited: _isAttendanceFavorited('出勤转盘'),
                onToggleFavorite: () => _toggleAttendanceFavorite('出勤转盘'),
                onTap: () => _openAttendancePage(
                    pageContext, const AttendanceWheelPage()),
              ),
              HubActionTile(
                title: '乐曲漂流瓶',
                subtitle: '投递喜欢的谱面与心情，打捞陌生玩家的推荐',
                icon: Icons.sailing_rounded,
                isFavorited: _isAttendanceFavorited('乐曲漂流瓶'),
                onToggleFavorite: () => _toggleAttendanceFavorite('乐曲漂流瓶'),
                onTap: () =>
                    _openAttendancePage(pageContext, const SongBottlePage()),
              ),
            ],
          ),
          const SizedBox(height: 24),
          HubSection(
            title: '练习推荐',
            subtitle: '围绕收益、标签、目标与定数挑谱',
            icon: Icons.trending_up_rounded,
            children: [
              HubActionTile(
                title: '基于标签推荐',
                subtitle: '基于你的游玩谱面标签推荐曲目',
                icon: Icons.label_outline_rounded,
                isFavorited: _isAttendanceFavorited('基于标签推荐'),
                onToggleFavorite: () => _toggleAttendanceFavorite('基于标签推荐'),
                onTap: () =>
                    _openAttendancePage(pageContext, const RecommendByTags()),
              ),
              HubActionTile(
                title: '基于目标 Rating 推荐',
                subtitle: '寻找适合上分的谱面',
                icon: Icons.trending_up_rounded,
                isFavorited: _isAttendanceFavorited('基于目标 Rating 推荐'),
                onToggleFavorite: () =>
                    _toggleAttendanceFavorite('基于目标 Rating 推荐'),
                onTap: () => _openAttendancePage(
                    pageContext, const RatingRecommendPage()),
              ),
              HubActionTile(
                title: '基于定数区间推荐',
                subtitle: '按定数范围挑选谱面',
                icon: Icons.tune_rounded,
                isFavorited: _isAttendanceFavorited('基于定数区间推荐'),
                onToggleFavorite: () => _toggleAttendanceFavorite('基于定数区间推荐'),
                onTap: () => _openAttendancePage(
                    pageContext, const DsRangeRecommendPage()),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// 构建「出勤」分区的功能分组列表，供常规模式 [AttendanceHubPage] 与简洁模式
/// 合并后的「游玩」页共同复用。
///
/// 返回的列表包含「出勤常用」与「选曲与推荐」两组（不含 [FriendLinkCarousel]），
/// 组间已以 `SizedBox(height: 24)` 分隔；调用方需在监听
/// [FavoriteFeaturesNotifier.instance] 的上下文中调用，以确保星标状态实时同步。
List<Widget> buildAttendanceHubSections(BuildContext context) {
  return [
    HubSection(
      title: '出勤常用',
      subtitle: '收藏谱面、待玩清单与机厅地图',
      icon: Icons.queue_music_rounded,
      children: [
        HubActionTile(
          title: '收藏夹',
          subtitle: '管理你收藏的谱面',
          icon: Icons.favorite_outline_rounded,
          isFavorited: _isAttendanceFavorited('收藏夹'),
          onToggleFavorite: () => _toggleAttendanceFavorite('收藏夹'),
          onTap: () =>
              _openAttendancePage(context, const FavoriteFolderPage()),
        ),
        HubActionTile(
          title: '下次想玩',
          subtitle: '排好下次出勤想玩的歌曲',
          icon: Icons.queue_music,
          isFavorited: _isAttendanceFavorited('下次想玩'),
          onToggleFavorite: () => _toggleAttendanceFavorite('下次想玩'),
          onTap: () => _openAttendancePage(context, const NextPlayQueuePage()),
        ),
        HubActionTile(
          title: '机厅地图',
          subtitle: '全国音游地图 · 全球音游街机地图',
          icon: Icons.map_outlined,
          onTap: () => _showMapsSheet(context),
        ),
      ],
    ),
    const SizedBox(height: 24),
    HubSection(
      title: '选曲与推荐',
      subtitle: '每日推荐、吃分与定向挑谱',
      icon: Icons.trending_up_rounded,
      children: [
        HubActionTile(
          title: '每日推荐',
          subtitle: '今天打什么？交给推荐',
          icon: Icons.today_rounded,
          isFavorited: _isAttendanceFavorited('每日推荐'),
          onToggleFavorite: () => _toggleAttendanceFavorite('每日推荐'),
          onTap: () =>
              _openAttendancePage(context, const DailyRecommendPage()),
        ),
        HubActionTile(
          title: '吃分推荐',
          subtitle: '按 B50 净收益挑谱 · AWMC 提供算法支持',
          icon: Icons.rocket_launch_rounded,
          isFavorited: _isAttendanceFavorited('吃分推荐'),
          onToggleFavorite: () => _toggleAttendanceFavorite('吃分推荐'),
          onTap: () => _openAttendancePage(context, const GainRecommendPage()),
        ),
        HubActionTile(
          title: '更多选曲与推荐',
          subtitle: '随机乐曲 · 出勤转盘 · 标签 / 目标 Rating / 定数区间',
          icon: Icons.auto_awesome_outlined,
          onTap: () => _openMorePicksPage(context),
        ),
      ],
    ),
  ];
}

class AttendanceHubPage extends StatefulWidget {
  final String title;
  final String subtitle;

  /// 嵌在「游玩」页里时为 false，页头由外层固定显示（见 PlayZoneHubPage）。
  final bool showHeader;

  const AttendanceHubPage({
    super.key,
    this.title = '出勤',
    this.subtitle = '选曲、安排练习与查找机厅',
    this.showHeader = true,
  });
  @override
  State<AttendanceHubPage> createState() => _AttendanceHubPageState();
}

/// 出勤区「每日推荐」Hero 大卡片，供 [AttendanceHubPage] 与合并后的游玩页复用。
Widget buildAttendanceDailyRecommendCard(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  final now = DateTime.now();
  final todayLabel = '${now.month}/${now.day}';
  return AppCard(
    onTap: () => _openAttendancePage(context, const DailyRecommendPage()),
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
                    context.featureText('每日推荐'),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.featureText('今天打什么？交给推荐'),
                    style: TextStyle(
                      fontSize: 12,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: scheme.primaryContainer,
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusPill),
              ),
              child: Text(
                todayLabel,
                style: AppTheme.number(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: scheme.onPrimaryContainer,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        PressScale(
          scale: 0.985,
          child: Material(
            color: AppSurfaces.inset(context),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () =>
                  _openAttendancePage(context, const GainRecommendPage()),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: scheme.primary,
                        borderRadius: BorderRadius.circular(
                            AppDesignTokens.radiusMedium),
                      ),
                      child: Icon(
                        Icons.rocket_launch_rounded,
                        size: 20,
                        color: scheme.onPrimary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                context.featureText('吃分推荐'),
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppSurfaces.card(context),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusPill),
                                ),
                                child: Text(
                                  context.l10n.hubAmwcSupport,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: scheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            context.featureText('按 B50 净收益挑谱'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: scheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            LinkPill(
              label: context.featureText('每日推荐'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const DailyRecommendPage()),
            ),
            LinkPill(
              label: context.featureText('随机乐曲'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const RandomChartPage()),
            ),
            LinkPill(
              label: context.featureText('出勤转盘'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const AttendanceWheelPage()),
            ),
            LinkPill(
              label: context.featureText('乐曲漂流瓶'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const SongBottlePage()),
            ),
            LinkPill(
              label: context.featureText('基于标签'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const RecommendByTags()),
            ),
            LinkPill(
              label: context.featureText('目标 Rating'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const RatingRecommendPage()),
            ),
            LinkPill(
              label: context.featureText('定数区间'),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              onTap: () =>
                  _openAttendancePage(context, const DsRangeRecommendPage()),
            ),
            HubMorePill(onTap: () => _showRecommendSheet(context)),
          ],
        ),
      ],
    ),
  );
}

Widget _buildPlaylistMiniCard(
  BuildContext context, {
  required String title,
  required IconData icon,
  required List<String> coverIds,
  required int totalCount,
  required String emptyHint,
  required String metaText,
  required VoidCallback onTap,
}) {
  final scheme = Theme.of(context).colorScheme;
  final tint = AppColors.featureTint(title, Theme.of(context).brightness);
  return AppCard(
    padding: const EdgeInsets.fromLTRB(14, 12, 10, 14),
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tint.background,
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Icon(icon, size: 16, color: tint.foreground),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.featureText(title),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            FavoriteStarButton(
              size: 18,
              isFavorited: _isAttendanceFavorited(title),
              onTap: () => _toggleAttendanceFavorite(title),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 28,
          child: coverIds.isNotEmpty
              ? HubCoverStrip(
                  songIds: coverIds,
                  coverSize: 28,
                  radius: 6,
                  gap: 5,
                  maxCovers: 3,
                  totalCount: totalCount,
                )
              : Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      emptyHint,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 10),
        Text(
          metaText,
          softWrap: true,
          style: TextStyle(
            fontSize: 12,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ],
    ),
  );
}

/// 出勤区「收藏夹 & 下次想玩」对称三段式双列卡片，供 [AttendanceHubPage] 与合并后的游玩页复用。
Widget buildAttendancePersonalListsRow(
  BuildContext context, {
  required int folderCount,
  required int favoriteChartCount,
  required List<String> favoriteCoverIds,
  required List<NextPlayEntry> queueEntries,
}) {
  final seenQueueIds = <String>{};
  final queueCovers = <String>[];
  for (final entry in queueEntries) {
    final coverKey = (entry.coverId?.toString() ?? entry.songId).trim();
    if (coverKey.isEmpty || !seenQueueIds.add(coverKey)) continue;
    if (queueCovers.length < 3) queueCovers.add(coverKey);
  }
  final favMeta = favoriteChartCount > 0
      ? '$folderCount 个分组 · $favoriteChartCount 张谱面'
      : context.featureText('管理你收藏的谱面');
  final queueMeta = queueEntries.isNotEmpty
      ? context.l10n.flowP0SongsTotal(queueEntries.length.toString())
      : context.l10n.featureQueueSongsForYourNextArcadeVisit;

  return IntrinsicHeight(
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _buildPlaylistMiniCard(
            context,
            title: '收藏夹',
            icon: Icons.favorite_outline_rounded,
            coverIds: favoriteCoverIds,
            totalCount: favoriteChartCount,
            emptyHint: '暂无收藏谱面',
            metaText: favMeta,
            onTap: () =>
                _openAttendancePage(context, const FavoriteFolderPage()),
          ),
        ),
        const SizedBox(width: AppDesignTokens.cardGap),
        Expanded(
          child: _buildPlaylistMiniCard(
            context,
            title: '下次想玩',
            icon: Icons.queue_music_rounded,
            coverIds: queueCovers,
            totalCount: queueEntries.length,
            emptyHint: '待打队列为空',
            metaText: queueMeta,
            onTap: () =>
                _openAttendancePage(context, const NextPlayQueuePage()),
          ),
        ),
      ],
    ),
  );
}

/// 出勤区「机厅地图」胶囊卡片，供 [AttendanceHubPage] 与合并后的游玩页复用。
Widget buildAttendanceMapsCard(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return AppCard(
    padding: const EdgeInsets.fromLTRB(16, 10, 10, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.map_outlined, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.featureText('机厅地图'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            HubMoreIconButton(onTap: () => _showMapsSheet(context)),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            LinkPill(
              label: context.featureText('全球音游街机地图'),
              onTap: () =>
                  _openAttendancePage(context, const GlobalArcadeMapPage()),
            ),
            LinkPill(
              label: '${context.featureText('全国音游地图')} ↗',
              onTap: () => _launchAttendanceExternal(
                context,
                'https://map.bemanicn.com/',
                '全国音游地图',
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

/// 读取收藏夹摘要（分组数、总谱面数、前 3 个不重复曲绘 ID），供 [AttendanceHubPage] 与 [PlayZoneHubPage] 共用。
Future<({int folderCount, int chartCount, List<String> coverIds})>
    loadFavoriteFolderSummary(FavoriteFolderService service) async {
  final folders = await service.loadFolders();
  var totalCharts = 0;
  final seenIds = <String>{};
  final covers = <String>[];
  for (final folder in folders) {
    totalCharts += folder.charts.length;
    for (final chart in folder.charts) {
      if (chart.songId.isEmpty || !seenIds.add(chart.songId)) continue;
      if (covers.length < 3) covers.add(chart.songId);
    }
  }
  return (
    folderCount: folders.length,
    chartCount: totalCharts,
    coverIds: covers,
  );
}

class _AttendanceHubPageState extends State<AttendanceHubPage> {
  final FavoriteFolderService _favoriteService = FavoriteFolderService();
  final NextPlayQueueStore _queueStore = NextPlayQueueStore.instance;
  late final Listenable _listenable = Listenable.merge([
    FavoriteFeaturesNotifier.instance,
    _queueStore,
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

  @override
  Widget build(BuildContext context) {
    final isSimple = AppModeScope.isSimpleOf(context);
    return ListenableBuilder(
      listenable: _listenable,
      builder: (context, _) => HubPageScaffold(
        title: widget.title,
        subtitle: widget.subtitle,
        showHeader: widget.showHeader,
        icon: Icons.explore_rounded,
        children: isSimple
            ? buildAttendanceHubSections(context)
            : [
                buildAttendanceDailyRecommendCard(context),
                const SizedBox(height: AppDesignTokens.cardGap),
                buildAttendancePersonalListsRow(
                  context,
                  folderCount: _folderCount,
                  favoriteChartCount: _favoriteChartCount,
                  favoriteCoverIds: _favoriteCoverIds,
                  queueEntries: _queueStore.entries,
                ),
                const SizedBox(height: AppDesignTokens.cardGap),
                buildAttendanceMapsCard(context),
                const SizedBox(height: AppDesignTokens.cardGap),
                const FriendLinkCarousel(),
              ],
      ),
    );
  }
}
