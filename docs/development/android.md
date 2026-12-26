# ChiffonMai Android 开发与发布

§6 包含清单、平台通道、应用更新和返回手势，§10 包含签名与应用身份。播放器横屏手势问题另见[播放器 §5.3](chart-player.md)。

沿用[项目约定](../../AGENTS.md)的原章节编号。验证范围遵循主文件 §9。

## 6. Android 清单约定

### 6.1 不要改回 Flutter 模板的 `launchMode` / `taskAffinity`

Flutter 模板默认给的是 `launchMode="singleTop"` + `taskAffinity=""`。**`taskAffinity=""` 会让文件管理器打开文件时新建任务**（空 affinity 匹配不到已有任务），结果是新起一个 Activity + 新 FlutterEngine，看起来像「开了两个 App」。

本项目的正确配置：

```xml
android:launchMode="singleTask"   <!-- 全局单实例，后续启动走 onNewIntent -->
<!-- 不写 taskAffinity -->
```

### 6.2 MainActivity 的 MethodChannel

| 通道 | 用途 |
|---|---|
| `com.example.app/media_store` | 保存图片到相册（`saveImage`）、用相册大图界面查看图片（`viewImage`） |
| `com.example.app/open_file` | 收藏夹文件「一键导入」（`getInitialImportPath` / `onFileOpened`） |
| `com.example.app/display` | 屏幕刷新率（`setHighRefreshRate` / `restoreRefreshRate` / `queryRefreshRate`） |
| `com.example.app/crash_report` | 上次崩溃的记录（`takePendingCrash`）和通知（`notifyCrashReport`），见 `CrashReporter.kt` 与 `lib/service/System/CrashReportService.dart` |
| `com.example.app/export_notification` | 图片导出完成的系统通知（`notifyExportDone`），见 `lib/service/System/BackgroundExportService.dart` |
| `com.example.app/home_widget` | 桌面小组件（`update` 推数据，`takePendingAction` / `onAction` 传点击，`getNextPlayDone` / `clearNextPlayDone` 处理「打完」勾选）；iOS 同名通道见 [ios-widgets.md](ios-widgets.md)。安卓见 `HomeWidgets.kt` 与 `lib/service/Home/HomeWidgetService.dart` |
| `com.example.app/app_update` | App 内更新（发布信息、后台下载状态与安装），见 `AppUpdateInstaller.kt`、`AppUpdateDownloads.kt` 和 `lib/service/AppUpdate/BackgroundAppUpdateService.dart`；只允许更新私有目录中的同包名、同签名、指定版本 APK |
| `com.example.app/app_integrity` | 包名与签名证书 SHA-256 指纹校验（`verifyIntegrity`），见 `AppIntegrityVerifier.kt` 与 `lib/service/System/AppIntegrityService.dart`；Debug 构建放行，Release 不通过时启动页弹硬控风险警告 |
| `com.example.app/device_info` | 问题反馈可选附带的系统版本与设备型号读取（`getDeviceInfo`），无新增权限，见 `lib/service/Community/IssuesService.dart` |

#### 应用更新与安装

Android 的更新版本、构建号、更新日志和下载页以 `app_version.json` 的 `version` / `buildNumber` / `updateLog` / `downloadUrl` 为准；配置获取失败就报告检查失败，不用 GitHub 发布内容或 APK 清单覆盖。GitHub 只在用户选择 App 内下载后，根据配置的 `githubReleaseTag`（未配置时取 `v<version>`）提供对应 APK 附件和下载分流；安装时必须匹配配置中的构建号，不得自动套用 GitHub 包的版本号。版本先按语义比较，同版本才比较构建号；恢复后台任务时也会取消低于当前版本的过期任务。

iOS 的更新由 App Store 管理。App 不在启动时检查更新或提示新版本，手动入口打开 `AppLinks.appStoreUrl`。

可选 `githubProxyPrefixes` 为 HTTPS 加速节点根地址数组：未配置时使用 `https://gh-proxy.com/`，空数组禁用加速，下载失败后回退 GitHub 直连。APK 附件必须带 GitHub 提供的 SHA-256 `digest`；缺少校验值或版本、签名不匹配时保留网页下载入口，不绕过校验。

Android 选择 App 内下载后还需选择线路（自动切换 / GH-Proxy / GHfast / GitHub 直连），不预选、不保存偏好。选择只影响 APK 下载地址；附件信息查询仍使用支持 GitHub API 的原配置，避免文件代理不支持 API 导致开局失败。自动模式追加 GHfast 备用线路，最后回退 GitHub 直连。

Android 的 APK 二进制由系统 `DownloadManager` 下载到应用私有的 `Download/app_updates/`，任务编号和校验信息持久化；完成广播的工作线程校验后只发低优先级通知，不自动弹安装器。关闭进度窗口不取消下载，只有明确点击「取消下载」才移除系统任务。`FileProvider` 只共享该更新子目录；后台完成、进程重建后恢复状态和安装权限跳转仍需真机验证。

「自动安装更新」是 Android 12+ 默认关闭的测试功能，由用户在系统设置「其他 → 应用更新」或下载窗口中开启；开关和说明共用 `AppUpdateAutoInstallControl`，授权以原生偏好为准，不自动下载。`AppUpdateAutoInstall` 在本 App 退到后台且无长任务持续 **8 秒**后尝试 `PackageInstaller` 自更新，进程内计时器负责及时尝试，持久化 Job 负责进程重建后的后备调度，不要求锁屏或整机空闲。`AppTaskActivity` 覆盖刷新/账号操作、成绩同步、排队导出、备份导入导出、文件导入、下载与导出写盘；`BackgroundAppUpdateService` 将这些状态与首页刷新、随身听状态一并报告原生。新长任务须在开始时登记并在 `finally` 结束，任务开始或 App 回到前台要取消尚可撤回的会话并重新计时。提交前重新校验包、摘要、开关和空闲窗口，Android 14+ 保留应用不可见、无交互和无通话约束，不能再加回整机空闲条件。实际执行可能因系统调度延迟；系统要求确认、超时或失败时保留手动安装与低优先级通知，不能主动弹确认页面。完整 APK 覆盖安装可能结束旧进程，已开始执行的安装无法保证撤回，不能承诺所有机型无感安装。

前台下载就绪且自动安装已开启时，通过 `AppUpdateInstallPrompt` 提示「稍后 / 退出并更新」；无安装权限、有长任务/播放或其它对话框时不自动弹出，同一下载任务仅自动提示一次。「稍后」保留后台 8 秒自动安装规则；用户明确确认后，原生 `requestForegroundInstall` 核对下载编号和构建号，先 `moveTaskToBack`，等待真实的 `onStop` 后立即尝试本次安装，复用包名、签名、摘要及任务保护。不得通过手动修改 foreground 标志绕过可见性检查；返回前台、开启新任务或关闭开关会撤销尚可取消的本次确认。

Android 14+ 的安装约束接口还要求调用方是当前安装来源或更新所有者，不能把「允许安装未知应用」当作该接口的授权。从浏览器、文件管理器或 ADB 安装的版本可能不满足该身份：此时使用标准 `Session.commit` 请求自更新，仍检查后台窗口、任务、媒体/通话、用户开关、包名、签名和摘要；系统决定是否需要确认。具备身份时保留系统约束；仅约束接口抛出 `SecurityException` 时允许重新核对后走标准提交，不绕过实际安装权限或强行修改安装归属。

#### 文件投递与桌面小组件

`com.example.app/open_file` 通道的投递规则：**只有 Dart 已注册监听（`dartImportReady`）时才实时投递并清空 pending**，否则保留 pending 等 Dart 来取。消费 intent 后要清掉 action/data/extra，否则 Activity 重建时系统会重放 `getIntent()` 导致重复弹导入框。

**小组件和通知栏布局只能用 RemoteViews 白名单里的控件**：`View`、`Space` 都不行（占位用 `FrameLayout`）。编译、analyze 和 Gradle 构建都查不出来，到桌面才整块加载失败、显示空白。回归测试：`test/remote_views_layout_test.dart`。

### 6.3 返回手势：必须关掉「预测性返回」（两处，缺一不可）

真机反馈：**用返回手势返回上一级时 App 有概率卡死** —— 页面从四个角向内缩，缩完返回上一级，有时正常、有时整个 App 点不动。

那个「向内缩」是 Flutter 的预测性返回转场（`PredictiveBackSharedElementPageTransition`：缩到 0.90 + 32px 圆角 + 右下位移）。本版本 Flutter 把 Android 的**默认**转场换成了 `PredictiveBackPageTransitionsBuilder`（`page_transitions_theme.dart` 的 `_defaultBuilders`），它给每条路由装一个 `_PredictiveBackGestureDetector`：

- 手势一开始框架就替系统「认领」（`WidgetsBinding.handleStartBackGesture` 返回 true），页面由框架按手指进度缩放；
- 框架**必须**等到平台发 commit / cancel 才退出该状态，而它与路由 pop 是异步竞态（pop 时路由连同 detector 一起释放，binding 的观察者列表却要到下一次手势开始才清空）；
- 竞态输了就停在缩了一半的位置，事件被 Navigator 的 `AbsorbPointer` 吞掉 → 「卡死」。
- **按键返回不中招**：`backEvent.isButtonEvent == true` 时框架不认领 —— 所以只有手势路径出问题，与反馈一致。

两处配置**都要在**，少一个都还会认领手势：

```xml
<!-- android/app/src/main/AndroidManifest.xml -->
android:enableOnBackInvokedCallback="false"
```

```dart
// lib/utils/AppTheme.dart：三套主题都钉在 FadeForwardsPageTransitionsBuilder
pageTransitionsTheme: _backGestureSafeTransitions(),
```

`FadeForwardsPageTransitionsBuilder` 正是框架在「没有手势」时的回落分支，所以普通 push / 返回按钮 / 手势提交后的观感**完全不变**。回归测试：`test/page_transitions_test.dart`。

## 10. 签名与应用身份

- release 构建用**正式 keystore** 签名：`android/key.properties` + `android/app/chiffonmai-release.jks`，两者都已被 `android/.gitignore` 忽略。**缺 `key.properties` 时 `assembleRelease` / `bundleRelease` 会直接失败**——绝不退回 debug 签名：debug keystore 是每台机器各自的，用它签出来的包一旦装机就永远无法覆盖更新，应用商店也不收。keystore 与口令**必须离线备份**，丢了等于这个 App 再也无法更新。
- `applicationId` = `cloud.chiffonmai.app`（原为 `com.example.my_first_flutter_app`，为 APP 备案 / 上架而改）；`namespace` 仍保持 `com.example.my_first_flutter_app`——它只决定 R 类与资源解析，跟 App 身份无关，不动它是为了不挪 `MainActivity.kt` 的包目录。App 显示名仍是 `ChiffonMai`。
  - ⚠️ **applicationId 是 App 的永久身份**：APP 备案的「安卓平台软件包名称」填的就是它，**备案通过后再改要走变更备案**；改包名还会让老用户装成第二个 App、本地数据（账号/设置/收藏夹）不迁移。
  - 改 applicationId 时要同步改 `lib/page/Attendance/GlobalArcadeMapPage.dart` 的 `userAgentPackageName`。
  - **MethodChannel 名**（`com.example.app/*`）与**通知渠道 ID**（`com.example.my_first_flutter_app.channel.*`）**不是包名**，不要跟着改：前者要 Kotlin + Dart 两边同步改，后者一改就等于新建通知渠道、用户的渠道设置会被重置。

### 为什么必须构建

**`flutter analyze` 只看 Dart，完全覆盖不到 Kotlin 和 AndroidManifest。**
本项目实际踩过：`MainActivity.kt` 里一个 `Uri?` 与 `Uri` 的类型不匹配，
`flutter analyze` 全绿，**只有 Gradle 构建才报出来**。
