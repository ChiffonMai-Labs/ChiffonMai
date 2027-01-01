# AGENTS.md — ChiffonMai 项目约定

本文件适用于 ChiffonMai 仓库及其 worktree。整理项目约定时，默认只更新本项目文档；没有用户明确要求，不修改 Codex 全局智能体文档或全局配置。

## 协作原则

- 默认中文沟通，温和、礼貌、直接，先汇报结果。注释用中文，非必要不写全英文注释，修改时可顺手汉化（§13）。
- 讨论产品方向、新功能、UI 重构、社区参与或老代码治理时，先读[《ChiffonMai 产品方向与维护思路》](docs/product-direction.md)。查分优先、社区自愿参与。文中的候选方案不代表已排期或已授权实施。
- 优先复用已有组件和工具，避免无关重构、额外依赖和过度工程；完成需求后及时停止。
- 审查 App 内 Issues 时，先核实玩家遇到的实际问题，独立判断是否值得接，不默认采纳提交者提出的方案。结合「查分优先、社区自愿参与」的产品定位，权衡受益范围、问题严重程度、对核心体验的影响，以及开发者可投入的时间和长期维护精力。向开发者明确建议「接纳、缩小范围、暂缓或不接」并说明理由，有更省力的替代方案时一并提出。「已确认」仅表示已核实反馈，决定接纳前不承诺开发、排期或目标版本。
- 处理项目自建的 App 内 Issues 平台上的问题反馈或功能许愿时，由 AI 直接代开发者在平台上按实际进度分阶段更新状态并发表官方回复，适用时设置目标版本。结案前必须依次记录「已确认」和「处理中」两个阶段，禁止只发一条总结就直接标记为「已解决」或「已关闭」，也不得在结案时一次性补录中间状态。
  1. 核实反馈后标记为「已确认」（`triaging`），说明已确认的问题或需求。
  2. 开始排查、评估或实施时标记为「处理中」（`in_progress`），说明正在做什么或已有进展。
  3. 已接纳的改动在代码实现完成后立即标记为「已解决」（`resolved`），无需等待新版发布。官方回复说明完成范围、实际验证情况及何时可用。未发布的客户端功能明确写明需更新后生效，活动功能完成与活动实际开放分开说明。不采纳的条目标记为「已关闭」（`closed`）并解释原因。
  4. 需要随客户端新版发布的改动，在明确目标版本后设置 `targetVersion`（如 `v3.3.0`），让反馈列表和详情显示「计划 v…」。版本未定时先结案、确定后补标，不猜测版本号。已在线生效且无需更新客户端的改动不加客户端版本标签。
- 异步回调保留 `mounted` / 离页防护；旧请求不得覆盖新选项。设置先加载再建控制器，防抖只推迟写盘，不推迟内存更新。
- 涉及服务端（`server/`）改动时，在完成本地单测、核对线上基线无漂移和 `node --check` 语法校验确认无误后，直接部署到生产主机（`chiffonmai-server` `/var/nodejs_server`），无需再向开发者二次确认；部署前必须保留上一次部署前的备份文件，采用原子替换、失败自动回滚，并在重启后验证 `/api/health` 与本次变更接口。
- 更新项目自建的 App 内 Issues 平台时，可直接通过 SSH 在生产主机 `chiffonmai-server` 上经本机回环 `http://127.0.0.1:3000`（加载 `/var/nodejs_server/runtime-env.js` 中的 `ADMIN_API_KEY`，严禁打印密钥）按分阶段流程更新状态并发表官方回复。
- PowerShell 递归搜索优先用 `rg`，或 `Get-ChildItem -Recurse` 后接 `Select-String`；不要把 `**` 当递归通配符。

## 按任务查阅

开始改动前先读对应文档，跨模块时合并阅读。变更已有约定前，先查阅相关踩坑记录。为方便查找源码注释引用的旧条款，保留原章节编号。

| 涉及的改动 | 必读文档 | 章节 |
| --- | --- | --- |
| 页面、组件、主题、动画、输入、列表性能、异步加载 | [UI 开发规范](docs/development/ui-guidelines.md) | §7–8、§11、§14–15、§17–19、§22 |
| 界面文案、服务提示、通知、语言偏好、ARB | [多语言](docs/development/localization.md) | §22.15 |
| 新模块报错、服务端错误、弹窗、轻提示、页面内失败状态 | [错误提示与推荐解决方法](docs/development/ui-guidelines.md#2217-错误提示与推荐解决方法) 和 [多语言](docs/development/localization.md) | §22.17、§22.15 |
| Android 原生、平台通道、更新、签名、返回手势、小组件 | [Android 开发与发布](docs/development/android.md) | §6、§10 |
| iOS 小组件、锁屏样式、实时活动、App Group | [iOS 小组件](docs/development/ios-widgets.md) | - |
| 谱面播放、音频初始化、刷新率、播放器依赖 | [谱面播放器](docs/development/chart-player.md) | §5、§16 |
| 导入导出、谱面包、收藏夹交换与文件关联 | [导入导出](docs/development/import-export.md) | §2–4 |

### 页面与文案

- 新页面和改版遵循 §22，保留全部功能，尤其是收藏。接真实数据，无数据用空态。设计稿指定的白卡片优先，其他区域按 §17 平面布局。
- 复用 `AppDesignTokens`、`AppSurfaces`、`AppHeader` 和主题的 `outlineVariant`。长文本用 `MarqueeText`，动态进度用 `SmoothLinearProgressIndicator`。
- 点击不加波纹和高亮遮罩。键盘弹出时保持输入框布局树稳定，页面切换前清理焦点。
- 大列表按需构建，耗时计算避免阻塞交互（§22.14）。可预知布局的异步页先展示框架与占位，刷新时保留已有数据（§22.16）。
- 新增文案先查 ARB，界面用 `context.l10n`，服务层用 `appL10n`。不要用译文做逻辑判断或持久化键。修改 ARB 后运行 `flutter gen-l10n`，不手改生成文件。
- 新增或修改功能时，同步覆盖失败分支（§22.17）。普通玩家要能看懂发生了什么、哪些操作已成功、下一步去哪点什么。复用 `AppError`、`ErrorRecovery`、`showErrorMessageDialog` 和 `AppToast.showError`，独立页面与服务端直接返回的错误也要有处理方法。禁止把「上游」「网关」、异常原文或内部字段当作玩家提示。提交结果不明时先核对，避免重复扫码、上传或发帖。

### Android 与播放器

播放器与 Android 改动先读上表中的两份文档，注意刷新率、返回手势与生命周期之间的关联。

- 保留 `singleTask`，不设置 `taskAffinity`。Manifest 和三套主题都要关闭预测性返回。不要随意恢复模板配置。
- 保持 `applicationId` 为 `cloud.chiffonmai.app`。发布只用正式签名，禁止回退 debug。应用更新保留包名、签名、版本、摘要与任务保护，新长任务开始时登记 `AppTaskActivity`，在 `finally` 中结束。
- Flame 锁定 `1.37.0`，升级必须真机回归。`ChartPlayPage` 锁竖屏，退出恢复全部方向。保留离页保护和阶段日志，不用固定延时或反复切换设置绕过音频初始化。

### 导入导出

- 导出统一走 `ExportPathUtil`，公开目录写入失败时通过 `onFallback` 在弹窗中橙色告警。
- 通用 ZIP 三件套平铺，AstroDX `.adx` 套曲名文件夹，maidata 用 `utf8.encode`。收藏夹导出用 `.cmf`，手动导入按内容校验。

## Git 协作

- Git 提交按主题拆分为独立批次，保持每次提交职责单一；提交留言主标题必须使用 `<type>(<scope>): <简洁明确的中文描述>` 格式（如 `feat(search):`、`fix(sync):`、`perf(ui):`、`refactor(navigation):`、`style(score):`、`docs(agents):`、`build(ios):`、`chore(l10n):`），且除主标题外必须附带详细的中文正文说明（副标题/要点列表，说明核心改动、实现逻辑与入口或降级边界，格式参考提交 `4e3049c`）。
- Codex 默认以 `github/main` 为 Git 差异基准。比较分支已提交的改动时使用 `git diff github/main...HEAD`，需要核对最新远端状态时先执行 `git fetch github main`。用户明确指定基准或版本区间时，按指定范围比较。
- 用户说「推代码」且未指定远端时，将目标分支推送到 GitHub（`github`）和 Gitee（`origin`），并核对两个远端的提交。版本发布和 CI 只在 GitHub 创建 Release、运行 GitHub Actions。Gitee 的代码推送只同步分支，不附带发布标签。

## 21. Git 只追踪客户端相关内容

- 本仓库的 Git 仅保留 Flutter 客户端代码、客户端平台工程、资源、相关测试与工具，以及客户端和项目协作文档。
- **服务端内容一律不追踪**：包括后端源码、依赖清单、配置及配置模板、脚本、SQL、服务端数据、后端测试、部署和运维资料；配置模板也不例外。
- 当前整个 `server/`、根目录 `cloudbaserc.json` / `.skip-template` 及 `docs/loading-tips-server.md` 已由根 `.gitignore` 忽略。新增服务端目录或放在其它路径的服务端文件，也必须同步加入忽略规则。
- 对已有追踪项使用 `git rm --cached`（目录加 `-r`）取消追踪，**保留本地文件及未提交修改**；不要删除本地服务端目录，不要用 `git add -f` 强制加入服务端文件。
- 取消追踪不清除既有 Git 历史；没有用户明确要求，不重写历史，也不修改全局 Git 或智能体配置。

## 9. 验证方式

**当前开发环境没有连接安卓设备，任何改动都无法真机验证。**

- 默认不写测试。纯视觉改动禁止新增测试文件或用例。纯 UI 改动除非用户明确要求，否则不运行单元测试、E2E 或完整套件。
- 小型修复只做最小范围验证。复杂功能或高风险逻辑可按需编写针对性测试。专项文档列出的回归测试仅供参考。
- 默认不主动运行 `flutter analyze`。用户反馈报错时，仅对本轮编辑文件运行 `flutter analyze --no-pub`，要求零 error。只改 Dart 不构建。
- 修改 `android/` 下的 Kotlin 或 XML（含 `AndroidManifest.xml`）必须运行 `flutter build apk --release`。静态分析无法覆盖原生代码。
- 修改 Manifest 还要核对合并结果 `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml`。
- 分开报告编译、静态检查与真机验证。未构建时明确说明「未验证 Kotlin/打包」，不能以静态检查代替真机结论。

### 用户要求效果图或针对性检查时

- 优先运行或渲染实际 Flutter 页面，不用另写的设计稿代替运行结果。使用演示数据或离线渲染时，必须说明不是安卓真机截图。
- 涉及文本尺寸和滚动对齐时，加载真实字体，并使用页面实际样式、系统字体缩放和父级布局；不要仅凭组件代码推断结果。
- 仅验证用户关心的范围。临时截图与渲染脚本放在已忽略的 `.dart_tool/` 或 `build/` 目录，避免把一次性预览混入正式源码或长期测试。

## 1. 术语（重要）

**跟舞萌谱面有关的东西一律叫「谱面」，不叫「关卡」。**

- ✅ 导出 AstroDX 谱面 / 谱面包 / 谱面文件夹
- ❌ 导出 AstroDX 关卡 / 关卡包 / 关卡文件夹

**标准谱面类型在所有 UI 文案、徽章与显示文本中一律叫「ST」，不显示「SD」。**

- ✅ `ST` / `DX` / `宴`
- ❌ `SD`
- 涉及上游数据源（如水鱼 `SD`、落雪 `standard` 等）格式转换时，优先复用 [StringUtil.dart](lib/utils/StringUtil.dart) 中的 `StringUtil.formatSongType` / `StringUtil.getTypeDisplay` 进行归一化（仅底层协议解析与存档反序列化兼容 `SD`）。

代码、注释、UI 文案都要遵守。全仓库核查方式：

```powershell
Get-ChildItem lib,android,wiki -Recurse -File -Include *.dart,*.kt,*.xml,*.md |
  Select-String -Pattern "关卡"
```

> ⚠️ 不要写成 `Select-String -Path "lib\*.dart","lib\**\*.dart"`。
> PowerShell 的通配符里 `**` 不是「递归」，等价于 `*`，只覆盖一层目录，
> 会**静默漏掉** `lib/page/RankTable/...` 这类两层以上的文件——
> 实测同一个词它能返回 0 条，而上面这条递归写法返回 7 条。

## 20. 谱面难度定义

- 歌曲详情打开难度依次采用明确传入的 `initialLevelIndex`（包括 BASIC=0）、该歌曲的有效难度记忆、`SongDetailPreferences` 的默认难度（首次为 MASTER，可选 BASIC～MASTER）。记忆默认关闭，ST 与 DX 按各自歌曲 ID 保存，关闭时保留已有记录。宴谱在没有指定难度和有效记忆时使用首个谱面，其他缺失难度按实际谱面数量限制。备份导入导出同步 flush / reload 此偏好。设置入口在系统设置「交互」。

- 难度索引、显示名称、名称解析及编号转换统一使用 `lib/utils/ChartDifficulty.dart`，不再复制 BASIC～Re:MASTER / UTAGE 列表和映射。
- 页面显示用 `ChartDifficulty.labelOf`；已知宴谱要传 `isUtage: true`。普通成绩索引是 0–4，筛选项的 UTAGE=5 不代表宴谱成绩的 `level_index`，不能改写原始成绩索引。
- maidata 的 inote 编号为 2–7，AWMC 宴谱编号为 10，使用公共类的对应映射；标签接口的小写名称和旧缓存键使用 `apiNames` / `legacyLabels`，不要直接改成显示名称。
- 难度配色继续由 `AppColors` / `ColorUtil` 提供；特殊页面可保留自身视觉设计，索引分支使用公共难度常量。
