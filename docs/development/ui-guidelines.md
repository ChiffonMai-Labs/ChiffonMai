# ChiffonMai UI 开发规范

新页面和改版先看 §22 的设计基准与组件。主题、滚动文字和顶部栏详见 §7、§8、§11，布局和交互见 §14–15、§17–19。

沿用[项目约定](../../AGENTS.md)的原章节编号。验证范围遵循主文件 §9。

## 7. 颜色与主题

- 边框、分隔线、容器描边统一用 `Theme.of(context).colorScheme.outlineVariant`（项目的 `cardTheme` / `dividerTheme` 用的就是它）。
- **不要用写死的中性灰做边框**。历史遗留的 `AppColors.tableBorder(brightness)` 虽然按明暗分支，但两支都是硬编码灰（浅色 `grey.shade300` 对浅底只有约 1.26:1，几乎看不见；深色 `grey.shade700` 却有 3:1），**两边严重不均衡**，而且不跟随用户自定义主题色。新代码别再用它。
- 需要新颜色时加到 `lib/utils/AppTheme.dart` 的 `AppColors`，并接受 `Brightness` 参数。

---

## 8. 滚动文案（跑马灯）：别直接用 `marquee` 包

超长文本要横向滚动时（hub 按钮副标题、进度文案等），用 **`lib/widgets/MarqueeText.dart`**。

**踩过的坑（真机反馈）**：`marquee` 包的每一轮滚动距离，是拿**开滚那一刻**量到的文本宽度
算出来的，而两轮之间的空隙（`blankSpace`）是一个独立的 `SizedBox` 项。这类文案往往
**每秒都在变**（`正在导入成绩…已等待 12 秒` → `已等待 13 秒`）：宽度一变，内容就在视口下
整体平移，于是「轮末停顿」的落点漂到 ±`blankSpace` 之间 —— 表现就是**停下来时第一个字
前面空出约两个字**（实测 +17.9px @ textScale 1.5；同一处也可能是 -12 ~ -37px，变成第一个
字被切掉）。文案一成不变时完全看不出来，所以很容易被当成偶发问题。

`MarqueeText` 的位移是 `相位 × 周期`，周期**每帧按当前文本宽度重算**，所以：

- 停顿时的位移恒等于整数个周期 → 左边缘永远正好落在第一个字上；
- 文本中途变宽/变窄只会让当帧平移几像素，不会把停顿位置顶歪；
- 两份文本由我们自己摆放，**即使量宽度量歪了**停顿位置仍然对齐（误差只体现为空隙大小）。

回归测试：`test/marquee_text_test.dart` —— 跑到每一个停顿处，断言第一个可见字符离视口
左边缘 ≤ 0.5px（覆盖 textScale 1.0 / 1.3 / 1.5，文案逐秒变化）。

### 量文本宽度有两个「必须」

`TextPainter` 不会自动帮你对齐渲染样式，两点都要自己带：

1. **带 `textScaler: MediaQuery.textScalerOf(context)`**：用户把系统字体调大时，实际渲染
   宽度是放大过的。不带的话「放不下」会被判成「放得下」，用户看到的就是被省略号截断的
   半句话。
2. **带环境的 `DefaultTextStyle`**：先 `DefaultTextStyle.of(context).style.merge(style)`
   再量（`Text` 内部就是这么合并的）。ListTile 副标题是 Material 的 `bodyMedium`，
   带 `letterSpacing`（本项目实测 0.3）—— 十几个字就差 3~4px，周期量短了，停顿就落在
   第一个字前面空出那几个像素。

### 还有一个耗电点

静态文本（没溢出）时**必须停掉 ticker**。一直 `repeat()` 的 `AnimationController` 会持续
请求新帧，整页都别想进入空闲。

`lib/page/song_info/SongInfoPage.dart` 与 `lib/page/About/FriendLinksPage.dart` 里还有两处直接用
`marquee` 包的地方（歌名 / 友链），它们的文案基本不变所以没暴露这个问题；
哪天要给它们加会变化的文案，一并换到 `MarqueeText`。

## 11. 顶部区域：必须用 `AppHeader`

**不要自己拼返回键 + 标题的顶部栏**，也不要用裸 `AppBar`。统一入口是 [lib/widgets/AppHeader.dart](../../lib/widgets/AppHeader.dart)（原来的 `PageTopBar` 已删除）：透明底，白色圆形返回键，靠左粗体标题，右侧圆形操作按钮。

```dart
// 标准用法（大多数页面通过 BackgroundPageScaffold 间接使用）
AppHeader(title: '段位表'),

// 右侧操作按钮：IconButton 自动是白色圆形
AppHeader(
  title: 'Rating 排行榜',
  actions: [IconButton(...)],
),

// 返回不是直接 pop（例如要二次确认）
AppHeader(
  title: '多人猜歌',
  onBack: _showLeaveRoomConfirmDialog,
),
```

放进 `Scaffold.body` 的 `Column` 首位即可，也可以当 `Scaffold.appBar`；`Scaffold.backgroundColor` 用透明让背景组件透出来。

- 状态栏高度按真机自适应，不要写死 48。
- 标题固定 20 / bold / `onSurface` / 靠左，走 `AppTheme.font`，不提供字号参数；放不下时用 `MarqueeText` 横向滚动，不截断。
- 自带 `Semantics(header)` 和状态栏样式。
- 盖在滚动内容上时传 `barBackground`（歌曲详情滚过头图后的顶部栏）。

### 故意手写的少数例外（不要迁移）

| 文件 | 原因 |
|---|---|
| [lib/page/Recognition/CoverRecognitionPage.dart](../../lib/page/Recognition/CoverRecognitionPage.dart)、[lib/page/Recognition/ScoreOcrPage.dart](../../lib/page/Recognition/ScoreOcrPage.dart) 的裁剪工具栏和 [lib/page/System/WallpaperCropPage.dart](../../lib/page/System/WallpaperCropPage.dart) | **深色全屏图片裁剪 UI**，跟标准顶部区域观感完全不同 |
| [lib/page/Attendance/FavoriteFolderPage.dart](../../lib/page/Attendance/FavoriteFolderPage.dart) 的 `_buildBatchAppBar()` | **批量操作工具栏**（取消 / 已选 N 项 / 移动 / 删除），不是标题栏 |

> `HomePage` / `AppShell` / `HubComponents.HubPageScaffold` 是首页 / 主壳 / 枢纽布局，`SongInfoPage` 的头图自带返回键，都跟本约定无关。

## 14. 页面首帧与列表内边距

- 使用透明 Scaffold 叠加异步背景图时，必须先铺 Theme.of(context).colorScheme.surface 作为底色，再放背景组件，避免浅色/深色页面进入时先闪黑色一帧。
- 顶部栏下方的首个列表必须显式检查 ListView / ListView.builder 的 padding 和父级 Padding。默认内边距会制造第一条内容上方的空白；需要贴近标题栏时使用 padding: EdgeInsets.zero，间距由页面统一控制。

## 15. 进度条动画与对话框控制器生命周期

- 用户可见的进度条统一使用 `lib/widgets/SmoothLinearProgressIndicator.dart`，数值变化必须带平滑过渡并使用圆角；不要在页面中直接新增 `LinearProgressIndicator`。生成分享图片等一次性静态画布中的进度条不需要动画，但应保持圆角视觉。
- `showDialog` 返回后不要立即释放由对话框内 TextField 使用的 `TextEditingController`。控制器应由对话框自己的 `State` 持有并在 `State.dispose` 中释放，避免退出动画期间仍有依赖而触发 `_dependents.isEmpty` 断言。

## 17. 页面主体布局

设计稿指定的白卡片优先（§22）。以下规则适用于其他区域。

浅色模式功能页的主体不要再使用一整块带阴影、圆角和不透明 `surface` 的浮起面板。迁移页面时优先把内容直接铺在主题背景上，用留白、分隔线和层级排版组织信息。

确实需要把功能分组时，优先使用 `colorScheme.outlineVariant` 的细边框、底部分隔线或很轻的主题容器；局部卡片只有在信息本身需要明确边界时才保留。页面级大面板、重复的 `surface.withOpacity(0.9)`、大范围阴影都应移除。裁剪工具栏、播放控制等具有明确全屏功能语义的特殊区域可以保留自己的布局。

这条规则同样适用于已经迁移过的页面：迁移完成不代表要保留原来的浮起视觉，后续复查时要继续把能铺平的区域铺平。

## 18. 键盘弹出时的背景布局

- 带有搜索框或输入框、且背景由全屏组件铺设的页面，必须检查 `Scaffold.resizeToAvoidBottomInset`。如果键盘弹出后不应把背景和页面整体向上挤压，应在页面自身及其承载页面的 `Scaffold` 上设为 `false`，让键盘覆盖可用区域而不是改变背景布局。
- 需要让输入框始终可见时，应单独调整输入框或内容滚动区域，不要恢复整个页面的自动缩放；否则背景会随输入法一起向上压缩，造成明显跳动。
- `BackgroundPageScaffold` 默认不缩放背景；内外嵌套的 `Scaffold` 和输入对话框下方的页面也要一起检查，不能只修输入框所在的最内层。对话框自身仍保留输入法避让。
- 页面切换、功能页 push 和顶部返回按钮执行前都要清理 `FocusManager.instance.primaryFocus`；否则离开的 TextField 仍会保持光标，返回或重新显示页面时可能再次拉起输入法。

## 19. Tab 与模式切换不使用波纹

- **全 App 的点击都不使用扩散波纹**（`AppTheme._canvasStyle` 已全局设为 `NoSplash.splashFactory` / 透明 `splashColor`）。
- 可缩放的卡片/按钮使用 `PressScale` 反馈，并在内部 `InkWell` 显式关闭 `highlightColor` / `hoverColor` / `focusColor` 以避免「缩放 + 高亮」双重反馈（`AppCard` 已处理）。
- 列表行、`ListTile` 等无缩放 `InkWell` 通过主题的轻量按压状态层提供即时触控确认（浅色 6%、深色 8% `onSurface` 透明度），消除点击无反馈空洞。
- Tab、来源、类型、模式等切换控件保留选中指示移动、文字淡化等状态动画，并维持无遮罩。
- 标准 `TabBar`、`SegmentedButton` 走 `AppTheme` 三套主题的配置；`AnimatedChoiceBar` 默认关闭波纹。用于切换的 `ChoiceChip` 通过 `NoRipple` 包装，自定义切换 `InkWell` 则显式设置 `NoSplash.splashFactory` 与透明 `highlightColor`。
- 再次点击当前选中的选项不应重新加载数据；快速切换时异步结果必须校验当前请求，避免旧选项的数据覆盖新选项。

## 22. UI 设计规范（2026-11 重构）

**基准是 claude.ai 画布「ChiffonMai UI 改版对比」的 After B**（https://claude.ai/artifact/DtoefBVEjpm8y9CwiruBpt）。约 90% 照设计稿，其余 10% 是硬性要求：**重构前的所有功能都必须保留**，尤其是收藏（星标）。设计稿没画的功能，要给它在同一套视觉里安排位置，不能删。设计稿里的示例数据和「[示意]」不能照搬成假数据：有真实数据就接真实数据，没有就显示空态。

新页面和改版页面都按这一节来；设计稿没有涉及的页面也用同一套视觉。设计稿的白卡片优先于 §17 的平面布局。

一切新增的前端部分都要与项目已有的设计风格保持大体一致。除非用户明确要求采用不同风格，否则沿用现有的布局、组件、配色和交互方式，避免出现突兀或过于个性化的设计。

### 22.1 令牌：只从 `AppDesignTokens` / `AppSurfaces` 取值

| 圆角 | 用途 |
|---|---|
| `radiusSmall` 12 | 输入框、图标底块、列表里的小曲绘 |
| `radiusMedium` 16 | 分段切换、次级卡片、底部操作按钮、Best50 曲绘卡 |
| `radiusCard` 22 | 主内容白卡片（`AppCard` 默认值） |
| `radiusLarge` 24 | 计算结果卡（`EmphasisCard`，跟随明暗模式，不做反色） |

- 表面层级：页面底（`colorScheme.surface`，浅灰绿，不是纯白）→ `AppSurfaces.card`（白卡片）→ `AppSurfaces.inset`（卡内凹槽）；`AppSurfaces.track` 是页面上的轨道（分段切换底、筛选胶囊）。
- 默认 seed 色是 `0xFF006A6A`。`_canvasStyle`（`AppTheme.dart`）统一了三套主题的按钮、输入框、对话框、底部面板圆角，老页面靠它拿到同一套观感。
- 背景覆层取页面底色而不是纯白（`ThemeAwareBackground`），否则白卡片没有层次。
- 页边距 `gutter` 16，卡片间距 `cardGap` 12。动效时长一律用 `AppDesignTokens.motion(context, …)`。
- 编写组件切换、页面切换等会改变视图的代码时，按场景尽量为内容切换、入退场和展开收起添加过渡动画，让交互更连贯舒适，并尊重系统的减少动态效果设置。

### 22.2 字体

- **Outfit 是全 App 的主字体**：主题文字和 `AppTheme.font` 都是 Outfit，中文自动按相同字重回落到思源黑体。新页面、新组件不用单独指定。
- **数字为主角的地方**（Rating、达成率、定数、物量、评级缩写）用 `AppTheme.number(...)`：同样是 Outfit，多了等宽数字，数字变化时宽度不抖。
- 顶部标题规格见 §11。Hub 页大标题 30 / w800，不带说明文字。
- 字体**Outfit 随包本地内置**（`assets/fonts/Outfit-*.ttf`，总计约 240 KB），中文字体使用**自家后端托管的单文件可变字体 `NotoSansSC-VF.ttf`**（由 `AppFontService` 首次按需下载校验后持久化，配合 `FontVariation('wght', ...)` 渲染各字重，不回退系统字体，安装包仍远低于 100MB）。唯一例外是桌面小组件：它在桌面进程里渲染，拿不到运行时字体，所以 `res/font/` 内置了只含拉丁字符的 Outfit，中文走系统字体。

### 22.3 颜色

- 评级徽章 `AppColors.rankBadge`、连击 `comboBadge`、同步 `syncBadge`、判定色 `judge*`、Rating 段位 `ratingTier`、评级分布 `rankDistribution`、功能入口色 `featureTint`（按标题取，同一功能各页同色）。
- **星级色（黄 / 金 / 浅绿）不能当字色放在白卡片上**，看不见；用 `StarBadge`（星级色做底、深色字）。
- 页面里不要写 `Colors.amber` 这类原色当判定或评级色；新颜色加到 `AppColors` 并区分明暗（§7）。
- 难度色只用在歌曲详情头图、难度切换这种「大面积 + 白字」的地方和小圆点上。

### 22.4 组件

- `lib/widgets/AppUi.dart`：`AppCard`、`AppSectionHeader`、`AppBadge` / `RankBadge` / `ComboBadge` / `StarBadge`、`RatingTierChip`、`StatTile`、`SplitBar`、`StackedBar`（多段比例条，极小的段保留最小宽度）、`SegmentedTabs`（`inlineCaption` 数值横排）、`PillTabs`（音符类型）、`UnderlineTabs`（歌曲详情）、`CountField`、`InputDecoration.insetLabel(context)`（带 `labelText` 的输入框都用它，标签固定在框内）、`JudgeCountRow`、`EmphasisCard`、`BottomActionBar`、`FeatureIconTile`（首页常用）、`CollapsibleCard`、`FilterPill`、`LinkPill`、`SongTypeBadge`、`ChartDifficultyBadge`、`PagerBar`、`RecognitionGuideCard`（识别功能准备页）。
- `lib/widgets/GuessUi.dart`：`GuessCell`（比对色块，翻转进场）、`GuessHistoryCard`、`GuessHistoryHeader`（含图例）、`GuessInputBar`（贴底输入栏）、`GuessSearchIcon`（搜索中图标原地转圈），单人猜歌和多人房间共用。`lib/widgets/GuessSettingsUi.dart`：猜歌设置的分组、滑条行、多选入口（底部面板）和选项胶囊，设置页、建房页和局内对话框共用。`lib/widgets/ChartPeekPlaybackUi.dart`：谱面片段的流速、镜像、难度随机池设置与播放区角标。`lib/widgets/FriendLinkUi.dart`：友链封面（`image_url` 优先，没有时按主题色和图标生成）与 Hub 轮播 `FriendLinkCarousel`。
- `lib/widgets/RankingUi.dart`：`RankingMedal`、`RankingRow`、`RankingSelfBar`、`RankingNotice`，各玩家排行榜共用。⚠️ 这些榜用 `prototypeItem` 等高排布，行里所有文字都要固定行高（`CommunityPlayerIdentity` 已处理），否则字形回退会让个别行溢出。
- `lib/widgets/ProgressUi.dart`：完成度总览、展示切换、分组标题、歌曲行、曲绘格、`GroupedRowShell`（按需构建时把多行连成一张卡片）、`ProgressSongSliver`、`ProgressListSkeleton`，个性化成绩查询和牌子进度共用。⚠️ 歌曲可能有上千首，列表必须用 `ProgressSongSliver` 按需构建，不要放回 `Column`；服务层的长循环要定期让出事件循环（`_yieldToUi`），只 `await` 已完成的 Future 插不进帧。
- `lib/widgets/RecommendUi.dart`：推荐结果卡片和输入框，目标 Rating / 定数区间 / 标签三个推荐页共用。
- `lib/widgets/AppToast.dart`：全 App 唯一的轻提示 `AppToast.show(文案, {tone, actionLabel, onAction, duration})`，不需要 context；不传 `tone` 时按文案判断语气。不要再写 SnackBar 或引入 toast 包。
- `lib/widgets/AppDialogs.dart`：`AppAlertDialog`（参数与 `AlertDialog` 一致，另有 `subtitle`；全 App 对话框都用它，不要再写 `AlertDialog`，内容里的 ListTile、单选、复选和底部按钮样式都由它统一）、`AppDialogOption`（可点选项）、`AppDialogEmpty`（空状态）、`AppDialogCodeBlock`（路径等长文本）、`AppDialog` 和 `showAppNoticeDialog` / `showAppProgressDialog`。
- `lib/widgets/ExportStatsUi.dart`：导出图片共用的根（`ExportPage`）、头部（`ExportPosterHeader`、`ExportHeroSurface`）、分区标题（`ExportSectionTitle`）、面板和统计区域。导出图片的主题在导出抽屉里选（浅色 / 深色 / 纯黑，默认浅色，记住上次选的），不跟随 App 和系统：颜色从 `ExportPalette`（`lib/utils/ExportImageTheme.dart`）取，根部用 `ExportPage` 传主题，新导出图不要写死颜色。
- `lib/service/System/BackgroundExportService.dart`：导出图片一律走 `BackgroundExport.run`，不弹阻塞对话框，用户可以继续操作或离开页面，结束后顶部提示。任务里不能再读页面的 `widget`，需要的值在调用前取好。
- `lib/page/Library/UpdateCalendarPage.dart`：更新日历，按落雪谱面级 `release_date` 把国服更新整理到月历上，落雪的 DX 谱 ID 要加 10000 才是项目内 ID。
- `lib/widgets/ImageLoadingIndicator.dart`：网络图片的加载占位（延迟淡入的小转圈，本地命中时看不到），新的网络图片都用它。
- `lib/widgets/Best50Ui.dart`：`Best50Hero`、`Best50Grid` / `Best50CoverCard`（三列曲绘卡）、`showBest50SongSheet`（推分面板）、`Best50AveragesCard`、`Best50IconAction` 等。

新组件加在这些文件里，别在页面里各写一份。Hub 页继续用 `lib/page/Hub/HubComponents.dart`。

- `AnimatedChoiceBar`（老页面的等宽切换）与 `SegmentedTabs` 同一观感：凹槽底 + 白色滑块。选项放不下时缩小字号，不截断。

### 22.5 主导航：5 个标签

首页 / 曲库 / 成绩 / **游玩** / 我的。「游玩」是 `PlayZoneHubPage`：顶部分段切换「出勤 | 休闲」，两边就是原来的 `AttendanceHubPage` / `PlayHubPage`。标题和分段切换固定在外层不随内容滚动，切换时只有内容区过渡，转场复用 `MainNavigationViewport`。
`FeatureRegistry` 的分类（`'出勤'`、`'休闲'`）和收藏键**没有改**，首页搜索结果路径也照旧。三种导航栏样式（经典 / 液态玻璃 / 伸缩胶囊）都保留。

### 22.6 收藏（星标）

- 首页「常用」就是收藏列表：所有收藏都显示成图标（`FavoriteEditGrid`），任务进行中图标换成进度圈；线路和统计留在各自的 Hub 入口。正常态和编辑态共用一棵树，点「编辑」时图标不重新入场，只有叉号、提示和删除区域过渡；编辑态直接拖动换位置，点叉号或拖到下方删除区域移除。
- 成绩 Hub 顶部是设计稿的概览卡片，下方功能分组保留每个功能的星标。**以后改 Hub 页不能把带星标的入口去掉。**
- 首页概览下面是自动同步和服务器状态两个小组件（`lib/widgets/HomeStatusWidgets.dart`，只在可见且前台时轮询，服务器状态每 3 分钟刷新）。搜索框常驻在小组件下方，右上角不再有搜索键；输入时概览和小组件收起，让搜索框升到结果上方。收起只换那一格的内容，搜索框在列表里的位置不变（§22.13）。
- 首页搜索框的范围（功能 / 歌曲 / 功能+歌曲，默认功能+歌曲）在系统设置里选，存在 `SearchInteractionPreferences`；原位和展开两种交互都生效。
- 曲库 Hub 只是功能列表；搜索和筛选在 `SongSearchPage` 里，进入功能后才出现。

### 22.7 设置页的个性化功能必须继续生效

自定义背景图（选图后先进 `WallpaperCropPage` 裁剪，确认才替换旧壁纸，并用 `ColorScheme.fromImageProvider` 自动取色更新主题色）、装饰图透明度、白色覆层、主题色、深色 / 纯黑模式、导航栏样式与动画开关——这些是 App 的特色，**新 UI 不能绕开它们**：颜色一律取 `ColorScheme` / `AppSurfaces`，背景交给 `ThemeAwareBackground` / `BackgroundPageScaffold`，不要在页面里铺死一个不透明底色把用户背景图盖掉。

### 22.8 Best50 系列

- 页面有曲绘、双列、单列三种显示模式（`Best50DisplayPreference`，本地记忆，六个页面共用）。曲绘模式用 `Best50CoverCard`，单列用瘦长的 `Best50StripCard`；双列（`Best50ScoreCard`）和导出图片都用 `B50GameCardWidget`，改它会同时影响这两处。配色走 `B50CardPalette`：页面上跟随 App 的浅色 / 深色 / 纯黑，导出图片跟随导出抽屉里选的主题。
- 六个页面（Best50 / 拟合 / 个性化 / 个性化拟合 / 理想 / 自定义）都把数据换算成 `Best50CardData`，不要再各写一份卡片。

### 22.9 `SongInfoPage` 的拆分方式

主文件 `lib/page/song_info/SongInfoPage.dart` 与其余 part 文件同在 `lib/page/song_info/` 下：主文件只保留字段、`initState` / `dispose` / `build`，其余方法按功能放在各 part 文件里，写成 `extension _Xxx on _SongInfoPageState`：

| 文件 | 内容 |
|---|---|
| `SongInfoLayout.dart` | 页面布局：全出血头图、成绩卡（含上分潜力）、关键数值、物量、基础信息、定数历史、谱面标签、四个标签页（成绩历史 / 数据 / 社区 / 工具）、贴底操作栏 |
| `SongInfoLoaders.dart` | 数据加载、解析与数值计算 |
| `SongInfoTables.dart` | 定数历史、成绩趋势、分布图、对照表、容错计算 |
| `SongInfoCommunity.dart` | 谱面评分与评论区 |
| `SongInfoActions.dart` | 分享 / 导出 / 跳转 / 收藏 / 笔记 / 上传 BV |
| `SongInfoWidgets.dart` | 统计项、物量格、徽章、别名等小部件 |

两条规则：

1. **扩展方法里不能直接调 `setState`**（protected，会报 `invalid_use_of_protected_member`），统一用 `_update(() { ... })`。
2. 扩展方法里**不能不带类名访问 static 成员**，所以原来的 `static` 常量（`_tapWeight` 等）已经提升为库级私有常量；新增常量也放在库级。

信息区域是盖在头图上的抽屉：头图固定不动，抽屉就是页面的滚动内容，松手时停在半路会吸附到收起或拉开（`_SongDrawerHero` 把头图裁到抽屉顶边以上，抽屉本身不铺底色，用户背景图能透出来）。

切换 ST / DX 在同一个页面状态里进行（`_switchSong` 预读 → `_onSongChanged` 同一帧换数据），数字滚动、文字淡入，不再叠两个页面。加载任务跑在带歌曲代数的 Zone 里，切走后迟到的结果由 `_update` 丢弃；新增的异步加载要走 `_update` 写状态。

版本和首次上线分国服、日服显示（`_buildRegionStat`）：日服来自 union；国服版本来自水鱼曲库，国服上线日期来自落雪曲目列表谱面级的 `release_date`，按当前谱面类型取。

信息分类：时长在关键数值；版本、BPM、谱师在基础信息；基础信息、物量、定数历史、谱面标签直接铺在页面上；成绩历史单独一个标签页；分布图、对照表在「数据」；评分和评论在「社区」；容错和计算器在「工具」。

切难度时成绩卡不重新入场：成绩、定数 / 拟合 / 平均达成、物量和绝赞数量用 `RollingNumber` 滚动，文字和徽章用 `FadeSwitcher` 淡入淡出。

⚠️ 同一个父节点下的 `ValueKey` 不能撞值：曾经给成绩卡用 `ValueKey(难度序号)`、给标签页内容用 `ValueKey(标签序号)`，切到 BASIC（0）时两者都是 0，框架直接报错。

### 22.10 文字不截断

Rating、达成率、歌名、说明文字这类重要内容不要用省略号。放得下多行就换行；单行放不下时，短文本用 `FittedBox(fit: BoxFit.scaleDown)` 等比缩小（`StatTile` 已内置），歌名这类长文本用 `MarqueeText`（§8）。

### 22.11 动效

入场用 `EntranceAnimation`（列表项按 `index` 错开，换 Key 重播），按压用 `PressScale`，参数照设计稿：Best50 卡片 14px + 缩放 0.96 / 420ms，成绩列表 8px / 300ms，搜索结果横向 10px / 320ms，首页 12px / 500ms，歌曲详情面板 10px / 350ms。两者都尊重系统「减少动态效果」。

- 只给首屏的列表项加入场动画，滚动时不要反复播放。

### 22.12 KALEIDXSCOPE 门详情页

所有门共用 `lib/page/KaleidXScope/KaleidXScopeGatePage.dart`，门之间的差异写在文件顶部的 `_gateConfigs`（标题、门图、标记缓存键、接口缺字段时的兜底文案）和门接口的数据里，不要再为某个门单独写一份页面。

### 22.13 输入框所在的布局树不能随键盘变化

键盘弹出时不要切换页面结构，也不要把输入框放进会回收子项的 `ListView.builder`：输入框一旦被销毁就会丢焦点，键盘立刻收回。达成率计算器踩过这个坑。键盘只能影响留白和局部详略（§18）。

### 22.14 大数据量渲染不能阻塞交互

渲染几百上千条数据（如歌曲列表）时，要尽可能保证交互丝滑，不要阻塞 UI。

- 列表按需构建（`ListView.builder` / `SliverList.builder` / `SliverGrid`），不要放进 `Column`，也不要用 `shrinkWrap`。
- 耗时计算放到后台 isolate，或定期让出事件循环；大 JSON 用 `decodeJsonInBackground`；曲库查找用 `MusicDataIndex`，不要逐首遍历。
- 一次要构建很多行的离屏内容（导出图）用 `ExportProgressiveColumn` 分批挂载。
- 等待时用骨架屏、加载动画或过渡效果，已有内容尽量留在屏幕上；具体用哪种按场景决定。

### 22.15 多语言

见[多语言约定](localization.md)。

### 22.16 异步页面优先呈现基础框架与占位

- 进入依赖异步数据的页面时，先立即构建完整页面基础框架（顶部栏、操作区、固定分组卡片及已知静态标题、标签或条目），不要先用整页空白加居中转圈或孤立进度条阻塞界面。
- 尚未返回的业务数据（状态结论、统计数值、徽章、动态列表项等）先用与真实内容尺寸接近的占位形态（脉冲骨架条、占位胶囊、「—」等）承载，收到数据后局部更新并平滑过渡，减少布局跳动。
- 手动刷新已有数据时保留原内容并做轻量刷新指示，不要清空回骨架态；占位脉冲动效必须尊重 `MediaQuery.disableAnimationsOf(context)`。
- 适用于具有可预知布局结构的页面；无静态结构或需用户主动操作才产出结果的区域除外。

### 22.17 错误提示与推荐解决方法

新增功能时一起检查输入校验、读取、提交、提交后刷新和后台任务各自的失败出口。先看玩家能否在当前页面解决问题，再决定提示方式。

| 场景 | 接入方式 |
| --- | --- |
| 字段填错、图片过大、缺少选项 | 在对应控件旁说明怎么改，写明真实的大小、格式或范围限制，保留输入。用户主动取消不报错。 |
| HTTP 请求、第三方服务、后台任务 | 自有接口优先用 [ApiClient.parseError](../../lib/utils/ApiClient.dart)，兼容业务失败和非成功状态。保留服务端错误码、阶段、来源、状态码、请求号及重试时间。第三方响应先转换为稳定的业务错误，异常交给 [AppErrorMapper](../../lib/utils/AppError.dart)。 |
| 阻断操作的失败 | 向 [showErrorMessageDialog](../../lib/widgets/ErrorMessageDialog.dart) 传 `appError` 或原始 `error` 和 `stack`。明确给出操作阶段，保留复制排查信息、技术详情和日志入口。 |
| 不中断操作的失败 | 用 [AppToast.showError](../../lib/widgets/AppToast.dart) 保留「详情」。已有快捷操作不覆盖，必要时在原页面补充说明。不要只拼接异常字符串。 |
| 空态、横幅、独立弹窗、输入框下方 | 优先用 `EmptyState(error: …)`。独立提示用 [ErrorRecovery](../../lib/utils/ErrorRecovery.dart) 的 `inline` 或 `resolve`，也可在原处给出具体的短步骤。提示较长时允许换行、滚动或查看详情。不要引导点击当前界面上不存在的按钮。 |

**怎样写处理方法**

- 首句说明受影响的功能和已确认的结果。优先给出一条最有用的处理路径，通常分 1～3 步，写出真实菜单、按钮、操作顺序和成功标志。仍未解决时说明何时等待、何时反馈，以及需要提供哪些信息。简单输入错误一句话能解决就不弹长对话框。
- 玩家无需了解服务架构。用「暂时无法读取机台成绩」「等待同步服务恢复」等说法。只有确定依赖关系和故障来源时才点名第三方。服务没有给出恢复时间时不要猜测。只把技术原文放在脱敏后的排查信息中，不展示 HTML、堆栈、密钥、二维码或原始响应。
- 按错误码、实际操作和已确认的结果选建议，优先复用 `ErrorRecovery.resolve` 和 `_businessSteps`。同一个状态码可能对应授权、权限、问卷截止等不同情况。不要根据译文推断业务状态，也不要只填旧的 `suggestion` 字段。新增文案按 [§22.15](localization.md) 覆盖四种语言并运行 `flutter gen-l10n`。
- 同步已成功但刷新失败时传 `SyncResultContext.submitted`，只引导刷新对应账号。提交结果不明时传 `SyncResultContext.checkResult`，先核对各平台结果。评论、问卷等写操作同样先确认是否已提交。只有可以安全重复执行才提供重试按钮。维护、次数用尽、等待他人授权等情况要说明何时再操作。
- 优先保护本地数据。不要把清除数据、卸载、删除备份、重新绑定或反复扫码当成通用处理方法。本人授权与好友授权要分清操作人。页面回调保留离页保护，旧请求不得覆盖新选择。

**提交前按项目 §9 做针对性核对**。对照真实返回字段，检查已知业务错误、无结构或未知响应、超时和部分成功。确认弹窗、轻提示详情、独立页面的操作建议一致，普通玩家看不到内部代号作为原因，开发者仍能凭脱敏信息定位问题。无需为纯文案或视觉调整单独新增测试。
