import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/service/Attendance/NextPlayQueueStore.dart';
import 'package:my_first_flutter_app/service/RankTable/RankTableService.dart';
import 'package:my_first_flutter_app/service/Recommend/RandomChartService.dart';
import 'package:my_first_flutter_app/utils/AppDesignTokens.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';

import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../widgets/EmptyState.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/NumberStepper.dart';
import '../../widgets/RandomChartRollingResults.dart';
import '../../widgets/RecommendUi.dart';

enum _RandomDrawMode { free, dan }

class RandomChartPage extends StatefulWidget {
  final RandomRankCourse? initialRandomCourse;

  const RandomChartPage({super.key, this.initialRandomCourse});

  @override
  State<RandomChartPage> createState() => _RandomChartPageState();
}

class _RandomChartPageState extends State<RandomChartPage> {
  final RandomChartService _service = RandomChartService();
  final NextPlayQueueStore _queueStore = NextPlayQueueStore.instance;

  late _RandomDrawMode _mode;
  bool _isDrawing = false;
  bool _isRolling = false;
  bool _isBatchQueueing = false;
  final Set<String> _togglingSongIds = {};
  List<Song> _pendingSongs = const [];
  List<Song> _previewCandidates = const [];
  bool _isApplyingPreset = false;
  int _drawRequest = 0;
  int _presetRequest = 0;
  int _resultRevision = 0;
  String _emptyMessage = appL10n.flowChooseYourFiltersThenDrawSomeSongs;
  List<Song> _drawnSongs = [];
  List<List<Song>> _history = [];
  final List<DateTime> _historyTimes = [];

  // 自由抽歌筛选条件（与随机段位参数完全解耦，避免隐藏约束串扰）
  int _drawCount = RandomChartService.masterPresetCount;
  late final TextEditingController _drawCountController;
  String? _drawCountError;
  double? _minDs;
  double? _maxDs;
  List<String> _selectedVersions = [];
  List<String> _selectedGenres = [];
  final TextEditingController _minDsController = TextEditingController();
  final TextEditingController _maxDsController = TextEditingController();

  // 随机段位选择状态
  RandomRankCourse? _selectedRandomCourse;

  // 版本和流派列表
  List<String> _versionList = [];
  List<String> _genreList = [];
  Future<void>? _filterOptionsLoading;

  @override
  void initState() {
    super.initState();
    _drawCountController = TextEditingController(text: '$_drawCount');
    final initialCourse = widget.initialRandomCourse;
    _mode = initialCourse != null ? _RandomDrawMode.dan : _RandomDrawMode.free;
    _selectedRandomCourse = initialCourse;

    _queueStore.ensureLoaded();
    _queueStore.addListener(_onQueueChanged);

    _loadFilterOptions();
    RankListService().fetchRandomCourses().then((_) {
      if (!mounted) return;
      setState(() {
        if (_mode == _RandomDrawMode.dan && _selectedRandomCourse == null) {
          _selectedRandomCourse = _pickDefaultRandomCourse();
        }
      });
    });
  }

  @override
  void dispose() {
    _drawRequest++;
    _presetRequest++;
    _queueStore.removeListener(_onQueueChanged);
    _minDsController.dispose();
    _maxDsController.dispose();
    _drawCountController.dispose();
    super.dispose();
  }

  void _onQueueChanged() {
    if (mounted) setState(() {});
  }

  RandomRankCourse? _pickDefaultRandomCourse() {
    final courses = RankListService().getRandomCourses();
    if (courses.isEmpty) return null;
    for (final course in courses) {
      if (course.isMaster) return course;
    }
    return courses.first;
  }

  void _switchMode(_RandomDrawMode nextMode) {
    final busy = _isDrawing || _isApplyingPreset;
    if (busy || nextMode == _mode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mode = nextMode;
      if (nextMode == _RandomDrawMode.dan && _selectedRandomCourse == null) {
        _selectedRandomCourse = _pickDefaultRandomCourse();
      }
    });
  }

  void _onDrawCountChanged(String raw) {
    final count = int.tryParse(raw);
    setState(() {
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
    final count = value.clamp(
      RandomChartService.minimumDrawCount,
      RandomChartService.maximumDrawCount,
    );
    _drawCountController.value = TextEditingValue(
      text: '$count',
      selection: TextSelection.collapsed(offset: '$count'.length),
    );
    setState(() {
      _drawCount = count;
      _drawCountError = null;
    });
  }

  void _resetFreeFilters() {
    if (_isDrawing || _isApplyingPreset) return;
    FocusManager.instance.primaryFocus?.unfocus();
    const defaultCount = RandomChartService.masterPresetCount;
    _drawCountController.value = TextEditingValue(
      text: '$defaultCount',
      selection: const TextSelection.collapsed(offset: 1),
    );
    _minDsController.clear();
    _maxDsController.clear();
    setState(() {
      _drawCount = defaultCount;
      _drawCountError = null;
      _minDs = null;
      _maxDs = null;
      _selectedVersions = [];
      _selectedGenres = [];
    });
  }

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

  Future<void> _selectRandomCourse(RandomRankCourse course) async {
    if (_isDrawing || _isApplyingPreset) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final request = ++_presetRequest;
    setState(() {
      _isApplyingPreset = true;
      _selectedRandomCourse = course;
    });
    try {
      if (_versionList.isEmpty || _genreList.isEmpty) {
        await _loadFilterOptions();
      }
      if (!mounted || request != _presetRequest) return;
      setState(() {
        _selectedRandomCourse = course;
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
    final activeRandomCourse =
        _mode == _RandomDrawMode.dan ? _selectedRandomCourse : null;

    if (activeRandomCourse == null) {
      if (_drawCountError != null ||
          _drawCount < RandomChartService.minimumDrawCount ||
          _drawCount > RandomChartService.maximumDrawCount) {
        setState(
          () => _drawCountError = context.l10n.flowDrawCountMustBeBetween2And,
        );
        return;
      }
    }

    FocusManager.instance.primaryFocus?.unfocus();
    final request = ++_drawRequest;
    final mode = _mode;
    bool isCurrentDraw() =>
        mounted &&
        request == _drawRequest &&
        mode == _mode &&
        (mode != _RandomDrawMode.dan || activeRandomCourse == _selectedRandomCourse);

    setState(() => _isDrawing = true);
    try {
      if (activeRandomCourse != null &&
          (_versionList.isEmpty || _genreList.isEmpty)) {
        await _loadFilterOptions();
        if (!isCurrentDraw()) return;
      }
      final count = activeRandomCourse?.trackCount ?? _drawCount;
      final versions = activeRandomCourse != null
          ? List<String>.from(_versionList)
          : List<String>.from(_selectedVersions);
      final genres = activeRandomCourse != null
          ? _genreList.where((genre) => genre != '宴会场').toList()
          : List<String>.from(_selectedGenres);
      var candidates = <Song>[];
      _minDs = activeRandomCourse == null
          ? double.tryParse(_minDsController.text.trim().replaceAll(',', '.'))
          : null;
      _maxDs = activeRandomCourse == null
          ? double.tryParse(_maxDsController.text.trim().replaceAll(',', '.'))
          : null;
      Set<(String songId, int levelIndex)>? allowedCharts;
      List<RandomRankLevelRange>? levelRanges;
      final effectiveExcludeSixDigit = activeRandomCourse != null;
      if (activeRandomCourse != null) {
        final entity =
            await LuoXueSongsManager().getLuoXueSongsEnsuringLockType();
        if (!isCurrentDraw()) return;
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
        requireMaster: false,
        excludeSixDigitId: effectiveExcludeSixDigit,
        requiredDifficulties: null,
        levelRanges: levelRanges,
        allowedCharts: allowedCharts,
        onPreviewCandidates: (value) => candidates = value,
      );
      if (!mounted ||
          !isCurrentDraw() ||
          ModalRoute.of(context)?.isCurrent != true) {
        return;
      }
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
      if (mounted && isCurrentDraw()) {
        AppToast.show(
          context.l10n.flowDrawFailedP0(error.toString()),
          tone: AppToastTone.error,
        );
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

  void _deleteHistory(int index) {
    setState(() {
      _history.removeAt(index);
      _historyTimes.removeAt(index);
    });
  }

  bool _isSongQueued(String songId) => _queueStore.containsSong(songId);

  Future<void> _toggleSongQueue(Song song) async {
    final songId = song.id;
    if (_isDrawing || _isBatchQueueing || _togglingSongIds.contains(songId)) {
      return;
    }
    final l10n = context.l10n;
    setState(() => _togglingSongIds.add(songId));
    try {
      if (_isSongQueued(songId)) {
        final removed = await _queueStore.removeBySongIds([songId]);
        if (!mounted) return;
        if (removed > 0) {
          AppToast.show(l10n.nextPlayRemovedFromQueue, tone: AppToastTone.info);
        }
      } else {
        await _queueStore.add(
          songId: songId,
          title: song.basicInfo.title,
          artist: song.basicInfo.artist,
          type: song.type,
          difficultyIndices: const [],
          count: 1,
        );
        if (!mounted) return;
        AppToast.show(l10n.flowAddedToPlayNext, tone: AppToastTone.success);
      }
    } catch (_) {
      if (!mounted) return;
      AppToast.show(
        l10n.flowSaveFailedP0(song.basicInfo.title),
        tone: AppToastTone.error,
      );
    } finally {
      if (mounted) {
        setState(() => _togglingSongIds.remove(songId));
      }
    }
  }

  Future<void> _toggleAllDrawnQueue() async {
    if (_drawnSongs.isEmpty || _isBatchQueueing || _togglingSongIds.isNotEmpty) {
      return;
    }
    final pending = [
      for (final song in _drawnSongs)
        if (!_isSongQueued(song.id)) song,
    ];
    final l10n = context.l10n;
    setState(() => _isBatchQueueing = true);
    try {
      if (pending.isEmpty) {
        final removed = await _queueStore.removeBySongIds([
          for (final song in _drawnSongs) song.id,
        ]);
        if (!mounted) return;
        if (removed > 0) {
          AppToast.show(
            l10n.nextPlayBatchRemoved(removed.toString()),
            tone: AppToastTone.info,
          );
        }
      } else {
        final added = await _queueStore.addMissingSongs([
          for (final song in pending)
            (
              songId: song.id,
              title: song.basicInfo.title,
              artist: song.basicInfo.artist,
              type: song.type,
              difficultyIndices: const <int>[],
            ),
        ]);
        if (!mounted || added == 0) return;
        AppToast.show(
          l10n.dailyRecommendBatchAdded(added.toString()),
          tone: AppToastTone.success,
        );
      }
    } catch (_) {
      if (!mounted) return;
      final fallbackTitle = pending.isNotEmpty
          ? pending.first.basicInfo.title
          : _drawnSongs.first.basicInfo.title;
      AppToast.show(
        l10n.flowSaveFailedP0(fallbackTitle),
        tone: AppToastTone.error,
      );
    } finally {
      if (mounted) {
        setState(() => _isBatchQueueing = false);
      }
    }
  }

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
              return SizedBox(
                width: double.maxFinite,
                height: 300,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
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
                      const Divider(),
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
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.featureCancel),
            ),
            TextButton(
              onPressed: () {
                setState(() {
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
              return SizedBox(
                width: double.maxFinite,
                height: 300,
                child: SingleChildScrollView(
                  child: Column(
                    children: [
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
                      const Divider(),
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
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.l10n.featureCancel),
            ),
            TextButton(
              onPressed: () {
                setState(() {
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

  Widget _songCard(Song song, int index) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final isUtage =
        song.id.length >= 6 || song.type == ChartDifficulty.utageLabel;
    final validConstants = <num>[
      for (final value in song.ds)
        if (value > 0) value,
    ];
    final queued = _isSongQueued(song.id);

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
                  builder: (_) => SongInfoPage(songId: song.id),
                ),
              );
            },
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            child: CoverUtil.buildCoverWidgetWithContext(context, song.id, 68),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    RecommendIndexBadge(index: index),
                    const SizedBox(width: 5),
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
                  ],
                ),
                const SizedBox(height: 3),
                MarqueeText(
                  text: song.basicInfo.artist.isEmpty
                      ? l10n.flowUnknownArtist
                      : song.basicInfo.artist,
                  style: TextStyle(
                    fontSize: 12,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (validConstants.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  ChartConstantBadges(
                    constants: validConstants,
                    isUtage: isUtage,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          RecommendQueueButton(
            queued: queued,
            tooltip: queued
                ? l10n.nextPlayRemoveFromQueue
                : l10n.flowAddToPlayNext,
            onTap: _isDrawing ||
                    _isBatchQueueing ||
                    _togglingSongIds.contains(song.id)
                ? null
                : () => _toggleSongQueue(song),
          ),
        ],
      ),
    );
  }

  Widget _dsField(TextEditingController controller, String label, bool busy) {
    return TextField(
      enabled: !busy,
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontSize: 14),
      decoration: recommendInputDecoration(context, hint: label),
    );
  }

  Widget _buildFreeModePanel(BuildContext context, bool busy) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    final hasCustomFilter = _selectedVersions.isNotEmpty ||
        _selectedGenres.isNotEmpty ||
        _minDsController.text.isNotEmpty ||
        _maxDsController.text.isNotEmpty ||
        _drawCount != RandomChartService.masterPresetCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 抽取数量
        Row(
          children: [
            Text(
              l10n.flowNumberToDraw,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
            const Spacer(),
            Theme(
              data: theme.copyWith(
                inputDecorationTheme: theme.inputDecorationTheme.copyWith(
                  filled: true,
                  fillColor: AppSurfaces.inset(context),
                ),
              ),
              child: NumberStepper(
                value: _drawCount,
                suffix: l10n.flowSongs3,
                controller: _drawCountController,
                errorText: _drawCountError,
                onTextChanged: _onDrawCountChanged,
                minimum: RandomChartService.minimumDrawCount,
                maximum: RandomChartService.maximumDrawCount,
                onChanged: busy ? null : _setDrawCount,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 紧凑单行定数范围（保持稳定输入树）
        Row(
          children: [
            Expanded(
              child: _dsField(
                _minDsController,
                l10n.flowMinimumConstant,
                busy,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                '—',
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: _dsField(
                _maxDsController,
                l10n.flowMaximumConstant,
                busy,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 横向筛选胶囊 + 无箭头轻量重置按钮
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterPill(
                label: l10n.flowVersion,
                value: _selectedVersions.isEmpty
                    ? null
                    : _selectedVersions.length.toString(),
                onTap: busy ? null : _showVersionSelector,
              ),
              const SizedBox(width: 8),
              FilterPill(
                label: l10n.flowGenre,
                value: _selectedGenres.isEmpty
                    ? null
                    : _selectedGenres.length.toString(),
                onTap: busy ? null : _showGenreSelector,
              ),
              const SizedBox(width: 8),
              Semantics(
                button: true,
                enabled: !busy && hasCustomFilter,
                label: l10n.flowReset,
                onTap: busy ? null : _resetFreeFilters,
                excludeSemantics: true,
                child: PressScale(
                  scale: 0.95,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: busy ? null : _resetFreeFilters,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppSurfaces.track(context),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.restart_alt_rounded,
                            size: 15,
                            color: hasCustomFilter && !busy
                                ? scheme.onSurfaceVariant
                                : scheme.onSurface.withValues(alpha: 0.38),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            l10n.flowReset,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: hasCustomFilter && !busy
                                  ? scheme.onSurfaceVariant
                                  : scheme.onSurface.withValues(alpha: 0.38),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRandomCoursePresetRow({
    required String label,
    required int difficultyIndex,
    required List<RandomRankCourse> courses,
    required bool busy,
  }) {
    final brightness = Theme.of(context).brightness;
    final badge = AppColors.difficultyBadge(difficultyIndex, brightness);
    return Row(
      children: [
        SizedBox(
          width: 64,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
            decoration: BoxDecoration(
              color: badge.background,
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: badge.foreground,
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
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: _buildRandomCourseButton(
                    courses[i],
                    accent: badge.foreground,
                    bgAccent: badge.background,
                    selected: _selectedRandomCourse?.id == courses[i].id,
                    busy: busy,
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
    required Color bgAccent,
    required bool selected,
    required bool busy,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      enabled: !busy,
      selected: selected,
      label: course.name,
      onTap: busy ? null : () => _selectRandomCourse(course),
      excludeSemantics: true,
      child: PressScale(
        scale: 0.95,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: busy ? null : () => _selectRandomCourse(course),
          child: AnimatedContainer(
            duration: AppDesignTokens.motion(
              context,
              AppDesignTokens.fastMotion,
            ),
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? bgAccent : AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: 0.85)
                    : scheme.outlineVariant.withValues(alpha: 0.45),
                width: selected ? 1.2 : 0.8,
              ),
            ),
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
      ),
    );
  }

  Widget _buildDanModePanel(BuildContext context, bool busy) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = context.l10n;
    final randomCourses = RankListService().getRandomCourses();
    final expertCourses = randomCourses.where((c) => c.isExpert).toList();
    final masterCourses = randomCourses.where((c) => c.isMaster).toList();
    final course = _selectedRandomCourse ?? _pickDefaultRandomCourse();
    final accent = course == null
        ? scheme.primary
        : AppColors.difficultyBadge(
            course.isExpert ? ChartDifficulty.expert : ChartDifficulty.master,
            brightness,
          ).foreground;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (expertCourses.isNotEmpty)
          _buildRandomCoursePresetRow(
            label: 'EXPERT',
            difficultyIndex: ChartDifficulty.expert,
            courses: expertCourses,
            busy: busy,
          ),
        if (expertCourses.isNotEmpty && masterCourses.isNotEmpty)
          const SizedBox(height: 8),
        if (masterCourses.isNotEmpty)
          _buildRandomCoursePresetRow(
            label: 'MASTER',
            difficultyIndex: ChartDifficulty.master,
            courses: masterCourses,
            busy: busy,
          ),
        if (course != null) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.verified_outlined, size: 15, color: accent),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        course.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.randomDanRuleMeta(
                    course.levelRangeText,
                    course.initialHp.toString(),
                    course.trackCount.toString(),
                  ),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${l10n.randomDanExcludeHint} · ${l10n.flowRandomCourseSourceLabel}',
                  style: TextStyle(
                    fontSize: 11,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPrimaryActionButton(BuildContext context, bool busy) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final isDan = _mode == _RandomDrawMode.dan;
    final canStart = isDan
        ? _selectedRandomCourse != null ||
            RankListService().getRandomCourses().isNotEmpty
        : _drawCountError == null;

    return FilledButton(
      onPressed: _isRolling
          ? _stopDraw
          : busy || !canStart
              ? null
              : _drawSongs,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        backgroundColor: _isRolling ? scheme.error : scheme.primary,
        foregroundColor: _isRolling ? scheme.onError : scheme.onPrimary,
        textStyle: AppTheme.font(fontSize: 15, fontWeight: FontWeight.w700),
      ),
      child: _isDrawing && !_isRolling
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ExpressiveLoadingIndicator(
                  size: 18,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Text(l10n.flowPreparing),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  _isRolling
                      ? Icons.stop_rounded
                      : isDan
                          ? Icons.workspace_premium_outlined
                          : Icons.casino_outlined,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  _isRolling
                      ? l10n.randomStopReveal
                      : isDan
                          ? l10n.randomStartDrawDan
                          : l10n.randomStartDrawSongs,
                ),
              ],
            ),
    );
  }

  Widget _buildQueueAllPill(BuildContext context, List<Song> drawnSongs) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final allQueued =
        drawnSongs.isNotEmpty && drawnSongs.every((s) => _isSongQueued(s.id));

    return Semantics(
      button: true,
      enabled: !_isBatchQueueing,
      label: allQueued ? l10n.dailyRecommendAllQueued : l10n.randomQueueAllShort,
      onTap: _isBatchQueueing ? null : _toggleAllDrawnQueue,
      excludeSemantics: true,
      child: PressScale(
        scale: 0.95,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _isBatchQueueing ? null : _toggleAllDrawnQueue,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: allQueued
                  ? scheme.primaryContainer
                  : AppSurfaces.card(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusPill),
              border: Border.all(
                color: allQueued
                    ? scheme.primary.withValues(alpha: 0.35)
                    : scheme.outlineVariant.withValues(alpha: 0.55),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  allQueued
                      ? Icons.playlist_add_check_rounded
                      : Icons.playlist_add_rounded,
                  size: 15,
                  color: allQueued ? scheme.primary : scheme.onSurface,
                ),
                const SizedBox(width: 4),
                Text(
                  allQueued
                      ? l10n.dailyRecommendAllQueued
                      : l10n.randomQueueAllShort,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: allQueued ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHistorySection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    if (_history.isEmpty) {
      return AppCard(
        radius: AppDesignTokens.radiusMedium,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Text(
          l10n.flowNoHistoryYet2,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
        ),
      );
    }
    final latestTime = _historyTimes.first.toString().substring(0, 16);
    return CollapsibleCard(
      title: l10n.flowDrawHistory,
      subtitle: l10n.randomHistoryCollapsedSummary(
        _history.length.toString(),
        latestTime,
      ),
      initiallyExpanded: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < _history.length; index++) ...[
              if (index > 0)
                Divider(
                  height: 16,
                  color: scheme.outlineVariant.withValues(alpha: 0.45),
                ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _historyTimes[index].toString().substring(0, 16),
                      style: AppTheme.number(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.flowDeleteThisRecord,
                    onPressed: () => _deleteHistory(index),
                    icon: const Icon(Icons.delete_outline),
                    iconSize: 18,
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              GridView.count(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount:
                    MediaQuery.sizeOf(context).width > 600 ? 10 : 5,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
                children: _history[index].map((song) {
                  return GestureDetector(
                    onTap: _isDrawing
                        ? null
                        : () {
                            FocusManager.instance.primaryFocus?.unfocus();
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
                        AppDesignTokens.radiusSmall,
                      ),
                      child: CoverUtil.buildCoverWidgetWithContext(
                        context,
                        song.id,
                        64,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final busy = _isDrawing || _isApplyingPreset;
    // 淡出中的旧列表也继续使用自己的快照，避免新结果更少时越界。
    final drawnSongs = _drawnSongs;

    return BackgroundPageScaffold(
      title: l10n.featureRandomSongs,
      resizeToAvoidBottomInset: false,
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppDesignTokens.gutter,
          6,
          AppDesignTokens.gutter,
          AppDesignTokens.gutter,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 顶部模式切换 + 筛选控制卡
            AppCard(
              radius: AppDesignTokens.radiusLarge,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  IgnorePointer(
                    ignoring: busy,
                    child: Opacity(
                      opacity: busy ? 0.65 : 1,
                      child: SegmentedTabs(
                        height: 42,
                        items: [
                          SegmentedTabItem(l10n.randomModeFree),
                          SegmentedTabItem(l10n.flowRandomDan),
                        ],
                        selectedIndex:
                            _mode == _RandomDrawMode.free ? 0 : 1,
                        onChanged: (index) => _switchMode(
                          index == 0
                              ? _RandomDrawMode.free
                              : _RandomDrawMode.dan,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  AnimatedSize(
                    duration: AppDesignTokens.motion(
                      context,
                      AppDesignTokens.fastMotion,
                    ),
                    curve: Curves.easeOut,
                    alignment: Alignment.topCenter,
                    child: _mode == _RandomDrawMode.free
                        ? _buildFreeModePanel(context, busy)
                        : _buildDanModePanel(context, busy),
                  ),
                  const SizedBox(height: 12),
                  _buildPrimaryActionButton(context, busy),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // 抽取结果区
            AppSectionHeader(
              title: l10n.flowDrawResults,
              trailing: !_isRolling && drawnSongs.isNotEmpty
                  ? _buildQueueAllPill(context, drawnSongs)
                  : null,
            ),
            AnimatedSwitcher(
              reverseDuration: Duration.zero,
              duration: AppDesignTokens.motion(
                context,
                const Duration(milliseconds: 280),
              ),
              child: _isRolling
                  ? RandomChartRollingResults(
                      key: ValueKey(_resultRevision),
                      count: _pendingSongs.length,
                      candidates: _previewCandidates,
                    )
                  : drawnSongs.isEmpty
                      ? AppCard(
                          key: ValueKey(_resultRevision),
                          radius: AppDesignTokens.radiusMedium,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          child: EmptyState(message: _emptyMessage),
                        )
                      : Column(
                          key: ValueKey(_resultRevision),
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < drawnSongs.length; i++)
                              EntranceAnimation(
                                index: i,
                                duration: const Duration(milliseconds: 280),
                                offset: const Offset(0, 8),
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: _songCard(drawnSongs[i], i),
                                ),
                              ),
                          ],
                        ),
            ),

            const SizedBox(height: 16),

            // 历史记录（默认折叠）
            _buildHistorySection(context),
          ],
        ),
      ),
    );
  }
}
