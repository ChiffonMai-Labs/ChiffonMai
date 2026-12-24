# ChiffonMai 导入导出

系统打开收藏夹文件还涉及 [Android 的 intent 投递与去重](android.md)（§6.2）。

沿用[项目约定](../../AGENTS.md)的原章节编号。验证范围遵循主文件 §9。

## 2. 导出：一切走 ExportPathUtil

**不要自己拼 `getApplicationDocumentsDirectory()` 或 `getExternalStorageDirectory()` 当导出路径**——那些在 Android 上是 `Android/data/<包名>/files` 私有沙箱，用户用文件管理器根本找不到。

统一入口：`lib/utils/ExportPathUtil.dart`

```dart
final file = await ExportPathUtil.writeExportFile(
  fileName: '$name.adx',
  bytes: zipData,
  subDir: '谱面',                    // '谱面' / '收藏夹'
  onFallback: (p) => _fallbackPath = p,   // 公开目录不可写时会被回调，务必在 UI 上提示
);
```

落盘位置：`/storage/emulated/0/Download/ChiffonMai/<subDir>/`

约定细节：

- **可写性必须用探针文件实测**，不能只判断目录是否存在——Android 11+ 分区存储下「目录存在」和「可写」是两回事。
- 写完后调 `MediaScanner.loadMedia`，否则部分文件管理器要等重启才看得到。
- 公开目录不可写时退化为应用文档目录，并**通过 `onFallback` 在弹窗里橙色告警**，不能静默把文件丢进沙箱。
- iOS 侧依赖 `ios/Runner/Info.plist` 里的 `UIFileSharingEnabled` + `LSSupportsOpeningDocumentsInPlace`，**不要删**，删了导出就等于进沙箱。
- 极端情况下**不要**把 `getExternalStorageDirectory()` 当公开目录用（它在 Android 上是私有路径），否则会吞掉给用户的告警。

---

## 3. AstroDX `.adx` 打包结构

`.adx` **本质就是改了后缀的 zip**（依据 [AstroDX Wiki](https://wiki.astrodx.com/cn/install/android)）。AstroDX 扫描压缩包内容，找到含 `maidata.txt` 的谱面文件夹后自动安装。

**两种导出格式的压缩包结构不同，不要合并：**

```
<曲名>.zip                    ← 通用谱面包：素材平铺在根目录
├── maidata.txt
├── bg.jpg
├── track.mp3
└── pv.mp4                    ← 可选：曲目存在且下载成功时附带

<曲名>.adx                    ← AstroDX：必须套一层以曲名命名的文件夹
└── <曲名>/
    ├── maidata.txt
    ├── bg.jpg
    ├── track.mp3
    └── pv.mp4                ← 可选：曲目存在且下载成功时附带
```

**写入 maidata 必须用 `utf8.encode`，不能用 `codeUnits`。** `codeUnits` 返回 UTF-16 码元，日文/中文曲名会被写成乱码字节，导出到别的工具里全是问号。

iOS 的 ZIP 和 ADX 均不获取或附带 PV，导出面板不显示此开关。其他平台的导出面板提供「附带 PV 视频 (`pv.mp4`)」开关（默认开启，关闭时不下载也不打包 `pv.mp4`），并通过后台 Isolate + `ZipFileEncoder` 流式写入以降低大视频内存峰值。实现见 `lib/page/ChartPlay/SongMaidataPage.dart` 的 `_exportAstroDx()` / `_exportToZip()`。

---

## 4. 收藏夹交换格式

`lib/service/Favorite/FavoriteTransferService.dart`

- JSON，自描述带版本：`format = "chiffonmai.favorites"`，`formatVersion = 1`
- `lib/utils/ExportSettings.dart` 固定导出后缀为 `.cmf`。
- App 内手动导入使用 `FileType.any`，按内容校验，兼容历史自定义后缀。
- Android 系统「打开方式」只关联 URI 路径以 `.cmf` 结尾的文件。清单中的路径条件必须同时声明 `scheme` 和 `host` 才会生效，禁止添加通用分享过滤器。文件管理器隐藏 URI 后缀时，使用 App 内手动导入。
- 导入支持「合并」（同名收藏夹合并、`uniqueKey` 去重）与「覆盖」两种模式
- 旧版 `.txt` 导出不含 `songId`，**无法还原**，检测到纯文本要给出明确提示而不是静默失败
