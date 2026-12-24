# iOS 小组件与实时活动

扩展目标 `ChiffonWidgets`（源码 `ios/ChiffonWidgets/`，最低 iOS 16.2；主 App 仍为 iOS 15）。App 侧入口是 `ios/Runner/HomeWidgetBridge.swift` 和 `lib/service/Home/HomeWidgetService.dart`，与安卓共用通道 `com.example.app/home_widget`。

| 小组件 | 尺寸 | 数据 |
|---|---|---|
| Rating | 小号、中号；锁屏圆环、矩形、单行 | App 推送；圆环表示距下一个整百分的进度 |
| 舞萌状态 | 小号、中号（逐项列出服务）；锁屏单行 | 扩展自己请求公开接口，约 30 分钟一次（实际由系统调度） |
| 下次想玩 | 中号、大号 | App 推送；iOS 17 起可直接勾「打完」 |
| 常用功能 | 中号 | App 推送首页收藏的前 8 个功能；图标在 `FavoritesWidget.swift` 按标题对应 |
| 最近进步 | 中号、大号 | App 推送最近一天有提升的谱面，来自 `ChartHistoryStore` |
| 多端同步 | 实时活动、灵动岛 | `SyncLiveActivity.dart`，由 `MultiScoreSyncRunner` 驱动 |

## 约定

- 数据放在 App Group `group.cloud.chiffonmai.app`，两份 `.entitlements` 和 `WidgetShared.appGroup` 要一致。签名里没有 App Group 时小组件显示占位内容，App 不受影响。
- 没有真实数据就显示空态；示例数据只用于系统的小组件库预览。
- 新增或改名功能时，同步补 `FeatureSymbol` 的图标，符号要在 iOS 16 就存在；没有对应时用通用图标。
- 内边距由 `widgetSurface()` 统一处理：iOS 17 起用系统边距，iOS 16 自己留 16。内容不要再加外层边距；列表用 `WidgetRows`，小屏放不下会自动少显示。
- 「打完」只记录编号，可以再点撤销；App 启动或回到前台时才移出队列，移出成功后再清记录。安卓规则相同。
- 点击用 `chiffonmai://open?feature=<功能中文标题>`，由 `SceneDelegate` 拦截。这个 scheme 没有对外注册，`FlutterDeepLinkingEnabled` 必须保持 `false`，否则 Flutter 会把它当路由。
- 文案在 `ChiffonWidgets/*.lproj`，跟随 App 内选的语言；小组件库里的名称和说明跟随系统语言。
- 「Embed Foundation Extensions」必须排在「Thin Binary」之前，否则 Xcode 报依赖环。
- `ChiffonWidgets.xcconfig` 只引用 `Generated.xcconfig`，不能引用 Runner 的配置，否则会把 CocoaPods 链接进扩展。
- App 退到后台被挂起后，实时活动不会继续更新，3 分钟后提示打开 App。要持续更新需要服务端推送。

## 签名

1. 在苹果开发者后台创建 App Group `group.cloud.chiffonmai.app`。
2. 给 `cloud.chiffonmai.app` 开启 App Groups，并新建 `cloud.chiffonmai.app.widgets`，两者都勾选这个组。
3. 重新生成两者的描述文件。自签名 IPA 时，扩展（`PlugIns/ChiffonWidgets.appex`）也要签名，并保留两份 entitlements。

正式归档：新建 `ios/Flutter/Signing.local.xcconfig`（已忽略，不入库），写入 `DEVELOPMENT_TEAM = <团队 ID>`，主 App 和扩展都会读取，签名方式为自动。工程里不要再写 `CODE_SIGNING_ALLOWED = NO`，否则归档没有签名，也不含 entitlements。

GitHub Actions 的无签名包由 `--no-codesign` 控制，不含 entitlements。重签时要显式带上，否则小组件一直是占位内容。
