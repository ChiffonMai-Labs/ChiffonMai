# ChiffonMai 谱面播放器

修改原生显示通道或返回手势时，同时阅读 [Android 约定](android.md)。

沿用[项目约定](../../AGENTS.md)的原章节编号。验证范围遵循主文件 §9。

## 5. 谱面播放页（ChartPlayPage）三个坑

### 5.1 高刷新率

Flutter 引擎**从不**调用 Android 的 `Surface.setFrameRate()`（[flutter/flutter#160952](https://github.com/flutter/flutter/issues/160952)），所以系统默认按 60Hz 合成，只在触摸后短暂升到 120Hz 再衰减——表现为「进页面几秒 120 → 掉 60 → 一交互又回 120」。

由 `lib/utils/RefreshRateUtil.dart` + `MainActivity` 的 `com.example.app/display` 通道解决。**目标刷新率必须取自实际选中的 display mode**，不能用全局最高值（同分辨率约束可能让 120Hz 的 mode 落选）。

### 5.2 侧边栏设置持久化

`lib/service/ChartPlay/ChartPlaySettingsStore.dart`

- 控制器是 `ChangeNotifier`，侧边栏每改一次都会 `notifyListeners` → 挂监听 + 600ms 防抖落盘
- **防抖只推迟写盘，不推迟记录**：改动要同步 `remember()` 进内存，否则中途重建控制器会读到过期值
- **`_loadChart()` 必须先 `await ChartPlaySettingsStore().load()` 再建控制器**，否则会拿默认值建控制器、退出时再写回默认值，**把用户设置静默清空**

### 5.3 必须锁竖屏 —— 否则返回手势不会派发 back 事件

**真机反馈**：在 `ChartPlayPage` 里旋转到横屏后，手机**从屏幕边缘右滑的返回手势不再生效**，但 AppBar 左上角的返回按钮和硬件返回键都还能用。

**根因**：第三方包 `simai_flutter` 的 `SimaiPlayerPage` 在横屏会自动进全屏（见 `simai_player.dart:1664-1672`），调用：

```dart
await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
```

`immersiveSticky` 对应的 Android 行为是 `BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE`——Android 系统**把所有屏幕边缘的滑动都吃掉用来临时显示状态栏/导航栏**，**根本不会当作 back gesture 派发**给 App。这跟 [Android §6.3](android.md) 的预测性返回竞态是**不同**的问题：

| | § 6.3 的卡死 | § 5.3 的返回手势 |
|---|---|---|
| 触发条件 | 框架 `_PredictiveBackGestureDetector` 与路由 pop 异步竞态 | Android 系统层 `BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE` 把滑动吃掉 |
| 修复位置 | manifest + AppTheme 两处都要 | 必须在用户层绕过 immersive 模式 |
| 表现 | 部分时间卡死 | 一直没用 |

**修复**（`lib/page/ChartPlay/ChartPlayPage.dart`）：`initState` 里锁竖屏、`dispose` 里恢复全部方向，让 `SimaiPlayerPage` 永远走非全屏分支：

```dart
// initState
SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

// dispose
SystemChrome.setPreferredOrientations([
  DeviceOrientation.portraitUp,
  DeviceOrientation.portraitDown,
  DeviceOrientation.landscapeLeft,
  DeviceOrientation.landscapeRight,
]);
```

**不要给 `ChartPlayPage` 加横屏支持**。横屏游玩体验重要，但**返回手势必须能用**是更高的优先级 —— 而两者在 `SimaiPlayerPage` 当前实现下不能兼得。如果以后要加横屏，只能在用户层自己实现 back gesture 检测（`Listener` + 自定义 `GestureRecognizer`），不能再依赖系统手势。

## 16. 谱面播放页首帧加载

- `simai_flutter 0.5.0` 当前依赖解析通过，Flame 版本仍固定为 **1.37.0**。`pubspec.yaml` 中的 `flame: 1.37.0` 是有意锁定的直接依赖，不能随手删掉或改成范围约束。项目环境曾出现 Flame 漂到 1.38.2 后中央 Loading 停住、反复点击返回后应用退出的问题；因此 Flame 仍需锁定 1.37.0，升级后必须真机回归。尚未单独证明具体是哪项上游变更导致问题，今后升级必须真机回归，不能仅凭 analyze 通过解除锁定。
- 遇到谱面播放页卡在中央 Loading 时，先检查 `pubspec.lock` 的 Flame 版本，再检查依赖是否被重新解析；不要先把问题归因于谱面内容或音源。修改依赖后必须完全停止并重新启动 App，热重载不能证明播放器状态已经恢复。
- 播放页的初始化和离开页面都要保留 `mounted` / `_isLeaving` 防护，避免 `SimaiGame` 尚未完成加载时路由已销毁，异步回调又继续调用 `setState` 或重复 `pop`。
- 保留正常的音频初始化流程，不要用固定延时给初始化中的游戏挂载音频，也不要通过反复切换显示设置来强行同步音源；此前这类临时方案没有解决卡死，还会引入加载与销毁竞态。
- 排查时保留 `ChartPlayPage` 的 `[ChartPlay]` 阶段日志和短期心跳。日志能区分卡在音源查询、曲绘、谱面解析、控制器创建，还是卡在第三方播放器的 `SimaiGame.onLoad`。

### 性能排查

- 排查性能问题用 **profile 构建**：它和 release 一样是 AOT，但保留了 `simai_flutter` 每秒一条的 `SimaiPerf:` 帧耗时日志（120fps 预算 = 8.33ms/帧）。
