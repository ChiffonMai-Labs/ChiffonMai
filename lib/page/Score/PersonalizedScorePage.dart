import 'package:shared_preferences/shared_preferences.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../widgets/AppSwitch.dart';
import 'package:my_first_flutter_app/utils/CharterCatalog.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:my_first_flutter_app/service/Score/PersonalizedScoreService.dart';
import 'package:my_first_flutter_app/service/Score/PersonalizedScoreConvertToImgService.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/constant/VersionListConstant.dart';
import 'package:my_first_flutter_app/utils/ExportQualitySelector.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import 'package:my_first_flutter_app/widgets/SearchPickerDialog.dart';
import 'package:my_first_flutter_app/widgets/BackgroundPageScaffold.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppUi.dart';
import '../../widgets/ProgressUi.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/Best50Ui.dart'
    show ChartTagSelection, ChartTagSource, showChartTagSelectionDialog;
import 'package:my_first_flutter_app/service/System/BackgroundExportService.dart';
import 'package:my_first_flutter_app/widgets/AppToast.dart';

class PersonalizedScorePage extends StatefulWidget {
  const PersonalizedScorePage({super.key});

  @override
  State<PersonalizedScorePage> createState() => _PersonalizedScorePageState();
}

class _PersonalizedScorePageState extends State<PersonalizedScorePage> {
  final PersonalizedScoreService _service = PersonalizedScoreService();

  // 选择状态
  List<String> _levelOptions = [];
  List<String> _titleTypeOptions = [];
  List<int> _difficultyOptions = [];

  // 缓存的全量等级选项（用于对话框）
  List<String> _allLevelOptionsCache = [];

  // 种类模式：'level' 等级模式, 'charter' 谱师模式
  String _mode = 'level';

  // 谱师相关
  Map<String, int>? _charterCounts;
  String? _selectedCharter;

  // 版本相关
  String? _selectedVersion;

  // 曲师相关
  Map<String, int>? _artistCounts;
  String? _selectedArtist;

  // 流派相关
  Map<String, int>? _genreCounts;
  String? _selectedGenre;

  // 谱面标签相关
  int? _selectedTagId;
  ChartTagSource? _selectedTagSource;
  String? _selectedTagName;

  String? _selectedLevel;
  String? _selectedTitleType;
  int? _selectedDifficulty;

  bool _isLoading = true;
  bool _optionsRestored = false;

  // 缓存的歌曲完成状态数据
  List<Map<String, dynamic>>? _cachedSongsWithStatus;
  bool _isSongsLoading = false;
  int _songLoadGeneration = 0;

  // 统计区显示的数字：加载中保留上一次的，新结果到了再滚动过去。
  ({int total, int completed, double average}) _summary =
      (total: 0, completed: 0, average: 0.0);

  bool get _loadingSongs => _isLoading || _isSongsLoading;

  // 只有没有旧列表可留时才显示骨架屏，否则旧列表留到新结果到达。
  bool get _showSkeleton =>
      _isLoading ||
      (_isSongsLoading && _cachedSongsWithStatus?.isNotEmpty != true);

  // 显示模式：true 为列表模式，false 为仅曲绘模式
  bool _showListMode = true;

  // 分割线显示模式：true 使用等级显示（如 14, 14+），false 显示定数（如 14.0, 14.5）
  bool _useLevelDisplay = true;

  // 过滤模式：'all' 全部, 'completed' 已完成, 'uncompleted' 未完成
  String _filterMode = 'all';

  // 尺寸参数
  late double _textSizeM;
  late double _scaleFactor;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  // 初始化数据
  Future<void> _initData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      _titleTypeOptions = _service.getTitleTypeOptions();
      _difficultyOptions = _service.getDifficultyOptions();

      // 获取保存的用户选项
      final savedOptions = await _service.getSavedOptions();
      if (!mounted) return;

      // 设置保存的选项，如果有效则使用，否则使用默认值
      if (_titleTypeOptions.isNotEmpty) {
        final savedTitleType = savedOptions['titleType'] as String;
        _selectedTitleType = _titleTypeOptions.contains(savedTitleType) &&
                savedTitleType.isNotEmpty
            ? savedTitleType
            : _titleTypeOptions[0];
      }
      if (_difficultyOptions.isNotEmpty) {
        final savedDifficulty = savedOptions['difficulty'] as int;
        _selectedDifficulty =
            _difficultyOptions.contains(savedDifficulty) ? savedDifficulty : -1;
      }

      // 获取全量等级选项并缓存
      _allLevelOptionsCache = await _service.getAllLevelOptions();
      if (!mounted) return;

      // 获取谱师列表
      _charterCounts = await _service.getCharterCounts(
        previous: savedOptions['charter'] as String,
      );
      if (!mounted) return;

      // 获取曲师列表
      _artistCounts = await _service.getArtistCounts();
      if (!mounted) return;

      // 更新等级选项
      await _updateLevelOptions();
      if (!mounted) return;
      // 设置保存的等级选项
      if (_levelOptions.isNotEmpty) {
        final savedLevel = savedOptions['level'] as String;
        _selectedLevel =
            _levelOptions.contains(savedLevel) && savedLevel.isNotEmpty
                ? savedLevel
                : _levelOptions[0];
      }

      // 设置保存的模式
      final savedMode = savedOptions['mode'] as String;
      _mode = [
        'level',
        'charter',
        'version',
        'artist',
        'genre',
        'tag',
      ].contains(savedMode)
          ? savedMode
          : 'level';

      // 设置保存的谱师（如果谱师存在）
      final savedCharter = CharterCatalog.current.restore(savedOptions['charter'] as String);
      if (savedCharter.isNotEmpty &&
          _charterCounts != null &&
          _charterCounts!.containsKey(savedCharter)) {
        _selectedCharter = savedCharter;
      } else if (_charterCounts != null && _charterCounts!.isNotEmpty) {
        _selectedCharter = _charterCounts!.keys.first;
      }

      // 设置保存的版本
      final savedVersion = savedOptions['version'] as String;
      if (savedVersion.isNotEmpty &&
          VersionListConstant.standardVersions.contains(savedVersion)) {
        _selectedVersion = savedVersion;
      } else if (VersionListConstant.standardVersions.isNotEmpty) {
        _selectedVersion = VersionListConstant.standardVersions.first;
      }

      // 设置保存的曲师
      final savedArtist = savedOptions['artist'] as String;
      if (savedArtist.isNotEmpty &&
          _artistCounts != null &&
          _artistCounts!.containsKey(savedArtist)) {
        _selectedArtist = savedArtist;
      } else if (_artistCounts != null && _artistCounts!.isNotEmpty) {
        _selectedArtist = _artistCounts!.keys.first;
      }

      // 获取流派列表
      _genreCounts = await _service.getGenreCounts();
      if (!mounted) return;

      // 设置保存的流派
      final savedGenre = savedOptions['genre'] as String;
      if (savedGenre.isNotEmpty &&
          _genreCounts != null &&
          _genreCounts!.containsKey(savedGenre)) {
        _selectedGenre = savedGenre;
      } else if (_genreCounts != null && _genreCounts!.isNotEmpty) {
        _selectedGenre = _genreCounts!.keys.first;
      }

      // 恢复保存的谱面标签
      _selectedTagId = savedOptions['tagId'] as int?;
      final savedTagSource = savedOptions['tagSource'] as String;
      _selectedTagSource = switch (savedTagSource) {
        'dxrating' => ChartTagSource.dxrating,
        'custom' => ChartTagSource.custom,
        'awmc' => ChartTagSource.awmc,
        _ => _selectedTagId != null ? ChartTagSource.awmc : null,
      };
      final savedTagName = savedOptions['tagName'] as String;
      _selectedTagName = savedTagName.isNotEmpty ? savedTagName : null;

      // 设置保存的显示模式
      _showListMode = savedOptions['showListMode'] as bool;
      _useLevelDisplay = savedOptions['useLevelDisplay'] as bool;

      // 全部选项恢复完成后才允许写盘，防止快速离页把默认值覆盖回已保存偏好。
      _optionsRestored = true;

      // 加载歌曲完成状态数据
      await _loadSongsWithStatus();
    } catch (e) {
      debugPrint('初始化数据时出错: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// 持久化保存当前所有选项到 SharedPreferences
  void _saveOptions() {
    if (!_optionsRestored) return;
    _service.saveSelectedOptions(
      level: _selectedLevel,
      titleType: _selectedTitleType,
      difficulty: _selectedDifficulty,
      showListMode: _showListMode,
      useLevelDisplay: _useLevelDisplay,
      mode: _mode,
      charter: _selectedCharter == null
          ? null
          : CharterCatalog.current.savedKey(_selectedCharter!),
      version: _selectedVersion,
      artist: _selectedArtist,
      genre: _selectedGenre,
      tagId: _selectedTagId,
      tagSource: _selectedTagSource?.name,
      tagName: _selectedTagName,
    );
  }

  @override
  void dispose() {
    _saveOptions();
    super.dispose();
  }

  // 更新等级选项
  Future<void> _updateLevelOptions() async {
    if (_selectedDifficulty == null) {
      return;
    }

    List<String> newLevelOptions;

    // ALL模式下使用全量等级选项
    if (_selectedDifficulty == -1) {
      newLevelOptions = _allLevelOptionsCache;
    } else {
      newLevelOptions = await _service.getLevelOptions(_selectedDifficulty!);
    }

    if (!mounted) return;
    setState(() {
      _levelOptions = newLevelOptions;
    });
  }

  // 加载歌曲完成状态（带缓存）
  Future<void> _loadSongsWithStatus() async {
    if (_selectedTitleType == null || _selectedDifficulty == null) {
      // 没有可查询的条件时不能把上一次的列表留在屏幕上。
      if (mounted) {
        setState(() {
          _cachedSongsWithStatus = null;
          _isSongsLoading = false;
        });
      }
      return;
    }

    final generation = ++_songLoadGeneration;
    var applied = false;
    setState(() {
      _isSongsLoading = true;
    });

    try {
      // 清除记录缓存，确保每次变更筛选条件都重新加载最新游玩数据
      _service.clearRecordsCache();

      List<Map<String, dynamic>> result;

      if (_mode == 'level') {
        if (_selectedLevel == null) return;
        result = await _service.getSongsByLevel(
          _selectedLevel!,
          _selectedTitleType!,
          _selectedDifficulty!,
        );
      } else if (_mode == 'version') {
        if (_selectedVersion == null) return;
        result = await _service.getSongsByVersion(
          _selectedVersion!,
          _selectedTitleType!,
          _selectedDifficulty!,
        );
      } else if (_mode == 'artist') {
        if (_selectedArtist == null) return;
        result = await _service.getSongsByArtist(
          _selectedArtist!,
          _selectedTitleType!,
          _selectedDifficulty!,
        );
      } else if (_mode == 'genre') {
        if (_selectedGenre == null) return;
        result = await _service.getSongsByGenre(
          _selectedGenre!,
          _selectedTitleType!,
          _selectedDifficulty!,
        );
      } else if (_mode == 'tag') {
        if (_selectedTagId == null || _selectedTagSource == null) return;
        result = await _service.getSongsByTag(
          tagId: _selectedTagId!,
          source: _selectedTagSource!,
          titleType: _selectedTitleType!,
          difficulty: _selectedDifficulty!,
        );
      } else {
        // 谱师模式
        if (_selectedCharter == null) return;
        result = await _service.getSongsByCharter(
          _selectedCharter!,
          _selectedTitleType!,
          _selectedDifficulty!,
        );
      }

      if (!mounted || generation != _songLoadGeneration) return;
      applied = true;
      setState(() {
        _cachedSongsWithStatus = result;
      });
    } catch (e) {
      if (!mounted || generation != _songLoadGeneration) return;
      setState(() {
        _cachedSongsWithStatus = null;
      });
    } finally {
      if (mounted && generation == _songLoadGeneration) {
        setState(() {
          // 当前模式缺少选项时没有结果可换，同样不留旧列表。
          if (!applied) _cachedSongsWithStatus = null;
          _isSongsLoading = false;
        });
      }
    }
  }

  // 获取难度显示名称
  String _getDifficultyName(int difficulty) {
    return _service.getDifficultyName(difficulty);
  }

  // 根据定数获取等级显示（精确到0.1）
  String _getDsLevelDisplay(double ds) {
    return ds.toStringAsFixed(1);
  }

  // 根据定数计算等级显示（x或x+）
  String _getLevelDisplay(double ds) {
    if (ds >= 15.0) {
      return '15';
    }
    int integerPart = ds.floor();
    double decimalPart = ds - integerPart;
    if (decimalPart <= 0.5) {
      return '$integerPart';
    } else {
      return '${integerPart}+';
    }
  }

  @override
  Widget build(BuildContext context) {
    // 初始化尺寸参数
    final screenWidth = phoneLayoutWidth(context);
    _scaleFactor = screenWidth / 375.0;
    _textSizeM = 12.0 * _scaleFactor;

    return BackgroundPageScaffold(
      title: context.l10n.featureCustomScoreLookup,
      resizeToAvoidBottomInset: false,
      contentPadding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
                AppDesignTokens.gutter, 8, AppDesignTokens.gutter, 0),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 选择区域
                  _buildSelectionSection(),

                  const SizedBox(height: 10),

                  // 导出为图片按钮
                  FilledButton.tonalIcon(
                    icon: const Icon(Icons.image_outlined, size: 18),
                    label: Text(context.l10n.flowExportAsImage),
                    onPressed: () async {
                      debugPrint(
                          '=== PERSONALIZED SCORE EXPORT BUTTON CLICKED ===');
                      try {
                        await _exportToImage();
                      } catch (e) {
                        debugPrint('Error in export: $e');
                      }
                    },
                  ),

                  const SizedBox(height: AppDesignTokens.cardGap),
                ],
              ),
            ),
          ),

          // 曲绘和完成情况显示区域
          if (_loadingSongs || _cachedSongsWithStatus?.isNotEmpty == true)
            _boxSliver(_buildSummarySection()),
          ProgressSliverFade(
            // 新结果到达时换 Key，按原来的方式进场。
            key: _showSkeleton
                ? const ValueKey('loading')
                : ObjectKey(_cachedSongsWithStatus),
            sliver: SliverMainAxisGroup(slivers: _buildSongSlivers()),
          ),
          const SliverToBoxAdapter(
              child: SizedBox(height: AppDesignTokens.gutter)),
        ],
      ),
    );
  }

  Widget _boxSliver(Widget child) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: AppDesignTokens.gutter),
        sliver: SliverToBoxAdapter(child: child),
      );

  // 构建选择区域
  Widget _buildSelectionSection() {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 选择种类
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProgressFieldLabel(context.l10n.flowCategory),
                    ProgressPickerField(
                      value: _mode == 'level'
                          ? context.l10n.flowLevel
                          : _mode == 'charter'
                              ? context.l10n.flowCharter
                              : _mode == 'version'
                                  ? context.l10n.flowVersion
                                  : _mode == 'genre'
                                      ? context.l10n.flowGenre
                                      : _mode == 'tag'
                                          ? context.l10n.flowChartTag
                                          : context.l10n.flowArtist,
                      onTap: () => _showModeDialog(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // 选择等级/谱师/版本/曲师/流派/谱面标签
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ProgressFieldLabel(
                      _mode == 'level'
                          ? context.l10n.flowLevel
                          : _mode == 'charter'
                              ? context.l10n.flowCharter
                              : _mode == 'version'
                                  ? context.l10n.flowVersion
                                  : _mode == 'genre'
                                      ? context.l10n.flowGenre
                                      : _mode == 'tag'
                                          ? context.l10n.flowChartTag
                                          : context.l10n.flowArtist,
                    ),
                    ProgressPickerField(
                      value: _mode == 'level'
                          ? (_selectedLevel != null
                              ? 'Lv.${_selectedLevel}'
                              : context.l10n.flowSelectALevel)
                          : _mode == 'charter'
                              ? (_selectedCharter != null
                                  ? _selectedCharter!
                                  : context.l10n.flowChooseACharter)
                              : _mode == 'version'
                                  ? (_selectedVersion != null
                                      ? StringUtil.formatVersion2(
                                          _selectedVersion!)
                                      : context.l10n.flowSelectAVersion)
                                  : _mode == 'genre'
                                      ? (_selectedGenre != null
                                          ? _selectedGenre!
                                          : context.l10n.flowSelectAGenre)
                                      : _mode == 'tag'
                                          ? (_selectedTagName ??
                                              context.l10n.flowSelectTag)
                                          : (_selectedArtist != null
                                              ? _selectedArtist!
                                              : context
                                                  .l10n.flowChooseAnArtist),
                      onTap: () {
                        if (_mode == 'level') {
                          _showLevelDialog();
                        } else if (_mode == 'charter') {
                          _showCharterDialog();
                        } else if (_mode == 'version') {
                          _showVersionDialog();
                        } else if (_mode == 'genre') {
                          _showGenreDialog();
                        } else if (_mode == 'tag') {
                          _showTagDialog();
                        } else {
                          _showArtistDialog();
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 选择称号类型
          ProgressFieldLabel(context.l10n.flowTitleType),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _titleTypeOptions.map((type) {
              return ProgressTitlePill(
                label: type,
                selected: _selectedTitleType == type,
                onTap: () async {
                  if (_selectedTitleType == type) return;
                  setState(() {
                    _selectedTitleType = type;
                    _isSongsLoading = true;
                  });
                  await _loadSongsWithStatus();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // 选择难度
          ProgressFieldLabel(context.l10n.flowDifficulty),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _difficultyOptions.map((diff) {
              return ProgressDifficultyPill(
                difficulty: diff,
                label: _getDifficultyName(diff),
                selected: _selectedDifficulty == diff,
                onTap: () async {
                  if (_selectedDifficulty == diff) return;
                  setState(() {
                    _selectedDifficulty = diff;
                    _isSongsLoading = true;
                  });
                  await _updateLevelOptions();
                  // 更新选中的等级
                  if (_levelOptions.contains(_selectedLevel)) {
                    // 保持当前选中
                  } else if (_levelOptions.isNotEmpty) {
                    setState(() {
                      _selectedLevel =
                          _levelOptions.isNotEmpty ? _levelOptions[0] : null;
                    });
                  }
                  await _loadSongsWithStatus();
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 显示模式选择对话框
  void _showModeDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AppAlertDialog(
          title: Center(child: Text(context.l10n.flowSelectCategory)),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          content: Container(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: Center(child: Text(context.l10n.flowLevel)),
                  selected: _mode == 'level',
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _mode = 'level';
                      _isSongsLoading = true;
                    });
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                ),
                ListTile(
                  title: Center(child: Text(context.l10n.flowCharter)),
                  selected: _mode == 'charter',
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _mode = 'charter';
                      _isSongsLoading = true;
                    });
                    if (_selectedCharter == null &&
                        _charterCounts != null &&
                        _charterCounts!.isNotEmpty) {
                      setState(() {
                        _selectedCharter = _charterCounts!.keys.first;
                      });
                    }
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                ),
                ListTile(
                  title: Center(child: Text(context.l10n.flowVersion)),
                  selected: _mode == 'version',
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _mode = 'version';
                      _isSongsLoading = true;
                    });
                    if (_selectedVersion == null &&
                        VersionListConstant.standardVersions.isNotEmpty) {
                      setState(() {
                        _selectedVersion =
                            VersionListConstant.standardVersions.first;
                      });
                    }
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                ),
                ListTile(
                  title: Center(child: Text(context.l10n.flowArtist)),
                  selected: _mode == 'artist',
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _mode = 'artist';
                      _isSongsLoading = true;
                    });
                    if (_selectedArtist == null &&
                        _artistCounts != null &&
                        _artistCounts!.isNotEmpty) {
                      setState(() {
                        _selectedArtist = _artistCounts!.keys.first;
                      });
                    }
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                ),
                ListTile(
                  title: Center(child: Text(context.l10n.flowGenre)),
                  selected: _mode == 'genre',
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _mode = 'genre';
                      _isSongsLoading = true;
                    });
                    if (_selectedGenre == null &&
                        _genreCounts != null &&
                        _genreCounts!.isNotEmpty) {
                      setState(() {
                        _selectedGenre = _genreCounts!.keys.first;
                      });
                    }
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                ),
                ListTile(
                  title: Center(child: Text(context.l10n.flowChartTag)),
                  selected: _mode == 'tag',
                  onTap: () async {
                    Navigator.of(context).pop();
                    if (_selectedTagId == null || _selectedTagSource == null) {
                      // 首次切换到标签模式：先弹框选择，用户确认后才提交模式和落盘。
                      await _showTagDialog(commitTagMode: true);
                    } else {
                      setState(() {
                        _mode = 'tag';
                        _isSongsLoading = true;
                      });
                      _saveOptions();
                      await _loadSongsWithStatus();
                    }
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // 显示谱面标签选择对话框（AWMC / DXRating 双区）
  Future<void> _showTagDialog({bool commitTagMode = false}) async {
    final ChartTagSelection? picked = await showChartTagSelectionDialog(
      context,
      selectedTagId: _selectedTagId,
      selectedSource: _selectedTagSource,
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (commitTagMode) _mode = 'tag';
      _selectedTagId = picked.id;
      _selectedTagSource = picked.source;
      _selectedTagName = switch (picked.source) {
        ChartTagSource.custom => context.l10n.customTagMarked(picked.rawName),
        ChartTagSource.dxrating => '${picked.rawName} (DXRating)',
        ChartTagSource.awmc => picked.rawName,
      };
      _isSongsLoading = true;
    });
    _saveOptions();
    await _loadSongsWithStatus();
  }

  // 显示谱师选择对话框
  Future<void> _showCharterDialog() async {
    if (_charterCounts == null || _charterCounts!.isEmpty) {
      showAppNoticeDialog(context,
          title: context.l10n.featureNotice,
          message: context.l10n.flowNoChartDesignerDataFound);
      return;
    }

    // 按出现次数排序
    List<MapEntry<String, int>> sortedCharters = _charterCounts!.entries
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // 搜索框的 controller 由弹窗自己释放（见 SearchPickerDialog 的说明）：
    // 在这里 `.whenComplete(dispose)` 会在 pop 那一刻就释放，把弹窗的退场动画炸掉。
    final picked = await showSearchPickerDialog(
      context,
      title: context.l10n.flowSelectCharter,
      hintText: context.l10n.flowSearchCharters,
      emptyText: context.l10n.flowNoMatchingChartDesigners2,
      entries: sortedCharters,
      isCharter: true,
      countSuffix: context.l10n.detailChartBpm,
      selected: _selectedCharter,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedCharter = picked;
      _isSongsLoading = true;
    });
    _saveOptions();
    await _loadSongsWithStatus();
  }

  // 显示版本选择对话框
  void _showVersionDialog() {
    final versions = VersionListConstant.versionOrderList;

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AppAlertDialog(
          title: Center(child: Text(context.l10n.flowSelectVersion)),
          content: SingleChildScrollView(
            child: ListBody(
              children: versions.map((version) {
                return ListTile(
                  title:
                      Center(child: Text(StringUtil.formatVersion2(version))),
                  selected: _selectedVersion == version,
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _selectedVersion = version;
                      _isSongsLoading = true;
                    });
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              child: Text(context.l10n.featureCancel),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  // 显示曲师选择对话框
  Future<void> _showArtistDialog() async {
    if (_artistCounts == null || _artistCounts!.isEmpty) {
      showAppNoticeDialog(context,
          title: context.l10n.featureNotice,
          message: context.l10n.flowNoComposerDataFound);
      return;
    }

    // 按出现次数排序
    List<MapEntry<String, int>> sortedArtists = _artistCounts!.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // 搜索框的 controller 由弹窗自己释放（见 SearchPickerDialog 的说明）：
    // 在这里 `.whenComplete(dispose)` 会在 pop 那一刻就释放，把弹窗的退场动画炸掉。
    final picked = await showSearchPickerDialog(
      context,
      title: context.l10n.flowSelectArtist,
      hintText: context.l10n.flowSearchArtists,
      emptyText: context.l10n.flowNoMatchingComposers,
      entries: sortedArtists,
      countSuffix: context.l10n.flowSongs2,
      selected: _selectedArtist,
      isArtist: true,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedArtist = picked;
      _isSongsLoading = true;
    });
    _saveOptions();
    await _loadSongsWithStatus();
  }

  // 显示流派选择对话框
  void _showGenreDialog() {
    if (_genreCounts == null || _genreCounts!.isEmpty) {
      showAppNoticeDialog(context,
          title: context.l10n.featureNotice,
          message: context.l10n.flowNoGenreDataFound);
      return;
    }

    // 按出现次数排序
    List<MapEntry<String, int>> sortedGenres = _genreCounts!.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AppAlertDialog(
          title: Center(child: Text(context.l10n.flowSelectGenre)),
          content: SingleChildScrollView(
            child: ListBody(
              children: sortedGenres.map((entry) {
                return ListTile(
                  title: Center(
                      child: Text(context.l10n.flowP0P1Songs2(
                          (entry.key).toString(), (entry.value).toString()))),
                  selected: _selectedGenre == entry.key,
                  onTap: () async {
                    Navigator.of(context).pop();
                    setState(() {
                      _selectedGenre = entry.key;
                      _isSongsLoading = true;
                    });
                    _saveOptions();
                    await _loadSongsWithStatus();
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              child: Text(context.l10n.featureCancel),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  // 显示等级选择对话框（使用缓存的全量等级选项）
  void _showLevelDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AppAlertDialog(
          title: Center(child: Text(context.l10n.flowSelectLevel)),
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          content: Container(
            width: double.maxFinite,
            child: GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                mainAxisSpacing: 12,
                crossAxisSpacing: 8,
                childAspectRatio: 1.5,
              ),
              itemCount: _allLevelOptionsCache.length,
              itemBuilder: (context, index) {
                final level = _allLevelOptionsCache[index];
                return Container(
                  alignment: Alignment.center,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _selectedLevel == level
                          ? Theme.of(context).colorScheme.primary
                          : AppSurfaces.inset(context),
                      alignment: Alignment.center,
                      padding: EdgeInsets.all(4),
                      minimumSize: Size(50, 40),
                    ),
                    onPressed: () async {
                      Navigator.of(context).pop();
                      setState(() {
                        _selectedLevel = level;
                        _isSongsLoading = true;
                      });
                      _saveOptions();
                      // 更新等级选项（确保当前选中的等级在选项列表中）
                      await _updateLevelOptions();
                      await _loadSongsWithStatus();
                    },
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Lv.$level',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: _selectedLevel == level
                              ? Colors.white
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  // 构建歌曲列表区域
  /// 按定数分组，组按定数降序。
  List<ProgressSongGroup> _groupSongs(List<Map<String, dynamic>> songs) {
    final grouped = <String, List<Map<String, dynamic>>>{};
    for (final item in songs) {
      final song = item['song'] as Song;
      final diffIndex = item['difficulty'] as int;
      String dsKey = context.l10n.flowUnknown;
      if (song.ds != null && song.ds.length > diffIndex) {
        dsKey = _useLevelDisplay
            ? _getLevelDisplay(song.ds[diffIndex])
            : _getDsLevelDisplay(song.ds[diffIndex]);
      }
      grouped.putIfAbsent(dsKey, () => []).add(item);
    }

    double parseDs(String ds) {
      if (_useLevelDisplay && ds.endsWith('+')) {
        return double.parse(ds.substring(0, ds.length - 1)) + 0.5;
      }
      return double.tryParse(ds) ?? 0.0;
    }

    final keys = grouped.keys.toList()
      ..sort((a, b) => parseDs(b).compareTo(parseDs(a)));
    return [
      for (final key in keys)
        ProgressSongGroup(
          title: '${_useLevelDisplay ? 'Lv.' : ''}$key',
          items: grouped[key]!,
        ),
    ];
  }

  String get _emptyHint => _mode == 'level'
      ? context.l10n.flowNoSongsMatchThisLevel
      : _mode == 'charter'
          ? context.l10n.flowNoSongsMatchThisChartDesigner
          : _mode == 'version'
              ? context.l10n.flowNoSongsMatchThisVersion
              : _mode == 'genre'
                  ? context.l10n.flowNoSongsMatchThisGenre
                  : _mode == 'tag'
                      ? context.l10n.flowNoSongsMatchThisTag
                      : context.l10n.flowNoSongsMatchThisComposer;

  /// 统计和展示切换。加载中也留在原位，数字才能滚动变化。
  Widget _buildSummarySection() {
    final songsWithStatus =
        _cachedSongsWithStatus ?? const <Map<String, dynamic>>[];
    if (!_loadingSongs) {
      // 计算完成统计
      final totalCount = songsWithStatus.length;
      final completedCount =
          songsWithStatus.where((item) => item['completed'] as bool).length;

      // 计算平均达成率
      double totalAchievement = 0.0;
      for (final item in songsWithStatus) {
        final song = item['song'] as Song;
        final diff = item['difficulty'] as int;
        if (diff == -1) {
          // ALL模式下取所有符合条件难度的平均达成率
          double songTotalAchievement = 0.0;
          int count = 0;
          for (int i = 0; i < song.ds.length; i++) {
            if (_getLevelDisplay(song.ds[i]) == _selectedLevel) {
              songTotalAchievement +=
                  _service.getSongAchievement(int.parse(song.id), i);
              count++;
            }
          }
          if (count > 0) {
            totalAchievement += songTotalAchievement / count;
          }
        } else {
          totalAchievement +=
              _service.getSongAchievement(int.parse(song.id), diff);
        }
      }
      final averageAchievement =
          totalCount > 0 ? totalAchievement / totalCount : 0.0;

      _summary = (
        total: totalCount,
        completed: completedCount,
        average: averageAchievement,
      );
    }

    // 获取难度显示名称
    final difficultyName = _selectedDifficulty == -1
        ? 'ALL'
        : _getDifficultyName(_selectedDifficulty ?? 3);

    // 根据模式获取标题
    String title;
    if (_mode == 'level') {
      title = context.l10n.flowLvP0P1P2TitleStatistics(
          (_selectedLevel).toString(),
          (difficultyName).toString(),
          (_selectedTitleType).toString());
    } else if (_mode == 'charter') {
      title = context.l10n.flowChartDesignerP0P1P2TitleStatistics(
          (_selectedCharter).toString(),
          (difficultyName).toString(),
          (_selectedTitleType).toString());
    } else if (_mode == 'version') {
      title = context.l10n.flowVersionP0P1P2TitleStatistics(
          (StringUtil.formatVersion2(_selectedVersion ?? '')).toString(),
          (difficultyName).toString(),
          (_selectedTitleType).toString());
    } else if (_mode == 'genre') {
      title = context.l10n.flowGenreP0P1P2TitleStatistics(
          (_selectedGenre).toString(),
          (difficultyName).toString(),
          (_selectedTitleType).toString());
    } else if (_mode == 'tag') {
      title = context.l10n.flowTagP0P1P2TitleStatistics(
          (_selectedTagName ?? '').toString(),
          (difficultyName).toString(),
          (_selectedTitleType).toString());
    } else {
      title = context.l10n.flowComposerP0P1P2TitleStatistics(
          (_selectedArtist).toString(),
          (difficultyName).toString(),
          (_selectedTitleType).toString());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 统计区域
        ProgressSummaryCard(
          title: title,
          total: _summary.total,
          completed: _summary.completed,
          averageAchievement: _summary.average,
        ),
        const SizedBox(height: AppDesignTokens.cardGap),

        // 切换显示模式
        ProgressDisplayControls(
          filterMode: _filterMode,
          useLevelDisplay: _useLevelDisplay,
          showListMode: _showListMode,
          onFilterChanged: (mode) => setState(() => _filterMode = mode),
          onLevelDisplayChanged: (value) =>
              setState(() => _useLevelDisplay = value),
          onListModeChanged: (value) => setState(() => _showListMode = value),
        ),
      ],
    );
  }

  List<Widget> _buildSongSlivers() {
    if (_showSkeleton) {
      return [_boxSliver(const ProgressListSkeleton())];
    }

    // 检查缓存数据
    if (_cachedSongsWithStatus == null || _cachedSongsWithStatus!.isEmpty) {
      return [
        _boxSliver(Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(
            _emptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: _textSizeM,
              color: AppColors.greyHint(Theme.of(context).brightness),
            ),
          ),
        )),
      ];
    }

    final songsWithStatus = _cachedSongsWithStatus!;

    // 根据过滤模式过滤歌曲
    List<Map<String, dynamic>> filteredSongs = songsWithStatus;
    if (_filterMode == 'completed') {
      filteredSongs =
          songsWithStatus.where((item) => item['completed'] as bool).toList();
    } else if (_filterMode == 'uncompleted') {
      filteredSongs = songsWithStatus
          .where((item) => !(item['completed'] as bool))
          .toList();
    }

    return [
      if (filteredSongs.isEmpty)
        _boxSliver(Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(
            _filterMode == 'completed'
                ? context.l10n.flowNoCompletedSongsYet
                : _filterMode == 'uncompleted'
                    ? context.l10n.flowNoIncompleteSongs
                    : _emptyHint,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        )),
      ProgressSongSliver(
        groups: _groupSongs(filteredSongs),
        showListMode: _showListMode,
        rowBuilder: (item, showDivider) =>
            _buildSongRow(item, showDivider: showDivider),
        coverBuilder: (item) => ProgressCoverTile(
          songId: (item['song'] as Song).id,
          // 使用条目自己的难度索引
          levelIndex: item['difficulty'] as int,
          completed: item['completed'] as bool,
          onTap: () =>
              _openSong((item['song'] as Song).id, item['difficulty'] as int),
        ),
      ),
    ];
  }

  /// 列表模式的一行。
  Widget _buildSongRow(Map<String, dynamic> item, {bool showDivider = false}) {
    final song = item['song'] as Song;
    final diffIndex = item['difficulty'] as int;
    final songDs = song.ds != null && song.ds.length > diffIndex
        ? song.ds[diffIndex].toStringAsFixed(1)
        : '';
    return ProgressSongRow(
      songId: song.id,
      title: song.title,
      songType: song.type,
      levelIndex: diffIndex,
      constant: songDs,
      completed: item['completed'] as bool,
      showDivider: showDivider,
      onTap: () => _openSong(song.id, diffIndex),
    );
  }

  void _openSong(String songId, int levelIndex) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SongInfoPage(
          songId: songId,
          initialLevelIndex: levelIndex,
        ),
      ),
    );
  }

  // 请求存储权限
  Future<bool> _requestStoragePermission() async {
    if (Platform.isIOS) return true; // 写入相册时由 PhotoKit 请求权限。

    debugPrint('PersonalizedScorePage: _requestStoragePermission called');

    if (Platform.isAndroid) {
      debugPrint('PersonalizedScorePage: Running on Android');

      PermissionStatus storageStatus = await Permission.storage.status;
      PermissionStatus photosStatus = await Permission.photos.status;
      PermissionStatus videosStatus = await Permission.videos.status;

      debugPrint('PersonalizedScorePage: Storage status = $storageStatus');
      debugPrint('PersonalizedScorePage: Photos status = $photosStatus');
      debugPrint('PersonalizedScorePage: Videos status = $videosStatus');

      if (storageStatus.isGranted ||
          photosStatus.isGranted ||
          videosStatus.isGranted) {
        debugPrint(
            'PersonalizedScorePage: At least one permission already granted');
        return true;
      }

      debugPrint(
          'PersonalizedScorePage: Requesting storage, photos and videos permissions...');
      Map<Permission, PermissionStatus> statuses = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
      ].request();

      bool storageGranted = statuses[Permission.storage]?.isGranted ?? false;
      bool photosGranted = statuses[Permission.photos]?.isGranted ?? false;
      bool videosGranted = statuses[Permission.videos]?.isGranted ?? false;

      debugPrint('PersonalizedScorePage: Storage granted = $storageGranted');
      debugPrint('PersonalizedScorePage: Photos granted = $photosGranted');
      debugPrint('PersonalizedScorePage: Videos granted = $videosGranted');

      return storageGranted || photosGranted || videosGranted;
    } else {
      debugPrint('PersonalizedScorePage: Non-Android platform');
      PermissionStatus status = await Permission.storage.request();
      return status.isGranted;
    }
  }

  Future<void> _exportToImage() async {
    try {
      // 新结果还没到时屏幕上是旧列表，不能按新条件导出。
      if (_loadingSongs) {
        AppToast.show(context.l10n.flowLoading2, tone: AppToastTone.info);
        return;
      }
      debugPrint('=== PERSONALIZED SCORE EXPORT TO IMAGE STARTED ===');
      debugPrint('Current context: $context');

      debugPrint('Step 1: Requesting storage permission from page...');
      bool hasPermission = await _requestStoragePermission();
      debugPrint('Step 1 completed: hasPermission = $hasPermission');
      if (!mounted) return;

      // Android 10+ 写入本应用生成的图片到 MediaStore 无需前置读取权限。
      if (!hasPermission && !Platform.isAndroid) {
        showAppNoticeDialog(context,
            title: context.l10n.flowPermissionRequired,
            message: context.l10n.flowStoragePermissionIsRequiredToExportImages,
            tone: AppDialogTone.warning);
        return;
      }

      final songCount = _cachedSongsWithStatus?.length ?? 0;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      var showRates = prefs.getBool(CacheKeyConstant.exportChartRates) ?? false;
      // 尺寸估算跟随开关刷新，额外一行数字也计入图片高度。
      int estimate() => ImageEncodeUtil.estimatePngSize(
          songCount: showRates ? (songCount / 0.79).ceil() : songCount,
          cardsPerRow: showRates ? 10 : 12);
      final quality = await ExportQualitySelector.show(
        context,
        estimatedPngSize: estimate(),
        currentPngEstimate: estimate,
        exportingLabel: context.l10n.flowPersonalizedScores,
        extraSectionBuilder: (sheetContext, update) => DecoratedBox(
          decoration: BoxDecoration(
            color: AppSurfaces.inset(sheetContext),
            borderRadius: BorderRadius.circular(AppDesignTokens.radiusMedium),
          ),
          child: AppSwitchListTile(
            value: showRates,
            title: Text(sheetContext.l10n.exportChartRates),
            subtitle: Text(sheetContext.l10n.exportChartRatesHint),
            onChanged: (value) {
              update(() => showRates = value);
              unawaited(prefs.setBool(CacheKeyConstant.exportChartRates, value));
            },
          ),
        ),
        previewBuilder: (previewContext, previewQuality) =>
            PersonalizedScoreConvertToImg.buildPreviewWidget(
          previewContext,
          theme: previewQuality.theme,
          selectedLevel: _selectedLevel,
          selectedCharter: _selectedCharter,
          selectedVersion: _selectedVersion,
          selectedArtist: _selectedArtist,
          selectedGenre: _selectedGenre,
          selectedTagName: _selectedTagName,
          mode: _mode,
          selectedTitleType: _selectedTitleType,
          selectedDifficulty: _selectedDifficulty,
          cachedSongsWithStatus: _cachedSongsWithStatus,
          filterMode: _filterMode,
          getDifficultyName: _getDifficultyName,
          getLevelDisplay: _getLevelDisplay,
          getSongAchievement: _service.findAchievement,
          showRates: showRates,
          useLevelDisplay: _useLevelDisplay,
        ),
      );
      if (!mounted || quality == null) return;

      BackgroundExport.run(
        label: context.l10n.flowPersonalizedScores,
        task: (exportContext) => PersonalizedScoreConvertToImg.convertToImage(
          exportContext,
          selectedLevel: _selectedLevel,
          selectedCharter: _selectedCharter,
          selectedVersion: _selectedVersion,
          selectedArtist: _selectedArtist,
          selectedGenre: _selectedGenre,
          selectedTagName: _selectedTagName,
          mode: _mode,
          selectedTitleType: _selectedTitleType,
          selectedDifficulty: _selectedDifficulty,
          cachedSongsWithStatus: _cachedSongsWithStatus,
          filterMode: _filterMode,
          getDifficultyName: _getDifficultyName,
          getLevelDisplay: _getLevelDisplay,
          useLevelDisplay: _useLevelDisplay,
          jpegQuality: quality.jpegQuality,
          theme: quality.theme,
          getSongAchievement: _service.findAchievement,
          showRates: showRates,
        ),
      );
    } catch (e) {
      AppToast.showError(e, stage: '导出成绩图片', summary: context.l10n.flowExportFailedP02);
    }
  }
}
