import 'dart:convert';

import '../entity/DivingFish/Song.dart';

/// 俗称和检索用写法仅用于搜索，不参与署名归属。
typedef CharterProfile = ({
  int id,
  List<String> aliases,
  List<String> nicknames,
  List<String> keywords,
});

typedef CharterCredit = ({
  String raw,
  List<String> names,
  List<Uri> sources,
});

/// 每次启动只使用一份快照，保证筛选、搜索索引和成绩统计的口径相同。
class CharterCatalog {
  static CharterCatalog current = CharterCatalog._(0);
  final int version;
  final _names = <int, String>{};
  final _mergedNames = <int, String>{};
  final _ids = <String, int>{};
  final _credits = <String, List<String>>{};
  final _overrides = <String, List<String>>{};
  final _keywords = <String, String>{};
  final _profiles = <String, CharterProfile>{};
  final _evidence = <String, List<Uri>>{};

  CharterCatalog._(this.version);

  static String _key(String raw) =>
      raw.trim().replaceAll('＠', '@').replaceAll('＆', '&').toLowerCase();

  factory CharterCatalog.parse(String source) {
    final data = jsonDecode(source) as Map<String, dynamic>;
    final catalog = CharterCatalog._(data['version'] as int);
    if (catalog.version < 1) throw const FormatException();
    void register(String raw, List<String> names) {
      final key = _key(raw);
      if (key.isEmpty || key == '-' || catalog._credits.containsKey(key)) {
        throw const FormatException();
      }
      catalog._credits[key] = names;
    }

    for (final p in data['people'] as List) {
      final id = p['id'] as int;
      final name = p['name'] as String;
      if (id <= 0 || catalog._names.containsKey(id)) {
        throw const FormatException();
      }
      catalog._names[id] = name;
      catalog._ids[name] = id;
      final aliases = List<String>.from(p['aliases']);
      final terms = List<String>.from(p['keywords']);
      for (final raw in [name, ...aliases]) {
        register(raw, [name]);
      }
      final nicknames = List<String>.from(p['nicknames'] ?? const []);
      catalog._profiles[name] = (
        id: id,
        aliases: aliases,
        nicknames: nicknames,
        keywords: terms.where((word) => !nicknames.contains(word)).toList(),
      );
      catalog._keywords[name] =
          {name, ...aliases, ...terms, ...nicknames}.join('\n').toLowerCase();
    }
    if (catalog._names.isEmpty) throw const FormatException();
    (data['mergedIds'] as Map<String, dynamic>? ?? {}).forEach((rawOld, target) {
      final oldId = int.tryParse(rawOld);
      final targetName = target is int ? catalog._names[target] : null;
      if (oldId == null ||
          oldId <= 0 ||
          catalog._names.containsKey(oldId) ||
          targetName == null) {
        throw const FormatException();
      }
      catalog._mergedNames[oldId] = targetName;
    });
    List<String> members(dynamic ids) {
      final names = <String>{};
      for (final id in ids as List) {
        final name = catalog._names[id];
        if (name == null) throw const FormatException();
        names.add(name);
      }
      if (names.isEmpty) throw const FormatException();
      return names.toList();
    }

    (data['credits'] as Map<String, dynamic>)
        .forEach((raw, ids) => register(raw, members(ids)));
    (data['overrides'] as Map<String, dynamic>).forEach((key, ids) {
      catalog._overrides[key] = members(ids);
    });
    // 旧版资料不带出处。仅接收可核对的外部资料站，禁止自定义协议及跳转链接。
    final sources = <String, Uri>{};
    for (final entry
        in (data['sources'] as Map<String, dynamic>? ?? {}).entries) {
      final uri = Uri.parse(entry.value as String);
      final validPath = switch (uri.host) {
        'gamerch.com' => RegExp(r'^/maimai/[0-9]+$').hasMatch(uri.path),
        'www.namu.moe' => uri.path.startsWith('/w/'),
        'info-chunithm.sega.jp' => RegExp(r'^/[0-9]+/$').hasMatch(uri.path),
        _ => false,
      };
      if (!validPath ||
          uri.scheme != 'https' ||
          uri.userInfo.isNotEmpty ||
          uri.hasPort ||
          uri.hasQuery ||
          uri.hasFragment) {
        throw const FormatException();
      }
      sources[entry.key] = uri;
    }
    for (final entry
        in (data['evidence'] as Map<String, dynamic>? ?? {}).entries) {
      catalog._evidence[_key(entry.key)] = [
        for (final id in entry.value as List)
          sources[id] ?? (throw const FormatException()),
      ];
    }
    return catalog;
  }

  CharterProfile? profile(String name) => _profiles[name];

  CharterCredit credit(String raw, {String? chartKey}) {
    final key = _key(raw);
    final override = _overrides[chartKey];
    return (
      raw: raw.trim(),
      names: override ?? _credits[key] ?? const <String>[],
      sources:
          _evidence[override == null ? key : _key(chartKey!)] ?? const <Uri>[],
    );
  }

  CharterCredit chartCredit(Song song, int index) => credit(
        song.charts[index].charter,
        chartKey: '${song.id}:${song.type}:$index',
      );
  String savedKey(String name) => _ids[name] == null ? name : '#${_ids[name]}';
  String restore(String value) {
    if (value.startsWith('#')) {
      final id = int.tryParse(value.substring(1));
      return _names[id] ?? _mergedNames[id] ?? value;
    }
    final names = _credits[_key(value)];
    return names != null && names.length == 1 ? names.first : value;
  }

  // 只有完整合作署名参与反查，避免搜一位谱师时带出搭档的独立作品。
  bool matchesOption(String name, String query) {
    final q = query.trim().toLowerCase();
    return (_keywords[name] ?? name.toLowerCase()).contains(q) ||
        savedKey(name) == '#$q' ||
        savedKey(name) == q ||
        (_credits[_key(q)]?.contains(name) ?? false);
  }

  List<String> authors(Song song, int index) {
    final raw = song.charts[index].charter.trim();
    final override = _overrides.isEmpty
        ? null
        : _overrides['${song.id}:${song.type}:$index'];
    return override ??
        _credits[_key(raw)] ??
        (raw.isEmpty || raw == '-' ? const [] : [raw]);
  }

  bool isGroupCredit(String name) => (_credits[_key(name)]?.length ?? 0) > 1;

  bool matches(Song song, int index, String name) =>
      authors(song, index).contains(name) ||
      (song.charts[index].charter.trim() == name && isGroupCredit(name));

  String searchText(Song song, int index) => [
        song.charts[index].charter.toLowerCase(),
        for (final name in authors(song, index))
          if (_keywords.containsKey(name)) _keywords[name]!,
      ].join('\n');

  void count(Song song, Map<String, int> counts) {
    for (var i = 0; i < song.charts.length; i++) {
      for (final name in authors(song, i)) {
        counts[name] = (counts[name] ?? 0) + 1;
      }
    }
  }
}
