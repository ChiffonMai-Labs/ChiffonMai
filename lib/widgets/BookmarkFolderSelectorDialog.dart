import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../entity/Favorite/FavoriteFolder.dart';
import '../l10n/AppMessages.dart';
import '../l10n/LocalizationsExtension.dart';
import '../service/Favorite/FavoriteFolderService.dart';
import '../utils/AppDesignTokens.dart';
import '../utils/AppTheme.dart';
import '../utils/ChartDifficulty.dart';
import '../utils/CoverUtil.dart';
import 'AppDialogs.dart';
import 'AppToast.dart';
import 'AppUi.dart';
import 'ExpressiveLoadingIndicator.dart';
import 'MarqueeText.dart';
import 'NoRipple.dart';

/// 弹出收藏夹选择对话框：支持单谱面（歌曲详情）或多难度切换（乐曲查询滑动操作）。
Future<void> showBookmarkFolderSelectorDialog(
  BuildContext context, {
  required FavoriteChart chart,
  List<FavoriteChart>? availableCharts,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => BookmarkFolderSelectorDialog(
      chart: chart,
      availableCharts: availableCharts,
    ),
  );
}

/// 收藏夹选择对话框：选择要将谱面加入哪些收藏夹。
class BookmarkFolderSelectorDialog extends StatefulWidget {
  final FavoriteChart chart;
  final List<FavoriteChart>? availableCharts;

  const BookmarkFolderSelectorDialog({
    super.key,
    required this.chart,
    this.availableCharts,
  });

  @override
  State<BookmarkFolderSelectorDialog> createState() =>
      _BookmarkFolderSelectorDialogState();
}

class _BookmarkFolderSelectorDialogState
    extends State<BookmarkFolderSelectorDialog> {
  final FavoriteFolderService _service = FavoriteFolderService();
  List<FavoriteFolder> _folders = [];
  final Map<String, bool> _pendingSelections = {};
  int _loadRequest = 0;
  bool _creatingFolder = false;
  bool _isLoading = true;
  late FavoriteChart _selectedChart = widget.chart;

  @override
  void initState() {
    super.initState();
    _service.revision.addListener(_loadData);
    _loadData();
  }

  @override
  void dispose() {
    _service.revision.removeListener(_loadData);
    super.dispose();
  }

  Future<void> _loadData() async {
    final request = ++_loadRequest;
    try {
      final folders = await _service.getFolders();
      if (!mounted || request != _loadRequest) return;
      setState(() {
        _folders = folders;
        _isLoading = false;
      });
    } catch (error) {
      debugPrint('加载收藏夹失败: $error');
      if (!mounted || request != _loadRequest) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _setFolderSelected(FavoriteFolder folder, bool selected) async {
    final targetChart = _selectedChart;
    final pendingKey = '${folder.id}|${targetChart.uniqueKey}';
    setState(() => _pendingSelections[pendingKey] = selected);
    try {
      if (selected) {
        await _service.addChartToFolder(folder.id, targetChart);
      } else {
        await _service.removeChartFromFolder(folder.id, targetChart.uniqueKey);
      }
    } catch (error) {
      debugPrint('更新谱面收藏失败: $error');
      AppToast.show(appL10n.flowSaveFailedP0(appL10n.featureFavoriteFolders),
          tone: AppToastTone.error);
    } finally {
      if (mounted) {
        setState(() => _pendingSelections.remove(pendingKey));
        await _loadData();
      }
    }
  }

  /// 创建新收藏夹
  Future<void> _createNewFolder() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => const _BookmarkFolderNameDialog(),
    );
    if (!mounted || name == null || name.isEmpty) return;
    setState(() => _creatingFolder = true);
    try {
      await _service.createFolder(name, initialChart: _selectedChart);
      if (mounted) {
        AppToast.show(context.l10n.flowCreatedP0AndAddedThisChart(name),
            tone: AppToastTone.success);
      }
    } catch (error) {
      debugPrint('创建谱面收藏夹失败: $error');
      AppToast.show(appL10n.flowSaveFailedP0(appL10n.featureFavoriteFolders),
          tone: AppToastTone.error);
    } finally {
      if (mounted) setState(() => _creatingFolder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final screenWidth = MediaQuery.of(context).size.width;
    final chart = _selectedChart;
    final options = widget.availableCharts;
    final showDifficultyPicker = options != null && options.length > 1;
    final isUtage = ChartDifficulty.isUtageSong(chart.songId, type: chart.songType);
    final levelName = ChartDifficulty.labelOf(
      chart.levelIndex,
      isUtage: isUtage,
    );

    return AppAlertDialog(
      scrollable: true,
      title: Text(context.l10n.flowAddToAFavoritesFolder),
      contentPadding: EdgeInsets.zero,
      content: SizedBox(
        width: screenWidth * 0.9,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 曲绘、单行歌名与谱面徽章
            Container(
              margin: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AppDesignTokens.radiusSmall),
                    child: CoverUtil.buildCoverWidget(chart.songId, 60),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MarqueeText(
                          text: chart.songTitle,
                          style: AppTheme.font(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: scheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SongTypeBadge(
                              songId: chart.songId,
                              type: chart.songType,
                            ),
                            ChartDifficultyBadge(
                              levelIndex: chart.levelIndex,
                              songId: chart.songId,
                              label: '$levelName ${chart.ds.toStringAsFixed(1)}',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // 从乐曲查询等无指定难度入口进入时，允许就地切换要收藏的难度。
            if (showDifficultyPicker)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final option in options)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: NoRipple(
                            child: ChoiceChip(
                              label: Text(
                                '${ChartDifficulty.labelOf(option.levelIndex, isUtage: ChartDifficulty.isUtageSong(option.songId, type: option.songType))} ${option.ds.toStringAsFixed(1)}',
                                style: AppTheme.number(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              visualDensity: VisualDensity.compact,
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              selected:
                                  option.uniqueKey == _selectedChart.uniqueKey,
                              onSelected: (selected) {
                                if (!selected ||
                                    option.uniqueKey ==
                                        _selectedChart.uniqueKey) {
                                  return;
                                }
                                setState(() => _selectedChart = option);
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),

            // 收藏夹列表
            _isLoading
                ? const Padding(
                    padding: EdgeInsets.all(24),
                    child: ExpressiveLoadingIndicator.contained(size: 48),
                  )
                : _folders.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(Icons.favorite_border,
                                size: 48,
                                color: AppColors.greyHint(brightness)),
                            const SizedBox(height: 8),
                            Text(
                              context.l10n.flowNoFavoritesFoldersYet,
                              style: TextStyle(
                                  fontSize: 14, color: scheme.onSurfaceVariant),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              context.l10n.flowCreateAFavoritesFolderFirst,
                              style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.greyHint(brightness)),
                            ),
                          ],
                        ),
                      )
                    : ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: screenWidth * 0.9,
                        ),
                        child: ListView(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 4,
                          ),
                          children: _folders.map((folder) {
                            final pendingKey =
                                '${folder.id}|${chart.uniqueKey}';
                            final pending = _pendingSelections[pendingKey];
                            final isSelected =
                                pending ?? folder.charts.contains(chart);
                            return CheckboxListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              title: Text(
                                folder.name,
                                style: const TextStyle(fontSize: 14),
                              ),
                              subtitle: Text(
                                context.l10n.flowP0Charts(
                                    (folder.charts.length).toString()),
                                style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant),
                              ),
                              value: isSelected,
                              dense: true,
                              onChanged: pending != null
                                  ? null
                                  : (checked) =>
                                      _setFolderSelected(folder, checked == true),
                            );
                          }).toList(),
                        ),
                      ),
          ],
        ),
      ),
      actions: [
        TextButton.icon(
          icon: const Icon(Icons.add, size: 18),
          label: Text(context.l10n.flowNewFavoritesFolder),
          onPressed: _isLoading || _creatingFolder ? null : _createNewFolder,
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.featureDone),
        ),
      ],
    );
  }
}

class _BookmarkFolderNameDialog extends StatefulWidget {
  const _BookmarkFolderNameDialog();

  @override
  State<_BookmarkFolderNameDialog> createState() =>
      _BookmarkFolderNameDialogState();
}

class _BookmarkFolderNameDialogState extends State<_BookmarkFolderNameDialog> {
  final TextEditingController _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _validate(String value) {
    final error =
        value.trim().isEmpty ? context.l10n.flowFolderNameCannotBeEmpty : null;
    if (error != _error) setState(() => _error = error);
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isEmpty) {
      setState(() => _error = context.l10n.flowFolderNameCannotBeEmpty);
      return;
    }
    Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return AppAlertDialog(
      title: Text(context.l10n.flowNewFavoritesFolder),
      content: TextField(
        controller: _controller,
        autofocus: true,
        onChanged: _validate,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: context.l10n.flowEnterAFolderName,
          errorText: _error,
        ),
        inputFormatters: [LengthLimitingTextInputFormatter(30)],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.l10n.featureCancel),
        ),
        TextButton(onPressed: _submit, child: Text(context.l10n.flowCreate)),
      ],
    );
  }
}
