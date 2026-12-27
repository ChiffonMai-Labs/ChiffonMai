import 'package:my_first_flutter_app/utils/ErrorRecovery.dart';
import 'package:my_first_flutter_app/utils/CharterCatalog.dart';
import '../../widgets/ArtistWidgets.dart';
import '../../widgets/CharterWidgets.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/service/Library/CustomTagStore.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:my_first_flutter_app/service/Library/SongSearchService.dart';
import 'package:my_first_flutter_app/service/Library/SongSearchHistoryStore.dart';
import 'package:my_first_flutter_app/utils/SongQueryMatcher.dart';
import 'package:my_first_flutter_app/page/song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcChartTagService.dart';
import 'package:my_first_flutter_app/manager/DXRating/MaiTagsManager.dart';
import 'package:my_first_flutter_app/entity/DXRating/MaiTagsModel.dart';
import 'package:my_first_flutter_app/entity/Favorite/FavoriteFolder.dart';
import '../Portable/SongPlayPage.dart';
import 'dart:async';

import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/ColorUtil.dart';
import 'package:my_first_flutter_app/utils/SongDetailPreferences.dart';
import 'package:my_first_flutter_app/widgets/NoRipple.dart';
import 'package:my_first_flutter_app/widgets/BackgroundPageScaffold.dart';
import '../../widgets/SongSearchEntry.dart';
import '../../widgets/BookmarkFolderSelectorDialog.dart';
import '../../widgets/NextPlayAddDialog.dart';
import '../../widgets/AppToast.dart';
import '../../utils/SearchInteractionPreferences.dart';
import '../../utils/DifficultyConstantFilter.dart';
import '../../utils/SongFilterUtil.dart';
import '../../entity/DivingFish/Song.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../../widgets/MarqueeText.dart';
import 'package:my_first_flutter_app/constant/VersionListConstant.dart';
import 'package:my_first_flutter_app/constant/GenreListConstant.dart';
import '../../widgets/AppUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/AppDialogs.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';

typedef _SearchVersion = ({String name, bool extra});

enum _ConstantFilterMode { anyChart, perDifficulty }

enum _CharterScope { all, solo, collaboration, exact }

/// 从歌曲详情页发起关联搜索时的初始条件快照（不继承旧页面的无关筛选）。
class SongSearchInitialFilter {
  final String? query;
  final SongSearchScope? scope;
  final List<String>? genres;
  final String? artist;
  final String? charter;
  final int? minBpm;
  final int? maxBpm;
  final String? anyChartConstantText;
  final Map<int, String>? perDifficultyConstants;

  const SongSearchInitialFilter({
    this.query,
    this.scope,
    this.genres,
    this.artist,
    this.charter,
    this.minBpm,
    this.maxBpm,
    this.anyChartConstantText,
    this.perDifficultyConstants,
  });
}

class SongSearchPage extends StatefulWidget {
  /// 非国服入口严格按曲库的 isExtra 标记限定搜索范围。
  final bool extraOnly;

  /// 关联搜索预填条件；非 null 时首帧自动执行一次查询。
  final SongSearchInitialFilter? initialFilter;

  /// 本次关联搜索链路的起点路由；非 null 时右上角显示「返回初始查询页」。
  final Route<dynamic>? originSearchRoute;

  const SongSearchPage({
    super.key,
    this.extraOnly = false,
    this.initialFilter,
    this.originSearchRoute,
  });

  @override
  State<SongSearchPage> createState() => _SongSearchPageState();
}

class _SongSearchPageState extends State<SongSearchPage> {
  /// 使用数据源自带的名称；缺少译文时保留原名，不改变标签 ID。
  String _tagName(LocalizedName name) {
    final translated = switch (context.l10n.localeName.split('_').first) {
      'en' => name.en,
      'ja' => name.ja,
      _ => name.zhHans,
    };
    return translated.trim().isEmpty ? name.zhHans : translated;
  }

  // 状态变量
  List<dynamic> _allSearchResults = []; // 所有搜索结果
  List<dynamic> _currentPageResults = []; // 当前页的结果
  bool _isSearching = false;

  /// 每发布一批不同的结果就加一，结果列表的入场动画靠它重播。
  /// 不能用 _searchGeneration：它在改筛选的瞬间就变了，旧结果会原地重播一次。
  int _resultsRevision = 0;
  String? _errorMessage;
  TextEditingController _searchController = TextEditingController();
  Timer? _searchTimer;
  final _historyStore = SongSearchHistoryStore();
  final _inlineSearchFocus = FocusNode();
  List<String> _inlineSearchHistory = [];
  int _historyRevision = 0;
  int _searchGeneration = 0;

  // 关键词搜索范围
  SongSearchScope _searchScope = SongSearchScope.all;

  // 分页相关
  final ScrollController _scrollController = ScrollController();
  int _currentPage = 1;
  int _pageSize = 15;
  int _totalItems = 0;
  int _totalPages = 0;

  // 筛选相关
  final TextEditingController _anyLevelController = TextEditingController();
  final FocusNode _anyLevelFocus = FocusNode();
  ConstantSelection? _anyConstantSelection;
  ConstantSelection? _appliedAnyConstantSelection;
  String? _anyConstantError;
  String? _anyConstantWarning;
  bool _anyConstantIncomplete = false;
  bool _anyConstantShowError = false;
  _ConstantFilterMode _constantFilterMode = _ConstantFilterMode.anyChart;
  final _difficultyLevelControllers = <int, TextEditingController>{
    for (final index in ChartDifficulty.indices) index: TextEditingController(),
  };
  final _difficultyLevelFocusNodes = <int, FocusNode>{
    for (final index in ChartDifficulty.indices) index: FocusNode(),
  };
  final Set<int> _difficultyShowErrors = {};
  LibraryConstantStats? _constantStats;
  DifficultyConstantFilter _difficultyConstantFilter =
      DifficultyConstantFilter.fromInputs(const {});
  DifficultyConstantFilter? _appliedDifficultyConstantFilter;
  TextEditingController _minNotesController = TextEditingController();
  TextEditingController _maxNotesController = TextEditingController();
  TextEditingController _minBpmController = TextEditingController();
  TextEditingController _maxBpmController = TextEditingController();
  bool _executingSwipeAction = false;
  bool _showScopeFilter = false;
  bool _showLevelFilter = false;
  bool _showNotesFilter = false;
  bool _showBpmFilter = false;
  bool _showVersionFilter = false;
  bool _showGenreFilter = false;
  bool _showTagFilter = false;

  /// 当前展开的筛选（胶囊的 key，见 [_filterShown]），null = 都收起。
  String? _activeFilter;
  static const List<String> _chartTypeOptions = ['ST', 'DX', 'UTAGE'];
  List<String> _selectedChartTypes = [];
  bool _showChartTypeFilter = false;
  int? _songCount;

  // 舞萌的全部等级：1–6 没有加号，7 起每级分 x / x+。
  static const List<String> _quickLevels = [
    '1',
    '2',
    '3',
    '4',
    '5',
    '6',
    '7',
    '7+',
    '8',
    '8+',
    '9',
    '9+',
    '10',
    '10+',
    '11',
    '11+',
    '12',
    '12+',
    '13',
    '13+',
    '14',
    '14+',
    '15',
  ];
  final Set<_SearchVersion> _selectedVersions = {};
  String? _linkedVersion;
  List<String> _selectedGenres = [];
  List<int> _selectedTagIds = [];
  List<int> _selectedDxTagIds = [];
  List<String> _selectedDifficulties = [];
  bool _showDifficultyFilter = false;
  String? _selectedCharter;
  _CharterScope _charterScope = _CharterScope.all;

  bool _matchesCharter(Song song, int index) {
    final authors = CharterCatalog.current.authors(song, index);
    if (!authors.contains(_selectedCharter)) return false;
    return switch (_charterScope) {
      _CharterScope.all => true,
      _CharterScope.solo => authors.length == 1,
      _CharterScope.collaboration => authors.length > 1,
      _CharterScope.exact => song.charts[index].charter.trim() == _selectedCharter,
    };
  }
  String? _selectedArtist;

  static const List<String> _difficultyOptions = ChartDifficulty.labels;

  bool get _hasActiveLevelFilter =>
      _constantFilterMode == _ConstantFilterMode.perDifficulty
          ? _difficultyConstantFilter.hasInput
          : _anyLevelController.text.trim().isNotEmpty;

  bool get _hasNonQueryFilters =>
      _selectedChartTypes.isNotEmpty ||
      _hasActiveLevelFilter ||
      _minNotesController.text.isNotEmpty ||
      _maxNotesController.text.isNotEmpty ||
      _minBpmController.text.isNotEmpty ||
      _maxBpmController.text.isNotEmpty ||
      _linkedVersion != null ||
      _selectedVersions.isNotEmpty ||
      _selectedGenres.isNotEmpty ||
      _selectedTagIds.isNotEmpty ||
      _selectedDxTagIds.isNotEmpty ||
      _selectedDifficulties.isNotEmpty ||
      _selectedCharter != null ||
      _selectedArtist != null;

  bool get _hasSearchCriteria =>
      _searchController.text.trim().isNotEmpty || _hasNonQueryFilters;

  // 标签数据（AWMC 与自定义标签）
  Map<int, String> _tagIdToNameMap = {};
  Map<int, (String, int)> _tagIdToInfoMap = {};
  Map<int, List<int>> _tagIdsByGroupId = {};
  List<TagGroupItem> _tagGroups = [];
  // DXRating 标签数据（独立 ID 空间，避免与 AWMC 标签 ID 冲突）
  Map<int, LocalizedName> _dxTagIdToNameMap = {};
  Map<int, List<int>> _dxTagIdsByGroupId = {};
  List<TagGroupItem> _dxTagGroups = [];
  bool _isLoadingTags = false;

  // 歌曲标签信息缓存
  Map<String, List<String>> _songTagInfoCache = {};
  MaiTagsEntity? _cachedTagsEntity;
  MaiTagsEntity? _indexedTagsEntity;
  Map<String, Set<int>> _tagSongsIndex = const {};
  Map<int, String> _tagNameIndex = const {};
  String? _tagNameIndexLocale;
  MaiTagsEntity? _cachedDxTagsEntity;
  MaiTagsEntity? _dxIndexedTagsEntity;
  Map<String, Set<int>> _dxTagSongsIndex = const {};
  Map<int, String> _dxTagNameIndex = const {};
  String? _dxTagNameIndexLocale;

  static String _canonicalVersion(String raw) {
    final trimmed = raw.trim();
    return trimmed == 'maimai MiLK PLUS' ? 'MiLK PLUS' : trimmed;
  }

  // 版本列表
  List<_SearchVersion> _versionList = [];
  bool _hasDx2027Catalog = false;

  // 同一代在国服按年号筛选，非国服按世代名筛选。旧代共用同名选项。
  _SearchVersion _versionOf(Song song) {
    final name = _canonicalVersion(song.basicInfo.from);
    final circle = SongFilterUtil.isCircle(name);
    final dx = name.startsWith('maimai でらっくす') ||
        name.startsWith('maimai DX') ||
        circle;
    final extra = dx &&
        (song.isExtra ||
            song.cids.isEmpty ||
            SongFilterUtil.isMaidataSong(song.cids) ||
            (circle && !_hasDx2027Catalog));
    return (name: name, extra: extra);
  }

  String _versionLabel(Song song) {
    final version = _versionOf(song);
    return StringUtil.formatVersionWithFlag(version.name, version.extra);
  }

  // 流派列表
  List<String> _genreList = GenreListConstant.genreList;

  // 谱师列表
  List<String> _charterList = [];
  final ValueNotifier<({bool loading, List<String> items})> _charterOptions =
      ValueNotifier((loading: false, items: const []));

  // 曲师列表
  List<String> _artistList = [];
  final ValueNotifier<({bool loading, List<String> items})> _artistOptions =
      ValueNotifier((loading: false, items: const []));

  @override
  void initState() {
    super.initState();
    SearchInteractionPreferences.instance
        .addListener(_onSearchInteractionChanged);
    SearchInteractionPreferences.instance.load();
    SongDetailPreferences.instance.load();
    _inlineSearchFocus.addListener(_onSearchInteractionChanged);
    _anyLevelFocus.addListener(_onAnyLevelFocusChanged);
    for (final entry in _difficultyLevelFocusNodes.entries) {
      entry.value.addListener(() => _onDifficultyLevelFocusChanged(entry.key));
    }
    unawaited(_reloadSearchHistory());
    if (widget.extraOnly) {
      _genreList = [];
    }
    final initial = widget.initialFilter;
    if (initial != null) {
      _applyInitialFilter(initial);
    }
    _loadTagData();
    _loadFilterLists();
    unawaited(_loadSongCount());
    if (initial != null && _hasSearchCriteria) {
      _isSearching = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        unawaited(_performSearch(_searchController.text, recordHistory: false));
      });
    }
  }

  /// 同步应用关联搜索初始条件（不继承无关筛选），保证首帧只发起一次搜索。
  void _applyInitialFilter(SongSearchInitialFilter filter) {
    // 歌曲详情的版本快捷入口直接选中版本筛选，搜索框留给曲名等关键词。
    if (filter.scope == SongSearchScope.version) {
      final version = normalizeSongQuery(filter.query ?? '');
      if (version.isNotEmpty) _linkedVersion = version;
    } else if (filter.query != null && filter.query!.trim().isNotEmpty) {
      final query = filter.query!.trim();
      _searchController.value = TextEditingValue(
        text: query,
        selection: TextSelection.collapsed(offset: query.length),
      );
    }
    if (filter.scope != null && filter.scope != SongSearchScope.version) {
      _searchScope = filter.scope!;
    }
    if (filter.genres != null && filter.genres!.isNotEmpty) {
      _selectedGenres = filter.genres!
          .map((genre) => genre.trim())
          .where((genre) => genre.isNotEmpty)
          .toSet()
          .toList();
    }
    if (filter.artist != null && filter.artist!.trim().isNotEmpty) {
      _selectedArtist = filter.artist!.trim();
    }
    if (filter.charter != null && filter.charter!.trim().isNotEmpty) {
      _selectedCharter = filter.charter!.trim();
    }
    if (filter.minBpm != null) {
      _minBpmController.text = filter.minBpm.toString();
    }
    if (filter.maxBpm != null) {
      _maxBpmController.text = filter.maxBpm.toString();
    }
    if (filter.perDifficultyConstants != null &&
        filter.perDifficultyConstants!.isNotEmpty) {
      _constantFilterMode = _ConstantFilterMode.perDifficulty;
      for (final entry in filter.perDifficultyConstants!.entries) {
        final controller = _difficultyLevelControllers[entry.key];
        if (controller != null) {
          controller.text = entry.value.trim();
        }
      }
      _difficultyConstantFilter = _readDifficultyConstants();
    } else if (filter.anyChartConstantText != null &&
        filter.anyChartConstantText!.trim().isNotEmpty) {
      _constantFilterMode = _ConstantFilterMode.anyChart;
      _anyLevelController.text = filter.anyChartConstantText!.trim();
      _syncAnyConstantState(fromCommit: true);
    }
  }

  void _onAnyLevelFocusChanged() {
    if (!_anyLevelFocus.hasFocus && mounted) {
      setState(() {
        _anyConstantShowError = true;
        _syncAnyConstantState(fromCommit: true);
      });
    }
  }

  void _onDifficultyLevelFocusChanged(int index) {
    final node = _difficultyLevelFocusNodes[index];
    if (node != null && !node.hasFocus && mounted) {
      setState(() {
        _difficultyShowErrors.add(index);
        _difficultyConstantFilter = _readDifficultyConstants();
      });
    }
  }

  bool get _canReturnToOriginSearch {
    final target = widget.originSearchRoute;
    if (target == null) return false;
    final navigator = Navigator.of(context);
    return target.isActive && !target.isCurrent && target.navigator == navigator;
  }

  void _returnToOriginSearch() {
    final target = widget.originSearchRoute;
    if (target == null) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final navigator = Navigator.of(context);
    if (!target.isActive || target.isCurrent || target.navigator != navigator) {
      return;
    }
    navigator.popUntil((route) => identical(route, target));
  }

  void _openSongDetail(dynamic song) {
    FocusManager.instance.primaryFocus?.unfocus();
    final origin = widget.originSearchRoute ?? ModalRoute.of(context);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SongInfoPage(
          songId: song.id.toString(),
          searchOriginRoute: origin,
          showReturnToOriginSearch: widget.originSearchRoute != null,
        ),
      ),
    );
  }

  Future<void> _loadSongCount() async {
    try {
      final songs = await SongSearchService.loadAllSongs() ?? [];
      if (!mounted) return;
      setState(() => _songCount = widget.extraOnly
          ? songs.where((song) => song.isExtra).length
          : songs.length);
    } catch (e) {
      debugPrint('读取曲库数量失败: $e');
    }
  }

  /// 等级快捷键对应的定数范围（与成绩查询的等级口径一致：x.0–x.5 / x.6–x.9；
  /// 1–6 没有加号，整级都是 x.0–x.9）。
  static String _quickLevelText(String level) {
    if (level == '15') return '15.0';
    final plus = level.endsWith('+');
    final base = level.replaceAll('+', '');
    if (!plus && int.parse(base) < 7) return '$base.0-$base.9';
    return plus ? '$base.6-$base.9' : '$base.0-$base.5';
  }

  static final Map<String, DifficultyConstantRange> _quickLevelRanges = {
    for (final level in _quickLevels)
      level: DifficultyConstantRange.parse(_quickLevelText(level)),
  };

  void _toggleQuickLevel(String level) {
    final text = ConstantSelection.toggleRangeToken(
      _anyLevelController.text,
      _quickLevelText(level),
    );
    setState(() {
      _constantFilterMode = _ConstantFilterMode.anyChart;
      _anyLevelController.value = TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      );
      _anyConstantShowError = true;
      _syncAnyConstantState(fromCommit: true);
    });
    _performFilteredSearch();
  }

  /// 胶囊下面展开的筛选是否真的开着（筛选自己的标题行也能收起它）。
  bool get _filterShown => switch (_activeFilter) {
        'chartType' => _showChartTypeFilter,
        'scope' => _showScopeFilter,
        'difficulty' => _showDifficultyFilter,
        'level' => _showLevelFilter,
        'notes' => _showNotesFilter,
        'bpm' => _showBpmFilter,
        'version' => _showVersionFilter,
        'genre' => _showGenreFilter,
        'tag' => _showTagFilter,
        'charter' || 'artist' => true,
        _ => false,
      };

  void _toggleFilter(String key) {
    final open = !(_activeFilter == key && _filterShown);
    setState(() {
      _activeFilter = open ? key : null;
      _showChartTypeFilter = open && key == 'chartType';
      _showScopeFilter = open && key == 'scope';
      _showDifficultyFilter = open && key == 'difficulty';
      _showLevelFilter = open && key == 'level';
      _showNotesFilter = open && key == 'notes';
      _showBpmFilter = open && key == 'bpm';
      _showVersionFilter = open && key == 'version';
      _showGenreFilter = open && key == 'genre';
      _showTagFilter = open && key == 'tag';
    });
  }

  void _resetAllFilters() {
    _searchTimer?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _searchController.clear();
      _searchScope = SongSearchScope.all;
      _showScopeFilter = false;
      _anyLevelController.clear();
      _anyConstantSelection = null;
      _appliedAnyConstantSelection = null;
      _appliedDifficultyConstantFilter = null;
      _anyConstantError = null;
      _anyConstantWarning = null;
      _anyConstantIncomplete = false;
      _anyConstantShowError = false;
      _difficultyShowErrors.clear();
      for (final controller in _difficultyLevelControllers.values) {
        controller.clear();
      }
      _difficultyConstantFilter = _readDifficultyConstants();
      _minNotesController.clear();
      _maxNotesController.clear();
      _minBpmController.clear();
      _maxBpmController.clear();
      _linkedVersion = null;
      _selectedVersions.clear();
      _selectedGenres.clear();
      _selectedTagIds.clear();
      _selectedDxTagIds.clear();
      _selectedDifficulties.clear();
      _selectedCharter = null;
      _charterScope = _CharterScope.all;
      _selectedArtist = null;
      _selectedChartTypes.clear();
      _showChartTypeFilter = false;
      _activeFilter = null;
    });
    _performSearch('');
  }

  // 加载谱师、曲师、版本及动态定数统计（按曲库引用缓存，不随搜索条件频繁重算）
  Future<void> _loadFilterLists() async {
    _charterOptions.value = (loading: true, items: _charterList);
    _artistOptions.value = (loading: true, items: _artistList);
    // 加载状态由上面的 ValueNotifier 承载，这里只触发一次重建。
    setState(() {});
    try {
      final charters =
          await SongSearchService.getCharterList(extraOnly: widget.extraOnly);
      final artists =
          await SongSearchService.getArtistList(extraOnly: widget.extraOnly);
      final constantStats =
          await SongSearchService.getConstantStats(extraOnly: widget.extraOnly);
      final allSongs = await SongSearchService.loadAllSongs() ?? const <Song>[];
      final scopedSongs = widget.extraOnly
          ? allSongs.where((song) => song.isExtra).toList()
          : allSongs;
      if (!mounted) return;
      _hasDx2027Catalog = SongFilterUtil.hasDx2027Catalog(allSongs);
      final versions = scopedSongs
          .map(_versionOf)
          .where((version) => version.name.isNotEmpty)
          .toSet()
          .toList()
        ..sort((a, b) {
          final order = VersionListConstant.japaneseVersionOrderMap;
          final byDate = (order[a.name] ?? 999).compareTo(order[b.name] ?? 999);
          if (byDate != 0) return byDate;
          final byName = a.name.compareTo(b.name);
          if (byName != 0 || a.extra == b.extra) return byName;
          return a.extra ? 1 : -1;
        });
      var genres = _genreList;
      if (widget.extraOnly) {
        genres = scopedSongs
            .map((song) => song.basicInfo.genre)
            .where((value) => value.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
      }
      if (mounted) {
        _charterOptions.value = (loading: false, items: charters);
        _artistOptions.value = (loading: false, items: artists);
        setState(() {
          _charterList = charters;
          _artistList = artists;
          _constantStats = constantStats;
          _versionList = versions;
          _genreList = genres;
          // 统计到达后同步刷新越界提示（不修改输入框内容）。
          _syncAnyConstantState(fromCommit: _anyConstantShowError);
          _difficultyConstantFilter = _readDifficultyConstants();
        });
      }
    } catch (e) {
      debugPrint('加载筛选列表失败: $e');
      if (mounted) {
        _charterOptions.value = (loading: false, items: _charterList);
        _artistOptions.value = (loading: false, items: _artistList);
        setState(() {});
      }
    }
  }

  @override
  void dispose() {
    _charterOptions.dispose();
    _artistOptions.dispose();
    _scrollController.dispose();
    SearchInteractionPreferences.instance
        .removeListener(_onSearchInteractionChanged);
    _inlineSearchFocus.removeListener(_onSearchInteractionChanged);
    _inlineSearchFocus.dispose();
    _anyLevelFocus.removeListener(_onAnyLevelFocusChanged);
    _anyLevelFocus.dispose();
    _searchController.dispose();
    _anyLevelController.dispose();
    for (final controller in _difficultyLevelControllers.values) {
      controller.dispose();
    }
    for (final node in _difficultyLevelFocusNodes.values) {
      node.dispose();
    }
    _minNotesController.dispose();
    _maxNotesController.dispose();
    _minBpmController.dispose();
    _maxBpmController.dispose();
    _searchTimer?.cancel();
    super.dispose();
  }

  // 并行加载 AWMC（含自定义）与 DXRating 标签数据，两源互不影响。
  Future<void> _loadTagData() async {
    setState(() {
      _isLoadingTags = true;
    });
    try {
      final results = await Future.wait<dynamic>([
        AwmcChartTagService.getTagsEntity().catchError((Object e) {
          debugPrint('加载 AWMC 标签数据失败: $e');
          return null;
        }),
        MaiTagsManager().getServerTags().catchError((Object e) {
          debugPrint('加载 DXRating 标签数据失败: $e');
          return null;
        }),
      ]);
      if (!mounted) return;
      final maiTagsEntity = results[0] as MaiTagsEntity?;
      final dxTagsEntity = results[1] as MaiTagsEntity?;

      if (maiTagsEntity != null) {
        final nameMap = await AwmcChartTagService.getTagIdToNameMap();
        final infoMap = await AwmcChartTagService.getTagIdToInfoMap();
        if (!mounted) return;
        _cachedTagsEntity = maiTagsEntity;
        _tagGroups = maiTagsEntity.tagGroups;
        _tagIdToNameMap = nameMap;
        _tagIdToInfoMap = infoMap;
        final byGroup = <int, List<int>>{};
        for (final entry in _tagIdToInfoMap.entries) {
          byGroup.putIfAbsent(entry.value.$2, () => []).add(entry.key);
        }
        _tagIdsByGroupId = byGroup;
      }

      if (dxTagsEntity != null) {
        _cachedDxTagsEntity = dxTagsEntity;
        _dxTagGroups = dxTagsEntity.tagGroups;
        final dxNames = <int, LocalizedName>{};
        final dxByGroup = <int, List<int>>{};
        for (final tag in dxTagsEntity.tags) {
          dxNames[tag.id] = tag.localizedName;
          dxByGroup.putIfAbsent(tag.groupId, () => []).add(tag.id);
        }
        _dxTagIdToNameMap = dxNames;
        _dxTagIdsByGroupId = dxByGroup;
      }
    } catch (e) {
      debugPrint('加载标签数据失败: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingTags = false;
        });
      }
    }
  }

  bool _isUtageSong(dynamic song) {
    return ChartDifficulty.isUtageSong(song.id, type: song.type.toString());
  }

  /// 返回当前难度筛选对应的谱面索引。没有选择难度时返回歌曲所有谱面。
  Iterable<int> _selectedDifficultyIndices(dynamic song) {
    if (_selectedDifficulties.isEmpty) {
      return Iterable<int>.generate(song.charts.length);
    }

    final isUtage = _isUtageSong(song);
    const indices = ChartDifficulty.standardIndexByLabel;
    final result = <int>{};
    for (final difficulty in _selectedDifficulties) {
      if (difficulty == ChartDifficulty.utageLabel) {
        if (isUtage && song.charts.isNotEmpty) result.add(0);
        continue;
      }
      if (isUtage) continue;
      final index = indices[difficulty];
      if (index != null && index < song.charts.length) result.add(index);
    }
    return result;
  }

  bool _songHasSelectedDifficulty(dynamic song) {
    if (_selectedDifficulties.isEmpty) return true;
    return _selectedDifficultyIndices(song)
        .any((index) => index < song.ds.length);
  }

  Widget _buildDifficultyFilter(double screenWidth) {
    final selectedText = _selectedDifficulties.join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () =>
              setState(() => _showDifficultyFilter = !_showDifficultyFilter),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowDifficultyFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (selectedText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedText,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showDifficultyFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showDifficultyFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenWidth * 0.02),
            child: Wrap(
              spacing: screenWidth * 0.02,
              runSpacing: screenWidth * 0.02,
              children: _difficultyOptions.map((difficulty) {
                final index = ChartDifficulty.indexOf(difficulty)!;
                final selected = _selectedDifficulties.contains(difficulty);
                final color = index == ChartDifficulty.utage
                    ? AppColors.utageAccent(
                        brightness: Theme.of(context).brightness)
                    : ColorUtil.getCardColor(index);
                final foreground =
                    ThemeData.estimateBrightnessForColor(color) ==
                            Brightness.dark
                        ? Colors.white
                        : Colors.black87;
                return NoRipple(
                    child: FilterChip(
                  label: Text(
                    difficulty,
                    style: TextStyle(
                      fontSize: 12,
                      color: selected
                          ? foreground
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  selected: selected,
                  selectedColor: color,
                  checkmarkColor: foreground,
                  side: BorderSide(
                      color: selected
                          ? color
                          : Theme.of(context).colorScheme.outlineVariant),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedDifficulties.add(difficulty);
                      } else {
                        _selectedDifficulties.remove(difficulty);
                      }
                    });
                    _debouncedFilter();
                  },
                ));
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // 执行搜索
  Future<void> _performSearch(String query, {bool recordHistory = true}) async {
    query = query.trim();
    final generation = ++_searchGeneration;
    if (!mounted) return;
    final difficultyFilter =
        _constantFilterMode == _ConstantFilterMode.perDifficulty
            ? _difficultyConstantFilter
            : null;
    if (difficultyFilter != null && !difficultyFilter.isValid) {
      setState(() => _resetSearchResultState(
          error:
              context.l10n.flowCorrectTheDifficultyCombinationConstantsFirst));
      return;
    }
    final anySelection = _constantFilterMode == _ConstantFilterMode.anyChart
        ? _anyConstantSelection
        : null;
    if (_constantFilterMode == _ConstantFilterMode.anyChart &&
        _anyLevelController.text.trim().isNotEmpty &&
        anySelection == null) {
      setState(() => _resetSearchResultState(
          error: context.l10n.songConstantFixInputFirst));
      return;
    }
    // 检查是否所有筛选条件都为空
    bool allFiltersEmpty = query.isEmpty && !_hasNonQueryFilters;

    if (allFiltersEmpty) {
      setState(() {
        _resetSearchResultState();
      });
      return;
    }

    try {
      setState(() {
        _isSearching = true;
        _errorMessage = null;
      });

      final linkedVersion = _linkedVersion;
      List<Song>? linkedSongs;
      if (linkedVersion != null) {
        final songs = await SongSearchService.loadAllSongs() ?? const <Song>[];
        if (!mounted || generation != _searchGeneration) return;
        linkedSongs = songs;
        _hasDx2027Catalog = SongFilterUtil.hasDx2027Catalog(songs);
        _selectedVersions.addAll(songs.map(_versionOf).toSet().where(
              (v) => matchesSongVersionQuery(
                v.name,
                linkedVersion,
                isExtra: v.extra,
              ),
            ));
        _linkedVersion = null;
        if (_selectedVersions.isEmpty) {
          setState(() => _resetSearchResultState());
          return;
        }
      }
      // 调用搜索服务
      List<dynamic> results;
      if (query.isEmpty) {
        // 当输入框为空时，统一复用 SongSearchService.loadAllSongs（含离线内置曲库兜底）
        results = linkedSongs ?? await SongSearchService.loadAllSongs() ?? [];
      } else {
        // 当输入框不为空时，执行搜索
        results =
            await SongSearchService.searchSongs(query, scope: _searchScope);
      }
      if (!mounted || generation != _searchGeneration) return;

      // 应用筛选条件
      List<dynamic> filteredResults = widget.extraOnly
          ? results.where((song) => song.isExtra == true).toList()
          : results;
      if (_selectedChartTypes.isNotEmpty) {
        filteredResults = filteredResults
            .where((song) => _selectedChartTypes.contains(_chartTypeOf(song)))
            .toList();
      }

      // 难度多选依然是独立条件，并限定任意定数、物量、谱师和标签的检查范围。
      // 按难度组合则明确检查每个已填写的难度，不受这个多选范围限制。
      if (_selectedDifficulties.isNotEmpty) {
        filteredResults =
            filteredResults.where(_songHasSelectedDifficulty).toList();
      }

      // 应用定数筛选
      if (difficultyFilter != null) {
        if (difficultyFilter.hasInput) {
          filteredResults = filteredResults
              .where((song) => difficultyFilter.matches(
                    song.ds,
                    chartCount: song.charts.length,
                    isUtage: _isUtageSong(song),
                  ))
              .toList();
        }
      } else if (anySelection != null) {
        filteredResults = filteredResults.where((song) {
          // 只检查当前选中的难度；未选择时匹配任意难度，多选之间为 OR。
          final indices = _selectedDifficultyIndices(song);
          for (final index in indices) {
            if (index >= song.ds.length) continue;
            if (anySelection.contains(song.ds[index])) {
              return true;
            }
          }
          return false;
        }).toList();
      }

      // 应用物量筛选（任意难度的总音符数落在区间内即匹配）
      if (_minNotesController.text.isNotEmpty ||
          _maxNotesController.text.isNotEmpty) {
        int? minNotes = int.tryParse(_minNotesController.text);
        int? maxNotes = int.tryParse(_maxNotesController.text);
        if (minNotes == null && maxNotes != null) {
          minNotes = 0;
        }

        filteredResults = filteredResults.where((song) {
          for (final index in _selectedDifficultyIndices(song)) {
            if (index >= song.charts.length) continue;
            final chart = song.charts[index];
            if (chart.notes.isEmpty) continue;
            int total = chart.notes.fold(0, (sum, n) => sum + n);
            bool meetsMin = minNotes == null || total >= minNotes;
            bool meetsMax = maxNotes == null || total <= maxNotes;
            if (meetsMin && meetsMax) {
              return true;
            }
          }
          return false;
        }).toList();
      }

      // 应用 BPM 筛选
      if (_minBpmController.text.isNotEmpty ||
          _maxBpmController.text.isNotEmpty) {
        int? minBpm = int.tryParse(_minBpmController.text);
        int? maxBpm = int.tryParse(_maxBpmController.text);
        if (minBpm == null && maxBpm != null) {
          minBpm = 0;
        }

        filteredResults = filteredResults.where((song) {
          final bpm = song.basicInfo.bpm;
          bool meetsMin = minBpm == null || bpm >= minBpm;
          bool meetsMax = maxBpm == null || bpm <= maxBpm;
          return meetsMin && meetsMax;
        }).toList();
      }

      // 应用版本筛选
      if (_selectedVersions.isNotEmpty) {
        filteredResults = filteredResults.where((song) {
          return _selectedVersions.contains(_versionOf(song));
        }).toList();
      }

      // 应用流派筛选（普通查询兼容非国服日文流派）
      if (_selectedGenres.isNotEmpty) {
        filteredResults = filteredResults.where((song) {
          final genre = widget.extraOnly
              ? song.basicInfo.genre
              : GenreListConstant.normalizeGenre(song.basicInfo.genre);
          return _selectedGenres.contains(genre);
        }).toList();
      }

      // 应用谱师筛选（歌曲的任意谱面包含所选谱师即可）
      if (_selectedCharter != null) {
        filteredResults = filteredResults.where((song) {
          return _selectedDifficultyIndices(song).any((index) =>
              index < song.charts.length &&
              _matchesCharter(song, index));
        }).toList();
      }

      // 应用曲师筛选
      if (_selectedArtist != null) {
        final targetArtist = _selectedArtist!.trim();
        filteredResults = filteredResults.where((song) {
          return song.basicInfo.artist.trim() == targetArtist;
        }).toList();
      }

      // 应用标签筛选（AWMC/自定义 与 DXRating 分别按独立 ID 空间匹配，保持 OR 语义）
      if (_selectedTagIds.isNotEmpty || _selectedDxTagIds.isNotEmpty) {
        final loadResults = await Future.wait<MaiTagsEntity?>([
          _selectedTagIds.isNotEmpty
              ? AwmcChartTagService.getTagsEntity().catchError((_) => null)
              : Future.value(null),
          _selectedDxTagIds.isNotEmpty
              ? MaiTagsManager().getServerTags().catchError((_) => null)
              : Future.value(null),
        ]);
        if (!mounted || generation != _searchGeneration) return;

        final tagsEntity = loadResults[0];
        final dxTagsEntity = loadResults[1];
        if (tagsEntity != null) _cachedTagsEntity = tagsEntity;
        if (dxTagsEntity != null) _cachedDxTagsEntity = dxTagsEntity;

        final tagMap = tagsEntity != null ? _ensureTagIndex(tagsEntity) : null;
        final dxTagMap =
            dxTagsEntity != null ? _ensureDxTagIndex(dxTagsEntity) : null;
        final selectedTagSet = _selectedTagIds.toSet();
        final selectedDxTagSet = _selectedDxTagIds.toSet();
        final tagIdToNameMap =
            tagsEntity != null ? await AwmcChartTagService.getTagIdToNameMap() : const <int, String>{};
        final dxTagIdToNameMap = dxTagsEntity != null
            ? _ensureDxTagNameIndex(dxTagsEntity, context)
            : const <int, String>{};
        if (!mounted || generation != _searchGeneration) return;

        if (tagMap != null || dxTagMap != null) {
          _songTagInfoCache.clear();
          filteredResults = filteredResults.where((song) {
            final String songTitle = song.basicInfo.title;
            final String sheetType;
            if (song.type == 'DX') {
              sheetType = 'dx';
            } else if (_isUtageSong(song)) {
              // UTAGE 歌曲通常是 6 位 ID，也兼容 type 直接标记为 UTAGE 的数据。
              sheetType = 'utage';
            } else {
              sheetType = 'std';
            }

            final tagInfoList = <String>[];
            var matched = false;
            for (final i in _selectedDifficultyIndices(song)) {
              if (i >= song.level.length) continue;
              final sheetDifficulty = _getDifficultyByIndexForSong(song, i);
              final difficultyDisplayName =
                  _getDifficultyDisplayNameForSong(song, i);
              final key = '$songTitle|$sheetType|$sheetDifficulty';

              final tagNames = <String>{};
              if (tagMap != null && selectedTagSet.isNotEmpty) {
                final tagIds = tagMap[key];
                if (tagIds != null && tagIds.isNotEmpty) {
                  for (final tagId in tagIds) {
                    if (!selectedTagSet.contains(tagId)) continue;
                    matched = true;
                    final tagName = tagIdToNameMap[tagId];
                    if (tagName != null) tagNames.add(tagName);
                  }
                }
              }
              if (dxTagMap != null && selectedDxTagSet.isNotEmpty) {
                final dxTagIds = dxTagMap[key];
                if (dxTagIds != null && dxTagIds.isNotEmpty) {
                  for (final tagId in dxTagIds) {
                    if (!selectedDxTagSet.contains(tagId)) continue;
                    matched = true;
                    final tagName = dxTagIdToNameMap[tagId];
                    if (tagName != null) tagNames.add(tagName);
                  }
                }
              }

              if (tagNames.isNotEmpty) {
                tagInfoList
                    .add('${difficultyDisplayName}：${tagNames.join('、')}');
              }
            }

            if (tagInfoList.isNotEmpty) {
              _songTagInfoCache[songTitle] = tagInfoList;
            }
            return matched;
          }).toList();
        } else {
          filteredResults = [];
        }
      }

      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _appliedDifficultyConstantFilter = difficultyFilter;
        _appliedAnyConstantSelection = anySelection;
        // 结果真的变了才重播入场动画，同样的结果原地不动
        if (!_sameResults(_allSearchResults, filteredResults)) {
          _resultsRevision++;
        }
        _allSearchResults = filteredResults;
        _totalItems = filteredResults.length;
        _totalPages = (_totalItems + _pageSize - 1) ~/ _pageSize; // 计算总页数
        _currentPage = 1; // 重置到第一页
        _updateCurrentPageResults(); // 更新当前页结果
        _isSearching = false;
      });
      if (recordHistory && query.isNotEmpty) {
        try {
          await _historyStore.remember(query);
          unawaited(_reloadSearchHistory());
        } catch (e) {
          debugPrint('保存搜索历史失败: $e');
        }
      }
    } catch (e) {
      if (!mounted || generation != _searchGeneration) return;
      setState(() {
        _errorMessage = ErrorRecovery.inline(e, context.l10n,
            fallback: context.l10n.helpSearchTitle, steps: context.l10n.helpSearch);
        _isSearching = false;
      });
    }
  }

  bool _sameResults(List<dynamic> a, List<dynamic> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].id != b[i].id) return false;
    }
    return true;
  }

  // 更新当前页的结果
  void _updateCurrentPageResults() {
    int startIndex = (_currentPage - 1) * _pageSize;
    int endIndex = startIndex + _pageSize;
    if (endIndex > _totalItems) {
      endIndex = _totalItems;
    }
    _currentPageResults = _allSearchResults.sublist(startIndex, endIndex);
  }

  // 切换到指定页码
  void _goToPage(int page) {
    if (page < 1) page = 1;
    if (page > _totalPages) page = _totalPages;
    setState(() {
      _currentPage = page;
      _updateCurrentPageResults();
    });
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
  }

  // 防抖搜索
  void _debouncedSearch(String query) {
    _searchGeneration++;
    setState(() {});
    // 取消之前的定时器
    _searchTimer?.cancel();

    // 设置新的定时器，1000毫秒后执行搜索
    _searchTimer = Timer(const Duration(milliseconds: 1000), () {
      _performSearch(query);
    });
  }

  // 执行筛选搜索
  void _performFilteredSearch() {
    _submitSearch(_searchController.text);
  }

  // 防抖筛选
  void _debouncedFilter() {
    _searchGeneration++;
    // 取消之前的定时器
    _searchTimer?.cancel();

    // 设置新的定时器，1000毫秒后执行筛选
    _searchTimer = Timer(const Duration(milliseconds: 1000), () {
      // 即使没有输入内容也执行搜索
      _performSearch(_searchController.text);
    });
  }

  void _submitSearch(String query) {
    _searchTimer?.cancel();
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(_performSearch(query));
  }

  void _onSearchInteractionChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _reloadSearchHistory() async {
    final revision = ++_historyRevision;
    try {
      final history = await _historyStore.load();
      if (mounted && revision == _historyRevision) {
        setState(() => _inlineSearchHistory = history);
      }
    } catch (error) {
      debugPrint('加载搜索历史失败: $error');
    }
  }

  Future<void> _removeSearchHistory([String? query]) async {
    try {
      if (query == null) {
        await _historyStore.clear();
      } else {
        await _historyStore.remove(query);
      }
      await _reloadSearchHistory();
    } catch (error) {
      debugPrint('清理搜索历史失败: $error');
    }
  }

  Widget _buildInlineSearchHistory() {
    if (_inlineSearchHistory.isEmpty || _hasSearchCriteria) {
      return const SizedBox.shrink();
    }
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(context.l10n.flowRecentSearches,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurfaceVariant)),
              ),
              TextButton(
                onPressed: () => _removeSearchHistory(),
                style: TextButton.styleFrom(
                    minimumSize: const Size(44, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 8)),
                child: Text(context.l10n.featureClear,
                    style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final query in _inlineSearchHistory)
                InputChip(
                  label:
                      Text(query, maxLines: 1, overflow: TextOverflow.ellipsis),
                  labelStyle: const TextStyle(fontSize: 13),
                  backgroundColor: Colors.transparent,
                  side: BorderSide(color: scheme.outlineVariant),
                  shape: const StadiumBorder(),
                  deleteIconColor: scheme.onSurfaceVariant,
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    _searchController.value = TextEditingValue(
                      text: query,
                      selection: TextSelection.collapsed(offset: query.length),
                    );
                    _submitSearch(query);
                  },
                  onDeleted: () => _removeSearchHistory(query),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchEntry(double fontSize, double hintFontSize) =>
      SongSearchEntry(
        controller: _searchController,
        focusNode: _inlineSearchFocus,
        searchScope: _searchScope,
        fontSize: fontSize,
        hintFontSize: hintFontSize,
        onChanged: (query) {
          setState(() {});
          _debouncedSearch(query);
        },
        onSubmitted: _submitSearch,
      );

  Widget _filterArrow(bool open, double screenWidth) => AnimatedRotation(
        turns: open ? 0.5 : 0,
        duration: AppDesignTokens.motion(context, AppDesignTokens.fastMotion),
        curve: Curves.easeOut,
        child: Icon(Icons.expand_more, size: screenWidth * 0.04),
      );

  Widget _buildFilterExpansion({
    required bool visible,
    required Widget child,
  }) {
    return AnimatedSize(
      duration: AppDesignTokens.motion(context, AppDesignTokens.mediumMotion),
      curve: AppDesignTokens.emphasizedCurve,
      alignment: Alignment.topCenter,
      child: visible ? child : const SizedBox(width: double.infinity),
    );
  }

  void _resetSearchResultState({String? error}) {
    _allSearchResults = [];
    _currentPageResults = [];
    _currentPage = 1;
    _totalItems = 0;
    _totalPages = 0;
    _isSearching = false;
    _errorMessage = error;
    _appliedDifficultyConstantFilter = null;
    _appliedAnyConstantSelection = null;
  }

  /// 动态定数提示文案（无数据时回落通用示例，绝不硬编码上下限）。
  String _constantHintForBound(ChartConstantBound? bound) {
    final l10n = context.l10n;
    if (bound == null) return l10n.songConstantFallbackHint;
    return l10n.songConstantRangeHint(bound.minText, bound.maxText);
  }

  /// 同步任意难度输入框的解析结果、未完成态与超范围提示（绝不改写输入框文本）。
  void _syncAnyConstantState({required bool fromCommit}) {
    final raw = _anyLevelController.text;
    if (raw.trim().isEmpty) {
      _anyConstantSelection = null;
      _anyConstantError = null;
      _anyConstantWarning = null;
      _anyConstantIncomplete = false;
      return;
    }
    try {
      final selection = ConstantSelection.parse(raw);
      _anyConstantSelection = selection;
      _anyConstantError = null;
      _anyConstantIncomplete = false;
      final bound = _constantStats?.allCharts;
      _anyConstantWarning = (bound != null && selection.exceedsBound(bound))
          ? context.l10n.songConstantOutOfRange(bound.minText, bound.maxText)
          : null;
    } on FormatException catch (error) {
      _anyConstantSelection = null;
      _anyConstantWarning = null;
      final incomplete =
          !fromCommit && ConstantSelection.isPotentiallyIncomplete(raw);
      _anyConstantIncomplete = incomplete;
      _anyConstantError = (fromCommit || !incomplete) ? error.message : null;
    }
  }

  DifficultyConstantFilter _readDifficultyConstants() =>
      DifficultyConstantFilter.fromInputs(
        {
          for (final entry in _difficultyLevelControllers.entries)
            entry.key: entry.value.text,
        },
        stats: _constantStats,
      );

  void _setConstantFilterMode(_ConstantFilterMode mode) {
    if (_constantFilterMode == mode) return;
    FocusManager.instance.primaryFocus?.unfocus();
    _searchTimer?.cancel();
    setState(() {
      _constantFilterMode = mode;
      if (mode == _ConstantFilterMode.perDifficulty) {
        _difficultyConstantFilter = _readDifficultyConstants();
      } else {
        _syncAnyConstantState(fromCommit: true);
      }
    });
    unawaited(_performSearch(_searchController.text));
  }

  void _onAnyConstantChanged() {
    _searchTimer?.cancel();
    ++_searchGeneration;
    setState(() {
      _anyConstantShowError = false;
      _syncAnyConstantState(fromCommit: false);
      if (_anyConstantError != null) {
        _resetSearchResultState(error: context.l10n.songConstantFixInputFirst);
      } else if (_anyConstantIncomplete) {
        // 输入尚处于编辑中途（如 `13.`、`13.7,`、`13.4-`），不立即判定为最终错误也不清空结果。
        _errorMessage = null;
        _isSearching = false;
      } else if (!_hasSearchCriteria) {
        _resetSearchResultState();
      } else {
        _errorMessage = null;
        _isSearching = true;
      }
    });
    if (_anyConstantError == null && !_anyConstantIncomplete) {
      _debouncedFilter();
    }
  }

  void _onDifficultyConstantChanged(int changedIndex) {
    _searchTimer?.cancel();
    ++_searchGeneration; // 输入尚未完成时，旧请求也不能再发布结果。
    setState(() {
      _difficultyShowErrors.remove(changedIndex);
      _difficultyConstantFilter = _readDifficultyConstants();
      final onlyIncomplete = !_difficultyConstantFilter.isValid &&
          _difficultyConstantFilter.errors.keys.every(
            (key) =>
                _difficultyConstantFilter.incompleteDifficulties
                    .contains(key) &&
                !_difficultyShowErrors.contains(key),
          );
      if (!_difficultyConstantFilter.isValid && !onlyIncomplete) {
        _resetSearchResultState(
            error:
                context.l10n.flowCorrectTheDifficultyCombinationConstantsFirst);
      } else if (onlyIncomplete) {
        _errorMessage = null;
        _isSearching = false;
      } else if (!_hasSearchCriteria) {
        _resetSearchResultState();
      } else {
        _errorMessage = null;
        _isSearching = true;
      }
    });
    if (_difficultyConstantFilter.isValid) _debouncedFilter();
  }

  void _clearActiveLevelFilter() {
    setState(() {
      if (_constantFilterMode == _ConstantFilterMode.perDifficulty) {
        _difficultyShowErrors.clear();
        for (final controller in _difficultyLevelControllers.values) {
          controller.clear();
        }
        _difficultyConstantFilter = _readDifficultyConstants();
      } else {
        _anyLevelController.clear();
        _anyConstantSelection = null;
        _appliedAnyConstantSelection = null;
        _anyConstantError = null;
        _anyConstantWarning = null;
        _anyConstantIncomplete = false;
        _anyConstantShowError = false;
      }
    });
    _performFilteredSearch();
  }

  /// 打开定数可视化多选底部面板（按整数分组，只显示曲库实际存在的定数）。
  Future<void> _showConstantPickerSheet({int? difficultyIndex}) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final isPerDiff = difficultyIndex != null;
    final bound = isPerDiff
        ? _constantStats?.forDifficulty(difficultyIndex)
        : _constantStats?.allCharts;
    if (bound == null || bound.availableTenths.isEmpty) {
      AppToast.show(context.l10n.songConstantNoOptions,
          tone: AppToastTone.info);
      return;
    }

    final initialSelection = isPerDiff
        ? _difficultyConstantFilter.selections[difficultyIndex]
        : _anyConstantSelection;
    final initialSelected = initialSelection?.matchedTenths(bound.availableTenths) ??
        const <int>{};
    final title = isPerDiff
        ? context.l10n.songConstantSelectForDifficulty(
            ChartDifficulty.labelOf(difficultyIndex),
          )
        : context.l10n.songConstantSelectAction;
    final accentColor = isPerDiff
        ? (difficultyIndex == ChartDifficulty.utage
            ? AppColors.utageAccent(brightness: Theme.of(context).brightness)
            : ColorUtil.getCardColor(difficultyIndex))
        : Theme.of(context).colorScheme.primary;

    final picked = await showModalBottomSheet<List<int>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppSurfaces.card(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDesignTokens.radiusLarge),
        ),
      ),
      builder: (_) => _ConstantMultiPickerSheet(
        title: title,
        bound: bound,
        initialSelected: initialSelected,
        accentColor: accentColor,
      ),
    );
    if (!mounted || picked == null) return;
    final formatted = ConstantSelection.formatTenthsList(picked);
    setState(() {
      if (isPerDiff) {
        final controller = _difficultyLevelControllers[difficultyIndex]!;
        controller.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
        _difficultyShowErrors.add(difficultyIndex);
        _difficultyConstantFilter = _readDifficultyConstants();
      } else {
        _anyLevelController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
        _anyConstantShowError = true;
        _syncAnyConstantState(fromCommit: true);
      }
    });
    _performFilteredSearch();
  }

  /// 生成任意难度模式在筛选胶囊和标题栏的简洁摘要文案。
  String? _anyConstantSummary() {
    final text = _anyLevelController.text.trim();
    if (text.isEmpty) return null;
    final selection = _anyConstantSelection;
    if (selection == null) return text;
    final count = selection.displayCount(_constantStats?.allCharts?.availableTenths);
    if (selection.ranges.length <= 2 && selection.format().length <= 14) {
      return selection.format();
    }
    return context.l10n.songConstantSelectedCount(count.toString());
  }

  /// 生成按难度组合模式在筛选胶囊的简洁摘要文案。
  String? _perDifficultySummary() {
    if (!_difficultyConstantFilter.hasInput) return null;
    final active = _difficultyConstantFilter.activeDifficulties.toList()..sort();
    if (active.length == 1) {
      final index = active.first;
      final selection = _difficultyConstantFilter.selections[index];
      final label = ChartDifficulty.labelOf(index);
      if (selection != null &&
          selection.ranges.length == 1 &&
          selection.format().length <= 10) {
        return '$label ${selection.format()}';
      }
      final count = selection?.displayCount(
            _constantStats?.forDifficulty(index)?.availableTenths,
          ) ??
          1;
      return '$label · ${context.l10n.songConstantSelectedCount(count.toString())}';
    }
    return '${context.l10n.flowByDifficulty} · ${context.l10n.songConstantSelectedCount(active.length.toString())}';
  }

  /// 按难度组合：每个难度一行，左边是带难度色的标签，中间按动态范围提示输入，右边提供可视化多选按钮。
  Widget _buildDifficultyConstantFields() {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final utageActive = _difficultyConstantFilter.hasUtageInput;
    final standardActive = _difficultyConstantFilter.hasStandardInput;
    final hintStyle =
        TextStyle(fontSize: 12, height: 1.4, color: scheme.onSurfaceVariant);
    final motion = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);

    Widget row(int index) {
      final enabled =
          index == ChartDifficulty.utage ? !standardActive : !utageActive;
      final controller = _difficultyLevelControllers[index]!;
      final focusNode = _difficultyLevelFocusNodes[index]!;
      final rawError = _difficultyConstantFilter.errors[index];
      final isIncomplete =
          _difficultyConstantFilter.incompleteDifficulties.contains(index);
      final showError =
          rawError != null && (!isIncomplete || _difficultyShowErrors.contains(index));
      final warning = showError
          ? null
          : _difficultyConstantFilter.outOfRangeWarnings[index];
      final bound = _constantStats?.forDifficulty(index);
      final color = index == ChartDifficulty.utage
          ? AppColors.utageAccent(brightness: brightness)
          : ColorUtil.getCardColor(index);
      final foreground =
          ThemeData.estimateBrightnessForColor(color) == Brightness.dark
              ? Colors.white
              : Colors.black87;
      final label = ChartDifficulty.labelOf(index);
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AnimatedOpacity(
              duration: motion,
              opacity: enabled ? 1 : 0.42,
              child: AnimatedContainer(
                duration: motion,
                height: 46,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppSurfaces.inset(context),
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                  border: Border.all(
                    color: showError
                        ? scheme.error
                        : warning != null
                            ? AppColors.warningOrange(brightness)
                            : controller.text.isNotEmpty
                                ? color
                                : Colors.transparent,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 92,
                      alignment: Alignment.center,
                      color: color,
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: foreground,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        key: ValueKey('difficulty-constant-$index'),
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        keyboardType: TextInputType.text,
                        textInputAction: TextInputAction.search,
                        scrollPadding: EdgeInsets.fromLTRB(24, 24, 24,
                            MediaQuery.viewInsetsOf(context).bottom + 24),
                        onChanged: (_) => _onDifficultyConstantChanged(index),
                        onSubmitted: (_) {
                          setState(() {
                            _difficultyShowErrors.add(index);
                            _difficultyConstantFilter =
                                _readDifficultyConstants();
                          });
                          _performFilteredSearch();
                        },
                        style: AppTheme.number(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          hintText: _constantHintForBound(bound),
                          hintStyle: TextStyle(
                            fontSize: 12,
                            color: scheme.onSurfaceVariant,
                          ),
                          isDense: true,
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 10),
                        ),
                      ),
                    ),
                    if (controller.text.isNotEmpty)
                      IconButton(
                        tooltip: context.l10n
                            .flowClearP0Constant((label).toString()),
                        visualDensity: VisualDensity.compact,
                        onPressed: () {
                          controller.clear();
                          _onDifficultyConstantChanged(index);
                        },
                        icon: const Icon(Icons.close_rounded, size: 17),
                      ),
                    IconButton(
                      tooltip: context.l10n.songConstantSelectForDifficulty(label),
                      visualDensity: VisualDensity.compact,
                      onPressed: enabled && bound != null
                          ? () => _showConstantPickerSheet(
                                difficultyIndex: index,
                              )
                          : null,
                      icon: Icon(
                        Icons.grid_view_rounded,
                        size: 18,
                        color: enabled && bound != null
                            ? scheme.primary
                            : scheme.onSurfaceVariant.withValues(alpha: 0.45),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedSize(
              duration: motion,
              alignment: Alignment.topCenter,
              child: showError
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                      child: Text(rawError,
                          style: TextStyle(
                              fontSize: 12, height: 1.35, color: scheme.error)),
                    )
                  : warning != null
                      ? Padding(
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                          child: Text(warning,
                              style: TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: AppColors.warningOrange(brightness))),
                        )
                      : const SizedBox(width: double.infinity),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.l10n.flowEveryEnteredDifficultyMustMatchBlankFields,
            style: hintStyle),
        const SizedBox(height: 2),
        Text(context.l10n.songConstantMultiHint, style: hintStyle),
        for (final index in ChartDifficulty.indices)
          if (index != ChartDifficulty.utage) row(index),
        if (ChartDifficulty.indices.contains(ChartDifficulty.utage)) ...[
          const SizedBox(height: 6),
          AnimatedSize(
            duration: motion,
            alignment: Alignment.topCenter,
            child: utageActive || standardActive
                ? Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      utageActive
                          ? context.l10n.flowUTAGEIsFilledInSoNormalDifficulties
                          : context
                              .l10n.flowNormalDifficultiesAreFilledInSoUTAGE,
                      style: hintStyle.copyWith(color: scheme.primary),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),
          row(ChartDifficulty.utage),
        ],
      ],
    );
  }

  Widget _buildLevelFilter(double screenWidth, double screenHeight) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    // 生成已选内容文本
    String selectedLevelText = '';
    if (_constantFilterMode == _ConstantFilterMode.perDifficulty) {
      selectedLevelText = _difficultyConstantFilter.activeDifficulties
          .map(
            (index) =>
                '${ChartDifficulty.labelOf(index)} ${_difficultyLevelControllers[index]!.text.trim()}',
          )
          .join(' · ');
    } else {
      selectedLevelText = _anyConstantSummary() ?? '';
    }
    final allBound = _constantStats?.allCharts;
    final showAnyError = _anyConstantError != null &&
        (!_anyConstantIncomplete || _anyConstantShowError);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _showLevelFilter = !_showLevelFilter;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowConstantFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (selectedLevelText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: MarqueeText(
                              text: selectedLevelText,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showLevelFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showLevelFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedChoiceBar<_ConstantFilterMode>(
                  values: _ConstantFilterMode.values,
                  value: _constantFilterMode,
                  label: (mode) => mode == _ConstantFilterMode.anyChart
                      ? context.l10n.flowAnyDifficulty
                      : context.l10n.flowDifficultyCombination,
                  onChanged: _setConstantFilterMode,
                ),
                if (_constantFilterMode == _ConstantFilterMode.anyChart) ...[
                  const SizedBox(height: 10),
                  _buildQuickLevels(),
                ],
                Row(
                  children: [
                    if (_constantFilterMode == _ConstantFilterMode.anyChart)
                      TextButton.icon(
                        onPressed: allBound == null
                            ? null
                            : () => _showConstantPickerSheet(),
                        icon: const Icon(Icons.grid_view_rounded, size: 16),
                        label: Text(context.l10n.songConstantSelectAction),
                      ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _hasActiveLevelFilter
                          ? _clearActiveLevelFilter
                          : null,
                      icon: const Icon(Icons.clear, size: 16),
                      label: Text(context.l10n.flowClearConstants),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: AppDesignTokens.motion(
                      context, AppDesignTokens.mediumMotion),
                  curve: AppDesignTokens.emphasizedCurve,
                  alignment: Alignment.topCenter,
                  child: FadeSwitcher(
                    value: _constantFilterMode,
                    sizeFollowsCurrent: true,
                    alignment: Alignment.topCenter,
                    child: _constantFilterMode ==
                            _ConstantFilterMode.perDifficulty
                        ? _buildDifficultyConstantFields()
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppSurfaces.inset(context),
                                  borderRadius: BorderRadius.circular(
                                      AppDesignTokens.radiusSmall),
                                  border: Border.all(
                                    color: showAnyError
                                        ? scheme.error
                                        : _anyConstantWarning != null
                                            ? AppColors.warningOrange(
                                                brightness)
                                            : _anyLevelController.text
                                                    .isNotEmpty
                                                ? scheme.primary
                                                : Colors.transparent,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        key: const ValueKey(
                                            'any-difficulty-constant'),
                                        controller: _anyLevelController,
                                        focusNode: _anyLevelFocus,
                                        keyboardType: TextInputType.text,
                                        textInputAction: TextInputAction.search,
                                        scrollPadding: EdgeInsets.fromLTRB(
                                            24,
                                            24,
                                            24,
                                            MediaQuery.viewInsetsOf(context)
                                                    .bottom +
                                                24),
                                        style: AppTheme.number(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w600,
                                          color: scheme.onSurface,
                                        ),
                                        decoration: InputDecoration(
                                          hintText:
                                              _constantHintForBound(allBound),
                                          hintStyle: TextStyle(
                                            fontSize: 12.5,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                          isDense: true,
                                          filled: false,
                                          border: InputBorder.none,
                                          enabledBorder: InputBorder.none,
                                          focusedBorder: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 12),
                                        ),
                                        onChanged: (_) =>
                                            _onAnyConstantChanged(),
                                        onSubmitted: (_) {
                                          setState(() {
                                            _anyConstantShowError = true;
                                            _syncAnyConstantState(
                                                fromCommit: true);
                                          });
                                          _performFilteredSearch();
                                        },
                                      ),
                                    ),
                                    if (_anyLevelController.text.isNotEmpty)
                                      IconButton(
                                        tooltip:
                                            context.l10n.flowClearConstants,
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () {
                                          _anyLevelController.clear();
                                          _onAnyConstantChanged();
                                        },
                                        icon: const Icon(Icons.close_rounded,
                                            size: 18),
                                      ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                context.l10n.songConstantMultiHint,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.4,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              if (showAnyError)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    _anyConstantError!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color: scheme.error,
                                    ),
                                  ),
                                )
                              else if (_anyConstantWarning != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    _anyConstantWarning!,
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.35,
                                      color:
                                          AppColors.warningOrange(brightness),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 构建物量筛选组件
  Widget _buildNotesFilter(double screenWidth, double screenHeight) {
    // 生成已选内容文本
    String selectedNotesText = '';
    if (_minNotesController.text.isNotEmpty ||
        _maxNotesController.text.isNotEmpty) {
      selectedNotesText =
          '${_minNotesController.text.isEmpty ? '0' : _minNotesController.text} - ${_maxNotesController.text.isEmpty ? context.l10n.flowAny : _maxNotesController.text}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _showNotesFilter = !_showNotesFilter;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowNoteCountFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (selectedNotesText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedNotesText,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showNotesFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showNotesFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minNotesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: context.l10n.flowMinimumNotes,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    ),
                    onChanged: (value) {
                      _debouncedFilter();
                    },
                  ),
                ),
                const Text(' - '),
                Expanded(
                  child: TextField(
                    controller: _maxNotesController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: context.l10n.flowMaximumNotes,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    ),
                    onChanged: (value) {
                      _debouncedFilter();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 构建 BPM 筛选组件
  Widget _buildBpmFilter(double screenWidth, double screenHeight) {
    // 生成已选内容文本
    String selectedBpmText = '';
    if (_minBpmController.text.isNotEmpty ||
        _maxBpmController.text.isNotEmpty) {
      selectedBpmText =
          '${_minBpmController.text.isEmpty ? '0' : _minBpmController.text} - ${_maxBpmController.text.isEmpty ? context.l10n.flowAny : _maxBpmController.text}';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _showBpmFilter = !_showBpmFilter;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowBPMFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (selectedBpmText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedBpmText,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showBpmFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showBpmFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _minBpmController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: context.l10n.flowMinimumBPM,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    ),
                    onChanged: (value) {
                      _debouncedFilter();
                    },
                  ),
                ),
                const Text(' - '),
                Expanded(
                  child: TextField(
                    controller: _maxBpmController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: context.l10n.flowMaximumBPM,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(4.0),
                      ),
                      contentPadding:
                          EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                    ),
                    onChanged: (value) {
                      _debouncedFilter();
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 构建版本筛选组件
  Widget _buildVersionFilter(double screenWidth, double screenHeight) {
    // 生成已选内容文本
    String selectedVersionsText = _selectedVersions
        .map((v) => StringUtil.formatVersionWithFlag(v.name, v.extra))
        .join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _showVersionFilter = !_showVersionFilter;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowVersionFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (selectedVersionsText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedVersionsText,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showVersionFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showVersionFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
            child: Wrap(
              spacing: screenWidth * 0.02,
              runSpacing: screenHeight * 0.01,
              children: _versionList.map((version) {
                return FilterChip(
                  label: Text(
                    StringUtil.formatVersion2WithFlag(
                        version.name, version.extra),
                    style: TextStyle(fontSize: 12),
                  ),
                  selected: _selectedVersions.contains(version),
                  onSelected: (selected) {
                    setState(() {
                      _linkedVersion = null;
                      if (selected) {
                        _selectedVersions.add(version);
                      } else {
                        _selectedVersions.remove(version);
                      }
                    });
                    // 防抖筛选
                    _debouncedFilter();
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // 构建流派筛选组件
  Widget _buildGenreFilter(double screenWidth, double screenHeight) {
    // 生成已选内容文本
    String selectedGenresText = _selectedGenres.join(', ');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _showGenreFilter = !_showGenreFilter;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowGenreFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (selectedGenresText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedGenresText,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showGenreFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showGenreFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
            child: Wrap(
              spacing: screenWidth * 0.02,
              runSpacing: screenHeight * 0.01,
              children: _genreList.map((genre) {
                return FilterChip(
                  label: Text(
                    genre,
                    style: TextStyle(fontSize: 12),
                  ),
                  selected: _selectedGenres.contains(genre),
                  onSelected: (selected) {
                    setState(() {
                      if (selected) {
                        _selectedGenres.add(genre);
                      } else {
                        _selectedGenres.remove(genre);
                      }
                    });
                    // 防抖筛选
                    _debouncedFilter();
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  // 构建双区标签筛选组件（AWMC/自定义 与 DXRating 独立 ID 空间）
  Widget _buildTagFilter(double screenWidth, double screenHeight) {
    final scheme = Theme.of(context).colorScheme;
    final selectedNames = <String>[
      for (final tagId in _selectedTagIds)
        _tagIdToNameMap[tagId] ?? context.l10n.flowUnknownTag,
      for (final tagId in _selectedDxTagIds)
        _dxTagIdToNameMap[tagId] != null
            ? _tagName(_dxTagIdToNameMap[tagId]!)
            : context.l10n.flowUnknownTag,
    ];
    final selectedTagsText = selectedNames.join(', ');

    Widget buildSourceSection({
      required String sourceTitle,
      required List<TagGroupItem> groups,
      required Map<int, List<int>> idsByGroupId,
      required String Function(int tagId) labelOf,
      required List<int> selectedIds,
      bool addTopGap = false,
    }) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (addTopGap) SizedBox(height: screenHeight * 0.016),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            margin: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
              color: AppSurfaces.inset(context),
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
            ),
            child: Text(
              sourceTitle,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: scheme.primary,
              ),
            ),
          ),
          for (var groupIndex = 0; groupIndex < groups.length; groupIndex++)
            Builder(
              builder: (context) {
                final group = groups[groupIndex];
                // 查预建分组索引，避免每次构建遍历全量标签表
                final tagsInGroup = idsByGroupId[group.id] ?? const <int>[];
                if (tagsInGroup.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(
                        top: groupIndex == 0 ? 4 : screenHeight * 0.005,
                        bottom: screenHeight * 0.008,
                      ),
                      child: Text(
                        _tagName(group.localizedName),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: screenWidth * 0.02,
                      runSpacing: screenHeight * 0.008,
                      children: tagsInGroup.map((tagId) {
                        return NoRipple(
                          child: FilterChip(
                            label: Text(
                              labelOf(tagId),
                              style: const TextStyle(fontSize: 11),
                            ),
                            selected: selectedIds.contains(tagId),
                            onSelected: (selected) {
                              setState(() {
                                if (selected) {
                                  if (!selectedIds.contains(tagId)) {
                                    selectedIds.add(tagId);
                                  }
                                } else {
                                  selectedIds.remove(tagId);
                                }
                              });
                              _debouncedFilter();
                            },
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                );
              },
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () {
            setState(() {
              _showTagFilter = !_showTagFilter;
            });
          },
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.flowTagFilter,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSurface,
                        ),
                      ),
                      if (selectedTagsText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedTagsText,
                              style: TextStyle(
                                fontSize: 12,
                                color: scheme.onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showTagFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showTagFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenHeight * 0.01),
            child: _isLoadingTags
                ? Center(
                    child: Padding(
                      padding: EdgeInsets.all(screenHeight * 0.02),
                      child: ExpressiveLoadingIndicator.contained(
                          size: 48, color: scheme.onSurface),
                    ),
                  )
                : _tagGroups.isEmpty && _dxTagGroups.isEmpty
                    ? Center(
                        child: Padding(
                          padding: EdgeInsets.all(screenHeight * 0.02),
                          child: Text(
                            context.l10n.flowNoTagData,
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_tagGroups.isNotEmpty)
                            buildSourceSection(
                              sourceTitle: 'AWMC',
                              groups: _tagGroups,
                              idsByGroupId: _tagIdsByGroupId,
                              labelOf: (tagId) =>
                                  _tagIdToNameMap[tagId] ??
                                  context.l10n.flowUnknownTag,
                              selectedIds: _selectedTagIds,
                            ),
                          if (_dxTagGroups.isNotEmpty)
                            buildSourceSection(
                              sourceTitle: 'DXRating',
                              groups: _dxTagGroups,
                              idsByGroupId: _dxTagIdsByGroupId,
                              labelOf: (tagId) =>
                                  _dxTagIdToNameMap[tagId] != null
                                      ? _tagName(_dxTagIdToNameMap[tagId]!)
                                      : context.l10n.flowUnknownTag,
                              selectedIds: _selectedDxTagIds,
                              addTopGap: _tagGroups.isNotEmpty,
                            ),
                        ],
                      ),
          ),
        ),
      ],
    );
  }

  // 构建谱师筛选组件（点击弹出对话框，单选，支持搜索）
  Widget _buildCharterFilter(double screenWidth, double screenHeight) {
    final picker = _buildDialogFilterRow(
      screenWidth: screenWidth,
      label: context.l10n.flowCharterFilter,
      displayValue: _selectedCharter,
      placeholder: context.l10n.flowChooseACharter,
      dialogTitle: context.l10n.flowSelectCharter,
      searchHint: context.l10n.flowSearchCharters,
      dialogSearchHint: context.l10n.flowFilterByCharterName,
      optionsListenable: _charterOptions,
      onSelected: (value) {
        setState(() {
          if (_selectedCharter != value) _charterScope = _CharterScope.all;
          _selectedCharter = value;
        });
        _debouncedFilter();
      },
      onClear: () {
        setState(() {
          _selectedCharter = null;
          _charterScope = _CharterScope.all;
        });
        _debouncedFilter();
      },
    );
    final l10n = context.l10n;
    final hasSelectedProfile = _selectedCharter != null &&
        CharterCatalog.current.profile(_selectedCharter!) != null;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        picker,
        if (hasSelectedProfile) ...[
          const SizedBox(height: 6),
          AnimatedChoiceBar<_CharterScope>(
            compact: true,
            values: _CharterScope.values,
            value: _charterScope,
            label: (scope) => switch (scope) {
              _CharterScope.all => l10n.flowAll,
              _CharterScope.solo => l10n.charterSolo,
              _CharterScope.collaboration => l10n.charterCollaboration,
              _CharterScope.exact => l10n.charterExact,
            },
            onChanged: (scope) {
              setState(() => _charterScope = scope);
              _debouncedFilter();
            },
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PressScale(
              scale: 0.96,
              child: Material(
                color: AppSurfaces.inset(context),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => openCharterProfile(context, _selectedCharter!),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 14.5,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.charterEntry,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  // 构建曲师筛选组件（点击弹出对话框，单选，支持搜索）
  Widget _buildArtistFilter(double screenWidth, double screenHeight) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildDialogFilterRow(
          screenWidth: screenWidth,
          label: l10n.flowArtistFilter,
          displayValue: _selectedArtist,
          placeholder: l10n.flowChooseAnArtist,
          dialogTitle: l10n.flowSelectArtist,
          searchHint: l10n.flowSearchArtists,
          dialogSearchHint: l10n.flowFilterByArtistName,
          optionsListenable: _artistOptions,
          onSelected: (value) {
            setState(() => _selectedArtist = value);
            _debouncedFilter();
          },
          onClear: () {
            setState(() => _selectedArtist = null);
            _debouncedFilter();
          },
        ),
        if (_selectedArtist != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: PressScale(
              scale: 0.96,
              child: Material(
                color: AppSurfaces.inset(context),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: scheme.outlineVariant.withValues(alpha: 0.45),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => openArtistProfile(context, _selectedArtist!),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline_rounded,
                          size: 14.5,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          l10n.artistEntry,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 15,
                          color: scheme.primary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// 通用的「点击弹出对话框单选」筛选行
  Widget _buildDialogFilterRow({
    required double screenWidth,
    required String label,
    required String? displayValue,
    required String placeholder,
    required String dialogTitle,
    required String searchHint,
    required String dialogSearchHint,
    required ValueListenable<({bool loading, List<String> items})>
        optionsListenable,
    required ValueChanged<String?> onSelected,
    required VoidCallback onClear,
  }) {
    return InkWell(
      onTap: () => _showSingleSelectDialog(
        title: dialogTitle,
        searchHint: dialogSearchHint,
        selectedValue: displayValue,
        optionsListenable: optionsListenable,
        onSelected: onSelected,
        onClear: onClear,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      displayValue ?? placeholder,
                      style: TextStyle(
                        fontSize: 12,
                        color: displayValue != null
                            ? AppColors.linkBlue(Theme.of(context).brightness)
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (displayValue != null) ...[
                    const SizedBox(width: 4),
                    GestureDetector(
                      onTap: onClear,
                      child: Icon(Icons.close,
                          size: screenWidth * 0.04,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                    ),
                  ],
                  Icon(Icons.chevron_right,
                      size: screenWidth * 0.04,
                      color: Theme.of(context).colorScheme.onSurfaceVariant),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 弹出单选搜索对话框
  void _showSingleSelectDialog({
    required String title,
    required String searchHint,
    required String? selectedValue,
    required ValueListenable<({bool loading, List<String> items})>
        optionsListenable,
    required ValueChanged<String?> onSelected,
    required VoidCallback onClear,
  }) {
    showDialog<void>(
      context: context,
      builder: (_) => _SingleSelectSearchDialog(
        isCharter: identical(optionsListenable, _charterOptions),
        isArtist: identical(optionsListenable, _artistOptions),
        title: title,
        searchHint: searchHint,
        selectedValue: selectedValue,
        optionsListenable: optionsListenable,
        onSelected: onSelected,
        onClear: onClear,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BackgroundPageScaffold(
      title: widget.extraOnly
          ? context.l10n.featureInternationalSongLookup
          : context.l10n.featureSongLookup,
      actions: [
        if (_canReturnToOriginSearch)
          IconButton(
            tooltip: context.l10n.songSearchReturnToInitial,
            icon: const Icon(Icons.youtube_searched_for_rounded, size: 22),
            onPressed: _returnToOriginSearch,
          ),
      ],
      resizeToAvoidBottomInset: false,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    final media = MediaQuery.of(context);
    final bottomInset = media.padding.bottom;
    const gutter = AppDesignTokens.gutter;
    final scrollBottomPadding = gutter +
        bottomInset +
        (SearchInteractionPreferences.instance.avoidKeyboard
            ? media.viewInsets.bottom
            : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 仅固定顶部栏与搜索框；筛选胶囊栏与展开面板随纵向列表一起滚动。
        Padding(
          padding: const EdgeInsets.fromLTRB(gutter, 4, gutter, 8),
          child: _buildSearchEntry(15, 15),
        ),
        Expanded(
          child: CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 12),
                  child: _buildFilterPillRow(),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: gutter),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 展开、收起和切换筛选都带过渡。
                      AnimatedSize(
                        duration: AppDesignTokens.motion(
                            context, AppDesignTokens.mediumMotion),
                        curve: AppDesignTokens.emphasizedCurve,
                        alignment: Alignment.topCenter,
                        child: _activeFilter != null && _filterShown
                            ? Padding(
                                padding: const EdgeInsets.only(
                                    bottom: AppDesignTokens.cardGap),
                                child: AppCard(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 6, 16, 8),
                                  child: FadeSwitcher(
                                    value: _activeFilter!,
                                    sizeFollowsCurrent: true,
                                    alignment: Alignment.topCenter,
                                    child: _buildActiveFilter(),
                                  ),
                                ),
                              )
                            : const SizedBox(width: double.infinity),
                      ),
                      _buildInlineSearchHistory(),
                    ],
                  ),
                ),
              ),
              ..._buildResultSlivers(gutter),
              SliverToBoxAdapter(
                child: SizedBox(height: scrollBottomPadding),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _scopeLabel(SongSearchScope scope) => switch (scope) {
        SongSearchScope.all => context.l10n.songSearchScopeAll,
        SongSearchScope.titleAndAlias =>
          context.l10n.songSearchScopeTitleAndAlias,
        SongSearchScope.titleOnly => context.l10n.songSearchScopeTitleOnly,
        SongSearchScope.aliasOnly => context.l10n.songSearchScopeAliasOnly,
        SongSearchScope.version => context.l10n.songSearchScopeVersion,
      };

  Widget _buildScopeFilter(double screenWidth) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () => setState(() => _showScopeFilter = !_showScopeFilter),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        context.l10n.songSearchScope,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(left: screenWidth * 0.02),
                          child: Text(
                            _scopeLabel(_searchScope),
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                            overflow: TextOverflow.ellipsis,
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _filterArrow(_showScopeFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showScopeFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenWidth * 0.02),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final scope in const [
                  SongSearchScope.all,
                  SongSearchScope.titleAndAlias,
                  SongSearchScope.titleOnly,
                  SongSearchScope.aliasOnly,
                ])
                  FilterPill(
                    label: _scopeLabel(scope),
                    selected: _searchScope == scope,
                    onTap: () {
                      if (_searchScope == scope) return;
                      setState(() => _searchScope = scope);
                      // 切换搜索范围后立即触发防抖搜索。
                      _debouncedSearch(_searchController.text);
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _chartTypeOf(dynamic song) {
    // 宴会场谱面优先判定，避免按普通 ST/DX 归类。
    if (_isUtageSong(song)) return 'UTAGE';
    return song.type == 'DX' ? 'DX' : 'ST';
  }

  Widget _buildChartTypeFilter(double screenWidth) {
    final selectedText = _selectedChartTypes.join('、');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: () =>
              setState(() => _showChartTypeFilter = !_showChartTypeFilter),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Row(
                    children: [
                      Text(
                        '谱面类型',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.onSurface,
                        ),
                      ),
                      if (selectedText.isNotEmpty)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(left: screenWidth * 0.02),
                            child: Text(
                              selectedText,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                _filterArrow(_showChartTypeFilter, screenWidth),
              ],
            ),
          ),
        ),
        _buildFilterExpansion(
          visible: _showChartTypeFilter,
          child: Container(
            padding: EdgeInsets.symmetric(vertical: screenWidth * 0.02),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final chartType in _chartTypeOptions)
                  FilterPill(
                    label: chartType,
                    selected: _selectedChartTypes.contains(chartType),
                    onTap: () {
                      setState(() {
                        if (_selectedChartTypes.contains(chartType)) {
                          _selectedChartTypes.remove(chartType);
                        } else {
                          _selectedChartTypes.add(chartType);
                        }
                        // 按固定顺序排列展示，避免胶囊文本随点击顺序跳动。
                        _selectedChartTypes.sort((a, b) => _chartTypeOptions
                            .indexOf(a)
                            .compareTo(_chartTypeOptions.indexOf(b)));
                        _resetSearchResultState();
                      });
                      _performFilteredSearch();
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveFilter() {
    final size = Size(
        phoneLayoutWidth(context), MediaQuery.sizeOf(context).height);
    return switch (_activeFilter) {
      'chartType' => _buildChartTypeFilter(size.width),
      'scope' => _buildScopeFilter(size.width),
      'difficulty' => _buildDifficultyFilter(size.width),
      'level' => _buildLevelFilter(size.width, size.height),
      'notes' => _buildNotesFilter(size.width, size.height),
      'bpm' => _buildBpmFilter(size.width, size.height),
      'version' => _buildVersionFilter(size.width, size.height),
      'genre' => _buildGenreFilter(size.width, size.height),
      'tag' => _buildTagFilter(size.width, size.height),
      'charter' => _buildCharterFilter(size.width, size.height),
      'artist' => _buildArtistFilter(size.width, size.height),
      _ => const SizedBox.shrink(),
    };
  }

  // 等级快捷键（圆形胶囊，支持多选，与下方定数输入框按逗号分隔双向同步）
  Widget _buildQuickLevels() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selectedBg = theme.brightness == Brightness.dark
        ? scheme.inverseSurface
        : scheme.onSurface;
    final currentTokens = _constantFilterMode == _ConstantFilterMode.anyChart
        ? ConstantSelection.parseValidTokens(_anyLevelController.text)
        : const <DifficultyConstantRange>[];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final level in _quickLevels)
          Builder(builder: (context) {
            final target = _quickLevelRanges[level]!;
            final selected =
                currentTokens.any((range) => range.sameRange(target));
            return Semantics(
              button: true,
              selected: selected,
              label: context.l10n.flowLevelP0((level).toString()),
              onTap: () => _toggleQuickLevel(level),
              excludeSemantics: true,
              child: PressScale(
                scale: 0.92,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _toggleQuickLevel(level),
                  child: AnimatedContainer(
                    duration: AppDesignTokens.motion(
                        context, AppDesignTokens.fastMotion),
                    curve: Curves.easeOut,
                    constraints:
                        const BoxConstraints(minWidth: 48, minHeight: 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: selected ? selectedBg : AppSurfaces.inset(context),
                      borderRadius:
                          BorderRadius.circular(AppDesignTokens.radiusPill),
                    ),
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: AnimatedDefaultTextStyle(
                        duration: AppDesignTokens.motion(
                            context, AppDesignTokens.fastMotion),
                        style: AppTheme.number(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? scheme.onInverseSurface
                                : scheme.onSurface),
                        child: Text(level),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  String? _rangeText(TextEditingController min, TextEditingController max) {
    if (min.text.isEmpty && max.text.isEmpty) return null;
    return '${min.text}-${max.text}';
  }

  String? _countText(int count) =>
      count == 0 ? null : context.l10n.flowP0Items2((count).toString());

  // 筛选胶囊：点开后展开在下面，已选的条件直接显示在胶囊上
  Widget _buildFilterPillRow() {
    Widget pill(String key, String label, String? value) => Padding(
          padding: const EdgeInsets.only(right: 6),
          child: FilterPill(
            label: label,
            value: value,
            expanded: _activeFilter == key && _filterShown,
            onTap: () => _toggleFilter(key),
          ),
        );
    final String? levelText =
        _constantFilterMode == _ConstantFilterMode.perDifficulty
            ? _perDifficultySummary()
            : _anyConstantSummary();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppDesignTokens.gutter),
      child: Row(
        children: [
          pill(
            'chartType',
            '谱面类型',
            _selectedChartTypes.isEmpty ? null : _selectedChartTypes.join('、'),
          ),
          pill(
            'scope',
            context.l10n.songSearchScope,
            _searchScope == SongSearchScope.all
                ? null
                : _scopeLabel(_searchScope),
          ),
          pill('difficulty', context.l10n.flowDifficulty,
              _selectedDifficulties.join('、')),
          pill('level', context.l10n.flowConstant, levelText),
          pill('version', context.l10n.flowVersion,
              _countText(_selectedVersions.length)),
          pill('genre', context.l10n.flowGenre,
              _countText(_selectedGenres.length)),
          pill('bpm', 'BPM', _rangeText(_minBpmController, _maxBpmController)),
          pill('notes', context.l10n.flowNotes,
              _rangeText(_minNotesController, _maxNotesController)),
          pill(
              'tag',
              context.l10n.flowTags,
              _countText(_selectedTagIds.length + _selectedDxTagIds.length)),
          pill('charter', context.l10n.flowCharter, _selectedCharter),
          pill('artist', context.l10n.flowArtist, _selectedArtist),
        ],
      ),
    );
  }

  List<Widget> _buildResultSlivers(double gutter) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    Widget messageCard(Widget child) => SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          sliver: SliverToBoxAdapter(
            child: AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
              child: Center(child: child),
            ),
          ),
        );
    // 已有结果时留在原地，等新结果出来再替换，不切到转圈再切回来
    if (_isSearching && _allSearchResults.isEmpty) {
      return [
        messageCard(Column(
          children: [
            ExpressiveLoadingIndicator.contained(
                size: 48, color: scheme.onSurface),
            const SizedBox(height: 12),
            Text(context.l10n.flowSearching,
                style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant)),
          ],
        )),
      ];
    }
    if (_errorMessage != null) {
      final error = AppColors.errorRed(brightness);
      return [
        messageCard(Column(
          children: [
            Icon(Icons.error_outline, color: error, size: 40),
            const SizedBox(height: 12),
            Text(_errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: error)),
          ],
        )),
      ];
    }
    if (!_hasSearchCriteria) {
      return [
        messageCard(Text(
            _songCount == null
                ? context.l10n.flowEnterASearchKeyword
                : context.l10n
                    .flowP0SongsInTheLibraryEnterA((_songCount).toString()),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: scheme.onSurfaceVariant))),
      ];
    }

    final prefs = SearchInteractionPreferences.instance;
    final leftAction = prefs.leftSwipeAction;
    final rightAction = prefs.rightSwipeAction;
    final cardColor = AppSurfaces.card(context);
    final outlineBorder = Theme.of(context).brightness == Brightness.dark
        ? BorderSide.none
        : BorderSide(color: AppSurfaces.hairline(context));
    final count = _currentPageResults.length;

    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(gutter + 4, 0, gutter, 4),
        sliver: SliverToBoxAdapter(
          child: Row(
            children: [
              Expanded(
                child: Text(
                    context.l10n
                        .flowP0SongsFound15PerPage((_totalItems).toString()),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, color: scheme.onSurfaceVariant)),
              ),
              TextButton(
                onPressed: _resetAllFilters,
                style: TextButton.styleFrom(
                    minimumSize: const Size(44, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 8)),
                child: Text(context.l10n.flowReset,
                    style: const TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ),
      ),
      if (_allSearchResults.isEmpty)
        messageCard(Column(
          children: [
            Text(context.l10n.flowNoSongsMatchTheseFilters,
                style:
                    const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(context.l10n.flowTryAWiderConstantRangeOrClear,
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant)),
          ],
        ))
      else
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: gutter),
          sliver: SliverList.builder(
            itemCount: count,
            itemBuilder: (context, i) {
              final song = _currentPageResults[i];
              final isFirst = i == 0;
              final isLast = i == count - 1;
              final radius = BorderRadius.vertical(
                top: isFirst
                    ? const Radius.circular(AppDesignTokens.radiusCard)
                    : Radius.zero,
                bottom: isLast
                    ? const Radius.circular(AppDesignTokens.radiusCard)
                    : Radius.zero,
              );
              final row = _SwipeableSongRow(
                key: ValueKey(
                    'swipe-$_resultsRevision-$_currentPage-${song.id}-$i'),
                song: song,
                borderRadius: radius,
                cardColor: cardColor,
                leftAction: leftAction,
                rightAction: rightAction,
                onTriggerAction: (action) => _executeSwipeAction(song, action),
                child: _buildSongItem(song, showDivider: i > 0),
              );
              return DecoratedBox(
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: radius,
                  border: outlineBorder == BorderSide.none
                      ? null
                      : Border(
                          top: isFirst ? outlineBorder : BorderSide.none,
                          bottom: isLast ? outlineBorder : BorderSide.none,
                          left: outlineBorder,
                          right: outlineBorder,
                        ),
                ),
                child: AnimatedOpacity(
                  opacity: _isSearching ? 0.55 : 1,
                  duration: AppDesignTokens.motion(
                      context, AppDesignTokens.fastMotion),
                  child: EntranceAnimation(
                    key: ValueKey('$_resultsRevision-$_currentPage-${song.id}-$i'),
                    index: i,
                    stagger: const Duration(milliseconds: 25),
                    duration: const Duration(milliseconds: 320),
                    offset: const Offset(-10, 0),
                    child: row,
                  ),
                ),
              );
            },
          ),
        ),
      if (_totalPages > 1)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(gutter, 8, gutter, 0),
          sliver: SliverToBoxAdapter(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  tooltip: context.l10n.flowPrevious,
                  onPressed: _currentPage > 1
                      ? () => _goToPage(_currentPage - 1)
                      : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                const SizedBox(width: 12),
                Text('$_currentPage / $_totalPages',
                    style: AppTheme.number(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface)),
                const SizedBox(width: 12),
                IconButton.filledTonal(
                  tooltip: context.l10n.flowNext,
                  onPressed: _currentPage < _totalPages
                      ? () => _goToPage(_currentPage + 1)
                      : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
          ),
        ),
    ];
  }

  /// 执行歌曲条目的左右滑动快捷操作（带重入保护，复用现有弹窗与业务服务）。
  Future<void> _executeSwipeAction(
    dynamic song,
    SongSearchSwipeAction action,
  ) async {
    if (action == SongSearchSwipeAction.none || _executingSwipeAction) return;
    _executingSwipeAction = true;
    try {
      final songId = song.id.toString();
      final title = song.basicInfo.title.toString();
      final artist = song.basicInfo.artist.toString();
      final songType = song.type.toString();
      final isUtage = _isUtageSong(song);
      final dsList = List<num>.from(song.ds);
      final levelList = List<dynamic>.from(song.level);
      final chartCount = song.charts.length as int;
      final effectiveCount = chartCount > 0 ? chartCount : levelList.length;

      switch (action) {
        case SongSearchSwipeAction.none:
          break;
        case SongSearchSwipeAction.copyTitle:
          await Clipboard.setData(ClipboardData(text: title));
          if (!mounted) return;
          AppToast.show(context.l10n.flowCopiedToClipboard,
              tone: AppToastTone.success);
        case SongSearchSwipeAction.copySongId:
          await Clipboard.setData(ClipboardData(text: songId));
          if (!mounted) return;
          AppToast.show(context.l10n.flowCopiedToClipboard,
              tone: AppToastTone.success);
        case SongSearchSwipeAction.openDetail:
          _openSongDetail(song);
        case SongSearchSwipeAction.previewAudio:
          FocusManager.instance.primaryFocus?.unfocus();
          if (!mounted) return;
          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SongPlayPage(
                songId: songId,
                songTitle: title,
                songType: songType,
                songArtist: artist,
              ),
            ),
          );
        case SongSearchSwipeAction.favorite:
          await SongDetailPreferences.instance.load();
          if (!mounted) return;
          final defaultIdx = SongDetailPreferences.instance.openingDifficulty(
            songId,
            chartCount: effectiveCount > 0 ? effectiveCount : 1,
            isUtage: isUtage,
          );
          final charts = List<FavoriteChart>.generate(
            effectiveCount > 0 ? effectiveCount : 1,
            (index) => FavoriteChart(
              songId: songId,
              levelIndex: index,
              songTitle: title,
              level: index < levelList.length ? levelList[index].toString() : '',
              ds: index < dsList.length ? dsList[index].toDouble() : 0.0,
              songType: songType,
            ),
          );
          final safeIdx = defaultIdx.clamp(0, charts.length - 1);
          await showBookmarkFolderSelectorDialog(
            context,
            chart: charts[safeIdx],
            availableCharts: charts,
          );
        case SongSearchSwipeAction.nextPlay:
          final constants = dsList.map<String?>((v) => '$v').toList();
          final isTwoDiffUtage = isUtage && effectiveCount >= 2;
          final difficulties = isUtage
              ? List.generate(
                  effectiveCount > 0 ? effectiveCount : 1,
                  (index) => NextPlayDifficultyOption(
                    index: isTwoDiffUtage ? index : 0,
                    name: isTwoDiffUtage
                        ? ChartDifficulty.labelOf(index, isUtage: true)
                        : ChartDifficulty.utageLabel,
                    constant: index < constants.length ? constants[index] : null,
                  ),
                )
              : NextPlayDifficultyOption.standard(
                  count: effectiveCount > 0 ? effectiveCount : 5,
                  constants: constants,
                );
          if (!mounted) return;
          final added = await showNextPlayAddDialog(
            context,
            songId: songId,
            title: title,
            artist: artist,
            type: songType,
            coverId: int.tryParse(songId),
            difficulties: difficulties,
          );
          if (mounted && added) {
            AppToast.show(context.l10n.flowAddedToPlayNext,
                tone: AppToastTone.success);
          }
      }
    } finally {
      _executingSwipeAction = false;
    }
  }

  // 构建歌曲项
  Widget _buildSongItem(dynamic song, {required bool showDivider}) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final isUtage = song.id.toString().length == 6;
    final isSd = song.type == 'SD';
    final typeColors = isUtage
        ? AppColors.difficultyBadge(2, brightness)
        : (isSd
            ? AppColors.syncBadge(brightness)
            : AppColors.difficultyBadge(1, brightness));

    // 生成匹配信息
    final showMatchInfo = SearchInteractionPreferences.instance.showMatchInfo;
    List<Map<String, String>> matchInfo =
        showMatchInfo ? _getMatchInfo(song) : const [];

    // 获取标签信息
    List<String> tagInfoList = _getTagInfoForSong(song);
    final List<num> constants = List<num>.from(song.ds);
    final highlight =
        TextStyle(fontSize: 12, height: 1.35, color: scheme.primary);

    return InkWell(
      onTap: () => _openSongDetail(song),
      child: Container(
        decoration: BoxDecoration(
          border: showDivider
              ? Border(top: BorderSide(color: AppSurfaces.hairline(context)))
              : null,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
              child: CoverUtil.buildCoverWidget(song.id, 52),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      AppBadge(
                        text: isUtage
                            ? ChartDifficulty.utageLabel
                            : (isSd ? 'ST' : 'DX'),
                        background: typeColors.background,
                        foreground: typeColors.foreground,
                        fontSize: 10,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: MarqueeText(
                          text: song.basicInfo.title,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurface),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  MarqueeText(
                    text: song.basicInfo.artist,
                    style:
                        TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
                  ),
                  Text(
                    '#${song.id} · ${_versionLabel(song)} · ${song.basicInfo.genre}',
                    style:
                        TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
                  ),
                  // 定数小方块放在匹配信息上面，让匹配文本能占满整行
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: ChartConstantBadges(
                        constants: constants, isUtage: isUtage),
                  ),
                  // 匹配信息
                  for (final line in _mergeMatchInfo(matchInfo))
                    Text(line, style: highlight),
                  if (showMatchInfo && tagInfoList.isNotEmpty)
                    Text(
                      tagInfoList
                          .map((info) => info.replaceFirst('：', ' '))
                          .join('，'),
                      style: highlight,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Map<String, Set<int>> _ensureTagIndex(MaiTagsEntity tagsEntity) {
    if (identical(_indexedTagsEntity, tagsEntity)) {
      return _tagSongsIndex;
    }
    final map = <String, Set<int>>{};
    for (final tagSong in tagsEntity.tagSongs) {
      final key =
          '${tagSong.songId}|${tagSong.sheetType}|${tagSong.sheetDifficulty}';
      (map[key] ??= <int>{}).add(tagSong.tagId);
    }
    _indexedTagsEntity = tagsEntity;
    _tagSongsIndex = map;
    _tagNameIndexLocale = null;
    return map;
  }

  Map<int, String> _ensureTagNameIndex(
      MaiTagsEntity tagsEntity, BuildContext context) {
    final localeKey = Localizations.localeOf(context).toLanguageTag();
    if (identical(_indexedTagsEntity, tagsEntity) &&
        _tagNameIndexLocale == localeKey) {
      return _tagNameIndex;
    }
    _ensureTagIndex(tagsEntity);
    final names = <int, String>{};
    for (final tag in tagsEntity.tags) {
      final name = _tagName(tag.localizedName);
      // 自定义标签可能与 DXRating 标签同名，命中信息里只显示名称，所以加标记区分。
      names[tag.id] = CustomTagStore.instance.isCustomTagId(tag.id)
          ? context.l10n.customTagMarked(name)
          : name;
    }
    _tagNameIndex = names;
    _tagNameIndexLocale = localeKey;
    return names;
  }

  Map<String, Set<int>> _ensureDxTagIndex(MaiTagsEntity tagsEntity) {
    if (identical(_dxIndexedTagsEntity, tagsEntity)) {
      return _dxTagSongsIndex;
    }
    final map = <String, Set<int>>{};
    for (final tagSong in tagsEntity.tagSongs) {
      final key =
          '${tagSong.songId}|${tagSong.sheetType}|${tagSong.sheetDifficulty}';
      (map[key] ??= <int>{}).add(tagSong.tagId);
    }
    _dxIndexedTagsEntity = tagsEntity;
    _dxTagSongsIndex = map;
    _dxTagNameIndexLocale = null;
    return map;
  }

  Map<int, String> _ensureDxTagNameIndex(
      MaiTagsEntity tagsEntity, BuildContext context) {
    final localeKey = Localizations.localeOf(context).toLanguageTag();
    if (identical(_dxIndexedTagsEntity, tagsEntity) &&
        _dxTagNameIndexLocale == localeKey) {
      return _dxTagNameIndex;
    }
    _ensureDxTagIndex(tagsEntity);
    final names = <int, String>{};
    for (final tag in tagsEntity.tags) {
      names[tag.id] = _tagName(tag.localizedName);
    }
    _dxTagNameIndex = names;
    _dxTagNameIndexLocale = localeKey;
    return names;
  }

  // 获取歌曲的标签信息（合并显示 AWMC/自定义 与 DXRating 命中的标签）
  List<String> _getTagInfoForSong(dynamic song) {
    final tagsEntity = _cachedTagsEntity;
    final dxTagsEntity = _cachedDxTagsEntity;
    if ((tagsEntity == null || _selectedTagIds.isEmpty) &&
        (dxTagsEntity == null || _selectedDxTagIds.isEmpty)) {
      return const [];
    }

    final tagMap = tagsEntity != null && _selectedTagIds.isNotEmpty
        ? _ensureTagIndex(tagsEntity)
        : null;
    final tagIdToNameMap = tagsEntity != null && _selectedTagIds.isNotEmpty
        ? _ensureTagNameIndex(tagsEntity, context)
        : const <int, String>{};
    final selectedTagSet = Set<int>.from(_selectedTagIds);

    final dxTagMap = dxTagsEntity != null && _selectedDxTagIds.isNotEmpty
        ? _ensureDxTagIndex(dxTagsEntity)
        : null;
    final dxTagIdToNameMap =
        dxTagsEntity != null && _selectedDxTagIds.isNotEmpty
            ? _ensureDxTagNameIndex(dxTagsEntity, context)
            : const <int, String>{};
    final selectedDxTagSet = Set<int>.from(_selectedDxTagIds);

    final String songTitle = song.basicInfo.title;
    final String sheetType;
    if (song.type == 'DX') {
      sheetType = 'dx';
    } else if (_isUtageSong(song)) {
      sheetType = 'utage';
    } else {
      sheetType = 'std';
    }

    final tagInfoList = <String>[];
    // 只显示当前选中的难度；未选择时显示所有难度。
    for (final i in _selectedDifficultyIndices(song)) {
      if (i >= song.level.length) continue;
      final sheetDifficulty = _getDifficultyByIndexForSong(song, i);
      final key = '$songTitle|$sheetType|$sheetDifficulty';

      final tagNames = <String>{};
      if (tagMap != null) {
        final tagIds = tagMap[key];
        if (tagIds != null && tagIds.isNotEmpty) {
          for (final tagId in tagIds) {
            if (!selectedTagSet.contains(tagId)) continue;
            final tagName = tagIdToNameMap[tagId];
            if (tagName != null) tagNames.add(tagName);
          }
        }
      }
      if (dxTagMap != null) {
        final dxTagIds = dxTagMap[key];
        if (dxTagIds != null && dxTagIds.isNotEmpty) {
          for (final tagId in dxTagIds) {
            if (!selectedDxTagSet.contains(tagId)) continue;
            final tagName = dxTagIdToNameMap[tagId];
            if (tagName != null) tagNames.add(tagName);
          }
        }
      }

      if (tagNames.isNotEmpty) {
        final difficultyName = _getDifficultyDisplayNameForSong(song, i);
        tagInfoList.add('$difficultyName：${tagNames.join('、')}');
      }
    }

    return tagInfoList;
  }

  // 获取难度显示名称
  String _getDifficultyDisplayName(int index) {
    return ChartDifficulty.labelOf(index, fallback: 'Unknown');
  }

  String _getDifficultyDisplayNameForSong(dynamic song, int index) {
    return _isUtageSong(song)
        ? ChartDifficulty.utageLabel
        : _getDifficultyDisplayName(index);
  }

  String _getDifficultyByIndexForSong(dynamic song, int index) {
    return _isUtageSong(song) ? 'utage' : _getDifficultyByIndex(index);
  }

  /// 同一类匹配信息合并成一行，例如「定数：EXPERT 13.5，MASTER 14.2」。
  List<String> _mergeMatchInfo(List<Map<String, String>> infos) {
    final merged = <String, Set<String>>{};
    for (final info in infos) {
      final isChartValue = {'定数', '物量'}.contains(info['type']);
      final value = info['value']!;
      merged
          .putIfAbsent(info['type']!, () => <String>{})
          .add(isChartValue ? value.replaceFirst('：', ' ') : value);
    }
    return [
      for (final entry in merged.entries)
        '${entry.key}：${entry.value.join('，')}',
    ];
  }

  // 获取匹配信息
  List<Map<String, String>> _getMatchInfo(dynamic song) {
    List<Map<String, String>> matchInfos = [];
    String query = normalizeSongQuery(_searchController.text);
    bool hasQuery = query.isNotEmpty;

    // 难度筛选：显示歌曲实际命中的难度。
    if (_selectedDifficulties.isNotEmpty) {
      final matchedDifficulties = <String>{};
      for (final index in _selectedDifficultyIndices(song)) {
        if (index >= song.level.length) continue;
        matchedDifficulties.add(
          _getDifficultyDisplayNameForSong(song, index),
        );
      }
      for (final difficulty in matchedDifficulties) {
        matchInfos
            .add({'type': context.l10n.flowDifficulty, 'value': difficulty});
      }
    }

    // 定数区间筛选：显示通过筛选的难度和定数。
    if (_constantFilterMode == _ConstantFilterMode.perDifficulty) {
      final filter = _appliedDifficultyConstantFilter;
      if (filter != null) {
        final matches = <String>{};
        for (final index in filter.matchingChartIndices(song.ds,
            chartCount: song.charts.length, isUtage: _isUtageSong(song))) {
          matches.add(
              '${_getDifficultyDisplayNameForSong(song, index)}：${song.ds[index]}');
        }
        for (final value in matches) {
          matchInfos.add({'type': context.l10n.flowConstant, 'value': value});
        }
      }
    } else if (_appliedAnyConstantSelection != null) {
      final selection = _appliedAnyConstantSelection!;
      for (final index in _selectedDifficultyIndices(song)) {
        if (index >= song.ds.length || index >= song.level.length) continue;
        final level = song.ds[index];
        if (selection.contains(level)) {
          matchInfos.add({
            'type': context.l10n.flowConstant,
            'value': '${_getDifficultyDisplayNameForSong(song, index)}：$level',
          });
        }
      }
    }

    // 物量区间筛选：显示通过的难度与物量
    if (_minNotesController.text.isNotEmpty ||
        _maxNotesController.text.isNotEmpty) {
      int? minNotes = int.tryParse(_minNotesController.text);
      int? maxNotes = int.tryParse(_maxNotesController.text);
      if (minNotes == null && maxNotes != null) minNotes = 0;

      for (final i in _selectedDifficultyIndices(song)) {
        if (i >= song.level.length) continue;
        final chart = song.charts[i];
        if (chart.notes.isEmpty) continue;
        int total = chart.notes.fold(0, (sum, n) => sum + n);
        bool meetsMin = minNotes == null || total >= minNotes;
        bool meetsMax = maxNotes == null || total <= maxNotes;
        if (meetsMin && meetsMax) {
          matchInfos.add({
            'type': context.l10n.flowNotes,
            'value': '${_getDifficultyDisplayNameForSong(song, i)}：$total',
          });
        }
      }
    }

    // BPM 筛选：显示歌曲的 BPM
    if (_minBpmController.text.isNotEmpty ||
        _maxBpmController.text.isNotEmpty) {
      int? minBpm = int.tryParse(_minBpmController.text);
      int? maxBpm = int.tryParse(_maxBpmController.text);
      if (minBpm == null && maxBpm != null) minBpm = 0;

      int bpm = song.basicInfo.bpm;
      bool meetsMin = minBpm == null || bpm >= minBpm;
      bool meetsMax = maxBpm == null || bpm <= maxBpm;
      if (meetsMin && meetsMax) {
        matchInfos.add({'type': 'BPM', 'value': bpm.toString()});
      }
    }

    // 谱师筛选：列出歌曲中命中的谱师
    if (_selectedCharter != null) {
      for (final index in _selectedDifficultyIndices(song)) {
        if (index >= song.charts.length) continue;
        final chart = song.charts[index];
        if (_matchesCharter(song, index)) {
          matchInfos.add({
            'type': context.l10n.flowCharter,
            'value':
                '${ChartDifficulty.labelOf(index, isUtage: _isUtageSong(song))} ${chart.charter}'
          });
        }
      }
    }

    // 流派筛选：列出歌曲命中的流派（与筛选口径一致，兼容日文流派归一化）
    if (_selectedGenres.isNotEmpty) {
      final normalizedGenre = widget.extraOnly
          ? song.basicInfo.genre
          : GenreListConstant.normalizeGenre(song.basicInfo.genre);
      if (_selectedGenres.contains(normalizedGenre)) {
        matchInfos
            .add({'type': context.l10n.flowGenre, 'value': song.basicInfo.genre});
      }
    }

    // 版本筛选：显示歌曲命中的版本。
    if (_selectedVersions.contains(_versionOf(song))) {
      matchInfos.add({
        'type': context.l10n.flowVersion,
        'value': _versionLabel(song),
      });
    }

    // 曲师筛选：列出歌曲命中的曲师
    if (_selectedArtist != null &&
        song.basicInfo.artist.trim() == _selectedArtist!.trim()) {
      matchInfos.add(
          {'type': context.l10n.flowArtist, 'value': song.basicInfo.artist});
    }

    if (!hasQuery) return matchInfos;

    final includeAllFields = _searchScope == SongSearchScope.all;
    final includeTitle = _searchScope == SongSearchScope.all ||
        _searchScope == SongSearchScope.titleAndAlias ||
        _searchScope == SongSearchScope.titleOnly;
    final includeAlias = _searchScope == SongSearchScope.all ||
        _searchScope == SongSearchScope.titleAndAlias ||
        _searchScope == SongSearchScope.aliasOnly;
    final includeVersion =
        includeAllFields || _searchScope == SongSearchScope.version;

    // 检查歌曲ID匹配
    if (includeAllFields && song.id.toString().trim().toLowerCase() == query) {
      matchInfos
          .add({'type': context.l10n.flowSongID, 'value': song.id.toString()});
    }
    // 检查标题匹配（含假名/罗马音/拼音/模糊命中）
    if (includeTitle) {
      final title = song.basicInfo.title.toString();
      if (title.toLowerCase().contains(query)) {
        matchInfos.add({'type': context.l10n.flowSongTitle, 'value': title});
      } else {
        final fuzzyHint = describeFuzzySongTitleMatch(query, title);
        if (fuzzyHint != null) {
          matchInfos.add({
            'type': context.l10n.flowSongTitle,
            'value': fuzzyHint.isEmpty ? title : '$title ($fuzzyHint)',
          });
        }
      }
    }
    // 检查艺术家匹配
    if (includeAllFields &&
        song.basicInfo.artist.toLowerCase().contains(query)) {
      matchInfos.add(
          {'type': context.l10n.flowArtist2, 'value': song.basicInfo.artist});
    }
    // 检查BPM匹配
    if (includeAllFields && song.basicInfo.bpm.toString() == query) {
      matchInfos.add({'type': 'BPM', 'value': song.basicInfo.bpm.toString()});
    }
    // 检查谱师匹配
    if (includeAllFields) {
      for (final index in _selectedDifficultyIndices(song)) {
        if (index >= song.charts.length) continue;
        final chart = song.charts[index];
        if (CharterCatalog.current.searchText(song, index).contains(query)) {
          matchInfos.add({
            'type': context.l10n.flowCharter,
            'value':
                '${ChartDifficulty.labelOf(index, isUtage: _isUtageSong(song))} ${chart.charter}'
          });
        }
      }
    }
    // 检查流派匹配
    if (includeAllFields &&
        song.basicInfo.genre.toLowerCase().contains(query)) {
      matchInfos
          .add({'type': context.l10n.flowGenre, 'value': song.basicInfo.genre});
    }
    // 检查版本匹配（与匹配规则一致，支持版本范围及国服年号）
    if (includeVersion &&
        matchesSongVersionQuery(
          song.basicInfo.from,
          query,
          isExtra: SongFilterUtil.isExtra(song),
        )) {
      matchInfos.add({
        'type': context.l10n.flowVersion,
        'value': _versionLabel(song),
      });
    }
    // 检查别名匹配（含假名/罗马音/拼音/模糊命中）
    if (includeAlias) {
      final aliasMap = SongAliasManager.instance.aliases;
      final aliases = {
        ...?aliasMap[song.basicInfo.title],
        ...?aliasMap[song.title],
      };
      final matchingAliases = <String>[];
      for (final alias in aliases) {
        if (alias.toLowerCase().contains(query)) {
          matchingAliases.add(alias);
        } else {
          final fuzzyHint = describeFuzzySongTitleMatch(query, alias);
          if (fuzzyHint != null) {
            matchingAliases
                .add(fuzzyHint.isEmpty ? alias : '$alias ($fuzzyHint)');
          }
        }
      }
      if (matchingAliases.isNotEmpty) {
        matchInfos.add({
          'type': context.l10n.flowAlias,
          'value': matchingAliases.join('，')
        });
      }
    }
    // 检查物量匹配（任意难度的总音符数包含 query）
    if (includeAllFields) {
      for (final i in _selectedDifficultyIndices(song)) {
        if (i >= song.level.length) continue;
        final chart = song.charts[i];
        if (chart.notes.isEmpty) continue;
        int total = chart.notes.fold(0, (sum, n) => sum + n);
        if (total.toString().contains(query)) {
          matchInfos.add({
            'type': context.l10n.flowNotes,
            'value': '${_getDifficultyDisplayNameForSong(song, i)}：$total',
          });
          break; // 只显示第一个匹配的难度
        }
      }
    }
    return matchInfos;
  }

  // 根据难度索引获取难度名称（标签数据中使用的格式）
  String _getDifficultyByIndex(int index) {
    return ChartDifficulty.apiNameOf(index, fallback: 'unknown');
  }
}

/// 歌曲条目左右滑动快捷操作容器：局部维护滑动阈值视觉状态，不触发整页重建。
class _SwipeableSongRow extends StatefulWidget {
  final dynamic song;
  final BorderRadius borderRadius;
  final Color cardColor;
  final SongSearchSwipeAction leftAction;
  final SongSearchSwipeAction rightAction;
  final ValueChanged<SongSearchSwipeAction> onTriggerAction;
  final Widget child;

  const _SwipeableSongRow({
    super.key,
    required this.song,
    required this.borderRadius,
    required this.cardColor,
    required this.leftAction,
    required this.rightAction,
    required this.onTriggerAction,
    required this.child,
  });

  @override
  State<_SwipeableSongRow> createState() => _SwipeableSongRowState();
}

class _SwipeableSongRowState extends State<_SwipeableSongRow> {
  bool _reached = false;
  DismissDirection? _activeDirection;

  static IconData _iconFor(SongSearchSwipeAction action) => switch (action) {
        SongSearchSwipeAction.favorite => Icons.favorite_rounded,
        SongSearchSwipeAction.nextPlay => Icons.playlist_add_rounded,
        SongSearchSwipeAction.previewAudio => Icons.play_arrow_rounded,
        SongSearchSwipeAction.copyTitle => Icons.content_copy_rounded,
        SongSearchSwipeAction.copySongId => Icons.tag_rounded,
        SongSearchSwipeAction.openDetail => Icons.info_outline_rounded,
        SongSearchSwipeAction.none => Icons.block_rounded,
      };

  static String _labelFor(BuildContext context, SongSearchSwipeAction action) =>
      switch (action) {
        SongSearchSwipeAction.favorite =>
          context.l10n.songSearchSwipeActionFavorite,
        SongSearchSwipeAction.nextPlay =>
          context.l10n.songSearchSwipeActionNextPlay,
        SongSearchSwipeAction.previewAudio =>
          context.l10n.songSearchSwipeActionPreview,
        SongSearchSwipeAction.copyTitle =>
          context.l10n.songSearchSwipeActionCopyTitle,
        SongSearchSwipeAction.copySongId =>
          context.l10n.songSearchSwipeActionCopyId,
        SongSearchSwipeAction.openDetail =>
          context.l10n.songSearchSwipeActionOpenDetail,
        SongSearchSwipeAction.none => context.l10n.songSearchSwipeActionNone,
      };

  Widget _buildBackground(
    BuildContext context,
    SongSearchSwipeAction action, {
    required bool isLeftSwipe,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final style =
        AppColors.songSearchSwipeStyle(action.name, brightness, scheme);
    final active = _reached &&
        _activeDirection ==
            (isLeftSwipe
                ? DismissDirection.endToStart
                : DismissDirection.startToEnd);
    final bg = active ? style.activeBackground : style.background;
    final fg = active ? style.activeForeground : style.foreground;
    final motion = AppDesignTokens.motion(context, AppDesignTokens.fastMotion);
    final label = _labelFor(context, action);
    final icon = _iconFor(action);

    return AnimatedContainer(
      duration: motion,
      curve: Curves.easeOut,
      color: bg,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: isLeftSwipe
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: AnimatedScale(
        duration: motion,
        scale: active ? 1.08 : 0.96,
        curve: Curves.easeOut,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: isLeftSwipe
              ? [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(icon, color: fg, size: 22),
                ]
              : [
                  Icon(icon, color: fg, size: 22),
                  const SizedBox(width: 8),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: fg,
                    ),
                  ),
                ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasRight = widget.rightAction != SongSearchSwipeAction.none;
    final hasLeft = widget.leftAction != SongSearchSwipeAction.none;
    final foreground = ClipRRect(
      borderRadius: widget.borderRadius,
      child: Material(
        color: widget.cardColor,
        child: widget.child,
      ),
    );
    // 两个方向都关闭时不包 Dismissible，避免干扰列表原有手势。
    if (!hasRight && !hasLeft) return foreground;

    final direction = hasRight && hasLeft
        ? DismissDirection.horizontal
        : (hasRight
            ? DismissDirection.startToEnd
            : DismissDirection.endToStart);

    return ClipRRect(
      borderRadius: widget.borderRadius,
      child: Dismissible(
        key: widget.key ?? ValueKey(widget.song.id),
        direction: direction,
        dismissThresholds: const {
          DismissDirection.startToEnd: 0.25,
          DismissDirection.endToStart: 0.25,
        },
        background: hasRight
            ? _buildBackground(context, widget.rightAction, isLeftSwipe: false)
            : const SizedBox.shrink(),
        secondaryBackground: hasLeft
            ? _buildBackground(context, widget.leftAction, isLeftSwipe: true)
            : const SizedBox.shrink(),
        onUpdate: (details) {
          final nextReached = details.reached;
          final nextDir = details.progress <= 0.01 ? null : details.direction;
          if (nextReached && !_reached) {
            HapticFeedback.selectionClick();
          }
          if (nextReached != _reached || nextDir != _activeDirection) {
            setState(() {
              _reached = nextReached;
              _activeDirection = nextDir;
            });
          }
        },
        confirmDismiss: (dir) async {
          final action = dir == DismissDirection.startToEnd
              ? widget.rightAction
              : widget.leftAction;
          if (mounted) {
            setState(() {
              _reached = false;
              _activeDirection = null;
            });
          }
          if (action != SongSearchSwipeAction.none) {
            // 延后到微任务执行弹窗/跳转，让条目平滑复位且不从结果中移除。
            scheduleMicrotask(() => widget.onTriggerAction(action));
          }
          return false;
        },
        child: Material(
          color: widget.cardColor,
          child: widget.child,
        ),
      ),
    );
  }
}

/// 定数可视化多选底部面板：按整数分组，只展示当前曲库实际存在的定数。
class _ConstantMultiPickerSheet extends StatefulWidget {
  final String title;
  final ChartConstantBound bound;
  final Set<int> initialSelected;
  final Color accentColor;

  const _ConstantMultiPickerSheet({
    required this.title,
    required this.bound,
    required this.initialSelected,
    required this.accentColor,
  });

  @override
  State<_ConstantMultiPickerSheet> createState() =>
      _ConstantMultiPickerSheetState();
}

class _ConstantMultiPickerSheetState extends State<_ConstantMultiPickerSheet> {
  late final Set<int> _selected = Set<int>.from(widget.initialSelected);

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    final grouped = widget.bound.groupedByInteger;
    final accent = widget.accentColor;
    final accentFg =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? Colors.white
            : Colors.black87;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.songConstantRangeHint(
                          widget.bound.minText,
                          widget.bound.maxText,
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => setState(_selected.clear),
                  child: Text(l10n.featureClear),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 12),
                children: [
                  for (final entry in grouped.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 6),
                      child: Text(
                        '${entry.key}.x',
                        style: AppTheme.number(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final tenths in entry.value)
                          Builder(
                            builder: (context) {
                              final selected = _selected.contains(tenths);
                              return NoRipple(
                                child: FilterChip(
                                  selected: selected,
                                  label: Text(
                                    formatConstantTenths(tenths),
                                    style: AppTheme.number(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          selected ? accentFg : scheme.onSurface,
                                    ),
                                  ),
                                  selectedColor: accent,
                                  checkmarkColor: accentFg,
                                  backgroundColor: AppSurfaces.inset(context),
                                  side: BorderSide(
                                    color: selected
                                        ? accent
                                        : scheme.outlineVariant
                                            .withValues(alpha: 0.7),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                  materialTapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  onSelected: (value) => setState(() {
                                    if (value) {
                                      _selected.add(tenths);
                                    } else {
                                      _selected.remove(tenths);
                                    }
                                  }),
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const Divider(height: 1),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _selected.isEmpty
                        ? l10n.flowAny
                        : l10n.songConstantSelectedCount(
                            _selected.length.toString(),
                          ),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l10n.featureCancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () {
                    final sorted = _selected.toList()..sort();
                    Navigator.pop(context, sorted);
                  },
                  child: Text(l10n.featureOK),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 谱师/曲师单选搜索弹窗：由自身 State 持有并释放 [TextEditingController]，
/// 并通过 [optionsListenable] 实时订阅父级加载状态，防止加载期间点开永久转圈。
class _SingleSelectSearchDialog extends StatefulWidget {
  final String title;
  final String searchHint;
  final String? selectedValue;
  final ValueListenable<({bool loading, List<String> items})> optionsListenable;
  final ValueChanged<String?> onSelected;
  final VoidCallback onClear;

  final bool isCharter;
  final bool isArtist;

  const _SingleSelectSearchDialog({
    required this.isCharter,
    required this.isArtist,
    required this.title,
    required this.searchHint,
    required this.selectedValue,
    required this.optionsListenable,
    required this.onSelected,
    required this.onClear,
  });

  @override
  State<_SingleSelectSearchDialog> createState() =>
      _SingleSelectSearchDialogState();
}

class _SingleSelectSearchDialogState extends State<_SingleSelectSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  String _filterQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final brightness = Theme.of(context).brightness;
    return AppAlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: double.maxFinite,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _searchController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: widget.searchHint,
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius:
                      BorderRadius.circular(AppDesignTokens.radiusSmall),
                ),
                contentPadding: const EdgeInsets.symmetric(
                    vertical: 10, horizontal: 12),
              ),
              onChanged: (v) => setState(() => _filterQuery = v),
            ),
            const SizedBox(height: 12),
            Flexible(
              child:
                  ValueListenableBuilder<({bool loading, List<String> items})>(
                valueListenable: widget.optionsListenable,
                builder: (listCtx, state, _) {
                  if (state.loading && state.items.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: ExpressiveLoadingIndicator.contained(size: 48),
                      ),
                    );
                  }
                  final query = _filterQuery.trim().toLowerCase();
                  final filtered = query.isEmpty
                      ? state.items
                      : state.items
                          .where((e) => widget.isCharter
                              ? CharterCatalog.current.matchesOption(e, query)
                              : e.toLowerCase().contains(query))
                          .toList();
                  return Material(
                    type: MaterialType.transparency,
                    child: ListView.builder(
                      padding: EdgeInsets.zero,
                      itemCount: filtered.length,
                      itemBuilder: (_, i) {
                        final item = filtered[i];
                        final isSelected = item == widget.selectedValue;
                        final profile = widget.isCharter
                            ? CharterCatalog.current.profile(item)
                            : null;
                        if (widget.isCharter) {
                          return CharterPickerOptionTile(
                            name: item,
                            profile: profile,
                            selected: isSelected,
                            highlightQuery: query,
                            onTap: () {
                              widget.onSelected(item);
                              Navigator.pop(context);
                            },
                          );
                        }
                        if (widget.isArtist) {
                          return ArtistPickerOptionTile(
                            name: item,
                            selected: isSelected,
                            onTap: () {
                              widget.onSelected(item);
                              Navigator.pop(context);
                            },
                          );
                        }
                        return ListTile(
                          title: Text(
                            item,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.linkBlue(brightness)
                                  : null,
                              fontWeight: isSelected ? FontWeight.bold : null,
                            ),
                          ),
                          selected: isSelected,
                          trailing: isSelected
                              ? Icon(Icons.check,
                                  color: AppColors.linkBlue(brightness))
                              : null,
                          onTap: () {
                            widget.onSelected(item);
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
                  );
                },
              ),
            ),
            if (widget.isCharter) ...[
              const SizedBox(height: 8),
              Material(
                color: AppSurfaces.inset(context),
                borderRadius:
                    BorderRadius.circular(AppDesignTokens.radiusSmall),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => openCharterProposals(context, popFirst: true),
                  splashFactory: NoSplash.splashFactory,
                  highlightColor: Colors.transparent,
                  hoverColor: Colors.transparent,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.how_to_vote_outlined,
                          size: 17,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.charterContribute,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            if (widget.selectedValue != null) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () {
                    widget.onClear();
                    Navigator.pop(context);
                  },
                  child: Text(l10n.flowClearSelection),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.featureCancel),
        ),
      ],
    );
  }
}
