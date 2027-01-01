import 'dart:async';

import '../../l10n/FeatureLocalizations.dart';
import '../../l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'HubComponents.dart';
import '../Library/CustomTagsPage.dart';
import '../../manager/DivingFish/UserBest50Manager.dart';
import '../../manager/LuoXue/LuoXueSongsManager.dart';
import '../../utils/AppDesignTokens.dart';
import '../../utils/AppModePreferences.dart';
import '../../utils/AppTheme.dart';
import '../../utils/FavoriteFeaturesNotifier.dart';
import '../../service/Recognition/CoverRecognitionService.dart';
import '../Library/SongSearchPage.dart';
import '../Library/UnionUpdateComparePage.dart';
import '../Library/UpdateCalendarPage.dart';
import '../Collection/CollectionSearchPage.dart';
import '../Collection/CollectionProgressPage.dart';
import '../Collection/SubMonitorPreviewPage.dart';
import '../Collection/ScoreResultPreviewPage.dart';
import '../Collection/TrackStartPreviewPage.dart';
import '../Library/VersionViewPage.dart';
import '../Library/DifficultyDistributionPage.dart';
import '../Recognition/CoverRecognitionPage.dart';
import '../Recognition/ScoreOcrPage.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';

class LibraryHubPage extends StatefulWidget {
  final bool showHeader;

  const LibraryHubPage({super.key, this.showHeader = true});
  @override
  State<LibraryHubPage> createState() => _LibraryHubPageState();
}

class _LibraryHubPageState extends State<LibraryHubPage> {
  void _open(BuildContext context, Widget page) {
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  bool _isFavorited(String title) =>
      FavoriteFeaturesNotifier.titles.contains(title);

  Future<void> _toggleFavorite(String title) =>
      FavoriteFeaturesNotifier.toggle(title);

  // ===== 曲绘索引构建状态 =====
  bool _coverIndexReady = false;
  bool _coverIndexBuilding = false;
  int _coverProgressCurrent = 0;
  int _coverProgressTotal = 0;

  // ===== 更新日历最近一期摘要（仅读本地缓存，不触发网络请求） =====
  int _calendarLoadGen = 0;
  String? _latestUpdateBadge;
  int _latestUpdateSongCount = 0;
  List<String> _latestUpdateCoverIds = const [];

  @override
  void initState() {
    super.initState();
    _checkCoverIndexStatus();
    UserBest50Manager.dataRevision.addListener(_onDataRevisionChanged);
    unawaited(_loadLatestCalendarPreview());
  }

  @override
  void dispose() {
    UserBest50Manager.dataRevision.removeListener(_onDataRevisionChanged);
    super.dispose();
  }

  void _onDataRevisionChanged() {
    unawaited(_loadLatestCalendarPreview());
  }

  Future<void> _loadLatestCalendarPreview() async {
    final gen = ++_calendarLoadGen;
    try {
      final entity = await LuoXueSongsManager().getCachedLuoXueSongs();
      if (!mounted || gen != _calendarLoadGen || entity == null) return;
      final calendar = buildUpdateCalendar(entity);
      if (calendar.isEmpty) {
        setState(() {
          _latestUpdateBadge = null;
          _latestUpdateSongCount = 0;
          _latestUpdateCoverIds = const [];
        });
        return;
      }
      final dates = calendar.keys.toList()..sort();
      final latestDate = dates.last;
      final entries = calendar[latestDate] ?? const <UpdateCalendarEntry>[];
      final seenBaseIds = <int>{};
      final coverIds = <String>[];
      for (final entry in entries) {
        final rawId = int.tryParse(entry.songId) ?? 0;
        final baseId = rawId >= 10000 && rawId < 100000 ? rawId - 10000 : rawId;
        if (!seenBaseIds.add(baseId)) continue;
        if (coverIds.length < 8) coverIds.add(entry.songId);
      }
      final parsed = DateTime.tryParse(latestDate);
      final badge = parsed != null ? '${parsed.month}/${parsed.day}' : latestDate;
      setState(() {
        _latestUpdateBadge = badge;
        _latestUpdateSongCount = seenBaseIds.length;
        _latestUpdateCoverIds = coverIds;
      });
    } catch (e) {
      debugPrint('读取更新日历摘要失败: $e');
    }
  }

  Future<void> _checkCoverIndexStatus() async {
    final valid = await CoverRecognitionService.instance.isHashCacheValid();
    if (mounted) setState(() => _coverIndexReady = valid);
  }

  /// 点曲绘识别：索引已就绪 → 直接打开；未就绪 → 在按钮上构建索引，
  /// 构建完后再导航（按钮在构建期间显示进度且不可重复点）。
  Future<void> _openCoverRecognition() async {
    if (_coverIndexBuilding) return;
    if (!_coverIndexReady) {
      setState(() {
        _coverIndexBuilding = true;
        _coverProgressCurrent = 0;
        _coverProgressTotal = 0;
      });
      try {
        await CoverRecognitionService.instance.precomputeHashes(
          onProgress: (current, total) {
            if (mounted) {
              setState(() {
                _coverProgressCurrent = current;
                _coverProgressTotal = total;
              });
            }
          },
        );
        if (!mounted) return;
        setState(() {
          _coverIndexReady = true;
          _coverIndexBuilding = false;
          _coverProgressCurrent = 0;
          _coverProgressTotal = 0;
        });
      } catch (e) {
        if (mounted) {
          setState(() {
            _coverIndexBuilding = false;
          });
          AppToast.showError(e, stage: '构建曲绘索引',
              summary: context.l10n.hubCoverIndexFailed);
        }
        return;
      }
    }
    if (!mounted) return;
    _open(context, const CoverRecognitionPage());
  }

  void _showSearchGroupSheet(BuildContext context) {
    showHubGroupSheet(
      context,
      title: '乐曲检索',
      subtitle: '搜索国服与非国服曲库',
      itemsBuilder: (sheetContext) => [
        HubActionTile(
          title: '乐曲查询',
          subtitle: '按歌名、别名、谱师和标签搜索',
          icon: Icons.search_rounded,
          isFavorited: _isFavorited('乐曲查询'),
          onToggleFavorite: () => _toggleFavorite('乐曲查询'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const SongSearchPage());
          },
        ),
        HubActionTile(
          title: '非国服乐曲查询',
          subtitle: '搜索与筛选非国服曲库',
          icon: Icons.travel_explore_rounded,
          isFavorited: _isFavorited('非国服乐曲查询'),
          onToggleFavorite: () => _toggleFavorite('非国服乐曲查询'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const SongSearchPage(extraOnly: true));
          },
        ),
        HubActionTile(
          title: '自定义标签',
          subtitle: '自定义标签名称、颜色与谱面，接入标签筛选与统计',
          icon: Icons.sell_outlined,
          isFavorited: _isFavorited('自定义标签'),
          onToggleFavorite: () => _toggleFavorite('自定义标签'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const CustomTagsPage());
          },
        ),
      ],
    );
  }

  void _showVersionAndCalendarSheet(BuildContext context) {
    showHubGroupSheet(
      context,
      title: '更新日历与版本分析',
      subtitle: '更新日历 · 国服更新对照 · 版本对照 · 定数分布',
      itemsBuilder: (sheetContext) => [
        HubActionTile(
          title: '更新日历',
          subtitle: '按日期查看国服每次更新的谱面',
          icon: Icons.calendar_month_rounded,
          isFavorited: _isFavorited('更新日历'),
          onToggleFavorite: () => _toggleFavorite('更新日历'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const UpdateCalendarPage());
          },
        ),
        HubActionTile(
          title: '国服更新对照',
          subtitle: '看日服已上、国服还没上的曲目',
          icon: Icons.flag_rounded,
          isFavorited: _isFavorited('国服更新对照'),
          onToggleFavorite: () => _toggleFavorite('国服更新对照'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const UnionUpdateComparePage());
          },
        ),
        HubActionTile(
          title: '版本对照',
          subtitle: '按版本整理可游玩曲目',
          icon: Icons.compare_arrows_rounded,
          isFavorited: _isFavorited('版本对照'),
          onToggleFavorite: () => _toggleFavorite('版本对照'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, VersionView());
          },
        ),
        HubActionTile(
          title: '定数分布',
          subtitle: '查看谱面定数分布',
          icon: Icons.bar_chart_rounded,
          isFavorited: _isFavorited('定数分布'),
          onToggleFavorite: () => _toggleFavorite('定数分布'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const DifficultyDistributionPage());
          },
        ),
      ],
    );
  }

  void _showCollectionsSheet(BuildContext context) {
    showHubGroupSheet(
      context,
      title: '收藏品与画面预览',
      subtitle: '头像 · 姓名框 · 称号 · 搭档 · 背景',
      itemsBuilder: (sheetContext) => [
        HubActionTile(
          title: '收藏品查询',
          subtitle: '查看头像、姓名框等收藏品',
          icon: Icons.collections_bookmark_outlined,
          isFavorited: _isFavorited('收藏品查询'),
          onToggleFavorite: () => _toggleFavorite('收藏品查询'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const CollectionSearchPage());
          },
        ),
        HubActionTile(
          title: '副屏搭配预览',
          subtitle: '自定义姓名框、头像、背景、旅行伙伴与乐曲搭配',
          icon: Icons.desktop_windows_outlined,
          isFavorited: _isFavorited('副屏搭配预览'),
          onToggleFavorite: () => _toggleFavorite('副屏搭配预览'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const SubMonitorPreviewPage());
          },
        ),
        HubActionTile(
          title: '主屏开场预览',
          subtitle: '模拟主屏 Track Start 圆形画面，支持多版本主题与成绩展示',
          icon: Icons.album_outlined,
          isFavorited: _isFavorited('主屏开场预览'),
          onToggleFavorite: () => _toggleFavorite('主屏开场预览'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const TrackStartPreviewPage());
          },
        ),
        HubActionTile(
          title: context.l10n.scoreResultPreviewTitle,
          subtitle: context.l10n.scoreResultPreviewSubtitle,
          icon: Icons.screenshot_monitor_outlined,
          isFavorited: _isFavorited('单曲结算预览'),
          onToggleFavorite: () => _toggleFavorite('单曲结算预览'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const ScoreResultPreviewPage());
          },
        ),
      ],
    );
  }

  void _showRecognitionSheet(BuildContext context) {
    showHubGroupSheet(
      context,
      title: '图像识别',
      subtitle: '通过曲绘找歌，识别结算成绩',
      itemsBuilder: (sheetContext) => [
        HubActionTile(
          title: '曲绘识别',
          subtitle: '用相机或图片快速找歌',
          icon: Icons.image_search_outlined,
          isFavorited: _isFavorited('曲绘识别'),
          onToggleFavorite: () => _toggleFavorite('曲绘识别'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _openCoverRecognition();
          },
        ),
        HubActionTile(
          title: '结算画面识别',
          subtitle: '拍摄结算画面，自动识别成绩',
          icon: Icons.document_scanner_outlined,
          isFavorited: _isFavorited('结算画面识别'),
          onToggleFavorite: () => _toggleFavorite('结算画面识别'),
          onTap: () {
            Navigator.of(sheetContext).pop();
            _open(context, const ScoreOcrPage());
          },
        ),
      ],
    );
  }

  Widget _buildSearchCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: AppDesignTokens.radiusCard,
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _open(context, const SongSearchPage()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded,
                            size: 20, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            context.l10n.hubLibrarySearchHint,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                tooltip: context.l10n.hubMoreActionsTooltip,
                visualDensity: VisualDensity.compact,
                onPressed: () => _showSearchGroupSheet(context),
                icon: const Icon(Icons.more_horiz_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              LinkPill(
                label: context.featureText('乐曲查询'),
                onTap: () => _open(context, const SongSearchPage()),
              ),
              LinkPill(
                label: context.featureText('非国服乐曲查询'),
                onTap: () =>
                    _open(context, const SongSearchPage(extraOnly: true)),
              ),
              LinkPill(
                label: context.featureText('自定义标签'),
                onTap: () => _open(context, const CustomTagsPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionsCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tint = AppColors.featureTint('收藏品查询', Theme.of(context).brightness);
    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: () => _open(context, const CollectionSearchPage()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tint.background,
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusMedium),
                ),
                child: Icon(
                  Icons.collections_bookmark_outlined,
                  size: 21,
                  color: tint.foreground,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.featureText('收藏品查询'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.featureText('头像 · 姓名框 · 称号 · 搭档 · 背景'),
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
              HubMorePill(onTap: () => _showCollectionsSheet(context)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              LinkPill(
                label: context.featureText('收藏品进度'),
                onTap: () => _open(context, const CollectionProgressPage()),
              ),
              LinkPill(
                label: context.featureText('副屏搭配预览'),
                onTap: () => _open(context, const SubMonitorPreviewPage()),
              ),
              LinkPill(
                label: context.featureText('主屏开场预览'),
                onTap: () => _open(context, const TrackStartPreviewPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUpdateCalendarCard(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isSimple = AppModeScope.isSimpleOf(context);
    final hasPreview = !isSimple && _latestUpdateCoverIds.isNotEmpty;
    return AppCard(
      onTap: () => _open(context, const UpdateCalendarPage()),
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
                      context.featureText('更新日历'),
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.featureText('按日期查看国服每次更新的谱面'),
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (_latestUpdateBadge != null && _latestUpdateSongCount > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusPill),
                  ),
                  child: Text(
                    '$_latestUpdateBadge +$_latestUpdateSongCount 首',
                    style: AppTheme.number(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (hasPreview) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusMedium),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.featureText('最近一期国服更新'),
                          style: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 16,
                        color: scheme.primary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  HubCoverStrip(
                    songIds: _latestUpdateCoverIds,
                    coverSize: 34,
                    radius: 7,
                    gap: 6,
                    totalCount: _latestUpdateSongCount,
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 5,
            runSpacing: 6,
            children: [
              LinkPill(
                label: context.featureText('国服更新对照'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                onTap: () => _open(context, const UnionUpdateComparePage()),
              ),
              LinkPill(
                label: context.featureText('版本对照'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                onTap: () => _open(context, VersionView()),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LinkPill(
                    label: context.featureText('定数分布'),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    onTap: () =>
                        _open(context, const DifficultyDistributionPage()),
                  ),
                  const SizedBox(width: 5),
                  HubMorePill(
                      onTap: () => _showVersionAndCalendarSheet(context)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecognitionRow(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final coverTint =
        AppColors.featureTint('曲绘识别', Theme.of(context).brightness);
    final ocrTint =
        AppColors.featureTint('结算画面识别', Theme.of(context).brightness);
    final ratio = _coverProgressTotal > 0
        ? (_coverProgressCurrent / _coverProgressTotal).clamp(0.0, 1.0)
        : null;
    final coverStatusLabel = _coverIndexBuilding
        ? (ratio != null ? '${(ratio * 100).round()}%' : '…')
        : (_coverIndexReady ? '已就绪' : '需索引');
    final coverStatusColor =
        _coverIndexBuilding ? scheme.primary : const Color(0xFF1B9E4B);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: AppCard(
              padding: const EdgeInsets.all(14),
              onTap: _coverIndexBuilding ? null : _openCoverRecognition,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: coverTint.background,
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall),
                        ),
                        child: Icon(
                          Icons.image_search_outlined,
                          size: 19,
                          color: coverTint.foreground,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppSurfaces.inset(context),
                          borderRadius:
                              BorderRadius.circular(AppDesignTokens.radiusPill),
                        ),
                        child: Text(
                          coverStatusLabel,
                          style: AppTheme.number(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: _coverIndexReady || _coverIndexBuilding
                                ? coverStatusColor
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.featureText('曲绘识别'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (_coverIndexBuilding) ...[
                        Text(
                          _coverProgressTotal > 0
                              ? '正在构建索引 $_coverProgressCurrent/$_coverProgressTotal'
                              : '正在构建曲绘索引…',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SmoothLinearProgressIndicator(
                          allowWavy: true,
                          value: ratio,
                        ),
                      ] else
                        Text(
                          context.featureText('用相机或图片快速找歌'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppDesignTokens.cardGap),
          Expanded(
            child: AppCard(
              padding: const EdgeInsets.all(14),
              onTap: () => _open(context, const ScoreOcrPage()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ocrTint.background,
                          borderRadius: BorderRadius.circular(
                              AppDesignTokens.radiusSmall),
                        ),
                        child: Icon(
                          Icons.document_scanner_outlined,
                          size: 19,
                          color: ocrTint.foreground,
                        ),
                      ),
                      const Spacer(),
                      HubMoreIconButton(
                          onTap: () => _showRecognitionSheet(context)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.featureText('结算画面识别'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        context.featureText('拍摄结算画面，自动识别成绩'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<FavoritesPayload>(
        valueListenable: FavoriteFeaturesNotifier.instance,
        builder: (context, payload, _) => HubPageScaffold(
          title: '曲库',
          subtitle: '搜索乐曲、浏览资料与图像识别',
          icon: Icons.library_music_rounded,
          showHeader: widget.showHeader,
          children: [
            _buildSearchCard(context),
            const SizedBox(height: AppDesignTokens.cardGap),
            _buildCollectionsCard(context),
            const SizedBox(height: AppDesignTokens.cardGap),
            _buildUpdateCalendarCard(context),
            const SizedBox(height: AppDesignTokens.cardGap),
            _buildRecognitionRow(context),
          ],
        ),
      );
}
