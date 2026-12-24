<div align="center">

<img width="3840" height="1646" alt="ChiffonMai-Header-3840x1646" src="https://github.com/user-attachments/assets/1b2a08bd-5543-469a-aa58-5f6709bc398d" />

# ChiffonMai

**社区维护的《舞萌 DX》第三方 Android / iOS 工具箱**

可查曲、看谱、分析成绩、同步查分器数据，也可用来找练习谱面、猜歌和查机厅。<br/>
应用免费、无广告，多数本地功能无需登录。

<br/>

<a href="https://apps.apple.com/cn/app/chiffonmai/id6832199686"><img src="https://img.shields.io/badge/App%20Store-下载-0D96F6.svg?logo=appstore&logoColor=white" alt="App Store"></a>
<img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-blue.svg" alt="Platform">
<img src="https://img.shields.io/badge/Flutter-3.41%2B-02569B.svg?logo=flutter&logoColor=white" alt="Flutter">
<img src="https://img.shields.io/badge/Version-3.2.0%2B65-6C63FF.svg" alt="Version">
<img src="https://img.shields.io/badge/License-MPL--2.0-brightgreen.svg" alt="License">
<a href="https://github.com/ChiffonMai-Labs/ChiffonMai/actions/workflows/build_ios.yml"><img src="https://github.com/ChiffonMai-Labs/ChiffonMai/actions/workflows/build_ios.yml/badge.svg" alt="Build iOS"></a>

<br/><br/>

[English](README.en.md) · [v3.2.0 发布说明](docs/release-notes-3.2.0.md) · [官方网站](https://chiffonmai.cloud) · [QQ 交流群 291826702](https://qm.qq.com/q/bNUUN3aiaI)

[下载安装](#下载和安装) · [功能一览](#功能一览) · [账号与同步](#账号绑定与成绩同步) · [常见问题](#常见问题) · [从源码构建](#从源码构建) · [开源与致谢](#开源和参与)

</div>

<br/>

<div align="center">
  <table>
    <tr>
      <td align="center"><img src="app_store_submission/screenshots/01-home.png" width="180" alt="首页"></td>
      <td align="center"><img src="app_store_submission/screenshots/03-song-detail.png" width="180" alt="歌曲详情"></td>
      <td align="center"><img src="app_store_submission/screenshots/04-song-play.png" width="180" alt="谱面播放"></td>
      <td align="center"><img src="app_store_submission/screenshots/05-chart-code.png" width="180" alt="谱面代码"></td>
      <td align="center"><img src="app_store_submission/screenshots/11-comments.png" width="180" alt="评论与评分"></td>
    </tr>
    <tr>
      <td align="center"><sub><b>首页</b></sub></td>
      <td align="center"><sub><b>歌曲详情</b></sub></td>
      <td align="center"><sub><b>谱面播放</b></sub></td>
      <td align="center"><sub><b>谱面代码</b></sub></td>
      <td align="center"><sub><b>评论与评分</b></sub></td>
    </tr>
  </table>
  <p><sub>iPhone 模拟器截图 · <a href="app_store_submission/screenshots/README.md">完整截图与说明</a></sub></p>
</div>

---

## 下载和安装

| 平台 | 下载渠道 | 系统要求 |
| :--- | :--- | :--- |
| **iOS** | [App Store](https://apps.apple.com/cn/app/chiffonmai/id6832199686) · [TestFlight 测试版](https://testflight.apple.com/join/MB5CGtv4) | iOS 15.0 或更新版本 |
| **Android** | [APK 下载页](https://wward.lanzouw.com/chiffonmai) · [GitHub Releases](https://github.com/ChiffonMai-Labs/ChiffonMai/releases/latest) | Android 7.0（API 24）或更新版本 |

- **iOS 更新**：由 App Store 管理；GitHub Actions 产出的无签名 IPA 可供自行签名。
- **Android 架构选择**：按设备架构选择 APK，大多数手机选 `arm64-v8a`，旧设备或模拟器按需选择 `armeabi-v7a` 或 `x86_64`。
- **Android App 内更新**：可在 App 内检查、下载并校验安装包；「自动安装」是默认关闭的测试功能。

---

## 功能一览

| 模块 | 主要功能 |
| :--- | :--- |
| **曲库与识别** | 搜索国服、日服和宴会场谱面，支持按歌名、别名、难度、定数、版本和标签筛选；提供曲绘识别、成绩 OCR、版本对照和更新日历。 |
| **歌曲详情与谱面** | 查看国服解禁条件、AWMC 谱面分析、PV 与谱面代码；内置播放器带节拍器、倍速、自定义 NOTE 皮肤和判定音效，支持导出 AstroDX `.adx` 谱面包和硬件加速视频。 |
| **成绩与 Rating** | 查询成绩、Best50、Rating 历史和牌子进度，借助成绩洞察、好友对比和合作 Best50 查找提升空间；计算器支持达成率及其反推、单曲与综合 Rating 计算。 |
| **舞萌DX 2027 规则** | 服务端可切换 AP / AP+ 额外 +1 Rating；单曲与综合计算器可在有效达成率达到 `100.5%` 时独立预演。 |
| **推荐与导出** | 按标签、目标 Rating、定数区间或吃分潜力选曲；支持将 Best50、Rating 历史、成绩洞察、好友对比、段位表、选曲推荐和万花筒等导出为图片。 |
| **收藏与日常工具** | 收藏夹排序及 `.cmf` 导入导出、自定义谱面标签、待游玩队列、出勤转盘、随身听及国内外机厅地图。 |
| **猜歌与社区** | 支持本地离线、曲绘、音频、看谱等多种猜歌模式与多人房间；歌曲详情页支持查看社区评论与评分，并可举报或屏蔽用户。 |
| **界面与系统** | 首页、曲库、成绩、游玩和我的五大主标签；支持四语界面、主题与背景、手机界面缩放、简洁模式、常用功能管理、数据备份与运行诊断；Android 提供桌面小组件。 |

> 查阅具体操作可参考 [使用指南](wiki/Home.md) 和 [功能目录](wiki/Features.md)（两份文档以 `2.9.0` 为基准）。

---

## 账号绑定与成绩同步

| 平台 / 功能 | 同步与授权说明 |
| :--- | :--- |
| **水鱼查分器** | 通过 OAuth 授权读取和写入成绩。 |
| **落雪咖啡屋** | 普通同步与快速同步走 OAuth；落雪自动同步的个人 API 密钥可在自动同步页管理。 |
| **AWMC NET** | 通过 AWMC 论坛 OAuth 2.0 绑定或更换 QQ，已有 QQ 绑定可继续使用。 |
| **多端同步** | 一次机台二维码可供多个平台使用；上述三个平台的普通同步和快速同步均无需个人导入 Token。 |
| **自动同步** | 主动开启后由服务端按北京时间 `08:00–24:00` 分时处理；服务端开放手动保活时，可手动续期 7 天。 |
| **机台数据同步** | 可只读同步游玩地区、已持有的收藏品及曲目游玩次数。 |

---

## 常见问题

- **哪些功能需要登录？**
  个人成绩查询、同步和社区互动需要对应账号；曲库、谱面播放、计算器、地图和多数本地工具可直接使用。
- **如何备份本地数据？**
  可导出偏好、账号资料、收藏、笔记、自定义标签、成绩历史和本地谱面包等；登录凭据、自动同步身份和可重新下载的缓存不包含在备份中。
- **收藏夹可以在设备之间转移吗？**
  可以。导出为 `.cmf`，导入时可选择合并或覆盖；Android 也可通过系统的「打开方式」直接导入。
- **谱面可以导出成什么格式？**
  AstroDX 使用 `.adx`（谱面三件套放在曲名文件夹内）；通用 `.zip` 则将三件套平铺在压缩包根目录。

> 更多答疑与帮助：[官网 FAQ](https://chiffonmai.cloud/#faq) · [支持页](https://chiffonmai.cloud/support/)

---

## 从源码构建

### 环境要求

| 组件 | 版本与说明 |
| :--- | :--- |
| **Flutter & Dart** | 以 [pubspec.lock](pubspec.lock) 的 SDK 约束为准；iOS CI 固定使用 Flutter `3.41.7`，依赖锁定不可随意升级。 |
| **Android** | 使用 JDK 17 与仓库附带的 Gradle `8.14` Wrapper，SDK 与 NDK 版本由 Flutter Gradle 插件提供。 |
| **iOS** | GitHub Actions 在手动触发或推送 `v*` 标签时构建无签名 IPA，需配置 `CLIENT_API_KEY` 并自行签名，详见 [iOS 构建说明](docs/ios-actions-build.md)。 |
| **谱面播放器** | 使用 [third_party/simai_flutter](third_party/simai_flutter) 中的定制副本，Flame 固定为 `1.37.0`。 |

### 构建命令

```bash
flutter pub get
flutter run
flutter build apk --release --dart-define="CLIENT_API_KEY=<客户端网关 Key>"
```

> Android Release 构建需要 `android/key.properties` 和正式 Keystore。默认调试构建可以省略网关 Key，访问项目网关的发布构建应通过 `--dart-define` 注入；签名文件和真实 Key 仅保留在本地或 CI Secrets。

仓库包含 Flutter 客户端与相关文档：开发规范见 [AGENTS.md](AGENTS.md) 和 [开发者指南](wiki/Developer-Guide.md)；上架材料见 [App Store 评审说明](docs/app-store-review-notes.md) 和 [资料包](app_store_submission/README.md)。

---

## 数据来源

为了提供曲库、成绩、谱面、机厅与社区功能，应用会在对应功能中请求以下公开或获得授权的数据服务，包括但不限于：

| 服务 / 项目 | 用途说明 |
| :--- | :--- |
| [水鱼查分器](https://www.diving-fish.com/maimaidx/prober/) | 曲目数据库与玩家游玩记录 |
| [DXRating.net](https://dxrating.net/) | 定数历史、全局标签与备用曲绘 |
| [落雪咖啡屋](https://maimai.lxns.net/) | 收藏品、音源、曲目与游玩记录 |
| [AWMC NET](https://net.wmc.pub/) | 查分、多端同步与社区辅助服务 |
| [Union](https://union.godserver.cn/) | 曲目数据库 |
| [Yuri-YuzuChaN/maimaiDX](https://github.com/Yuri-YuzuChaN/maimaiDX) | 曲目与备用别名数据库 |
| [NearCade](https://nearcade.cn/) | 全球街机机厅数据 |
| [全国音游地图](https://map.bemanicn.com/) | 国内机厅数据 |
| [AWMC KALEIDXSCOPE](https://kaleidxscope.awmc.team/) | KALEIDXSCOPE 门数据 |
| [isMaiDown by Chongxi](https://mai.chongxi.us/) | 舞萌服务器状态监测 |
| [maimai Score Hub](https://github.com/bakapiano/maimai-score-hub) | 账号登录、结算识别与社区接口 |
| [高德地图](https://www.amap.com/) & [哔哩哔哩](https://www.bilibili.com/) | 地图底图与谱面确认 / PV |
| 百度翻译（经自家服务端代理） | 界面外文本翻译 |

> 不同功能使用的数据来源与更新时间可能存在差异；排行榜和社区数据仅供参考，请以游戏内实际情况与各服务最新信息为准。

---

## 账号和隐私

> **维护团队**：**ChiffonOwO**（主开发与 Android 构建：[GitHub](https://github.com/ChiffonOwO) · [哔哩哔哩](https://space.bilibili.com/442305158)） · **Michaelwucoc**（iOS 构建与维护：[GitHub](https://github.com/Michaelwucoc)）<br/>
> **法律文档**：[《隐私政策》](assets/legal/privacy_policy.md)（[繁体](assets/legal/privacy_policy.zh_Hant.md) / [English](assets/legal/privacy_policy.en.md) / [日本語](assets/legal/privacy_policy.ja.md)） · [《用户协议》](assets/legal/user_agreement.md) · [在线查看](https://chiffonmai.cloud/privacy)（App 内路径：「我的 → 关于 APP」）

- **引导确认**：首次启动引导页需确认用户协议与隐私政策后继续，本机仅记录确认版本、时间及是否由监护人确认。
- **免登录体验**：不登录即可使用曲库查询、歌曲详情、计算器、推荐、随机抽歌、谱面播放、地图与多数本地工具。
- **按需联网与自动同步**：个人成绩与手动同步仅在使用对应功能时访问查分服务；主动开启自动同步后，服务端按计划在应用关闭时继续运行，关闭任务即可停止后续同步。
- **本地安全存储**：登录信息与令牌使用系统安全存储能力保存，应用不保存账号密码明文；搜索历史、收藏与页面偏好默认只写本机。
- **数据出端边界**：离开设备的数据仅限于结算识别上传的照片与令牌、主动发布的评论/评分/昵称/成绩与排行数据，以及曲库、B 站等对应接口请求。
- **账号注销**：入口为「我的 → 删除账号」，可清除本机账号、凭据、成绩缓存与自动同步任务，并尽力删除服务端评论、评分与排行记录（第三方平台账号保留）。必要时可联系 [chiffonowo@foxmail.com](mailto:chiffonowo@foxmail.com)，一般 15 个工作日内处理。
- **第三方服务**：使用第三方服务时，请同时遵守对应服务的使用规则与隐私政策。

**APP 备案号**：`津ICP备2024015256号-3A`

---

## 开源和参与

### 仓库与联系

| 渠道 | 地址 |
| :--- | :--- |
| **GitHub 仓库** | [ChiffonMai-Labs/ChiffonMai](https://github.com/ChiffonMai-Labs/ChiffonMai) |
| **Gitee 镜像** | [liangyingjun123/ChiffonMai](https://gitee.com/liangyingjun123/ChiffonMai) |
| **官方网站** | [chiffonmai.cloud](https://chiffonmai.cloud) |
| **交流 QQ 群** | [291826702](https://qm.qq.com/q/bNUUN3aiaI) |
| **联系邮箱** | [chiffonowo@foxmail.com](mailto:chiffonowo@foxmail.com) |

### 反馈与排障

- **常规反馈**：欢迎通过 [问题反馈模板](https://github.com/ChiffonMai-Labs/ChiffonMai/issues/new?template=bug_report.yml) 或 [功能提议模板](https://github.com/ChiffonMai-Labs/ChiffonMai/issues/new?template=feature_request.yml) 提交 Issue，附上应用版本、机型、复现步骤与相关页面；**公开前请先遮盖账号、Token、授权码和登录二维码**。也可以填写[反馈问卷](https://wj.qq.com/s2/28237817/wmfe/)或加入交流群。
- **黑屏 / 布局 / 性能问题**：先复现问题并尽快回到全屏，在「我的 → 运行诊断 → 打印日志」导出日志，附带手机型号、系统版本、复现步骤、发生时间和截图 / 录屏；小窗、Surface 或 Vulkan 类问题请一并附原始 `adb logcat -v threadtime -b main -b system -b crash`，请勿用 AI 摘要替代原始日志，提交前检查并剔除个人敏感信息。
- **参与开发**：请先通过 Issue 对齐改动范围，再从分支提交 PR；验证范围与客户端构建规范见 [AGENTS.md](AGENTS.md)。
- **安全披露**：发现安全漏洞或怀疑令牌、二维码泄露时，请直接发邮件至 [chiffonowo@foxmail.com](mailto:chiffonowo@foxmail.com)（标题注明 `[Security]`），确认前请勿提交公开 Issue。
- **更新记录**：见 [v3.2.0 发布说明](docs/release-notes-3.2.0.md) 与 [v3.1.0 发布说明](docs/release-notes-3.1.0.md)。

<div align="center">

<a href="https://github.com/ChiffonMai-Labs/ChiffonMai"><img src="https://api.star-history.com/svg?repos=ChiffonMai-Labs/ChiffonMai&type=Date" alt="Star History" width="600"></a>

<br/><br/>

<a href="https://github.com/ChiffonMai-Labs/ChiffonMai/graphs/contributors"><img src="https://contrib.rocks/image?repo=ChiffonMai-Labs/ChiffonMai" alt="贡献者"></a>

<p>如果 ChiffonMai 帮到你，欢迎点一个 Star ⭐</p>

</div>

---

## 支持开发

ChiffonMai **免费、无广告、不接入任何统计 SDK**；赞助将全部用于服务器开销与持续开发，不影响任何功能使用。

<div align="center">
  <table>
    <tr>
      <td align="center" width="240">
        <b>在线赞助</b><br/><br/>
        <a href="https://ifdian.net/a/chiffonmai/plan">前往爱发电支持 ChiffonMai →</a>
      </td>
      <td align="center" width="240">
        <b>微信赞赏码</b><br/><br/>
        <img src="assets/qrcode/zanshangma.jpg" width="180" alt="微信赞赏码">
      </td>
    </tr>
  </table>
</div>

---

## 特别致谢

感谢所有提供设计建议、测试数据、曲库与谱面数据、同步服务、开发支持和捐献支持的朋友。下面名单与应用内「关于」页面共用同一份基准，排名不分先后；仓库版另外补充了部分数据来源、许可证与第三方声明链接。

### 创作与支持

- **Michaelwucoc**：为本项目的开发提供了技术支持和经济支持，为项目的推进提供了极大的帮助。[GitHub](https://github.com/Michaelwucoc)
- **Xn1xUfguF1GiNg**：为本项目提供的背景图和戚风小狐狸（真的非常可爱）。[个人页面](https://huajia.163.com/main/profile/RrwM5xQB)
- **Takanashi Rikkkkkkka**：为本项目的个性化谱面推荐功能提供宝贵设计思路。
- **三由yyyh**：为本项目的页面设计提供了宝贵意见。
- **MYD**：提供了用于测试开发的个人游玩数据。
- **乐观的熊猫**：提议开发 ChiffonMai，为本项目诞生提供最初契机。[bilibili](https://space.bilibili.com/438391224)
- **迪拉熊重度依赖**：为本项目在前端细节与交互体验上提供了诸多宝贵建议。[GitHub](https://github.com/Timome-Sudo)
- **ChiffonMai交流群的全体群友**：为本项目开发提供了诸多宝贵建议和反馈。

### 捐献致谢

- **Pokcet**：感谢对本项目的捐献支持。
- **ListaQwQ**：感谢对本项目的捐献支持。
- **迪拉熊重度依赖**：感谢对本项目的捐献支持。[GitHub](https://github.com/Timome-Sudo)
- **鱼好呆**：感谢对本项目的捐献支持。
- **Rinviolet**：感谢对本项目的捐献支持。[bilibili](https://b23.tv/hIpEBUO)
- **Redapple_one**：感谢对本项目的捐献支持。[个人主页](https://me.redapple.one)
- **苏洛依**：感谢对本项目的捐献支持。
- **Roid**：感谢对本项目的捐献支持。
- **Cartethyia～**：感谢对本项目的捐献支持。
- **阳华**：感谢对本项目的捐献支持。
- **Rosia\*P**：感谢对本项目的捐献支持。

### 数据与服务

| 提供方 | 支持内容与链接 |
| :--- | :--- |
| **水鱼查分器** | 提供曲目数据库和玩家游玩记录数据库 · [官网](https://www.diving-fish.com/maimaidx/prober/) |
| **DXRating.net** | 提供定数历史、全局标签和备用曲绘 · [官网](https://dxrating.net) |
| **AWMC** | 提供社区歌曲别名、歌曲详情的谱面标签和曲绘 · [谱面预览](https://v.wmc.pub/) · [曲绘与谱面目录](https://download.wmc.pub/) |
| **Yuri-YuzuChaN** | 提供备用别名数据库 · [项目地址](https://github.com/Yuri-YuzuChaN/maimaiDX) |
| **落雪咖啡屋** | 提供收藏品数据库、歌曲音源支持、曲目数据库和玩家游玩记录数据库 · [官网](https://maimai.lxns.net) |
| **Neskol** | 提供谱面转换支持 · [项目地址](https://github.com/Neskol/Maichart-Converts/tree/master) |
| **AWMC NET** | 提供水鱼查分器同步支持、落雪查分器同步支持和对本项目开发的经济支持 · [官网](https://net.wmc.pub/) |
| **Bakapiano** | 提供水鱼查分器和落雪查分器成绩同步支持 · [项目地址](https://github.com/bakapiano/maimai-score-hub) |
| **DevinTom** | 提供落雪查分器成绩同步支持 · [项目地址](https://github.com/k4641321/chusearchsong_flutter/tree/master) |
| **Union** | 提供曲目数据库 · [官网](https://union.godserver.cn/) |
| **NearCade** | 提供全球机厅相关数据 · [官网](https://nearcade.cn/) |
| **全国音游地图** | 提供国内机厅相关数据 · [官网](https://map.bemanicn.com/) |
| **AWMC KALEIDXSCOPE** | 提供 KALEIDXSCOPE 门数据 · [官网](https://kaleidxscope.awmc.team/) |
| **mai.chongxi.us** | 提供舞萌服务器状态信息（应用当前实际接口） · [服务地址](https://mai.chongxi.us/) |
| **SilentBlue.RemyWiki** | 提供高清版本图片 · [官网](https://silentblue.remywiki.com/Main_Page) |
| **simai_flutter · Project Fukakai** | 提供谱面解析和播放器（MIT），谱面引擎部分改编自 maimai-chart-engine（MIT） · [项目地址](https://github.com/Project-Fukakai/simai_flutter) · [许可证](assets/legal/simai_flutter_MIT.txt) · [第三方声明](assets/legal/simai_flutter_THIRD_PARTY_NOTICES.md) |

### 设计思路借鉴

| 项目 | 说明与链接 |
| :--- | :--- |
| [**EasyMai**](https://github.com/Lista233/EasyMai) | 设计思路借鉴 |
| [**舞萌猜猜呗之潘一把**](https://github.com/yukineko2233/v0-maimai-wordle) | 设计思路借鉴 · [在线体验](https://maimai.yukineko2233.top/) |
| [**MaiScan Rev**](https://github.com/PojavAnge/MaiScan-Rev) | 设计思路借鉴 |
| [**中二查歌**](https://github.com/k4641321/chusearchsong_flutter) | 设计思路借鉴 |
| [**bakapiano/maimai-score-hub**](https://github.com/bakapiano/maimai-score-hub) | 设计思路借鉴 |
| [**落雪咖啡屋 (@lxns-network/maimai-chart-engine)**](https://github.com/Lxns-Network/maimai-prober-frontend) | 街机还原 NOTE 样式与绘制比例参考（MIT） · [第三方声明](assets/legal/simai_flutter_THIRD_PARTY_NOTICES.md) |

### 开源组件

App 使用了大量开源软件，完整依赖与版本见 [pubspec.lock](pubspec.lock)，各组件保留其原始许可证。

- **核心与UI**：[Flutter](https://github.com/flutter/flutter)（BSD-3） · [flame](https://github.com/flame-engine/flame)（MIT） · [fl_chart](https://github.com/imaNNeo/fl_chart)（MIT） · [flutter_map](https://github.com/fleaflet/flutter_map)（BSD-3） · [google_fonts](https://github.com/material-foundation/google-fonts)（BSD-3） · [font_awesome_flutter](https://github.com/brianegan/font_awesome_flutter)（MIT） · [markdown_widget](https://github.com/lipanpan-bin/markdown_widget)
- **媒体、网络与工具**：[just_audio](https://github.com/ryanheise/just_audio)（MIT） · [audioplayers](https://github.com/bluefireteam/audioplayers)（MIT） · [mobile_scanner](https://github.com/juliansteenbakker/mobile_scanner)（BSD-3） · [video_player](https://github.com/flutter/packages)（BSD-3） · [cached_network_image](https://github.com/Baseflow/flutter_cached_network_image) · [dio](https://github.com/cfug/dio) · [archive](https://github.com/brendan-duncan/archive) · [file_picker](https://github.com/miguelpruivo/flutter_file_picker) 等
- **字体**：[Outfit](https://fonts.google.com/specimen/Outfit)（SIL OFL 1.1，[许可证全文](assets/legal/outfit_OFL.txt)）与思源黑体 Noto Sans SC（SIL OFL 1.1，[许可证](https://github.com/notofonts/noto-cjk/blob/main/LICENSE)），中文按相同字重回落到 Noto Sans SC。

---

## 免责声明

ChiffonMai 是社区制作的第三方工具，与 SEGA 没有隶属或官方合作关系。

本项目仅供学习和娱乐使用。游戏名称、商标、曲绘、音频与谱面归各自权利人所有；歌曲、谱面、成绩、排行榜和机厅信息来自相关数据服务，可能存在延迟、缺失或误差，请以游戏内实际情况和各服务的最新信息为准。

## 许可证

本项目源代码使用 [Mozilla Public License 2.0（MPL-2.0）](LICENSE) 开源。

> 项目的品牌与原创美术资产（包括但不限于 `ChiffonMai` 名称、应用图标 `assets/icon.png`、画师授权或原创的「戚风小狐狸」形象及配套背景素材）**不适用上述开源许可证，保留所有权利（All Rights Reserved）**，未经许可不得用于第三方发行版本或商业用途。

随应用分发的第三方组件、字体与数据不适用项目 MPL-2.0，而按各自的许可证授权：[simai_flutter MIT](assets/legal/simai_flutter_MIT.txt) · [simai_flutter 第三方声明](assets/legal/simai_flutter_THIRD_PARTY_NOTICES.md) · [Outfit SIL OFL 1.1](assets/legal/outfit_OFL.txt)。完整第三方依赖清单以 [pubspec.yaml](pubspec.yaml) / [pubspec.lock](pubspec.lock) 为准。播放器是 [third_party/simai_flutter](third_party/simai_flutter) 下的本地定制副本，目录内自带 `LICENSE` 与 `THIRD_PARTY_NOTICES.md`，修改需遵守上游 MIT 与第三方声明。
