import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../service/Collection/SubMonitorPresetStore.dart';
import '../service/System/AppFontService.dart';
import '../utils/AppTheme.dart';
import '../utils/CoverUtil.dart';
import 'LxnsAssetImage.dart';

/// Optional in-memory byte overrides for offline rendering or custom local tests.
class SubMonitorImageOverrides {
  const SubMonitorImageOverrides({
    this.frameBytes,
    this.plateBytes,
    this.iconBytes,
    this.jacketBytes,
    this.charaBytes = const {},
  });

  final Uint8List? frameBytes;
  final Uint8List? plateBytes;
  final Uint8List? iconBytes;
  final Uint8List? jacketBytes;
  final Map<int, Uint8List> charaBytes;
}

/// Decodes and caches official sub-monitor chrome & dynamic collectible images
/// into [ui.Image]s so [CustomPainter] renders 1080x452 frames cleanly.
class SubMonitorAssetCache {
  SubMonitorAssetCache._();
  static final SubMonitorAssetCache instance = SubMonitorAssetCache._();

  static String memCacheKey(String slot, Uint8List bytes) =>
      'mem:$slot:${bytes.length}:${identityHashCode(bytes)}';

  final Map<String, ui.Image> _cache = {};
  final Map<String, Future<ui.Image?>> _inFlight = {};
  int _revision = 0;
  Future<void>? _warmFuture;

  int get revision => _revision;

  ui.Image? getSync(String key) => _cache[key];

  Future<ui.Image?> loadAsset(String assetPath) {
    final existing = _cache[assetPath];
    if (existing != null) return Future<ui.Image?>.value(existing);
    return _inFlight.putIfAbsent(assetPath, () async {
      try {
        final data = await rootBundle.load(assetPath);
        final img = await _decodeBytes(data.buffer.asUint8List());
        if (img != null) {
          _cache[assetPath] = img;
          _revision++;
        }
        return img;
      } catch (e) {
        debugPrint('SubMonitor asset load failed ($assetPath): $e');
        return null;
      } finally {
        _inFlight.remove(assetPath);
      }
    });
  }

  Future<ui.Image?> loadProvider(String cacheKey, ImageProvider provider) {
    final existing = _cache[cacheKey];
    if (existing != null) return Future<ui.Image?>.value(existing);
    return _inFlight.putIfAbsent(cacheKey, () async {
      final completer = Completer<ui.Image?>();
      final stream = provider.resolve(ImageConfiguration.empty);
      late ImageStreamListener listener;
      listener = ImageStreamListener(
        (info, _) {
          stream.removeListener(listener);
          _cache[cacheKey] = info.image;
          _revision++;
          if (!completer.isCompleted) completer.complete(info.image);
        },
        onError: (err, _) {
          stream.removeListener(listener);
          debugPrint('SubMonitor image load failed ($cacheKey): $err');
          if (!completer.isCompleted) completer.complete(null);
        },
      );
      stream.addListener(listener);
      try {
        return await completer.future.timeout(
          const Duration(seconds: 15),
          onTimeout: () {
            stream.removeListener(listener);
            return null;
          },
        );
      } finally {
        _inFlight.remove(cacheKey);
      }
    });
  }

  Future<ui.Image?> loadMemory(String cacheKey, Uint8List bytes) {
    final existing = _cache[cacheKey];
    if (existing != null) return Future<ui.Image?>.value(existing);
    return _inFlight.putIfAbsent(cacheKey, () async {
      final img = await _decodeBytes(bytes);
      if (img != null) {
        _cache[cacheKey] = img;
        _revision++;
      }
      _inFlight.remove(cacheKey);
      return img;
    });
  }

  /// Preloads frequently switched UI chrome (all 24 Dani, 26 Class, 12 Rating
  /// frames + digits + stars, 5 Title plates, Circle ranks, MBase/JacketBase, etc.)
  /// so interactive switching renders with zero delay.
  Future<void> warmCommonChrome() {
    return _warmFuture ??= () async {
      final assets = <String>{
        'assets/submonitor/Sub_01.webp',
        'assets/submonitor/UI_CMN_SubBG_Game.webp',
        'assets/submonitor/UI_CMN_SubBG_Game_Prism.webp',
        'assets/submonitor/UI_FST_SubBG_Game.webp',
        'assets/submonitor/NameBackground.png',
        'assets/submonitor/On.png',
        'assets/submonitor/UI_CMN_Num_26p.png',
        'assets/submonitor/UI_CMN_CircleRank_Base.png',
        for (var i = 1; i <= 12; i++)
          'assets/ratingbg/UI_CMN_DXRating_${i.toString().padLeft(2, '0')}.webp',
        for (var i = 1; i <= 4; i++)
          'assets/ratingbg/UI_CMN_DXRating_Star_${i.toString().padLeft(2, '0')}.webp',
        for (var d = 0; d <= 9; d++) 'assets/ratingnum/UI_NUM_Drating_$d.png',
        for (final t in SubMonitorTrophyColor.values) t.assetPath,
        for (var i = 0; i <= 25; i++)
          'assets/submonitor/UI_CMN_Class_S_${i.toString().padLeft(2, '0')}.webp',
        for (var i = 0; i <= 23; i++)
          'assets/submonitor/UI_CMN_DaniPlate_${i.toString().padLeft(2, '0')}.webp',
        for (var i = 1; i <= 9; i++)
          'assets/submonitor/UI_CMN_CircleRank_${i.toString().padLeft(2, '0')}.png',
        for (final diff in SubMonitorChartDifficulty.values) ...[
          diff.mBaseAsset,
          diff.jacketBaseAsset,
        ],
        'assets/submonitor/UI_UPE_Track_03.png',
        'assets/submonitor/UI_UPE_Infoicon_DeluxeMode.png',
        'assets/submonitor/UI_UPE_Infoicon_StandardMode.png',
        'assets/submonitor/UI_TST_Infoicon_Utage.png',
        'assets/submonitor/UI_TST_Infoicon_Utage_2P.png',
        'assets/submonitor/UI_TST_Infoicon_Utage_2P_CN.png',
        'assets/submonitor/UI_UPE_Infoicon_DeluxeMode_CN.png',
        'assets/submonitor/UI_UPE_Infoicon_StandardMode_CN.png',
        'assets/submonitor/UI_UPE_Track_03_CN.png',
        'assets/submonitor/UI_CMN_Long_base_big.png',
        'assets/submonitor/UI_CMN_Long_text_big.png',
        'assets/submonitor/UI_UPE_Box_01.png',
        'assets/submonitor/UI_UPE_Box_02.png',
        'assets/submonitor/UI_UPE_Text_01.png',
        'assets/submonitor/UI_UPE_Text_01_CN.png',
        'assets/submonitor/UI_UPE_Text_02.png',
        'assets/submonitor/UI_UPE_Text_02_CN.png',
        'assets/submonitor/UI_UPE_SyncIcon_1st_CN.png',
        'assets/submonitor/UI_UPE_SyncIcon_2nd_CN.png',
        'assets/submonitor/UI_UPE_SyncIcon_3rd_CN.png',
        'assets/submonitor/UI_UPE_SyncIcon_4th_CN.png',
        for (var d = 0; d <= 9; d++) ...[
          'assets/submonitor/UI_NUM_Count_0001111_Base02_$d.png',
          'assets/submonitor/UI_NUM_Count_0001111_Upper_$d.png',
        ],
      };
      await Future.wait([for (final path in assets) loadAsset(path)]);
    }();
  }

  static Future<ui.Image?> _decodeBytes(Uint8List bytes) async {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, completer.complete);
    return completer.future;
  }

  /// Collects all asset paths required to render [config].
  static Set<String> requiredChromeAssets(SubMonitorConfig config) {
    final safeRating = config.rating.clamp(0, 99999);
    final ratingBgIdx = _ratingBgIndex(safeRating).toString().padLeft(2, '0');
    final starIdx = _ratingStarIndex(safeRating);
    final paths = <String>{
      config.defaultBg.assetPath,
      'assets/submonitor/NameBackground.png',
      'assets/submonitor/UI_CMN_Num_26p.png',
      'assets/ratingbg/UI_CMN_DXRating_$ratingBgIdx.webp',
      if (starIdx != null)
        'assets/ratingbg/UI_CMN_DXRating_Star_${starIdx.toString().padLeft(2, '0')}.webp',
      for (final ch in safeRating.toString().split(''))
        'assets/ratingnum/UI_NUM_Drating_$ch.png',
      'assets/submonitor/UI_CMN_Class_S_${config.classRank.clamp(0, 25).toString().padLeft(2, '0')}.webp',
      'assets/submonitor/UI_CMN_DaniPlate_${config.daniRank.clamp(0, 23).toString().padLeft(2, '0')}.webp',
      config.trophyColor.assetPath,
    };

    if (config.showCircle) {
      paths.add('assets/submonitor/UI_CMN_CircleRank_Base.png');
      paths.add(
        'assets/submonitor/UI_CMN_CircleRank_${config.circleRank.clamp(1, 9).toString().padLeft(2, '0')}.png',
      );
    }
    if (config.showArcadeHud) {
      paths.add('assets/submonitor/On.png');
    }

    if (config.mode == SubMonitorDisplayMode.travel) {
      paths.addAll(const [
        'assets/submonitor/UI_CMN_Leader_RBase_Mask.png',
        'assets/submonitor/UI_CMN_Chara_RBase_Mask.png',
        'assets/submonitor/UI_UPE_MBase_Lv.png',
        'assets/submonitor/UI_CMN_Chara_RebornStar.png',
        'assets/submonitor/UI_CMN_Chara_Star.png',
        'assets/submonitor/UI_CMN_Chara_Star_Big.png',
        'assets/submonitor/UI_CMN_Chara_Star_Small.png',
        'assets/submonitor/UI_CMN_Chara_star_big_MAX.png',
        'assets/submonitor/UI_CMN_Chara_star_small_MAX.png',
        'assets/submonitor/UI_CMN_Chara_Star_Big_Gauge01.png',
        'assets/submonitor/UI_CMN_Chara_Star_Big_Gauge02.png',
      ]);
      for (var i = 0; i < config.travelSlots.length && i < 5; i++) {
        final s = config.travelSlots[i].materialSuffix;
        if (i == 0) {
          paths.add('assets/submonitor/UI_CMN_Chara_LFrame_$s.png');
        } else {
          paths.add('assets/submonitor/UI_CMN_Chara_RBase_$s.png');
          paths.add('assets/submonitor/UI_CMN_Chara_RFrame_$s.png');
        }
        paths.add('assets/submonitor/UI_CMN_Chara_Star_$s.png');
        paths.add('assets/submonitor/UI_CMN_Chara_Star_S_$s.png');
      }
    } else if (config.mode == SubMonitorDisplayMode.music) {
      final m = config.music;
      final isCn = config.uiLanguage == SubMonitorUiLanguage.cn;
      final effectiveDiff = m.chartType == SubMonitorChartType.utage
          ? SubMonitorChartDifficulty.utage
          : m.difficulty;
      final p = effectiveDiff.assetPrefix;
      final color = _achievementColorName(m.achievement);
      paths.addAll([
        isCn
            ? 'assets/submonitor/UI_UPE_Track_03_CN.png'
            : 'assets/submonitor/UI_UPE_Track_03.png',
        effectiveDiff.mBaseAsset,
        effectiveDiff.jacketBaseAsset,
        if (m.chartType == SubMonitorChartType.utage) ...[
          'assets/submonitor/UI_TST_Infoicon_Utage.png',
          if (m.isUtageBuddy)
            isCn
                ? 'assets/submonitor/UI_TST_Infoicon_Utage_2P_CN.png'
                : 'assets/submonitor/UI_TST_Infoicon_Utage_2P.png',
        ] else
          m.chartType == SubMonitorChartType.deluxe
              ? (isCn
                  ? 'assets/submonitor/UI_UPE_Infoicon_DeluxeMode_CN.png'
                  : 'assets/submonitor/UI_UPE_Infoicon_DeluxeMode.png')
              : (isCn
                  ? 'assets/submonitor/UI_UPE_Infoicon_StandardMode_CN.png'
                  : 'assets/submonitor/UI_UPE_Infoicon_StandardMode.png'),
        if (!isCn) 'assets/submonitor/UI_CMN_MusicLevel_${p}_14.png',
        'assets/submonitor/UI_UPE_Box_01.png',
        'assets/submonitor/UI_UPE_Box_02.png',
        isCn
            ? 'assets/submonitor/UI_UPE_Text_01_CN.png'
            : 'assets/submonitor/UI_UPE_Text_01.png',
        'assets/submonitor/UI_RSL_Score_Per_$color.png',
        'assets/submonitor/UI_NUM_Score_0001111_${color}_13.png',
      ]);
      if (m.isLong) {
        paths.addAll(const [
          'assets/submonitor/UI_CMN_Long_base_big.png',
          'assets/submonitor/UI_CMN_Long_text_big.png',
        ]);
      }
      final parsedLv = _parseLevelTokens(m.levelLabel, effectiveDiff);
      for (final d in parsedLv.digits) {
        paths.add('assets/submonitor/UI_CMN_MusicLevel_${p}_$d.png');
      }
      if (parsedLv.hasPlus) {
        paths.add('assets/submonitor/UI_CMN_MusicLevel_${p}_10.png');
      }
      if (parsedLv.hasQuestion) {
        paths.add('assets/submonitor/UI_CMN_MusicLevel_UTG_Question.png');
      }
      final digits = _achievementDigitSet(m.achievement);
      for (final d in digits) {
        paths.add('assets/submonitor/UI_NUM_Score_0001111_${color}_$d.png');
      }
      if (m.isMultiPlay) {
        paths.add(
          isCn
              ? 'assets/submonitor/UI_UPE_Text_02_CN.png'
              : 'assets/submonitor/UI_UPE_Text_02.png',
        );
        if (isCn) {
          final rankKey = switch (m.syncRank.clamp(1, 4)) {
            1 => '1st',
            2 => '2nd',
            3 => '3rd',
            _ => '4th',
          };
          paths.add('assets/submonitor/UI_UPE_SyncIcon_${rankKey}_CN.png');
        }
        for (final ch in m.maxSync.clamp(0, 9999).toString().split('')) {
          paths.add('assets/submonitor/UI_NUM_Count_0001111_Base02_$ch.png');
          paths.add('assets/submonitor/UI_NUM_Count_0001111_Upper_$ch.png');
        }
      }
    }

    return paths;
  }

  /// Preloads all assets and overrides for [config] (useful for headless test renders).
  Future<void> preloadAll(
    SubMonitorConfig config, {
    SubMonitorImageOverrides? overrides,
  }) async {
    final futures = <Future<ui.Image?>>[
      for (final path in requiredChromeAssets(config)) loadAsset(path),
    ];

    if (overrides?.frameBytes != null) {
      final bytes = overrides!.frameBytes!;
      futures.add(
        loadMemory(memCacheKey('frame:${config.frameId}', bytes), bytes),
      );
    } else if (config.frameId > 0) {
      futures.add(loadProvider(
        'frame:${config.frameId}',
        _lxnsProvider(lxnsFrameUrl(config.frameId)),
      ));
    }

    if (overrides?.plateBytes != null) {
      final bytes = overrides!.plateBytes!;
      futures.add(
        loadMemory(memCacheKey('plate:${config.plateId}', bytes), bytes),
      );
    } else if (config.plateId > 0) {
      futures.add(loadProvider(
        'plate:${config.plateId}',
        _lxnsProvider(lxnsPlateUrl(config.plateId)),
      ));
    }

    if (overrides?.iconBytes != null) {
      final bytes = overrides!.iconBytes!;
      futures.add(
        loadMemory(memCacheKey('icon:${config.iconId}', bytes), bytes),
      );
    } else if (config.iconId > 0) {
      futures.add(loadProvider(
        'icon:${config.iconId}',
        _lxnsProvider(lxnsIconUrl(config.iconId)),
      ));
    }

    if (config.mode == SubMonitorDisplayMode.travel) {
      for (var i = 0; i < config.travelSlots.length && i < 5; i++) {
        final slot = config.travelSlots[i];
        final ov = overrides?.charaBytes[i] ??
            (slot.characterId > 0 ? overrides?.charaBytes[slot.characterId] : null);
        if (ov != null) {
          futures.add(loadMemory(memCacheKey('chara:$i', ov), ov));
        } else if (slot.characterId > 0) {
          futures.add(loadProvider(
            'chara:${slot.characterId}',
            _lxnsProvider(travelBuddyImageUrl(slot.characterId)),
          ));
        }
      }
    } else if (config.mode == SubMonitorDisplayMode.music) {
      if (overrides?.jacketBytes != null) {
        final bytes = overrides!.jacketBytes!;
        futures.add(
          loadMemory(
            memCacheKey('jacket:${config.music.songId}', bytes),
            bytes,
          ),
        );
      } else if (config.music.songId != null &&
          config.music.songId!.isNotEmpty) {
        final sid = config.music.songId!;
        futures.add(
          CoverUtil.resolveCoverProvider(sid).then(
            (provider) => loadProvider('jacket:$sid', provider),
          ),
        );
      }
    }

    await Future.wait(futures);
  }
}

class SubMonitorPreviewCanvas extends StatefulWidget {
  const SubMonitorPreviewCanvas({
    super.key,
    required this.config,
    this.showOcclusionGuide = false,
    this.overrides,
    this.borderRadius,
    this.fontFamily,
    this.maruFontFamily,
  });

  static const double canvasWidth = 1080.0;
  static const double canvasHeight = 452.0;
  static const double aspectRatio = canvasWidth / canvasHeight;

  final SubMonitorConfig config;
  final bool showOcclusionGuide;
  final SubMonitorImageOverrides? overrides;
  final BorderRadius? borderRadius;
  final String? fontFamily;
  final String? maruFontFamily;

  @override
  State<SubMonitorPreviewCanvas> createState() =>
      _SubMonitorPreviewCanvasState();
}

class _SubMonitorPreviewCanvasState extends State<SubMonitorPreviewCanvas> {
  int _loadGeneration = 0;
  bool _loadingRemote = false;

  // Keep last decoded user images so swapping items transitions without blank flash.
  ui.Image? _lastFrame;
  ui.Image? _lastPlate;
  ui.Image? _lastIcon;
  ui.Image? _lastJacket;
  final Map<int, ui.Image> _lastCharaById = {};

  @override
  void initState() {
    super.initState();
    unawaited(_syncImages());
  }

  @override
  void didUpdateWidget(covariant SubMonitorPreviewCanvas oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config != widget.config ||
        oldWidget.overrides != widget.overrides) {
      unawaited(_syncImages());
    }
  }

  Future<void> _syncImages() async {
    final gen = ++_loadGeneration;
    final cache = SubMonitorAssetCache.instance;
    final cfg = widget.config;
    final ov = widget.overrides;

    // Kick off missing chrome assets immediately.
    final chromeFutures = <Future<ui.Image?>>[
      for (final p in SubMonitorAssetCache.requiredChromeAssets(cfg))
        if (cache.getSync(p) == null) cache.loadAsset(p),
    ];

    var hasPendingRemote = false;
    final remoteFutures = <Future<void>>[];

    void queueDynamic(
      String cacheKey,
      ImageProvider? Function()? providerBuilder,
      Uint8List? memBytes,
      void Function(ui.Image?) onLoaded,
    ) {
      if (memBytes != null) {
        final memKey = SubMonitorAssetCache.memCacheKey(cacheKey, memBytes);
        final sync = cache.getSync(memKey);
        if (sync != null) {
          onLoaded(sync);
        } else {
          hasPendingRemote = true;
          remoteFutures.add(cache.loadMemory(memKey, memBytes).then(onLoaded));
        }
        return;
      }
      final provider = providerBuilder?.call();
      if (provider == null) {
        onLoaded(null);
        return;
      }
      final sync = cache.getSync(cacheKey);
      if (sync != null) {
        onLoaded(sync);
      } else {
        hasPendingRemote = true;
        remoteFutures.add(cache.loadProvider(cacheKey, provider).then(onLoaded));
      }
    }

    if (cfg.frameId > 0 || ov?.frameBytes != null) {
      final fid = cfg.frameId;
      queueDynamic(
        'frame:$fid',
        (ov?.frameBytes == null && fid > 0)
            ? () => _lxnsProvider(lxnsFrameUrl(fid))
            : null,
        ov?.frameBytes,
        (img) {
          if (img != null && mounted && gen == _loadGeneration) {
            _lastFrame = img;
          }
        },
      );
    } else {
      _lastFrame = null;
    }

    if (cfg.plateId > 0 || ov?.plateBytes != null) {
      final pid = cfg.plateId;
      queueDynamic(
        'plate:$pid',
        (ov?.plateBytes == null && pid > 0)
            ? () => _lxnsProvider(lxnsPlateUrl(pid))
            : null,
        ov?.plateBytes,
        (img) {
          if (img != null && mounted && gen == _loadGeneration) {
            _lastPlate = img;
          }
        },
      );
    } else {
      _lastPlate = null;
    }

    if (cfg.iconId > 0 || ov?.iconBytes != null) {
      final iid = cfg.iconId;
      queueDynamic(
        'icon:$iid',
        (ov?.iconBytes == null && iid > 0)
            ? () => _lxnsProvider(lxnsIconUrl(iid))
            : null,
        ov?.iconBytes,
        (img) {
          if (img != null && mounted && gen == _loadGeneration) {
            _lastIcon = img;
          }
        },
      );
    } else {
      _lastIcon = null;
    }

    if (cfg.mode == SubMonitorDisplayMode.travel) {
      for (var i = 0; i < cfg.travelSlots.length && i < 5; i++) {
        final cid = cfg.travelSlots[i].characterId;
        final mem = ov?.charaBytes[i] ?? (cid > 0 ? ov?.charaBytes[cid] : null);
        if (cid > 0 || mem != null) {
          queueDynamic(
            mem != null ? 'chara:$i' : 'chara:$cid',
            (mem == null && cid > 0)
                ? () => _lxnsProvider(travelBuddyImageUrl(cid))
                : null,
            mem,
            (img) {
              if (img != null && mounted && gen == _loadGeneration) {
                _lastCharaById[i] = img;
              }
            },
          );
        } else {
          _lastCharaById.remove(i);
        }
      }
    }

    if (cfg.mode == SubMonitorDisplayMode.music) {
      final sid = cfg.music.songId;
      if ((sid != null && sid.isNotEmpty) || ov?.jacketBytes != null) {
        if (ov?.jacketBytes != null) {
          queueDynamic(
            'jacket:$sid',
            null,
            ov!.jacketBytes,
            (img) {
              if (img != null && mounted && gen == _loadGeneration) {
                _lastJacket = img;
              }
            },
          );
        } else if (sid != null && sid.isNotEmpty) {
          final sync = cache.getSync('jacket:$sid');
          if (sync != null) {
            _lastJacket = sync;
          } else {
            hasPendingRemote = true;
            remoteFutures.add(
              CoverUtil.resolveCoverProvider(sid).then((provider) {
                return cache.loadProvider('jacket:$sid', provider).then((img) {
                  if (img != null && mounted && gen == _loadGeneration) {
                    _lastJacket = img;
                  }
                });
              }),
            );
          }
        }
      } else {
        _lastJacket = null;
      }
    }

    if (hasPendingRemote && mounted && !_loadingRemote) {
      setState(() => _loadingRemote = true);
    }

    if (chromeFutures.isNotEmpty) {
      await Future.wait(chromeFutures);
      if (mounted && gen == _loadGeneration) {
        setState(() {});
      }
    }

    if (remoteFutures.isNotEmpty) {
      await Future.wait(remoteFutures);
      if (mounted && gen == _loadGeneration) {
        setState(() => _loadingRemote = false);
      }
    } else if (mounted && _loadingRemote) {
      setState(() => _loadingRemote = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cache = SubMonitorAssetCache.instance;
    final cfg = widget.config;
    final ov = widget.overrides;

    ui.Image? resolveOverrideOrCached(
      Uint8List? bytes,
      String cacheKey,
      ui.Image? fallback,
    ) {
      if (bytes != null) {
        final memKey = SubMonitorAssetCache.memCacheKey(cacheKey, bytes);
        return cache.getSync(memKey) ?? fallback;
      }
      return cache.getSync(cacheKey) ?? fallback;
    }

    final frameImg = (cfg.frameId > 0 || ov?.frameBytes != null)
        ? resolveOverrideOrCached(
            ov?.frameBytes,
            'frame:${cfg.frameId}',
            _lastFrame,
          )
        : null;
    final plateImg = (cfg.plateId > 0 || ov?.plateBytes != null)
        ? resolveOverrideOrCached(
            ov?.plateBytes,
            'plate:${cfg.plateId}',
            _lastPlate,
          )
        : null;
    final iconImg = (cfg.iconId > 0 || ov?.iconBytes != null)
        ? resolveOverrideOrCached(
            ov?.iconBytes,
            'icon:${cfg.iconId}',
            _lastIcon,
          )
        : null;
    final jacketImg = ((cfg.music.songId != null && cfg.music.songId!.isNotEmpty) ||
            ov?.jacketBytes != null)
        ? resolveOverrideOrCached(
            ov?.jacketBytes,
            'jacket:${cfg.music.songId}',
            _lastJacket,
          )
        : null;

    final charaImgs = <int, ui.Image?>{};
    for (var i = 0; i < cfg.travelSlots.length && i < 5; i++) {
      final cid = cfg.travelSlots[i].characterId;
      final mem = ov?.charaBytes[i] ?? (cid > 0 ? ov?.charaBytes[cid] : null);
      if (mem != null) {
        final memKey = SubMonitorAssetCache.memCacheKey('chara:$i', mem);
        charaImgs[i] = cache.getSync(memKey) ?? _lastCharaById[i];
      } else if (cid > 0) {
        charaImgs[i] = cache.getSync('chara:$cid') ?? _lastCharaById[i];
      }
    }

    Widget canvasWidget = AspectRatio(
      aspectRatio: SubMonitorPreviewCanvas.aspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: SubMonitorPreviewCanvas.canvasWidth,
              height: SubMonitorPreviewCanvas.canvasHeight,
              child: CustomPaint(
                size: const Size(
                  SubMonitorPreviewCanvas.canvasWidth,
                  SubMonitorPreviewCanvas.canvasHeight,
                ),
                painter: _SubMonitorPainter(
                  config: cfg,
                  showOcclusionGuide: widget.showOcclusionGuide,
                  fontFamily: widget.fontFamily,
                  maruFontFamily: widget.maruFontFamily,
                  chrome: cache._cache,
                  cacheRevision: cache.revision,
                  frameImage: frameImg,
                  plateImage: plateImg,
                  iconImage: iconImg,
                  jacketImage: jacketImg,
                  charaImages: charaImgs,
                ),
              ),
            ),
          ),
          if (_loadingRemote)
            const Positioned(
              right: 8,
              bottom: 8,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0x99000000),
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: Padding(
                  padding: EdgeInsets.all(5),
                  child: SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (widget.borderRadius != null) {
      canvasWidget = ClipRRect(
        borderRadius: widget.borderRadius!,
        child: canvasWidget,
      );
    }
    return canvasWidget;
  }
}

class _SubMonitorPainter extends CustomPainter {
  const _SubMonitorPainter({
    required this.config,
    required this.showOcclusionGuide,
    required this.fontFamily,
    required this.maruFontFamily,
    required this.chrome,
    required this.cacheRevision,
    required this.frameImage,
    required this.plateImage,
    required this.iconImage,
    required this.jacketImage,
    required this.charaImages,
  });

  final SubMonitorConfig config;
  final bool showOcclusionGuide;
  final String? fontFamily;
  final String? maruFontFamily;
  final Map<String, ui.Image> chrome;
  final int cacheRevision;
  final ui.Image? frameImage;
  final ui.Image? plateImage;
  final ui.Image? iconImage;
  final ui.Image? jacketImage;
  final Map<int, ui.Image?> charaImages;

  static const double _canvasW = SubMonitorPreviewCanvas.canvasWidth;
  static const double _canvasH = SubMonitorPreviewCanvas.canvasHeight;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(const Rect.fromLTWH(0, 0, _canvasW, _canvasH));

    // Base neutral arcade backdrop in case background image is still decoding.
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _canvasW, _canvasH),
      Paint()..color = const Color(0xFF1A2B4A),
    );

    // 1. Background Frame (or Official Default SubBG).
    final bgImg = frameImage ?? chrome[config.defaultBg.assetPath];
    if (bgImg != null) {
      _drawImageBoxFit(
        canvas,
        bgImg,
        const Rect.fromLTWH(0, 0, _canvasW, _canvasH),
        BoxFit.cover,
      );
    }

    // 2. Top-Left User Plate & Identity HUD (always visible across all 3 modes).
    _drawUserPlateHud(canvas);

    // 3. Top-Right Arcade HUD (Online icon + CREDIT(S) + Version).
    if (config.showArcadeHud) {
      _drawArcadeHud(canvas);
    }

    // 4. Mode-specific overlays.
    switch (config.mode) {
      case SubMonitorDisplayMode.pure:
        break;
      case SubMonitorDisplayMode.travel:
        _drawTravelMode(canvas);
        break;
      case SubMonitorDisplayMode.music:
        _drawMusicMode(canvas);
        break;
    }

    // 5. Optional occlusion/fit-check wireframe guide.
    if (showOcclusionGuide) {
      _drawOcclusionGuide(canvas);
    }

    canvas.restore();
  }

  void _drawUserPlateHud(Canvas canvas) {
    // 姓名框底板 (30, 27, 720, 116)，未装备时绘制机台默认浅青圆角底板
    const plateRect = Rect.fromLTWH(30, 27, 720, 116);
    if (plateImage != null) {
      _drawImageBoxFit(canvas, plateImage!, plateRect, BoxFit.fill);
    } else {
      final plateRRect = RRect.fromRectAndRadius(
        plateRect,
        const Radius.circular(8),
      );
      canvas.drawRRect(
        plateRRect.shift(const Offset(0, 2)),
        Paint()..color = const Color(0x28002855),
      );
      canvas.drawRRect(
        plateRRect,
        Paint()..color = const Color(0xFFD0F5FE),
      );
      canvas.drawRRect(
        plateRRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..color = Colors.white,
      );
    }

    // DX Rating badge (142, 31), matching ColorUtil.buildRatingBadge geometry
    final safeRating = config.rating.clamp(0, 99999);
    final ratingBgIdx = _ratingBgIndex(safeRating).toString().padLeft(2, '0');
    final ratingImg = chrome['assets/ratingbg/UI_CMN_DXRating_$ratingBgIdx.webp'];
    const ratingLeft = 142.0;
    const ratingTop = 31.0;
    const ratingH = 36.0;
    const ratingW = ratingH * (664.0 / 128.0);
    const ratingScale = ratingH / 128.0;
    if (ratingImg != null) {
      canvas.drawImageRect(
        ratingImg,
        Rect.fromLTWH(
          0,
          0,
          ratingImg.width.toDouble(),
          ratingImg.height.toDouble(),
        ),
        const Rect.fromLTWH(ratingLeft, ratingTop, ratingW, ratingH),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // 14000+ star ribbon
    final starIdx = _ratingStarIndex(safeRating);
    if (starIdx != null) {
      final starImg = chrome[
          'assets/ratingbg/UI_CMN_DXRating_Star_${starIdx.toString().padLeft(2, '0')}.webp'];
      if (starImg != null) {
        canvas.drawImageRect(
          starImg,
          Rect.fromLTWH(
            0,
            0,
            starImg.width.toDouble(),
            starImg.height.toDouble(),
          ),
          const Rect.fromLTWH(
            ratingLeft + ratingW - ratingH * 0.55,
            ratingTop,
            ratingH * 0.6,
            ratingH,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }

    // DX Rating 5-cell digit layout (matching ColorUtil.buildRatingBadge)
    const digitBoxLeft = ratingLeft + 308.0 * ratingScale;
    const digitBoxW = (576.0 - 308.0) * ratingScale;
    const digitBoxTop = ratingTop + 21.0 * ratingScale;
    const digitBoxH = (106.0 - 21.0) * ratingScale;
    const digitCellW = digitBoxW / 5;
    final ratingDigits = safeRating.toString().padLeft(5, ' ');
    for (var i = 0; i < 5; i++) {
      final ch = ratingDigits[i];
      if (ch == ' ') continue;
      final digitImg = chrome['assets/ratingnum/UI_NUM_Drating_$ch.png'];
      if (digitImg != null) {
        _drawImageBoxFit(
          canvas,
          digitImg,
          Rect.fromLTWH(
            digitBoxLeft + i * digitCellW,
            digitBoxTop + ratingH * 0.02,
            digitCellW,
            digitBoxH,
          ),
          BoxFit.contain,
        );
      }
    }

    // Class badge
    final classRank = config.classRank.clamp(0, 25);
    // 高阶徽章的原始左缘会覆盖 Rating 星章。只在星章可见时收窄，
    // 固定右边界和垂直中心，保留贴图比例。
    var classGeom = _classGeom[classRank]!;
    final ribbonRight = ratingLeft + ratingW + ratingH * 0.05;
    if (starIdx != null && classGeom.left < ribbonRight + 2) {
      final width = classGeom.right - ribbonRight - 2;
      classGeom = Rect.fromCenter(
        center: Offset(classGeom.right - width / 2, classGeom.center.dy),
        width: width,
        height: classGeom.height * width / classGeom.width,
      );
    }
    final classImg = chrome[
        'assets/submonitor/UI_CMN_Class_S_${classRank.toString().padLeft(2, '0')}.webp'];
    if (classImg != null) {
      canvas.drawImageRect(
        classImg,
        Rect.fromLTWH(
          0,
          0,
          classImg.width.toDouble(),
          classImg.height.toDouble(),
        ),
        classGeom,
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // Name background (145, 70)
    final nameBg = chrome['assets/submonitor/NameBackground.png'];
    if (nameBg != null) {
      canvas.drawImageRect(
        nameBg,
        Rect.fromLTWH(0, 0, nameBg.width.toDouble(), nameBg.height.toDouble()),
        Rect.fromLTWH(
          145,
          70,
          nameBg.width.toDouble(),
          nameBg.height.toDouble(),
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // Player Name (fullwidth converted, black text, SEGA_MaruGothicDB, optically centered in white bar y=70..111)
    final fullName = _toFullWidth(config.playerName);
    final nameRunes = fullName.runes.length;
    var nameFontSize = nameRunes <= 5
        ? 29.0
        : nameRunes == 6
            ? 25.0
            : nameRunes == 7
                ? 22.5
                : 20.0;
    if (nameRunes > 8) {
      nameFontSize = math.max(12.0, 20.0 * (8 / nameRunes));
    }
    final namePainter = TextPainter(
      text: TextSpan(
        text: fullName,
        style: _maruTextStyle(
          color: const Color(0xFF141414),
          fontSize: nameFontSize,
          fontWeight: FontWeight.w700,
          height: 1.05,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 168);
    final nameBaseline = namePainter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    namePainter.paint(
      canvas,
      Offset(151, 90.5 - (nameBaseline - 0.42 * nameFontSize)),
    );

    // Course / Dani plate (resized to 89x41 at exact table coordinate)
    final daniRank = config.daniRank.clamp(0, 23);
    final daniImg = chrome[
        'assets/submonitor/UI_CMN_DaniPlate_${daniRank.toString().padLeft(2, '0')}.webp'];
    if (daniImg != null) {
      final pos = _daniPosition(daniRank);
      canvas.drawImageRect(
        daniImg,
        Rect.fromLTWH(0, 0, daniImg.width.toDouble(), daniImg.height.toDouble()),
        Rect.fromLTWH(pos.dx, pos.dy, 89, 41),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // Trophy plate (142, 109), matching TrophyTitleBadge layout
    const tx = 142.0;
    const ty = 109.0;
    const tw = 272.0;
    const tScale = tw / 276.0;
    const th = 36.0 * tScale;
    final trophyImg = chrome[config.trophyColor.assetPath];
    if (trophyImg != null) {
      canvas.drawImageRect(
        trophyImg,
        Rect.fromLTWH(
          0,
          0,
          trophyImg.width.toDouble(),
          trophyImg.height.toDouble(),
        ),
        const Rect.fromLTWH(tx, ty, tw, th),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // Trophy text matching TrophyTitleBadge (SEGA_MaruGothicDB, visually centered in pill y=4..30 -> 17.0*tScale)
    final trophyText = config.trophyText.trim();
    if (trophyText.isNotEmpty) {
      const shadowDelta = 0.8 * tScale;
      const shadows = [
        Shadow(offset: Offset(-shadowDelta, -shadowDelta), color: Colors.black),
        Shadow(offset: Offset(shadowDelta, -shadowDelta), color: Colors.black),
        Shadow(offset: Offset(-shadowDelta, shadowDelta), color: Colors.black),
        Shadow(offset: Offset(shadowDelta, shadowDelta), color: Colors.black),
        Shadow(offset: Offset(0, -shadowDelta), color: Colors.black),
        Shadow(offset: Offset(0, shadowDelta), color: Colors.black),
        Shadow(offset: Offset(-shadowDelta, 0), color: Colors.black),
        Shadow(offset: Offset(shadowDelta, 0), color: Colors.black),
      ];
      const trophyFontSize = 14.0 * tScale;
      final tp = TextPainter(
        text: TextSpan(
          text: trophyText,
          style: _maruTextStyle(
            color: Colors.white,
            fontSize: trophyFontSize,
            fontWeight: FontWeight.w700,
            height: 1.2,
            shadows: shadows,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: tw - 24.0 * tScale);
      final trophyBaseline = tp.computeDistanceToActualBaseline(
        TextBaseline.alphabetic,
      );
      tp.paint(
        canvas,
        Offset(
          tx + (tw - tp.width) / 2,
          ty + 17.0 * tScale - (trophyBaseline - 0.42 * trophyFontSize),
        ),
      );
    }

    // 头像 (39, 35, 100, 100)，覆盖姓名框左侧边缘；未装备时绘制机台默认蓝底游客剪影
    const iconRect = Rect.fromLTWH(39, 35, 100, 100);
    if (iconImage != null) {
      _drawImageBoxFit(canvas, iconImage!, iconRect, BoxFit.cover);
    } else if (config.iconId == 0) {
      final iconRRect = RRect.fromRectAndRadius(
        iconRect,
        const Radius.circular(6),
      );
      canvas.save();
      canvas.clipRRect(iconRRect);
      canvas.drawRect(
        iconRect,
        Paint()..color = const Color(0xFF2CB5F6),
      );
      final silhouettePaint = Paint()..color = const Color(0xFF1A84E6);
      canvas.drawCircle(
        Offset(iconRect.center.dx, iconRect.top + 38),
        22,
        silhouettePaint,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(iconRect.center.dx, iconRect.bottom + 4),
          width: 78,
          height: 76,
        ),
        silhouettePaint,
      );
      canvas.restore();
    }

    // Optional Circle Rank Banner below nameplate
    if (config.showCircle) {
      final base = chrome['assets/submonitor/UI_CMN_CircleRank_Base.png'];
      if (base != null) {
        canvas.drawImageRect(
          base,
          Rect.fromLTWH(0, 0, base.width.toDouble(), base.height.toDouble()),
          Rect.fromLTWH(140, 139, base.width.toDouble(), base.height.toDouble()),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      final cr = config.circleRank.clamp(1, 9).toString().padLeft(2, '0');
      final rankImg = chrome['assets/submonitor/UI_CMN_CircleRank_$cr.png'];
      if (rankImg != null) {
        const dstW = 230.0;
        final dstH = dstW * rankImg.height / rankImg.width;
        canvas.drawImageRect(
          rankImg,
          Rect.fromLTWH(
            0,
            0,
            rankImg.width.toDouble(),
            rankImg.height.toDouble(),
          ),
          Rect.fromCenter(
            center: const Offset(300, 151),
            width: dstW,
            height: dstH,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      if (config.circleName.trim().isNotEmpty) {
        final cp = TextPainter(
          text: TextSpan(
            text: config.circleName.trim(),
            style: _maruTextStyle(
              color: const Color(0xFF0432BB),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
          ellipsis: '…',
        )..layout(maxWidth: 165);
        cp.paint(canvas, Offset(300 - cp.width / 2, 151 - cp.height / 2));
      }
    }
  }

  void _drawArcadeHud(Canvas canvas) {
    final onImg = chrome['assets/submonitor/On.png'];
    if (onImg != null) {
      canvas.drawImageRect(
        onImg,
        Rect.fromLTWH(0, 0, onImg.width.toDouble(), onImg.height.toDouble()),
        Rect.fromLTWH(1018, 26, onImg.width.toDouble(), onImg.height.toDouble()),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    final isCn = config.uiLanguage == SubMonitorUiLanguage.cn;
    _drawOutlinedText(
      canvas,
      isCn ? '可用点数  ${config.credits}' : 'CREDIT(S) ${config.credits}',
      rightTop: isCn ? const Offset(960, 33) : const Offset(1002, 33),
      fontSize: 21,
      fillColor: Colors.white,
      strokeColor: Colors.black,
      strokeWidth: 3.0,
      fontWeight: FontWeight.w800,
      useMaruFont: true,
    );

    if (config.versionLabel.trim().isNotEmpty) {
      _drawOutlinedText(
        canvas,
        config.versionLabel.trim(),
        rightTop: const Offset(1056, 70),
        fontSize: 16.5,
        fillColor: Colors.white,
        strokeColor: Colors.black,
        strokeWidth: 2.6,
        fontWeight: FontWeight.w700,
        useMaruFont: true,
      );
    }
  }

  void _drawTravelMode(Canvas canvas) {
    // Draw Member 4 -> 3 -> 2 -> 1, then Leader on top so overlapping silhouettes read cleanly
    const memberPositions = [
      Offset(189, 177),
      Offset(328, 177),
      Offset(466, 177),
      Offset(604, 177),
    ];

    for (var i = 4; i >= 1; i--) {
      if (i < config.travelSlots.length) {
        _drawTravelMember(
          canvas,
          memberPositions[i - 1],
          config.travelSlots[i],
          charaImages[i],
        );
      }
    }
    if (config.travelSlots.isNotEmpty) {
      _drawTravelLeader(
        canvas,
        const Offset(-50, 145),
        config.travelSlots[0],
        charaImages[0],
      );
    }
  }

  void _drawTravelLeader(
    Canvas canvas,
    Offset origin,
    SubMonitorTravelSlot slot,
    ui.Image? portrait,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    final suffix = slot.materialSuffix;
    final p = slot.effectivePower;
    final mask = chrome['assets/submonitor/UI_CMN_Leader_RBase_Mask.png'];

    // Portrait masked with UI_CMN_Leader_RBase_Mask at (0, 2.4, 307.2, 307.2)
    const charaRect = Rect.fromLTWH(0, 2.4, 307.2, 307.2);
    if (mask != null) {
      canvas.saveLayer(charaRect, Paint());
      if (portrait != null) {
        _drawImageBoxFit(canvas, portrait, charaRect, BoxFit.cover);
      } else {
        canvas.drawRect(
          charaRect,
          Paint()..color = const Color(0x55223355),
        );
      }
      canvas.drawImageRect(
        mask,
        Rect.fromLTWH(0, 0, mask.width.toDouble(), mask.height.toDouble()),
        charaRect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..filterQuality = FilterQuality.high,
      );
      canvas.restore();
    } else if (portrait != null) {
      _drawImageBoxFit(canvas, portrait, charaRect, BoxFit.cover);
    }

    // LFrame
    _drawChromeRect(
      canvas,
      'assets/submonitor/UI_CMN_Chara_LFrame_$suffix.png',
      const Rect.fromLTWH(83.6, 222.0, 144.0, 64.0),
    );

    // LV badge
    _drawChromeRect(
      canvas,
      'assets/submonitor/UI_UPE_MBase_Lv.png',
      const Rect.fromLTWH(98.3, 234.4, 36.0, 19.2),
    );

    // LV Number Strip inside (135.1, 231.25, 84.0, 25.5)
    _drawFittedNum26pInBox(
      canvas,
      slot.clampedLevel.toString(),
      const Rect.fromLTWH(135.1, 231.25, 84.0, 25.5),
      spacing: -10,
    );

    // Reborn emblem + number
    if (slot.clampedReborn > 0) {
      _drawChromeRect(
        canvas,
        'assets/submonitor/UI_CMN_Chara_RebornStar.png',
        const Rect.fromLTWH(51.4, 214.8, 50.4, 50.4),
      );
      _drawOutlinedText(
        canvas,
        slot.clampedReborn.toString(),
        center: const Offset(64.45 + 25.2 / 2, 231.0 + 18.0 / 2),
        fontSize: 15,
        maxWidth: 25,
        fillColor: const Color(0xFFC99AD4),
        strokeColor: Colors.white,
        strokeWidth: 2.6,
        fontWeight: FontWeight.w900,
      );
    }

    // Awakening stars
    final gaugeProg = _starGaugeProgress(p);
    final isMax = p >= 9999;
    final bigStarPath = isMax
        ? 'assets/submonitor/UI_CMN_Chara_star_big_MAX.png'
        : 'assets/submonitor/UI_CMN_Chara_Star.png';
    final smallStarPath = isMax
        ? 'assets/submonitor/UI_CMN_Chara_star_small_MAX.png'
        : 'assets/submonitor/UI_CMN_Chara_Star.png';

    // 05 big star
    _drawBigStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(134.48, 257.88, 42.24, 42.24),
      iconSize: 34.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_$suffix.png',
      starPath: bigStarPath,
      lit: p >= 999,
      gaugeProgress: gaugeProg,
    );

    // 04, 03, 02, 01 small/mid stars
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(197.96, 258.36, 21.28, 21.28),
      iconSize: 15.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 299,
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(91.96, 258.36, 21.28, 21.28),
      iconSize: 15.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 9,
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(174.68, 261.08, 25.84, 25.84),
      iconSize: 20.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 99,
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(110.68, 261.08, 25.84, 25.84),
      iconSize: 20.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 49,
    );

    canvas.restore();
  }

  void _drawTravelMember(
    Canvas canvas,
    Offset origin,
    SubMonitorTravelSlot slot,
    ui.Image? portrait,
  ) {
    canvas.save();
    canvas.translate(origin.dx, origin.dy);

    final suffix = slot.materialSuffix;
    final p = slot.effectivePower;

    // 1. RBase
    const baseRect = Rect.fromLTWH(18, 2, 148, 264);
    _drawChromeRect(
      canvas,
      'assets/submonitor/UI_CMN_Chara_RBase_$suffix.png',
      baseRect,
    );

    // 2. Portrait masked strictly with UI_CMN_Chara_RBase_Mask placed at (18, 2, 148, 264)
    final mask = chrome['assets/submonitor/UI_CMN_Chara_RBase_Mask.png'];
    const charaRect = Rect.fromLTWH(-8.096, 42.859, 200.192, 200.192);
    if (mask != null) {
      canvas.saveLayer(baseRect, Paint());
      if (portrait != null) {
        _drawImageBoxFit(canvas, portrait, charaRect, BoxFit.cover);
      } else {
        canvas.drawRect(
          baseRect,
          Paint()..color = const Color(0x441B2D4F),
        );
      }
      canvas.drawImageRect(
        mask,
        Rect.fromLTWH(0, 0, mask.width.toDouble(), mask.height.toDouble()),
        baseRect,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..filterQuality = FilterQuality.high,
      );
      canvas.restore();
    } else if (portrait != null) {
      _drawImageBoxFit(canvas, portrait, charaRect, BoxFit.cover);
    }

    // 3. RFrame
    _drawChromeRect(
      canvas,
      'assets/submonitor/UI_CMN_Chara_RFrame_$suffix.png',
      const Rect.fromLTWH(24, 8, 136, 252),
    );

    // 4. LV badge + number
    _drawChromeRect(
      canvas,
      'assets/submonitor/UI_UPE_MBase_Lv.png',
      const Rect.fromLTWH(42, 17.4, 36, 19.2),
    );
    _drawFittedNum26pInBox(
      canvas,
      slot.clampedLevel.toString(),
      const Rect.fromLTWH(67.5, 11.25, 84.0, 25.5),
      spacing: -10,
    );

    // 5. Reborn badge
    if (slot.clampedReborn > 0) {
      _drawChromeRect(
        canvas,
        'assets/submonitor/UI_CMN_Chara_RebornStar.png',
        const Rect.fromLTWH(20.6, 34.3, 40.0, 40.0),
      );
      _drawOutlinedText(
        canvas,
        slot.clampedReborn.toString(),
        center: const Offset(28.35 + 27.5 / 2, 48.05 + 12.5 / 2),
        fontSize: 12.5,
        maxWidth: 27,
        fillColor: const Color(0xFFC99AD4),
        strokeColor: Colors.white,
        strokeWidth: 2.2,
        fontWeight: FontWeight.w900,
      );
    }

    // 6. Stars
    final gaugeProg = _starGaugeProgress(p);
    final isMax = p >= 9999;
    final bigStarPath = isMax
        ? 'assets/submonitor/UI_CMN_Chara_star_big_MAX.png'
        : 'assets/submonitor/UI_CMN_Chara_Star_Big.png';
    final smallStarPath = isMax
        ? 'assets/submonitor/UI_CMN_Chara_star_small_MAX.png'
        : 'assets/submonitor/UI_CMN_Chara_Star_Small.png';

    _drawBigStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(68.9, 222.9, 46.2, 46.2),
      iconSize: 38.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_$suffix.png',
      starPath: bigStarPath,
      lit: p >= 999,
      gaugeProgress: gaugeProg,
      contentOffset: const Offset(1, 1),
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(131.36, 213.36, 21.28, 21.28),
      iconSize: 15.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 299,
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(31.36, 213.36, 21.28, 21.28),
      iconSize: 15.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 9,
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(110.08, 222.08, 25.84, 25.84),
      iconSize: 19.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 99,
    );
    _drawSmallStarSlot(
      canvas,
      baseRect: const Rect.fromLTWH(48.08, 222.08, 25.84, 25.84),
      iconSize: 19.0,
      basePath: 'assets/submonitor/UI_CMN_Chara_Star_S_$suffix.png',
      starPath: smallStarPath,
      lit: p >= 49,
    );

    canvas.restore();
  }

  void _drawBigStarSlot(
    Canvas canvas, {
    required Rect baseRect,
    required double iconSize,
    required String basePath,
    required String starPath,
    required bool lit,
    required double gaugeProgress,
    Offset contentOffset = Offset.zero,
  }) {
    _drawChromeRect(canvas, basePath, baseRect);
    final dst = Rect.fromCenter(
      center: baseRect.center + contentOffset,
      width: iconSize,
      height: iconSize,
    );
    if (lit) {
      _drawChromeRect(canvas, starPath, dst);
      return;
    }

    _drawChromeRect(
      canvas,
      'assets/submonitor/UI_CMN_Chara_Star_Big_Gauge02.png',
      dst,
    );
    if (gaugeProgress > 0) {
      final fillHeight = dst.height * gaugeProgress.clamp(0.0, 1.0);
      canvas.save();
      canvas.clipRect(
        Rect.fromLTWH(dst.left, dst.bottom - fillHeight, dst.width, fillHeight),
      );
      _drawChromeRect(
        canvas,
        'assets/submonitor/UI_CMN_Chara_Star_Big_Gauge01.png',
        dst,
      );
      canvas.restore();
    }
  }

  void _drawSmallStarSlot(
    Canvas canvas, {
    required Rect baseRect,
    required double iconSize,
    required String basePath,
    required String starPath,
    required bool lit,
  }) {
    _drawChromeRect(canvas, basePath, baseRect);
    if (!lit) return;
    _drawChromeRect(
      canvas,
      starPath,
      Rect.fromCenter(
        center: baseRect.center,
        width: iconSize,
        height: iconSize,
      ),
    );
  }

  // 末曲保留现有 Track_03 的原色，其余阶段使用预览配色。
  static const _finalTrack = Color(0xFFF85342);

  static Color _trackTint(SubMonitorMusicConfig music) {
    if (music.trackMode == SubMonitorTrackDisplayMode.free) return _finalTrack;
    if (music.trackNumber >= music.trackTotal) return _finalTrack;
    if (music.trackNumber == 1) return const Color(0xFF168BD4);
    if (music.trackNumber == music.trackTotal - 1) return const Color(0xFFE78B12);
    return const Color(0xFF16A584);
  }

  // 从底图的红蓝通道差恢复字形覆盖率。白色底板、半透明边缘和抗锯齿不变。
  static ColorFilter _trackInk(Color tint) {
    final r = (255 - tint.r * 255) / (248 - 66);
    final g = (255 - tint.g * 255) / (248 - 66);
    final b = (255 - tint.b * 255) / (248 - 66);
    return ColorFilter.matrix([
      -r, 0, r, 0, 255,
      -g, 0, g, 0, 255,
      -b, 0, b, 0, 255,
      0, 0, 0, 1, 0,
    ]);
  }

  void _drawMusicMode(Canvas canvas) {
    final m = config.music;
    final isCn = config.uiLanguage == SubMonitorUiLanguage.cn;
    final effectiveDiff = m.chartType == SubMonitorChartType.utage
        ? SubMonitorChartDifficulty.utage
        : m.difficulty;
    final p = effectiveDiff.assetPrefix;

    final tint = _trackTint(m);
    // 1. 曲目栏 (826, 96) 与 TRACK 数字（常规 X/Y 或 FREE X）
    final trackBg = chrome[isCn
        ? 'assets/submonitor/UI_UPE_Track_03_CN.png'
        : 'assets/submonitor/UI_UPE_Track_03.png'];
    if (trackBg != null) {
      canvas.drawImageRect(
        trackBg,
        Rect.fromLTWH(0, 0, trackBg.width.toDouble(), trackBg.height.toDouble()),
        Rect.fromLTWH(
          826,
          96,
          trackBg.width.toDouble(),
          trackBg.height.toDouble(),
        ),
        Paint()
          ..filterQuality = FilterQuality.high
          ..colorFilter = tint == _finalTrack ? null : _trackInk(tint),
      );
    }
    // 遮盖原生素材斜杠，按实机比例重绘数字与斜杠
    canvas.drawRect(
      const Rect.fromLTWH(1021, 111, 12, 22),
      Paint()..color = Colors.white,
    );
    if (m.trackMode == SubMonitorTrackDisplayMode.free) {
      _drawNum26pCentered(
        canvas,
        m.trackNumber.clamp(1, 9).toString(),
        center: const Offset(1018.0, 119.0),
        targetHeight: 42.0,
        spacing: -4,
        tint: tint,
      );
    } else {
      final numStr = m.trackNumber.clamp(1, 9).toString();
      final totalStr = m.trackTotal.clamp(1, 9).toString();
      _drawNum26pCentered(
        canvas,
        numStr,
        center: const Offset(1007.0, 119.0),
        targetHeight: 42.0,
        spacing: -4,
        tint: tint,
      );
      canvas.drawLine(
        const Offset(1029.5, 112.5),
        const Offset(1023.5, 131.5),
        Paint()
          ..color = tint
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.butt,
      );
      _drawNum26pCentered(
        canvas,
        totalStr,
        center: const Offset(1045.0, 122.5),
        targetHeight: 31.5,
        spacing: -3,
        tint: tint,
      );
    }

    // 2. 曲绘框 (-4, 161) 与曲绘 (48, 199, 214, 214)
    final jacketBase = chrome[effectiveDiff.jacketBaseAsset];
    if (jacketBase != null) {
      canvas.drawImageRect(
        jacketBase,
        Rect.fromLTWH(
          0,
          0,
          jacketBase.width.toDouble(),
          jacketBase.height.toDouble(),
        ),
        Rect.fromLTWH(
          -4,
          161,
          jacketBase.width.toDouble(),
          jacketBase.height.toDouble(),
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    const jacketRect = Rect.fromLTWH(48, 199, 214, 214);
    if (jacketImage != null) {
      _drawImageBoxFit(canvas, jacketImage!, jacketRect, BoxFit.cover);
    } else {
      canvas.drawRect(jacketRect, Paint()..color = const Color(0xFF28344A));
      _drawOutlinedText(
        canvas,
        'NO COVER',
        center: jacketRect.center,
        fontSize: 18,
        fillColor: const Color(0xCCFFFFFF),
        strokeColor: Colors.black54,
        strokeWidth: 2,
        fontWeight: FontWeight.w700,
      );
    }

    // 3. 右侧主面板 MBase (293, 146)
    final mBase = chrome[effectiveDiff.mBaseAsset];
    if (mBase != null) {
      canvas.drawImageRect(
        mBase,
        Rect.fromLTWH(0, 0, mBase.width.toDouble(), mBase.height.toDouble()),
        Rect.fromLTWH(
          293,
          146,
          mBase.width.toDouble(),
          mBase.height.toDouble(),
        ),
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    // 4. 谱面类型角标（ST / DX 与宴会场分类/2P 标记）及 LONG 标识
    if (m.chartType == SubMonitorChartType.utage) {
      final kanjiBadge = chrome['assets/submonitor/UI_TST_Infoicon_Utage.png'];
      const kanjiRect = Rect.fromLTWH(537, 211, 118, 32);
      if (kanjiBadge != null) {
        canvas.drawImageRect(
          kanjiBadge,
          Rect.fromLTWH(
            0,
            0,
            kanjiBadge.width.toDouble(),
            kanjiBadge.height.toDouble(),
          ),
          kanjiRect,
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      final kanjiText = m.utageKanji.trim().isEmpty ? '宴' : m.utageKanji.trim();
      final kanjiPainter = TextPainter(
        text: TextSpan(
          text: kanjiText,
          style: _painterTextStyle(
            color: Colors.white,
            fontSize: kanjiText.runes.length > 1 ? 15.0 : 18.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '',
      )..layout(maxWidth: 88);
      kanjiPainter.paint(
        canvas,
        Offset(
          kanjiRect.center.dx - kanjiPainter.width / 2,
          kanjiRect.center.dy - kanjiPainter.height / 2 - 0.5,
        ),
      );

      if (m.isUtageBuddy) {
        final buddyBadge = chrome[isCn
            ? 'assets/submonitor/UI_TST_Infoicon_Utage_2P_CN.png'
            : 'assets/submonitor/UI_TST_Infoicon_Utage_2P.png'];
        if (buddyBadge != null) {
          canvas.drawImageRect(
            buddyBadge,
            Rect.fromLTWH(
              0,
              0,
              buddyBadge.width.toDouble(),
              buddyBadge.height.toDouble(),
            ),
            const Rect.fromLTWH(641, 211, 118, 32),
            Paint()..filterQuality = FilterQuality.high,
          );
        }
      }

      if (m.isLong) {
        final longBase = chrome['assets/submonitor/UI_CMN_Long_base_big.png'];
        final longText = chrome['assets/submonitor/UI_CMN_Long_text_big.png'];
        if (longBase != null) {
          const s = 0.7404;
          final lw = longBase.width * s;
          final lh = longBase.height * s;
          final lx = 888.0 - 6.0 - lw;
          final ly = 211.0 + (32.0 - lh) / 2.0;
          final lRect = Rect.fromLTWH(lx, ly, lw, lh);
          canvas.drawImageRect(
            longBase,
            Rect.fromLTWH(
              0,
              0,
              longBase.width.toDouble(),
              longBase.height.toDouble(),
            ),
            lRect,
            Paint()..filterQuality = FilterQuality.high,
          );
          if (longText != null) {
            canvas.drawImageRect(
              longText,
              Rect.fromLTWH(
                0,
                0,
                longText.width.toDouble(),
                longText.height.toDouble(),
              ),
              lRect,
              Paint()..filterQuality = FilterQuality.high,
            );
          }
        }
      }
    } else {
      final typeIconPath = m.chartType == SubMonitorChartType.deluxe
          ? (isCn
              ? 'assets/submonitor/UI_UPE_Infoicon_DeluxeMode_CN.png'
              : 'assets/submonitor/UI_UPE_Infoicon_DeluxeMode.png')
          : (isCn
              ? 'assets/submonitor/UI_UPE_Infoicon_StandardMode_CN.png'
              : 'assets/submonitor/UI_UPE_Infoicon_StandardMode.png');
      final typeIcon = chrome[typeIconPath];
      const typeScale = 0.94;
      final typeW = (typeIcon?.width.toDouble() ?? 117.0) * typeScale;
      final typeH = (typeIcon?.height.toDouble() ?? 32.0) * typeScale;
      if (typeIcon != null) {
        canvas.drawImageRect(
          typeIcon,
          Rect.fromLTWH(
            0,
            0,
            typeIcon.width.toDouble(),
            typeIcon.height.toDouble(),
          ),
          Rect.fromLTWH(780, 211, typeW, typeH),
          Paint()..filterQuality = FilterQuality.high,
        );
      }

      if (m.isLong) {
        final longBase = chrome['assets/submonitor/UI_CMN_Long_base_big.png'];
        final longText = chrome['assets/submonitor/UI_CMN_Long_text_big.png'];
        if (longBase != null) {
          const s = 0.7404;
          final lw = longBase.width * s;
          final lh = longBase.height * s;
          final lx = 780.0 - 6.0 - lw;
          final ly = 211.0 + (typeH - lh) / 2.0;
          final lRect = Rect.fromLTWH(lx, ly, lw, lh);
          canvas.drawImageRect(
            longBase,
            Rect.fromLTWH(
              0,
              0,
              longBase.width.toDouble(),
              longBase.height.toDouble(),
            ),
            lRect,
            Paint()..filterQuality = FilterQuality.high,
          );
          if (longText != null) {
            canvas.drawImageRect(
              longText,
              Rect.fromLTWH(
                0,
                0,
                longText.width.toDouble(),
                longText.height.toDouble(),
              ),
              lRect,
              Paint()..filterQuality = FilterQuality.high,
            );
          }
        }
      }
    }

    // 5. 等级前缀与等级数字（与左侧类型角标底边齐平）
    const double levelTopY = 188.0; // 188 + 57 墨迹底边 = 245.0
    var curLvX = 927.0;
    if (isCn) {
      final outlineColor = switch (effectiveDiff) {
        SubMonitorChartDifficulty.basic => const Color(0xFF1F7A2E),
        SubMonitorChartDifficulty.advanced => const Color(0xFFA86400),
        SubMonitorChartDifficulty.expert => const Color(0xFFA41A2E),
        SubMonitorChartDifficulty.master => const Color(0xFF5D229E),
        SubMonitorChartDifficulty.remaster => const Color(0xFF7B4DA8),
        SubMonitorChartDifficulty.utage => const Color(0xFF9C1672),
      };
      _drawOutlinedText(
        canvas,
        '等级',
        rightTop: Offset(curLvX + 6.5, 223.0),
        fontSize: 13.5,
        fillColor: Colors.white,
        strokeColor: outlineColor,
        strokeWidth: 2.4,
        fontWeight: FontWeight.w800,
        useMaruFont: true,
      );
    } else {
      final lvIcon = chrome['assets/submonitor/UI_CMN_MusicLevel_${p}_14.png'];
      if (lvIcon != null) {
        canvas.drawImageRect(
          lvIcon,
          Rect.fromLTWH(0, 0, lvIcon.width.toDouble(), lvIcon.height.toDouble()),
          Rect.fromLTWH(
            892,
            levelTopY,
            lvIcon.width.toDouble(),
            lvIcon.height.toDouble(),
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }
    final parsedLv = _parseLevelTokens(m.levelLabel, effectiveDiff);
    for (final digit in parsedLv.digits) {
      final dImg =
          chrome['assets/submonitor/UI_CMN_MusicLevel_${p}_$digit.png'];
      if (dImg != null) {
        canvas.drawImageRect(
          dImg,
          Rect.fromLTWH(0, 0, dImg.width.toDouble(), dImg.height.toDouble()),
          Rect.fromLTWH(
            curLvX,
            levelTopY,
            dImg.width.toDouble(),
            dImg.height.toDouble(),
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      curLvX += 32.0;
    }
    if (parsedLv.hasPlus) {
      final plusImg =
          chrome['assets/submonitor/UI_CMN_MusicLevel_${p}_10.png'];
      if (plusImg != null) {
        canvas.drawImageRect(
          plusImg,
          Rect.fromLTWH(
            0,
            0,
            plusImg.width.toDouble(),
            plusImg.height.toDouble(),
          ),
          Rect.fromLTWH(
            curLvX,
            levelTopY - 5.0,
            plusImg.width.toDouble(),
            plusImg.height.toDouble(),
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }
    if (parsedLv.hasQuestion) {
      final qImg = chrome['assets/submonitor/UI_CMN_MusicLevel_UTG_Question.png'];
      if (qImg != null) {
        final qScale = parsedLv.digits.isEmpty ? 1.0 : 0.72;
        final qW = qImg.width * qScale;
        final qH = qImg.height * qScale;
        final qX = parsedLv.digits.isEmpty ? curLvX : curLvX + 4.0;
        // 问号素材墨迹底边在本地 y=52，与数字底边 y=245.0 齐平
        final qY = 245.0 - 52.0 * qScale;
        canvas.drawImageRect(
          qImg,
          Rect.fromLTWH(0, 0, qImg.width.toDouble(), qImg.height.toDouble()),
          Rect.fromLTWH(qX, qY, qW, qH),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }

    // 6. 曲名居中于深蓝标题栏 (315..1020 -> cx=667.5, cy=273.0)
    final title = m.songTitle.trim().isEmpty ? 'Untitled' : m.songTitle.trim();
    const titleFontSize = 21.0;
    final titlePainter = TextPainter(
      text: TextSpan(
        text: title,
        style: _painterTextStyle(
          color: Colors.white,
          fontSize: titleFontSize,
          fontWeight: FontWeight.w800,
          shadows: const [
            Shadow(
              color: Color(0x88000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 660);
    final titleBaseline = titlePainter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    titlePainter.paint(
      canvas,
      Offset(
        667.5 - titlePainter.width / 2,
        273.0 - (titleBaseline - 0.40 * titleFontSize),
      ),
    );

    // 7–9. 底部成绩框区：单人模式（达成率）与拼机模式（达成率 + 最大同步 + 顺位）
    final box02 = chrome['assets/submonitor/UI_UPE_Box_02.png'];
    final text01 = chrome[isCn
        ? 'assets/submonitor/UI_UPE_Text_01_CN.png'
        : 'assets/submonitor/UI_UPE_Text_01.png'];
    final box01 = chrome['assets/submonitor/UI_UPE_Box_01.png'];

    void drawBox01(Rect rect) {
      if (box01 == null) return;
      canvas.drawImageNine(
        box01,
        const Rect.fromLTRB(18, 18, 73, 73),
        rect,
        Paint()..filterQuality = FilterQuality.high,
      );
    }

    void drawAchievementHeader(double x, {required double width}) {
      if (box02 != null) {
        _drawHorizontal3Slice(
          canvas,
          box02,
          Rect.fromLTWH(x, 299, width, 22),
          leftCap: 9,
          rightCap: 9,
          opacity: 0.62,
        );
      }
      if (text01 != null) {
        canvas.drawImageRect(
          text01,
          Rect.fromLTWH(0, 0, text01.width.toDouble(), text01.height.toDouble()),
          Rect.fromLTWH(
            isCn ? (x + (width - text01.width) / 2) : (x + 10.0),
            300.5,
            text01.width.toDouble(),
            text01.height.toDouble(),
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
    }

    if (m.isMultiPlay) {
      // 左侧：达成率
      const achBox = Rect.fromLTWH(315, 323, 422, 90);
      drawAchievementHeader(315, width: isCn ? 138.0 : 148.0);
      drawBox01(achBox);
      _drawAchievementSprites(canvas, m.achievement, achBox);

      // 中间：最大同步
      const syncHeader = Rect.fromLTWH(747, 299, 116, 22);
      if (box02 != null) {
        _drawHorizontal3Slice(
          canvas,
          box02,
          syncHeader,
          leftCap: 9,
          rightCap: 9,
          opacity: 0.62,
        );
      }
      final text02 = chrome[isCn
          ? 'assets/submonitor/UI_UPE_Text_02_CN.png'
          : 'assets/submonitor/UI_UPE_Text_02.png'];
      if (text02 != null) {
        canvas.drawImageRect(
          text02,
          Rect.fromLTWH(0, 0, text02.width.toDouble(), text02.height.toDouble()),
          Rect.fromLTWH(
            syncHeader.center.dx - text02.width / 2,
            300.5,
            text02.width.toDouble(),
            text02.height.toDouble(),
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
      }
      const syncBox = Rect.fromLTWH(747, 323, 164, 90);
      drawBox01(syncBox);
      _drawMaxSyncText(canvas, m.maxSync.clamp(0, 9999), syncBox);

      // 右侧：拼机顺位（第 1~4 名 / 1st~4th）
      const rankBox = Rect.fromLTWH(918, 323, 102, 90);
      drawBox01(rankBox);
      _drawSyncRankText(canvas, m.syncRank.clamp(1, 4), rankBox);
    } else {
      drawAchievementHeader(410, width: isCn ? 138.0 : 148.0);
      const box01Rect = Rect.fromLTWH(410, 323, 515, 90);
      drawBox01(box01Rect);
      _drawAchievementSprites(canvas, m.achievement, box01Rect);
    }
  }

  void _drawMaxSyncText(Canvas canvas, int maxSync, Rect box) {
    final digitsStr = maxSync.toString();
    if (digitsStr.isEmpty) return;

    const cellW = 58.0;
    const cellH = 66.0;
    const baseHeight = 59.5;
    const scaleY = baseHeight / cellH;
    const horizontalRatio = 0.98;
    const scaleX = scaleY * horizontalRatio;
    const drawnW = cellW * scaleX;
    const spacing = -19.5;

    final items = <({ui.Image? base, ui.Image? upper})>[];
    for (final ch in digitsStr.split('')) {
      final base = chrome['assets/submonitor/UI_NUM_Count_0001111_Base02_$ch.png'];
      final upper = chrome['assets/submonitor/UI_NUM_Count_0001111_Upper_$ch.png'];
      if (base != null || upper != null) {
        items.add((base: base, upper: upper));
      }
    }
    if (items.isEmpty) return;

    final rawSpanW = items.length * drawnW + (items.length - 1) * spacing;
    // Strip ~22px (scaled) outer transparent pad on left+right edges when measuring fit width.
    final rawInkW = rawSpanW - 22.0 * scaleX;
    final maxW = box.width - 20.0;
    // Compress horizontally only when needed so 4-digit numbers stay tall.
    final fitX = rawInkW > maxW ? (maxW / rawInkW) : 1.0;

    final stepW = drawnW * fitX;
    const stepH = baseHeight;
    final stepSpacing = spacing * fitX;
    final totalW = items.length * stepW + (items.length - 1) * stepSpacing;

    final startX = box.center.dx - totalW / 2;
    final top = box.center.dy - stepH * 0.44;

    final basePaint = Paint()
      ..filterQuality = FilterQuality.high
      ..colorFilter = const ColorFilter.mode(
        Color(0xFFB4CDF2),
        BlendMode.modulate,
      );
    final upperPaint = Paint()
      ..filterQuality = FilterQuality.high
      ..colorFilter = const ColorFilter.mode(
        Color(0xFFF5FAFF),
        BlendMode.modulate,
      );

    // Pass 1: draw all Base02 rounded rims (with built-in soft drop shadow) underneath.
    var cursorX = startX;
    for (final item in items) {
      final base = item.base;
      if (base != null) {
        final src = Rect.fromLTWH(
          0,
          0,
          base.width.toDouble(),
          base.height.toDouble(),
        );
        final dst = Rect.fromLTWH(cursorX, top, stepW, stepH);
        canvas.drawImageRect(base, src, dst, basePaint);
      }
      cursorX += stepW + stepSpacing;
    }

    // Pass 2: draw bright cool-white Upper digit cores on top.
    cursorX = startX;
    for (final item in items) {
      final upper = item.upper;
      if (upper != null) {
        final src = Rect.fromLTWH(
          0,
          0,
          upper.width.toDouble(),
          upper.height.toDouble(),
        );
        final dst = Rect.fromLTWH(cursorX, top, stepW, stepH);
        canvas.drawImageRect(upper, src, dst, upperPaint);
      }
      cursorX += stepW + stepSpacing;
    }
  }

  void _drawSyncRankText(Canvas canvas, int rank, Rect box) {
    final rankKey = switch (rank) {
      1 => '1st',
      2 => '2nd',
      3 => '3rd',
      _ => '4th',
    };
    if (config.uiLanguage == SubMonitorUiLanguage.cn) {
      final cnImg = chrome['assets/submonitor/UI_UPE_SyncIcon_${rankKey}_CN.png'];
      if (cnImg != null) {
        final fit = math
            .min(
              (box.width - 24.0) / cnImg.width,
              (box.height - 24.0) / cnImg.height,
            )
            .clamp(0.5, 1.0);
        final dw = cnImg.width * fit;
        final dh = cnImg.height * fit;
        canvas.drawImageRect(
          cnImg,
          Rect.fromLTWH(0, 0, cnImg.width.toDouble(), cnImg.height.toDouble()),
          Rect.fromCenter(
            center: box.center + const Offset(0, 1.5),
            width: dw,
            height: dh,
          ),
          Paint()..filterQuality = FilterQuality.high,
        );
        return;
      }
    }

    final numStr = rank.toString();
    final suffix = switch (rank) {
      1 => 'st',
      2 => 'nd',
      3 => 'rd',
      _ => 'th',
    };
    final (rimColor, contourColor, glossColors) = switch (rank) {
      1 => (
          const Color(0xFFFF4A5B),
          const Color(0xFF7A0014),
          const [Color(0xFFFFD4DC), Color(0xFFFF6E82), Color(0xFFE03A4E)],
        ),
      2 => (
          const Color(0xFFFF6E00),
          const Color(0xFF5C1C00),
          const [Color(0xFFFFE0BC), Color(0xFFFF981A), Color(0xFFEE6500)],
        ),
      3 => (
          const Color(0xFF44B800),
          const Color(0xFF0B224A),
          const [Color(0xFFCCF896), Color(0xFF7FE01E), Color(0xFF58C208)],
        ),
      _ => (
          const Color(0xFF0095F0),
          const Color(0xFF072140),
          const [Color(0xFFB8ECFF), Color(0xFF42C4FF), Color(0xFF1898F0)],
        ),
    };
    const numSize = 48.0;
    const sufSize = 26.0;
    const spacing = -1.5;

    TextSpan makeSpan({Paint? numFg, Paint? sufFg, List<Shadow>? shadows}) =>
        TextSpan(
          children: [
            TextSpan(
              text: numStr,
              style: _maruTextStyle(
                fontSize: numSize,
                fontWeight: FontWeight.w900,
                height: 1.0,
                shadows: shadows,
                foreground: numFg,
              ).copyWith(letterSpacing: spacing),
            ),
            TextSpan(
              text: suffix,
              style: _maruTextStyle(
                fontSize: sufSize,
                fontWeight: FontWeight.w900,
                height: 1.0,
                shadows: shadows,
                foreground: sufFg,
              ).copyWith(letterSpacing: spacing),
            ),
          ],
        );

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 12.0
      ..strokeJoin = StrokeJoin.round
      ..color = rimColor;
    final rimPainter = TextPainter(
      text: makeSpan(
        numFg: rimPaint,
        sufFg: rimPaint,
        shadows: const [
          Shadow(
            color: Color(0x6606122E),
            offset: Offset(0, 2.5),
            blurRadius: 3.5,
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final outerWhitePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.2
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final outerWhitePainter = TextPainter(
      text: makeSpan(numFg: outerWhitePaint, sufFg: outerWhitePaint),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final innerContourPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.8
      ..strokeJoin = StrokeJoin.round
      ..color = contourColor;
    final innerContourPainter = TextPainter(
      text: makeSpan(numFg: innerContourPaint, sufFg: innerContourPaint),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final fillShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0.0, 0.34, 0.37, 0.64, 0.67, 1.0],
      colors: [
        glossColors[0],
        glossColors[0],
        glossColors[1],
        glossColors[1],
        glossColors[2],
        glossColors[2],
      ],
    ).createShader(
      Rect.fromLTWH(0, 0, outerWhitePainter.width, outerWhitePainter.height),
    );
    final fillPaint = Paint()..shader = fillShader;
    final fillPainter = TextPainter(
      text: makeSpan(numFg: fillPaint, sufFg: fillPaint),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final maxW = box.width - 18.0;
    final fitScale =
        fillPainter.width > maxW ? (maxW / fillPainter.width) : 1.0;
    final baseline = fillPainter.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final pos = Offset(
      -fillPainter.width / 2,
      -(baseline - 0.42 * numSize),
    );
    canvas.save();
    canvas.translate(box.center.dx, box.center.dy);
    if (fitScale < 1.0) {
      canvas.scale(fitScale, fitScale);
    }
    rimPainter.paint(canvas, pos + const Offset(0, 2.8));
    outerWhitePainter.paint(canvas, pos);
    innerContourPainter.paint(canvas, pos);
    fillPainter.paint(canvas, pos);
    canvas.restore();
  }

  void _drawAchievementSprites(
    Canvas canvas,
    double achievement,
    Rect boxRect,
  ) {
    final color = _achievementColorName(achievement);
    final scoreInt = (achievement * 10000).round().clamp(0, 9999999);
    final intStr = (scoreInt ~/ 10000).toString();
    final fracStr = (scoreInt % 10000).toString().padLeft(4, '0');

    const overallScale = 0.76;
    const decimalScale = 0.79;
    const dotScale = 0.82;
    const percentScale = 0.685;
    const integerSpacing = -12.0;
    const decimalSpacing = -7.5;
    const integerDotSpacing = 21.0;
    const decimalDotSpacing = -13.5;

    final intImgs = <ui.Image>[];
    for (var i = 0; i < intStr.length; i++) {
      final img =
          chrome['assets/submonitor/UI_NUM_Score_0001111_${color}_${intStr[i]}.png'];
      if (img != null) intImgs.add(img);
    }

    final dotImg =
        chrome['assets/submonitor/UI_NUM_Score_0001111_${color}_13.png'];
    if (dotImg == null && intImgs.isEmpty) return;

    final decImgs = <({ui.Image img, double w, double h})>[];
    for (var i = 0; i < fracStr.length; i++) {
      final img =
          chrome['assets/submonitor/UI_NUM_Score_0001111_${color}_${fracStr[i]}.png'];
      if (img != null) {
        decImgs.add((
          img: img,
          w: img.width * decimalScale,
          h: img.height * decimalScale,
        ));
      }
    }

    final perImg = chrome['assets/submonitor/UI_RSL_Score_Per_$color.png'];
    final perW = perImg != null ? perImg.width * percentScale : 0.0;
    final perH = perImg != null ? perImg.height * percentScale : 0.0;

    final dotW = dotImg != null ? dotImg.width * dotScale : 0.0;
    final dotH = dotImg != null ? dotImg.height * dotScale : 0.0;

    // 统一在未缩放局部坐标中以小数点左缘为 x=0 排布，保证整数位数变化时小数点与 % 位置稳定右对齐
    var maxH = dotH;
    for (final img in intImgs) {
      if (img.height > maxH) maxH = img.height.toDouble();
    }
    for (final d in decImgs) {
      if (d.h > maxH) maxH = d.h;
    }
    if (perH > maxH) maxH = perH;

    final draws = <({ui.Image img, Rect rect})>[];

    // 整数部分：从小数点左侧向左逐位排布
    var x = integerDotSpacing;
    for (final img in intImgs.reversed) {
      x -= img.width;
      final y = maxH - img.height;
      draws.add((
        img: img,
        rect: Rect.fromLTWH(x, y, img.width.toDouble(), img.height.toDouble()),
      ));
      x -= integerSpacing;
    }

    // 小数点（缩放 0.82，贴近整数底线）
    if (dotImg != null) {
      draws.add((
        img: dotImg,
        rect: Rect.fromLTWH(0.0, maxH - dotH + 7.5, dotW, dotH),
      ));
    }

    // 小数部分（缩放 0.79）
    x = dotW + decimalDotSpacing;
    for (var i = 0; i < decImgs.length; i++) {
      final d = decImgs[i];
      draws.add((
        img: d.img,
        rect: Rect.fromLTWH(x, maxH - d.h - 1.5, d.w, d.h),
      ));
      x += d.w;
      if (i < decImgs.length - 1) x += decimalSpacing;
    }

    // 百分号（缩放 0.685）
    if (perImg != null) {
      draws.add((
        img: perImg,
        rect: Rect.fromLTWH(x - 3.0, maxH - perH - 5.0, perW, perH),
      ));
    }

    if (draws.isEmpty) return;

    var minX = double.infinity;
    var maxX = -double.infinity;
    for (final item in draws) {
      if (item.rect.left < minX) minX = item.rect.left;
      if (item.rect.right > maxX) maxX = item.rect.right;
    }

    // 以固定 3 位整数参考槽位测量光学边界，使 1~2 位整数时百位留白、% 稳定右对齐
    final actualInkMinX = minX + 6.0;
    const refInkMinX = (integerDotSpacing - 3 * 74.0 - 2 * integerSpacing) + 6.0;
    final slotMinX = math.min(refInkMinX, actualInkMinX);
    final inkMaxX = maxX - (perImg != null ? 2.0 : 5.0);
    const inkMinY = 6.0;
    final inkMaxY = maxH - 4.0;

    final rawDrawnW = (inkMaxX - slotMinX) * overallScale;
    final maxAllowedW = boxRect.width - 24.0;
    final fitFactor =
        rawDrawnW > maxAllowedW ? (maxAllowedW / rawDrawnW) : 1.0;
    final effectiveScale = overallScale * fitFactor;

    final drawnW = (inkMaxX - slotMinX) * effectiveScale;
    final drawnH = (inkMaxY - inkMinY) * effectiveScale;
    final offsetX =
        boxRect.center.dx - drawnW / 2.0 - slotMinX * effectiveScale + 3.5;
    final offsetY =
        boxRect.center.dy - drawnH / 2.0 - inkMinY * effectiveScale + 1.0;

    final paint = Paint()..filterQuality = FilterQuality.high;
    for (final item in draws) {
      final dst = Rect.fromLTWH(
        offsetX + item.rect.left * effectiveScale,
        offsetY + item.rect.top * effectiveScale,
        item.rect.width * effectiveScale,
        item.rect.height * effectiveScale,
      );
      canvas.drawImageRect(
        item.img,
        Rect.fromLTWH(
          0,
          0,
          item.img.width.toDouble(),
          item.img.height.toDouble(),
        ),
        dst,
        paint,
      );
    }
  }

  void _drawOcclusionGuide(Canvas canvas) {
    void drawZone(Rect rect, Color color, String label) {
      final r = rect.intersect(const Rect.fromLTWH(0, 0, _canvasW, _canvasH));
      if (r.isEmpty) return;
      canvas.drawRect(r, Paint()..color = color.withValues(alpha: 0.14));
      canvas.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.85),
      );
      _drawOutlinedText(
        canvas,
        label,
        leftTop: r.topLeft + const Offset(6, 5),
        fontSize: 12,
        fillColor: Colors.white,
        strokeColor: Colors.black,
        strokeWidth: 2.2,
        fontWeight: FontWeight.w700,
      );
    }

    drawZone(
      const Rect.fromLTWH(30, 27, 720, 116),
      const Color(0xFF38BDF8),
      '姓名框 / 头像区',
    );
    drawZone(
      const Rect.fromLTWH(825, 24, 242, 72),
      const Color(0xFFFACC15),
      '机台状态区',
    );
    drawZone(
      const Rect.fromLTWH(0, 148, 764, 304),
      const Color(0xFF4ADE80),
      '旅行伙伴遮挡区',
    );
    drawZone(
      const Rect.fromLTWH(293, 146, 764, 296),
      const Color(0xFFFB7185),
      '选曲 / 达成率遮挡区',
    );
  }

  void _drawChromeRect(Canvas canvas, String assetPath, Rect dst) {
    final img = chrome[assetPath];
    if (img == null) return;
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  void _drawNum26p(
    Canvas canvas,
    String digitsStr, {
    required double targetHeight,
    required double spacing,
    Color? tint,
    double? right,
    double? bottom,
  }) {
    final sheet = chrome['assets/submonitor/UI_CMN_Num_26p.png'];
    if (sheet == null || digitsStr.isEmpty) return;

    const cellW = 34.0;
    const cellH = 40.0;
    final scale = targetHeight / cellH;
    final drawnW = cellW * scale;

    final cells = <Offset>[];
    for (final rune in digitsStr.runes) {
      final ch = String.fromCharCode(rune);
      final pos = _num26pGrid[ch];
      if (pos != null) cells.add(pos);
    }
    if (cells.isEmpty) return;

    final totalW = cells.length * drawnW + (cells.length - 1) * spacing;
    var cursorX = (right ?? 0) - totalW;
    final top = (bottom ?? 0) - targetHeight;

    final paint = Paint()..filterQuality = FilterQuality.high;
    if (tint != null) {
      paint.colorFilter = ColorFilter.mode(tint, BlendMode.modulate);
    }

    for (final c in cells) {
      final src = Rect.fromLTWH(c.dx * cellW, c.dy * cellH, cellW, cellH);
      final dst = Rect.fromLTWH(cursorX, top, drawnW, targetHeight);
      canvas.drawImageRect(sheet, src, dst, paint);
      cursorX += drawnW + spacing;
    }
  }

  void _drawNum26pCentered(
    Canvas canvas,
    String digitsStr, {
    required Offset center,
    required double targetHeight,
    required double spacing,
    Color? tint,
  }) {
    final sheet = chrome['assets/submonitor/UI_CMN_Num_26p.png'];
    if (sheet == null || digitsStr.isEmpty) return;

    const cellW = 34.0;
    const cellH = 40.0;
    final scale = targetHeight / cellH;
    final drawnW = cellW * scale;

    final cells = <Offset>[];
    for (final rune in digitsStr.runes) {
      final pos = _num26pGrid[String.fromCharCode(rune)];
      if (pos != null) cells.add(pos);
    }
    if (cells.isEmpty) return;

    final totalW = cells.length * drawnW + (cells.length - 1) * spacing;
    _drawNum26p(
      canvas,
      digitsStr,
      targetHeight: targetHeight,
      spacing: spacing,
      tint: tint,
      right: center.dx + totalW / 2,
      bottom: center.dy + targetHeight / 2,
    );
  }

  void _drawFittedNum26pInBox(
    Canvas canvas,
    String digitsStr,
    Rect box, {
    double spacing = -10,
  }) {
    final sheet = chrome['assets/submonitor/UI_CMN_Num_26p.png'];
    if (sheet == null || digitsStr.isEmpty) return;

    const cellW = 34.0;
    const cellH = 40.0;
    final cells = <Offset>[];
    for (final rune in digitsStr.runes) {
      final pos = _num26pGrid[String.fromCharCode(rune)];
      if (pos != null) cells.add(pos);
    }
    if (cells.isEmpty) return;

    final rawW = cells.length * cellW + (cells.length - 1) * spacing;
    final sf = math.min(box.width / rawW, box.height / cellH);
    final drawnW = cellW * sf;
    final drawnH = cellH * sf;
    final drawnSpacing = spacing * sf;
    final totalW = rawW * sf;

    var cursorX = box.left + (box.width - totalW) / 2;
    final top = box.top + (box.height - drawnH) / 2;
    final paint = Paint()..filterQuality = FilterQuality.high;

    for (final c in cells) {
      final src = Rect.fromLTWH(c.dx * cellW, c.dy * cellH, cellW, cellH);
      final dst = Rect.fromLTWH(cursorX, top, drawnW, drawnH);
      canvas.drawImageRect(sheet, src, dst, paint);
      cursorX += drawnW + drawnSpacing;
    }
  }

  void _drawHorizontal3Slice(
    Canvas canvas,
    ui.Image img,
    Rect dst, {
    required double leftCap,
    required double rightCap,
    double brightnessMultiplier = 1.0,
    double opacity = 1.0,
  }) {
    final w = img.width.toDouble();
    final h = img.height.toDouble();
    final paint = Paint()..filterQuality = FilterQuality.high;
    if (brightnessMultiplier != 1.0 || opacity != 1.0) {
      paint.colorFilter = ColorFilter.matrix([
        brightnessMultiplier, 0, 0, 0, 0,
        0, brightnessMultiplier, 0, 0, 0,
        0, 0, brightnessMultiplier, 0, 0,
        0, 0, 0, opacity.clamp(0.0, 1.0), 0,
      ]);
    }

    // Left cap
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, leftCap, h),
      Rect.fromLTWH(dst.left, dst.top, leftCap, dst.height),
      paint,
    );
    // Middle stretch
    final midSrcW = math.max(1.0, w - leftCap - rightCap);
    final midDstW = math.max(0.0, dst.width - leftCap - rightCap);
    if (midDstW > 0) {
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(leftCap, 0, midSrcW, h),
        Rect.fromLTWH(dst.left + leftCap, dst.top, midDstW, dst.height),
        paint,
      );
    }
    // Right cap
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(w - rightCap, 0, rightCap, h),
      Rect.fromLTWH(dst.right - rightCap, dst.top, rightCap, dst.height),
      paint,
    );
  }

  void _drawImageBoxFit(
    Canvas canvas,
    ui.Image image,
    Rect dst,
    BoxFit fit, {
    Alignment alignment = Alignment.center,
  }) {
    final inputSize = Size(image.width.toDouble(), image.height.toDouble());
    final fitted = applyBoxFit(fit, inputSize, dst.size);
    final srcRect = alignment.inscribe(
      fitted.source,
      Offset.zero & inputSize,
    );
    final dstRect = alignment.inscribe(fitted.destination, dst);
    canvas.drawImageRect(
      image,
      srcRect,
      dstRect,
      Paint()..filterQuality = FilterQuality.high,
    );
  }

  void _drawOutlinedText(
    Canvas canvas,
    String text, {
    Offset? center,
    Offset? rightTop,
    Offset? leftTop,
    required double fontSize,
    double maxWidth = double.infinity,
    required Color fillColor,
    required Color strokeColor,
    required double strokeWidth,
    FontWeight fontWeight = FontWeight.w700,
    bool useMaruFont = false,
  }) {
    final styleBuilder = useMaruFont ? _maruTextStyle : _painterTextStyle;
    final strokePainter = TextPainter(
      text: TextSpan(
        text: text,
        style: styleBuilder(
          fontSize: fontSize,
          fontWeight: fontWeight,
          foreground: Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..color = strokeColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    final fillPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: styleBuilder(
          color: fillColor,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: maxWidth);

    late Offset pos;
    if (center != null) {
      pos = Offset(
        center.dx - fillPainter.width / 2,
        center.dy - fillPainter.height / 2,
      );
    } else if (rightTop != null) {
      pos = Offset(rightTop.dx - fillPainter.width, rightTop.dy);
    } else {
      pos = leftTop ?? Offset.zero;
    }

    strokePainter.paint(canvas, pos);
    fillPainter.paint(canvas, pos);
  }

  TextStyle _painterTextStyle({
    required double fontSize,
    Color? color,
    FontWeight fontWeight = FontWeight.w700,
    double? height,
    List<Shadow>? shadows,
    Paint? foreground,
  }) {
    if (fontFamily == null) {
      return AppTheme.font(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: foreground == null ? color : null,
        height: height,
      ).copyWith(
        foreground: foreground,
        shadows: shadows,
      );
    }
    return TextStyle(
      color: foreground == null ? color : null,
      foreground: foreground,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      shadows: shadows,
      fontFamily: fontFamily,
      fontFamilyFallback: const [
        AppFontService.primaryFamily,
        AppFontService.cjkFamily,
      ],
      fontVariations: [FontVariation('wght', fontWeight.value.toDouble())],
    );
  }

  TextStyle _maruTextStyle({
    required double fontSize,
    Color? color,
    FontWeight fontWeight = FontWeight.w700,
    double? height,
    List<Shadow>? shadows,
    Paint? foreground,
  }) {
    final primary = maruFontFamily ?? fontFamily;
    if (primary == null) {
      return AppTheme.font(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: foreground == null ? color : null,
        height: height,
      ).copyWith(
        foreground: foreground,
        shadows: shadows,
      );
    }
    return TextStyle(
      color: foreground == null ? color : null,
      foreground: foreground,
      fontSize: fontSize,
      fontWeight: fontWeight,
      height: height,
      shadows: shadows,
      fontFamily: primary,
      fontFamilyFallback: [
        if (fontFamily != null && fontFamily != primary) fontFamily!,
        AppFontService.primaryFamily,
        AppFontService.cjkFamily,
      ],
      fontVariations: [FontVariation('wght', fontWeight.value.toDouble())],
    );
  }

  @override
  bool shouldRepaint(covariant _SubMonitorPainter old) {
    return old.config != config ||
        old.showOcclusionGuide != showOcclusionGuide ||
        old.fontFamily != fontFamily ||
        old.maruFontFamily != maruFontFamily ||
        old.cacheRevision != cacheRevision ||
        old.frameImage != frameImage ||
        old.plateImage != plateImage ||
        old.iconImage != iconImage ||
        old.jacketImage != jacketImage ||
        !mapEquals(old.charaImages, charaImages);
  }
}

int _ratingBgIndex(int rating) {
  if (rating >= 16000) return 12;
  if (rating >= 15000) return 11;
  if (rating >= 14500) return 10;
  if (rating >= 14000) return 9;
  if (rating >= 13000) return 8;
  if (rating >= 12000) return 7;
  if (rating >= 10000) return 6;
  if (rating >= 7000) return 5;
  if (rating >= 4000) return 4;
  if (rating >= 2000) return 3;
  if (rating >= 1000) return 2;
  return 1;
}

int? _ratingStarIndex(int rating) {
  if (rating >= 16750) return 4;
  if (rating >= 16500) return 3;
  if (rating >= 16250) return 2;
  if (rating >= 16000) return 1;
  if (rating >= 15750) return 4;
  if (rating >= 15500) return 3;
  if (rating >= 15250) return 2;
  if (rating >= 15000) return 1;
  if (rating >= 14750) return 2;
  if (rating >= 14500) return 1;
  if (rating >= 14250) return 2;
  if (rating >= 14000) return 1;
  return null;
}

String _achievementColorName(double achievement) {
  final scoreInt = (achievement * 10000).round();
  if (scoreInt <= 799999) return 'Blue';
  if (scoreInt <= 969999) return 'Red';
  return 'Gold';
}

Set<String> _achievementDigitSet(double achievement) {
  final scoreInt = (achievement * 10000).round().clamp(0, 9999999);
  final intStr = (scoreInt ~/ 10000).toString();
  final fracStr = (scoreInt % 10000).toString().padLeft(4, '0');
  return {...intStr.split(''), ...fracStr.split('')};
}

({List<String> digits, bool hasPlus, bool hasQuestion}) _parseLevelTokens(
  String raw,
  SubMonitorChartDifficulty diff,
) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return (
      digits: diff == SubMonitorChartDifficulty.utage ? const [] : const ['1', '4'],
      hasPlus: diff != SubMonitorChartDifficulty.utage,
      hasQuestion: diff == SubMonitorChartDifficulty.utage,
    );
  }
  if (trimmed.contains('?')) {
    final digits = RegExp(r'\d')
        .allMatches(trimmed)
        .map((m) => m.group(0)!)
        .toList();
    return (digits: digits, hasPlus: false, hasQuestion: true);
  }
  var hasPlus = trimmed.endsWith('+');
  final asDouble = double.tryParse(trimmed);
  late String intStr;
  if (asDouble != null && trimmed.contains('.')) {
    final floored = asDouble.floor();
    intStr = floored.toString();
    final tenths = ((asDouble - floored) * 10).round();
    if (tenths >= 6) hasPlus = true;
  } else {
    intStr = trimmed.replaceAll(RegExp(r'\D'), '');
    if (intStr.isEmpty) intStr = '13';
  }
  return (digits: intStr.split(''), hasPlus: hasPlus, hasQuestion: false);
}

double _starGaugeProgress(int p) {
  if (p >= 999) return 1.0;
  if (p < 9) return (p / 9.0).clamp(0.0, 1.0);
  if (p < 49) return ((p - 9) / (49 - 9)).clamp(0.0, 1.0);
  if (p < 99) return ((p - 49) / (99 - 49)).clamp(0.0, 1.0);
  if (p < 299) return ((p - 99) / (299 - 99)).clamp(0.0, 1.0);
  return ((p - 299) / (999 - 299)).clamp(0.0, 1.0);
}

String _toFullWidth(String input) {
  final buf = StringBuffer();
  for (final code in input.runes) {
    if (code == 0x20) {
      buf.writeCharCode(0x3000);
    } else if (code >= 0x21 && code <= 0x7E) {
      buf.writeCharCode(code + 0xFEE0);
    } else {
      buf.writeCharCode(code);
    }
  }
  return buf.toString();
}

const Map<String, Offset> _num26pGrid = {
  '0': Offset(0, 0),
  '1': Offset(1, 0),
  '2': Offset(2, 0),
  '3': Offset(3, 0),
  '4': Offset(0, 1),
  '5': Offset(1, 1),
  '6': Offset(2, 1),
  '7': Offset(3, 1),
  '8': Offset(0, 2),
  '9': Offset(1, 2),
};

const Map<int, Rect> _classGeom = {
  0: Rect.fromLTWH(335, 19, 69, 42),
  1: Rect.fromLTWH(335, 19, 69, 42),
  2: Rect.fromLTWH(335, 19, 69, 42),
  3: Rect.fromLTWH(335, 19, 69, 42),
  4: Rect.fromLTWH(335, 19, 69, 42),
  5: Rect.fromLTWH(330, 17, 77, 46),
  6: Rect.fromLTWH(330, 17, 77, 46),
  7: Rect.fromLTWH(330, 18, 77, 46),
  8: Rect.fromLTWH(330, 17, 77, 46),
  9: Rect.fromLTWH(330, 17, 77, 46),
  10: Rect.fromLTWH(328, 14, 85, 57),
  11: Rect.fromLTWH(328, 14, 85, 58),
  12: Rect.fromLTWH(328, 14, 85, 57),
  13: Rect.fromLTWH(328, 14, 85, 58),
  14: Rect.fromLTWH(328, 14, 85, 58),
  15: Rect.fromLTWH(319, 12, 100, 61),
  16: Rect.fromLTWH(319, 12, 100, 61),
  17: Rect.fromLTWH(319, 12, 100, 61),
  18: Rect.fromLTWH(319, 12, 100, 61),
  19: Rect.fromLTWH(319, 12, 100, 61),
  20: Rect.fromLTWH(319, 9, 104, 65),
  21: Rect.fromLTWH(316, 9, 107, 65),
  22: Rect.fromLTWH(316, 9, 107, 65),
  23: Rect.fromLTWH(317, 9, 106, 65),
  24: Rect.fromLTWH(317, 9, 105, 65),
  25: Rect.fromLTWH(315, 9, 108, 65),
};

Offset _daniPosition(int daniRank) {
  if (daniRank == 0) return const Offset(325, 70);
  if (daniRank >= 1 && daniRank <= 5) return const Offset(326, 70);
  if (daniRank >= 6 && daniRank <= 11) return const Offset(323, 70);
  if (daniRank >= 12 && daniRank <= 21) return const Offset(326, 70);
  return const Offset(323, 70);
}

ImageProvider _lxnsProvider(String rawUrl) => CachedNetworkImageProvider(
      collectionAssetProxyUrl(rawUrl),
      cacheKey: collectionAssetCacheKey(rawUrl),
      cacheManager: lxnsAssetCacheManager,
    );
