**v3.1.1 · 构建号 64**

以下为从 `v3.1.0`（构建号 62）升级到 `v3.1.1` 的更新。本次重点是 iPhone Duo 适配。

## iPhone Duo 适配

- **外屏侧边导航**。合上使用外屏时，底部标签栏移到状态栏所在的侧边竖栏，改为竖排胶囊导航，选中项带滑动指示。
- **功能页让出竖栏**。从各入口打开的功能页、弹窗和底部面板都会让出侧边竖栏，弹窗遮罩同时覆盖竖栏。
- **展开双列布局**。展开使用内屏时，成绩、曲库、游玩和我的页面改为双列排布。
- **界面缩放**。手机界面缩放按扣除竖栏后的可用宽度计算。
- **仅影响 iOS**。以上改动只在 iOS 生效，Android 布局保持不变。

## 体验优化与问题修复

- **谱面收藏**。修复谱面收藏异步更新时可能未及时保存的问题。
- **加入收藏夹**。统一加入收藏夹弹窗中的谱面样式。
- **收藏品筛选**。切换「仅看已持有」时补上结果过渡动画。
- **音源加载**。普通谱面的完整音源优先使用 WMC。
- **随身听**。同步播放模式与「接下来一首」的状态。
- **音频猜歌**。收紧播放器布局。
- **牌子进度**。达成目标标签文字居中对齐。
- **歌曲详情**。移除「更多」抽屉的点击震动反馈。

## 下载

- **iOS**。正式版可从 App Store 下载，测试版可通过 TestFlight 加入。[App Store](https://apps.apple.com/cn/app/chiffonmai/id6832199686) · [TestFlight](https://testflight.apple.com/join/MB5CGtv4)
- **Android**。仅提供 `arm64-v8a` 安装包。

---

## App Store「此版本的新增内容」

### 简体中文

```text
新增 iPhone Duo 支持
· 外屏：底部标签栏移到侧边竖栏，单手切换更顺手
· 内屏：成绩、曲库、游玩和我的页面改为双列布局，充分利用大屏空间
· 功能页、弹窗和底部面板自动避开侧边竖栏

体验优化与修复
· 修复谱面收藏偶尔未及时保存的问题
· 普通谱面音源优先使用 WMC，加载更稳定
· 随身听播放模式与「接下来一首」保持同步
· 优化收藏夹弹窗、收藏品筛选、音频猜歌和牌子进度的界面细节
```

### English

```text
iPhone Duo support
· Outer display: the tab bar moves into the side column for easier one-handed navigation
· Inner display: Scores, Library, Play and Me use a two-column layout to make the most of the larger screen
· Feature pages, dialogs and sheets automatically stay clear of the side column

Improvements and fixes
· Fixed chart favorites occasionally not being saved in time
· Full chart audio now prefers WMC for more reliable loading
· The portable player's playback mode and "Up Next" stay in sync
· Polished the add-to-folder dialog, owned-item filter, audio guessing game and plate progress
```
