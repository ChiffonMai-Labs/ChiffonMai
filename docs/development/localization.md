# ChiffonMai 多语言

修改界面、服务层提示、进度文案或通知时，按下列约定区分展示文本与持久化数据。

沿用[项目约定](../../AGENTS.md)的原章节编号。验证范围遵循主文件 §9。

## 22.15 多语言

- 全 App 使用 `lib/l10n/` 的 ARB 和 Flutter `gen-l10n`，覆盖简体中文、繁体中文、英语、日语；不自动翻译歌曲资料、服务端原文或用户内容。
- 文案通过 `context.l10n` 获取，带变量的文案使用 ARB 占位符；修改 ARB 后运行 `flutter gen-l10n`，不要手改生成的 Dart 文件。
- 语言偏好统一由 `AppLanguagePreferences` 管理，默认跟随系统；繁体中文需识别 Hant 以及 TW/HK/MO 区域，未知语言回落简体中文。不要新增字库或翻译 SDK。
- 界面、服务层提示（同步、上传、备份、导入导出、更新、OCR 等报错与进度）和系统通知均已迁移。服务层没有 BuildContext，用 `appL10n`；版本名、牌子汉字、流派、日志、匹配关键词等数据保持原文。比较或分支不得依赖提示文案（如 `用户取消同步` 这类哨兵值保持原文、OCR 用 `loginRequired` 判断登录失效），在后台 isolate（`compute`）里不要读 `appL10n`。断言中文提示的单元测试要先把 `platformDispatcher.localesTestValue` 固定为 `zh`。
- 枚举名称、筛选值、接口状态和缓存键继续使用原值，只在展示位置本地化。含译文的静态选项或后备提示应使用 getter 按当前语言生成，不得用 `static final` 缓存首次读取时的语言。
- 无 `BuildContext` 的客户端进度回调通过 `lib/l10n/AppMessages.dart` 读取当前语言；界面构建仍优先使用 `context.l10n`。不得在 `initState` 中依赖 `context.l10n`。
- 功能目录的中文标题仍是收藏键、分类键及跳转标识。显示时通过 `FeatureLocalizations` 取 ARB 文案，搜索同时匹配原文与当前语言；不得把译文写回功能模型或用于路由判断、收藏持久化和功能配色。
- 新增文案先查 ARB 有没有相同中文可复用；带变量的服务层文案用 `{p0}` 占位，修改后运行 `flutter gen-l10n`。
