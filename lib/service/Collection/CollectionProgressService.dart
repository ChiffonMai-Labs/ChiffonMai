import 'package:my_first_flutter_app/entity/DivingFish/RecordItem.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/entity/LuoXue/Collection.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UserBest50Manager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UserPlayDataManager.dart';
import 'package:my_first_flutter_app/manager/LuoXue/CollectionsManager.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcCabinetData.dart';
import 'package:my_first_flutter_app/utils/LuoXueToDivingFishUtil.dart';
import 'package:my_first_flutter_app/utils/StringUtil.dart';

/// 描述中的限制无法仅靠单曲最佳成绩验证，整项进度以本地同步的收藏品持有状态为准。
enum CollectionExtra {
  credit,
  repeat,
  plays,
  sonic,
  stars,
  miss,
  players,
  minimum,
  side,
  matching,
  win,
  loss,
  title,
  partner,
  dark,
  bright,
  unknown,
}

typedef CollectionExtraRule = (CollectionExtra, String);

/// 收藏品条件汇总（用于总览卡片和详情头部展示）。
class CollectionConditionSummary {
  final Set<int> difficulties;
  final String? minRate;
  final String? minFc;
  final String? minFs;
  final List<CollectionExtraRule> extras;
  bool get hasSpecialCondition => extras.isNotEmpty;
  bool get hasSonicSpeed => extras.contains((CollectionExtra.sonic, ''));

  const CollectionConditionSummary({
    required this.difficulties,
    this.minRate,
    this.minFc,
    this.minFs,
    this.extras = const [],
  });

  bool get isAnyDifficulty => difficulties.isEmpty;

  bool get isPlayOnly =>
      minRate == null && minFc == null && minFs == null && !hasSpecialCondition;
}

/// 收藏品中的单条歌曲达成目标。
class CollectionProgressTarget {
  final CollectionRequiredSong requiredSong;
  final Song? song;
  final String resolvedSongId;
  final int? difficultyIndex;
  final bool isAnyDifficulty;
  final RecordItem? record;
  final bool completed;
  final String? minRate;
  final String? minFc;
  final String? minFs;

  const CollectionProgressTarget({
    required this.requiredSong,
    required this.song,
    required this.resolvedSongId,
    required this.difficultyIndex,
    required this.isAnyDifficulty,
    required this.record,
    required this.completed,
    this.minRate,
    this.minFc,
    this.minFs,
  });
}

/// 单个带歌曲要求收藏品的进度摘要。
class CollectionProgressEntry {
  final String collectionType;
  final Collection collection;
  final int completedCount;
  final int totalCount;
  final double progress;
  final double averageAchievement;
  final bool owned;
  final CollectionConditionSummary condition;
  final String searchIndex;

  const CollectionProgressEntry({
    required this.collectionType,
    required this.collection,
    required this.completedCount,
    required this.totalCount,
    required this.progress,
    required this.averageAchievement,
    required this.owned,
    required this.condition,
    required this.searchIndex,
  });

  bool get isCompleted => totalCount > 0 && completedCount >= totalCount;

  bool get isInProgress => completedCount > 0 && completedCount < totalCount;

  bool get isUnstarted => completedCount == 0;

  bool get isReadyToClaim => isCompleted && !owned;
}

/// 收藏品进度全量数据集。
class CollectionProgressDataset {
  final List<CollectionProgressEntry> entries;
  final bool hasUserRecords;
  final bool hasOwnedSnapshot;
  final int dataRevision;
  final int ownedRevision;

  const CollectionProgressDataset({
    required this.entries,
    required this.hasUserRecords,
    required this.hasOwnedSnapshot,
    required this.dataRevision,
    required this.ownedRevision,
  });
}

/// 单个收藏品的完整进度详情。
class CollectionProgressDetail {
  final CollectionProgressEntry summary;
  final List<CollectionProgressTarget> targets;
  final bool hasUserRecords;

  const CollectionProgressDetail({
    required this.summary,
    required this.targets,
    required this.hasUserRecords,
  });
}

class _EvalContext {
  final Map<String, Song> songsByTitleAndType;
  final Map<int, Song> songsById;
  final Map<int, Map<int, List<RecordItem>>> recordsBySongId;
  final AwmcOwnedCollectionSnapshot? ownedSnapshot;
  final int dataRevision;
  final int ownedRevision;

  const _EvalContext({
    required this.songsByTitleAndType,
    required this.songsById,
    required this.recordsBySongId,
    required this.ownedSnapshot,
    required this.dataRevision,
    required this.ownedRevision,
  });

  bool get hasUserRecords => recordsBySongId.isNotEmpty;
  bool get hasOwnedSnapshot => ownedSnapshot != null;
}

typedef _NormalizedRule = ({
  String? rate,
  String? fc,
  String? fs,
});

/// 带有歌曲要求的收藏品进度评估服务（称号、姓名框、背景、头像通用）。
class CollectionProgressService {
  static final CollectionProgressService _instance =
      CollectionProgressService._internal();
  factory CollectionProgressService() => _instance;
  CollectionProgressService._internal();

  /// 支持歌曲要求的收藏品类型（旅行伙伴与搭档不含 required 字段）。
  static const List<String> supportedTypes = <String>[
    'trophies',
    'plates',
    'frames',
    'icons',
  ];

  static const Set<String> _syncKeywords = <String>{
    'sync',
    'fs',
    'fsp',
    'fsd',
    'fsdp',
  };

  static const Map<String, int> _rateRanks = <String, int>{
    'd': 0,
    'c': 1,
    'b': 2,
    'bb': 3,
    'bbb': 4,
    'a': 5,
    'aa': 6,
    'aaa': 7,
    's': 8,
    'sp': 9,
    's+': 9,
    'ss': 10,
    'ssp': 11,
    'ss+': 11,
    'sss': 12,
    'sssp': 13,
    'sss+': 13,
  };

  static const Map<String, int> _fcRanks = <String, int>{
    'fc': 1,
    'fcp': 2,
    'fc+': 2,
    'ap': 3,
    'app': 4,
    'ap+': 4,
  };

  static const Map<String, int> _fsRanks = <String, int>{
    'sync': 1,
    'sc': 1,
    'fs': 2,
    'fsp': 3,
    'fs+': 3,
    'fsd': 4,
    'fdx': 4,
    'fsdp': 5,
    'fdx+': 5,
    'fdxp': 5,
  };

  static final RegExp _descRankRegex = RegExp(
    r'RANK\s*(SSS\+|SSS|SS\+|SS|S\+|S|AAA|AA|A)',
    caseSensitive: false,
  );

  static final _credit = RegExp(
    r'^(?:一回のクレジットで|1クレ(?:ジット)?で)(?:(\d+)回)?(プレイ|ALL PERFECT\+?|FULL SYNC DX\+?|CLEAR)$',
    caseSensitive: false,
  );
  static final _count = RegExp(
    r'^(\d+)\s*(回プレイ|MISS|人以上(?:でプレイ)?|人でプレイ|P側)$',
    caseSensitive: false,
  );
  static final _title = RegExp(r'^称号「(.+)」をセット(したプレイヤーと2人でプレイ)?$');
  static final _stars = RegExp(r'^でらっくスコア([☆★]+)$');
  static final _otherCondition = RegExp(
    r'クレジットで|^\d+(?:連奏|連続|コンボ|回プレイ)|^ライフ\d|^でらっくスコア|^1クレ',
  );
  static final _wideDigits = RegExp('[０-９]');

  static List<CollectionExtraRule> extraRules(String? description) {
    if (description == null || description.isEmpty) return const [];
    final rules = <CollectionExtraRule>{};
    // 只匹配独立条件段，避免把「全力ハッピーライフ」等曲名误判成游玩限制。
    for (final raw in description.split('/')) {
      final part = raw.trim().replaceAllMapped(_wideDigits,
          (m) => String.fromCharCode(m[0]!.codeUnitAt(0) - 0xfee0));
      final credit = _credit.firstMatch(part);
      final count = _count.firstMatch(part);
      final title = _title.firstMatch(raw.trim());
      final stars = _stars.firstMatch(part);
      if (credit != null) {
        rules.add(credit[1] == null
            ? (CollectionExtra.credit, '')
            : (CollectionExtra.repeat, credit[1]!));
      } else if (count != null) {
        final kind = switch (count[2]!.toUpperCase()) {
          '回プレイ' => CollectionExtra.plays,
          'MISS' => CollectionExtra.miss,
          '人でプレイ' => CollectionExtra.players,
          'P側' => CollectionExtra.side,
          _ => CollectionExtra.minimum,
        };
        rules.add((kind, count[1]!));
      } else if (title != null) {
        rules.add((
          title[2] == null ? CollectionExtra.title : CollectionExtra.partner,
          title[1]!
        ));
      } else if (stars != null) {
        rules.add((CollectionExtra.stars, stars[1]!.length.toString()));
      } else {
        final kind = switch (part.toUpperCase()) {
          'SPEED SONIC' => CollectionExtra.sonic,
          'マッチングプレイ' => CollectionExtra.matching,
          '勝利' => CollectionExtra.win,
          '敗北' => CollectionExtra.loss,
          'ムービーの明るさ「暗い」でプレイ' => CollectionExtra.dark,
          'ムービーの明るさ「明るい」でプレイ' => CollectionExtra.bright,
          _ => _otherCondition.hasMatch(part) ? CollectionExtra.unknown : null,
        };
        if (kind != null)
          rules.add((kind, kind == CollectionExtra.unknown ? raw.trim() : ''));
      }
    }
    if (rules.contains((CollectionExtra.win, '')) ||
        rules.contains((CollectionExtra.loss, ''))) {
      rules.remove((CollectionExtra.matching, ''));
    }
    return rules.isEmpty ? const [] : rules.toList(growable: false);
  }

  _EvalContext? _cachedContext;
  CollectionProgressDataset? _cachedDataset;
  Future<CollectionProgressDataset>? _loadingOverview;

  /// 判断一个收藏品是否包含歌曲要求。
  static bool hasSongRequirements(Collection collection) {
    final reqs = collection.required;
    if (reqs == null || reqs.isEmpty) return false;
    return reqs.any((r) => r.songs != null && r.songs!.isNotEmpty);
  }

  /// 清理缓存，在切换数据源、刷新成绩或恢复备份后调用。
  void clearCache() {
    _cachedContext = null;
    _cachedDataset = null;
    _loadingOverview = null;
  }

  /// 兼容已有服务命名约定。
  void clearRecordsCache() => clearCache();

  Future<_EvalContext> _loadContext({bool forceReload = false}) async {
    final currentDataRev = UserBest50Manager.dataRevision.value;
    final currentOwnedRev = AwmcCabinetData.ownedItemsRevision.value;
    final cached = _cachedContext;
    if (!forceReload &&
        cached != null &&
        cached.dataRevision == currentDataRev &&
        cached.ownedRevision == currentOwnedRev) {
      return cached;
    }

    final songsFuture = MaimaiMusicDataManager().getCachedSongs();
    final playDataFuture = UserPlayDataManager().getCachedUserPlayData();
    final ownedFuture = AwmcCabinetData.loadOwnedCollectionSnapshot();

    final songs = await songsFuture ?? const <Song>[];
    final playData = await playDataFuture;
    final ownedSnapshot = await ownedFuture;

    final songsByTitleAndType = <String, Song>{};
    final songsById = <int, Song>{};
    for (final song in songs) {
      final decodedTitle = LuoXueToDivingFishUtil.decodeUnicode(song.title);
      final normalizedType =
          LuoXueToDivingFishUtil.decodeUnicode(song.type).toLowerCase();
      songsByTitleAndType.putIfAbsent(
        '$decodedTitle|$normalizedType',
        () => song,
      );
      final numericId = int.tryParse(song.id);
      if (numericId != null) {
        songsById.putIfAbsent(numericId, () => song);
      }
    }

    final recordsBySongId = <int, Map<int, List<RecordItem>>>{};
    final rawRecords = playData?['records'];
    if (rawRecords is List) {
      for (final raw in rawRecords) {
        if (raw is! Map) continue;
        final item = RecordItem.fromJson(Map<String, dynamic>.from(raw));
        recordsBySongId
            .putIfAbsent(item.songId, () => {})
            .putIfAbsent(item.levelIndex, () => [])
            .add(item);
      }
    }

    final context = _EvalContext(
      songsByTitleAndType: songsByTitleAndType,
      songsById: songsById,
      recordsBySongId: recordsBySongId,
      ownedSnapshot: ownedSnapshot,
      dataRevision: currentDataRev,
      ownedRevision: currentOwnedRev,
    );
    _cachedContext = context;
    return context;
  }

  /// 加载全部带歌曲要求收藏品的达成进度（带内存复用与定期让帧）。
  Future<CollectionProgressDataset> loadOverview({
    bool forceRefresh = false,
  }) async {
    final currentDataRev = UserBest50Manager.dataRevision.value;
    final currentOwnedRev = AwmcCabinetData.ownedItemsRevision.value;
    final cached = _cachedDataset;
    if (!forceRefresh &&
        cached != null &&
        cached.dataRevision == currentDataRev &&
        cached.ownedRevision == currentOwnedRev) {
      return cached;
    }

    if (!forceRefresh && _loadingOverview != null) {
      return _loadingOverview!;
    }

    final future = _computeOverview(forceRefresh: forceRefresh);
    _loadingOverview = future;
    try {
      return await future;
    } finally {
      if (identical(_loadingOverview, future)) {
        _loadingOverview = null;
      }
    }
  }

  Future<CollectionProgressDataset> _computeOverview({
    required bool forceRefresh,
  }) async {
    final context = await _loadContext(forceReload: forceRefresh);
    final manager = CollectionsManager();
    final catalogs = await Future.wait<CollectionData?>(
      supportedTypes.map(
        (type) => manager.fetchCatalog(type, forceNetwork: forceRefresh),
      ),
    );

    final entries = <CollectionProgressEntry>[];
    var processed = 0;

    for (var i = 0; i < supportedTypes.length; i++) {
      final type = supportedTypes[i];
      final list = catalogs[i]?.entriesFor(type);
      if (list == null || list.isEmpty) continue;

      for (final collection in list) {
        if (!hasSongRequirements(collection)) continue;
        final result = _evaluateCollection(
          type: type,
          collection: collection,
          ctx: context,
          collectTargets: false,
        );
        if (result.summary.totalCount > 0) {
          entries.add(result.summary);
        }
        processed++;
        // 大循环按批让出事件循环，保证界面与过渡动画流畅。
        if (processed % 120 == 0) {
          await Future<void>.delayed(Duration.zero);
        }
      }
    }

    final dataset = CollectionProgressDataset(
      entries: entries,
      hasUserRecords: context.hasUserRecords,
      hasOwnedSnapshot: context.hasOwnedSnapshot,
      dataRevision: context.dataRevision,
      ownedRevision: context.ownedRevision,
    );
    _cachedDataset = dataset;
    return dataset;
  }

  /// 评估单个收藏品的完整歌曲达成列表（供详情页展示）。
  Future<CollectionProgressDetail> evaluateSingle(
    String collectionType,
    Collection collection, {
    bool forceReload = false,
  }) async {
    final context = await _loadContext(forceReload: forceReload);
    final evaluated = _evaluateCollection(
      type: collectionType,
      collection: collection,
      ctx: context,
      collectTargets: true,
    );
    return CollectionProgressDetail(
      summary: evaluated.summary,
      targets: evaluated.targets,
      hasUserRecords: context.hasUserRecords,
    );
  }

  ({CollectionProgressEntry summary, List<CollectionProgressTarget> targets})
      _evaluateCollection({
    required String type,
    required Collection collection,
    required _EvalContext ctx,
    required bool collectTargets,
  }) {
    final reqs = collection.required ?? const <CollectionRequired>[];
    final owned = ctx.ownedSnapshot != null &&
        ctx.ownedSnapshot!.supportsType(type) &&
        ctx.ownedSnapshot!.contains(type, collection.id);
    final extras = extraRules(collection.description);
    final byOwnership = extras.isNotEmpty;
    final seenTargets = <String>{};
    final allDifficulties = <int>{};
    String? minRate;
    String? minFc;
    String? minFs;

    final targets = <CollectionProgressTarget>[];
    var totalCount = 0;
    var completedCount = 0;
    var achievementSum = 0.0;
    final songTitlesForSearch = <String>{};

    for (final req in reqs) {
      final songs = req.songs;
      if (songs == null || songs.isEmpty) continue;

      final rule = _normalizeRule(req, collection.description);
      if (rule.rate != null &&
          _rateRank(rule.rate!) > _rateRank(minRate ?? '')) {
        minRate = rule.rate;
      } else {
        minRate ??= rule.rate;
      }
      if (rule.fc != null && _fcRank(rule.fc!) > _fcRank(minFc ?? '')) {
        minFc = rule.fc;
      } else {
        minFc ??= rule.fc;
      }
      if (rule.fs != null && _fsRank(rule.fs!) > _fsRank(minFs ?? '')) {
        minFs = rule.fs;
      } else {
        minFs ??= rule.fs;
      }

      final diffs = (req.difficulties ?? const <int>[])
          .where((d) => d >= 0 && d <= 4)
          .toList()
        ..sort();
      allDifficulties.addAll(diffs);

      for (final reqSong in songs) {
        if (!collectTargets) {
          songTitlesForSearch.add(reqSong.title.toLowerCase());
        }
        final matchedSong = _matchSong(reqSong, ctx);
        final resolvedId = _resolveSongId(reqSong, matchedSong);
        final numericId = int.tryParse(resolvedId) ?? 0;
        final songRecords = byOwnership ? null : ctx.recordsBySongId[numericId];
        final baseKey =
            '${reqSong.id}:${reqSong.title}:${reqSong.type.toLowerCase()}';

        if (diffs.isEmpty) {
          final targetKey = '$baseKey|any';
          if (!seenTargets.add(targetKey)) continue;

          final pickedRecord = _pickRecord(
            songRecords?.values.expand((items) => items),
            rule,
          );
          final isCompleted = byOwnership
              ? owned
              : pickedRecord != null && _satisfiesRule(pickedRecord, rule);
          totalCount++;
          if (isCompleted) completedCount++;
          if (pickedRecord != null) {
            achievementSum += pickedRecord.achievements.toDouble();
          }

          if (collectTargets) {
            targets.add(CollectionProgressTarget(
              requiredSong: reqSong,
              song: matchedSong,
              resolvedSongId: resolvedId,
              difficultyIndex: pickedRecord?.levelIndex,
              isAnyDifficulty: true,
              record: pickedRecord,
              completed: isCompleted,
              minRate: rule.rate,
              minFc: rule.fc,
              minFs: rule.fs,
            ));
          }
        } else {
          for (final diff in diffs) {
            final record = _pickRecord(songRecords?[diff], rule);
            // 曲库明确没有该难度（如多数曲目没有 Re:MASTER）且玩家也无记录时跳过。
            if (matchedSong != null &&
                matchedSong.ds.isNotEmpty &&
                diff >= matchedSong.ds.length &&
                record == null) {
              continue;
            }
            final targetKey = '$baseKey|$diff';
            if (!seenTargets.add(targetKey)) continue;

            final isCompleted = byOwnership
                ? owned
                : record != null && _satisfiesRule(record, rule);
            totalCount++;
            if (isCompleted) completedCount++;
            if (record != null) {
              achievementSum += record.achievements.toDouble();
            }

            if (collectTargets) {
              targets.add(CollectionProgressTarget(
                requiredSong: reqSong,
                song: matchedSong,
                resolvedSongId: resolvedId,
                difficultyIndex: diff,
                isAnyDifficulty: false,
                record: record,
                completed: isCompleted,
                minRate: rule.rate,
                minFc: rule.fc,
                minFs: rule.fs,
              ));
            }
          }
        }
      }
    }

    // 曲库缺少对应难度时，仍可直接根据持有状态判断整项进度。
    if (byOwnership && totalCount == 0 && hasSongRequirements(collection)) {
      totalCount = 1;
      completedCount = owned ? 1 : 0;
    }
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final avgAchievement = totalCount > 0 ? achievementSum / totalCount : 0.0;
    final searchBuffer = StringBuffer()
      ..write(collection.name.toLowerCase())
      ..write('\n')
      ..write('#${collection.id}')
      ..write('\n')
      ..write(collection.id.toString());
    if (collection.description != null && collection.description!.isNotEmpty) {
      searchBuffer
        ..write('\n')
        ..write(collection.description!.toLowerCase());
    }
    if (songTitlesForSearch.isNotEmpty) {
      searchBuffer
        ..write('\n')
        ..write(songTitlesForSearch.join('\n'));
    }

    return (
      summary: CollectionProgressEntry(
        collectionType: type,
        collection: collection,
        completedCount: completedCount,
        totalCount: totalCount,
        progress: progress,
        averageAchievement: avgAchievement,
        owned: owned,
        condition: CollectionConditionSummary(
          difficulties: allDifficulties,
          minRate: minRate,
          minFc: minFc,
          minFs: minFs,
          extras: extras,
        ),
        searchIndex: searchBuffer.toString(),
      ),
      targets: targets,
    );
  }

  Song? _matchSong(CollectionRequiredSong reqSong, _EvalContext ctx) {
    final targetType = reqSong.type.toLowerCase();
    final title = LuoXueToDivingFishUtil.decodeUnicode(reqSong.title);
    final byTitle = (targetType == 'standard'
            ? ctx.songsByTitleAndType['$title|sd']
            : null) ??
        ctx.songsByTitleAndType['$title|$targetType'];
    if (byTitle != null) return byTitle;

    // 曲名有细微编码/符号差异时按换算后的数字 ID 兜底匹配。
    final fallbackId = _fallbackNumericId(reqSong);
    if (fallbackId > 0) {
      return ctx.songsById[fallbackId];
    }
    return null;
  }

  int _fallbackNumericId(CollectionRequiredSong reqSong) {
    final id = reqSong.id;
    if (id <= 0) return 0;
    if (reqSong.type.toLowerCase() == 'dx' && id < 10000) {
      return id + 10000;
    }
    return id;
  }

  String _resolveSongId(CollectionRequiredSong reqSong, Song? matchedSong) {
    if (matchedSong != null && matchedSong.id.isNotEmpty) {
      return matchedSong.id;
    }
    final fallbackId = _fallbackNumericId(reqSong);
    return fallbackId > 0 ? fallbackId.toString() : reqSong.id.toString();
  }

  _NormalizedRule _normalizeRule(
    CollectionRequired req,
    String? description,
  ) {
    String? rate = _normalizeRateCode(req.rate);
    String? fc;
    String? fs = _normalizeFsCode(req.fs);

    // 落雪上游的 fc 字段有时混入同步类型（fs/fsd/fsp/fsdp/sync），需分流。
    final rawFc = req.fc?.trim().toLowerCase() ?? '';
    if (rawFc.isNotEmpty) {
      if (_syncKeywords.contains(rawFc)) {
        final candidateFs = _normalizeFsCode(rawFc);
        if (candidateFs != null &&
            (fs == null || _fsRank(candidateFs) > _fsRank(fs))) {
          fs = candidateFs;
        }
      } else {
        fc = _normalizeFcCode(rawFc);
      }
    }

    final desc = description ?? '';
    final lowerDesc = desc.toLowerCase();

    // 部分收藏品的 rate 字段未填，从官方描述中补充 RANK / CLEAR 要求。
    if (rate == null && fc == null && fs == null && desc.isNotEmpty) {
      final rankMatch = _descRankRegex.firstMatch(desc);
      if (rankMatch != null) {
        rate = _normalizeRateCode(rankMatch.group(1));
      } else if (lowerDesc.contains('clear')) {
        rate = 'a';
      }
    }

    return (
      rate: rate,
      fc: fc,
      fs: fs,
    );
  }

  /// 各项条件必须由同一次游玩满足。优先展示达标成绩，否则展示最高分。
  RecordItem? _pickRecord(Iterable<RecordItem>? records, _NormalizedRule rule) {
    if (records == null) return null;
    RecordItem? best;
    bool matched = false;
    for (final item in records) {
      final meetsRule = _satisfiesRule(item, rule);
      if (best == null ||
          (meetsRule && !matched) ||
          (meetsRule == matched && _compareRecords(item, best) > 0)) {
        best = item;
        matched = meetsRule;
      }
    }
    return best;
  }

  int _compareRecords(RecordItem a, RecordItem b) {
    final score = a.achievements.compareTo(b.achievements);
    if (score != 0) return score;
    final fc = _fcRank(a.fc).compareTo(_fcRank(b.fc));
    if (fc != 0) return fc;
    final fs = _fsRank(a.fs).compareTo(_fsRank(b.fs));
    if (fs != 0) return fs;
    return a.levelIndex.compareTo(b.levelIndex);
  }

  bool _satisfiesRule(RecordItem record, _NormalizedRule rule) {
    final achievements = record.achievements.toDouble();
    if (achievements <= 0) return false;

    if (rule.rate != null) {
      final requiredRank = _rateRank(rule.rate!);
      final byScore = StringUtil.rateCodeFromAchievement(achievements);
      final byField = _normalizeRateCode(record.rate);
      final actualRank = [
        _rateRank(byScore),
        if (byField != null) _rateRank(byField),
      ].reduce((a, b) => a > b ? a : b);
      if (actualRank < requiredRank) return false;
    }

    if (rule.fc != null) {
      if (_fcRank(record.fc) < _fcRank(rule.fc!)) return false;
    }

    if (rule.fs != null) {
      if (_fsRank(record.fs) < _fsRank(rule.fs!)) return false;
    }

    return true;
  }

  String? _normalizeRateCode(String? raw) {
    final code = raw?.trim().toLowerCase() ?? '';
    if (code.isEmpty) return null;
    return switch (code) {
      's+' => 'sp',
      'ss+' => 'ssp',
      'sss+' => 'sssp',
      _ => _rateRanks.containsKey(code) ? code : null,
    };
  }

  String? _normalizeFcCode(String? raw) {
    final code = raw?.trim().toLowerCase() ?? '';
    if (code.isEmpty) return null;
    return switch (code) {
      'fc+' => 'fcp',
      'ap+' => 'app',
      _ => _fcRanks.containsKey(code) ? code : null,
    };
  }

  String? _normalizeFsCode(String? raw) {
    final code = raw?.trim().toLowerCase() ?? '';
    if (code.isEmpty) return null;
    return switch (code) {
      'fs+' => 'fsp',
      'fdx' => 'fsd',
      'fdx+' || 'fdxp' => 'fsdp',
      'sc' => 'sync',
      _ => _fsRanks.containsKey(code) ? code : null,
    };
  }

  int _rateRank(String raw) => _rateRanks[raw.trim().toLowerCase()] ?? -1;

  int _fcRank(String raw) => _fcRanks[raw.trim().toLowerCase()] ?? 0;

  int _fsRank(String raw) => _fsRanks[raw.trim().toLowerCase()] ?? 0;
}
