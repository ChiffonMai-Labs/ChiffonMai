import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constant/CacheKeyConstant.dart';
import '../l10n/AppMessages.dart';
import '../widgets/AppToast.dart';

/// 收藏列表的不可变快照。
///
/// 用一个独立类包装 [Set] 是为了：默认 [Object.==] 走身份比较，
/// 每次 [FavoriteFeaturesNotifier] 发布新值时都会创建新对象，
/// [ValueNotifier] 的 `value` setter 一定判定为"不同"并触发 [notifyListeners]，
/// 避免 Set 在某种边界情况下被认为"相等"导致监听者收不到通知。
@immutable
class FavoritesPayload {
  final Set<String> titles;
  const FavoritesPayload(this.titles);
}

/// 收藏的功能：跨页面共享的实时状态。
///
/// 所有页面（首页、成绩/曲库/娱乐/我的四个 Hub 页、分类页、收藏管理页）
/// 都通过 [FavoriteFeaturesNotifier.instance] 监听同一个 ValueNotifier，
/// 因此在任意一处点星标切换收藏，其他页面会立刻重建 UI。
class FavoriteFeaturesNotifier {
  static Future<void> _writes = Future<void>.value();

  static Set<String> _savedTitles = const {};
  static int _writeRevision = 0;

  // 连续切换与排序时串行写入，最后一次写入失败时恢复最近保存的值。
  static Future<void> _persist(Set<String> next) {
    final snapshot = Set<String>.of(next);
    final revision = ++_writeRevision;
    final operation = _writes.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        if (!await prefs.setStringList(
            CacheKeyConstant.favoriteFeatures, snapshot.toList())) {
          throw StateError('功能收藏写入失败');
        }
        _savedTitles = snapshot;
      } catch (error) {
        debugPrint('保存功能收藏失败: $error');
        if (revision == _writeRevision) {
          _publish(_savedTitles);
          AppToast.show(
              appL10n.flowSaveFailedP0(appL10n.featureFavoriteFolders),
              tone: AppToastTone.error);
        }
      }
    });
    _writes = operation;
    _publish(snapshot);
    return operation;
  }

  static final ValueNotifier<FavoritesPayload> _state =
      ValueNotifier<FavoritesPayload>(const FavoritesPayload(<String>{}));

  /// 监听器：任意页面调用 [toggle] / [load] / [replaceAll] 都会触发。
  static ValueListenable<FavoritesPayload> get instance => _state;

  /// 当前收藏标题集合（直接读取实时值，不会触发通知）。
  static Set<String> get titles => _state.value.titles;

  /// 功能改名时的历史标题映射：旧标题 → 新标题。
  ///
  /// 收藏是以**功能标题字符串**为 key 存在 SharedPreferences 里的（见 [toggle]），
  /// 所以功能一改名，用户原来的收藏就会变成一条谁也匹配不上的脏数据、
  /// 表现为「星标莫名其妙没了」。加载时顺手替换掉。
  static const Map<String, String> _renamedTitles = {
    '猜歌游戏设置': '单人猜歌游戏设置',
    '成绩截图 OCR': '结算画面识别',
    // maidata 入口已并入缓存管理，旧收藏迁移到新的入口。
    '刷新 maidata': '缓存管理',
    'maidata管理': '缓存管理',
    // 「主题与交互偏好」改名为「系统设置」，老收藏要跟着迁移，否则星标会消失。
    '主题与背景': '系统设置',
    '主题与交互偏好': '系统设置',
    // 「刷新数据」按实际作用改名：拉取成绩、重算 Best50 并更新曲库数据。
    '刷新数据': '拉取成绩并更新数据',
    // 「（高级）」对话框已并入普通入口。
    '刷新数据（高级）': '拉取成绩并更新数据',
    '拉取成绩并更新数据（高级）': '拉取成绩并更新数据',
    // 五个登录 / 授权 / 绑定入口合并为「绑定与授权管理」。
    '登录 maimai Score Hub': '绑定与授权管理',
    '登录水鱼': '绑定与授权管理',
    '登出水鱼账号': '绑定与授权管理',
    '登出账号': '绑定与授权管理',
    '落雪账号授权': '绑定与授权管理',
    '绑定 AWMC NET 账号': '绑定与授权管理',
    '绑定机台身份': '绑定与授权管理',
  };

  /// 从 SharedPreferences 加载收藏列表（应用启动时调用一次）。
  static Future<void> load() async {
    final revision = _writeRevision;
    await _writes;
    final prefs = await SharedPreferences.getInstance();
    if (revision != _writeRevision) return;
    final raw =
        prefs.getStringList(CacheKeyConstant.favoriteFeatures) ?? <String>[];
    final titles = raw.toSet();

    final migrated = <String>{};
    var changed = false;
    for (final title in titles) {
      // 已弃用的控制台与全局导入凭据入口不再保留收藏，其它同步功能仍然保留。
      if (const {
        'AWMC 网关',
        '成绩导入凭据',
        '账号管理',
        '賬號管理',
        'Account management',
        'アカウント管理',
      }.contains(title)) {
        changed = true;
        continue;
      }
      final renamed = _renamedTitles[title];
      if (renamed != null) {
        migrated.add(renamed);
        changed = true;
      } else {
        migrated.add(title);
      }
    }

    _savedTitles = titles;
    if (changed) {
      await _persist(migrated);
    } else {
      _publish(migrated);
    }
  }

  /// 切换收藏状态：新增或移除 [title]，并持久化到 SharedPreferences。
  /// 返回切换后是否已收藏。
  static Future<bool> toggle(String title) async {
    final current = _state.value.titles;
    final next = Set<String>.from(current);
    final added = !next.contains(title);
    if (added) {
      next.add(title);
    } else {
      next.remove(title);
    }
    await _persist(next);
    return titles.contains(title);
  }

  /// 强制覆盖当前内存与持久化的收藏列表（一般用于清除）。
  static Future<void> replaceAll(Set<String> newTitles) => _persist(newTitles);

  /// 只对当前仍收藏的功能排序，保留拖动期间增删的结果。
  static Future<void> reorder(Iterable<String> ordered) {
    final requested = ordered.where(titles.contains).toSet();
    return replaceAll({...requested, ...titles});
  }

  static Future<void> remove(String title) {
    if (!titles.contains(title)) return Future<void>.value();
    return replaceAll(Set<String>.of(titles)..remove(title));
  }

  /// 移到指定收藏之前；未指定时移到末尾，保留暂时隐藏的功能。
  static Future<void> moveBefore(String title, String? beforeTitle) async {
    final ordered = titles.toList();
    if (!ordered.remove(title)) return;
    final target = beforeTitle == null ? -1 : ordered.indexOf(beforeTitle);
    ordered.insert(target < 0 ? ordered.length : target, title);
    await replaceAll(ordered.toSet());
  }

  static void _publish(Set<String> next) {
    // 新 FavoritesPayload 实例 → 身份不同 → ValueNotifier 必定通知。
    _state.value = FavoritesPayload(Set<String>.unmodifiable(next));
  }
}
