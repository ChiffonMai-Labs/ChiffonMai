import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../constant/CacheKeyConstant.dart';

enum SearchInteractionMode { inline, overlay }

/// 首页搜索框的搜索范围。
enum HomeSearchScope {
  feature('功能', '搜索功能名称或关键词'),
  song('歌曲', '搜索歌名、别名、歌曲 ID…'),
  both('功能+歌曲', '搜索功能或歌曲');

  final String label;
  final String hint;

  const HomeSearchScope(this.label, this.hint);
}

/// 乐曲查询结果列表左右滑动可执行的操作。
enum SongSearchSwipeAction {
  favorite,
  nextPlay,
  previewAudio,
  copyTitle,
  copySongId,
  openDetail,
  none,
}

/// 首页功能搜索与歌曲搜索共用的交互偏好。
class SearchInteractionPreferences extends ChangeNotifier {
  SearchInteractionPreferences._();
  static final instance = SearchInteractionPreferences._();

  SearchInteractionMode _mode = SearchInteractionMode.inline;
  bool _showMatchInfo = false;
  bool _avoidKeyboard = false;
  HomeSearchScope _homeSearchScope = HomeSearchScope.feature;
  SongSearchSwipeAction _leftSwipeAction = SongSearchSwipeAction.favorite;
  SongSearchSwipeAction _rightSwipeAction = SongSearchSwipeAction.nextPlay;
  bool _loaded = false;
  Future<void>? _loading;
  Future<void> _writes = Future<void>.value();
  SearchInteractionMode get mode => _mode;
  bool get usesOverlay => _mode == SearchInteractionMode.overlay;
  bool get loaded => _loaded;

  /// 歌曲搜索结果是否显示匹配字段，默认关闭。
  bool get showMatchInfo => _showMatchInfo;

  /// 搜索区域是否避让输入法（只抬高可滚动范围，不动背景），默认关闭。
  /// 作用于首页搜索、乐曲查询（含非国服乐曲查询）和成绩查询。
  bool get avoidKeyboard => _avoidKeyboard;

  /// 首页搜索框的搜索范围，默认只搜功能。
  HomeSearchScope get homeSearchScope => _homeSearchScope;

  /// 乐曲查询结果列表左滑快捷操作，默认加入收藏夹。
  SongSearchSwipeAction get leftSwipeAction => _leftSwipeAction;

  /// 乐曲查询结果列表右滑快捷操作，默认加入下次想玩。
  SongSearchSwipeAction get rightSwipeAction => _rightSwipeAction;

  Future<void> load() {
    if (_loaded) return Future<void>.value();
    return _loading ??= _load();
  }

  Future<void> reload() async {
    await _loading;
    await _writes;
    _loaded = false;
    _loading = null;
    await load();
  }

  Future<void> flush() => _writes;

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _mode =
          prefs.getString(CacheKeyConstant.searchInteractionMode) == 'overlay'
              ? SearchInteractionMode.overlay
              : SearchInteractionMode.inline;
      _showMatchInfo =
          prefs.getBool(CacheKeyConstant.searchShowMatchInfo) ?? false;
      _avoidKeyboard =
          prefs.getBool(CacheKeyConstant.searchAvoidKeyboard) ?? false;
      _homeSearchScope = HomeSearchScope.values.firstWhere(
        (scope) =>
            scope.name == prefs.getString(CacheKeyConstant.homeSearchScope),
        orElse: () => HomeSearchScope.feature,
      );
      _leftSwipeAction = SongSearchSwipeAction.values.firstWhere(
        (action) =>
            action.name ==
            prefs.getString(CacheKeyConstant.songSearchLeftSwipeAction),
        orElse: () => SongSearchSwipeAction.favorite,
      );
      _rightSwipeAction = SongSearchSwipeAction.values.firstWhere(
        (action) =>
            action.name ==
            prefs.getString(CacheKeyConstant.songSearchRightSwipeAction),
        orElse: () => SongSearchSwipeAction.nextPlay,
      );
    } catch (error) {
      debugPrint('读取搜索框交互偏好失败: $error');
    } finally {
      _loaded = true;
      notifyListeners();
    }
  }

  Future<void> setLeftSwipeAction(SongSearchSwipeAction action) async {
    await load();
    if (_leftSwipeAction == action) return;
    _leftSwipeAction = action;
    notifyListeners();
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          CacheKeyConstant.songSearchLeftSwipeAction, action.name);
    }).catchError((Object error) {
      debugPrint('保存乐曲查询左滑操作失败: $error');
    });
    await _writes;
  }

  Future<void> setRightSwipeAction(SongSearchSwipeAction action) async {
    await load();
    if (_rightSwipeAction == action) return;
    _rightSwipeAction = action;
    notifyListeners();
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          CacheKeyConstant.songSearchRightSwipeAction, action.name);
    }).catchError((Object error) {
      debugPrint('保存乐曲查询右滑操作失败: $error');
    });
    await _writes;
  }

  Future<void> setShowMatchInfo(bool value) async {
    await load();
    if (_showMatchInfo == value) return;
    _showMatchInfo = value;
    notifyListeners();
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(CacheKeyConstant.searchShowMatchInfo, value);
    }).catchError((Object error) {
      debugPrint('保存匹配字段显示偏好失败: $error');
    });
    await _writes;
  }

  Future<void> setAvoidKeyboard(bool value) async {
    await load();
    if (_avoidKeyboard == value) return;
    _avoidKeyboard = value;
    notifyListeners();
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(CacheKeyConstant.searchAvoidKeyboard, value);
    }).catchError((Object error) {
      debugPrint('保存搜索区域避让偏好失败: $error');
    });
    await _writes;
  }

  Future<void> setHomeSearchScope(HomeSearchScope scope) async {
    await load();
    if (_homeSearchScope == scope) return;
    _homeSearchScope = scope;
    notifyListeners();
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(CacheKeyConstant.homeSearchScope, scope.name);
    }).catchError((Object error) {
      debugPrint('保存首页搜索范围失败: $error');
    });
    await _writes;
  }

  Future<void> setMode(SearchInteractionMode mode) async {
    await load();
    if (_mode == mode) return;
    _mode = mode;
    notifyListeners();
    // 内存立即更新，写盘串行执行，快速切换时最后一次选择仍能正确保存。
    _writes = _writes.then((_) async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(CacheKeyConstant.searchInteractionMode, mode.name);
    }).catchError((Object error) {
      debugPrint('保存搜索框交互偏好失败: $error');
    });
    await _writes;
  }
}
