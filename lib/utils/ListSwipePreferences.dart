import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant/CacheKeyConstant.dart';

/// 列表行元素左右滑动快捷操作总开关，作用于第一梯队 4 个列表页。
class ListSwipePreferences extends ChangeNotifier {
  ListSwipePreferences._();

  static final ListSwipePreferences instance = ListSwipePreferences._();

  bool _enabled = false;
  bool _loaded = false;
  Future<void>? _loadFuture;

  bool get enabled => _enabled;
  bool get loaded => _loaded;

  Future<void> load() {
    if (_loaded) return Future<void>.value();
    final activeLoad = _loadFuture;
    if (activeLoad != null) return activeLoad;
    final future = _loadInternal();
    _loadFuture = future;
    return future.whenComplete(() => _loadFuture = null);
  }

  Future<void> reload() async {
    await _loadFuture;
    _loaded = false;
    await load();
  }

  Future<void> _loadInternal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(CacheKeyConstant.listSwipeActionsEnabled) ?? false;
    } catch (_) {
      // 读取失败时保留默认值，不影响页面和主流程使用。
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setEnabled(bool value) async {
    if (_enabled == value) return;
    _enabled = value;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(CacheKeyConstant.listSwipeActionsEnabled, value);
    } catch (_) {}
  }
}
