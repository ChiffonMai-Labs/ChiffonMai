# ChiffonMai 3.2.0 · iOS 提审交接（第三版）

本次修订移除 iOS 启动时的包名校验和警告，Android 校验保留。仅供项目内部协作。请从包含本次修订的 main 分支重新归档，不上传旧 IPA 或整个资料包。

## 1　合入与构建

- 拉取最新代码后执行 `flutter pub get`。仓库已包含客户端修订和审核文案，无需重复应用旧交接包中的补丁。参考 [上架填写指南](09-上架填写指南.md)。
- 使用支持资源 platforms 过滤的 Flutter（本项目工作流 3.41.7）。通过团队的 Xcode 工程正式签名。核对主应用、扩展、App Group、版本和描述文件，详见 [08 清单](08-checklist.md)。原候选为 3.2.0（65），后台已有该构建时递增。保存正式构建符号。
- 复测从旧版升级时出现新版隐私确认。主页搜索、收藏、我的、关于和旧小组件均不应进入赞助页。归档中不应有 zanshangma.jpg。选有 PV 的曲目，分别导出 ZIP、ADX，检查均无 pv.mp4。仍需对其他素材的来源、展示与导出权利留存依据。

## 2　素材与账号

- 旧视频约第 8 秒出现自签完整性提示，虽有短暂水鱼页面，但同时演示多个账号，不能作为本次单独水鱼流程的证明。本包已排除旧片。先核对正式包不出现此提示，按 [06 分镜](06-recording-and-demo.md) 录制。请使用单独交付的水鱼凭据，先验证可独立登录、拉取已有成绩并查看 Best50。删除操作另用可清理账号。
- 按 [截图计划](screenshots/README.md) 重拍 iPhone、iPad、iPhone Duo 并逐组替换。正式录屏放入审核信息附件，保存后重新打开核对。若后台不接受该文件，可用审核员能直接访问的受控链接并实际测试。录屏不用于商店公开预览。
- 在 [中文](01-review-notes-zh.md) 或 [英文](02-review-notes-en.md) 中选一份正文。凭据和联系人填专用字段。正文已去除设备、系统、构建号和视频链接占位符。未收到补件要求时不用回复模板。

## 3　出口合规核对

现有代码用 SHA-256 和 MD5 进行摘要、缓存识别及请求签名。修订前的工作流 #27 包中，Flutter.framework 的二进制含 boringssl、SSL_CTX 和 SecureSocket 标记。仅凭这些标记不能认定正式包的全部加密用途，也不能据此宣称只用系统加密。未发现自行设计的加密算法。

1. 团队用正式构建核对 Flutter 引擎、网络库、插件和各扩展，确认是否包含并使用 Apple 系统之外的标准加密。核实分发地区与用途。
2. 若确认使用内置标准 TLS 实现且无专有算法，在算法类型题中优先核对“使用 Apple 操作系统之外或额外的标准加密算法”。若确认只用系统提供的加密，按系统加密分支回答。不要因没有自定义算法就直接选择未使用加密。
3. 按后台后续问题核实豁免和文件要求。法国分发单独确认。由账号持有人记录最终结论后再决定是否设置 ITSAppUsesNonExemptEncryption。本次没有代填该键或作出口声明。

参考 [Apple 加密文件对照](https://developer.apple.com/help/app-store-connect/reference/app-information/export-compliance-documentation-for-encryption/) 和 [上传及豁免说明](https://developer.apple.com/help/app-store-connect/manage-app-information/determine-and-upload-app-encryption-documentation/)。

## 4　最后核对

- 官网四种语言的隐私政策已于 2026 年 12 月 24 日发布并逐页验证。应用内同版政策需要打入新包。对照 [04 隐私](04-app-privacy.md) 和 [05 年龄分级](05-age-rating.md)，核实第三方、日志、实际留存、公开发帖、内容管理、竞赛与内容频率，按实际分发范围在后台确认。旧表单不会自动更新。
- 项目负责人确认素材权利、审核账号可用及反馈投诉处置方式。iOS 协作者确认真机结果、截图、附件、后台问卷和构建。双方确认后再提交。
