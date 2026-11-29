import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../api/ApiUrls.dart';
import '../../utils/ApiClient.dart';

class AnnouncementBlock {
  const AnnouncementBlock(
      {required this.type, required this.content, this.caption = ''});
  final String type;
  final String content;
  final String caption;

  Map<String, dynamic> toJson() => type == 'text'
      ? {'type': type, 'text': content}
      : {'type': type, 'url': content, 'caption': caption};
}

String? _validateHttpsUrl(Object? raw) {
  if (raw == null) return null;
  if (raw is! String) throw const FormatException('公告图片地址无效');
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final url = Uri.tryParse(trimmed);
  if (url == null ||
      url.scheme != 'https' ||
      url.host.isEmpty ||
      url.userInfo.isNotEmpty ||
      url.toString().length > 2048) {
    throw const FormatException('公告图片地址无效');
  }
  return url.toString();
}

DateTime? _parseUtcDate(Object? raw) {
  if (raw == null) return null;
  if (raw is! String || !RegExp(r'(Z|[+-]\d{2}:\d{2})$').hasMatch(raw)) {
    throw const FormatException('公告时间无效');
  }
  return DateTime.parse(raw).toUtc();
}

String _summarizeBlocks(List<AnnouncementBlock> blocks) {
  for (final block in blocks) {
    if (block.type == 'text' && block.content.trim().isNotEmpty) {
      return block.content.trim().replaceAll(RegExp(r'\s+'), ' ');
    }
  }
  return '';
}

class Announcement {
  const Announcement({
    required this.id,
    required this.revision,
    required this.title,
    required this.blocks,
    this.author = 'ChiffonMai',
    this.summary = '',
    this.coverImageUrl,
    this.isPinned = false,
    this.viewCount = 0,
    this.publishedAt,
    this.updatedAt,
    this.startsAt,
    this.endsAt,
  });

  final String id;
  final int revision;
  final String title;
  final List<AnnouncementBlock> blocks;
  final String author;
  final String summary;
  final String? coverImageUrl;
  final bool isPinned;
  final int viewCount;
  final DateTime? publishedAt;
  final DateTime? updatedAt;
  final DateTime? startsAt;
  final DateTime? endsAt;

  String get version => '$id:$revision';

  /// 封面图优先使用显式字段，缺失时回退正文中的首张图片。
  String? get effectiveCoverUrl {
    if (coverImageUrl != null && coverImageUrl!.isNotEmpty) {
      return coverImageUrl;
    }
    for (final block in blocks) {
      if (block.type == 'image' && block.content.isNotEmpty) {
        return block.content;
      }
    }
    return null;
  }

  /// 弹窗及摘要展示文本，优先使用显式摘要，否则回退首段正文。
  String get previewText =>
      summary.trim().isNotEmpty ? summary.trim() : _summarizeBlocks(blocks);

  bool activeAt(DateTime now) =>
      (startsAt == null || !now.isBefore(startsAt!)) &&
      (endsAt == null || now.isBefore(endsAt!));

  factory Announcement.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final revision = json['revision'];
    final title = json['title'];
    final rawBlocks = json['blocks'];
    if (json['enabled'] != true ||
        id is! String ||
        !RegExp(r'^[A-Za-z0-9_-]{1,80}$').hasMatch(id) ||
        revision is! int ||
        revision < 1 ||
        revision > 9007199254740991 ||
        title is! String ||
        title.trim().isEmpty ||
        title.length > 160 ||
        rawBlocks is! List ||
        rawBlocks.isEmpty ||
        rawBlocks.length > 50) {
      throw const FormatException('公告格式无效');
    }

    final start = _parseUtcDate(json['startsAt']);
    final end = _parseUtcDate(json['endsAt']);
    if (start != null && end != null && !start.isBefore(end)) {
      throw const FormatException('公告时间范围无效');
    }
    final publishedAt = _parseUtcDate(json['publishedAt']);
    final updatedAt = _parseUtcDate(json['updatedAt']) ?? publishedAt;

    final rawAuthor = json['author'];
    final author = rawAuthor is String && rawAuthor.trim().isNotEmpty
        ? rawAuthor.trim()
        : 'ChiffonMai';
    final isPinned = json['isPinned'] == true;
    final viewCount = (json['viewCount'] as num?)?.toInt() ?? 0;
    final coverImageUrl = _validateHttpsUrl(json['coverImageUrl']);

    final blocks = rawBlocks.map((block) {
      if (block is Map &&
          block['type'] == 'text' &&
          block['text'] is String &&
          (block['text'] as String).trim().isNotEmpty &&
          (block['text'] as String).length <= 10000) {
        return AnnouncementBlock(type: 'text', content: block['text']);
      }
      if (block is Map && block['type'] == 'image' && block['url'] is String) {
        final url = _validateHttpsUrl(block['url']);
        final caption = block['caption'] ?? '';
        if (url != null && caption is String && caption.length <= 500) {
          return AnnouncementBlock(
              type: 'image', content: url, caption: caption);
        }
      }
      throw const FormatException('公告内容无效');
    }).toList(growable: false);

    final rawSummary = json['summary'];
    final summary = rawSummary is String && rawSummary.trim().isNotEmpty
        ? rawSummary.trim()
        : _summarizeBlocks(blocks);

    return Announcement(
      id: id,
      revision: revision,
      title: title.trim(),
      blocks: blocks,
      author: author,
      summary: summary,
      coverImageUrl: coverImageUrl,
      isPinned: isPinned,
      viewCount: viewCount < 0 ? 0 : viewCount,
      publishedAt: publishedAt,
      updatedAt: updatedAt,
      startsAt: start,
      endsAt: end,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'revision': revision,
        'title': title,
        'author': author,
        'summary': summary,
        'coverImageUrl': coverImageUrl,
        'isPinned': isPinned,
        'viewCount': viewCount,
        'enabled': true,
        'publishedAt': publishedAt?.toIso8601String(),
        'updatedAt': updatedAt?.toIso8601String(),
        'startsAt': startsAt?.toIso8601String(),
        'endsAt': endsAt?.toIso8601String(),
        'blocks': blocks.map((b) => b.toJson()).toList()
      };
}

class AnnouncementSummary {
  const AnnouncementSummary({
    required this.id,
    required this.revision,
    required this.title,
    this.author = 'ChiffonMai',
    this.summary = '',
    this.coverImageUrl,
    this.isPinned = false,
    this.viewCount = 0,
    this.publishedAt,
    this.updatedAt,
  });

  final String id;
  final int revision;
  final String title;
  final String author;
  final String summary;
  final String? coverImageUrl;
  final bool isPinned;
  final int viewCount;
  final DateTime? publishedAt;
  final DateTime? updatedAt;

  String get version => '$id:$revision';

  AnnouncementSummary copyWith({
    int? viewCount,
    DateTime? updatedAt,
  }) =>
      AnnouncementSummary(
        id: id,
        revision: revision,
        title: title,
        author: author,
        summary: summary,
        coverImageUrl: coverImageUrl,
        isPinned: isPinned,
        viewCount: viewCount ?? this.viewCount,
        publishedAt: publishedAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory AnnouncementSummary.fromJson(Map<String, dynamic> row) {
    final publishedAt = _parseUtcDate(row['publishedAt']);
    final updatedAt = _parseUtcDate(row['updatedAt']) ?? publishedAt;
    final rawAuthor = row['author'];
    final rawSummary = row['summary'];
    String? coverUrl;
    try {
      coverUrl = _validateHttpsUrl(row['coverImageUrl']);
    } catch (_) {
      coverUrl = null;
    }
    return AnnouncementSummary(
      id: row['id'] as String,
      revision: (row['revision'] as num?)?.toInt() ?? 1,
      title: row['title'] as String,
      author: rawAuthor is String && rawAuthor.trim().isNotEmpty
          ? rawAuthor.trim()
          : 'ChiffonMai',
      summary: rawSummary is String ? rawSummary.trim() : '',
      coverImageUrl: coverUrl,
      isPinned: row['isPinned'] == true,
      viewCount: ((row['viewCount'] as num?)?.toInt() ?? 0).clamp(0, 1 << 50),
      publishedAt: publishedAt,
      updatedAt: updatedAt,
    );
  }
}

/// 每次启动检查服务器；正文与 ETag 同条存储，失败时回退有效缓存。
class AnnouncementService {
  static const cacheKey = 'announcement_cache_v1';
  static const dismissedKey = 'announcement_dismissed_v1';
  static const readVersionsKey = 'announcement_read_v1';

  /// 首页角标使用的全局未读数量通知器。
  static final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  /// 已读列表变更版本号，方便列表页与弹窗联动刷新。
  static final ValueNotifier<int> readRevision = ValueNotifier<int>(0);

  Future<({List<AnnouncementSummary> items, int? nextOffset})> loadList(
      {int offset = 0}) async {
    final body = await _loadArchive(Uri.parse(ApiUrls.AnnouncementsUrl)
        .replace(queryParameters: {'offset': '$offset'}));
    final rows = body['announcements'] as List;
    final next = body['nextOffset'] as int?;
    return (
      items: rows
          .whereType<Map>()
          .map((row) =>
              AnnouncementSummary.fromJson(Map<String, dynamic>.from(row)))
          .toList(growable: false),
      nextOffset: next != null && next > offset ? next : null,
    );
  }

  Future<Announcement> loadDetail(String id, {bool trackView = true}) async {
    final uri = Uri.parse(
            '${ApiUrls.AnnouncementsUrl}/detail/${Uri.encodeComponent(id)}')
        .replace(queryParameters: trackView ? null : {'trackView': '0'});
    final body = await _loadArchive(uri);
    return Announcement.fromJson(
        Map<String, dynamic>.from(body['announcement'] as Map));
  }

  Future<Set<String>> loadReadVersions() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(readVersionsKey) ?? const <String>[]).toSet();
  }

  void syncUnreadFromList(
      List<AnnouncementSummary> items, Set<String> readVersions) {
    unreadCount.value =
        items.where((item) => !readVersions.contains(item.version)).length;
  }

  Future<void> markRead(String id, int revision) async {
    final prefs = await SharedPreferences.getInstance();
    final version = '$id:$revision';
    final versions = (prefs.getStringList(readVersionsKey) ?? const <String>[])
        .toList(growable: true);
    if (versions.contains(version)) return;
    versions.add(version);
    final trimmed =
        versions.length > 200 ? versions.sublist(versions.length - 200) : versions;
    await prefs.setStringList(readVersionsKey, trimmed);
    readRevision.value++;
  }

  Future<void> markAllRead(Iterable<AnnouncementSummary> items) async {
    final prefs = await SharedPreferences.getInstance();
    final versions = (prefs.getStringList(readVersionsKey) ?? const <String>[])
        .toSet();
    var changed = false;
    for (final item in items) {
      if (versions.add(item.version)) changed = true;
    }
    if (changed) {
      final list = versions.toList();
      final trimmed =
          list.length > 200 ? list.sublist(list.length - 200) : list;
      await prefs.setStringList(readVersionsKey, trimmed);
      readRevision.value++;
    }
    unreadCount.value = 0;
  }

  Future<int> refreshUnreadCount() async {
    try {
      final page = await loadList(offset: 0);
      final read = await loadReadVersions();
      syncUnreadFromList(page.items, read);
      return unreadCount.value;
    } catch (_) {
      return unreadCount.value;
    }
  }

  Future<Map<String, dynamic>> _loadArchive(Uri uri) async {
    final response =
        await ApiClient.get(uri, timeout: const Duration(seconds: 10));
    if (response.statusCode != 200 || response.bodyBytes.length > 256 * 1024) {
      throw const FormatException('公告响应无效');
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, dynamic> || body['success'] != true) {
      throw const FormatException('公告响应无效');
    }
    return body;
  }

  Future<Announcement?> load() async {
    final prefs = await SharedPreferences.getInstance();
    Announcement? cached;
    String? etag;
    try {
      final raw = jsonDecode(prefs.getString(cacheKey) ?? '{}');
      if (raw is Map && raw['announcement'] is Map) {
        cached = Announcement.fromJson(
            Map<String, dynamic>.from(raw['announcement']));
        if (raw['etag'] is String) etag = raw['etag'];
      }
    } catch (_) {/* 损坏缓存不影响重新查询。 */}
    try {
      final response = await ApiClient.get(Uri.parse(ApiUrls.AnnouncementUrl),
          headers: {if (etag != null) 'If-None-Match': etag},
          timeout: const Duration(seconds: 2));
      if (response.statusCode == 304 && cached != null) {
        return cached.activeAt(DateTime.now()) ? cached : null;
      }
      if (response.statusCode != 200 ||
          response.bodyBytes.length > 256 * 1024) {
        throw const FormatException('公告响应无效');
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map ||
          body['success'] != true ||
          !body.containsKey('announcement')) {
        throw const FormatException('公告响应无效');
      }
      if (body['announcement'] == null) {
        await prefs.remove(cacheKey);
        return null;
      }
      final value = Announcement.fromJson(
          Map<String, dynamic>.from(body['announcement']));
      // 写缓存失败也不丢弃刚取到的有效公告。
      try {
        await prefs.setString(
            cacheKey,
            jsonEncode({
              'etag': response.headers['etag'],
              'announcement': value.toJson()
            }));
      } catch (_) {/* 下次启动继续联网获取。 */}
      return value.activeAt(DateTime.now()) ? value : null;
    } catch (_) {
      return cached != null && cached.activeAt(DateTime.now()) ? cached : null;
    }
  }

  Future<bool> shouldShow(Announcement value) async {
    if (!value.activeAt(DateTime.now())) return false;
    final prefs = await SharedPreferences.getInstance();
    return !(prefs.getStringList(dismissedKey) ?? []).contains(value.version);
  }

  Future<void> dismiss(Announcement value) async {
    final prefs = await SharedPreferences.getInstance();
    final versions = (prefs.getStringList(dismissedKey) ?? []).toSet()
      ..add(value.version);
    // 只保留最近的免提示选择，避免长期增长。
    final recent = versions.toList();
    if (!await prefs.setStringList(dismissedKey,
        recent.length > 100 ? recent.sublist(recent.length - 100) : recent)) {
      throw StateError('公告设置保存失败');
    }
  }
}
