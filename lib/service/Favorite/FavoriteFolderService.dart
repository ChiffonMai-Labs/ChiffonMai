import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../entity/Favorite/FavoriteFolder.dart';
import '../../utils/AppTaskActivity.dart';

String _encodeFolders(List<FavoriteFolder> folders) =>
    json.encode(folders.map((folder) => folder.toJson()).toList());

/// 收藏夹服务，使用 SharedPreferences 持久化。
class FavoriteFolderService {
  static final FavoriteFolderService _instance =
      FavoriteFolderService._internal();
  factory FavoriteFolderService() => _instance;
  FavoriteFolderService._internal();

  static const String _storageKey = 'favorite_folders_data';

  List<FavoriteFolder> _folders = [];
  bool _loaded = false;
  Future<void> _writes = Future<void>.value();
  final ValueNotifier<int> _revision = ValueNotifier(0);
  final ValueNotifier<int> _imports = ValueNotifier(0);

  ValueListenable<int> get revision => _revision;
  ValueListenable<int> get imports => _imports;

  Future<void> waitForWrites() => _writes;

  /// 整机备份恢复后，丢弃内存中的旧收藏夹。
  void invalidateCache() {
    _folders = [];
    _loaded = false;
    _revision.value++;
    _imports.value++;
  }

  Future<List<FavoriteFolder>> loadFolders() async {
    if (!_loaded) {
      final prefs = await SharedPreferences.getInstance();
      if (!_loaded) {
        final raw = prefs.getString(_storageKey);
        if (raw != null && raw.isNotEmpty) {
          final entries = json.decode(raw) as List<dynamic>;
          _folders = entries
              .map((entry) =>
                  FavoriteFolder.fromJson(entry as Map<String, dynamic>))
              .toList();
        }
        _loaded = true;
      }
    }
    return List.unmodifiable(_folders);
  }

  /// 顺序执行变更。先发布内存状态，再写盘，失败时恢复上一份快照。
  Future<T> _mutate<T>((T, bool) Function(List<FavoriteFolder>) change) {
    final pending = _writes;
    final operation = AppTaskActivity.run(() async {
      await pending;
      if (!_loaded) await loadFolders();
      final previous = _folders;
      final next = [
        for (final folder in previous)
          FavoriteFolder(
            id: folder.id,
            name: folder.name,
            charts: List.of(folder.charts),
            createdAt: folder.createdAt,
            updatedAt: folder.updatedAt,
            sortOption: folder.sortOption,
          ),
      ];
      final (result, changed) = change(next);
      if (!changed) return result;
      _folders = next;
      _revision.value++;
      try {
        final encoded = await compute(_encodeFolders, next);
        final prefs = await SharedPreferences.getInstance();
        if (!identical(_folders, next)) {
          throw StateError('收藏夹缓存已失效');
        }
        if (!await prefs.setString(_storageKey, encoded)) {
          throw StateError('收藏夹写入失败');
        }
      } catch (_) {
        if (identical(_folders, next)) {
          _folders = previous;
          _revision.value++;
        }
        rethrow;
      }
      return result;
    });
    _writes =
        operation.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return operation;
  }

  Future<List<FavoriteFolder>> getFolders() => loadFolders();

  FavoriteFolder? _findFolder(List<FavoriteFolder> folders, String id) {
    for (final folder in folders) {
      if (folder.id == id) return folder;
    }
    return null;
  }

  Future<FavoriteFolder?> getFolderById(String id) async {
    if (!_loaded) await loadFolders();
    return _findFolder(_folders, id);
  }

  Future<FavoriteFolder> createFolder(String name,
          {FavoriteChart? initialChart}) =>
      _mutate((folders) {
        final folder = FavoriteFolder(
          name: name,
          charts: [if (initialChart != null) initialChart],
        );
        folders.add(folder);
        return (folder, true);
      });

  Future<bool> renameFolder(String id, String newName) => _mutate((folders) {
        final folder = _findFolder(folders, id);
        if (folder == null) return (false, false);
        folder.name = newName;
        _touch(folder);
        return (true, true);
      });

  Future<bool> deleteFolder(String id) => _mutate((folders) {
        final before = folders.length;
        folders.removeWhere((folder) => folder.id == id);
        final removed = folders.length != before;
        return (removed, removed);
      });

  Future<bool> addChartToFolder(String folderId, FavoriteChart chart) async =>
      await addChartToMultipleFolders([folderId], chart) > 0;

  Future<int> addChartToMultipleFolders(
          List<String> folderIds, FavoriteChart chart) =>
      _mutate((folders) {
        int added = 0;
        for (final id in folderIds.toSet()) {
          final folder = _findFolder(folders, id);
          if (folder == null || folder.charts.contains(chart)) continue;
          folder.charts.add(chart);
          _touch(folder);
          added++;
        }
        return (added, added > 0);
      });

  Future<bool> removeChartFromFolder(String folderId, String uniqueKey) async =>
      await removeChartsFromFolder(folderId, [uniqueKey]) > 0;

  Future<List<String>> findFoldersContainingChart(String uniqueKey) async {
    if (!_loaded) await loadFolders();
    return [
      for (final folder in _folders)
        if (folder.charts.any((chart) => chart.uniqueKey == uniqueKey))
          folder.id,
    ];
  }

  Future<List<FavoriteChart>> getChartsInFolder(String folderId) async {
    final folder = await getFolderById(folderId);
    return List.unmodifiable(folder?.charts ?? const <FavoriteChart>[]);
  }

  Future<int> removeChartsFromFolder(
          String folderId, List<String> uniqueKeys) =>
      _mutate((folders) {
        final folder = _findFolder(folders, folderId);
        if (folder == null) return (0, false);
        final keys = uniqueKeys.toSet();
        final before = folder.charts.length;
        folder.charts.removeWhere((chart) => keys.contains(chart.uniqueKey));
        final removed = before - folder.charts.length;
        if (removed > 0) _touch(folder);
        return (removed, removed > 0);
      });

  /// 返回新加入目标收藏夹的谱面数。
  Future<int> moveChartsBetweenFolders(
          String sourceId, String targetId, List<String> uniqueKeys) =>
      _mutate((folders) {
        if (sourceId == targetId) return (0, false);
        final source = _findFolder(folders, sourceId);
        final target = _findFolder(folders, targetId);
        if (source == null || target == null) return (0, false);
        final keys = uniqueKeys.toSet();
        final existing = target.charts.map((chart) => chart.uniqueKey).toSet();
        final added = source.charts
            .where((chart) =>
                keys.contains(chart.uniqueKey) && existing.add(chart.uniqueKey))
            .toList();
        if (added.isEmpty) return (0, false);
        target.charts.addAll(added);
        source.charts.removeWhere((chart) => keys.contains(chart.uniqueKey));
        _touch(source);
        _touch(target);
        return (added.length, true);
      });

  Future<void> updateChartAchievement(String folderId, String uniqueKey,
          double? achievement, int? playCount) =>
      _mutate((folders) {
        final folder = _findFolder(folders, folderId);
        final index = folder?.charts
                .indexWhere((chart) => chart.uniqueKey == uniqueKey) ??
            -1;
        if (folder == null || index < 0) return (null, false);
        folder.charts[index] = folder.charts[index].copyWith(
          achievement: achievement,
          playCount: playCount,
        );
        _touch(folder);
        return (null, true);
      });

  void _touch(FavoriteFolder folder) {
    folder.updatedAt = DateTime.now().millisecondsSinceEpoch;
  }

  /// 对谱面列表排序
  List<FavoriteChart> sortCharts(
      List<FavoriteChart> charts, FavoriteSortOption sortBy) {
    final sorted = List<FavoriteChart>.from(charts);
    switch (sortBy) {
      case FavoriteSortOption.byDsDesc:
        sorted.sort((a, b) => b.ds.compareTo(a.ds));
        break;
      case FavoriteSortOption.byDsAsc:
        sorted.sort((a, b) => a.ds.compareTo(b.ds));
        break;
      case FavoriteSortOption.byDateNewest:
        sorted.sort((a, b) => b.addedAt.compareTo(a.addedAt));
        break;
      case FavoriteSortOption.byDateOldest:
        sorted.sort((a, b) => a.addedAt.compareTo(b.addedAt));
        break;
      case FavoriteSortOption.byTitle:
        sorted.sort((a, b) =>
            a.songTitle.toLowerCase().compareTo(b.songTitle.toLowerCase()));
        break;
      case FavoriteSortOption.custom:
        // 保留谱面列表的存储顺序
        break;
    }
    return sorted;
  }

  /// 只重排仍存在的项目，新加入的项目留在原位置。
  bool _applyKnownOrder<T>(
      List<T> items, List<String> order, String Function(T) keyOf) {
    final rank = {for (final (index, key) in order.indexed) key: index};
    final sorted =
        (items.where((item) => rank.containsKey(keyOf(item))).toList()
              ..sort((a, b) => rank[keyOf(a)]!.compareTo(rank[keyOf(b)]!)))
            .iterator;
    var changed = false;
    for (var i = 0; i < items.length; i++) {
      if (!rank.containsKey(keyOf(items[i]))) continue;
      sorted.moveNext();
      if (!identical(items[i], sorted.current)) changed = true;
      items[i] = sorted.current;
    }
    return changed;
  }

  Future<void> saveFolderOrder(List<String> folderIds) => _mutate((folders) {
        final changed =
            _applyKnownOrder(folders, folderIds, (folder) => folder.id);
        return (null, changed);
      });

  /// 顺序和排序方式一起保存，避免较早操作覆盖后来选择。
  Future<void> setFolderSortOption(
    String folderId,
    FavoriteSortOption option, {
    List<String>? chartKeys,
  }) =>
      _mutate((folders) {
        final folder = _findFolder(folders, folderId);
        if (folder == null) return (null, false);
        final reordered = chartKeys != null &&
            _applyKnownOrder(
                folder.charts, chartKeys, (chart) => chart.uniqueKey);
        final changed = reordered || folder.sortOption != option;
        if (changed) {
          folder.sortOption = option;
          _touch(folder);
        }
        return (null, changed);
      });

  /// 批量导入收藏夹。
  ///
  /// - [replaceAll] 为 true 时先清空所有现有收藏夹（覆盖式导入）。
  /// - 否则按「合并」语义：先按名字、再按 id 找同目标收藏夹，命中就把谱面并进去
  ///   （按 uniqueKey 去重），都没命中才新建。
  ///
  /// 只在最后写一次 SharedPreferences，避免逐条保存带来的卡顿。
  Future<FavoriteImportStats> importFolders(
    List<FavoriteFolder> incoming, {
    bool replaceAll = false,
  }) async {
    final stats = await _mutate((folders) {
      if (replaceAll) folders.clear();

      int foldersCreated = 0;
      int foldersMerged = 0;
      int chartsAdded = 0;
      int chartsSkipped = 0;

      for (final source in incoming) {
        // 1) 按名字找（用户视角的同一性）
        int index = folders.indexWhere((f) => f.name == source.name);
        // 2) 名字没命中时再按 id 找（同一份数据被改过名的场景）
        if (index < 0 && source.id.isNotEmpty) {
          index = folders.indexWhere((f) => f.id == source.id);
        }

        FavoriteFolder target;
        if (index >= 0) {
          target = folders[index];
          foldersMerged++;
        } else {
          target = FavoriteFolder(
            id: source.id.isEmpty ? null : source.id,
            name: source.name,
            createdAt: source.createdAt,
            sortOption: source.sortOption,
          );
          folders.add(target);
          foldersCreated++;
        }

        final existing = target.charts.map((c) => c.uniqueKey).toSet();
        for (final chart in source.charts) {
          if (existing.contains(chart.uniqueKey)) {
            chartsSkipped++;
            continue;
          }
          existing.add(chart.uniqueKey);
          target.charts.add(chart);
          chartsAdded++;
        }
        target.updatedAt = DateTime.now().millisecondsSinceEpoch;
      }

      return (
        FavoriteImportStats(
          foldersCreated: foldersCreated,
          foldersMerged: foldersMerged,
          chartsAdded: chartsAdded,
          chartsSkipped: chartsSkipped,
        ),
        true
      );
    });
    _imports.value++;
    return stats;
  }

  Future<void> clearAll() => _mutate((folders) {
        folders.clear();
        return (null, true);
      });
}
