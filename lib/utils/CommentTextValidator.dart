import 'package:safe_text/safe_text.dart';

class BlockedContent {
  final Set<String> words;
  final Set<String> phones;

  const BlockedContent(this.words, this.phones);
  bool get isEmpty => words.isEmpty && phones.isEmpty;
}

class CommentTextValidator {
  static bool _initialized = false;

  static Future<void> _ensureInitialized() async {
    if (!_initialized) {
      await SafeTextFilter.init(
          languages: [Language.chinese, Language.english]);
      _initialized = true;
    }
  }

  // safe_text 会把 1、8 等归一化为 i、b。仅排除英文库的单字符项，
  // 保留中文单字和多字符词条（包括用数字替换字母的写法）。
  static const _ignoredTokens = ['i', 'b', 'c', 'f', 'g', '8', '['];

  // 保留原有英文数字及 double、triple 等重复写法，普通文字仍作为号码边界。
  static final _numberWord = RegExp(
    r'\b(?:(' +
        PhoneNumberChecker.multiplierWords.keys.join('|') +
        r')\s+)?(' +
        PhoneNumberChecker.numberWords.keys.join('|') +
        r'|[0-9])\b',
    caseSensitive: false,
  );

  // 只在同一段号码内计数，避免把列表序号、定数和其他段落里的数字拼接起来。
  static final _phone = RegExp(
    r'(?<![0-9０-９])[0-9０-９](?:[\s()（）\-－‐‑–—]*[0-9０-９]){6,14}(?![0-9０-９])'
    r'|[0-9]{3,4}\.[0-9]{3,4}\.[0-9]{4}',
  );

  // 英文数字转换后长度会变化，记录转换后每一位对应的原文范围。
  static Iterable<String> _phones(String text) sync* {
    final normalized = StringBuffer();
    final starts = <int>[];
    final ends = <int>[];
    var cursor = 0;
    void appendOriginal(int until) {
      normalized.write(text.substring(cursor, until));
      while (cursor < until) {
        starts.add(cursor);
        ends.add(++cursor);
      }
    }

    for (final match in _numberWord.allMatches(text)) {
      appendOriginal(match.start);
      final count =
          PhoneNumberChecker.multiplierWords[match[1]?.toLowerCase()] ?? 1;
      final word = match[2]!.toLowerCase();
      normalized.write((PhoneNumberChecker.numberWords[word] ?? word) * count);
      for (var i = 0; i < count; i++) {
        starts.add(match.start);
        ends.add(match.end);
      }
      cursor = match.end;
    }
    appendOriginal(text.length);
    for (final match in _phone.allMatches(normalized.toString())) {
      yield text.substring(starts[match.start], ends[match.end - 1]);
    }
  }

  // 自定义词句库：精确匹配
  static const List<String> _customExactWords = [
    '吃分推荐',
    '神曲神谱',
  ];

  // 中文缩写脏话正则（独立词边界匹配，避免误伤如technique中的cnm）
  // (?<![a-zA-Z]) 前面不是字母，(?![a-zA-Z]) 后面不是字母，大小写不敏感
  static final RegExp _abbreviationBadWordRegex = RegExp(
    r'(?<![a-zA-Z])(cnm|nmsl|sb|tmd|nmd|wcnm|qnmd|qnmlgb|nmb|cnmb|nmlgb|wsnd|nmsles|nmslwsnd|csb|dsb|ssb|zz|shabi|sb玩意|ccb)(?![a-zA-Z])',
    caseSensitive: false,
  );

  // 自定义词句库：正则匹配（xx为任意内容）
  static final List<RegExp> _customPatterns = [
    RegExp(r'.+在哪'),
    RegExp(r'.+不在哪'),
  ];

  // 词库按 Unicode 码点遮盖。对照原文提取片段，保留大小写及表情后的正确位置。
  static Iterable<String> _dictionaryWords(String text) sync* {
    final masked = SafeTextFilter.filterText(
      text: text,
      excludedWords: _ignoredTokens,
      strategy: const MaskStrategy.full(obscureSymbol: '\u0000'),
    );
    if (masked == text) return;
    final original = text.runes.toList();
    final filtered = masked.runes.toList();
    var i = 0;
    while (i < original.length) {
      if (original[i] == filtered[i]) {
        i++;
        continue;
      }
      final start = i;
      while (i < original.length && original[i] != filtered[i]) {
        i++;
      }
      yield String.fromCharCodes(original, start, i);
    }
  }

  static Future<BlockedContent?> validate(
    String text, {
    bool allowWhereQuestion = false,
    bool allowCommunityMetaTerms = false,
  }) async {
    if (text.trim().isEmpty) return const BlockedContent({}, {});
    await _ensureInitialized();
    final words = <String>{
      ..._dictionaryWords(text),
      for (final match in _abbreviationBadWordRegex.allMatches(text)) match[0]!,
      if (!allowCommunityMetaTerms) ..._customExactWords.where(text.contains),
      if (!allowWhereQuestion)
        for (final pattern in _customPatterns)
          for (final match in pattern.allMatches(text))
            match[0]!.endsWith('不在哪') ? '不在哪' : '在哪',
    };
    final result = BlockedContent(words, _phones(text).toSet());
    return result.isEmpty ? null : result;
  }
}
