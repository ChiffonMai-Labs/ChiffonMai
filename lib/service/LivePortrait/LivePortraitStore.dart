import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../constant/CacheKeyConstant.dart';
import '../../entity/LivePortrait/LivePortraitModel.dart';
import '../../utils/ApiClient.dart';
import '../../utils/AppError.dart';
import '../../utils/AppTaskActivity.dart';
import '../../widgets/LivePortraitPlayer.dart';
import '../AWMC/AwmcCabinetData.dart';

/// 首页看板搭档展示来源模式。
enum LivePortraitHomePartnerMode {
  manual('manual'),
  followEquipped('follow_equipped'),
  rotateOwned('rotate_owned');

  final String key;
  const LivePortraitHomePartnerMode(this.key);

  static LivePortraitHomePartnerMode fromKey(String? raw) => switch (raw) {
        'follow_equipped' => LivePortraitHomePartnerMode.followEquipped,
        'rotate_owned' => LivePortraitHomePartnerMode.rotateOwned,
        _ => LivePortraitHomePartnerMode.manual,
      };
}

/// 首页看板搭档三种展示样式（默认沉浸舞台 + 上拉抽屉）。
enum LivePortraitHomeStyle {
  stageDrawer('stage_drawer'),
  fullscreenHud('fullscreen_hud'),
  heroHeader('hero_header');

  final String key;
  const LivePortraitHomeStyle(this.key);

  static LivePortraitHomeStyle fromKey(String? raw) => switch (raw) {
        'fullscreen_hud' => LivePortraitHomeStyle.fullscreenHud,
        'hero_header' => LivePortraitHomeStyle.heroHeader,
        _ => LivePortraitHomeStyle.stageDrawer,
      };
}

/// 首页看板搭档实时配置状态（默认关闭）。
@immutable
class LivePortraitCompanionState {
  final bool enabled;
  final String? selectedId;
  final bool voiceEnabled;
  final LivePortraitHomeStyle homeStyle;
  final LivePortraitHomePartnerMode homePartnerMode;
  final int revision;

  const LivePortraitCompanionState({
    this.enabled = false,
    this.selectedId,
    this.voiceEnabled = true,
    this.homeStyle = LivePortraitHomeStyle.stageDrawer,
    this.homePartnerMode = LivePortraitHomePartnerMode.manual,
    this.revision = 0,
  });

  LivePortraitCompanionState copyWith({
    bool? enabled,
    String? selectedId,
    bool clearSelectedId = false,
    bool? voiceEnabled,
    LivePortraitHomeStyle? homeStyle,
    LivePortraitHomePartnerMode? homePartnerMode,
    int? revision,
  }) =>
      LivePortraitCompanionState(
        enabled: enabled ?? this.enabled,
        selectedId: clearSelectedId ? null : (selectedId ?? this.selectedId),
        voiceEnabled: voiceEnabled ?? this.voiceEnabled,
        homeStyle: homeStyle ?? this.homeStyle,
        homePartnerMode: homePartnerMode ?? this.homePartnerMode,
        revision: revision ?? this.revision,
      );
}

/// 动态立绘包本地存储与远端按需下载服务（支持动图包 + 独立音频包增量缓存）。
class LivePortraitStore {
  LivePortraitStore._();

  static final LivePortraitStore instance = LivePortraitStore._();

  /// 首页看板搭档共享状态：开关、当前搭档 ID 与语音开关变更都会即时通知首页与设置页。
  final ValueNotifier<LivePortraitCompanionState> companionNotifier =
      ValueNotifier(const LivePortraitCompanionState());

  String? _lastRotatedId;

  static const int maxZipEntries = 300;
  static const int maxUncompressedBytes = 64 * 1024 * 1024;
  static const int maxVoiceUncompressedBytes = 32 * 1024 * 1024;
  static const int maxArchiveBytes = 64 * 1024 * 1024;
  static const Set<String> _allowedImageExts = {
    '.webp',
    '.png',
    '.jpg',
    '.jpeg',
  };
  static const Set<String> _allowedAudioExts = {
    '.wav',
    '.ogg',
    '.mp3',
    '.m4a',
  };

  Future<Directory> _rootDir() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory(p.join(support.path, 'live_portraits'));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// 读取用户自定义远端目录地址（未设置时返回空字符串）。
  Future<String> loadCustomCatalogUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(CacheKeyConstant.livePortraitCatalogUrl)?.trim() ??
        '';
  }

  /// 读取当前生效的远端目录地址：自定义优先，否则默认指向自家服务端目录。
  Future<String> loadCatalogUrl() async {
    final custom = await loadCustomCatalogUrl();
    return custom.isNotEmpty ? custom : ApiUrls.LivePortraitsCatalogUrl;
  }

  /// 保存自定义远端目录地址；留空表示恢复默认服务端地址。
  Future<void> saveCatalogUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isNotEmpty) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
        throw const FormatException('资源目录地址必须为有效的 https:// 链接');
      }
    }
    final prefs = await SharedPreferences.getInstance();
    if (trimmed.isEmpty) {
      await prefs.remove(CacheKeyConstant.livePortraitCatalogUrl);
    } else {
      await prefs.setString(CacheKeyConstant.livePortraitCatalogUrl, trimmed);
    }
  }

  Future<bool> loadHomeCompanionEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(CacheKeyConstant.livePortraitHomeCompanion) ?? false;
  }

  Future<void> saveHomeCompanionEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(CacheKeyConstant.livePortraitHomeCompanion, enabled);
    final cur = companionNotifier.value;
    companionNotifier.value = cur.copyWith(
      enabled: enabled,
      revision: cur.revision + 1,
    );
  }

  Future<LivePortraitHomeStyle> loadHomeStyle() async {
    final prefs = await SharedPreferences.getInstance();
    return LivePortraitHomeStyle.fromKey(
      prefs.getString(CacheKeyConstant.livePortraitHomeStyle),
    );
  }

  Future<void> saveHomeStyle(LivePortraitHomeStyle style) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(CacheKeyConstant.livePortraitHomeStyle, style.key);
    final cur = companionNotifier.value;
    companionNotifier.value = cur.copyWith(
      homeStyle: style,
      revision: cur.revision + 1,
    );
  }

  Future<LivePortraitHomePartnerMode> loadHomePartnerMode() async {
    final prefs = await SharedPreferences.getInstance();
    return LivePortraitHomePartnerMode.fromKey(
      prefs.getString(CacheKeyConstant.livePortraitHomePartnerMode),
    );
  }

  Future<void> saveHomePartnerMode(LivePortraitHomePartnerMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      CacheKeyConstant.livePortraitHomePartnerMode,
      mode.key,
    );
    final cur = companionNotifier.value;
    companionNotifier.value = cur.copyWith(
      homePartnerMode: mode,
      revision: cur.revision + 1,
    );
  }

  /// 一次性加载首页看板搭档开关、选中立绘、语音开关、展示样式与搭档来源模式并同步通知监听者。
  Future<LivePortraitCompanionState> loadCompanionState() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled =
        prefs.getBool(CacheKeyConstant.livePortraitHomeCompanion) ?? false;
    final rawSelected =
        prefs.getString(CacheKeyConstant.livePortraitSelectedId)?.trim();
    final selectedId =
        (rawSelected == null || rawSelected.isEmpty) ? null : rawSelected;
    final voiceEnabled =
        prefs.getBool(CacheKeyConstant.livePortraitVoiceEnabled) ?? true;
    final homeStyle = LivePortraitHomeStyle.fromKey(
      prefs.getString(CacheKeyConstant.livePortraitHomeStyle),
    );
    final homePartnerMode = LivePortraitHomePartnerMode.fromKey(
      prefs.getString(CacheKeyConstant.livePortraitHomePartnerMode),
    );
    final next = LivePortraitCompanionState(
      enabled: enabled,
      selectedId: selectedId,
      voiceEnabled: voiceEnabled,
      homeStyle: homeStyle,
      homePartnerMode: homePartnerMode,
      revision: companionNotifier.value.revision + 1,
    );
    companionNotifier.value = next;
    return next;
  }

  /// 根据首页搭档来源模式解析实际展示的本地立绘包。
  Future<LivePortraitPackMeta?> resolveHomePack(
    LivePortraitCompanionState state, {
    AwmcPartnerOwnershipState? ownership,
    int? randomSeed,
  }) async {
    final installed = await listInstalledPacks();
    LivePortraitPackMeta? fallbackManual() =>
        installed.where((e) => e.id == state.selectedId).firstOrNull;

    if (state.homePartnerMode == LivePortraitHomePartnerMode.manual) {
      return fallbackManual();
    }

    final own = ownership ?? await AwmcCabinetData.loadPartnerOwnershipState();
    if (state.homePartnerMode == LivePortraitHomePartnerMode.followEquipped) {
      final equippedId = own.equippedPartnerId;
      if (equippedId != null && equippedId > 0) {
        final matched =
            installed.where((e) => e.partnerId == equippedId).firstOrNull;
        if (matched != null) return matched;
      }
      return fallbackManual();
    }

    final ownedInstalled = installed
        .where((e) => own.isOwned(e.partnerId))
        .toList(growable: false);
    if (ownedInstalled.isEmpty) return fallbackManual();
    if (ownedInstalled.length == 1) {
      _lastRotatedId = ownedInstalled.first.id;
      return ownedInstalled.first;
    }

    final candidates = randomSeed == null && _lastRotatedId != null
        ? ownedInstalled
            .where((e) => e.id != _lastRotatedId)
            .toList(growable: false)
        : ownedInstalled;
    final pool = candidates.isNotEmpty ? candidates : ownedInstalled;
    final picked = pool[math.Random(randomSeed).nextInt(pool.length)];
    if (randomSeed == null) {
      _lastRotatedId = picked.id;
    }
    return picked;
  }

  /// 按远端目录回填历史已安装包缺失的 `partnerId`。
  Future<bool> backfillPartnerIdsFromCatalog(
    List<LivePortraitRemoteEntry> entries,
  ) async {
    if (entries.isEmpty) return false;
    final partnerById = <String, int>{
      for (final e in entries)
        if (e.partnerId != null && e.partnerId! > 0) e.id: e.partnerId!,
    };
    if (partnerById.isEmpty) return false;
    final indexed = await _readIndex();
    var changed = false;
    final updated = <LivePortraitPackMeta>[];
    for (final meta in indexed) {
      final mapped = partnerById[meta.id];
      if (meta.partnerId == null && mapped != null) {
        updated.add(meta.copyWith(partnerId: mapped));
        changed = true;
      } else {
        updated.add(meta);
      }
    }
    if (changed) {
      await _writeIndex(updated);
    }
    return changed;
  }

  void _bumpCompanionState({
    String? selectedId,
    bool updateSelectedId = false,
    bool? voiceEnabled,
  }) {
    final cur = companionNotifier.value;
    companionNotifier.value = cur.copyWith(
      selectedId: selectedId,
      clearSelectedId: updateSelectedId &&
          (selectedId == null || selectedId.trim().isEmpty),
      voiceEnabled: voiceEnabled,
      revision: cur.revision + 1,
    );
  }

  Future<bool> loadVoiceEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(CacheKeyConstant.livePortraitVoiceEnabled) ?? true;
  }

  Future<void> saveVoiceEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(CacheKeyConstant.livePortraitVoiceEnabled, enabled);
    _bumpCompanionState(voiceEnabled: enabled);
  }

  Future<String?> loadSelectedId() async {
    final prefs = await SharedPreferences.getInstance();
    final value =
        prefs.getString(CacheKeyConstant.livePortraitSelectedId)?.trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  Future<void> saveSelectedId(String? id) async {
    final prefs = await SharedPreferences.getInstance();
    if (id == null || id.trim().isEmpty) {
      await prefs.remove(CacheKeyConstant.livePortraitSelectedId);
      _bumpCompanionState(updateSelectedId: true, selectedId: null);
    } else {
      final trimmed = id.trim();
      await prefs.setString(CacheKeyConstant.livePortraitSelectedId, trimmed);
      _bumpCompanionState(updateSelectedId: true, selectedId: trimmed);
    }
  }

  Future<List<LivePortraitPackMeta>> _readIndex() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(CacheKeyConstant.livePortraitPackIndex);
    if (raw == null || raw.trim().isEmpty) return <LivePortraitPackMeta>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return <LivePortraitPackMeta>[];
      return decoded
          .whereType<Map>()
          .map((e) =>
              LivePortraitPackMeta.fromJson(Map<String, dynamic>.from(e)))
          .where((m) => m.id.isNotEmpty && m.directoryPath.isNotEmpty)
          .toList();
    } catch (_) {
      return <LivePortraitPackMeta>[];
    }
  }

  Future<void> _writeIndex(List<LivePortraitPackMeta> metas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      CacheKeyConstant.livePortraitPackIndex,
      jsonEncode([for (final m in metas) m.toJson()]),
    );
  }

  /// 读取全部已安装立绘包，自动清理已被删除或缺少 `portrait.json` 的失效条目。
  Future<List<LivePortraitPackMeta>> listInstalledPacks() async {
    final indexed = await _readIndex();
    final valid = <LivePortraitPackMeta>[];
    var changed = false;
    for (final meta in indexed) {
      final manifest = File(p.join(meta.directoryPath, 'portrait.json'));
      if (await manifest.exists()) {
        valid.add(meta);
      } else {
        changed = true;
      }
    }
    if (changed) {
      await _writeIndex(valid);
    }
    return valid;
  }

  /// 从本地目录加载资源束（自动尝试挂载独立或内嵌的 `voices.json`）。
  Future<LivePortraitBundle> loadBundle(LivePortraitPackMeta meta) async {
    final manifest = File(p.join(meta.directoryPath, 'portrait.json'));
    final text = await manifest.readAsString();
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      throw const FormatException('portrait.json 格式无效');
    }
    final model = LivePortraitModel.fromJson(
      Map<String, dynamic>.from(decoded),
    );

    LivePortraitVoicePack? voicePack;
    String? voiceBaseDir;
    for (final candidateDir in [
      if (meta.voiceDirectoryPath != null &&
          meta.voiceDirectoryPath!.isNotEmpty)
        meta.voiceDirectoryPath!,
      meta.directoryPath,
    ]) {
      final voiceFile = File(p.join(candidateDir, 'voices.json'));
      if (!await voiceFile.exists()) continue;
      try {
        final voiceDecoded = jsonDecode(await voiceFile.readAsString());
        if (voiceDecoded is Map) {
          voicePack = LivePortraitVoicePack.fromJson(
            Map<String, dynamic>.from(voiceDecoded),
          );
          voiceBaseDir = candidateDir;
          break;
        }
      } catch (_) {
        // 语音清单损坏时静默回退无声，不阻塞立绘画面播放。
      }
    }

    return LivePortraitBundle(
      model: model,
      baseDirectoryPath: meta.directoryPath,
      voicePack: voicePack,
      voiceBaseDirectoryPath: voiceBaseDir,
      voiceVersion: meta.voiceVersion,
    );
  }

  /// 从远端 `catalog.json` 拉取按需下载清单（仅允许 HTTPS）。
  Future<List<LivePortraitRemoteEntry>> fetchRemoteCatalog(
    String rawCatalogUrl,
  ) async {
    final trimmed = rawCatalogUrl.trim();
    final baseUri = Uri.tryParse(trimmed);
    if (baseUri == null || baseUri.scheme != 'https' || baseUri.host.isEmpty) {
      throw const FormatException('资源目录地址必须为有效的 https:// 链接');
    }
    final response = await ApiClient.get(
      baseUri,
      timeout: const Duration(seconds: 15),
    );
    if (response.statusCode == 404) {
      throw AppError(
        code: 'LIVE-PORTRAIT-404',
        title: '远端立绘目录未启用',
        userMessage: '当前服务器暂未开放立绘资源目录，你可以点击右上角「资源源」切换其他地址，或直接导入本机 .zip 包。',
        suggestion: '点击右上角「资源源」填写其他 HTTPS catalog.json 地址，或直接导入本机 .zip 包。',
        stage: 'fetch_live_portrait_catalog',
        httpStatus: 404,
        retryable: false,
      );
    }
    if (response.statusCode != 200) {
      throw ApiClient.parseError(
        response,
        title: '获取远端立绘目录',
        stage: 'fetch_live_portrait_catalog',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map || decoded['packs'] is! List) {
      throw const FormatException('远端 catalog.json 格式无效');
    }
    final entries = <LivePortraitRemoteEntry>[];
    for (final raw in decoded['packs'] as List) {
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final id = (map['id'] ?? '').toString().trim();
      final rawArchive = (map['archiveUrl'] ?? '').toString().trim();
      if (id.isEmpty || rawArchive.isEmpty) continue;
      final resolvedArchive = baseUri.resolve(rawArchive);
      if (resolvedArchive.scheme != 'https') continue;

      final rawPreview = (map['previewUrl'] ?? '').toString().trim();
      String? resolvedPreview;
      if (rawPreview.isNotEmpty) {
        final previewUri = baseUri.resolve(rawPreview);
        if (previewUri.scheme == 'https') {
          resolvedPreview = previewUri.toString();
        }
      }

      final rawVoiceArchive = (map['voiceArchiveUrl'] ?? '').toString().trim();
      String? resolvedVoiceArchive;
      if (rawVoiceArchive.isNotEmpty) {
        final voiceUri = baseUri.resolve(rawVoiceArchive);
        if (voiceUri.scheme == 'https') {
          resolvedVoiceArchive = voiceUri.toString();
        }
      }

      final rawVoiceVer = (map['voiceVersion'] ?? '').toString().trim();
      entries.add(
        LivePortraitRemoteEntry(
          id: id,
          displayName: (map['displayName'] ?? id).toString().trim(),
          partnerId: (map['partnerId'] as num?)?.toInt(),
          version: (map['version'] ?? '1').toString().trim(),
          archiveUrl: resolvedArchive.toString(),
          previewUrl: resolvedPreview,
          sizeBytes: (map['sizeBytes'] as num?)?.toInt() ?? 0,
          voiceVersion: rawVoiceVer.isNotEmpty ? rawVoiceVer : null,
          voiceArchiveUrl: resolvedVoiceArchive,
          voiceSizeBytes: (map['voiceSizeBytes'] as num?)?.toInt() ?? 0,
        ),
      );
    }
    return entries;
  }

  /// 安全导入本机 `.zip` 立绘动画包。
  Future<LivePortraitPackMeta> importZipFile(File zipFile) =>
      AppTaskActivity.run(
        () => _installZip(
          zipFile: zipFile,
          source: LivePortraitPackSource.localImport,
          version: '1',
        ),
      );

  /// 从远端 HTTPS 地址按需下载并增量更新搭档动图包与独立音频包。
  Future<LivePortraitPackMeta> downloadRemotePack(
    LivePortraitRemoteEntry entry, {
    void Function(double? progress)? onProgress,
  }) =>
      AppTaskActivity.run(() async {
        final packId = _sanitizeId(entry.id);
        final current = await _readIndex();
        final existing = current.where((e) => e.id == packId).firstOrNull;

        final motionExists = existing != null &&
            await File(p.join(existing.directoryPath, 'portrait.json'))
                .exists();
        final needMotion =
            !motionExists || existing.version != entry.version;

        final voiceExists = existing != null &&
            existing.voiceDirectoryPath != null &&
            existing.voiceDirectoryPath!.isNotEmpty &&
            await File(p.join(existing.voiceDirectoryPath!, 'voices.json'))
                .exists();
        final needVoice = entry.voiceArchiveUrl != null &&
            entry.voiceArchiveUrl!.isNotEmpty &&
            (!voiceExists || existing.voiceVersion != entry.voiceVersion);

        onProgress?.call(0);
        LivePortraitPackMeta meta;
        if (needMotion || existing == null) {
          final tempMotion = await _downloadToTemp(
            entry.archiveUrl,
            prefix: 'motion',
            onProgress: (pVal) {
              if (pVal == null) {
                onProgress?.call(null);
              } else {
                onProgress?.call(needVoice ? pVal * 0.8 : pVal);
              }
            },
          );
          try {
            meta = await _installZip(
              zipFile: tempMotion,
              source: LivePortraitPackSource.remoteCache,
              version: entry.version,
              partnerId: entry.partnerId,
              fallbackId: entry.id,
              fallbackDisplayName: entry.displayName,
              preserveVoiceFrom: existing,
            );
          } finally {
            if (await tempMotion.exists()) {
              await tempMotion.delete().catchError((_) => tempMotion);
            }
          }
        } else {
          meta = existing;
        }

        if (needVoice) {
          final tempVoice = await _downloadToTemp(
            entry.voiceArchiveUrl!,
            prefix: 'voice',
            onProgress: (pVal) {
              if (pVal == null) {
                onProgress?.call(null);
              } else {
                onProgress?.call(
                  needMotion ? (0.8 + pVal * 0.2).clamp(0.0, 1.0) : pVal,
                );
              }
            },
          );
          try {
            final (voiceDir, voiceBytes) = await _installVoiceZip(
              zipFile: tempVoice,
              packId: meta.id,
            );
            meta = LivePortraitPackMeta(
              id: meta.id,
              displayName: meta.displayName,
              partnerId: meta.partnerId ?? entry.partnerId,
              source: meta.source,
              version: meta.version,
              sizeBytes: meta.sizeBytes,
              directoryPath: meta.directoryPath,
              previewPath: meta.previewPath,
              voiceVersion: entry.voiceVersion ?? '1',
              voiceDirectoryPath: voiceDir,
              voiceSizeBytes: voiceBytes,
              installedAt: DateTime.now(),
            );
            final latest = await _readIndex();
            latest.removeWhere((e) => e.id == meta.id);
            latest.add(meta);
            await _writeIndex(latest);
            if (companionNotifier.value.selectedId == meta.id) {
              _bumpCompanionState();
            }
          } finally {
            if (await tempVoice.exists()) {
              await tempVoice.delete().catchError((_) => tempVoice);
            }
          }
        }

        onProgress?.call(1.0);
        return meta;
      });

  Future<File> _downloadToTemp(
    String rawUrl, {
    required String prefix,
    void Function(double? progress)? onProgress,
  }) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('下载地址必须为有效的 https:// 链接');
    }
    final root = await _rootDir();
    final tempZip = File(
      p.join(
        root.path,
        '${prefix}_${DateTime.now().microsecondsSinceEpoch}.zip',
      ),
    );
    IOSink? sink;
    try {
      final streamed = await ApiClient.getStream(
        uri,
        timeout: const Duration(seconds: 60),
      );
      if (streamed.statusCode != 200) {
        throw StateError('下载失败（HTTP ${streamed.statusCode}）');
      }
      final contentLength = streamed.contentLength ?? 0;
      if (contentLength > maxArchiveBytes) {
        throw const FormatException('资源包超过 64 MB 大小上限');
      }
      sink = tempZip.openWrite();
      var received = 0;
      await for (final chunk in streamed.stream) {
        received += chunk.length;
        if (received > maxArchiveBytes) {
          throw const FormatException('资源包超过 64 MB 大小上限');
        }
        sink.add(chunk);
        if (contentLength > 0) {
          onProgress?.call((received / contentLength).clamp(0.0, 1.0));
        } else {
          onProgress?.call(null);
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      return tempZip;
    } catch (_) {
      await sink?.close();
      if (await tempZip.exists()) {
        await tempZip.delete().catchError((_) => tempZip);
      }
      rethrow;
    }
  }

  Future<LivePortraitPackMeta> _installZip({
    required File zipFile,
    required LivePortraitPackSource source,
    required String version,
    int? partnerId,
    String? fallbackId,
    String? fallbackDisplayName,
    LivePortraitPackMeta? preserveVoiceFrom,
  }) async {
    if (!await zipFile.exists()) {
      throw const FileSystemException('找不到指定的动画包文件');
    }
    final zipLen = await zipFile.length();
    if (zipLen <= 0 || zipLen > maxArchiveBytes) {
      throw const FormatException('动画包为空或超过 64 MB 上限');
    }

    final root = await _rootDir();
    final stagingDir = Directory(
      p.join(root.path, '_staging_${DateTime.now().microsecondsSinceEpoch}'),
    );
    await stagingDir.create(recursive: true);

    try {
      final result = await compute(
        _extractPortraitZip,
        _ExtractPortraitRequest(
          archivePath: zipFile.path,
          stagingPath: stagingDir.path,
        ),
      );
      if (result.error != null) {
        throw FormatException(result.error!);
      }

      final manifestFile = File(p.join(stagingDir.path, 'portrait.json'));
      final jsonText = await manifestFile.readAsString();
      final decoded = jsonDecode(jsonText);
      if (decoded is! Map) {
        throw const FormatException('portrait.json 格式无效');
      }
      final model = LivePortraitModel.fromJson(
        Map<String, dynamic>.from(decoded),
      );

      final packId = _sanitizeId(model.id.isNotEmpty ? model.id : fallbackId);
      final bucket =
          source == LivePortraitPackSource.remoteCache ? 'remote' : 'local';
      final bucketDir = Directory(p.join(root.path, bucket));
      if (!await bucketDir.exists()) await bucketDir.create(recursive: true);
      final targetDir = Directory(p.join(bucketDir.path, packId));
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
      await stagingDir.rename(targetDir.path);

      String? previewPath;
      for (final candidate in const [
        'preview.webp',
        'preview.png',
        'preview.jpg',
        'preview.jpeg',
      ]) {
        final f = File(p.join(targetDir.path, candidate));
        if (await f.exists()) {
          previewPath = f.path;
          break;
        }
      }

      final meta = LivePortraitPackMeta(
        id: packId,
        displayName: model.displayName.isNotEmpty
            ? model.displayName
            : (fallbackDisplayName ?? packId),
        partnerId: partnerId ?? preserveVoiceFrom?.partnerId,
        source: source,
        version: version,
        sizeBytes: result.totalBytes,
        directoryPath: targetDir.path,
        previewPath: previewPath,
        voiceVersion: preserveVoiceFrom?.voiceVersion,
        voiceDirectoryPath: preserveVoiceFrom?.voiceDirectoryPath,
        voiceSizeBytes: preserveVoiceFrom?.voiceSizeBytes ?? 0,
        installedAt: DateTime.now(),
      );

      final current = await _readIndex();
      current.removeWhere((e) => e.id == packId);
      current.add(meta);
      await _writeIndex(current);
      if (companionNotifier.value.selectedId == packId) {
        _bumpCompanionState();
      }
      return meta;
    } catch (_) {
      if (await stagingDir.exists()) {
        await stagingDir.delete(recursive: true).catchError((_) => stagingDir);
      }
      rethrow;
    }
  }

  Future<(String dirPath, int totalBytes)> _installVoiceZip({
    required File zipFile,
    required String packId,
  }) async {
    final root = await _rootDir();
    final stagingDir = Directory(
      p.join(
        root.path,
        '_staging_voice_${DateTime.now().microsecondsSinceEpoch}',
      ),
    );
    await stagingDir.create(recursive: true);

    try {
      final result = await compute(
        _extractVoiceZip,
        _ExtractPortraitRequest(
          archivePath: zipFile.path,
          stagingPath: stagingDir.path,
        ),
      );
      if (result.error != null) {
        throw FormatException(result.error!);
      }

      final voiceManifest = File(p.join(stagingDir.path, 'voices.json'));
      final decoded = jsonDecode(await voiceManifest.readAsString());
      if (decoded is! Map) {
        throw const FormatException('voices.json 格式无效');
      }
      LivePortraitVoicePack.fromJson(Map<String, dynamic>.from(decoded));

      final bucketDir = Directory(p.join(root.path, 'voices'));
      if (!await bucketDir.exists()) await bucketDir.create(recursive: true);
      final targetDir = Directory(p.join(bucketDir.path, packId));
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
      await stagingDir.rename(targetDir.path);
      return (targetDir.path, result.totalBytes);
    } catch (_) {
      if (await stagingDir.exists()) {
        await stagingDir.delete(recursive: true).catchError((_) => stagingDir);
      }
      rethrow;
    }
  }

  /// 删除已安装的本机或远端立绘包（同时清理独立语音目录）。
  Future<void> deletePack(String packId) async {
    final current = await _readIndex();
    final target = current.where((e) => e.id == packId).firstOrNull;
    if (target != null) {
      final dir = Directory(target.directoryPath);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      if (target.voiceDirectoryPath != null &&
          target.voiceDirectoryPath!.isNotEmpty) {
        final voiceDir = Directory(target.voiceDirectoryPath!);
        if (await voiceDir.exists()) {
          await voiceDir.delete(recursive: true);
        }
      }
      current.removeWhere((e) => e.id == packId);
      await _writeIndex(current);
    }
    final selected = await loadSelectedId();
    if (selected == packId) {
      await saveSelectedId(null);
    } else if (companionNotifier.value.selectedId == packId) {
      _bumpCompanionState(updateSelectedId: true, selectedId: null);
    }
  }

  /// 统计全部本地立绘缓存目录的字节占用。
  Future<int> measureStorageBytes() async {
    final root = await _rootDir();
    var total = 0;
    try {
      await for (final entity
          in root.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          total += await entity.length().catchError((_) => 0);
        }
      }
    } catch (_) {}
    return total;
  }

  String _sanitizeId(String? raw) {
    final cleaned = (raw ?? '')
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')
        .replaceAll(RegExp(r'_+'), '_');
    if (cleaned.isEmpty) {
      return 'pack_${DateTime.now().millisecondsSinceEpoch}';
    }
    return cleaned.length > 64 ? cleaned.substring(0, 64) : cleaned;
  }
}

class _ExtractPortraitRequest {
  final String archivePath;
  final String stagingPath;

  const _ExtractPortraitRequest({
    required this.archivePath,
    required this.stagingPath,
  });
}

class _ExtractPortraitResult {
  final int totalBytes;
  final String? error;

  const _ExtractPortraitResult({this.totalBytes = 0, this.error});
}

/// 后台 isolate 安全解包逻辑：防止 Zip Slip、限制文件数量与总大小、白名单后缀。
_ExtractPortraitResult _extractPortraitZip(_ExtractPortraitRequest req) {
  final input = InputFileStream(req.archivePath);
  try {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeStream(input);
    } catch (_) {
      return const _ExtractPortraitResult(error: '无法解析压缩包，请确认是有效的 .zip 文件');
    }

    final files = archive.files
        .where((f) => f.isFile && f.name.trim().isNotEmpty)
        .toList(growable: false);
    if (files.isEmpty) {
      return const _ExtractPortraitResult(error: '压缩包内容为空');
    }
    if (files.length > LivePortraitStore.maxZipEntries) {
      return const _ExtractPortraitResult(error: '压缩包文件数量超过 300 个上限');
    }

    final normalizedEntries = <(ArchiveFile file, String relPath)>[];
    for (final file in files) {
      final rawName = file.name.replaceAll('\\', '/').trim();
      if (rawName.isEmpty ||
          rawName.startsWith('/') ||
          rawName.contains(':') ||
          rawName.split('/').any((seg) => seg == '..' || seg.isEmpty)) {
        return const _ExtractPortraitResult(error: '压缩包包含不安全的文件路径');
      }
      normalizedEntries.add((file, rawName));
    }

    String stripPrefix = '';
    final rootManifest =
        normalizedEntries.any((e) => e.$2.toLowerCase() == 'portrait.json');
    if (!rootManifest) {
      final candidates = normalizedEntries
          .where((e) => e.$2.split('/').last.toLowerCase() == 'portrait.json')
          .toList(growable: false);
      if (candidates.length != 1) {
        return const _ExtractPortraitResult(error: '未在压缩包中找到唯一的 portrait.json');
      }
      final parts = candidates.first.$2.split('/');
      if (parts.length != 2) {
        return const _ExtractPortraitResult(
          error: 'portrait.json 须位于根目录或单层子目录下',
        );
      }
      stripPrefix = '${parts.first}/';
    }

    var totalBytes = 0;
    for (final (file, rawRel) in normalizedEntries) {
      if (stripPrefix.isNotEmpty && !rawRel.startsWith(stripPrefix)) {
        continue;
      }
      final rel =
          stripPrefix.isEmpty ? rawRel : rawRel.substring(stripPrefix.length);
      final lowerRel = rel.toLowerCase();
      final isManifest =
          lowerRel == 'portrait.json' || lowerRel == 'voices.json';
      final ext = p.extension(lowerRel);
      final allowed = isManifest ||
          LivePortraitStore._allowedImageExts.contains(ext) ||
          LivePortraitStore._allowedAudioExts.contains(ext);
      if (!allowed) {
        return _ExtractPortraitResult(error: '压缩包包含不支持的文件类型：$rel');
      }
      final bytes = file.readBytes();
      if (bytes == null) continue;
      totalBytes += bytes.length;
      if (totalBytes > LivePortraitStore.maxUncompressedBytes) {
        return const _ExtractPortraitResult(error: '动画包解压后超过 64 MB 上限');
      }
      final targetPath = p.normalize(p.join(req.stagingPath, rel));
      if (!p.isWithin(req.stagingPath, targetPath)) {
        return const _ExtractPortraitResult(error: '压缩包包含越界文件路径');
      }
      final outFile = File(targetPath);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(bytes, flush: true);
    }

    final finalManifest = File(p.join(req.stagingPath, 'portrait.json'));
    if (!finalManifest.existsSync()) {
      return const _ExtractPortraitResult(error: '未找到有效的 portrait.json');
    }
    return _ExtractPortraitResult(totalBytes: totalBytes);
  } finally {
    input.closeSync();
  }
}

/// 后台 isolate 安全解包独立语音包。
_ExtractPortraitResult _extractVoiceZip(_ExtractPortraitRequest req) {
  final input = InputFileStream(req.archivePath);
  try {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeStream(input);
    } catch (_) {
      return const _ExtractPortraitResult(error: '无法解析语音压缩包');
    }

    final files = archive.files
        .where((f) => f.isFile && f.name.trim().isNotEmpty)
        .toList(growable: false);
    if (files.isEmpty) {
      return const _ExtractPortraitResult(error: '语音包内容为空');
    }
    if (files.length > LivePortraitStore.maxZipEntries) {
      return const _ExtractPortraitResult(error: '语音包文件数量超过 300 个上限');
    }

    final normalizedEntries = <(ArchiveFile file, String relPath)>[];
    for (final file in files) {
      final rawName = file.name.replaceAll('\\', '/').trim();
      if (rawName.isEmpty ||
          rawName.startsWith('/') ||
          rawName.contains(':') ||
          rawName.split('/').any((seg) => seg == '..' || seg.isEmpty)) {
        return const _ExtractPortraitResult(error: '语音包包含不安全的文件路径');
      }
      normalizedEntries.add((file, rawName));
    }

    String stripPrefix = '';
    final rootManifest =
        normalizedEntries.any((e) => e.$2.toLowerCase() == 'voices.json');
    if (!rootManifest) {
      final candidates = normalizedEntries
          .where((e) => e.$2.split('/').last.toLowerCase() == 'voices.json')
          .toList(growable: false);
      if (candidates.length != 1) {
        return const _ExtractPortraitResult(error: '未在语音包中找到唯一的 voices.json');
      }
      final parts = candidates.first.$2.split('/');
      if (parts.length != 2) {
        return const _ExtractPortraitResult(
          error: 'voices.json 须位于根目录或单层子目录下',
        );
      }
      stripPrefix = '${parts.first}/';
    }

    var totalBytes = 0;
    for (final (file, rawRel) in normalizedEntries) {
      if (stripPrefix.isNotEmpty && !rawRel.startsWith(stripPrefix)) {
        continue;
      }
      final rel =
          stripPrefix.isEmpty ? rawRel : rawRel.substring(stripPrefix.length);
      final lowerRel = rel.toLowerCase();
      final isManifest = lowerRel == 'voices.json';
      final ext = p.extension(lowerRel);
      if (!isManifest && !LivePortraitStore._allowedAudioExts.contains(ext)) {
        return _ExtractPortraitResult(error: '语音包包含不支持的文件类型：$rel');
      }
      final bytes = file.readBytes();
      if (bytes == null) continue;
      totalBytes += bytes.length;
      if (totalBytes > LivePortraitStore.maxVoiceUncompressedBytes) {
        return const _ExtractPortraitResult(error: '语音包解压后超过 32 MB 上限');
      }
      final targetPath = p.normalize(p.join(req.stagingPath, rel));
      if (!p.isWithin(req.stagingPath, targetPath)) {
        return const _ExtractPortraitResult(error: '语音包包含越界文件路径');
      }
      final outFile = File(targetPath);
      outFile.parent.createSync(recursive: true);
      outFile.writeAsBytesSync(bytes, flush: true);
    }

    final finalManifest = File(p.join(req.stagingPath, 'voices.json'));
    if (!finalManifest.existsSync()) {
      return const _ExtractPortraitResult(error: '未找到有效的 voices.json');
    }
    return _ExtractPortraitResult(totalBytes: totalBytes);
  } finally {
    input.closeSync();
  }
}
