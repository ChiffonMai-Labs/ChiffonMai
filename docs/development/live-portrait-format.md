# 动态立绘动画包格式规范（`chiffon-motion/1`）

本文档定义 ChiffonMai 纯自研 Flutter 动态立绘播放器使用的开放、轻量动画包格式 `chiffon-motion/1`，代码与格式设计均独立编写，兼容 MPL-2.0。

## 1. 目录与 `.zip` 打包结构

一个立绘动画包可作为目录存储或打包为 `.zip` 文件（支持平铺或单层子目录包裹）：

```text
<pack-id>/
├── portrait.json         # 必填：层级、初始变换与动画关键帧清单
├── preview.webp          # 可选：静态预览缩略图（.webp / .png / .jpg）
└── layers/               # 分层贴图目录（也支持放在根目录相对路径）
    ├── <hash-or-name>.webp
    └── ...
```

安全限制（客户端导入与远端下载共用）：

- 单包条目数不超过 `300` 个；
- 解压总大小不超过 `64 MB`；
- 禁止绝对路径、盘符前缀或 `..` 路径穿越；
- 仅允许 `portrait.json` 及 `.webp` / `.png` / `.jpg` / `.jpeg` 文件。

## 2. `portrait.json` 字段说明

```json
{
  "schema": "chiffon-motion/1",
  "id": "demo-ribbon-badge",
  "displayName": "示例动态徽章",
  "canvas": {
    "left": -180,
    "top": -180,
    "width": 360,
    "height": 360
  },
  "defaultClip": "idle",
  "nodes": [
    {
      "id": 0,
      "parent": -1,
      "name": "root",
      "x": 0,
      "y": 0,
      "rotDeg": 0,
      "sx": 1,
      "sy": 1,
      "w": 0,
      "h": 0,
      "px": 0.5,
      "py": 0.5,
      "visible": true,
      "opacity": 1,
      "r": 1,
      "g": 1,
      "b": 1,
      "blend": "normal",
      "keepAspect": false,
      "image": null,
      "variants": [],
      "variantIndex": 0
    }
  ],
  "clips": [
    {
      "name": "idle",
      "duration": 2.4,
      "loop": true,
      "tracks": [
        {
          "nodeId": 0,
          "prop": "y",
          "mode": "linear",
          "times": [0.0, 1.2, 2.4],
          "values": [0.0, -8.0, 0.0]
        }
      ]
    }
  ]
}
```

### 坐标约定

`chiffon-motion/1` 直接使用 Flutter 2D Canvas 坐标系：

- 原点 `(0, 0)` 位于画布中心（由 `canvas.left / top / width / height` 定义可视区域，播放器据此等比居中适配）；
- X 轴向右为正，Y 轴**向下**为正；
- `rotDeg` 为顺时针角度（度）；
- `px` / `py` 为节点相对锚点（`0..1`，`(0.5, 0.5)` 为中心，`(0, 0)` 为左上角）；
- `blend` 取值 `normal`（`BlendMode.srcOver`）或 `add`（`BlendMode.plus`）。

### 轨道属性（`prop`）与插值（`mode`）

| `prop` | 含义 | 推荐 `mode` |
| --- | --- | --- |
| `x` / `y` | 相对父节点的局部位置 | `linear` |
| `rotDeg` | 顺时针旋转角度（度） | `linear` |
| `sx` / `sy` | X / Y 缩放倍率 | `linear` |
| `w` / `h` | 节点绘制宽高 | `linear` |
| `opacity` | 不透明度（`0..1`） | `linear` |
| `r` / `g` / `b` | RGB 染色乘数（`0..1`） | `linear` |
| `visible` | 显隐（`0` 隐藏，非 `0` 显示） | `step` |
| `variantIndex` | `variants` 贴图数组下标 | `step` |

## 3. 远端按需目录清单（`catalog.json`）

```json
{
  "schema": "chiffon-motion-catalog/1",
  "packs": [
    {
      "id": "char-01",
      "displayName": "角色 01",
      "version": "1",
      "archiveUrl": "packs/char-01.zip",
      "previewUrl": "previews/char-01.webp",
      "sizeBytes": 1234567
    }
  ]
}
```

- `archiveUrl` 和 `previewUrl` 支持相对路径（相对于 `catalog.json` 所在地址解析）或完整的 `https://` 地址。
- 客户端仅接受 `https://` 下载地址。

## 4. 离线转换脚本

仓库 [tool/convert_unity_portrait.py](../../tool/convert_unity_portrait.py) 仅依赖 **MIT** 协议的 `UnityPy` 和 **HPND** 协议的 `Pillow`（见 [tool/requirements-portrait.txt](../../tool/requirements-portrait.txt)）：

```powershell
python -m pip install -r tool/requirements-portrait.txt
python tool/convert_unity_portrait.py <AssetBundle目录> --out <输出目录> --fps 30 --quality 90 --pack-zip
```

可选参数：

- `--fps`：动画采样率（默认 `30`，范围 `15`～`60`）；
- `--quality`：有损 WebP 质量（默认 `90`）；
- `--lossless`：使用无损 WebP 输出（体积更大但边缘无损）；
- `--pack-zip`：同时生成可直接导入 App 的 `.zip` 动画包与 `catalog.json`；
- `--catalog-base-url`：为 `catalog.json` 中的 `archiveUrl` / `previewUrl` 添加 HTTPS 基础前缀。

## 5. 合规提醒

- `chiffon-motion/1` 格式、播放器与离线转换脚本完全独立实现，不依赖任何 AGPL 代码；
- 若使用第三方游戏的原始美术或音频素材，其版权仍归原权利方所有：**严禁将解包素材提交到公开 Git 仓库**，请仅在本地测试或合法授权范围内使用。
