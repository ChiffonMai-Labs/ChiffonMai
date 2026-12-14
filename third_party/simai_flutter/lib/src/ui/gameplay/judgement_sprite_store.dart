import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import '../../gameplay/gameplay_models.dart';
import 'judgement_display.dart';

/// 官机判定表示贴图异步加载与 GPU 纹理缓存（单实例绑定 `SimaiGame` 生命周期）。
class SimaiJudgementSpriteStore {
  SimaiJudgementSpriteStore({this.onSpritesUpdated});

  static const String _assetPrefix = 'packages/simai_flutter/assets/judgements/';

  final VoidCallback? onSpritesUpdated;
  final Map<String, ui.Image> _sprites = <String, ui.Image>{};
  final Map<String, Future<ui.Image?>> _loading = <String, Future<ui.Image?>>{};
  final Set<String> _missing = <String>{};

  bool _disposed = false;
  int _generation = 0;

  ui.Image? operator [](String relativePath) =>
      _disposed ? null : _sprites[relativePath];

  bool get hasLoadedTapSprites {
    if (_disposed || _sprites.isEmpty) return false;
    for (final key in _sprites.keys) {
      if (key.startsWith('tap/')) return true;
    }
    return false;
  }

  /// 按当前判定表示模式与谱面滑条形状预加载所有可达判定贴图，缺省旧路径不重复 IO。
  Future<void> ensureLoadedFor(
    SimaiJudgementDisplayMode mode, {
    bool hasStraightSlide = false,
    bool hasCircleSlide = false,
    bool hasFanSlide = false,
  }) async {
    if (_disposed) return;
    final required = SimaiJudgementSpriteSpec.requiredAssetsFor(
      mode,
      hasStraightSlide: hasStraightSlide,
      hasCircleSlide: hasCircleSlide,
      hasFanSlide: hasFanSlide,
    );
    final pending = <Future<ui.Image?>>[];
    for (final path in required) {
      if (_sprites.containsKey(path) || _missing.contains(path)) continue;
      pending.add(_loadOne(path));
    }
    if (pending.isEmpty) return;
    await Future.wait(pending);
  }

  /// 渲染热路径遇到尚未解码的贴图时触发非阻塞异步加载。
  void requestSprite(String relativePath) {
    if (_disposed ||
        _sprites.containsKey(relativePath) ||
        _missing.contains(relativePath) ||
        _loading.containsKey(relativePath)) {
      return;
    }
    unawaited(
      _loadOne(relativePath).then((image) {
        if (image != null && !_disposed) {
          onSpritesUpdated?.call();
        }
      }),
    );
  }

  Future<ui.Image?> _loadOne(String relativePath) {
    final inFlight = _loading[relativePath];
    if (inFlight != null) return inFlight;

    final int generation = _generation;
    final future = _decodeAsset(relativePath).then((image) {
      _loading.remove(relativePath);
      if (_disposed || generation != _generation) {
        image?.dispose();
        return null;
      }
      if (image != null) {
        _sprites[relativePath]?.dispose();
        _sprites[relativePath] = image;
      } else {
        _missing.add(relativePath);
      }
      return image;
    });
    _loading[relativePath] = future;
    return future;
  }

  Future<ui.Image?> _decodeAsset(String relativePath) async {
    ui.Codec? codec;
    try {
      final data = await rootBundle.load('$_assetPrefix$relativePath');
      if (_disposed) return null;
      codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final frame = await codec.getNextFrame();
      if (_disposed) {
        frame.image.dispose();
        return null;
      }
      return frame.image;
    } catch (_) {
      return null;
    } finally {
      codec?.dispose();
    }
  }

  /// 关闭判定表示时释放 GPU 纹理（允许之后再次开启并重新加载）。
  void clear() {
    _generation++;
    _loading.clear();
    for (final image in _sprites.values) {
      image.dispose();
    }
    _sprites.clear();
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    clear();
    _missing.clear();
  }
}
