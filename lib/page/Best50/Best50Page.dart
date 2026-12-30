import 'package:my_first_flutter_app/l10n/FeatureLocalizations.dart';
import 'package:my_first_flutter_app/l10n/LocalizationsExtension.dart';
import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';
import 'package:my_first_flutter_app/utils/AppTheme.dart';
import '../../service/Best50/Best50ConvertToImgService.dart';
import '../../service/Best50/Best50SnapshotStore.dart';
import '../../manager/DivingFish/UserBest50Manager.dart';
import '../../manager/DivingFish/MaimaiMusicDataManager.dart';
import '../../manager/DivingFish/UserPlayDataManager.dart';
import '../../entity/DivingFish/Song.dart';
import '../../service/AWMC/AwmcChartTagService.dart';
import '../../manager/DXRating/MaiTagsManager.dart';
import '../../entity/DXRating/MaiTagsModel.dart';
import '../../utils/SongDetailPreferences.dart';
import '../../widgets/AnimatedChoiceBar.dart';
import '../song_info/SongInfoPage.dart';
import 'package:my_first_flutter_app/utils/ExportQualitySelector.dart';
import 'package:my_first_flutter_app/utils/ImageEncodeUtil.dart';
import '../../widgets/BackgroundPageScaffold.dart';
import '../../service/Account/AccountStore.dart';
import '../../service/Account/AccountSwitchService.dart';
import '../../utils/SongFilterUtil.dart';
import '../../widgets/SmoothLinearProgressIndicator.dart';
import '../../widgets/AppUi.dart';
import '../../utils/AppDesignTokens.dart';
import '../../widgets/Best50Ui.dart';
import '../../widgets/AppDialogs.dart';
import '../../widgets/AppToast.dart';
import 'package:my_first_flutter_app/service/System/BackgroundExportService.dart';
import '../../utils/MusicDataIndex.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/Best50Order.dart';
import '../../utils/Best50Tie.dart';
import '../../utils/RatingFormula.dart';
import '../../service/System/AppRemoteConfigService.dart';

import 'package:my_first_flutter_app/widgets/ExpressiveLoadingIndicator.dart';
class B50Page extends StatefulWidget {
  final Map<String, dynamic>? b50Data;

  const B50Page({super.key, this.b50Data});

  @override
  _B50PageState createState() => _B50PageState();
}

class _B50PageState extends State<B50Page> {
  Map<String, dynamic>? _b50Data;
  List<Map<String, dynamic>>? _maimaiMusicData;
  List<Song>? _cachedSongsList;
  List<Map<String, dynamic>> _dxSongs = [];
  List<Map<String, dynamic>> _sdSongs = [];

  // 按新旧曲分组的完整成绩，用来找和榜单末位 RA 并列的谱面。
  List<Map<String, dynamic>> _oldRecords = [];
  List<Map<String, dynamic>> _newRecords = [];
  List<Map<String, dynamic>> _baseSdSongs = [];
  List<Map<String, dynamic>> _baseDxSongs = [];
  List<Map<String, dynamic>> _theoreticalDxSongs = [];
  List<Map<String, dynamic>> _theoreticalSdSongs = [];
  String _accountKey = '';
  bool _viewingSnapshot = false;
  int _tieBuildGen = 0;
  int _theoTieGen = 0;
  int _tieVersion = 0;
  Best50TiePool<Map<String, dynamic>>? _sdTiePool;
  Best50TiePool<Map<String, dynamic>>? _dxTiePool;
  Best50TiePool<Map<String, dynamic>>? _theoreticalSdTiePool;
  Best50TiePool<Map<String, dynamic>>? _theoreticalDxTiePool;
  // 存储被截断的相同定数歌曲
  Map<String, dynamic>?
      _remainingSdSongsInfo; // {ds: 14.7, count: 5, songs: [...]}
  Map<String, dynamic>? _remainingDxSongsInfo;
  bool _isLoading = true;
  bool _isTheoreticalMode = false;

  // 标签统计相关
  SongDetailTagSource _tagSource = SongDetailPreferences.instance.tagSource;
  int _tagLoadGen = 0;
  MaiTagsEntity? _tagsEntity;
  Map<String, Map<String, int>> _tagStats = {}; // 标签分组 → (标签名 → 统计次数)
  bool _isLoadingTags = false;
  bool _isTagStatsExpanded = false; // 标签统计默认收起
  int _segment = 0; // 0 = B35，1 = B15

  @override
  void initState() {
    super.initState();
    AppRemoteConfigService.instance.dx2027ApRatingBonus
        .addListener(_onRatingRuleChanged);
    _loadB50Data();
  }

  @override
  void dispose() {
    AppRemoteConfigService.instance.dx2027ApRatingBonus
        .removeListener(_onRatingRuleChanged);
    super.dispose();
  }

  void _onRatingRuleChanged() {
    if (!mounted) return;
    _calculateTheoreticalBest50();
    if (!_viewingSnapshot && widget.b50Data == null) {
      unawaited(_refreshBest50AndTiesForRuleChange());
    }
  }

  Future<void> _refreshBest50AndTiesForRuleChange() async {
    try {
      await _loadRecordsForTies();
      final data = await UserBest50Manager().getBest50ForDisplay();
      if (!mounted || _viewingSnapshot || widget.b50Data != null) return;
      if (data != null) {
        _updateB50Data(data);
      }
    } catch (e) {
      debugPrint('评分规则变化后刷新 Best50 失败: $e');
    }
  }

  @override
  void didUpdateWidget(B50Page oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.b50Data != null && widget.b50Data != oldWidget.b50Data) {
      _updateB50Data(widget.b50Data!, sortCharts: true);
    }
  }

  Future<void> _loadB50Data() async {
    try {
      _snapshotRevision = AccountSwitchService.revision;
      _accountKey = await AccountStore.accountKey();
      // 加载maimai音乐数据
      if (await MaimaiMusicDataManager().hasCachedData()) {
        final songs = await MaimaiMusicDataManager().getCachedSongs();
        if (songs != null) {
          setState(() {
            _cachedSongsList = songs;
            _maimaiMusicData = songs
                .map((song) => {
                      'id': song.id,
                      'title': song.title,
                      'type': song.type,
                      'ds': song.ds,
                      'level': song.level,
                      'cids': song.cids,
                      'is_extra': song.isExtra,
                      'charts': song.charts
                          .map((chart) =>
                              {'notes': chart.notes, 'charter': chart.charter})
                          .toList(),
                      'basic_info': {
                        'title': song.basicInfo.title,
                        'artist': song.basicInfo.artist,
                        'genre': song.basicInfo.genre,
                        'bpm': song.basicInfo.bpm,
                        'release_date': song.basicInfo.releaseDate,
                        'from': song.basicInfo.from,
                        'is_new': song.basicInfo.isNew
                      }
                    })
                .toList();
          });
        }
      } else {
        final maimaiContents =
            await rootBundle.loadString('assets/maimai_music_data.json');
        final maimaiJsonData = await decodeJsonInBackground(maimaiContents);

        if (!mounted) return;
        final rawList = maimaiJsonData is List ? maimaiJsonData : const [];
        setState(() {
          _maimaiMusicData = rawList
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
          _cachedSongsList = [
            for (final item in _maimaiMusicData!) Song.fromJson(item),
          ];
        });
      }

      // 直接使用外部传入的B50数据
      if (widget.b50Data != null) {
        _updateB50Data(widget.b50Data!, sortCharts: true);
      } else {
        unawaited(_loadRecordsForTies());
        final data = await UserBest50Manager().getBest50ForDisplay();
        if (!mounted) return;
        if (data != null) {
          _updateB50Data(data);
        } else {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      debugPrint('Error loading data: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _loadRecordsForTies() async {
    try {
      final data = await UserPlayDataManager().getCachedUserPlayData();
      final records = data?['records'];
      if (records is! List || !mounted) return;
      final songs = _cachedSongsList;
      final List<Map<String, dynamic>> oldRecords;
      final List<Map<String, dynamic>> newRecords;
      if (songs != null && songs.isNotEmpty) {
        // 与主榜共用过滤、定数/AP 重算和新旧曲划分逻辑，避免并列候选口径漂移。
        final split = UserBest50Manager.evaluateAndSplitRawRecords(records, songs);
        oldRecords = split.oldRecords;
        newRecords = split.newRecords;
      } else {
        oldRecords = <Map<String, dynamic>>[];
        newRecords = <Map<String, dynamic>>[];
        for (final raw in records) {
          if (raw is! Map) continue;
          final record = Map<String, dynamic>.from(raw);
          final songId = record['song_id'];
          if (songId is! int ||
              SongFilterUtil.isUtageSong(songId.toString()) ||
              SongFilterUtil.isArchivedRankingSong(songId,
                  hasDirectSong: false) ||
              record['ra'] == null) continue;
          (_isSongNew(songId) ? newRecords : oldRecords).add(record);
        }
      }
      setState(() {
        _oldRecords = oldRecords;
        _newRecords = newRecords;
      });
      unawaited(_rebuildNormalTiePools());
    } catch (e) {
      debugPrint('读取并列谱面失败: $e');
    }
  }

  /// 不在榜上、RA 和榜单最后一首相同的成绩。
  List<Map<String, dynamic>> _tiedRecords(
      List<Map<String, dynamic>> shown, List<Map<String, dynamic>> records) {
    if (shown.isEmpty) return const [];
    final lastRa = shown.last['ra'];
    final shownKeys = {
      for (final s in shown) '${s['song_id']}_${s['level_index']}',
    };
    final order = Best50Order(_calculateMaxScore);
    return [
      for (final r in records)
        if (r['ra'] == lastRa &&
            !shownKeys.contains('${r['song_id']}_${r['level_index']}'))
          r,
    ]..sort(order.compareMaps);
  }

  /// 根据歌曲ID判断是否为新曲（is_new=true）
  bool _isSongNew(int songId) {
    if (_maimaiMusicData == null) return false;

    try {
      // 使用 where() 和 firstWhereOrNull 替代 orElse 返回 null
      var song =
          _maimaiMusicData![MusicDataIndex.indexOf(_maimaiMusicData!, songId)];

      if (song['basic_info'] != null) {
        return song['basic_info']['is_new'] == true;
      }
    } catch (e) {
      // 歌曲未找到时返回 false
      debugPrint('Song $songId not found in music data');
    }

    return false;
  }

  void _updateB50Data(
    Map<String, dynamic> newData, {
    bool sortCharts = false,
    bool isSnapshot = false,
  }) {
    final charts = newData['charts'] as Map? ?? const {};
    final dx = List<Map<String, dynamic>>.from(charts['dx'] as List? ?? []);
    final sd = List<Map<String, dynamic>>.from(charts['sd'] as List? ?? []);
    if (sortCharts) {
      final order = Best50Order(_calculateMaxScore);
      dx.sort(order.compareMaps);
      sd.sort(order.compareMaps);
    }
    setState(() {
      _viewingSnapshot = isSnapshot;
      _b50Data = newData;
      _baseDxSongs = List<Map<String, dynamic>>.of(dx);
      _baseSdSongs = List<Map<String, dynamic>>.of(sd);
      _dxSongs = dx;
      _sdSongs = sd;
      _isLoading = false;
    });
    _calculateTheoreticalBest50();
    unawaited(_rebuildNormalTiePools());
    unawaited(_initTagSourceAndLoadStats());
  }

  Future<void> _initTagSourceAndLoadStats() async {
    await SongDetailPreferences.instance.load();
    if (!mounted) return;
    _tagSource = SongDetailPreferences.instance.tagSource;
    await _loadTagDataAndCalculateStats();
  }

  void _switchTagSource(SongDetailTagSource next) {
    if (next == _tagSource) return;
    setState(() {
      _tagSource = next;
    });
    unawaited(SongDetailPreferences.instance.setTagSource(next));
    unawaited(_loadTagDataAndCalculateStats());
  }

  Future<void> _rebuildNormalTiePools() async {
    final gen = ++_tieBuildGen;
    if (_viewingSnapshot || widget.b50Data != null) {
      if (!mounted) return;
      setState(() {
        _sdTiePool = null;
        _dxTiePool = null;
        _sdSongs = List<Map<String, dynamic>>.of(_baseSdSongs);
        _dxSongs = List<Map<String, dynamic>>.of(_baseDxSongs);
      });
      return;
    }
    final accountKey =
        _accountKey.isNotEmpty ? _accountKey : await AccountStore.accountKey();
    final sdSaved = await Best50TieSelectionStore.load(accountKey, 'b50_sd');
    final dxSaved = await Best50TieSelectionStore.load(accountKey, 'b50_dx');
    if (!mounted || gen != _tieBuildGen) return;

    final sdPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
      defaultShown: _baseSdSongs,
      defaultRemaining: _tiedRecords(_baseSdSongs, _oldRecords),
      tieValueOf: (item) => (item['ra'] as num?)?.toInt() ?? 0,
      keyOf: best50MapChartKey,
      savedKeys: sdSaved,
    );
    final dxPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
      defaultShown: _baseDxSongs,
      defaultRemaining: _tiedRecords(_baseDxSongs, _newRecords),
      tieValueOf: (item) => (item['ra'] as num?)?.toInt() ?? 0,
      keyOf: best50MapChartKey,
      savedKeys: dxSaved,
    );
    setState(() {
      _accountKey = accountKey;
      _sdTiePool = sdPool;
      _dxTiePool = dxPool;
      _sdSongs = sdPool.shown;
      _dxSongs = dxPool.shown;
      _tieVersion++;
    });
    if (_tagsEntity != null && mounted) {
      _calculateTagGroupStats();
    }
  }

  // 计算理论Rating Best50
  void _calculateTheoreticalBest50() {
    if (_maimaiMusicData == null) return;

    List<Map<String, dynamic>> allSongs = [];

    for (var song in _maimaiMusicData!) {
      int songId = int.parse(song['id']);
      String type = song['type'];
      bool isNew = song['basic_info']?['is_new'] == true;
      List<dynamic> charts = song['charts'];
      List<dynamic> cids = song['cids'] ?? [];

      // 过滤条件：
      // 1. 过滤掉id为6位数的歌曲（songId >= 100000，宴会场谱面）
      // 2. 过滤掉从maidata追加的歌曲（cids全为0）
      // 3. 过滤掉 SongFilterUtil.theoreticalRatingExcludedIds 白名单里
      //    强制不参与理论 Rating 的曲目（如 #11879）
      bool isMaidataSong = cids.isNotEmpty && cids.every((cid) => cid == 0);
      bool isExtra = song['is_extra'] == true;
      if (songId >= 100000 ||
          isMaidataSong ||
          isExtra ||
          SongFilterUtil.isTheoreticalRatingExcluded(song['id'].toString())) {
        continue;
      }

      for (int levelIndex = 0; levelIndex < charts.length; levelIndex++) {
        dynamic chart = charts[levelIndex];
        List<dynamic> notes = chart['notes'];
        int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
        int maxScore = notesSum * 3;
        double ds = double.parse(song['ds'][levelIndex].toString());

        // 计算单张谱面理论 Rating（含远程规则开关下的 AP+ 额外加分）
        int ra = RatingFormula.theoreticalChartRa(ds);

        allSongs.add({
          'song_id': songId,
          'title': song['title'],
          'type': type,
          'level_index': levelIndex,
          'ds': ds,
          'ra': ra,
          'achievements': 101.0,
          'dxScore': maxScore,
          'fc': 'app',
          'fs': 'fsdp',
          'rate': 'sssp',
          'is_new': isNew,
          'stars': '\u27266',
        });
      }
    }

    // 按is_new分组（DX新歌和SD老歌）
    List<Map<String, dynamic>> newSongs =
        allSongs.where((s) => s['is_new'] == true).toList();
    List<Map<String, dynamic>> oldSongs =
        allSongs.where((s) => s['is_new'] == false).toList();

    final order = Best50Order(_calculateMaxScore);
    newSongs.sort(order.compareMaps);
    oldSongs.sort(order.compareMaps);

    // 取Best15和Best35，并计算剩余相同定数的歌曲
    final theoDxDefault = _takeWithRemaining(
        newSongs, 15, (info) => _remainingDxSongsInfo = info);
    final theoSdDefault = _takeWithRemaining(
        oldSongs, 35, (info) => _remainingSdSongsInfo = info);
    final sdPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
      defaultShown: theoSdDefault,
      defaultRemaining: List<Map<String, dynamic>>.from(
          _remainingSdSongsInfo?['songs'] ?? const []),
      tieValueOf: (item) => (item['ds'] as num?)?.toDouble() ?? 0.0,
      keyOf: best50MapChartKey,
    );
    final dxPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
      defaultShown: theoDxDefault,
      defaultRemaining: List<Map<String, dynamic>>.from(
          _remainingDxSongsInfo?['songs'] ?? const []),
      tieValueOf: (item) => (item['ds'] as num?)?.toDouble() ?? 0.0,
      keyOf: best50MapChartKey,
    );
    _theoreticalSdTiePool = sdPool;
    _theoreticalDxTiePool = dxPool;
    _theoreticalSdSongs = sdPool.shown;
    _theoreticalDxSongs = dxPool.shown;
    unawaited(_applySavedTheoreticalTies(
      theoSdDefault: theoSdDefault,
      theoDxDefault: theoDxDefault,
    ));
  }

  Future<void> _applySavedTheoreticalTies({
    required List<Map<String, dynamic>> theoSdDefault,
    required List<Map<String, dynamic>> theoDxDefault,
  }) async {
    final gen = ++_theoTieGen;
    final accountKey =
        _accountKey.isNotEmpty ? _accountKey : await AccountStore.accountKey();
    final sdSaved =
        await Best50TieSelectionStore.load(accountKey, 'b50_theo_sd');
    final dxSaved =
        await Best50TieSelectionStore.load(accountKey, 'b50_theo_dx');
    if (!mounted || gen != _theoTieGen) return;

    final sdPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
      defaultShown: theoSdDefault,
      defaultRemaining: List<Map<String, dynamic>>.from(
          _remainingSdSongsInfo?['songs'] ?? const []),
      tieValueOf: (item) => (item['ds'] as num?)?.toDouble() ?? 0.0,
      keyOf: best50MapChartKey,
      savedKeys: sdSaved,
    );
    final dxPool = Best50TiePool<Map<String, dynamic>>.fromSplit(
      defaultShown: theoDxDefault,
      defaultRemaining: List<Map<String, dynamic>>.from(
          _remainingDxSongsInfo?['songs'] ?? const []),
      tieValueOf: (item) => (item['ds'] as num?)?.toDouble() ?? 0.0,
      keyOf: best50MapChartKey,
      savedKeys: dxSaved,
    );
    setState(() {
      _accountKey = accountKey;
      _theoreticalSdTiePool = sdPool;
      _theoreticalDxTiePool = dxPool;
      _theoreticalSdSongs = sdPool.shown;
      _theoreticalDxSongs = dxPool.shown;
      _tieVersion++;
    });
  }

  Future<void> _pickTiesForSegment(
    int segment, {
    bool? theoreticalOverride,
  }) async {
    final isTheo = theoreticalOverride ?? _isTheoreticalMode;
    final pool = segment == 0
        ? (isTheo ? _theoreticalSdTiePool : _sdTiePool)
        : (isTheo ? _theoreticalDxTiePool : _dxTiePool);
    if (pool == null || !pool.hasTies) return;

    final shown = pool.shown;
    if (shown.isEmpty) return;
    final label = isTheo
        ? context.l10n.flowConstantP0(
            ((shown.last['ds'] as num?)?.toDouble() ?? 0.0).toStringAsFixed(1))
        : 'RA ${shown.last['ra']}';
    final segTitle = segment == 0 ? 'B35' : 'B15';

    final chosen = await showBest50TieSelectionDialog(
      context,
      candidates: [for (final c in pool.candidates) _cardData(c)],
      candidateKeys: [for (final c in pool.candidates) best50MapChartKey(c)],
      initialSelectedKeys: pool.selectedKeys,
      defaultKeys: pool.defaultKeys,
      slotCount: pool.slotCount,
      label: label,
      segmentTitle: segTitle,
    );
    if (chosen == null || !mounted) return;

    final updated = pool.withSelection(chosen);
    final accountKey =
        _accountKey.isNotEmpty ? _accountKey : await AccountStore.accountKey();
    final scopeKey = isTheo
        ? (segment == 0 ? 'b50_theo_sd' : 'b50_theo_dx')
        : (segment == 0 ? 'b50_sd' : 'b50_dx');
    await Best50TieSelectionStore.saveOrClear(accountKey, scopeKey, updated);
    if (!mounted) return;

    setState(() {
      _accountKey = accountKey;
      if (isTheo) {
        if (segment == 0) {
          _theoreticalSdTiePool = updated;
          _theoreticalSdSongs = updated.shown;
        } else {
          _theoreticalDxTiePool = updated;
          _theoreticalDxSongs = updated.shown;
        }
      } else {
        if (segment == 0) {
          _sdTiePool = updated;
          _sdSongs = updated.shown;
        } else {
          _dxTiePool = updated;
          _dxSongs = updated.shown;
        }
      }
      _tieVersion++;
    });
    if (!isTheo && _tagsEntity != null) {
      _calculateTagGroupStats();
    }
  }

  // 取前limit个元素，并计算剩余相同定数的歌曲
  List<Map<String, dynamic>> _takeWithRemaining(
    List<Map<String, dynamic>> songs,
    int limit,
    void Function(Map<String, dynamic>?) onRemaining,
  ) {
    if (songs.length <= limit) {
      onRemaining(null);
      return songs.toList();
    }

    // 取前limit个
    List<Map<String, dynamic>> taken = songs.take(limit).toList();

    // 获取最后一个元素的ds值
    double lastDs = taken.last['ds'] ?? 0.0;

    // 找出所有被截断的相同ds的歌曲
    List<Map<String, dynamic>> remaining = songs.skip(limit).where((s) {
      return (s['ds'] ?? 0.0) == lastDs;
    }).toList();

    if (remaining.isNotEmpty) {
      onRemaining({
        'ds': lastDs,
        'count': remaining.length,
        'songs': remaining,
      });
    } else {
      onRemaining(null);
    }

    return taken;
  }

  // 切换理论模式
  void _toggleTheoreticalMode() {
    setState(() {
      _isTheoreticalMode = !_isTheoreticalMode;
    });
  }

  // 加载标签数据并计算统计（支持 AWMC 与 DXRating 双源切换）
  Future<void> _loadTagDataAndCalculateStats() async {
    final gen = ++_tagLoadGen;
    final source = _tagSource;
    if (!mounted) return;
    setState(() {
      _isLoadingTags = true;
    });

    try {
      final entity = source == SongDetailTagSource.dxrating
          ? await MaiTagsManager().getServerTags()
          : await AwmcChartTagService.getTagsEntity();
      if (!mounted || gen != _tagLoadGen) return;
      _tagsEntity = entity;
      if (entity != null) {
        _calculateTagGroupStats();
      } else {
        setState(() {
          _tagStats = {};
        });
      }
    } catch (e) {
      debugPrint('Error loading tag data: $e');
      if (mounted && gen == _tagLoadGen) {
        setState(() {
          _tagStats = {};
        });
      }
    } finally {
      if (mounted && gen == _tagLoadGen) {
        setState(() {
          _isLoadingTags = false;
        });
      }
    }
  }

  // 根据当前标签实体计算各分组统计（避免 DXRating 模式误读 AWMC 名称映射）
  void _calculateTagGroupStats() {
    final entity = _tagsEntity;
    if (entity == null || _maimaiMusicData == null) {
      if (mounted) setState(() => _tagStats = {});
      return;
    }

    final tagIdToNameMap = <int, String>{
      for (final tag in entity.tags) tag.id: tag.localizedName.zhHans,
    };
    final groupIdToNameMap = <int, String>{
      for (final group in entity.tagGroups) group.id: group.localizedName.zhHans,
    };

    // 构建标签ID → 分组名称 的映射
    Map<int, String> tagIdToGroupName = {};
    for (var tag in entity.tags) {
      tagIdToGroupName[tag.id] = groupIdToNameMap[tag.groupId] ??
          switch (tag.groupId) {
            1 => '配置',
            2 => '难度',
            3 => '评价',
            _ => context.l10n.flowUncategorized,
          };
    }

    // 获取所有歌曲标题到标签的映射
    Map<String, Set<int>> songTitleToTagIds = {};
    for (var tagSong in entity.tagSongs) {
      String key =
          '${tagSong.songId}|${tagSong.sheetType}|${tagSong.sheetDifficulty}';
      if (!songTitleToTagIds.containsKey(key)) {
        songTitleToTagIds[key] = {};
      }
      songTitleToTagIds[key]!.add(tagSong.tagId);
    }

    // 统计各标签的出现次数
    Map<String, Map<String, int>> stats = {};
    List<Map<String, dynamic>> allSongs = [
      ...(_isTheoreticalMode ? _theoreticalSdSongs : _sdSongs),
      ...(_isTheoreticalMode ? _theoreticalDxSongs : _dxSongs)
    ];

    for (var song in allSongs) {
      int songId = song['song_id'];
      int levelIndex = song['level_index'];

      int index = MusicDataIndex.indexOf(_maimaiMusicData!, songId);
      Map<String, dynamic> songData =
          index >= 0 ? _maimaiMusicData![index] : {};

      String songTitle = songData['basic_info']?['title'] ?? '';
      String songType = songData['type'] ?? 'SD';

      String sheetType = songType == 'DX' ? 'dx' : 'std';
      String difficulty = _getDifficultyByIndex(levelIndex);

      String key = '$songTitle|$sheetType|$difficulty';
      Set<int>? tagIds = songTitleToTagIds[key];

      if (tagIds != null && tagIds.isNotEmpty) {
        for (int tagId in tagIds) {
          String tagName = tagIdToNameMap[tagId] ?? context.l10n.flowUnknownTag;
          String groupName = tagIdToGroupName[tagId] ?? context.l10n.flowUncategorized;

          if (!stats.containsKey(groupName)) {
            stats[groupName] = {};
          }
          if (!stats[groupName]!.containsKey(tagName)) {
            stats[groupName]![tagName] = 0;
          }
          stats[groupName]![tagName] = stats[groupName]![tagName]! + 1;
        }
      }
    }

    setState(() {
      _tagStats = stats;
    });
  }

  // 根据难度索引获取难度名称
  String _getDifficultyByIndex(int index) {
    return ChartDifficulty.apiNameOf(index, fallback: 'unknown');
  }

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;

    if (_isLoading) {
      return const BackgroundPageScaffold(
        title: 'Best50',
        resizeToAvoidBottomInset: false,
        contentPadding: EdgeInsets.zero,
        child: Best50LoadingSkeleton(),
      );
    }

    if (_b50Data == null || (_dxSongs.isEmpty && _sdSongs.isEmpty)) {
      // 空状态与正常内容共用背景和顶部栏。
      return BackgroundPageScaffold(
        title: 'Best50',
        resizeToAvoidBottomInset: false,
        contentPadding:
            EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.refresh,
                size: 64,
                color: AppColors.greyHint(brightness),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.flowNoBest50DataYet,
                style: TextStyle(
                  fontSize: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                context.l10n.flowReturnHomeAndTapRefreshData,
                style: TextStyle(
                  fontSize: 14,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    final songs = _segment == 0
        ? (_isTheoreticalMode ? _theoreticalSdSongs : _sdSongs)
        : (_isTheoreticalMode ? _theoreticalDxSongs : _dxSongs);
    final activePool = _segment == 0
        ? (_isTheoreticalMode ? _theoreticalSdTiePool : _sdTiePool)
        : (_isTheoreticalMode ? _theoreticalDxTiePool : _dxTiePool);
    final theoreticalRemaining =
        _segment == 0 ? _remainingSdSongsInfo : _remainingDxSongsInfo;
    final List<Map<String, dynamic>> remaining =
        activePool != null && activePool.hasTies
            ? activePool.remaining
            : (_isTheoreticalMode
                ? List<Map<String, dynamic>>.from(
                    theoreticalRemaining?['songs'] ?? [])
                : _tiedRecords(
                    songs, _segment == 0 ? _oldRecords : _newRecords));
    final remainingLabel = _isTheoreticalMode
        ? context.l10n.flowConstantP0(
            (((theoreticalRemaining?['ds'] ?? 0.0) as double)
                    .toStringAsFixed(1))
                .toString())
        : (songs.isEmpty ? null : 'RA ${songs.last['ra']}');

    return BackgroundPageScaffold(
      title: _isTheoreticalMode
          ? context.l10n.flowTheoreticalRatingBest50
          : 'Best50',
      resizeToAvoidBottomInset: false,
      contentPadding:
          EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
      actionsEndInset: 4,
      actions: [
        Best50IconAction(
          tooltip: context.l10n.flowSaveCurrentRecord,
          icon: Icons.bookmark_add_outlined,
          onPressed: _saveSnapshot,
        ),
        Best50IconAction(
          tooltip: context.l10n.flowHistory,
          icon: Icons.history_rounded,
          onPressed: _showSnapshotDialog,
        ),
        Best50IconAction(
          tooltip: context.l10n.flowExportAsImage,
          icon: Icons.image_outlined,
          onPressed: () async {
            debugPrint('=== EXPORT BUTTON CLICKED ===');
            try {
              await _exportToImage();
            } catch (e) {
              debugPrint('Error in export: $e');
            }
          },
        ),
      ],
      child: ValueListenableBuilder<Best50DisplayMode>(
        valueListenable: Best50DisplayPreference.instance,
        builder: (context, mode, _) => CustomScrollView(
          cacheExtent: 600,
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(AppDesignTokens.gutter, 4,
                  AppDesignTokens.gutter, AppDesignTokens.gutter + 8),
              sliver: SliverMainAxisGroup(
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildRatingSection(),
                        if (!_isTheoreticalMode) ...[
                          const SizedBox(height: AppDesignTokens.cardGap),
                          _buildTagStatsSection(context),
                        ],
                        const SizedBox(height: AppDesignTokens.cardGap),
                      ],
                    ),
                  ),
                  ...Best50Grid.buildSlivers(
                    context: context,
                    mode: mode,
                    contentKey: '$_isTheoreticalMode-$_segment-$_tieVersion',
                    items: [for (final s in songs) _cardData(s)],
                    remaining: [for (final s in remaining) _cardData(s)],
                    remainingLabel: remainingLabel,
                    onSelectTies: activePool != null && activePool.hasTies
                        ? () => _pickTiesForSegment(_segment)
                        : null,
                    tieSelectedCount: activePool?.slotCount,
                    tieTotalCount: activePool?.candidates.length,
                    tieCustomized: activePool?.isCustomized ?? false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Best50 历史快照
  int _snapshotRevision = -1;

  Future<void> _saveSnapshot() async {
    if (_b50Data == null) return;
    if (AccountSwitchService.isBusy ||
        _snapshotRevision != AccountSwitchService.revision) {
      if (mounted) {
        AppToast.show(
            context.l10n.flowAccountDataChangedReopenBest50BeforeSaving,
            tone: AppToastTone.warning);
      }
      return;
    }
    try {
      final accountKey = _accountKey.isNotEmpty
          ? _accountKey
          : await AccountStore.accountKey();
      _accountKey = accountKey;
      final dateStr = Best50SnapshotStore.formatDateNow();
      await Best50SnapshotStore.saveStructured(
        accountKey,
        rating: (_b50Data!['rating'] as num?)?.toInt() ?? 0,
        sdSongs: _sdSongs,
        dxSongs: _dxSongs,
        date: dateStr,
      );
      if (mounted) {
        AppToast.show(
          context.l10n.flowBest50RecordSavedP0((dateStr).toString()),
          tone: AppToastTone.success,
          duration: const Duration(seconds: 1),
        );
      }
    } catch (e) {
      debugPrint('保存快照失败: $e');
    }
  }

  void _showSnapshotDialog() {
    showDialog<void>(
      context: context,
      builder: (_) => _Best50SnapshotDialog(
        resolveAccountKey: () async {
          final key = _accountKey.isNotEmpty
              ? _accountKey
              : await AccountStore.accountKey();
          _accountKey = key;
          return key;
        },
        onViewSnapshot: (snapshot) {
          if (!mounted) return;
          _updateB50Data({
            'rating': snapshot['rating'],
            'charts': snapshot['charts'],
          }, sortCharts: true, isSnapshot: true);
        },
      ),
    );
  }

  Widget _buildRatingSection() {
    // 选择显示的数据
    List<Map<String, dynamic>> currentSdSongs =
        _isTheoreticalMode ? _theoreticalSdSongs : _sdSongs;
    List<Map<String, dynamic>> currentDxSongs =
        _isTheoreticalMode ? _theoreticalDxSongs : _dxSongs;

    // 计算Rating
    int best35Sum =
        currentSdSongs.fold(0, (sum, song) => sum + ((song['ra'] ?? 0) as int));

    int best15Sum =
        currentDxSongs.fold(0, (sum, song) => sum + ((song['ra'] ?? 0) as int));

    int rating =
        _isTheoreticalMode ? best35Sum + best15Sum : (_b50Data?['rating'] ?? 0);
    final int actualCount = currentSdSongs.length + currentDxSongs.length;
    double ratingAverage =
        actualCount > 0 ? (best35Sum + best15Sum) / actualCount : 0.0;

    // 理论模式下使用固定值
    double best50AchievementAverage;
    double best35AchievementAverage;
    double best15AchievementAverage;
    double best50ScoreRateAverage;
    double best35ScoreRateAverage;
    double best15ScoreRateAverage;

    if (_isTheoreticalMode) {
      best50AchievementAverage = 101.0;
      best35AchievementAverage = 101.0;
      best15AchievementAverage = 101.0;
      best50ScoreRateAverage = 1.0;
      best35ScoreRateAverage = 1.0;
      best15ScoreRateAverage = 1.0;
    } else {
      double sdAchievementsSum = currentSdSongs.fold(0.0,
          (sum, song) => sum + (double.parse(song['achievements'].toString())));
      double dxAchievementsSum = currentDxSongs.fold(0.0,
          (sum, song) => sum + (double.parse(song['achievements'].toString())));

      best50AchievementAverage = (sdAchievementsSum + dxAchievementsSum) /
          (currentSdSongs.length + currentDxSongs.length);
      best35AchievementAverage = currentSdSongs.isNotEmpty
          ? sdAchievementsSum / currentSdSongs.length
          : 0.0;
      best15AchievementAverage = currentDxSongs.isNotEmpty
          ? dxAchievementsSum / currentDxSongs.length
          : 0.0;

      double sdScoreRateSum = currentSdSongs.fold(0.0, (sum, song) {
        int songId = song['song_id'];
        int levelIndex = song['level_index'];
        int score = song['dxScore'];
        return sum + _calculateScoreRate(songId, levelIndex, score);
      });

      double dxScoreRateSum = currentDxSongs.fold(0.0, (sum, song) {
        int songId = song['song_id'];
        int levelIndex = song['level_index'];
        int score = song['dxScore'];
        return sum + _calculateScoreRate(songId, levelIndex, score);
      });

      best50ScoreRateAverage =
          (currentSdSongs.length + currentDxSongs.length) > 0
              ? (sdScoreRateSum + dxScoreRateSum) /
                  (currentSdSongs.length + currentDxSongs.length)
              : 0.0;

      best35ScoreRateAverage = currentSdSongs.isNotEmpty
          ? sdScoreRateSum / currentSdSongs.length
          : 0.0;
      best15ScoreRateAverage = currentDxSongs.isNotEmpty
          ? dxScoreRateSum / currentDxSongs.length
          : 0.0;
    }

    final segmentSongs = _segment == 0 ? currentSdSongs : currentDxSongs;
    final segmentName = _segment == 0
        ? (_isTheoreticalMode
            ? context.l10n.flowHighestConstantsFromOlderVersions
            : context.l10n.flowBestScoresFromOlderVersions)
        : (_isTheoreticalMode
            ? context.l10n.flowHighestConstantsFromThisVersion
            : context.l10n.flowBestScoresFromThisVersion);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Best50Hero(
          total: rating,
          label: _isTheoreticalMode
              ? context.l10n.flowTheoreticalRatingAverageP0(
                  (ratingAverage.toStringAsFixed(1)).toString())
              : context.l10n.flowCurrentRatingAverageP0(
                  (ratingAverage.toStringAsFixed(1)).toString()),
          best35Sum: best35Sum,
          best15Sum: best15Sum,
          trailing: Best50SwitchPill(
            label: context.l10n.flowTheoretical,
            value: _isTheoreticalMode,
            onChanged: (_) => _toggleTheoreticalMode(),
          ),
        ),
        const SizedBox(height: AppDesignTokens.cardGap),
        SegmentedTabs(
          inlineCaption: true,
          items: [
            SegmentedTabItem('B35', caption: '$best35Sum'),
            SegmentedTabItem('B15', caption: '$best15Sum'),
          ],
          selectedIndex: _segment,
          onChanged: (i) => setState(() => _segment = i),
        ),
        const SizedBox(height: 8),
        Best50MetaLine(best50MetaText(
            segmentName, segmentSongs.map((s) => (s['ra'] ?? 0) as int))),
        if (!_isTheoreticalMode) ...[
          const SizedBox(height: AppDesignTokens.cardGap),
          Best50AveragesCard(
            title: context.l10n.flowAverageAchievementDXScoreRate,
            rows: [
              Best50AverageRow(
                  'B50', best50AchievementAverage, best50ScoreRateAverage),
              Best50AverageRow(
                  'B35', best35AchievementAverage, best35ScoreRateAverage),
              Best50AverageRow(
                  'B15', best15AchievementAverage, best15ScoreRateAverage),
            ],
          ),
        ],
      ],
    );
  }

  // 构建标签统计区域（允许无数据时仍展开切换标签源）
  Widget _buildTagStatsSection(BuildContext context) {
    final tagBrightness = Theme.of(context).brightness;
    final colorScheme = Theme.of(context).colorScheme;
    final canExpand = !_isLoadingTags;

    // 分组颜色映射（兼容中文与英文组名）
    Map<String, Color> groupColors = {
      '配置': AppColors.linkBlue(tagBrightness),
      'Config': AppColors.linkBlue(tagBrightness),
      '评价': colorScheme.tertiary,
      'Evaluation': colorScheme.tertiary,
      '难度': AppColors.linkBlue(tagBrightness),
      'Difficulty': AppColors.linkBlue(tagBrightness),
    };

    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            button: canExpand,
            expanded: canExpand ? _isTagStatsExpanded : null,
            label: context.l10n.flowTagStatistics,
            child: InkWell(
              onTap: canExpand
                  ? () => setState(() {
                        _isTagStatsExpanded = !_isTagStatsExpanded;
                      })
                  : null,
              child: Container(
                // 与 Best50AveragesCard 的标题行同高
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        context.l10n.flowTagStatistics,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    if (_isLoadingTags)
                      ExpressiveLoadingIndicator(size: 18.0, color: colorScheme.onSurfaceVariant)
                    else
                      AnimatedRotation(
                        turns: _isTagStatsExpanded ? 0.5 : 0.0,
                        duration: AppDesignTokens.motion(
                            context, const Duration(milliseconds: 240)),
                        curve: Curves.easeOutCubic,
                        child: Icon(Icons.expand_more_rounded,
                            color: colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
          ),
          AnimatedSize(
            duration: AppDesignTokens.motion(
                context, const Duration(milliseconds: 260)),
            curve: Curves.easeInOutCubic,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: double.infinity,
              child: _isTagStatsExpanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                context.l10n.flowTagSource,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const Spacer(),
                              SizedBox(
                                width: 152,
                                child: AnimatedChoiceBar<SongDetailTagSource>(
                                  size: AnimatedChoiceBarSize.medium,
                                  values: SongDetailTagSource.values,
                                  value: _tagSource,
                                  label: (source) =>
                                      source == SongDetailTagSource.awmc
                                          ? 'AWMC'
                                          : 'DXRating',
                                  onChanged: _switchTagSource,
                                ),
                              ),
                            ],
                          ),
                          if (_isLoadingTags)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: ExpressiveLoadingIndicator(
                                  size: 20,
                                  color: colorScheme.primary,
                                ),
                              ),
                            )
                          else if (_tagStats.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Center(
                                child: Text(
                                  context.l10n.flowNoTagData,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (context, constraints) {
                                final scaler = MediaQuery.textScalerOf(context);
                                final direction = Directionality.of(context);
                                double maxLabelWidth = 0;
                                for (final groupEntry in _tagStats.entries) {
                                  for (final tagKey in groupEntry.value.keys) {
                                    final painter = TextPainter(
                                      text: TextSpan(
                                        text: context.featureText(tagKey),
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                      textDirection: direction,
                                      textScaler: scaler,
                                      maxLines: 1,
                                    )..layout();
                                    if (painter.width > maxLabelWidth) {
                                      maxLabelWidth = painter.width;
                                    }
                                    painter.dispose();
                                  }
                                }
                                final availableWidth = constraints.maxWidth;
                                final labelWidth = (maxLabelWidth + 4).clamp(
                                  64.0,
                                  (availableWidth * 0.42).clamp(64.0, 220.0),
                                );
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children:
                                      _tagStats.entries.map((groupEntry) {
                                    String groupName = groupEntry.key;
                                    Map<String, int> tagCounts =
                                        groupEntry.value;
                                    Color groupColor = groupColors[groupName] ??
                                        colorScheme.onSurfaceVariant;

                                    // 对组内标签按数量降序排序
                                    List<MapEntry<String, int>> sortedTags =
                                        tagCounts.entries.toList()
                                          ..sort((a, b) =>
                                              b.value.compareTo(a.value));

                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8.0, vertical: 4.0),
                                          margin:
                                              const EdgeInsets.only(top: 8.0),
                                          decoration: BoxDecoration(
                                            color: groupColor.withValues(
                                                alpha: 0.12),
                                            borderRadius: BorderRadius.circular(
                                                AppDesignTokens.radiusPill),
                                          ),
                                          child: Text(
                                            context.featureText(groupName),
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold,
                                              color: groupColor,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6.0),
                                        ...sortedTags.map((tagEntry) {
                                          double percentage =
                                              (tagEntry.value / 50) * 100;
                                          Color barColor =
                                              groupColor.withValues(alpha: 0.7);

                                          return Padding(
                                            padding: const EdgeInsets.only(
                                                bottom: 4.0),
                                            child: Row(
                                              children: [
                                                SizedBox(
                                                  width: labelWidth,
                                                  child: Text(
                                                    context.featureText(
                                                        tagEntry.key),
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color:
                                                          colorScheme.onSurface,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                const SizedBox(width: 8.0),
                                                Expanded(
                                                  child:
                                                      SmoothLinearProgressIndicator(
                                                    value: (percentage / 100)
                                                        .clamp(0.0, 1.0),
                                                    minHeight: 14.0,
                                                    color: barColor,
                                                    backgroundColor:
                                                        AppSurfaces.inset(
                                                            context),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            AppDesignTokens
                                                                .radiusPill),
                                                  ),
                                                ),
                                                const SizedBox(width: 8.0),
                                                SizedBox(
                                                  width: 56,
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    alignment:
                                                        Alignment.centerRight,
                                                    child: Text(
                                                      '${tagEntry.value}(${percentage.toStringAsFixed(0)}%)',
                                                      style: AppTheme.number(
                                                        fontSize: 12,
                                                        color: colorScheme
                                                            .onSurface,
                                                      ),
                                                      maxLines: 1,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          );
                                        }),
                                        const SizedBox(height: 4.0),
                                      ],
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  Best50CardData _cardData(Map<String, dynamic> songData) {
    final achievementRate = double.parse(songData['achievements'].toString());
    final int score = songData['dxScore'];
    // 通过 ds 字符串的小数位数判断是否为拟合定数（>1 位小数视为拟合）
    final dsStr = songData['ds'].toString();
    final dotIdx = dsStr.indexOf('.');
    final int levelIndex = songData['level_index'];
    final int songId = songData['song_id'];
    // 理论模式下使用固定值
    final scoreRate = _isTheoreticalMode
        ? 1.0
        : _calculateScoreRate(songId, levelIndex, score);
    return Best50CardData(
      songId: songId,
      title: songData['title'],
      levelIndex: levelIndex,
      type: songData['type'],
      rating: songData['ra'],
      ds: double.parse(dsStr),
      isFitDiff: dotIdx >= 0 && (dsStr.length - dotIdx - 1) > 1,
      achievement: achievementRate,
      fc: songData['fc'] ?? '',
      fs: songData['fs'] ?? '',
      stars: _isTheoreticalMode ? '\u27266' : StringUtil.formatStars(scoreRate),
      dxScore: score,
      maxDxScore: _calculateMaxScore(songId, levelIndex),
      onOpenSong: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => SongInfoPage(
            songId: songId.toString(),
            initialLevelIndex: levelIndex,
          ),
        ),
      ),
    );
  }

  int _calculateMaxScore(int songId, int levelIndex) {
    if (_maimaiMusicData == null) return 0;
    int songIndex = MusicDataIndex.indexOf(_maimaiMusicData!, songId);
    if (songIndex == -1) return 0;
    dynamic songData = _maimaiMusicData![songIndex];
    if (songData['charts'] == null) return 0;
    List<dynamic> charts = songData['charts'];
    if (levelIndex < 0 || levelIndex >= charts.length) return 0;
    dynamic chart = charts[levelIndex];
    if (chart['notes'] == null) return 0;
    List<dynamic> notes = chart['notes'];
    int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
    return notesSum * 3;
  }

  double _calculateScoreRate(int songId, int levelIndex, int score) {
    if (_maimaiMusicData == null) return 0.0;

    int songIndex = MusicDataIndex.indexOf(_maimaiMusicData!, songId);

    if (songIndex == -1) return 0.0;
    dynamic songData = _maimaiMusicData![songIndex];

    if (songData['charts'] == null) return 0.0;

    List<dynamic> charts = songData['charts'];
    if (levelIndex < 0 || levelIndex >= charts.length) return 0.0;

    dynamic chart = charts[levelIndex];
    if (chart['notes'] == null) return 0.0;

    List<dynamic> notes = chart['notes'];
    int notesSum = notes.fold(0, (sum, note) => sum + (note as int));
    int maxScore = notesSum * 3;

    return maxScore > 0 ? score / maxScore : 0.0;
  }

  // 请求存储权限
  Future<bool> _requestStoragePermission() async {
    if (Platform.isIOS) return true; // 写入相册时由 PhotoKit 请求权限。

    debugPrint('Page: _requestStoragePermission called');
    debugPrint('Page: Platform.isAndroid = ${Platform.isAndroid}');

    if (Platform.isAndroid) {
      debugPrint('Page: Running on Android');

      // 策略：同时请求 storage 和 photos 权限，确保覆盖所有 Android 版本
      // Android 13+ 需要 photos/videos 权限
      // Android 12 及以下需要 storage 权限

      // 先检查已有权限状态
      debugPrint('Page: Checking existing permissions...');
      PermissionStatus storageStatus = await Permission.storage.status;
      PermissionStatus photosStatus = await Permission.photos.status;
      PermissionStatus videosStatus = await Permission.videos.status;

      debugPrint('Page: Storage status = $storageStatus');
      debugPrint('Page: Photos status = $photosStatus');
      debugPrint('Page: Videos status = $videosStatus');

      // 如果任何一个权限已授予，直接返回成功
      if (storageStatus.isGranted ||
          photosStatus.isGranted ||
          videosStatus.isGranted) {
        debugPrint('Page: At least one permission already granted');
        return true;
      }

      // 请求权限：同时请求 storage 和 photos
      debugPrint('Page: Requesting storage, photos and videos permissions...');
      Map<Permission, PermissionStatus> statuses = await [
        Permission.storage,
        Permission.photos,
        Permission.videos,
      ].request();

      bool storageGranted = statuses[Permission.storage]?.isGranted ?? false;
      bool photosGranted = statuses[Permission.photos]?.isGranted ?? false;
      bool videosGranted = statuses[Permission.videos]?.isGranted ?? false;

      debugPrint('Page: Storage granted = $storageGranted');
      debugPrint('Page: Photos granted = $photosGranted');
      debugPrint('Page: Videos granted = $videosGranted');

      return storageGranted || photosGranted || videosGranted;
    } else {
      // 非 Android 平台
      debugPrint('Page: Non-Android platform');
      PermissionStatus status = await Permission.storage.request();
      return status.isGranted;
    }
  }

  Future<void> _exportToImage() async {
    try {
      debugPrint('=== EXPORT TO IMAGE STARTED ===');
      debugPrint('Current context: $context');

      // 先请求存储权限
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

      // Show quality selector first
      final estimatedPngSize = ImageEncodeUtil.estimatePngSize(
          songCount: 50, hasHeader: true, hasUserInfo: !_isTheoreticalMode);
      final quality = await ExportQualitySelector.show(
        context,
        estimatedPngSize: estimatedPngSize,
        exportingLabel:
            _isTheoreticalMode ? context.l10n.flowTheoreticalBest50 : 'Best50',
        enableThunderMode: true,
        enableBest50Background: true,
        extraSectionBuilder: (sheetContext, setSheetState) {
          final sdPool =
              _isTheoreticalMode ? _theoreticalSdTiePool : _sdTiePool;
          final dxPool =
              _isTheoreticalMode ? _theoreticalDxTiePool : _dxTiePool;
          final tieItems = <Best50ExportTieItem>[
            if (sdPool != null && sdPool.hasTies && sdPool.shown.isNotEmpty)
              Best50ExportTieItem(
                segment: 'B35',
                label: _isTheoreticalMode
                    ? sheetContext.l10n.flowConstantP0(
                        ((sdPool.shown.last['ds'] as num?)?.toDouble() ?? 0.0)
                            .toStringAsFixed(1))
                    : 'RA ${sdPool.shown.last['ra']}',
                selectedCount: sdPool.slotCount,
                totalCount: sdPool.candidates.length,
                customized: sdPool.isCustomized,
                onTap: () => _pickTiesForSegment(
                  0,
                  theoreticalOverride: _isTheoreticalMode,
                ),
              ),
            if (dxPool != null && dxPool.hasTies && dxPool.shown.isNotEmpty)
              Best50ExportTieItem(
                segment: 'B15',
                label: _isTheoreticalMode
                    ? sheetContext.l10n.flowConstantP0(
                        ((dxPool.shown.last['ds'] as num?)?.toDouble() ?? 0.0)
                            .toStringAsFixed(1))
                    : 'RA ${dxPool.shown.last['ra']}',
                selectedCount: dxPool.slotCount,
                totalCount: dxPool.candidates.length,
                customized: dxPool.isCustomized,
                onTap: () => _pickTiesForSegment(
                  1,
                  theoreticalOverride: _isTheoreticalMode,
                ),
              ),
          ];
          return Best50ExportTieSection(
            items: tieItems,
            onUpdated: () => setSheetState(() {}),
          );
        },
        previewBuilder: (previewContext, previewQuality) =>
            B50ConvertToImg.buildPreviewWidget(
          previewContext,
          _b50Data,
          _isTheoreticalMode ? _theoreticalSdSongs : _sdSongs,
          _isTheoreticalMode ? _theoreticalDxSongs : _dxSongs,
          _maimaiMusicData,
          isTheoreticalMode: _isTheoreticalMode,
          thunderMode: previewQuality.thunderMode,
          thunderVertical: previewQuality.thunderVertical,
          theme: previewQuality.theme,
          background: previewQuality.background,
        ),
      );
      if (quality == null) return; // user cancelled

      // 导出期间可以继续操作，先把当前模式的数据取好。
      final isTheoretical = _isTheoreticalMode;
      final sdSongs = isTheoretical ? _theoreticalSdSongs : _sdSongs;
      final dxSongs = isTheoretical ? _theoreticalDxSongs : _dxSongs;
      final b50Data = _b50Data;
      final musicData = _maimaiMusicData;
      BackgroundExport.run(
        label: isTheoretical ? context.l10n.flowTheoreticalBest50 : 'Best50',
        task: (exportContext) => B50ConvertToImg.convertToImage(
          exportContext,
          b50Data,
          sdSongs,
          dxSongs,
          musicData,
          isTheoreticalMode: isTheoretical,
          jpegQuality: quality.jpegQuality,
          theme: quality.theme,
          background: quality.background,
          thunderMode: quality.thunderMode,
          thunderVertical: quality.thunderVertical,
        ),
      );
    } catch (e) {
      AppToast.showError(e, stage: '导出成绩图片', summary: context.l10n.flowExportFailedP02);
    }
  }
}

/// Best50 历史快照弹窗：支持结构化快照、图片归档、无损 PNG 导入与 JSON 导入导出。
class _Best50SnapshotDialog extends StatefulWidget {
  final Future<String> Function() resolveAccountKey;
  final void Function(Map<String, dynamic> snapshot) onViewSnapshot;

  const _Best50SnapshotDialog({
    required this.resolveAccountKey,
    required this.onViewSnapshot,
  });

  @override
  State<_Best50SnapshotDialog> createState() => _Best50SnapshotDialogState();
}

class _Best50SnapshotDialogState extends State<_Best50SnapshotDialog> {
  final ImagePicker _picker = ImagePicker();
  String _accountKey = '';
  bool _loading = true;
  bool _importing = false;
  int? _deletingIndex;
  List<Map<String, dynamic>> _snapshots = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final key = await widget.resolveAccountKey();
      final loaded = await Best50SnapshotStore.load(key);
      if (!mounted) return;
      setState(() {
        _accountKey = key;
        _snapshots = List<Map<String, dynamic>>.from(loaded);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _deleteAt(int index) async {
    if (_deletingIndex != null || _accountKey.isEmpty) return;
    if (index < 0 || index >= _snapshots.length) return;
    setState(() => _deletingIndex = index);
    try {
      final remaining = await Best50SnapshotStore.deleteAt(_accountKey, index);
      if (!mounted) return;
      setState(() {
        _snapshots = List<Map<String, dynamic>>.from(remaining);
      });
    } finally {
      if (mounted) {
        setState(() => _deletingIndex = null);
      }
    }
  }

  Future<void> _importImage() async {
    if (_importing || _accountKey.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _importing = true);
    try {
      final picked = await _picker.pickImage(source: ImageSource.gallery);
      if (picked == null || !mounted) return;
      final file = File(picked.path);
      final embedded = await Best50SnapshotStore.inspectImageFile(file);
      if (!mounted) return;

      if (embedded != null) {
        final charts = embedded['charts'] as Map<String, dynamic>? ?? const {};
        final sdList = ((charts['sd'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final dxList = ((charts['dx'] as List?) ?? const [])
            .map((e) => Map<String, dynamic>.from(e as Map))
            .toList();
        final rating = (embedded['rating'] as num?)?.toInt() ?? 0;
        final initialDate = (embedded['date']?.toString().trim().isNotEmpty == true)
            ? embedded['date'].toString().trim()
            : Best50SnapshotStore.formatDateNow();
        final meta = await showDialog<_ArchiveFormResult>(
          context: context,
          builder: (_) => _Best50ArchiveFormDialog(
            isLossless: true,
            initialDate: initialDate,
            initialRating: rating,
            sdCount: sdList.length,
            dxCount: dxList.length,
          ),
        );
        if (meta == null || !mounted) return;
        final updated = await Best50SnapshotStore.saveStructured(
          _accountKey,
          rating: rating,
          sdSongs: sdList,
          dxSongs: dxList,
          date: meta.date,
          timestamp: (embedded['timestamp'] as num?)?.toInt(),
          note: meta.note,
        );
        if (!mounted) return;
        setState(() => _snapshots = updated);
        AppToast.show(context.l10n.b50HistoryLosslessSaved,
            tone: AppToastTone.success);
      } else {
        final meta = await showDialog<_ArchiveFormResult>(
          context: context,
          builder: (_) => _Best50ArchiveFormDialog(
            isLossless: false,
            previewFile: file,
            initialDate: Best50SnapshotStore.formatDateNow(),
          ),
        );
        if (meta == null || !mounted) return;
        final updated = await Best50SnapshotStore.saveImageArchive(
          _accountKey,
          sourceFile: file,
          date: meta.date,
          rating: meta.rating,
          note: meta.note,
        );
        if (!mounted) return;
        setState(() => _snapshots = updated);
        AppToast.show(context.l10n.b50HistoryImageSaved,
            tone: AppToastTone.success);
      }
    } catch (_) {
      if (mounted) {
        AppToast.show(context.l10n.b50HistoryImportFailed,
            tone: AppToastTone.error);
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _importJson() async {
    if (_importing || _accountKey.isEmpty) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final rawJson = await showDialog<String>(
      context: context,
      builder: (_) => const _Best50JsonImportDialog(),
    );
    if (rawJson == null || rawJson.trim().isEmpty || !mounted) return;
    setState(() => _importing = true);
    try {
      final updated =
          await Best50SnapshotStore.importFromJson(_accountKey, rawJson.trim());
      if (!mounted) return;
      setState(() => _snapshots = updated);
      AppToast.show(context.l10n.b50HistoryJsonImported,
          tone: AppToastTone.success);
    } catch (_) {
      if (mounted) {
        AppToast.show(context.l10n.b50HistoryImportFailed,
            tone: AppToastTone.error);
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _copyJson(Map<String, dynamic> snapshot) async {
    final text = Best50SnapshotStore.exportToJson(snapshot);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    AppToast.show(context.l10n.b50HistoryExportJsonCopied,
        tone: AppToastTone.success);
  }

  void _openImageViewer(Map<String, dynamic> snapshot) {
    final rawPath = snapshot['imagePath']?.toString() ?? '';
    final file = File(rawPath);
    if (rawPath.isEmpty || !file.existsSync()) {
      AppToast.show(context.l10n.b50HistoryImageMissing,
          tone: AppToastTone.warning);
      return;
    }
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _Best50ImageViewerPage(
          file: file,
          date: snapshot['date']?.toString() ?? '',
          rating: (snapshot['rating'] as num?)?.toInt() ?? 0,
          note: snapshot['note']?.toString() ?? '',
        ),
      ),
    );
  }

  Widget _actionChip({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Material(
        color: AppSurfaces.inset(context),
        borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          hoverColor: Colors.transparent,
          focusColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 17, color: scheme.primary),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _kindBadge(bool isImage) {
    final brightness = Theme.of(context).brightness;
    final tint = isImage
        ? (
            bg: AppColors.warningSurface(brightness),
            fg: AppColors.warningForeground(brightness),
          )
        : (
            bg: AppColors.infoSurface(brightness),
            fg: AppColors.infoForeground(brightness),
          );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
      decoration: BoxDecoration(
        color: tint.bg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isImage
            ? context.l10n.b50HistoryBadgeImage
            : context.l10n.b50HistoryBadgeStructured,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: tint.fg,
        ),
      ),
    );
  }

  Widget _buildRow(BuildContext context, int i, Map<String, dynamic> s) {
    final scheme = Theme.of(context).colorScheme;
    final dialogBrightness = Theme.of(context).brightness;
    final isDeleting = _deletingIndex == i;
    final isImage = Best50SnapshotStore.isImageArchive(s);
    final rating = (s['rating'] as num?)?.toInt() ?? 0;
    final note = s['note']?.toString().trim() ?? '';
    final imagePath = s['imagePath']?.toString() ?? '';

    Widget leading;
    if (isImage && imagePath.isNotEmpty) {
      leading = ClipRRect(
        borderRadius: BorderRadius.circular(7),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Image.file(
            File(imagePath),
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => ColoredBox(
              color: AppSurfaces.inset(context),
              child: Icon(
                Icons.broken_image_outlined,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      );
    } else {
      leading = Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: scheme.primary.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Icon(
          isImage ? Icons.image_outlined : Icons.bookmark_rounded,
          color: scheme.primary,
          size: 20,
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDesignTokens.radiusSmall),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          splashFactory: NoSplash.splashFactory,
          highlightColor: Colors.transparent,
          onTap: _deletingIndex != null
              ? null
              : () {
                  if (isImage) {
                    _openImageViewer(s);
                  } else {
                    Navigator.pop(context);
                    widget.onViewSnapshot(s);
                  }
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                leading,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              rating > 0
                                  ? 'Rating $rating'
                                  : context.l10n.b50HistoryRatingUnknown,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTheme.number(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _kindBadge(isImage),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s['date']?.toString() ?? '',
                        style: AppTheme.number(
                          fontSize: 11,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      if (note.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          note,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (!isImage)
                  IconButton(
                    tooltip: context.l10n.b50HistoryExportJson,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.content_copy_rounded,
                      size: 17,
                      color: scheme.onSurfaceVariant,
                    ),
                    onPressed:
                        _deletingIndex != null ? null : () => _copyJson(s),
                  ),
                IconButton(
                  tooltip: context.l10n.flowDelete,
                  visualDensity: VisualDensity.compact,
                  icon: isDeleting
                      ? const ExpressiveLoadingIndicator(size: 16)
                      : Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: AppColors.errorRed(dialogBrightness),
                        ),
                  onPressed:
                      _deletingIndex != null ? null : () => _deleteAt(i),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = context.l10n;
    return AppAlertDialog(
      title: Row(
        children: [
          Icon(Icons.history, size: 22, color: scheme.onSurface),
          const SizedBox(width: 8),
          Text(l10n.flowBest50History),
        ],
      ),
      content: SizedBox(
        width: MediaQuery.sizeOf(context).width * 0.85,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _actionChip(
                  icon: Icons.add_photo_alternate_outlined,
                  label: l10n.b50HistoryImportImage,
                  onTap: _loading || _importing ? null : _importImage,
                ),
                const SizedBox(width: 8),
                _actionChip(
                  icon: Icons.data_object_rounded,
                  label: l10n.b50HistoryImportJson,
                  onTap: _loading || _importing ? null : _importJson,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ExpressiveLoadingIndicator.contained(size: 40),
                    const SizedBox(height: 12),
                    Text(
                      l10n.flowLoading2,
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            else if (_snapshots.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 20,
                ),
                child: Text(
                  l10n.flowNoSavedRecordsTapSaveCurrentRecord,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: scheme.onSurfaceVariant),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _snapshots.length,
                  itemBuilder: (itemCtx, i) =>
                      _buildRow(itemCtx, i, _snapshots[i]),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.featureClose),
        ),
      ],
    );
  }
}

class _ArchiveFormResult {
  final String date;
  final int rating;
  final String note;

  const _ArchiveFormResult({
    required this.date,
    required this.rating,
    required this.note,
  });
}

/// 导入历史 B50 图片或无损还原 PNG 时的确认表单，独立持有并释放输入框控制器。
class _Best50ArchiveFormDialog extends StatefulWidget {
  final bool isLossless;
  final File? previewFile;
  final String initialDate;
  final int initialRating;
  final int sdCount;
  final int dxCount;

  const _Best50ArchiveFormDialog({
    required this.isLossless,
    this.previewFile,
    required this.initialDate,
    this.initialRating = 0,
    this.sdCount = 0,
    this.dxCount = 0,
  });

  @override
  State<_Best50ArchiveFormDialog> createState() =>
      _Best50ArchiveFormDialogState();
}

class _Best50ArchiveFormDialogState extends State<_Best50ArchiveFormDialog> {
  late final TextEditingController _dateCtrl;
  late final TextEditingController _ratingCtrl;
  final TextEditingController _noteCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _dateCtrl = TextEditingController(text: widget.initialDate);
    _ratingCtrl = TextEditingController(
      text: widget.initialRating > 0 ? widget.initialRating.toString() : '',
    );
  }

  @override
  void dispose() {
    _dateCtrl.dispose();
    _ratingCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final date = _dateCtrl.text.trim().isNotEmpty
        ? _dateCtrl.text.trim()
        : widget.initialDate;
    final rating = widget.isLossless
        ? widget.initialRating
        : (int.tryParse(_ratingCtrl.text.trim()) ?? 0).clamp(0, 99999);
    Navigator.pop(
      context,
      _ArchiveFormResult(
        date: date,
        rating: rating,
        note: _noteCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppAlertDialog(
      title: Text(
        widget.isLossless
            ? l.b50HistoryLosslessDetectedTitle
            : l.b50HistoryImportImageDialogTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.isLossless
                  ? l.b50HistoryLosslessDetectedBody(
                      widget.initialRating,
                      widget.sdCount,
                      widget.dxCount,
                    )
                  : l.b50HistoryImportImageHint,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.45,
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (!widget.isLossless && widget.previewFile != null) ...[
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 150),
                  child: Image.file(widget.previewFile!, fit: BoxFit.contain),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _dateCtrl,
              decoration: InputDecoration(labelText: l.b50HistoryDateLabel)
                  .insetLabel(context),
            ),
            if (!widget.isLossless) ...[
              const SizedBox(height: 10),
              TextField(
                controller: _ratingCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(5),
                ],
                decoration: InputDecoration(
                  labelText: l.b50HistoryRatingOptionalLabel,
                ).insetLabel(context),
              ),
            ],
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              maxLength: 80,
              decoration: InputDecoration(
                labelText: l.b50HistoryNoteOptionalLabel,
              ).insetLabel(context),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(l.b50HistorySaveAction),
        ),
      ],
    );
  }
}

/// JSON 导入弹窗：支持直接粘贴或选择本地 `.json` 文件。
class _Best50JsonImportDialog extends StatefulWidget {
  const _Best50JsonImportDialog();

  @override
  State<_Best50JsonImportDialog> createState() =>
      _Best50JsonImportDialogState();
}

class _Best50JsonImportDialogState extends State<_Best50JsonImportDialog> {
  final TextEditingController _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = result?.files.single.path;
    if (path == null || !mounted) return;
    try {
      final text = await File(path).readAsString();
      if (!mounted) return;
      _controller.text = text;
    } catch (_) {
      if (mounted) {
        AppToast.show(context.l10n.b50HistoryImportFailed,
            tone: AppToastTone.error);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return AppAlertDialog(
      title: Text(l.b50HistoryJsonPasteTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.b50HistoryJsonPasteHint,
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _pickFile,
            icon: const Icon(Icons.folder_open_rounded, size: 18),
            label: Text(l.b50HistoryPickJsonFile),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _controller,
            minLines: 4,
            maxLines: 8,
            decoration: InputDecoration(
              labelText: l.b50HistoryImportJsonLabel,
            ).insetLabel(context),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: Text(l.b50HistorySaveAction),
        ),
      ],
    );
  }
}

/// 历史 B50 图片全屏缩放查看器。
class _Best50ImageViewerPage extends StatelessWidget {
  final File file;
  final String date;
  final int rating;
  final String note;

  const _Best50ImageViewerPage({
    required this.file,
    required this.date,
    required this.rating,
    required this.note,
  });

  @override
  Widget build(BuildContext context) {
    final titleText = rating > 0 ? '$date · Rating $rating' : date;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              titleText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
            if (note.isNotEmpty)
              Text(
                note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.white.withValues(alpha: 0.72),
                ),
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 5.0,
          child: Center(
            child: Image.file(
              file,
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => Text(
                context.l10n.b50HistoryImageMissing,
                style: const TextStyle(color: Colors.white70),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
