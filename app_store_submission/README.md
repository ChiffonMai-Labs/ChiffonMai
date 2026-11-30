# App Store 提交资料包

版本 **3.1.0（构建 61）**。本目录为面向 App Store Connect 的提交成稿；完整历史分析见 `docs/app-store-review-notes.md`。

## 目录

| 文件 | 用途 |
|---|---|
| `00-reply-to-review.md` | 回复审核的开场白（可选） |
| `01-review-notes-zh.md` | **备注字段**中文成稿（填占位符后整段粘贴） |
| `02-review-notes-en.md` | 备注英文版 |
| `03-listing-zh.md` / `03-listing-en.md` | 名称、副标题、推广文本、描述、关键词、URL |
| `04-app-privacy.md` | App 隐私问卷逐项答案 |
| `05-age-rating.md` | 年龄分级问卷答案（建议 13+） |
| `06-recording-and-demo.md` | 演示账号准备 + 录屏分镜 |
| `07-release-notes.md` | v3.1.0 版本说明（中英） |
| `08-checklist.md` | 提交前清单与字段表 |
| `screenshots/` | 11 张模拟器截图（1320×2868，6.9" 规格，可先占位）；另 `promo/3.0.0/appstore/` 下有 iPhone 大屏 / 中屏 / iPad 13 寸各 8 张合成宣传图 |

## 当前状态

- 代码已齐备：App 内「删除账号」、评论举报与屏蔽、已屏蔽用户管理、关于页 MPL-2.0 开源协议与 SEGA 非隶属关系声明、AWMC 论坛 OAuth、免 Token 同步、舞萌 DX 2027 Rating 新规、谱面视频导出与 iOS 适配均已落地。
- iOS 工程已就绪：`ios/Runner/PrivacyInfo.xcprivacy` 已补齐并注册至 Xcode 工程，`Info.plist` 的 `$(DEVELOPMENT_LANGUAGE)` 拼写已修正。
- 上架仍需在 macOS / Xcode 侧完成 `3.1.0 (61)` 的正式签名归档与上传（`.github/workflows/build_ios.yml` 产出的为未签名 IPA）。

## 你必须补的事项

1. 在 macOS + Xcode 完成 `3.1.0 (61)` 正式签名并上传 App Store Connect / TestFlight。
2. 准备演示水鱼小号（填入 `{{DEMO_ACCOUNT}}` / `{{DEMO_PASSWORD}}`）；若本轮仍需回复 2.1「需要更多信息」，同时录制真机走查视频并提供链接。
3. 在 App Store Connect 填写可接通的审核联系人电话，并确认商店截图（使用 `promo/3.0.0/appstore/` 或真机重拍）与隐私问卷一致。
