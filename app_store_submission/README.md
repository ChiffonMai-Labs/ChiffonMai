# ChiffonMai · iOS 3.2.0 提交资料

本次按中国区商店 3.1.1 升级至 **3.2.0** 准备。从包含本次修订的 main 分支重新归档。原候选构建号为 65。先看 [平台交接](09-ios-handoff.md)。

**先读 [08 提审清单](08-checklist.md)**。当前资料是可编辑初稿。审核账号、正式签名包、真机结果、审核视频与内容授权均需单独确认。不要把内部核对表整段发给审核团队。

## 交给审核团队

| 资料 | 使用时机 |
|---|---|
| [中文审核备注](01-review-notes-zh.md) · [English review notes](02-review-notes-en.md) | 选一种语言，只复制代码框里的正文，在后台单独填写审核凭据。 |
| [演示账号与录屏分镜](06-recording-and-demo.md) | 准备演示账号、录制授权和主要功能。 |
| [补充信息回复](00-reply-to-review.md) | 仅在收到补件通知后，按实际问题选用。 |

## 面向商店用户

- [简体中文商店字段](03-listing-zh.md) · [English listing](03-listing-en.md)
- [中英文版本更新说明](07-release-notes.md)
- [截图清点与重拍顺序](screenshots/README.md)。保留旧图供比对，未新增 3.2 真机截图。

## 内部核对

- [隐私数据核对](04-app-privacy.md) · [年龄分级核对](05-age-rating.md)
- [iOS 小组件与签名](../docs/development/ios-widgets.md) · [无签名构建工作流](../docs/ios-actions-build.md) · [跨平台功能清单](../docs/release-notes-3.2.0.md)（iOS 变更以本目录为准）
- [GitHub Actions #27](https://github.com/ChiffonMai-Labs/ChiffonMai/actions/runs/51510125210) 对应无签名测试包。正式提交请使用符合当前 SDK 要求的归档。
