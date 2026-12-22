import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/NumberStepper.dart';
import '../../widgets/DifficultyConstantLabel.dart';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/service/Recommend/RandomChartService.dart';
import 'package:my_first_flutter_app/service/RankTable/RankTableService.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/RandomChartRollingResults.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/ProgressUi.dart';
import '../../widgets/RecommendUi.dart';
import '../../utils/AppTheme.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class RandomChartPage extends StatefulWidget {
  final RandomRankCourse? initialRandomCourse;

  const RandomChartPage({super.key, this.initialRandomCourse});

  @override
  State<RandomChartPage> createState() => _RandomChartPageState();
}

class _RandomChartPageState extends State<RandomChartPage> {
  final RandomChartService _service = RandomChartService();

  // 状态变量
  bool _isDrawing = false;
  bool _isRolling = false;
  List<Song> _pendingSongs = const [];
  List<Song> _previewCandidates = const [];
  bool _isApplyingPreset = false;
  int _drawRequest = 0;
  int _presetRequest = 0;
  int _resultRevision = 0;
  String _emptyMessage = appL10n.flowChooseYourFiltersThenDrawSomeSongs;
  List<Song> _drawnSongs = [];
  List<List<Song>> _history = [];

  // 筛选条件
  int _drawCount = RandomChartService.masterPresetCount;
  late final TextEditingController _drawCountController;
  String? _drawCountError;
  final List<DateTime> _historyTimes = [];

  @override
  void dispose() {
    _drawRequest++;
    _presetRequest++;
    _minDsController.dispose();
    _maxDsController.dispose();
    _drawCountController.dispose();
    super.dispose();
  }

  double? _minDs;
  double? _maxDs;
  List<String> _selectedVersions = [];
  List<String> _selectedGenres = [];
  bool _requireMaster = false;
  bool _excludeSixDigitId = false;
  RandomRankCourse? _activeRandomCourse;
  Set<int>? _requiredDifficulties;

  // 版本和流派列表
  List<String> _versionList = [];
  List<String> _genreList = [];
  Future<void>? _filterOptionsLoading;

  // 输入控制器
  final TextEditingController _minDsController = TextEditingController();
  final TextEditingController _maxDsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _drawCountController = TextEditingController(text: '$_drawCount');
    final initialCourse = widget.initialRandomCourse;
    final optionsTask = _loadFilterOptions();
    if (initialCourse != null) {
      optionsTask.then((_) {
        if (!mounted) return;
        _applyRandomCoursePreset(initialCourse);
      });
    }
    RankListService().fetchRandomCourses().then((_) {
      if (mounted) setState(() {});
    });
  }

  void _clearRandomCourse() {
    _activeRandomCourse = null;
    _requiredDifficulties = null;
    _requireMaster = false;
    _excludeSixDigitId = false;
  }

  void _onDrawCountChanged(String raw) {
    final count = int.tryParse(raw);
    setState(() {
      _clearRandomCourse();
      if (count == null) {
        _drawCountError = context.l10n.flowEnterAnIntegerFrom2To100;
      } else if (count < RandomChartService.minimumDrawCount ||
          count > RandomChartService.maximumDrawCount) {
        _drawCountError = context.l10n.flowDrawCountMustBeBetween2And;
      } else {
        _drawCount = count;
        _drawCountError = null;
      }
    });
  }

  void _setDrawCount(int value) {
    final count = value.clamp(RandomChartService.minimumDrawCount,
        RandomChartService.maximumDrawCount);
    _drawCountController.value = TextEditingValue(
      text: '$count',
      selection: TextSelection.collapsed(offset: '$count'.length),
    );
    setState(() {
      _clearRandomCourse();
      _drawCount = count;
      _drawCountError = null;
    });
  }

  // 加载版本和流派列表
  Future<void> _loadFilterOptions() async {
    if (_filterOptionsLoading != null) return _filterOptionsLoading!;
    _filterOptionsLoading = () async {
      try {
        final results = await Future.wait([
          _service.getVersionList(),
          _service.getGenreList(),
        ]);
        if (!mounted) return;
        setState(() {
          _versionList = results[0];
          _genreList = results[1];
        });
      } catch (e) {
        debugPrint('[RandomChartPage] 筛选列表加载失败: $e');
      } finally {
        _filterOptionsLoading = null;
      }
    }();
    return _filterOptionsLoading!;
  }

  Future<void> _applyRandomCoursePreset(RandomRankCourse course) async {
    if (_isDrawing || _isApplyingPreset) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final request = ++_presetRequest;
    setState(() => _isApplyingPreset = true);
    try {
      if (_versionList.isEmpty || _genreList.isEmpty) {
        await _loadFilterOptions();
      }
      if (!mounted || request != _presetRequest) return;
      setState(() {
        _activeRandomCourse = course;
        _requiredDifficulties = course.difficulties.toSet();
        _drawCount = course.trackCount;
        _drawCountController.text = '$_drawCount';
        _drawCountError = null;
        _minDsController.text = course.minLevel.toStringAsFixed(1);
        _maxDsController.text = course.maxLevel.toStringAsFixed(1);
        _requireMaster = course.isMaster;
        _excludeSixDigitId = true;
        _selectedVersions = List.from(_versionList);
        _selectedGenres = _genreList.where((genre) => genre != '宴会场').toList();
      });
    } finally {
      if (mounted && request == _presetRequest) {
        setState(() => _isApplyingPreset = false);
      }
    }
  }

  // 开始时确定本轮结果，轮播期间保持参数锁定，按停后才提交历史。
  Future<void> _drawSongs() async {
    if (_isDrawing || _isApplyingPreset) return;
    if (_drawCountError != null ||
        _drawCount < RandomChartService.minimumDrawCount ||
        _drawCount > RandomChartService.maximumDrawCount) {
      setState(() => _drawCountError = context.l10n.flowDrawCountMustBeBetween2And);
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final request = ++_drawRequest;
    final count = _drawCount;
    final versions = List<String>.from(_selectedVersions);
    final genres = List<String>.from(_selectedGenres);
    final activeRandomCourse = _activeRandomCourse;
    final requiredDifficulties = _requiredDifficulties == null
        ? null
        : Set<int>.from(_requiredDifficulties!);
    var candidates = <Song>[];
    setState(() => _isDrawing = true);
    try {
      _minDs = double.tryParse(_minDsController.text.trim().replaceAll(',', '.'));
      _maxDs = double.tryParse(_maxDsController.text.trim().replaceAll(',', '.'));
      Set<(String songId, int levelIndex)>? allowedCharts;
      List<RandomRankLevelRange>? levelRanges;
      var effectiveExcludeSixDigit = _excludeSixDigitId;
      if (activeRandomCourse != null) {
        effectiveExcludeSixDigit = true;
        final entity =
            await LuoXueSongsManager().getLuoXueSongsEnsuringLockType();
        if (!mounted || request != _drawRequest) return;
        if (entity != null) {
          allowedCharts = RankListService()
              .allowedChartKeys(activeRandomCourse, entity);
        } else {
          // 落雪曲库不可用时明确降级提示，并保留多区间配对规则进行本地筛选。
          levelRanges = activeRandomCourse.levelRanges;
          AppToast.show(
            '未获取到落雪曲库，本次抽歌无法校验并排除锁定/禁用谱面',
            tone: AppToastTone.warning,
          );
        }
      }
      final songs = await _service.randomDrawSongs(
        count: count,
        minDs: allowedCharts != null || levelRanges != null ? null : _minDs,
        maxDs: allowedCharts != null || levelRanges != null ? null : _maxDs,
        versions: versions.isEmpty ? null : versions,
        genres: genres.isEmpty ? null : genres,
        requireMaster:
            allowedCharts != null || levelRanges != null ? false : _requireMaster,
        excludeSixDigitId: effectiveExcludeSixDigit,
        requiredDifficulties:
            allowedCharts != null || levelRanges != null ? null : requiredDifficulties,
        levelRanges: levelRanges,
        allowedCharts: allowedCharts,
        onPreviewCandidates: (value) => candidates = value,
      );
      if (!mounted ||
          request != _drawRequest ||
          ModalRoute.of(context)?.isCurrent != true) return;
      setState(() {
        _pendingSongs = songs;
        _previewCandidates = List<Song>.of(candidates)..shuffle();
        _isRolling = songs.isNotEmpty;
        _resultRevision++;
        if (songs.isEmpty) {
          _drawnSongs = const [];
          _emptyMessage = context.l10n.flowNoMatchingSongsAdjustTheFilters;
        }
      });
    } catch (error) {
      if (mounted && request == _drawRequest) {
        AppToast.show(context.l10n.flowDrawFailedP0((error).toString()), tone: AppToastTone.error);
      }
    } finally {
      if (mounted && request == _drawRequest && !_isRolling) {
        setState(() => _isDrawing = false);
      }
    }
  }

  void _stopDraw() {
    if (!_isRolling) return;
    setState(() {
      _isRolling = false;
      _isDrawing = false;
      _drawnSongs = _pendingSongs;
      _pendingSongs = const [];
      _previewCandidates = const [];
      _resultRevision++;
      _history.insert(0, _drawnSongs);
      _historyTimes.insert(0, DateTime.now());
      if (_history.length > 5) {
        _history = _history.take(5).toList();
        _historyTimes.removeRange(5, _historyTimes.length);
      }
    });
  }

  // 删除历史记录
  void _deleteHistory(int index) {
    setState(() {
      _history.removeAt(index);
      _historyTimes.removeAt(index);
    });
  }

  // 显示版本选择对话框
  void _showVersionSelector() {
    if (_isDrawing || _isApplyingPreset) return;
    FocusManager.instance.primaryFocus?.unfocus();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        List<String> tempSelected = List.from(_selectedVersions);

        return AppAlertDialog(
          title: Text(context.l10n.flowSelectVersion),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Container(
                width: double.maxFinite,
                height: 300,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // 全选/全不选按钮
                      Row(
                        children: [
                          Checkbox(
                            value: tempSelected.length == _versionList.length,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  tempSelected = List.from(_versionList);
                                } else {
                                  tempSelected.clear();
                                }
                              });
                            },
                          ),
                          Text(context.l10n.flowSelectAll),
                        ],
                      ),
                      Divider(),
                      // 版本列表
                      Column(
                        children: _versionList.map((version) {
                          return CheckboxListTile(
                            title: Text(StringUtil.formatVersion2(version)),
                            value: tempSelected.contains(version),
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  tempSelected.add(version);
                                } else {
                                  tempSelected.remove(version);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(context.l10n.featureCancel),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _clearRandomCourse();
                  _selectedVersions = tempSelected;
                });
                Navigator.of(context).pop();
              },
              child: Text(context.l10n.featureOK),
            ),
          ],
        );
      },
    );
  }

  // 显示类型选择对话框
  void _showGenreSelector() {
    if (_isDrawing || _isApplyingPreset) return;
    FocusManager.instance.primaryFocus?.unfocus();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        List<String> tempSelected = List.from(_selectedGenres);

        return AppAlertDialog(
          title: Text(context.l10n.flowChooseCategory),
          content: StatefulBuilder(
            builder: (context, setState) {
              return Container(
                width: double.maxFinite,
                height: 300,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      // 全选/全不选按钮
                      Row(
                        children: [
                          Checkbox(
                            value: tempSelected.length == _genreList.length,
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  tempSelected = List.from(_genreList);
                                } else {
                                  tempSelected.clear();
                                }
                              });
                            },
                          ),
                          Text(context.l10n.flowSelectAll),
                        ],
                      ),
                      Divider(),
                      // 类型列表
                      Column(
                        children: _genreList.map((genre) {
                          return CheckboxListTile(
                            title: Text(genre),
                            value: tempSelected.contains(genre),
                            onChanged: (value) {
                              setState(() {
                                if (value == true) {
                                  tempSelected.add(genre);
                                } else {
                                  tempSelected.remove(genre);
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: Text(context.l10n.featureCancel),
            ),
            TextButton(
              onPressed: () {
                setState(() {
                  _clearRandomCourse();
                  _selectedGenres = tempSelected;
                });
                Navigator.of(context).pop();
              },
              child: Text(context.l10n.featureOK),
            ),
          ],
        );
      },
    );
  }

  Widget _songCard(Song song) {
    final scheme = Theme.of(context).colorScheme;
    return AppCard(
      radius: AppDesignTokens.radiusMedium,
      padding: const EdgeInsets.all(10),
      onTap: _isDrawing
          ? null
          : () {
              FocusManager.instance.primaryFocus?.unfocus();
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          SongInfoPage(songId: song.id)));
            },
      child: Row(children: [
        ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: CoverUtil.buildCoverWidgetWithContext(context, song.id, 72)),
        const SizedBox(width: 12),
        Expanded(
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
              Row(children: [
                SongTypeBadge(songId: song.id, type: song.type),
                const SizedBox(width: 6),
                Expanded(
                  child: MarqueeText(
                    text: song.title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ]),
              const SizedBox(height: 3),
              MarqueeText(
                text: song.basicInfo.artist.isEmpty
                    ? context.l10n.flowUnknownArtist
                    : song.basicInfo.artist,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (var index = 0; index < song.ds.length; index++)
                      Padding(
                        padding: EdgeInsets.only(
                            right: index == song.ds.length - 1 ? 0 : 6),
                        child: DifficultyConstantLabel(
                            constant: song.ds[index],
                            difficultyIndex: index,
                            utage: song.id.length >= 6 ||
                                song.type == ChartDifficulty.utageLabel),
                      ),
                  ],
                ),
              ),
            ])),
      ]),
    );
  }

  // 曲绘加载使用CoverPathUtil工具类

  Widget _dsField(TextEditingController controller, String hint, bool busy) {
    return TextField(
      enabled: !busy,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontSize: 14),
      decoration: recommendInputDecoration(context, hint: hint),
      onChanged: (_) {
        if (_activeRandomCourse != null ||
            _requiredDifficulties != null ||
            _requireMaster ||
            _excludeSixDigitId) {
          setState(_clearRandomCourse);
        }
      },
    );
  }

  Widget _buildRandomCoursePresetRow({
    required String label,
    required int difficultyIndex,
    required List<RandomRankCourse> courses,
    required bool busy,
  }) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final accent = AppColors.difficultyForegroundByIndex(
      difficultyIndex,
      brightness: brightness,
    );
    return Row(
      children: [
        SizedBox(
          width: 62,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: accent,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Row(
            children: [
              for (var i = 0; i < courses.length; i++) ...[
                if (i > 0) const SizedBox(width: 5),
                Expanded(
                  child: _buildRandomCourseButton(
                    courses[i],
                    accent: accent,
                    selected: _activeRandomCourse?.id == courses[i].id,
                    busy: busy,
                    fallbackBorder: scheme.outlineVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRandomCourseButton(
    RandomRankCourse course, {
    required Color accent,
    required bool selected,
    required bool busy,
    required Color fallbackBorder,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.16)
          : AppSurfaces.inset(context),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        side: BorderSide(
          color: selected ? accent : fallbackBorder.withValues(alpha: 0.55),
          width: selected ? 1.2 : 0.8,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        onTap: busy ? null : () => _applyRandomCoursePreset(course),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              course.tierShortLabel,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? accent : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveRandomCourseHint(RandomRankCourse course) {
    final brightness = Theme.of(context).brightness;
    final scheme = Theme.of(context).colorScheme;
    final accent = AppColors.difficultyForegroundByIndex(
      course.isExpert ? ChartDifficulty.expert : ChartDifficulty.master,
      brightness: brightness,
    );
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(10, 6, 4, 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        border: Border.all(color: accent.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_outlined, size: 15, color: accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${course.name} · ${context.l10n.flowConstantRangeP0(course.levelRangeText)} · HP ${course.initialHp} · ${context.l10n.flowAutoExcludeLockedCharts}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
            ),
          ),
          IconButton(
            tooltip: context.l10n.featureCancel,
            visualDensity: VisualDensity.compact,
            iconSize: 16,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            onPressed: _isDrawing ? null : () => setState(_clearRandomCourse),
            icon: Icon(Icons.close_rounded, color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final busy = _isDrawing || _isApplyingPreset;
    // 淡出中的旧列表也继续使用自己的快照，避免新结果更少时越界。
    final drawnSongs = _drawnSongs;
    final reduceMotion = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);

    return BackgroundPageScaffold(
      title: context.l10n.featureRandomSongs,
      resizeToAvoidBottomInset: false, // 解决输入法挤压背景的问题
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(AppDesignTokens.gutter, 8,
            AppDesignTokens.gutter, AppDesignTokens.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 筛选条件区域
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 抽取数量
                  Row(
                    children: [
                      Text(
                        context.l10n.flowNumberToDraw,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const Spacer(),
                      Theme(
                        data: theme.copyWith(
                          inputDecorationTheme:
                              theme.inputDecorationTheme.copyWith(
                            filled: true,
                            fillColor: AppSurfaces.inset(context),
                          ),
                        ),
                        child: NumberStepper(
                            value: _drawCount,
                            suffix: context.l10n.flowSongs3,
                            controller: _drawCountController,
                            errorText: _drawCountError,
                            onTextChanged: _onDrawCountChanged,
                            minimum: RandomChartService.minimumDrawCount,
                            maximum: RandomChartService.maximumDrawCount,
                            onChanged: busy ? null : _setDrawCount),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // 版本 / 类型筛选
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                             ProgressFieldLabel(context.l10n.flowVersionFilter),
                            ProgressPickerField(
                              value: _selectedVersions.isEmpty
                                  ? context.l10n.flowAllVersions
                                  : context.l10n.flowP0VersionsSelected(
                                      _selectedVersions.length.toString()),
                              onTap: () {
                                if (!busy) _showVersionSelector();
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                             ProgressFieldLabel(context.l10n.flowTypeFilter),
                            ProgressPickerField(
                              value: _selectedGenres.isEmpty
                                  ? context.l10n.flowAllTypes
                                  : context.l10n.flowP0TypesSelected(
                                      _selectedGenres.length.toString()),
                              onTap: () {
                                if (!busy) _showGenreSelector();
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 定数范围
                   ProgressFieldLabel(context.l10n.flowConstantRange),
                  Row(
                    children: [
                      Expanded(child: _dsField(_minDsController, context.l10n.flowMinimum, busy)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text('~',
                            style: TextStyle(color: scheme.onSurfaceVariant)),
                      ),
                      Expanded(child: _dsField(_maxDsController, context.l10n.flowMaximum, busy)),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // 随机段位认定快捷预设（对齐落雪 8 档）
                  Builder(builder: (context) {
                    final randomCourses = RankListService().getRandomCourses();
                    final expertCourses =
                        randomCourses.where((c) => c.isExpert).toList();
                    final masterCourses =
                        randomCourses.where((c) => c.isMaster).toList();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        ProgressFieldLabel(
                          context.l10n.flowRandomDanCertification,
                        ),
                        if (expertCourses.isNotEmpty)
                          _buildRandomCoursePresetRow(
                            label: 'EXPERT',
                            difficultyIndex: ChartDifficulty.expert,
                            courses: expertCourses,
                            busy: busy,
                          ),
                        if (expertCourses.isNotEmpty && masterCourses.isNotEmpty)
                          const SizedBox(height: 6),
                        if (masterCourses.isNotEmpty)
                          _buildRandomCoursePresetRow(
                            label: 'MASTER',
                            difficultyIndex: ChartDifficulty.master,
                            courses: masterCourses,
                            busy: busy,
                          ),
                        if (_activeRandomCourse != null)
                          _buildActiveRandomCourseHint(_activeRandomCourse!),
                      ],
                    );
                  }),
                  const SizedBox(height: 14),

                  // 抽奖按钮
                  FilledButton(
                    onPressed: _isRolling
                        ? _stopDraw
                        : busy || _drawCountError != null
                            ? null
                            : _drawSongs,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      textStyle: AppTheme.font(
                          fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    child: _isDrawing && !_isRolling
                        ? Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ExpressiveLoadingIndicator(size: 18, color: scheme.onSurfaceVariant),
                              const SizedBox(width: 8),
                               Text(context.l10n.flowPreparing),
                            ],
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_isRolling
                                  ? Icons.stop_rounded
                                  : Icons.casino_outlined),
                              const SizedBox(width: 8),
                              Text(_isRolling ? context.l10n.flowStop : context.l10n.flowStartDrawing),
                            ],
                          ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // 歌曲抽取区域
            AppSectionHeader(
              title: context.l10n.flowDrawResults,
              trailing: !_isRolling && drawnSongs.isNotEmpty
                  ? Text(
                      context.l10n.flowP0SongsDrawn((drawnSongs.length).toString()),
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant),
                    )
                  : null,
            ),
            AnimatedSwitcher(
              reverseDuration: Duration.zero,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 280),
              child: _isRolling
                  ? RandomChartRollingResults(
                      key: ValueKey(_resultRevision),
                      count: _pendingSongs.length,
                      candidates: _previewCandidates,
                    )
                  : drawnSongs.isEmpty
                      ? AppCard(
                          key: ValueKey(_resultRevision),
                          child: EmptyState(message: _emptyMessage),
                        )
                      : Column(
                          key: ValueKey(_resultRevision),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < drawnSongs.length; i++)
                              EntranceAnimation(
                                index: i,
                                duration: const Duration(milliseconds: 300),
                                offset: const Offset(0, 8),
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _songCard(drawnSongs[i]),
                                ),
                              ),
                          ],
                        ),
            ),

            const SizedBox(height: 20),

            // 历史记录区域
             AppSectionHeader(title: context.l10n.flowDrawHistory),
            if (_history.isEmpty)
              AppCard(
                child: Text(
                  context.l10n.flowNoHistoryYet2,
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
                ),
              )
            else
              for (var index = 0; index < _history.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    radius: AppDesignTokens.radiusMedium,
                    padding: const EdgeInsets.fromLTRB(12, 4, 4, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _historyTimes[index]
                                    .toString()
                                    .substring(0, 16),
                                style: AppTheme.number(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: context.l10n.flowDeleteThisRecord,
                              onPressed: () => _deleteHistory(index),
                              icon: const Icon(Icons.delete_outline),
                              iconSize: 18,
                              visualDensity: VisualDensity.compact,
                            ),
                          ],
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GridView.count(
                            padding: EdgeInsets.zero,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            // 宽屏加倍列数，曲绘保持手机上的大小。
                            crossAxisCount:
                                MediaQuery.sizeOf(context).width > 600 ? 10 : 5,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6,
                            children: _history[index].map((song) {
                              return GestureDetector(
                                onTap: _isDrawing
                                    ? null
                                    : () {
                                        FocusManager.instance.primaryFocus
                                            ?.unfocus();
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) => SongInfoPage(
                                              songId: song.id.toString(),
                                            ),
                                          ),
                                        );
                                      },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusSmall),
                                  child: CoverUtil.buildCoverWidgetWithContext(
                                      context, song.id, 64),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
