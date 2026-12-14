/**
 * 曲绘路径工具类
 *
 * 负责构建曲绘（封面图）的本地 assets 路径、网络 URL，以及带多级 fallback 的 Widget。
 *
 * 本地路径构建规则（基于歌曲 ID 位数）：
 *   - <5 位：直接使用 `assets/cover/{songId}.webp`
 *   - 5 位：剔除第一个 '1' 及其后面连续的 '0'，直到遇到第一个非 '0' 数字
 *           例: 11312 → 1312, 10125 → 125, 10025 → 25
 *   - 6 位：剔除前两位及其后面连续的 '0'，直到遇到第一个非 '0' 数字
 *           例: 121634 → 1634, 110234 → 234, 100034 → 34
 *
 * 本地资源缺失时，曲绘组件依次尝试水鱼、AWMC、旧曲绘索引和默认图。
 */
import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import '../api/ApiUrls.dart';
import '../service/Media/AwmcCoverService.dart';
import '../service/Media/DxRatingCoverService.dart';
import '../widgets/DxRatingCoverImage.dart';
import '../widgets/ImageLoadingIndicator.dart';

class CoverUtil {
  // ===========================================================================
  // 基础路径构建
  // ===========================================================================

  /// 构建曲绘 assets 路径（最基础方法，**不做 id 剔除**）
  /// [coverId] 曲绘 ID，为 null 时使用 '0'
  ///
  /// ⚠️ 这个方法是给「拼候选路径 / 探测资源」用的，**不要拿来直接显示**：
  /// 5、6 位 songId 的资源名是剔除后的 id（11312 → `1312.webp`、121634 → `1634.webp`），
  /// 直读原始 id 必然失败。显示请用 [buildCoverWidget] / [buildCoverWidgetWithContext]
  /// （多级 fallback），要真实存在的本地路径用 [getLocalCoverPath]。
  /// 曲绘识别页的「匹配曲绘 / Top10 缩略图」就是因为直读这个路径而显示空白。
  static String buildCoverPath(String? coverId) =>
      'assets/cover/${coverId ?? '0'}.webp';

  // ===========================================================================
  // 内部辅助
  // ===========================================================================

  /// 剔除字符串开头连续的 '0'（零正则分配）。
  static String _stripLeadingZeros(String value) {
    var i = 0;
    while (i < value.length && value.codeUnitAt(i) == 0x30) {
      i++;
    }
    return i == 0 ? value : value.substring(i);
  }

  /// 剔除开头的第一个 '1' 及其后面连续的 '0'，直到遇到第一个非 '0' 数字。
  /// 若剔除后为空串则返回 '0'。
  ///
  /// 例: 11312→1312, 10125→125, 10025→25, 10000→0
  static String _stripLeadingOneAndZeros(String id) {
    if (id.isEmpty) return id;
    String result = id;
    // 剔除第一个 '1'
    if (result[0] == '1') {
      result = result.substring(1);
    }
    // 剔除后面连续的 '0'
    result = _stripLeadingZeros(result);
    return result.isEmpty ? '0' : result;
  }

  /// 剔除前两位及其后面连续的 '0'，直到遇到第一个非 '0' 数字。
  /// 若剔除后为空串则返回 '0'。
  ///
  /// 用于 6 位数 ID 处理。例: 121634→1634, 110234→234, 100000→0
  static String _stripFirstTwoAndLeadingZeros(String id) {
    if (id.length < 2) return id;
    final result = _stripLeadingZeros(id.substring(2));
    return result.isEmpty ? '0' : result;
  }

  /// 历史 FiNALE 多版本宴会场（Garakuta Doll Play）借用了相邻编号，
  /// 不能直接按末四位推导曲绘 ID，需显式映射回原曲 227。
  static const Map<String, String> _utageCoverIdOverrides = {
    '10022801': '227',
    '10022901': '227',
    '10023101': '227',
    '10023201': '227',
  };

  /// 按项目规则提取基础曲绘 ID（兼容 5 位 DX、6 位宴会场及 7~8 位静态宴会场 ID）。
  static String _extractBaseCoverId(String songId) {
    final trimmed = songId.trim();
    final override = _utageCoverIdOverrides[trimmed];
    if (override != null) return override;
    if (trimmed.length == 5) {
      return _stripLeadingOneAndZeros(trimmed);
    }
    if (trimmed.length == 6) {
      return _stripFirstTwoAndLeadingZeros(trimmed);
    }
    if (trimmed.length >= 7 && !isSupplementedSongId(trimmed)) {
      return _stripFirstTwoAndLeadingZeros(trimmed.substring(0, 6));
    }
    return trimmed;
  }

  // ===========================================================================
  // 本地曲绘路径（多级 fallback）
  // ===========================================================================

  /// 本地曲绘路径（主路径）
  ///
  /// 规则：
  /// - <5 位：直接使用 songId
  /// - 5 位：剔除第一个 '1' 及后面连续的 '0'
  /// - 6 位：剔除前两位及后面连续的 '0'
  /// - 7~8 位非增量 ID：按前 6 位执行 6 位规则（或命中显式覆盖映射）
  static String getLocalCoverPath(String songId) {
    return buildCoverPath(_extractBaseCoverId(songId));
  }

  /// 本地曲绘路径（备用路径1）
  ///
  /// - 6 位及以上非增量 ID：回退到 5 位规则（剔除第一个 '1' 及后面连续的 '0'）
  /// - 其他位数：与 [getLocalCoverPath] 相同
  static String getLocalCoverPathRetry1(String songId) {
    final trimmed = songId.trim();
    final override = _utageCoverIdOverrides[trimmed];
    if (override != null) return buildCoverPath(override);
    final effective =
        trimmed.length >= 7 && !isSupplementedSongId(trimmed)
            ? trimmed.substring(0, 6)
            : trimmed;
    if (effective.length == 6) {
      // 方法2: 先剔除第一个 '1'，再应用 5 位规则
      final afterRemoveOne =
          effective[0] == '1' ? effective.substring(1) : effective;
      return buildCoverPath(_stripLeadingOneAndZeros(afterRemoveOne));
    }
    return getLocalCoverPath(trimmed);
  }

  /// 本地曲绘路径（备用路径2）
  ///
  /// - 6 位及以上非增量 ID：从右往左找第一个 '0'，保留其右侧内容（兼容宴会场谱面）
  /// - 其他位数：与 [getLocalCoverPath] 相同
  static String getLocalCoverPathRetry2(String songId) {
    final trimmed = songId.trim();
    final override = _utageCoverIdOverrides[trimmed];
    if (override != null) return buildCoverPath(override);
    final effective =
        trimmed.length >= 7 && !isSupplementedSongId(trimmed)
            ? trimmed.substring(0, 6)
            : trimmed;
    if (effective.length == 6) {
      for (int i = effective.length - 1; i >= 0; i--) {
        if (effective[i] == '0') {
          return buildCoverPath(effective.substring(i + 1));
        }
      }
    }
    return buildCoverPath(trimmed);
  }

  /// 从 songId 中提取曲绘 ID
  ///
  /// 规则：
  /// - <5 位：直接返回 songId
  /// - 5 位：剔除第一个 '1' 及后面连续的 '0'（如 11312→1312, 10125→125, 10025→25）
  /// - 6 位（宴会场）：剔除前两位及后面连续的 '0'（如 121634→1634, 100018→18, 110234→234）
  /// - 7~8 位（静态宴会场）：按前 6 位执行 6 位规则（或命中显式覆盖映射）
  ///
  /// 当返回 '0' 时表示无法映射到有效 cover id。
  static String extractCoverId(String songId) {
    return _extractBaseCoverId(songId);
  }

  // ===========================================================================
  // 网络曲绘 URL
  // ===========================================================================

  /// 构建网络曲绘 URL（所有本地加载均失败时的最终 fallback）
  ///
  /// 规则：
  /// - 6 位及 7~8 位非增量 ID：剔除前两位及后面连续的 '0'（或命中显式覆盖映射）
  /// - 不足 5 位：前面补 '0' 至 5 位
  /// - 目标 URL：https://www.diving-fish.com/covers/{coverId}.png
  static String getNetworkCoverUrl(String songId) {
    String coverId = songId.trim();
    final override = _utageCoverIdOverrides[coverId];
    if (override != null) {
      coverId = override;
    } else if (coverId.length == 6) {
      // 6 位数：剔除前两位及后面连续的 '0'
      coverId = _stripFirstTwoAndLeadingZeros(coverId);
    } else if (coverId.length >= 7 && !isSupplementedSongId(coverId)) {
      // 7~8 位静态宴会场 ID：先截取前 6 位再剔除前两位及后续前导 '0'
      coverId = _stripFirstTwoAndLeadingZeros(coverId.substring(0, 6));
    }
    // 不足 5 位：前面补 0 至 5 位
    if (coverId.length < 5) {
      coverId = coverId.padLeft(5, '0');
    }

    return 'https://www.diving-fish.com/covers/$coverId.png';
  }

  // ===========================================================================
  // 曲绘资源解析（供 ImageProvider / 视频导出等需要真实可加载资源处使用）
  // ===========================================================================

  /// 服务端从 arcade-songs 增量补入的合成 ID（常规 80001..89999、宴会场 800001..899999）。
  ///
  /// 这批 ID 不存在于随包 assets 与水鱼静态曲绘中，必须跳过本地剔除路径
  /// （否则 `800001` 会按 6 位规则误命中 `assets/cover/1.webp`）。
  static bool isSupplementedSongId(String songId) {
    final n = int.tryParse(songId.trim());
    if (n == null) return false;
    return (n >= 80001 && n <= 89999) || (n >= 800001 && n <= 899999);
  }

  /// 优先加载本地曲绘，单一 ImageProvider 的网络候选取 AWMC、旧曲绘索引或水鱼。
  /// 索引只读随包或已有文件，避免在谱面播放器初始化时下载目录。
  static Future<ImageProvider> resolveCoverProvider(String songId) async {
    if (isSupplementedSongId(songId)) {
      return CachedNetworkImageProvider(
        ApiUrls.arcadeCoverUrl(songId.trim()),
        cacheManager: dxRatingCoverCacheManager,
      );
    }
    final localCandidates = <String>[
      buildCoverPath(songId),
      getLocalCoverPath(songId),
      getLocalCoverPathRetry1(songId),
      getLocalCoverPathRetry2(songId),
    ];
    for (final path in localCandidates) {
      try {
        await rootBundle.load(path);
        return AssetImage(path);
      } catch (_) {
        // 本地资源不存在，继续尝试下一条候选路径
      }
    }
    final awmc = AwmcCoverService.instance;
    await awmc.ensureLoaded(allowNetwork: false);
    final legacy = DxRatingCoverService.instance;
    await legacy.ensureLoaded(allowNetwork: false);
    final coverUrl = awmc.coverUrlFor(songId) ?? legacy.coverUrlFor(songId);
    if (coverUrl != null) {
      return CachedNetworkImageProvider(
        coverUrl,
        cacheManager: dxRatingCoverCacheManager,
      );
    }
    return NetworkImage(getNetworkCoverUrl(songId));
  }

  // ===========================================================================
  // 曲绘 Widget（带多级 fallback）
  // ===========================================================================

  /// 已随包曲绘资源集合：加载完毕后可 O(1) 同步判断哪条本地路径命中，
  /// 避免每次被 Sliver 重建时先经历异步解码失败的空白帧再切到下一级兜底。
  static Set<String>? _bundledCovers;
  static Future<void>? _bundledCoversLoad;

  /// 预热随包曲绘资源清单，避免首次列表滚动时经历多级异常兜底。
  static Future<void> prewarmBundledCovers() => _ensureBundledCoversLoaded();

  static Future<void> _ensureBundledCoversLoaded() {
    if (_bundledCovers != null) return Future.value();
    return _bundledCoversLoad ??= () async {
      try {
        final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        _bundledCovers = manifest
            .listAssets()
            .where((path) => path.startsWith('assets/cover/'))
            .toSet();
      } catch (_) {
        _bundledCoversLoad = null;
      }
    }();
  }

  /// 多级 fallback 链（两个公开方法共用一份，别再各抄一份嵌套 errorBuilder）。
  ///
  /// 顺序：主路径（已剔除前缀）→ 备用1 → 备用2 → 原始路径 → 水鱼 → AWMC → 旧曲绘索引 → 默认曲绘。
  static Widget _buildFallbackChain(String songId, double size) {
    // 原图 256×256。按导出用的 3 倍清晰度解码，小曲绘的列表省下大半解码量，
    // 导出图和高分屏也不会变糊；放大显示时仍用原图。
    final target = size.isFinite ? (size * 3).ceil() : 256;
    final int? cacheWidth = target > 0 && target < 256 ? target : null;
    if (isSupplementedSongId(songId)) {
      return DxRatingCoverImage(
        songId: songId,
        cacheWidth: cacheWidth,
      );
    }
    final candidates = <String>{
      getLocalCoverPath(songId),
      getLocalCoverPathRetry1(songId),
      getLocalCoverPathRetry2(songId),
      buildCoverPath(songId),
    }.toList(growable: false);

    final bundled = _bundledCovers;
    if (bundled != null) {
      String? matchedPath;
      for (final path in candidates) {
        if (bundled.contains(path)) {
          matchedPath = path;
          break;
        }
      }
      if (matchedPath == null) {
        return _buildNetworkFallback(songId, cacheWidth);
      }
      return Image.asset(
        matchedPath,
        fit: BoxFit.cover,
        cacheWidth: cacheWidth,
        gaplessPlayback: true,
        errorBuilder: (context, error, stackTrace) =>
            _buildNetworkFallback(songId, cacheWidth),
      );
    }

    unawaited(_ensureBundledCoversLoaded());
    return _buildAssetFallbackChain(candidates, 0, songId, cacheWidth);
  }

  static Widget _buildAssetFallbackChain(
    List<String> candidates,
    int index,
    String songId,
    int? cacheWidth,
  ) {
    if (index >= candidates.length) {
      return _buildNetworkFallback(songId, cacheWidth);
    }
    return Image.asset(
      candidates[index],
      fit: BoxFit.cover,
      cacheWidth: cacheWidth,
      gaplessPlayback: true,
      errorBuilder: (context, error, stackTrace) =>
          _buildAssetFallbackChain(candidates, index + 1, songId, cacheWidth),
    );
  }

  static Widget _buildNetworkFallback(String songId, int? cacheWidth) {
    final url = getNetworkCoverUrl(songId);
    return CachedNetworkImage(
      key: ValueKey(url),
      imageUrl: url,
      cacheManager: dxRatingCoverCacheManager,
      memCacheWidth: cacheWidth,
      fit: BoxFit.cover,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (context, _) => const ImageLoadingIndicator(),
      errorWidget: (context, _, __) {
        // AWMC 曲绘和旧缓存的网络兜底。
        return DxRatingCoverImage(
          songId: songId,
          cacheWidth: cacheWidth,
        );
      },
    );
  }

  /// 构建曲绘 Widget
  ///
  /// 加载顺序：
  /// 1. 原始 songId 路径
  /// 2. 本地主路径
  /// 3. 本地备用路径1
  /// 4. 本地备用路径2
  /// 5. 网络加载（diving-fish）
  /// 6. AWMC 和旧索引（带磁盘缓存）
  /// 7. 默认曲绘 0.webp
  static Widget buildCoverWidget(String songId, double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: Colors.white),
      child: _buildFallbackChain(songId, size),
    );
  }

  /// 构建曲绘 Widget（带 BuildContext）
  ///
  /// 加载顺序与 [buildCoverWidget] 相同。
  static Widget buildCoverWidgetWithContext(
      BuildContext context, String songId, double size) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: Colors.white),
      child: _buildFallbackChain(songId, size),
    );
  }

  /// 构建曲绘 Widget（带 BuildContext + 圆角矩形）
  static Widget buildCoverWidgetWithContextRRect(
      BuildContext context, String songId, double size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: buildCoverWidgetWithContext(context, songId, size),
    );
  }
}
