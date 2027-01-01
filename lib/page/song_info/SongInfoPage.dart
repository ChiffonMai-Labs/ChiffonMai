import 'package:my_first_flutter_app/utils/CharterCatalog.dart';
import 'package:my_first_flutter_app/service/Library/CharterCatalogService.dart';
import '../../widgets/ArtistWidgets.dart';
import '../../widgets/CharterWidgets.dart';
import '../Awmc/AwmcComparisonPage.dart';
import 'package:my_first_flutter_app/l10n/FeatureLocalizations.dart';
import '../../l10n/AppMessages.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import '../../widgets/SongTitleDialog.dart';
import '../../constant/AppLinks.dart';
import '../../utils/ChartBpmInfo.dart';
import '../../utils/RatingSegmentPreferences.dart';
import '../../utils/SongDetailPreferences.dart';
import '../../utils/SongVariantUtil.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:math' as math;
import '../../utils/SideColumnInsets.dart';
import '../../utils/SideRailActions.dart';
import '../Hub/HubComponents.dart' show HubAdaptiveColumns;
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show compute;
import '../../widgets/SmoothLinearProgressIndicator.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:marquee/marquee.dart';
import 'package:simai_flutter/simai_flutter.dart' show SimaiFile;
import 'package:permission_handler/permission_handler.dart';
import 'package:my_first_flutter_app/manager/Song/SongAliasManager.dart';
import 'package:my_first_flutter_app/manager/Song/ChartConstantHistoryManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/entity/DivingFish/DiffSong.dart';
import 'package:my_first_flutter_app/entity/LuoXue/Collection.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/page/ChartPlay/SongMaidataPage.dart';
import '../ChartPlay/ChartPlaybackPicker.dart';
import '../ChartPlay/SlideRiskPage.dart' show SlideRiskTile;
import '../../manager/Song/MaidataManager.dart';
import 'package:my_first_flutter_app/service/SongInfo/SongInfoService.dart';
import 'package:my_first_flutter_app/service/SongInfo/SongUnlockService.dart';
import 'package:my_first_flutter_app/page/KaleidXScope/KaleidXScopeGatePage.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcChartTagService.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcChartDetailsService.dart';
import 'package:my_first_flutter_app/widgets/AwmcChartDetails.dart';
import 'package:my_first_flutter_app/service/ChartPlay/SongMaidataPageService.dart';
import 'package:my_first_flutter_app/utils/CoverUtil.dart';
import 'package:my_first_flutter_app/utils/CommentTextValidator.dart';
import 'package:my_first_flutter_app/service/Community/CommentBlockStore.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/MaidataDecodeUtil.dart';
import 'package:my_first_flutter_app/utils/ExternalLaunchUtil.dart';
import 'package:my_first_flutter_app/utils/ExportQualitySelector.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import 'package:my_first_flutter_app/utils/PhotoLibrary.dart';
import '../Collection/CollectionInfoPage.dart';
import '../Collection/ScoreResultPreviewPage.dart';
import '../Collection/TrackStartPreviewPage.dart';
import '../../service/Collection/SubMonitorPresetStore.dart';
import '../ChartPlay/SongPvPage.dart';
import '../../service/Media/SongMediaCache.dart';
import '../../utils/NetworkTypeUtil.dart';
import '../Portable/SongPlayPage.dart';
import '../RankingList/SongRankingPage.dart';
import 'package:my_first_flutter_app/entity/Favorite/FavoriteFolder.dart';
import 'package:my_first_flutter_app/service/Favorite/FavoriteFolderService.dart';
import 'package:my_first_flutter_app/service/RankingList/SongRankingService.dart';
import 'package:my_first_flutter_app/service/SongInfo/SongScoreShareService.dart';
import 'package:my_first_flutter_app/service/SongInfo/SongInfoExportToImgService.dart';
import 'package:my_first_flutter_app/service/SongInfo/ChartNoteService.dart';
import 'package:my_first_flutter_app/entity/SongInfo/ChartNote.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UnionManager.dart';
import 'package:my_first_flutter_app/entity/DXRating/DXDataEntity.dart';
import 'package:my_first_flutter_app/entity/DXRating/MaiTagsModel.dart';
import 'package:my_first_flutter_app/manager/DXRating/DXDataManager.dart';
import 'package:my_first_flutter_app/manager/DXRating/MaiTagsManager.dart';
import 'package:my_first_flutter_app/page/Calculator/CalculatorPage.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcPlayCountStore.dart';
import '../../service/AWMC/AwmcNetSongService.dart';
import '../../service/Account/AccountStore.dart';
import '../../utils/AwmcIdMap.dart';
import '../../utils/CurrentDataSourceNotifier.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import 'package:my_first_flutter_app/utils/AppDesignTokens.dart';
import 'package:my_first_flutter_app/widgets/AnimatedChoiceBar.dart';
import 'package:my_first_flutter_app/widgets/AppUi.dart';
import 'package:my_first_flutter_app/service/SongInfo/ConstantHistoryPoster.dart';
import 'package:my_first_flutter_app/utils/PosterExportUtil.dart';
import 'package:my_first_flutter_app/service/Library/CustomTagStore.dart';
import 'package:my_first_flutter_app/widgets/CustomTagUi.dart';
import 'package:my_first_flutter_app/utils/ScoreInputValidator.dart';
import 'package:my_first_flutter_app/utils/RatingFormula.dart';
import '../../service/System/AppRemoteConfigService.dart';
import 'package:my_first_flutter_app/utils/SongFilterUtil.dart';
import 'package:my_first_flutter_app/widgets/BackgroundPageScaffold.dart';
import 'package:my_first_flutter_app/widgets/AppHeader.dart';
import 'package:my_first_flutter_app/widgets/NextPlayAddDialog.dart';
import 'package:my_first_flutter_app/widgets/ChartHistorySection.dart';
import 'package:my_first_flutter_app/widgets/ChartLastPlayStrip.dart';
import 'package:my_first_flutter_app/widgets/RivalChartStrip.dart';
import 'package:my_first_flutter_app/widgets/ChartTimedNotes.dart';
import 'package:my_first_flutter_app/widgets/CommunityAvatar.dart';
import '../../widgets/MarqueeText.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/BookmarkFolderSelectorDialog.dart';
import '../../widgets/Best50Ui.dart';
import '../../widgets/BlockedContentToast.dart';
import '../../widgets/AppToast.dart';
import '../../widgets/ErrorMessageDialog.dart';
import '../../utils/AppError.dart';
import '../../constant/GenreListConstant.dart';
import '../../utils/SongQueryMatcher.dart';
import '../Library/SongSearchPage.dart';
import 'package:my_first_flutter_app/service/System/BackgroundExportService.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
part 'SongInfoLoaders.dart';
part 'SongInfoCommunity.dart';
part 'SongInfoTables.dart';
part 'SongInfoActions.dart';
part 'SongInfoWidgets.dart';
part 'SongInfoLayout.dart';

// ===== 从 _SongInfoPageState 提升为库级私有常量 / 函数 =====
// （拆分 part 文件后，扩展方法无法不带类名访问 static 成员）
// 各音符权重（参考AchievementRateCalculatorPage）
const int _tapWeight = 1;
const int _holdWeight = 2;
const int _slideWeight = 3;
const int _touchWeight = 1;
const int _breakWeight = 5;
const int _commentsPerPage = 10;
// 难度索引 → dxrating 难度名
const List<String> _dxDifficultyNames = ChartDifficulty.apiNames;

/// 对齐 DXRating 与水鱼使用的 5 位 DX 谱面编号：DX 条目可能带 10000 偏移。
String _normalizeDxInternalId(String raw) {
  final value = int.tryParse(raw.trim());
  if (value == null) return raw.trim();
  if (value >= 10000 && value < 20000) return '${value - 10000}';
  return '$value';
}

const _bpmRangeLabel = 'BPM 范围';
const _defaultBpmLabel = '基准 BPM';

class SongInfoPage extends StatefulWidget {
  final String songId;
  final int initialLevelIndex;
  final bool isDefaultLevelIndex; // 仅由是否提供有效索引决定，调用方不能绕过偏好。
  /// 本次关联搜索链路的起点路由；非 null 时可用于透传或一键返回。
  final Route<dynamic>? searchOriginRoute;
  /// 是否在右上角展示「返回初始查询页」按钮（初始查询页直接进入的第一层详情不显示）。
  final bool showReturnToOriginSearch;

  const SongInfoPage({
    super.key,
    required this.songId,
    int? initialLevelIndex,
    this.searchOriginRoute,
    this.showReturnToOriginSearch = false,
  })  : initialLevelIndex = initialLevelIndex != null &&
                initialLevelIndex >= ChartDifficulty.basic &&
                initialLevelIndex <= ChartDifficulty.reMaster
            ? initialLevelIndex
            : ChartDifficulty.master,
        // 显式传入 BASIC（0）也属于明确指定，不能再被默认难度覆盖。
        isDefaultLevelIndex = initialLevelIndex == null ||
            initialLevelIndex < ChartDifficulty.basic ||
            initialLevelIndex > ChartDifficulty.reMaster;

  @override
  State<SongInfoPage> createState() => _SongInfoSwitcherState();
}

/// 在同一个路由里切换 ST / DX / UTAGE：页面状态不换，新歌的数据到了就地过渡，
/// 返回键也直接回到进入歌曲详情前的页面。
class _SongInfoSwitcherState extends State<SongInfoPage> {
  late String _songId = widget.songId;
  late int _levelIndex = widget.initialLevelIndex;
  late bool _isDefaultLevelIndex = widget.isDefaultLevelIndex;

  void _switchTo(String songId, int? levelIndex) {
    setState(() {
      _songId = songId;
      if (levelIndex == null ||
          levelIndex < ChartDifficulty.basic ||
          levelIndex > ChartDifficulty.reMaster) {
        _levelIndex = ChartDifficulty.master;
        _isDefaultLevelIndex = true;
      } else {
        _levelIndex = levelIndex;
        _isDefaultLevelIndex = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _SongInfoView(
      songId: _songId,
      initialLevelIndex: _levelIndex,
      isDefaultLevelIndex: _isDefaultLevelIndex,
      onSwitchSong: _switchTo,
      searchOriginRoute: widget.searchOriginRoute,
      showReturnToOriginSearch: widget.showReturnToOriginSearch,
    );
  }
}

class _SongInfoView extends StatefulWidget {
  final String songId;
  final int initialLevelIndex;
  final bool isDefaultLevelIndex;
  final void Function(String songId, int? levelIndex) onSwitchSong;
  final Route<dynamic>? searchOriginRoute;
  final bool showReturnToOriginSearch;

  const _SongInfoView({
    required this.songId,
    required this.initialLevelIndex,
    required this.isDefaultLevelIndex,
    required this.onSwitchSong,
    this.searchOriginRoute,
    this.showReturnToOriginSearch = false,
  });

  @override
  State<_SongInfoView> createState() => _SongInfoPageState();
}

/// 信息抽屉压住头图的高度。
const double _songDrawerOverlap = 24;

/// 加载任务所属歌曲代数的 Zone 键。
const Object _songLoadZoneKey = #songLoadGeneration;

class _SongInfoPageState extends State<_SongInfoView> {
  final ScrollController _songScrollController = ScrollController();
  final GlobalKey _songHeroKey = GlobalKey();
  bool _showSongTitleInAppBar = false;
  bool _titleVisibilityCheckScheduled = false;
  bool _coalescedUpdateScheduled = false;
  final List<({Object? generation, VoidCallback fn})> _pendingCoalescedUpdates =
      [];

  // 数据加载状态
  bool _isLoading = true;
  bool _openingChartPlayback = false;
  bool _difficultyRememberedOnPop = false;

  /// 切换 ST / DX 的状态：见 [_switchSong]、[_onSongChanged]。
  int _songGeneration = 0;
  bool _songSwitching = false;
  Map<String, dynamic>? _preloadedSong;

  /// union 全量歌曲里的版本字段（日服版本）。
  String? _unionFrom;

  /// 同上，DX 谱的版本；取不到时为空，不拿 ST 谱的版本顶替。
  String? _unionDxFrom;

  /// 当前谱面类型的国服首次上线日期，来自落雪曲目列表；没上国服时为空。
  String? _cnReleaseDate;

  /// 当前谱面类型各难度的国服上线日期（yyyy-MM-dd），用来提示尚未上线谱面的异常成绩。
  Map<int, String> _cnChartReleaseDates = const {};

  /// 落雪曲库中当前谱面类型的曲目级/各难度级锁定状态，以及所属区域名。
  bool? _cnSongLocked;
  bool _isLuoXueBuddy = false;
  Map<int, bool> _cnChartLockedByDiff = const {};
  String? _cnUnlockMap;
  SongUnlockInfo? _cnUnlockInfo;
  Map<String, dynamic>? _songData;
  List<dynamic>? _diffData; // 保持为dynamic类型，兼容Map和DiffData
  Map<String, dynamic>? _userData;
  String? _awmcTagChartKey;
  Map<String, List<Map<String, String>>>? _awmcChartTags;
  SongDetailTagSource _tagSource = SongDetailPreferences.instance.tagSource;
  MaiTagsEntity? _dxRatingTagsEntity;
  bool _dxRatingTagsLoading = false;
  String? _awmcDetailChartKey;
  Map<String, dynamic>? _awmcAnalysis;
  Map<String, dynamic>? _awmcCommunity;
  int _ratingSource = 0; // 0 = ChiffonMai, 1 = AWMC
  int _commentSource = 0; // 0 = ChiffonMai, 1 = AWMC

  // 定数历史（服务端聚合双口径 + dxrating 静态数据兜底 + 落雪国服兜底）
  DXDataEntity? _dxData;
  ChartConstantHistoryCatalog? _constantHistoryCatalog;
  ChartConstantHistoryCatalog? _cnFallbackHistory;
  bool _cnFallbackLoading = false;
  bool _preparingHistoryExport = false;
  ChartConstantHistoryRegion _constantHistoryRegion =
      ChartConstantHistoryManager().regionNotifier.value;

  // Maidata解析的物量统计（优先使用）
  List<String> _fixedOptions = const [];
  Map<int, List<int>> _maidataNoteCounts =
      {}; // key: 难度索引(0-4), value: [tap, hold, slide, touch, break]
  // Maidata解析的break统计
  Map<int, List<int>> _maidataBreakCounts =
      {}; // key: 难度索引(0-4), value: [trueZettaiTap, trueZettaiHold, protectedZettai, star]
  // 仅 maidata 可识别保护套，不能用曲库总物量推算。
  Map<int, NoteStats> _maidataProtectionStats = {};
  Map<int, String> _maidataBpmByDiffIndex =
      {}; // key: 难度索引，value: maidata 中该谱面的 BPM 或 BPM 区间
  Map<int, List<double>> _maidataBpmChangesByDiffIndex = {};
  double? _maidataWholeBpm;
  Map<int, String> _maidataInoteByDiffIndex = {};
  bool _maidataDecodedSuccessfully = false;
  final _favoriteFolders = FavoriteFolderService();
  int _bookmarkRequest = 0;
  String? _bookmarkedChartKey;

  String get _currentBookmarkKey => '${widget.songId}_$_currentDiffIndex';
  bool get _isBookmarked => _bookmarkedChartKey == _currentBookmarkKey;

  // 谱面笔记相关
  ChartNote? _currentChartNote;
  List<ChartTimedNote> _currentTimedNotes = const [];
  int _noteLoadRequest = 0;
  bool get _hasNote => _currentChartNote != null || _currentTimedNotes.isNotEmpty;

  // 参考时长
  int? _referenceDurationSeconds;
  bool _referenceDurationLoading = false;

  // 舞萌DX 完成度-评级-乘数对照表
  final List<Map<String, dynamic>> maimaiRatingMultiplier = [
    {"completion": 100.5, "rating": "SSS+", "multiplier": 0.224},
    {"completion": 100.4999, "rating": "SSS", "multiplier": 0.222},
    {"completion": 100.0, "rating": "SSS", "multiplier": 0.216},
    {"completion": 99.9999, "rating": "SS+", "multiplier": 0.214},
    {"completion": 99.5, "rating": "SS+", "multiplier": 0.211},
    {"completion": 99.0, "rating": "SS", "multiplier": 0.208},
    {"completion": 98.9999, "rating": "S+", "multiplier": 0.206},
    {"completion": 98.0, "rating": "S+", "multiplier": 0.203},
    {"completion": 97.0, "rating": "S", "multiplier": 0.2},
    {"completion": 96.9999, "rating": "AAA", "multiplier": 0.176},
    {"completion": 94.0, "rating": "AAA", "multiplier": 0.168},
    {"completion": 90.0, "rating": "AA", "multiplier": 0.152},
    {"completion": 80.0, "rating": "A", "multiplier": 0.136},
    {"completion": 79.9999, "rating": "BBB", "multiplier": 0.128},
    {"completion": 75.0, "rating": "BBB", "multiplier": 0.120},
    {"completion": 70.0, "rating": "BB", "multiplier": 0.112},
    {"completion": 60.0, "rating": "B", "multiplier": 0.096},
    {"completion": 50.0, "rating": "C", "multiplier": 0.08},
  ];

  // 当前选中的难度索引
  late int _currentDiffIndex; // 初始值将在initState中设置

  // 表格展开状态
  bool _starScoreTableExpanded = false; // 星星等级表格默认收起
  bool _showNextStarDiff = false; // 是否显示到下一星级的差距
  bool _achievementScoreTableExpanded = false; // 达成率表格默认收起
  bool _toleranceCalculationExpanded = false; // 容错计算默认收起
  bool _ratingDistributionExpanded = false; // 评级分布默认收起
  bool _comboDistributionExpanded = false; // 连击分布默认收起

  // 容错计算相关
  String _selectedNoteType = 'TAP'; // 当前选中的音符类型
  final List<String> _noteTypes = [
    'TAP',
    'HOLD',
    'SLIDE',
    'TOUCH',
    'BREAK'
  ]; // 五种音符类型
  // 自定义BREAK输入（用于非BREAK音符的容错计算）
  int _break50Count = 0; // 已打出的50落数量
  int _break100Count = 0; // 已打出的100落数量
  int _break80Count = 0; // 已打出的80%GREAT数量
  int _break60Count = 0; // 已打出的60%GREAT数量
  int _break50gCount = 0; // 已打出的50%GREAT数量
  int _breakGoodCount = 0; // 已打出的GOOD数量
  int _breakMissCount = 0; // 已打出的MISS数量
  TextEditingController _break50Controller = TextEditingController();
  TextEditingController _break100Controller = TextEditingController();
  TextEditingController _break80Controller = TextEditingController();
  TextEditingController _break60Controller = TextEditingController();
  TextEditingController _break50gController = TextEditingController();
  TextEditingController _breakGoodController = TextEditingController();
  TextEditingController _breakMissController = TextEditingController();

  // 相关收藏品数量
  int _relatedCollectionsCount = 0;

  // 同曲关联的其它谱面版本（ST / DX / UTAGE）
  List<SongVariantOption> _relatedVariants = const [];

  // 评论相关状态
  List<CommentItem> _comments = [];
  int _commentRequest = 0;
  bool _commentsLoading = false;
  int _commentPage = 0;
  final GlobalKey _commentsSectionKey = GlobalKey();
  final TextEditingController _commentInputController = TextEditingController();
  String? _commentError;
  bool _commentSubmitting = false;
  String? _commentDataSource;
  bool _commentRefreshCooldown = false;
  String? _commentOriginalId;
  String? _commentNickname;

  // 谱面评分相关状态
  double? _chartAverageScore;
  int _chartTotalVotes = 0;

  double? _chartUserScore;
  Map<String, dynamic>? _chartUserRatingData;
  Map<String, int>? _chartRatingDistribution; // 评分分布：key 为 "5.0" 等，value 为投票数
  bool _chartRatingLoading = false;
  String? _chartRatingError;
  int _chartRatingRequest = 0;
  double _selectedRating = 3.0;
  int? _userTotalRating;
  int? _theoreticalRating;
  String? _best50OpportunityText;

  /// 上分潜力是否正在计算中；为 true 时先用占位文案建出区域，避免结果到达时突兀顶开下方内容。
  bool _best50OpportunityLoading = false;
  int _best50OpportunityRequest = 0;

  /// 上分潜力能加多少分；null 表示没有可加的分（只显示说明）。
  int? _best50OpportunityGain;

  /// 上分潜力的分档和说明；没有可加的分时为空，横幅不能点。
  List<Best50OpportunityTier> _best50OpportunityTiers = const [];
  String _best50OpportunityNote = '';

  /// 详情区当前标签：0 谱面 / 1 数据 / 2 社区 / 3 工具（2026-11 新布局）。
  int _detailTab = 0;
  ({String qq, int songId})? _awmcUtageLookup;
  int _awmcUtageGeneration = 0;
  bool _awmcUtageLoading = false;
  bool _awmcUtageFailed = false;
  Map<int, Map<String, dynamic>> _awmcUtageRecords = const {};

  @override
  void initState() {
    super.initState();
    _currentDiffIndex = widget.initialLevelIndex;
    _songScrollController.addListener(_updateSongTitleVisibility);
    _commentInputController.addListener(_onCommentInputChanged);
    _favoriteFolders.revision.addListener(_checkBookmarkStatus);
    ChartConstantHistoryManager()
        .regionNotifier
        .addListener(_onConstantHistoryRegionChanged);
    ChartConstantHistoryManager()
        .catalogRevision
        .addListener(_onHistoryCatalogChanged);
    unawaited(ChartConstantHistoryManager().loadRegionPreference());
    unawaited(SongDetailPreferences.instance.load().then((_) {
      if (!mounted) return;
      final savedSource = SongDetailPreferences.instance.tagSource;
      if (_tagSource != savedSource) {
        setState(() => _tagSource = savedSource);
      }
      if (savedSource == SongDetailTagSource.dxrating) {
        unawaited(_loadDxRatingTags());
      }
    }));
    CurrentDataSourceNotifier.instance.addListener(_refreshAwmcUtageScore);
    AccountStore.revision.addListener(_refreshAwmcUtageScore);
    AppRemoteConfigService.instance.dx2027ApRatingBonus
        .addListener(_loadBest50Opportunity);
    MaiTagsManager().revision.addListener(_onDxRatingTagsRevisionChanged);
    if (CharterCatalog.current.version == 0) {
      unawaited(CharterCatalogService.load().then((_) {
        if (mounted && !_difficultyRememberedOnPop) setState(() {});
      }));
    }
    _startSongLoaders();
  }

  @override
  void didUpdateWidget(_SongInfoView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.songId != widget.songId) _onSongChanged(oldWidget.songId);
  }

  @override
  void dispose() {
    _pendingCoalescedUpdates.clear();
    _favoriteFolders.revision.removeListener(_checkBookmarkStatus);
    ChartConstantHistoryManager()
        .regionNotifier
        .removeListener(_onConstantHistoryRegionChanged);
    ChartConstantHistoryManager()
        .catalogRevision
        .removeListener(_onHistoryCatalogChanged);
    CurrentDataSourceNotifier.instance.removeListener(_refreshAwmcUtageScore);
    AccountStore.revision.removeListener(_refreshAwmcUtageScore);
    AppRemoteConfigService.instance.dx2027ApRatingBonus
        .removeListener(_loadBest50Opportunity);
    MaiTagsManager().revision.removeListener(_onDxRatingTagsRevisionChanged);
    if (!_difficultyRememberedOnPop) _rememberCurrentDifficulty(widget.songId);
    _songScrollController
      ..removeListener(_updateSongTitleVisibility)
      ..dispose();
    _break50Controller.dispose();
    _break100Controller.dispose();
    _break80Controller.dispose();
    _break60Controller.dispose();
    _break50gController.dispose();
    _breakGoodController.dispose();
    _breakMissController.dispose();
    _commentInputController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) return;
          _difficultyRememberedOnPop = true;
          _rememberCurrentDifficulty(widget.songId);
        },
        child: _buildPage(context),
      );

  Widget _buildPage(BuildContext context) {
    if (_isLoading || _songData == null) {
      return BackgroundPageScaffold(
        title: context.l10n.flowSongDetails,
        child: Center(child: ExpressiveLoadingIndicator.contained(size: 48)),
      );
    }

    final basicInfo = _songData!['basic_info'];
    final charts = _songData!['charts'];
    final levels = _songData!['level'];
    final currentChart = charts[_currentDiffIndex];
    final currentDiffData =
        _diffData != null && _diffData!.length > _currentDiffIndex
            ? _diffData![_currentDiffIndex]
            : null;
    final userRecord = _getUserBestRecord();
    final brightness = Theme.of(context).brightness;
    final accentColor = _getAccentColor(_currentDiffIndex, brightness);

    // 布局（各块的实现见 SongInfoLayout.dart）：
    //   全出血的难度色头图（返回 / 笔记 / 收藏 / 分享、曲绘、标题、难度切换）
    //   → 压在头图上的圆角内容区：玩家最佳成绩（含上分潜力）→ 关键数值
    //   → 物量 → 基础信息（含别名预览）→ 定数历史 → 谱面标签
    //   → 成绩历史 / 数据 / 社区 / 工具 四个标签页
    //   → 贴底操作栏
    final surface = Theme.of(context).colorScheme.surface;
    final title = _songData!['basic_info']?['title']?.toString() ??
        context.l10n.flowSongDetails;
    return BackgroundPageScaffold(
      title: title,
      headerOverride: const SizedBox.shrink(),
      resizeToAvoidBottomInset: false,
      fullBleed: true,
      child: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                AnnotatedRegion<SystemUiOverlayStyle>(
                  // 头图是深色的，状态栏图标用浅色；滚过头图后由顶部栏接管。
                  value: AppTheme.systemUiOverlayStyle(
                    Brightness.dark,
                    navigationBarColor: surface,
                  ),
                  child: NotificationListener<ScrollEndNotification>(
                    onNotification: _snapSongDrawer,
                    child: LayoutBuilder(
                      builder: (context, viewport) {
                        final topBarHeight = MediaQuery.paddingOf(context).top +
                            AppHeader.toolbarHeight;
                        return SingleChildScrollView(
                          controller: _songScrollController,
                          physics: const ClampingScrollPhysics(),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 头图固定在抽屉后面；拖头图也能拉动抽屉。
                              _SongDrawerHero(
                                controller: _songScrollController,
                                topInset: topBarHeight,
                                child: KeyedSubtree(
                                  key: _songHeroKey,
                                  child: _buildSongHero(basicInfo, levels,
                                      accentColor, userRecord),
                                ),
                              ),
                              // 信息抽屉：向上压住头图 24dp。内容少时也撑够高度，
                              // 保证抽屉能拉到顶。
                              Transform.translate(
                                offset: const Offset(0, -_songDrawerOverlap),
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(
                                    minHeight:
                                        viewport.maxHeight - topBarHeight,
                                  ),
                                  child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    // 抽屉把手：点一下收起或拉开，也可以直接拖。
                                    Semantics(
                                      button: true,
                                      label: context.l10n
                                          .flowExpandOrCollapseSongInformation,
                                      onTap: _toggleSongDrawer,
                                      excludeSemantics: true,
                                      child: GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: _toggleSongDrawer,
                                        child: SizedBox(
                                          height: 28,
                                          child: Center(
                                            child: Container(
                                              width: 36,
                                              height: 4,
                                              decoration: BoxDecoration(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .outlineVariant,
                                                borderRadius:
                                                    BorderRadius.circular(
                                                        AppDesignTokens
                                                            .radiusPill),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: EdgeInsets.fromLTRB(
                                          16,
                                          0,
                                          16,
                                          // Duo 没有贴底操作栏，滚到底要让开手势条。
                                          SideColumnFrame.activeOf(context)
                                              ? MediaQuery.paddingOf(context)
                                                  .bottom
                                              : 0),
                                      child: _buildSongBody(
                                        info: [
                                          // 玩家最佳成绩：切难度时数字滚动、文字淡入淡出，
                                          // 卡片本身不重新入场。
                                          _buildBestScoreCard(
                                              userRecord, basicInfo, levels),
                                          Builder(builder: (_) {
                                            final sid =
                                                int.tryParse(widget.songId) ??
                                                    0;
                                            final myAch = userRecord == null
                                                ? null
                                                : double.tryParse(
                                                    '${userRecord['achievements']}');
                                            final myDx = userRecord == null
                                                ? null
                                                : int.tryParse(
                                                    '${userRecord['dxScore'] ?? userRecord['dx_score']}');
                                            return Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: [
                                                RivalChartStrip(
                                                  songId: sid,
                                                  levelIndex: _currentDiffIndex,
                                                  myAchievements: myAch,
                                                  myDxScore: myDx,
                                                ),
                                                ChartLastPlayStrip(
                                                  songId: sid,
                                                  levelIndex: _currentDiffIndex,
                                                ),
                                              ],
                                            );
                                          }),
                                          const SizedBox(height: 12),
                                          _buildKeyStatsRow(currentDiffData),
                                          const SizedBox(height: 12),
                                          // 物量、基础信息、定数历史、谱面标签
                                          ..._buildChartInfo(basicInfo,
                                              currentChart, accentColor),
                                        ],
                                        detail: [
                                          _buildDetailTabBar(accentColor),
                                          const SizedBox(height: 12),
                                          _buildDetailTabContent(
                                            chartHistory:
                                                _buildChartHistoryCard(),
                                            currentDiffData: currentDiffData,
                                            accentColor: accentColor,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              // 抽屉拉到顶后出现的顶部栏（标题换成歌名）。
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    ignoring: !_showSongTitleInAppBar,
                    child: AnimatedOpacity(
                      opacity: _showSongTitleInAppBar ? 1 : 0,
                      duration: AppDesignTokens.motion(
                          context, AppDesignTokens.fastMotion),
                      child: AppHeader(
                        title: title,
                        barBackground: surface,
                        // 操作已在 _buildSongActionBar 里登记到竖栏。
                        actionsInSideRail: false,
                        actions: [
                          if (_canReturnToOriginSearch)
                            IconButton(
                              tooltip: context.l10n.songSearchReturnToInitial,
                              onPressed: _returnToOriginSearch,
                              icon: const Icon(
                                Icons.youtube_searched_for_rounded,
                                size: 22,
                              ),
                            ),
                          IconButton(
                            tooltip: _isBookmarked
                                ? context.l10n.flowFavorited
                                : context.l10n.flowAddToAFavoritesFolder,
                            onPressed: () => _showBookmarkDialog(),
                            icon: Icon(_isBookmarked
                                ? Icons.favorite
                                : Icons.favorite_border),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // 按钮行（跳转到B站、播放音乐、查看谱面代码等）→ 贴底操作栏
          _buildSongActionBar(accentColor),
        ],
      ),
    );
  }

  void _onDxRatingTagsRevisionChanged() {
    if (!mounted) return;
    final latest = MaiTagsManager().cachedTags;
    if (latest == null || identical(_dxRatingTagsEntity, latest)) return;
    setState(() => _dxRatingTagsEntity = latest);
  }

  /// 供 song_info/ 下各 part 文件里的扩展方法刷新界面。
  ///
  /// `setState` 是 State 的 protected 成员，扩展方法里直接调用会触发
  /// `invalid_use_of_protected_member`，所以统一转发到这里。
  void _update(VoidCallback fn) {
    // 已经切走的歌，迟到的结果直接丢弃。
    final generation = Zone.current[_songLoadZoneKey];
    if (generation != null && generation != _songGeneration) return;
    setState(fn);
  }

  /// 将同一帧内相继完成的后台二级加载合并为一次重建，避免进入详情页连刷十余次整页树。
  void _updateCoalesced(VoidCallback fn) {
    final generation = Zone.current[_songLoadZoneKey];
    if (generation != null && generation != _songGeneration) return;
    _pendingCoalescedUpdates.add((generation: generation, fn: fn));
    if (_coalescedUpdateScheduled) return;
    _coalescedUpdateScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _coalescedUpdateScheduled = false;
      if (!mounted || _pendingCoalescedUpdates.isEmpty) {
        _pendingCoalescedUpdates.clear();
        return;
      }
      final tasks = List.of(_pendingCoalescedUpdates);
      _pendingCoalescedUpdates.clear();
      setState(() {
        for (final task in tasks) {
          if (task.generation != null && task.generation != _songGeneration) {
            continue;
          }
          task.fn();
        }
      });
    });
  }
}

/// 进入或切换谱面时直接定位，保留用户随后手动滑动的位置。
class _DxHistoryScrollView extends StatefulWidget {
  const _DxHistoryScrollView(
      {super.key,
      required this.initialOffset,
      required this.contentWidth,
      required this.child});

  final double initialOffset;
  final double contentWidth;
  final Widget child;

  @override
  State<_DxHistoryScrollView> createState() => _DxHistoryScrollViewState();
}

class _DxHistoryScrollViewState extends State<_DxHistoryScrollView> {
  ScrollController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, constraints) {
          // 仅在实际内容范围内定位，末尾版本无需为左对齐额外预留空白。
          final maxOffset =
              math.max(0.0, widget.contentWidth - constraints.maxWidth);
          final controller = _controller ??= ScrollController(
              initialScrollOffset:
                  widget.initialOffset.clamp(0.0, maxOffset).toDouble(),
              keepScrollOffset: false);
          return SingleChildScrollView(
            controller: controller,
            scrollDirection: Axis.horizontal,
            child: widget.child,
          );
        },
      );
}
