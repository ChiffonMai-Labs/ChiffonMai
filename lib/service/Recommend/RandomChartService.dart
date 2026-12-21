import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:my_first_flutter_app/entity/DivingFish/Song.dart';
import 'package:my_first_flutter_app/manager/DivingFish/MaimaiMusicDataManager.dart';
import 'package:my_first_flutter_app/constant/VersionListConstant.dart';
import 'package:my_first_flutter_app/service/RankTable/RankTableService.dart';

class RandomChartService {
  static const int minimumDrawCount = 2;
  static const int maximumDrawCount = 100;
  static const int masterPresetCount = 4;

  // 单例模式
  static final RandomChartService _instance = RandomChartService._internal();
  factory RandomChartService() => _instance;
  RandomChartService._internal();

  // 随机抽取歌曲
  Future<List<Song>> randomDrawSongs({
    int count = masterPresetCount,
    double? minDs,
    double? maxDs,
    List<String>? versions,
    List<String>? genres,
    bool requireMaster = false,
    bool excludeSixDigitId = false,
    Set<int>? requiredDifficulties,
    List<RandomRankLevelRange>? levelRanges,
    Set<(String songId, int levelIndex)>? allowedCharts,
    Set<(String songId, int levelIndex)>? excludedCharts,
    ValueChanged<List<Song>>? onPreviewCandidates,
  }) async {
    if (count < minimumDrawCount || count > maximumDrawCount) {
      throw RangeError.range(
          count, minimumDrawCount, maximumDrawCount, 'count');
    }
    // 获取所有歌曲
    final manager = MaimaiMusicDataManager();
    final allSongs = await manager.getCachedSongs();

    final effectiveDifficulties = requiredDifficulties ??
        (requireMaster ? const {ChartDifficulty.master, ChartDifficulty.reMaster} : null);

    debugPrint('[RandomChartService] randomDrawSongs - 开始随机抽歌');
    debugPrint(
        '[RandomChartService] 筛选条件: count=$count, minDs=$minDs, maxDs=$maxDs, requireMaster=$requireMaster, difficulties=$effectiveDifficulties, levelRanges=${levelRanges?.length ?? 0}, allowedCharts=${allowedCharts?.length}, excludeSixDigitId=$excludeSixDigitId, excludedCharts=${excludedCharts?.length ?? 0}');
    debugPrint('[RandomChartService] 版本筛选: ${versions?.length ?? 0} 个版本');
    debugPrint('[RandomChartService] 流派筛选: ${genres?.length ?? 0} 个流派');

    if (allSongs == null || allSongs.isEmpty) {
      debugPrint('[RandomChartService] 歌曲列表为空');
      return [];
    }

    debugPrint('[RandomChartService] 初始歌曲总数: ${allSongs.length}');

    // 过滤歌曲（排除从maidata追加的歌曲）
    List<Song> filteredSongs = allSongs.where((song) {
      // 过滤掉从maidata追加的歌曲（cids全为0表示从maidata解析）
      if (_isMaidataSong(song)) {
        return false;
      }

      // 排除6位数ID的歌曲
      if (excludeSixDigitId) {
        if (song.id.length >= 6) {
          return false;
        }
      }

      // 优先使用与详情曲池完全一致的 (songId, levelIndex) 允许集合。
      if (allowedCharts != null) {
        var hasValidChart = false;
        for (var i = 0; i < song.ds.length; i++) {
          if (excludedCharts != null && excludedCharts.contains((song.id, i))) {
            continue;
          }
          if (allowedCharts.contains((song.id, i))) {
            hasValidChart = true;
            break;
          }
        }
        if (!hasValidChart) {
          return false;
        }
      } else if (levelRanges != null && levelRanges.isNotEmpty) {
        // 缺少落雪曲库降级时仍按每段 (difficulty, minLevel..maxLevel) 精确配对。
        var hasValidChart = false;
        for (var i = 0; i < song.ds.length; i++) {
          if (excludedCharts != null && excludedCharts.contains((song.id, i))) {
            continue;
          }
          final ds = song.ds[i];
          for (final range in levelRanges) {
            if (range.difficulties.contains(i) &&
                ds >= range.minLevel - 1e-6 &&
                ds <= range.maxLevel + 1e-6) {
              hasValidChart = true;
              break;
            }
          }
          if (hasValidChart) break;
        }
        if (!hasValidChart) {
          return false;
        }
      } else if (effectiveDifficulties != null) {
        // 若指定难度集合（如随机段位 EXPERT / MASTER+Re:MASTER），仅匹配对应难度且未排除的谱面
        var hasValidChart = false;
        for (var i = 0; i < song.ds.length; i++) {
          if (!effectiveDifficulties.contains(i)) continue;
          if (excludedCharts != null && excludedCharts.contains((song.id, i))) {
            continue;
          }
          final ds = song.ds[i];
          final meetsMin = minDs == null || ds >= minDs;
          final meetsMax = maxDs == null || ds <= maxDs;
          if (meetsMin && meetsMax) {
            hasValidChart = true;
            break;
          }
        }
        if (!hasValidChart) {
          return false;
        }
      } else if (minDs != null || maxDs != null) {
        // 未限定难度时的定数过滤
        bool hasValidDs = false;
        for (int i = 0; i < song.ds.length; i++) {
          if (excludedCharts != null && excludedCharts.contains((song.id, i))) {
            continue;
          }
          double ds = song.ds[i];
          bool meetsMin = minDs == null || ds >= minDs;
          bool meetsMax = maxDs == null || ds <= maxDs;
          if (meetsMin && meetsMax) {
            hasValidDs = true;
            break;
          }
        }
        if (!hasValidDs) {
          return false;
        }
      }

      // 版本过滤（支持多选）
      if (versions != null && versions.isNotEmpty) {
        if (!versions.contains(song.basicInfo.from)) {
          return false;
        }
      }

      // 流派过滤（支持多选）
      if (genres != null && genres.isNotEmpty) {
        if (!genres.contains(song.basicInfo.genre)) {
          return false;
        }
      }

      return true;
    }).toList();

    // 缓存中同一 ID 即使重复出现，本次结果也只保留一份。
    final seenSongIds = <String>{};
    filteredSongs =
        filteredSongs.where((song) => seenSongIds.add(song.id)).toList();

    debugPrint('[RandomChartService] 过滤后歌曲数: ${filteredSongs.length}');

    // 如果过滤后没有歌曲，返回空列表并打印调试信息
    if (filteredSongs.isEmpty) {
      debugPrint('[RandomChartService] 过滤后没有符合条件的歌曲');

      // 调试：打印一些符合条件的歌曲信息
      debugPrint('[RandomChartService] 调试：检查定数范围...');
      List<Song> dsTest = allSongs.where((song) {
        if (_isMaidataSong(song)) return false;
        if (excludeSixDigitId && song.id.length >= 6) return false;
        if (minDs != null || maxDs != null) {
          for (int i = 0; i < song.ds.length; i++) {
            double ds = song.ds[i];
            bool meetsMin = minDs == null || ds >= minDs;
            bool meetsMax = maxDs == null || ds <= maxDs;
            if (requireMaster) {
              if (i >= song.level.length) continue;
              String level = song.level[i];
              if ((level == ChartDifficulty.masterLabel ||
                      level == ChartDifficulty.reMasterLabel) &&
                  meetsMin &&
                  meetsMax) {
                return true;
              }
            } else if (meetsMin && meetsMax) {
              return true;
            }
          }
          return false;
        }
        return true;
      }).toList();
      debugPrint('[RandomChartService] 仅定数过滤后: ${dsTest.length} 首歌曲');

      // 打印一些符合定数条件的歌曲
      if (dsTest.isNotEmpty) {
        debugPrint('[RandomChartService] 示例歌曲（符合定数条件）:');
        for (int i = 0; i < 5 && i < dsTest.length; i++) {
          var song = dsTest[i];
          debugPrint(
              '[RandomChartService]   ${song.id}: ${song.basicInfo.title} - ${song.basicInfo.from} - ${song.basicInfo.genre}');
          for (int j = 0; j < song.ds.length; j++) {
            if (j < song.level.length &&
                (!requireMaster ||
                    (song.level[j] == ChartDifficulty.masterLabel ||
                        song.level[j] == ChartDifficulty.reMasterLabel))) {
              debugPrint(
                  '[RandomChartService]     ${song.level[j]}: ${song.ds[j]}');
            }
          }
        }
      }

      // 检查版本和流派匹配
      if (versions != null && versions.isNotEmpty) {
        debugPrint('[RandomChartService] 版本列表: $versions');
      }
      if (genres != null && genres.isNotEmpty) {
        debugPrint('[RandomChartService] 流派列表: $genres');
      }

      return [];
    }

    // 只洗牌一次：结果在此确定，不在动画中重抽。轮播取整个筛选范围，不能只给
    // 结果的前几首，否则轮播里反复出现的就是答案。
    filteredSongs.shuffle(Random());
    onPreviewCandidates?.call(List<Song>.unmodifiable(filteredSongs));
    return List<Song>.unmodifiable(filteredSongs.take(count));
  }

  // 获取版本列表（排除从maidata追加的歌曲）
  Future<List<String>> getVersionList() async {
    final manager = MaimaiMusicDataManager();
    final allSongs = await manager.getCachedSongs();

    if (allSongs == null || allSongs.isEmpty) {
      return [];
    }

    final versions = <String>{};
    for (var song in allSongs) {
      // 排除从maidata追加的歌曲（cids全为0表示从maidata解析）
      if (!_isMaidataSong(song)) {
        versions.add(song.basicInfo.from);
      }
    }

    // 按照formatVersion2中的顺序排序版本
    final List<String> sortedVersions =
        _sortVersionsByFormatOrder(versions.toList());

    return sortedVersions;
  }

  // 按照formatVersion2中的顺序排序版本
  List<String> _sortVersionsByFormatOrder(List<String> versions) {
    // 排序版本列表
    versions.sort((a, b) {
      int indexA = VersionListConstant.versionOrderList.indexOf(a);
      int indexB = VersionListConstant.versionOrderList.indexOf(b);

      // 如果两个版本都在顺序列表中，按顺序排序
      if (indexA != -1 && indexB != -1) {
        return indexA.compareTo(indexB);
      }
      // 如果只有一个版本在顺序列表中，优先显示
      else if (indexA != -1) {
        return -1;
      } else if (indexB != -1) {
        return 1;
      }
      // 如果两个版本都不在顺序列表中，按字符串排序
      else {
        return a.compareTo(b);
      }
    });

    return versions;
  }

  // 获取流派列表（排除从maidata追加的歌曲）
  Future<List<String>> getGenreList() async {
    final manager = MaimaiMusicDataManager();
    final allSongs = await manager.getCachedSongs();

    if (allSongs == null || allSongs.isEmpty) {
      return [];
    }

    final genres = <String>{};
    for (var song in allSongs) {
      // 排除从maidata追加的歌曲（cids全为0表示从maidata解析）
      if (!_isMaidataSong(song)) {
        genres.add(song.basicInfo.genre);
      }
    }

    return genres.toList();
  }

  // 判断是否是从maidata追加的歌曲（cids全为0表示从maidata解析）
  bool _isMaidataSong(Song song) {
    if (song.cids.isNotEmpty && song.cids.every((cid) => cid == 0)) return true;
    if (song.isExtra) return true;
    return false;
  }
}
