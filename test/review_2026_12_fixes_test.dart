import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_first_flutter_app/entity/DXRating/MaiTagsModel.dart';
import 'package:my_first_flutter_app/entity/DivingFish/RecordItem.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/entity/LuoXue/LuoXueSongEntity.dart';
import 'package:my_first_flutter_app/manager/DXRating/MaiTagsManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/manager/DivingFish/UserBest50Manager.dart';
import 'package:my_first_flutter_app/manager/LuoXue/LuoXueSongsManager.dart';
import 'package:my_first_flutter_app/page/ChartPlay/PersonalizedChartPlayConfigure.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcQrSyncService.dart';
import 'package:my_first_flutter_app/service/AWMC/AwmcQuickSyncCore.dart';
import 'package:my_first_flutter_app/service/RankTable/RankTableService.dart';
import 'package:my_first_flutter_app/service/Score/PersonalizedScoreService.dart';
import 'package:my_first_flutter_app/utils/RatingFormula.dart';
import 'package:shared_preferences/shared_preferences.dart';

Song _makeSong({
  required String id,
  required String title,
  String type = 'SD',
  String from = 'maimai でらっくす PRiSM',
  bool isNew = false,
  bool isExtra = false,
  List<int> cids = const [1, 2, 3, 4],
  List<double> ds = const [10.0, 11.0, 12.0, 13.7],
}) =>
    Song(
      id: id,
      title: title,
      type: type,
      ds: ds,
      level: [for (final d in ds) d.toStringAsFixed(1)],
      cids: cids,
      charts: [
        for (var i = 0; i < ds.length; i++)
          Chart(notes: const [100, 10, 10, 10, 10], charter: 'Test'),
      ],
      basicInfo: BasicInfo(
        title: title,
        artist: 'Artist',
        genre: 'POPS&アニメ',
        bpm: 150,
        releaseDate: '2025-01-01',
        from: from,
        isNew: isNew,
      ),
      isExtra: isExtra,
    );

RecordItem _makeRecord({
  required int songId,
  required String title,
  required double achievements,
  required int ra,
  required double ds,
  int levelIndex = 3,
  String type = 'SD',
  String fc = '',
}) =>
    RecordItem.fromJson({
      'song_id': songId,
      'title': title,
      'achievements': achievements,
      'dxScore': 1000,
      'fc': fc,
      'fs': '',
      'level': ds.toStringAsFixed(1),
      'level_index': levelIndex,
      'level_label': 'Master',
      'ra': ra,
      'rate': 'sss',
      'type': type,
      'ds': ds,
    });

LuoXueSongEntity _makeLxEntity(List<LuoXueSong> songs) => LuoXueSongEntity(
      songs: songs,
      genres: const [],
      versions: const [],
    );

LuoXueSong _makeLxSong({
  required int id,
  required String title,
  bool? disabled,
  List<LuoXueSongDifficulty>? standard,
  List<LuoXueSongDifficulty>? dx,
}) =>
    LuoXueSong(
      id: id,
      title: title,
      artist: 'Artist',
      genre: 'POPS',
      bpm: 150,
      version: 24000,
      disabled: disabled,
      difficulties: LuoXueSongDifficulties(standard: standard, dx: dx),
    );

LuoXueSongDifficulty _makeLxDiff({
  required String type,
  required int difficulty,
  required num levelValue,
  bool? locked,
  int? lockType,
}) =>
    LuoXueSongDifficulty(
      type: type,
      difficulty: difficulty,
      level: '$levelValue',
      levelValue: levelValue,
      noteDesigner: 'Tester',
      version: 24000,
      locked: locked,
      lockType: lockType,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MaimaiMusicDataManager().invalidateCache();
    LuoXueSongsManager().resetForTesting();
    MaiTagsManager().resetForTesting();
  });

  group('01 & 06 · Best50 口径统一与曲库签名缓存失效', () {
    test('evaluateAndSplitRawRecords 与主榜共用 DX 2027 重算和归档排除规则', () {
      final catalog = [
        _makeSong(
          id: '100',
          title: 'Circle New',
          from: 'maimai でらっくす CiRCLE',
          isNew: true,
          cids: const [10, 11, 12, 13],
          ds: const [10.0, 11.0, 12.0, 14.0],
        ),
        _makeSong(
          id: '200',
          title: 'Upgraded Old',
          ds: const [10.0, 11.0, 12.0, 14.0],
        ),
        _makeSong(
          id: '201',
          title: 'Downgraded Old',
          ds: const [10.0, 11.0, 12.0, 13.0],
        ),
        _makeSong(
          id: '510',
          title: 'Archived',
          ds: const [10.0, 11.0, 12.0, 14.9],
        ),
      ];
      final expectedUp = RatingFormula.singleChartRa(
        14.0,
        100.0,
        fc: '',
        apBonusEnabled: RatingFormula.apBonusEnabled,
      );
      final expectedDown = RatingFormula.singleChartRa(
        13.0,
        100.0,
        fc: '',
        apBonusEnabled: RatingFormula.apBonusEnabled,
      );
      final rawRecords = [
        _makeRecord(
          songId: 100,
          title: 'Circle New',
          achievements: 100.0,
          ra: 100,
          ds: 13.0,
        ).toJson(),
        _makeRecord(
          songId: 200,
          title: 'Upgraded Old',
          achievements: 100.0,
          ra: 299,
          ds: 13.9,
        ).toJson(),
        _makeRecord(
          songId: 201,
          title: 'Downgraded Old',
          achievements: 100.0,
          ra: 300,
          ds: 13.9,
        ).toJson(),
        _makeRecord(
          songId: 510,
          title: 'Archived',
          achievements: 100.5,
          ra: 333,
          ds: 14.9,
        ).toJson(),
      ];

      final split =
          UserBest50Manager.evaluateAndSplitRawRecords(rawRecords, catalog);
      final idsOld = split.oldRecords.map((r) => r['song_id']).toList();
      final idsNew = split.newRecords.map((r) => r['song_id']).toList();

      expect(idsNew, [100]);
      expect(idsOld, [200, 201]);
      expect(split.oldRecords[0]['ra'], expectedUp);
      expect(split.oldRecords[1]['ra'], expectedDown);
    });

    test('computeCatalogSignature 对定数与新旧曲变化稳定敏感', () {
      final base = [
        _makeSong(id: '1', title: 'A', isNew: false, ds: const [13.5]),
      ];
      final sameCopy = [
        _makeSong(id: '1', title: 'A', isNew: false, ds: const [13.5]),
      ];
      final dsChanged = [
        _makeSong(id: '1', title: 'A', isNew: false, ds: const [13.6]),
      ];
      final newChanged = [
        _makeSong(id: '1', title: 'A', isNew: true, ds: const [13.5]),
      ];
      final sigBase = MaimaiMusicDataManager.computeCatalogSignature(base);
      expect(sigBase, isNotEmpty);
      expect(MaimaiMusicDataManager.computeCatalogSignature(sameCopy), sigBase);
      expect(
        MaimaiMusicDataManager.computeCatalogSignature(dsChanged),
        isNot(sigBase),
      );
      expect(
        MaimaiMusicDataManager.computeCatalogSignature(newChanged),
        isNot(sigBase),
      );
    });
  });

  group('02 · 谱面包后台流式解压', () {
    test('带视频与无视频测试包均能后台流式解压，损坏包返回 invalidArchive', () async {
      final tempDir = await Directory.systemTemp.createTemp('chart_pkg_test_');
      addTearDown(() async {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      Future<File> writeZip(String name, Map<String, List<int>> files) async {
        final archive = Archive();
        files.forEach((path, bytes) {
          archive.addFile(ArchiveFile(path, bytes.length, bytes));
        });
        final encoded = ZipEncoder().encode(archive);
        final file = File('${tempDir.path}/$name');
        await file.writeAsBytes(encoded, flush: true);
        return file;
      }

      final withVideo = await writeZip('video.adx', {
        'song/maidata.txt': utf8.encode('&title=Test\n&inote_5=(120){1}1,\n'),
        'song/bg.png': [1, 2, 3, 4],
        'song/track.mp3': [5, 6, 7, 8],
        'song/pv.mp4': List<int>.filled(1024, 9),
      });
      final res1 = await extractChartPackageFileForTest(
        withVideo.path,
        '${tempDir.path}/stage1',
        stamp: 100,
      );
      expect(res1.videoStagingPath, isNotNull);
      expect(File(res1.videoStagingPath!).lengthSync(), 1024);
      expect(File(res1.imageStagingPath!).existsSync(), isTrue);
      expect(File(res1.audioStagingPath!).existsSync(), isTrue);
      expect(res1.maidataContent, contains('&title=Test'));

      final noVideo = await writeZip('novideo.zip', {
        'maidata.txt': utf8.encode('&title=NoVideo\n&inote_4=(120){1}2,\n'),
        'bg.jpg': [1, 2],
      });
      final res2 = await extractChartPackageFileForTest(
        noVideo.path,
        '${tempDir.path}/stage2',
        stamp: 200,
      );
      expect(res2.videoStagingPath, isNull);
      expect(res2.imageStagingPath, isNotNull);
      expect(res2.maidataContent, contains('&title=NoVideo'));

      final bad = File('${tempDir.path}/bad.adx');
      await bad.writeAsBytes(Uint8List.fromList([0, 1, 2, 3]), flush: true);
      final res3 = await extractChartPackageFileForTest(
        bad.path,
        '${tempDir.path}/stage3',
        stamp: 300,
      );
      expect(res3.maidataContent, isNull);
    });
  });

  group('07 · 落雪普通与快速同步口径统一', () {
    test('disabled、归档 DX 与同编号合法 ST 处理一致', () {
      final catalog = AwmcQrSyncService.parseLuoXueSupportedCatalog([
        {
          'id': 1150,
          'disabled': true,
          'difficulties': {
            'standard': [
              {'difficulty': 3},
            ],
            'dx': [
              {'difficulty': 3},
            ],
          },
        },
        {
          'id': 200,
          'difficulties': {
            'standard': [
              {'difficulty': 3},
            ],
          },
        },
      ]);

      expect(catalog.disabledSongIds.contains(1150), isTrue);
      expect(catalog.disabledSongIds.contains(11150), isTrue);
      expect(catalog.charts.contains('200/3/SD'), isTrue);

      final disabledScore = AwmcQuickScore(1150, 3, 1000000, 1000);
      final disabledDxScore = AwmcQuickScore(11150, 3, 1000000, 1000);
      final validStScore = AwmcQuickScore(200, 3, 1000000, 1000);
      final archivedDxScore = AwmcQuickScore(11197, 3, 1000000, 1000);
      final archivedLegacyBaseScore = AwmcQuickScore(1197, 3, 1000000, 1000);

      expect(
        AwmcQrSyncService.isLuoXueScoreUploadable(
          disabledScore,
          supportedCharts: catalog.charts,
          disabledSongIds: catalog.disabledSongIds,
        ),
        isFalse,
      );
      expect(
        AwmcQrSyncService.isLuoXueScoreUploadable(
          disabledDxScore,
          supportedCharts: catalog.charts,
          disabledSongIds: catalog.disabledSongIds,
        ),
        isFalse,
      );
      expect(
        AwmcQrSyncService.isLuoXueScoreUploadable(
          validStScore,
          supportedCharts: catalog.charts,
          disabledSongIds: catalog.disabledSongIds,
        ),
        isTrue,
      );
      expect(
        AwmcQrSyncService.isLuoXueScoreUploadable(
          archivedDxScore,
          supportedCharts: catalog.charts,
          disabledSongIds: catalog.disabledSongIds,
        ),
        isFalse,
      );
      expect(
        AwmcQrSyncService.isLuoXueScoreUploadable(
          archivedLegacyBaseScore,
          supportedCharts: catalog.charts,
          disabledSongIds: catalog.disabledSongIds,
        ),
        isFalse,
      );
    });
  });

  group('08 · 落雪曲库并发刷新与清缓存保护', () {
    test('普通请求 A 慢读缓存期间强制请求 B 先成功，A 不覆盖也不补发请求，清缓存后旧请求不复活数据', () async {
      final manager = LuoXueSongsManager();
      final cacheReadCompleter = Completer<({LuoXueSongEntity? entity, int? timestampMs})>();
      final completerB = Completer<LuoXueSongEntity?>();
      final completerC = Completer<LuoXueSongEntity?>();
      final entityOld = _makeLxEntity([_makeLxSong(id: 1, title: 'Old')]);
      final entityNew = _makeLxEntity([_makeLxSong(id: 2, title: 'New')]);
      var callIndex = 0;
      var nowMs = const Duration(days: 2).inMilliseconds;
      final writes = <({String title, int ts})>[];

      manager.nowMsProviderForTest = () => nowMs;
      manager.cacheReaderForTest = () => cacheReadCompleter.future;
      manager.cacheWriterForTest = (entity, ts) async {
        writes.add((title: entity.songs.first.title, ts: ts));
      };
      manager.networkFetcherForTest = () {
        callIndex++;
        return callIndex == 1 ? completerB.future : completerC.future;
      };

      // A 先发起普通加载但卡在读磁盘缓存；B 后发起强制刷新并先成功写入。
      final futureA = manager.getLuoXueSongs(forceNetwork: false);
      final futureB = manager.getLuoXueSongs(forceNetwork: true);
      await Future<void>.delayed(Duration.zero);
      nowMs = const Duration(days: 2, hours: 1).inMilliseconds;
      completerB.complete(entityNew);
      final resultB = await futureB;
      expect(resultB?.songs.first.title, 'New');
      expect(writes.length, 1);
      expect(writes.first.title, 'New');
      expect(writes.first.ts, nowMs);

      // A 随后完成过期旧缓存读取：应直接返回 B 的新数据，不覆写也不补发请求。
      cacheReadCompleter.complete((entity: entityOld, timestampMs: 1));
      final resultA = await futureA;
      expect(resultA?.songs.first.title, 'New');
      expect(callIndex, 1);
      expect(writes.length, 1);

      // 并发发起强制刷新并在返回前清缓存，旧请求不应复活已清数据。
      final futureC = manager.getLuoXueSongs(forceNetwork: true);
      await manager.clearCache();
      completerC.complete(entityOld);
      await futureC;
      expect(writes.length, 1);
    });
  });

  group('09 & 10 · 随机段位多区间配对与允许曲池统一', () {
    test('多区间规则不扩宽范围，详情允许集合排除 disabled 与 lock_type 2/4', () {
      const course = RandomRankCourse(
        id: 999,
        name: 'TEST',
        initialHp: 100,
        greatDamage: 1,
        goodDamage: 2,
        missDamage: 5,
        healAmount: 10,
        levelRanges: [
          RandomRankLevelRange(minLevel: 13.7, maxLevel: 13.9, difficulties: [3]),
          RandomRankLevelRange(minLevel: 14.2, maxLevel: 14.5, difficulties: [4]),
        ],
      );

      expect(course.matchesChart(3, 13.8), isTrue);
      expect(course.matchesChart(4, 14.3), isTrue);
      expect(course.matchesChart(3, 14.4), isFalse);
      expect(course.matchesChart(4, 13.8), isFalse);
      expect(course.matchesChart(3, 14.0), isFalse);

      final entity = _makeLxEntity([
        _makeLxSong(
          id: 10,
          title: 'Allowed',
          standard: [_makeLxDiff(type: 'standard', difficulty: 3, levelValue: 13.8)],
        ),
        _makeLxSong(
          id: 11,
          title: 'Locked2',
          standard: [
            _makeLxDiff(
              type: 'standard',
              difficulty: 3,
              levelValue: 13.8,
              locked: true,
              lockType: 2,
            ),
          ],
        ),
        _makeLxSong(
          id: 12,
          title: 'Disabled',
          disabled: true,
          standard: [_makeLxDiff(type: 'standard', difficulty: 3, levelValue: 13.8)],
        ),
        _makeLxSong(
          id: 13,
          title: 'Mismatched',
          standard: [_makeLxDiff(type: 'standard', difficulty: 3, levelValue: 14.4)],
        ),
      ]);

      final detail = RankListService().computeRandomCoursePoolDetail(course, entity);
      expect(detail.totalCharts, 2);
      expect(detail.excluded.map((e) => e.songId).toList(), ['11']);
      expect(detail.allowedCharts, {('10', 3)});
    });
  });

  group('12 · 个性化查分选项串行写盘', () {
    test('并发 saveSelectedOptions 严格按调用顺序落盘', () async {
      final service = PersonalizedScoreService();
      await Future.wait([
        service.saveSelectedOptions(
          level: '13',
          titleType: 'ALL',
          difficulty: 3,
          showListMode: true,
          useLevelDisplay: true,
          mode: 'level',
          charter: '',
        ),
        service.saveSelectedOptions(
          level: '14+',
          titleType: 'ALL',
          difficulty: 4,
          showListMode: false,
          useLevelDisplay: false,
          mode: 'tag',
          charter: '',
          tagId: 42,
          tagSource: 'dxrating',
          tagName: 'TestTag',
        ),
      ]);
      final saved = await service.getSavedOptions();
      expect(saved['level'], '14+');
      expect(saved['difficulty'], 4);
      expect(saved['mode'], 'tag');
      expect(saved['tagId'], 42);
      expect(saved['tagSource'], 'dxrating');
      expect(saved['showListMode'], isFalse);
    });
  });

  group('14、15、16 · DXRating 标签有效期校验、索引复用', () {
    test('内存缓存超 6 小时仍先返回旧对象并触发单飞后台校验，getTagsForChart O(1) 复用去重保序',
        () async {
      final manager = MaiTagsManager();
      final entity = MaiTagsEntity(
        tags: [
          TagItem(
            id: 1,
            localizedName:
                LocalizedName(zhHans: '配置A', en: 'A', ja: 'A', ko: 'A'),
            localizedDescription:
                LocalizedDescription(zhHans: '', en: '', ja: '', ko: ''),
            groupId: 1,
          ),
          TagItem(
            id: 2,
            localizedName:
                LocalizedName(zhHans: '难度B', en: 'B', ja: 'B', ko: 'B'),
            localizedDescription:
                LocalizedDescription(zhHans: '', en: '', ja: '', ko: ''),
            groupId: 2,
          ),
        ],
        tagGroups: const [],
        tagSongs: [
          TagSongItem(
            songId: 'SongX',
            sheetType: 'dx',
            sheetDifficulty: 'master',
            tagId: 2,
          ),
          TagSongItem(
            songId: 'SongX',
            sheetType: 'dx',
            sheetDifficulty: 'master',
            tagId: 1,
          ),
          TagSongItem(
            songId: 'SongX',
            sheetType: 'dx',
            sheetDifficulty: 'master',
            tagId: 2,
          ),
        ],
      );

      var nowMs = 100000000;
      var fetchCalls = 0;
      manager.nowMsProviderForTest = () => nowMs;
      manager.fetcherForTest = ({required bool useEtag}) async {
        fetchCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return true;
      };
      manager.seedMemoryCacheForTest(entity, cachedAtMs: nowMs);

      // 未过期：不触发校验
      final hitFresh = await manager.getServerTags();
      expect(identical(hitFresh, entity), isTrue);
      expect(fetchCalls, 0);

      // 超过 6 小时：先返回旧实体，并仅触发一次后台校验（并发单飞）
      nowMs += const Duration(hours: 6, minutes: 1).inMilliseconds;
      final r1 = await manager.getServerTags();
      final r2 = await manager.getServerTags();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(identical(r1, entity), isTrue);
      expect(identical(r2, entity), isTrue);
      expect(fetchCalls, 1);

      // 索引复用去重并保持原始顺序
      final tags = manager.getTagsForChart(
        entity,
        songTitle: 'SongX',
        sheetType: 'dx',
        sheetDifficulty: 'master',
      );
      expect(tags.map((t) => t.id).toList(), [2, 1]);
    });
  });
}
