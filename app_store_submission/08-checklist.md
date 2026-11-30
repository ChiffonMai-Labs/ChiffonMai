# 提交清单（v3.1.0 · 构建 61）

## 仓库内已完成

- [x] `ios/Runner/PrivacyInfo.xcprivacy`：已补齐 Apple Required-Reason API 声明并注册到 `project.pbxproj`
- [x] `ios/Runner/Info.plist`：已修正 `$(DEVELOPMENT_LANGUAGE)` 变量拼写
- [x] `01-review-notes-zh.md` / `02-review-notes-en.md`：已按 v3.1.0 更新并清除内部备忘
- [x] `03-listing-zh.md` / `03-listing-en.md`：名称、副标题、推广文本、描述、关键词、URL、仓库链接与版本号已同步为 3.1.0 (61)
- [x] `04-app-privacy.md`：App 隐私问卷答案
- [x] `05-age-rating.md`：年龄分级答案（13+）
- [x] `06-recording-and-demo.md`：录屏分镜与演示账号准备
- [x] `07-release-notes.md`：v3.1.0 中英版本说明
- [x] `screenshots/` 与 `promo/3.0.0/appstore/`：已有商店截图与宣传图素材（6.9" / 6.5" / iPad 13"）

## 仍需由你完成（提审前）

- [ ] 在 macOS + Xcode 完成 `3.1.0 (61)` 正式签名归档并上传 App Store Connect / TestFlight（无隐私清单警告）。
- [ ] 在真机（最新 iOS）安装 `3.1.0 (61)` 构建，走通引导、登录、拉取成绩、评论、举报、屏蔽、删除账号。
- [ ] 准备演示用水鱼小号并填入 App Store Connect「需要登录 / 演示账号」字段及备注 `{{DEMO_ACCOUNT}}` / `{{DEMO_PASSWORD}}`。
- [ ] 若本轮需回复 2.1「需要更多信息」，用真机录制走查视频并将链接与设备信息填入备注 `{{DEVICE}}` / `{{IOS_VERSION}}` / `{{BUILD}}` / `{{RECORDING_URL}}`。
- [ ] 填写 App Store Connect 的审核联系人姓名、邮箱与**可接通电话**。
- [ ] 核对商店截图（采用 `promo/3.0.0/appstore/` 或真机重拍）与 `04-app-privacy.md` 隐私问卷，并确认 ICP App 备案号（如上架中国大陆区）。

## App Store Connect 字段速查

| 字段 | 值 |
|---|---|
| 名称 | ChiffonMai |
| 副标题 | 舞萌 DX 曲库与成绩工具箱 |
| 版本 | 3.1.0（构建 61） |
| 类别 | 工具，次要：音乐 |
| 价格 | 免费 |
| 地区 | 所有地区 |
| 年龄分级 | 13+ |
| 隐私政策 | https://chiffonmai.cloud/privacy |
| 技术支持 | https://chiffonmai.cloud/ |
| 营销 URL | https://chiffonmai.cloud/ |
| 版权 | © 2026 ChiffonOwO |
| 需要登录 | 是 |
| 演示账号 | 见 `06-recording-and-demo.md` |
