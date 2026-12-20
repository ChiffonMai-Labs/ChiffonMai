/*
 * 歌名搜索的**唯一**匹配规则。
 *
 * 由来：随身听搜索要求「照搬乐曲查询页（SongSearchPage）的逻辑」，而那份逻辑原本
 * 写死在 `SongSearchService.searchSongs` 里，只吃水鱼的 `Song`。
 * 与其在随身听里再抄一份（两份迟早会漂移），这里抽成一份**纯函数**，
 * 两个调用点都走它：
 *   * `SongSearchService.searchSongs` —— 乐曲查询页（水鱼 Song）
 *   * `PortableSongLibrary.search` —— 随身听（随身听条目）
 *
 * 匹配字段（与乐曲查询页逐条对齐）：id 精确 / 曲名 / 艺术家 / BPM 精确 /
 * 谱师 / 流派 / 版本 / 别名，任一命中即算匹配；全部大小写不敏感。
 */
import 'package:my_first_flutter_app/utils/CharterCatalog.dart';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:kana_kit/kana_kit.dart';
import 'package:pinyin/pinyin.dart';

import '../entity/DivingFish/Song.dart';
import '../entity/Portable/PortableSong.dart';

/// 查询串规范化：去首尾空白 + 转小写。
///
/// 只 trim 不删中间空格 —— 乐曲查询页原来就是 `query.toLowerCase()`，
/// 保留中间空格能让「Link CoF」这类带空格的搜索按预期工作。
String normalizeSongQuery(String query) => query.trim().toLowerCase();

/// 乐曲查询匹配范围。
enum SongSearchScope {
  all,
  titleAndAlias,
  titleOnly,
  aliasOnly,
}

final _versionBrandTokens = RegExp(
  r'(?:maimai|舞萌|でらっくす|deluxe|dx)',
  caseSensitive: false,
);
final _multiWhitespace = RegExp(r'\s+');

/// 剥离版本名中的通用游戏品牌词，只保留具体版本代号（如 "PRiSM" / "2024" / "GreeN"），
/// 避免搜索 "maimai" 或 "舞萌" 时误命中全库。
String extractSongVersionCode(String version) {
  return version
      .toLowerCase()
      .replaceAll(_versionBrandTokens, ' ')
      .replaceAll(_multiWhitespace, ' ')
      .trim();
}

bool _containsNormalized(Iterable<String> candidates, String normalizedQuery) {
  for (final value in candidates) {
    if (value.toLowerCase().contains(normalizedQuery)) return true;
  }
  return false;
}

/// 水鱼 [Song] 是否命中查询（乐曲查询页用）。
///
/// [aliases] 传该曲的别名列表，[scope] 指定参与匹配的字段范围。
bool matchesDivingFishSongQuery(
  Song song,
  String normalizedQuery, {
  List<String> aliases = const <String>[],
  SongSearchScope scope = SongSearchScope.all,
}) {
  if (normalizedQuery.isEmpty) return false;
  switch (scope) {
    case SongSearchScope.titleOnly:
      if (song.basicInfo.title.toLowerCase().contains(normalizedQuery)) {
        return true;
      }
      return matchesFuzzySongTitle(normalizedQuery, [song.basicInfo.title]);
    case SongSearchScope.aliasOnly:
      if (aliases.isEmpty) return false;
      if (_containsNormalized(aliases, normalizedQuery)) return true;
      return matchesFuzzySongTitle(normalizedQuery, aliases);
    case SongSearchScope.titleAndAlias:
      if (song.basicInfo.title.toLowerCase().contains(normalizedQuery)) {
        return true;
      }
      if (_containsNormalized(aliases, normalizedQuery)) return true;
      return matchesFuzzySongTitle(
          normalizedQuery, [song.basicInfo.title, ...aliases]);
    case SongSearchScope.all:
      // 歌曲 ID（精确匹配，和乐曲查询页一致：`song.id.toString() == query`）
      if (song.id.trim() == normalizedQuery) return true;
      // 曲名
      if (song.basicInfo.title.toLowerCase().contains(normalizedQuery)) {
        return true;
      }
      // 艺术家
      if (song.basicInfo.artist.toLowerCase().contains(normalizedQuery)) {
        return true;
      }
      // BPM（精确匹配）
      if (song.basicInfo.bpm.toString() == normalizedQuery) return true;
      // 谱师
      for (var i = 0; i < song.charts.length; i++) {
        if (CharterCatalog.current.searchText(song, i).contains(normalizedQuery)) {
          return true;
        }
      }
      // 流派
      if (song.basicInfo.genre.toLowerCase().contains(normalizedQuery)) {
        return true;
      }
      // 版本（仅比对剥离通用品牌词后的版本代号）
      final versionCode = extractSongVersionCode(song.basicInfo.from);
      if (versionCode.isNotEmpty && versionCode.contains(normalizedQuery)) {
        return true;
      }
      // 别名
      if (_containsNormalized(aliases, normalizedQuery)) return true;
      return matchesFuzzySongTitle(
          normalizedQuery, [song.basicInfo.title, ...aliases]);
  }
}

/// 随身听条目是否命中查询。
///
/// 字段集合与 [matchesDivingFishSongQuery] 一一对应：
///   * id 精确 → 两个 id 都比（水鱼 id 和落雪 id，用户看到的编号是哪个都不奇怪，
///     但**落雪 id 不参与 contains**：像 `1` 这种短数字会命中一大片）
///   * 曲名 / 艺术家 / 流派 → 普通 contains
///   * BPM 精确 / 别名 contains
///   * 谱师、版本 → 随身听条目里**没有**这两个字段（不为了搜索把整个水鱼
///     `Song` 塞进库缓存，那会让条目体积涨好几倍）。因此这两项在随身听里搜不到，
///     这是刻意的取舍。
bool matchesPortableSongQuery(
  PortableSong song,
  String normalizedQuery, {
  List<String> aliases = const <String>[],
}) {
  if (normalizedQuery.isEmpty) return true;
  final dfId = song.divingFishId.trim();
  if (dfId == normalizedQuery) return true;
  if ('${song.lxnsId}' == normalizedQuery) return true;
  if (song.title.toLowerCase().contains(normalizedQuery)) return true;
  if (song.artist.toLowerCase().contains(normalizedQuery)) return true;
  if (song.bpm.toString() == normalizedQuery) return true;
  if (song.genre.toLowerCase().contains(normalizedQuery)) return true;
  for (final alias in aliases) {
    if (alias.toLowerCase().contains(normalizedQuery)) return true;
  }
  return matchesFuzzySongTitle(normalizedQuery, [song.title, ...aliases]);
}

class _TitleForms {
  const _TitleForms(this.compact, this.textForms, this.pinyinTokens);

  final String compact;
  final Set<String> textForms;
  final List<String> pinyinTokens;
}

final _kana = KanaKit();
final _kanaPattern = RegExp(r'[\u3040-\u30ff]');
final _hanPattern = RegExp(r'[\u3400-\u9fff]');
final _punctuation = RegExp(r'[^a-z0-9\u3040-\u30ff\u3400-\u9fff]');
final _kanaUnsafeChars = RegExp(r'[\u3099\u309a\u30f7-\u30fa]');
final _sokuonWithLongDash = RegExp(r'ッ[・ヶヵー]*ー[・ヶヵー]*');
final _latinQueryPattern = RegExp(r'^[a-z0-9]*[a-z][a-z0-9]*$');
final _whitespace = RegExp(r'\s+');
final _digits = RegExp(r'^[0-9]+$');
final _titleForms = <String, _TitleForms>{};
const int _titleFormsMaxEntries = 40000;
const int _titleFormsEvictCount = 10000;
String? _cachedQuery;
Set<String> _cachedQueryTextForms = const {};
String? _cachedLatinPinyinNeedle;

// 预分配 DP 缓冲区，避免编辑距离计算高频分配列表。
Int32List _dpPrev = Int32List(128);
Int32List _dpNext = Int32List(128);

/// 预计算的单首歌曲搜索条目，避免每次键入重复执行 `.toLowerCase()` 与正则剥离。
class PreparedSongSearchEntry {
  final List<String> chartersLower;
  final String genreLower;
  final String versionCode;
  final _TitleForms _titleForms;

  PreparedSongSearchEntry(this.song)
      : songIdTrimmed = song.id.trim(),
        titleLower = song.basicInfo.title.toLowerCase(),
        artistLower = song.basicInfo.artist.toLowerCase(),
        bpmString = song.basicInfo.bpm.toString(),
        chartersLower = [
          for (var i = 0; i < song.charts.length; i++)
            CharterCatalog.current.searchText(song, i),
        ],
        genreLower = song.basicInfo.genre.toLowerCase(),
        versionCode = extractSongVersionCode(song.basicInfo.from),
        _titleForms = _getOrBuildTitleForms(song.basicInfo.title);

  final Song song;
  final String songIdTrimmed;
  final String titleLower;
  final String artistLower;
  final String bpmString;
}

/// 基于预计算条目执行与 [matchesDivingFishSongQuery] 等价的匹配判定。
bool matchesPreparedSongQuery(
  PreparedSongSearchEntry entry,
  String normalizedQuery, {
  List<String> aliases = const <String>[],
  SongSearchScope scope = SongSearchScope.all,
}) {
  if (normalizedQuery.isEmpty) return false;
  switch (scope) {
    case SongSearchScope.titleOnly:
      if (entry.titleLower.contains(normalizedQuery)) return true;
      return _matchesFuzzyForms(normalizedQuery, entry._titleForms, const []);
    case SongSearchScope.aliasOnly:
      if (aliases.isEmpty) return false;
      if (_containsNormalized(aliases, normalizedQuery)) return true;
      return matchesFuzzySongTitle(normalizedQuery, aliases);
    case SongSearchScope.titleAndAlias:
      if (entry.titleLower.contains(normalizedQuery)) return true;
      if (_containsNormalized(aliases, normalizedQuery)) return true;
      return _matchesFuzzyForms(normalizedQuery, entry._titleForms, aliases);
    case SongSearchScope.all:
      if (entry.songIdTrimmed == normalizedQuery) return true;
      if (entry.titleLower.contains(normalizedQuery)) return true;
      if (entry.artistLower.contains(normalizedQuery)) return true;
      if (entry.bpmString == normalizedQuery) return true;
      for (final charter in entry.chartersLower) {
        if (charter.contains(normalizedQuery)) return true;
      }
      if (entry.genreLower.contains(normalizedQuery)) return true;
      if (entry.versionCode.isNotEmpty &&
          entry.versionCode.contains(normalizedQuery)) {
        return true;
      }
      if (_containsNormalized(aliases, normalizedQuery)) return true;
      return _matchesFuzzyForms(normalizedQuery, entry._titleForms, aliases);
  }
}

String _compactTitle(String value) =>
    value.toLowerCase().replaceAll(_punctuation, '');

/// 规避 kana_kit 2.1.1 在 `_katakanaToHiragana` 中的两个缺陷：
/// 1) 促音 `ッ` 后接长音符 `ー`（如 `ウッーウッーウマウマ(ﾟ∀ﾟ)`）时，
///    `toRomaji('っ')` 返回空串，取 `.chars.last` 会抛出 `Bad state: No element`；
/// 2) 内部混用 `chars` 与 UTF-16 下标，须先剔除组合字符与非标准片假名。
String _sanitizeForKana(String compact) => compact
    .replaceAll(_kanaUnsafeChars, '')
    .replaceAllMapped(
      _sokuonWithLongDash,
      (match) => match.group(0)!.replaceAll('ー', ''),
    );

String _safeConvert(String Function() convert) {
  try {
    return convert();
  } catch (_) {
    return '';
  }
}

Set<String> _buildTextFormsFromCompact(String compact) {
  if (compact.isEmpty) return const <String>{};
  final kanaSafe =
      _kanaPattern.hasMatch(compact) ? _sanitizeForKana(compact) : '';
  return {
    compact,
    if (kanaSafe.isNotEmpty)
      _safeConvert(() => _compactTitle(_kana.toHiragana(kanaSafe))),
    if (kanaSafe.isNotEmpty)
      _safeConvert(() => _compactTitle(_kana.toRomaji(kanaSafe))),
  }..remove('');
}

/// 保留音节边界：仅在输入拉丁拼音时按连续完整音节匹配，避免跨字截断或中文同音串台。
List<String> _extractPinyinTokens(String compact) {
  if (!_hanPattern.hasMatch(compact)) return const <String>[];
  final spaced = _safeConvert(
    () => PinyinHelper.getPinyin(
      compact,
      separator: ' ',
      format: PinyinFormat.WITHOUT_TONE,
    ),
  );
  if (spaced.isEmpty) return const <String>[];
  return spaced
      .split(_whitespace)
      .map(_compactTitle)
      .where((token) => token.isNotEmpty)
      .toList(growable: false);
}

_TitleForms _buildTitleForms(String title) {
  final compact = _compactTitle(title);
  if (compact.isEmpty) return const _TitleForms('', <String>{}, <String>[]);
  return _TitleForms(
    compact,
    _buildTextFormsFromCompact(compact),
    _extractPinyinTokens(compact),
  );
}

void _ensureFuzzyQueryCache(String query) {
  if (_cachedQuery == query) return;
  _cachedQuery = query;
  final compact = _compactTitle(query);
  _cachedQueryTextForms = _buildTextFormsFromCompact(compact);
  _cachedLatinPinyinNeedle =
      compact.length >= 2 && _latinQueryPattern.hasMatch(compact)
          ? compact
          : null;
}

_TitleForms _getOrBuildTitleForms(String title) {
  final existing = _titleForms[title];
  if (existing != null) return existing;
  if (_titleForms.length >= _titleFormsMaxEntries) {
    // 仅淘汰最早插入的四分之一条目，防止整表清空导致重复重算拼音与假名。
    var removed = 0;
    final keysToRemove = <String>[];
    for (final key in _titleForms.keys) {
      keysToRemove.add(key);
      removed++;
      if (removed >= _titleFormsEvictCount) break;
    }
    for (final key in keysToRemove) {
      _titleForms.remove(key);
    }
  }
  return _titleForms[title] = _buildTitleForms(title);
}

bool _matchesSyllableSequence(String needle, List<String> tokens) {
  final needleLen = needle.length;
  for (var start = 0; start < tokens.length; start++) {
    var offset = 0;
    for (var end = start; end < tokens.length; end++) {
      final token = tokens[end];
      if (offset + token.length > needleLen) break;
      if (!needle.startsWith(token, offset)) break;
      offset += token.length;
      if (offset == needleLen) return true;
    }
  }
  return false;
}

/// 若 [title] 通过假名/罗马音/拼音/去标点/容错规则命中 [query]，返回对应的命中读音形式：
/// - 命中罗马音、假名转换或拼音时返回对应的转换串（便于搜索结果「显示匹配字段」解释命中原因）；
/// - 仅通过去标点或编辑距离命中原文本时返回空串 `''`；
/// - 未命中返回 `null`。
String? describeFuzzySongTitleMatch(String query, String title) {
  _ensureFuzzyQueryCache(query);

  final hasTextNeedles = _cachedQueryTextForms.any(
    (needle) => needle.length >= 2 && !_digits.hasMatch(needle),
  );
  final latinPinyinNeedle = _cachedLatinPinyinNeedle;
  if (!hasTextNeedles && latinPinyinNeedle == null) return null;

  final forms = _getOrBuildTitleForms(title);
  return _describeFuzzyForms(query, forms);
}

String? _describeFuzzyForms(String query, _TitleForms forms) {
  _ensureFuzzyQueryCache(query);

  final hasTextNeedles = _cachedQueryTextForms.any(
    (needle) => needle.length >= 2 && !_digits.hasMatch(needle),
  );
  final latinPinyinNeedle = _cachedLatinPinyinNeedle;
  if (!hasTextNeedles && latinPinyinNeedle == null) return null;

  if (latinPinyinNeedle != null &&
      forms.pinyinTokens.isNotEmpty &&
      _matchesSyllableSequence(latinPinyinNeedle, forms.pinyinTokens)) {
    return forms.pinyinTokens.join();
  }
  for (final needle in _cachedQueryTextForms) {
    if (needle.length < 2 || _digits.hasMatch(needle)) continue;
    final maxEdits = needle.length >= 8
        ? 2
        : needle.length >= 5
            ? 1
            : 0;
    for (final candidate in forms.textForms) {
      if (candidate.contains(needle) ||
          (maxEdits > 0 && _withinEdits(needle, candidate, maxEdits))) {
        return candidate == forms.compact ? '' : candidate;
      }
    }
  }
  return null;
}

bool _matchesFuzzyForms(
  String query,
  _TitleForms titleForms,
  Iterable<String> aliases,
) {
  if (_describeFuzzyForms(query, titleForms) != null) return true;
  for (final alias in aliases) {
    if (describeFuzzySongTitleMatch(query, alias) != null) return true;
  }
  return false;
}

bool matchesFuzzySongTitle(String query, Iterable<String> titles) {
  for (final title in titles) {
    if (describeFuzzySongTitleMatch(query, title) != null) return true;
  }
  return false;
}

/// 带状剪枝（Ukkonen）编辑距离判定，复用预分配缓冲消除高频内存分配。
bool _withinEdits(String a, String b, int limit) {
  final aLen = a.length;
  final bLen = b.length;
  if ((aLen - bLen).abs() > limit) return false;
  if (aLen == 0) return bLen <= limit;
  if (bLen == 0) return aLen <= limit;

  final needed = bLen + 1;
  if (_dpPrev.length < needed) {
    _dpPrev = Int32List(needed * 2);
    _dpNext = Int32List(needed * 2);
  }
  var previous = _dpPrev;
  var next = _dpNext;
  final inf = limit + 1;
  final initEnd = math.min(bLen, limit);
  for (var j = 0; j <= initEnd; j++) {
    previous[j] = j;
  }
  for (var j = initEnd + 1; j <= bLen; j++) {
    previous[j] = inf;
  }

  for (var i = 1; i <= aLen; i++) {
    final aUnit = a.codeUnitAt(i - 1);
    final jStart = math.max(1, i - limit);
    final jEnd = math.min(bLen, i + limit);

    next[0] = i <= limit ? i : inf;
    if (jStart > 1) {
      next[jStart - 1] = inf;
    }

    var rowMin = inf;
    for (var j = jStart; j <= jEnd; j++) {
      final cost = aUnit == b.codeUnitAt(j - 1) ? 0 : 1;
      final sub = previous[j - 1] + cost;
      final del = previous[j] + 1;
      final ins = next[j - 1] + 1;
      final val = math.min(sub, math.min(del, ins));
      next[j] = val;
      if (val < rowMin) rowMin = val;
    }
    if (jEnd < bLen) {
      next[jEnd + 1] = inf;
    }
    if (rowMin > limit) return false;

    final swap = previous;
    previous = next;
    next = swap;
  }
  _dpPrev = previous;
  _dpNext = next;
  return previous[bLen] <= limit;
}
