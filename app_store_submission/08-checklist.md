# 3.2.0 提审清单

## 送审前优先确认

- [ ] **正式归档**　当前无签名工作流指定 Xcode 16.4。按 [Apple SDK 最低要求](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a/)使用 Xcode 26 或更高版本和 iOS 26 或更高版本 SDK 重新归档、签名、验证并上传。仅给旧 SDK 的 IPA 补签无法改变 SDK 版本。
- [ ] **扩展与签名**　为 `cloud.chiffonmai.app` 和 `cloud.chiffonmai.app.widgets` 各配置描述文件，均启用 `group.cloud.chiffonmai.app`。核对归档里的 `PlugIns/ChiffonWidgets.appex`、两组签名权限和版本。检查桌面与锁屏数据、退出账号、切换账号以及实时活动结束后的显示。[项目说明](../docs/development/ios-widgets.md)
- [ ] **第三方素材**　逐项核对曲绘、音源、谱面及 PV 的获取、缓存、展示与导出授权。本次客户端修订已关闭 iOS 的 ZIP 和 ADX 附带 PV 功能。用有 PV 且已缓存的歌曲分别导出并解压，确认均无 pv.mp4。此调整不证明其他素材已获授权。无法确认允许保存和再分发的资源应在提交前处理。保留授权范围及可供审核的材料。[审核指南 5.2](https://developer.apple.com/app-store/review/guidelines/#intellectual-property)
- [ ] **公开内容**　用普通账号分别检查歌曲评论、Issues、附图和回复的过滤、举报、屏蔽与处置。核对开发者联系方式。若发现缺少必要能力，先补齐再送审。[审核指南 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)
- [ ] **隐私与年龄**　按 [04](04-app-privacy.md) 和 [05](05-age-rating.md) 核对反馈、联系方式、问卷、公开回复和数据删除范围。复核各语言政策、最终隐私报告、年龄问卷及支持开发者页的实际呈现。

## 审核资料与真机检查

- [ ] 版本名填 3.2.0。原候选构建 65，若已上传须递增构建号，若正式归档另用构建号，审核资料和录屏统一使用实际上传的号码。
- [ ] 用审核专用账号从浏览器 OAuth 登录水鱼，返回 App 拉取成绩并打开 Best50。检查多账号隔离、评论评分、联机、账号参与权限及删除流程。确认账号在整个审核期间可用。
- [ ] 在 App Store Connect 填写审核联系人、可接通电话、邮箱和专用登录凭据。不要把凭据放进 Git、商店描述或视频。
- [ ] 按 [分镜](06-recording-and-demo.md) 准备演示材料。正式备注选中英文之一。另附正式包录屏，核对附件可打开。设备和系统留在实测记录中，构建号以后台所选版本为准，审核备注不依赖视频链接。
- [ ] 用正式包重拍并替换 iPhone、iPad 和 iPhone Duo 三组截图。语言、曲库及成绩展示与上架版本一致，去掉真实用户标识与登录二维码。
- [ ] 将 [更新说明](07-release-notes.md) 填入「此版本的新增内容」。核对 [中文](03-listing-zh.md) 和 [英文](03-listing-en.md) 字段、支持页、隐私链接、版权、出口合规、分发地区及中国大陆备案信息。
- [ ] 上传并等待处理完成，选择正确构建再提交审核。单独留存正式构建的 dSYM 和 Dart 符号，避免与无签名测试包混用。

## 历史无签名包核验记录（修订前，不用于本次发布）

[工作流 #27](https://github.com/ChiffonMai-Labs/ChiffonMai/actions/runs/51510125210) 已成功。下载的 IPA 共 59,808,631 字节，压缩包完整，SHA-256 与工作流输出一致。

`27d2fcc7477552165e267dcaa5567c5c41022e499ca5f36655313aa3ecc63f35`

核对包内主应用与扩展均为 3.2.0（65），两个可执行文件均未签名，使用 Xcode 16.4 和 iPhoneOS 18.5 SDK。包内有隐私清单和小组件扩展，主应用声明支持实时活动。Dart 符号、主应用及扩展的 dSYM 已下载。未进行签名安装、真机验证或商店上传。

## 已核对的参考信息

| 字段 | 参考值 |
|---|---|
| App 名称与 ID | [ChiffonMai · 6832199686](https://apps.apple.com/cn/app/chiffonmai/id6832199686) |
| 代码与工作流 | [25992087](https://github.com/ChiffonMai-Labs/ChiffonMai/commit/25992087b99c7a107cac83fea21bcb35c35f2359) · [无签名构建 #27](https://github.com/ChiffonMai-Labs/ChiffonMai/actions/runs/51510125210) |
| 最低部署版本 | 主应用 iOS 15，小组件扩展 iOS 16.2 |
| 支持和营销 | [chiffonmai.cloud](https://chiffonmai.cloud/) |
| 隐私政策 | [chiffonmai.cloud/privacy/](https://chiffonmai.cloud/privacy/) |
| 公开联系邮箱 | chiffonowo@foxmail.com |

[Apple 版本字段限制](https://developer.apple.com/help/app-store-connect/reference/app-information/platform-version-information/)包括审核备注最多 4,000 字节、每个语言的关键词最多 100 字节。替换视频链接后复核备注长度。
