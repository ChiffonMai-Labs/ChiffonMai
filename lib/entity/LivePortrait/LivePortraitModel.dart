import 'dart:math' as math;

/// 动态立绘动画包协议标识（独立原创格式，详见 docs/development/live-portrait-format.md）。
const String kLivePortraitSchema = 'chiffon-motion/1';
const String kLivePortraitVoiceSchema = 'chiffon-voice/1';
const String kLivePortraitCatalogSchema = 'chiffon-motion-catalog/1';

/// 画布包围盒定义（使用 Flutter 2D 坐标系：Y 轴向下）。
class LivePortraitCanvas {
  final double left;
  final double top;
  final double width;
  final double height;

  const LivePortraitCanvas({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
  });

  static const defaultCanvas = LivePortraitCanvas(
    left: -256,
    top: -256,
    width: 512,
    height: 512,
  );

  factory LivePortraitCanvas.fromJson(Map<String, dynamic>? json) {
    if (json == null) return defaultCanvas;
    final w = _toFiniteDouble(json['width'], 512);
    final h = _toFiniteDouble(json['height'], 512);
    return LivePortraitCanvas(
      left: _toFiniteDouble(json['left'], -w / 2),
      top: _toFiniteDouble(json['top'], -h / 2),
      width: w > 1 ? w : 512,
      height: h > 1 ? h : 512,
    );
  }

  Map<String, dynamic> toJson() => {
        'left': left,
        'top': top,
        'width': width,
        'height': height,
      };
}

/// 图层混合模式。
enum LivePortraitBlendMode {
  normal,
  add;

  static LivePortraitBlendMode fromJson(Object? raw) =>
      raw?.toString() == 'add' ? LivePortraitBlendMode.add : LivePortraitBlendMode.normal;
}

/// 单个层级节点的初始变换与视觉属性。
class LivePortraitNode {
  final int id;
  final int parent;
  final String name;
  final double x;
  final double y;
  final double rotDeg;
  final double sx;
  final double sy;
  final double w;
  final double h;
  final double px;
  final double py;
  final bool visible;
  final double opacity;
  final double r;
  final double g;
  final double b;
  final LivePortraitBlendMode blend;
  final bool keepAspect;
  final String? image;
  final List<String> variants;
  final int variantIndex;

  const LivePortraitNode({
    required this.id,
    this.parent = -1,
    this.name = '',
    this.x = 0,
    this.y = 0,
    this.rotDeg = 0,
    this.sx = 1,
    this.sy = 1,
    this.w = 0,
    this.h = 0,
    this.px = 0.5,
    this.py = 0.5,
    this.visible = true,
    this.opacity = 1,
    this.r = 1,
    this.g = 1,
    this.b = 1,
    this.blend = LivePortraitBlendMode.normal,
    this.keepAspect = false,
    this.image,
    this.variants = const [],
    this.variantIndex = 0,
  });

  factory LivePortraitNode.fromJson(Map<String, dynamic> json, int fallbackId) {
    final rawVariants = json['variants'];
    final variants = rawVariants is List
        ? rawVariants
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    final rawImage = json['image']?.toString().trim();
    return LivePortraitNode(
      id: (json['id'] as num?)?.toInt() ?? fallbackId,
      parent: (json['parent'] as num?)?.toInt() ?? -1,
      name: (json['name'] ?? '').toString(),
      x: _toFiniteDouble(json['x'], 0),
      y: _toFiniteDouble(json['y'], 0),
      rotDeg: _toFiniteDouble(json['rotDeg'], 0),
      sx: _toFiniteDouble(json['sx'], 1),
      sy: _toFiniteDouble(json['sy'], 1),
      w: _toFiniteDouble(json['w'], 0),
      h: _toFiniteDouble(json['h'], 0),
      px: _toFiniteDouble(json['px'], 0.5),
      py: _toFiniteDouble(json['py'], 0.5),
      visible: json['visible'] != false,
      opacity: _toFiniteDouble(json['opacity'], 1).clamp(0.0, 1.0),
      r: _toFiniteDouble(json['r'], 1).clamp(0.0, 1.0),
      g: _toFiniteDouble(json['g'], 1).clamp(0.0, 1.0),
      b: _toFiniteDouble(json['b'], 1).clamp(0.0, 1.0),
      blend: LivePortraitBlendMode.fromJson(json['blend']),
      keepAspect: json['keepAspect'] == true,
      image: rawImage != null && rawImage.isNotEmpty ? rawImage : null,
      variants: variants,
      variantIndex: (json['variantIndex'] as num?)?.toInt() ?? 0,
    );
  }

  /// 模型实际引用到的全部贴图相对路径。
  Iterable<String> get referencedImages sync* {
    if (image != null && image!.isNotEmpty) yield image!;
    yield* variants;
  }
}

/// 关键帧插值模式。
enum LivePortraitTrackMode {
  linear,
  step;

  static LivePortraitTrackMode fromJson(Object? raw) =>
      raw?.toString() == 'step' ? LivePortraitTrackMode.step : LivePortraitTrackMode.linear;
}

/// 动画轨道可驱动的节点属性。
enum LivePortraitTrackProp {
  x('x'),
  y('y'),
  rotDeg('rotDeg'),
  sx('sx'),
  sy('sy'),
  w('w'),
  h('h'),
  visible('visible'),
  opacity('opacity'),
  r('r'),
  g('g'),
  b('b'),
  variantIndex('variantIndex');

  final String key;
  const LivePortraitTrackProp(this.key);

  static LivePortraitTrackProp? tryParse(Object? raw) {
    final text = raw?.toString();
    for (final value in values) {
      if (value.key == text) return value;
    }
    return null;
  }
}

/// 单属性关键帧轨道，支持 O(log N) 二分采样。
class LivePortraitTrack {
  final int nodeId;
  final LivePortraitTrackProp prop;
  final LivePortraitTrackMode mode;
  final List<double> times;
  final List<double> values;

  const LivePortraitTrack({
    required this.nodeId,
    required this.prop,
    required this.mode,
    required this.times,
    required this.values,
  });

  static LivePortraitTrack? tryFromJson(Map<String, dynamic> json) {
    final nodeId = (json['nodeId'] as num?)?.toInt();
    final prop = LivePortraitTrackProp.tryParse(json['prop']);
    final rawTimes = json['times'];
    final rawValues = json['values'];
    if (nodeId == null ||
        prop == null ||
        rawTimes is! List ||
        rawValues is! List ||
        rawTimes.isEmpty ||
        rawTimes.length != rawValues.length) {
      return null;
    }
    final times = <double>[];
    final values = <double>[];
    for (var i = 0; i < rawTimes.length; i++) {
      final t = _toFiniteDouble(rawTimes[i], double.nan);
      final v = _toFiniteDouble(rawValues[i], double.nan);
      if (t.isNaN || v.isNaN) return null;
      times.add(t);
      values.add(v);
    }
    return LivePortraitTrack(
      nodeId: nodeId,
      prop: prop,
      mode: LivePortraitTrackMode.fromJson(json['mode']),
      times: List<double>.unmodifiable(times),
      values: List<double>.unmodifiable(values),
    );
  }

  /// 在给定时间点求值（超出范围时钳制到首尾关键帧）。
  double evaluate(double time) {
    final count = times.length;
    if (count == 1 || time <= times[0]) return values[0];
    if (time >= times[count - 1]) return values[count - 1];

    var low = 0;
    var high = count - 1;
    while (low + 1 < high) {
      final mid = (low + high) >> 1;
      if (times[mid] <= time) {
        low = mid;
      } else {
        high = mid;
      }
    }
    if (mode == LivePortraitTrackMode.step ||
        prop == LivePortraitTrackProp.visible ||
        prop == LivePortraitTrackProp.variantIndex) {
      return values[low];
    }
    final span = times[high] - times[low];
    if (span <= 1e-6) return values[low];
    final ratio = ((time - times[low]) / span).clamp(0.0, 1.0);
    return values[low] + (values[high] - values[low]) * ratio;
  }
}

/// 单条动画片段。
class LivePortraitClip {
  final String name;
  final double duration;
  final bool loop;
  final List<LivePortraitTrack> tracks;

  const LivePortraitClip({
    required this.name,
    required this.duration,
    required this.loop,
    required this.tracks,
  });

  factory LivePortraitClip.fromJson(Map<String, dynamic> json) {
    final rawTracks = json['tracks'] as List? ?? const [];
    final tracks = <LivePortraitTrack>[];
    for (final entry in rawTracks) {
      if (entry is Map) {
        final parsed = LivePortraitTrack.tryFromJson(
          Map<String, dynamic>.from(entry),
        );
        if (parsed != null) tracks.add(parsed);
      }
    }
    return LivePortraitClip(
      name: (json['name'] ?? '').toString().trim(),
      duration: math.max(0.0, _toFiniteDouble(json['duration'], 0)),
      loop: json['loop'] == true,
      tracks: List<LivePortraitTrack>.unmodifiable(tracks),
    );
  }
}

/// 面向玩家展示的语义化动作分类（自动将机台 `Navi_Fun_Start/Loop/End` 归并为单一互动）。
enum LivePortraitSemanticAction { idle, welcome, fun, sad }

/// 单个语音编号条目及其候选音频文件列表。
class LivePortraitVoiceCue {
  final String cueId;
  final List<String> files;

  const LivePortraitVoiceCue({
    required this.cueId,
    required this.files,
  });
}

/// 完整的动态立绘模型。
class LivePortraitModel {
  final String schema;
  final String id;
  final String displayName;
  final LivePortraitCanvas canvas;
  final String defaultClip;
  final List<LivePortraitNode> nodes;
  final List<LivePortraitClip> clips;

  const LivePortraitModel({
    required this.schema,
    required this.id,
    required this.displayName,
    required this.canvas,
    required this.defaultClip,
    required this.nodes,
    required this.clips,
  });

  factory LivePortraitModel.fromJson(Map<String, dynamic> json) {
    final schema = (json['schema'] ?? '').toString().trim();
    if (schema != kLivePortraitSchema) {
      throw FormatException('不支持的立绘包格式版本：$schema');
    }
    final rawId = (json['id'] ?? '').toString().trim();
    if (rawId.isEmpty) {
      throw const FormatException('立绘包缺少 id 字段');
    }
    final rawNodes = json['nodes'];
    if (rawNodes is! List || rawNodes.isEmpty) {
      throw const FormatException('立绘包不包含任何图层节点');
    }
    final nodes = <LivePortraitNode>[];
    for (var i = 0; i < rawNodes.length; i++) {
      final entry = rawNodes[i];
      if (entry is! Map) {
        throw const FormatException('立绘包存在无效节点定义');
      }
      nodes.add(
        LivePortraitNode.fromJson(Map<String, dynamic>.from(entry), i),
      );
    }
    final idSet = {for (final n in nodes) n.id};
    for (final node in nodes) {
      if (node.parent != -1 && !idSet.contains(node.parent)) {
        throw FormatException('节点 ${node.id} 的父节点 ${node.parent} 不存在');
      }
    }
    final rawClips = json['clips'] as List? ?? const [];
    final clips = <LivePortraitClip>[];
    for (final entry in rawClips) {
      if (entry is Map) {
        final clip = LivePortraitClip.fromJson(Map<String, dynamic>.from(entry));
        if (clip.name.isNotEmpty) clips.add(clip);
      }
    }
    final requestedDefault = (json['defaultClip'] ?? '').toString().trim();
    final defaultClip = requestedDefault.isNotEmpty &&
            clips.any((c) => c.name == requestedDefault)
        ? requestedDefault
        : (clips.isNotEmpty ? clips.first.name : '');
    final rawName = (json['displayName'] ?? '').toString().trim();
    return LivePortraitModel(
      schema: schema,
      id: rawId,
      displayName: rawName.isEmpty ? rawId : rawName,
      canvas: LivePortraitCanvas.fromJson(
        json['canvas'] is Map
            ? Map<String, dynamic>.from(json['canvas'] as Map)
            : null,
      ),
      defaultClip: defaultClip,
      nodes: List<LivePortraitNode>.unmodifiable(nodes),
      clips: List<LivePortraitClip>.unmodifiable(clips),
    );
  }

  /// 按名称查找动作片段。
  LivePortraitClip? clipByName(String? name) {
    if (name == null || name.isEmpty) return null;
    for (final clip in clips) {
      if (clip.name == name) return clip;
    }
    return null;
  }

  /// 非默认待机的互动动作列表。
  List<LivePortraitClip> get actionClips =>
      clips.where((c) => c.name != defaultClip).toList(growable: false);

  /// 将原始动作名映射为语义动作分类；自定义动作返回 null。
  LivePortraitSemanticAction? semanticActionForClip(String? clipName) {
    if (clipName == null || clipName.isEmpty) return null;
    if (clipName == defaultClip ||
        clipName == 'Navi_Default' ||
        clipName == 'Default') {
      return LivePortraitSemanticAction.idle;
    }
    final lower = clipName.toLowerCase();
    if (lower.startsWith('navi_welcom')) {
      return LivePortraitSemanticAction.welcome;
    }
    if (lower.startsWith('navi_fun')) {
      return LivePortraitSemanticAction.fun;
    }
    if (lower.startsWith('navi_sad')) {
      return LivePortraitSemanticAction.sad;
    }
    return null;
  }

  /// 查找指定语义动作对应的主片段名。
  LivePortraitClip? clipForSemanticAction(LivePortraitSemanticAction action) {
    return switch (action) {
      LivePortraitSemanticAction.idle =>
        clipByName(defaultClip) ??
            clipByName('Navi_Default') ??
            clipByName('Default'),
      LivePortraitSemanticAction.welcome => clips
          .where((c) => c.name.toLowerCase().startsWith('navi_welcom'))
          .firstOrNull,
      LivePortraitSemanticAction.fun =>
        clipByName('Navi_Fun_Start') ??
            clipByName('Navi_Fun_Loop_01') ??
            clips
                .where((c) => c.name.toLowerCase().startsWith('navi_fun'))
                .firstOrNull,
      LivePortraitSemanticAction.sad =>
        clipByName('Navi_Sad_01') ??
            clipByName('Navi_Sad_02') ??
            clips
                .where((c) => c.name.toLowerCase().startsWith('navi_sad'))
                .firstOrNull,
    };
  }

  /// 当前模型拥有的语义动作列表（顺序固定，合并 Fun 三段式状态）。
  List<LivePortraitSemanticAction> get availableSemanticActions {
    final result = <LivePortraitSemanticAction>[];
    for (final action in LivePortraitSemanticAction.values) {
      if (clipForSemanticAction(action) != null) {
        result.add(action);
      }
    }
    return result;
  }

  /// 不属于内置待机/欢迎/开心/难过语义的额外自定义动作（兼容第三方导入包）。
  List<LivePortraitClip> get customClips => clips
      .where((c) => semanticActionForClip(c.name) == null)
      .toList(growable: false);

  /// 去重后的全部贴图相对路径。
  Set<String> get allImagePaths => {
        for (final node in nodes) ...node.referencedImages,
      };
}

/// 动画包来源分类。
enum LivePortraitPackSource {
  builtinDemo('builtin'),
  localImport('local'),
  remoteCache('remote');

  final String key;
  const LivePortraitPackSource(this.key);

  static LivePortraitPackSource fromKey(String? raw) => switch (raw) {
        'local' => LivePortraitPackSource.localImport,
        'remote' => LivePortraitPackSource.remoteCache,
        _ => LivePortraitPackSource.builtinDemo,
      };
}

/// 单条语音台词的日语原文与中文翻译。
class LivePortraitVoiceTranscript {
  final String ja;
  final String zh;

  const LivePortraitVoiceTranscript({
    required this.ja,
    required this.zh,
  });

  bool get isNotEmpty => ja.isNotEmpty || zh.isNotEmpty;
}

/// 独立互动语音包清单（`voices.json`），兼容老格式并解析完整 `cues` 与可选 `transcripts` 字典。
class LivePortraitVoicePack {
  final String schema;
  final String id;
  final String displayName;
  final Map<String, List<String>> clips;
  final List<String> tap;
  final Map<String, List<String>> cues;
  final Map<String, LivePortraitVoiceTranscript> transcripts;

  const LivePortraitVoicePack({
    required this.schema,
    required this.id,
    required this.displayName,
    this.clips = const {},
    this.tap = const [],
    this.cues = const {},
    this.transcripts = const {},
  });

  factory LivePortraitVoicePack.fromJson(Map<String, dynamic> json) {
    final schema = (json['schema'] ?? '').toString().trim();
    if (schema != kLivePortraitVoiceSchema) {
      throw FormatException('不支持的语音包格式版本：$schema');
    }
    Map<String, List<String>> parseListMap(Object? rawMap) {
      final out = <String, List<String>>{};
      if (rawMap is! Map) return out;
      for (final entry in rawMap.entries) {
        final key = entry.key.toString().trim();
        if (key.isEmpty || entry.value is! List) continue;
        final items = (entry.value as List)
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
        if (items.isNotEmpty) out[key] = items;
      }
      return out;
    }

    final clips = parseListMap(json['clips']);
    final cues = parseListMap(json['cues']);
    final transcripts = <String, LivePortraitVoiceTranscript>{};
    final rawTranscripts = json['transcripts'];
    if (rawTranscripts is Map) {
      for (final entry in rawTranscripts.entries) {
        final key = _normalizeVoicePath(entry.key.toString());
        if (key.isEmpty || entry.value is! Map) continue;
        final map = entry.value as Map;
        final ja = (map['ja'] ?? '').toString().trim();
        final zh = (map['zh'] ?? '').toString().trim();
        if (ja.isNotEmpty || zh.isNotEmpty) {
          transcripts[key] = LivePortraitVoiceTranscript(ja: ja, zh: zh);
        }
      }
    }
    final rawTap = json['tap'];
    final tap = rawTap is List
        ? rawTap
            .map((e) => e?.toString().trim() ?? '')
            .where((e) => e.isNotEmpty)
            .toList(growable: false)
        : const <String>[];
    final id = (json['id'] ?? '').toString().trim();
    final rawName = (json['displayName'] ?? '').toString().trim();
    return LivePortraitVoicePack(
      schema: schema,
      id: id,
      displayName: rawName.isEmpty ? id : rawName,
      clips: Map<String, List<String>>.unmodifiable(clips),
      tap: List<String>.unmodifiable(tap),
      cues: Map<String, List<String>>.unmodifiable(cues),
      transcripts: Map<String, LivePortraitVoiceTranscript>.unmodifiable(
        transcripts,
      ),
    );
  }

  static String _normalizeVoicePath(String raw) {
    final trimmed = raw.trim().replaceAll('\\', '/');
    return trimmed.startsWith('./') ? trimmed.substring(2) : trimmed;
  }

  /// 查询指定音频相对路径对应的日语原文与中文翻译。
  LivePortraitVoiceTranscript? transcriptFor(String? relativePath) {
    if (relativePath == null || relativePath.isEmpty || transcripts.isEmpty) {
      return null;
    }
    return transcripts[_normalizeVoicePath(relativePath)];
  }

  /// 按编号排序的全部可用语音条目。
  List<LivePortraitVoiceCue> get allCues {
    final keys = cues.keys.toList()..sort();
    return [
      for (final k in keys)
        if (cues[k]!.isNotEmpty)
          LivePortraitVoiceCue(cueId: k, files: cues[k]!),
    ];
  }

  /// 解锁后的全部去重互动语音候选（整合 tap、clips 与 cues 全量台词）。
  List<String> get richInteractionCandidates {
    final seen = <String>{};
    final out = <String>[];
    void addAll(Iterable<String> list) {
      for (final item in list) {
        if (item.isNotEmpty && seen.add(item)) out.add(item);
      }
    }

    addAll(tap);
    for (final list in clips.values) {
      addAll(list);
    }
    final cueKeys = cues.keys.toList()..sort();
    for (final k in cueKeys) {
      addAll(cues[k]!);
    }
    return out;
  }

  /// 按台词文本去重后的互动语音候选：避免同一句话因对应多个 cue 文件而在一轮内重复播放。
  List<String> get distinctInteractionCandidates {
    final base = richInteractionCandidates;
    if (transcripts.isEmpty || base.length <= 1) return base;
    final seenJa = <String>{};
    final out = <String>[];
    for (final path in base) {
      final text = transcriptFor(path)?.ja.trim() ?? '';
      if (text.isEmpty) {
        out.add(path);
        continue;
      }
      final key = text
          .replaceAll(RegExp(r'[\s。、！？!?…ー～〜・.]+'), '')
          .toLowerCase();
      if (key.isEmpty || seenJa.add(key)) {
        out.add(path);
      }
    }
    return out.isNotEmpty ? out : base;
  }

  /// 去重后的全部音频总数量。
  int get totalVoiceCount => allAudioPaths.length;

  /// 获取指定动作对应的候选音频相对路径：
  /// 欢迎优先取专属登场语音，其余互动解锁全部可用台词池。
  List<String> candidatesForClip(String? clipName) {
    if (clipName != null && clipName.isNotEmpty) {
      final lower = clipName.toLowerCase();
      if (lower.startsWith('navi_welcom')) {
        final matched = clips[clipName];
        if (matched != null && matched.isNotEmpty) return matched;
        final greet = cues['VO_000265'];
        if (greet != null && greet.isNotEmpty) return greet;
      }
      if (lower.startsWith('navi_sad')) {
        final matched = clips[clipName];
        if (matched != null && matched.isNotEmpty) return matched;
        // 难过动作没有专属语音时保持静默，绝不回落到开心/通用台词池。
        return const [];
      }
      if (lower.startsWith('navi_fun')) {
        final rich = richInteractionCandidates;
        if (rich.isNotEmpty) return rich;
        final matched = clips[clipName];
        if (matched != null && matched.isNotEmpty) return matched;
      }
      final exact = clips[clipName];
      if (exact != null && exact.isNotEmpty && cues.isEmpty) return exact;
    }
    final rich = richInteractionCandidates;
    return rich.isNotEmpty ? rich : tap;
  }

  /// 去重后的全部音频相对路径。
  Set<String> get allAudioPaths => {
        for (final list in clips.values) ...list,
        for (final list in cues.values) ...list,
        ...tap,
      };
}

/// 本地已安装动画包的元数据。
class LivePortraitPackMeta {
  final String id;
  final String displayName;
  final int? partnerId;
  final LivePortraitPackSource source;
  final String version;
  final int sizeBytes;
  final String directoryPath;
  final String? previewPath;
  final String? voiceVersion;
  final String? voiceDirectoryPath;
  final int voiceSizeBytes;
  final DateTime installedAt;

  const LivePortraitPackMeta({
    required this.id,
    required this.displayName,
    this.partnerId,
    required this.source,
    this.version = '1',
    this.sizeBytes = 0,
    required this.directoryPath,
    this.previewPath,
    this.voiceVersion,
    this.voiceDirectoryPath,
    this.voiceSizeBytes = 0,
    required this.installedAt,
  });

  bool get hasVoice =>
      voiceDirectoryPath != null && voiceDirectoryPath!.isNotEmpty;

  int get totalSizeBytes => sizeBytes + voiceSizeBytes;

  LivePortraitPackMeta copyWith({
    int? partnerId,
  }) =>
      LivePortraitPackMeta(
        id: id,
        displayName: displayName,
        partnerId: partnerId ?? this.partnerId,
        source: source,
        version: version,
        sizeBytes: sizeBytes,
        directoryPath: directoryPath,
        previewPath: previewPath,
        voiceVersion: voiceVersion,
        voiceDirectoryPath: voiceDirectoryPath,
        voiceSizeBytes: voiceSizeBytes,
        installedAt: installedAt,
      );

  factory LivePortraitPackMeta.fromJson(Map<String, dynamic> json) =>
      LivePortraitPackMeta(
        id: (json['id'] ?? '').toString(),
        displayName: (json['displayName'] ?? '').toString(),
        partnerId: (json['partnerId'] as num?)?.toInt(),
        source: LivePortraitPackSource.fromKey(json['source']?.toString()),
        version: (json['version'] ?? '1').toString(),
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        directoryPath: (json['directoryPath'] ?? '').toString(),
        previewPath: json['previewPath']?.toString(),
        voiceVersion: json['voiceVersion']?.toString(),
        voiceDirectoryPath: json['voiceDirectoryPath']?.toString(),
        voiceSizeBytes: (json['voiceSizeBytes'] as num?)?.toInt() ?? 0,
        installedAt:
            DateTime.tryParse((json['installedAt'] ?? '').toString()) ??
                DateTime.now(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        if (partnerId != null) 'partnerId': partnerId,
        'source': source.key,
        'version': version,
        'sizeBytes': sizeBytes,
        'directoryPath': directoryPath,
        if (previewPath != null) 'previewPath': previewPath,
        if (voiceVersion != null) 'voiceVersion': voiceVersion,
        if (voiceDirectoryPath != null)
          'voiceDirectoryPath': voiceDirectoryPath,
        if (voiceSizeBytes > 0) 'voiceSizeBytes': voiceSizeBytes,
        'installedAt': installedAt.toIso8601String(),
      };
}

/// 远端 `catalog.json` 中的单个可下载立绘条目。
class LivePortraitRemoteEntry {
  final String id;
  final String displayName;
  final int? partnerId;
  final String version;
  final String archiveUrl;
  final String? previewUrl;
  final int sizeBytes;
  final String? voiceVersion;
  final String? voiceArchiveUrl;
  final int voiceSizeBytes;

  const LivePortraitRemoteEntry({
    required this.id,
    required this.displayName,
    this.partnerId,
    required this.version,
    required this.archiveUrl,
    this.previewUrl,
    this.sizeBytes = 0,
    this.voiceVersion,
    this.voiceArchiveUrl,
    this.voiceSizeBytes = 0,
  });

  bool get hasVoice =>
      voiceArchiveUrl != null && voiceArchiveUrl!.isNotEmpty;

  int get totalSizeBytes => sizeBytes + voiceSizeBytes;
}

double _toFiniteDouble(Object? raw, double fallback) {
  if (raw is num) {
    final value = raw.toDouble();
    return value.isFinite ? value : fallback;
  }
  final parsed = double.tryParse(raw?.toString() ?? '');
  return (parsed != null && parsed.isFinite) ? parsed : fallback;
}
