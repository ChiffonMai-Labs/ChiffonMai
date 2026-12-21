import 'package:my_first_flutter_app/utils/ChartDifficulty.dart';
import 'package:flutter/foundation.dart';
import '../entity/DivingFish/Song.dart';

typedef InoteNoteSpan = ({int start, int end, NoteType type});

class MaidataDecodeUtil {
  // 同一份宴会场谱面可重复声明固定选项，不能按普通键值覆盖。
  static final fixedOptionField = RegExp(
    r'^[ \t\uFEFF]*(&fixedoption)[ \t]*=[ \t]*([^\r\n|]*)',
    multiLine: true,
    caseSensitive: false,
  );

  static List<String> fixedOptions(String source) => [
    for (final match in fixedOptionField.allMatches(source))
      if (match[2]!.trim().isNotEmpty) match[2]!.trim(),
  ];


  // 正则：匹配 {数字} 或 (数字)
  static final RegExp _patternPlaceholder = RegExp(r'^\{\d+}$|^\(\d+\)$');
  // 正则：匹配 &inote_num=数字
  static final RegExp _patternInote = RegExp(r'^&inote_num=\d+$');
  // 正则：匹配 (数字){数字} 形式，如 (216){1}
  static final RegExp _patternParenthesisBrace = RegExp(r'^\(\d+\)\{\d+}$');
  // 正则：匹配 HOLD，兼容保护套 x 位于 h 前后，如 6xh[4:1]、6hx[4:1]。
  static final RegExp _patternHold = RegExp(r'.*hx?\[\d+:\d+\].*');
  // 正则：匹配 TOUCH 模式，如 E7, C1f
  static final RegExp _patternTouch = RegExp(r'.*[A-G]\d+f?.*');
  // 正则：匹配纯数字或数字x形式，如 1, 2, 1x, 2x
  static final RegExp _patternTap = RegExp(r'^\d+x?$');
  // 正则：匹配修饰符（用于分割）
  static final RegExp _patternModifiers = RegExp(r'(?=[-<>^vpszwVpq]|pp|qq)');
  // 正则：匹配中括号
  static final RegExp _patternBracket = RegExp(r'.*\[.*\].*');
  // 正则：匹配星星音符模式，如 1?<4[8:1]
  static final RegExp _patternStarNote = RegExp(r'^\d+\?[-<>^vpszwVpq]+(\d+\[.*\])?$');

  // 按原文扫描字段、非音符指令和音符候选，保留供代码页着色的偏移。
  static final _inoteSourceToken = RegExp(
    r'^[ \t\uFEFF]*&([\w-]+)[ \t]*=|'
    r'\|\|[^\r\n]*|\([^()\r\n]*\)|\{[^{}\r\n]*\}|<[Hh][Ss][^<>\r\n]*>|'
    r'((?:[^\s,/\x60*({|\[\]]|\[[^\[\]\r\n]*\])+)',
    multiLine: true,
  );
  static final _inoteField =
      RegExp(r'^(?:inote_?|note_)\d+$', caseSensitive: false);
  static final _inoteSimpleNote = RegExp(
    r'^(?:[1-8]+([bxh$]*)|(?:C[12]?|[ABDE][1-8])([bxfh]*))(?:\[[^\[\]\r\n]+\])?$',
  );
  static final _inoteSlide = RegExp(
    r'^([1-8][bx$@?!]*)?((?:[-<>^vpqszwV]+[1-8]{1,2}(?:\[[^\[\]\r\n]+\])?b?)+)$',
  );

  /// 只返回 inote 字段值内的音符。节拍、BPM、注释、空拍和结束符保留原样。
  static Iterable<InoteNoteSpan> inoteNoteSpans(String source) sync* {
    var inChart = false;
    for (final token in _inoteSourceToken.allMatches(source)) {
      final field = token[1];
      if (field != null) {
        inChart = _inoteField.hasMatch(field);
        continue;
      }
      final note = token[2];
      if (!inChart || note == null) continue;
      final slide = _inoteSlide.firstMatch(note);
      if (slide != null && note.contains('[')) {
        final head = slide[1] ?? '';
        final track = slide[2]!;
        // 星头和轨道的绝赞标记独立，普通轨道仍使用 SLIDE 色。
        if (head.contains('b') && !track.contains('b')) {
          final split = token.start + head.length;
          yield (start: token.start, end: split, type: classifyNote(head));
          yield (start: split, end: token.end, type: classifyNote(track));
          continue;
        }
        yield (start: token.start, end: token.end, type: classifyNote(note));
      } else {
        final simple = _inoteSimpleNote.firstMatch(note);
        if (simple == null) continue;
        final modifiers = simple[1] ?? simple[2]!;
        var type = classifyNote(note);
        // 补足物量解析未单独识别的写法，如中央 TOUCH、星形 TAP 和秒制 HOLD。
        if (type != NoteType.BREAK && modifiers.contains('h')) {
          type = NoteType.HOLD;
        } else if (type == NoteType.SLIDE) {
          type = simple[2] != null ? NoteType.TOUCH : NoteType.TAP;
        }
        yield (start: token.start, end: token.end, type: type);
      }
    }
  }

  /// 快速提取 shortId，无需完整解码（用于跳过已存在的歌曲）
  static String? quickExtractShortId(String content) {
    // 只取前几百个字符就够了，shortId 通常在文件开头
    final head = content.length > 500 ? content.substring(0, 500) : content;
    final match = RegExp(r'&shortid=(\d+)', caseSensitive: false).firstMatch(head);
    return match?.group(1);
  }

  /// 只取歌名，不解析任何谱面数据。
  ///
  /// 与 [quickExtractShortId] 同一套路：&title 在 maidata 开头几行，
  /// 取头部片段做正则即可。**不要为了拿歌名去调 [decode]**——
  /// 那会把每个难度的 inote 都跑一遍 parseInote / extractValidSegments /
  /// break 统计，对一个只需要一行字符串的调用来说是几十倍的浪费。
  ///
  /// 前 1000 字符里没有 &title 时（非标准排布，例如把整段 inote 写在前面），
  /// 回退到 [decode] 精确取值。
  static String? quickExtractTitle(String content) {
    final head = content.length > 1000 ? content.substring(0, 1000) : content;
    final match =
        RegExp(r'&title=(.*)', caseSensitive: false).firstMatch(head);
    final title = match?.group(1)?.trim();
    if (title != null && title.isNotEmpty) return title;

    final decoded = decode(content).title.trim();
    return decoded.isEmpty ? null : decoded;
  }

  /// 在后台 isolate 中批量解码 maidata 文本
  static List<Map<String, dynamic>> batchDecodeForIsolate(List<String> texts) {
    final results = <Map<String, dynamic>>[];
    for (final text in texts) {
      try {
        final data = decode(text);
        if (data.shortId > 0 && data.title.isNotEmpty) {
          results.add({
            'title': data.title,
            'wholeBpm': data.wholeBpm,
            'artist': data.artist,
            'shortId': data.shortId,
            'genre': data.genre,
            'cabinet': data.cabinet,
            'version': data.version,
            'defaultCharter': data.defaultCharter,
            'fixedOptions': data.fixedOptions,
            'charts': data.charts.map((c) => {
              'difficultyIndex': c.difficultyIndex,
              'level': c.level,
              'charter': c.charter,
              'inote': c.inote,
              'stats': c.stats != null ? {
                'total': c.stats!.total,
                'tap': c.stats!.tap,
                'hold': c.stats!.hold,
                'slide': c.stats!.slide,
                'breakNote': c.stats!.breakNote,
                'touch': c.stats!.touch,
                'protectedNotes': c.stats!.protectedNotes,
                'unprotectedNotes': c.stats!.unprotectedNotes,
                'protectedTap': c.stats!.protectedTap,
                'protectedHold': c.stats!.protectedHold,
              } : null,
            }).toList(),
          });
        }
      } catch (_) {
        // 跳过解析失败的文本
      }
    }
    return results;
  }

  /// 从 isolate 返回的 Map 重建 MaidataData
  static MaidataData fromIsolateMap(Map<String, dynamic> map) {
    return MaidataData(
      title: map['title'] ?? '',
      wholeBpm: map['wholeBpm'] ?? 0,
      artist: map['artist'] ?? '',
      artistId: 0,
      shortId: map['shortId'] ?? 0,
      genre: map['genre'] ?? '',
      genreId: 0,
      cabinet: map['cabinet'] ?? '',
      version: map['version'] ?? '',
      defaultCharter: map['defaultCharter'] ?? '',
      fixedOptions: (map['fixedOptions'] as List?)?.cast<String>() ?? const [],
      charts: (map['charts'] as List?)?.map((c) => ChartData(
        difficultyIndex: c['difficultyIndex'] ?? 0,
        level: c['level'] ?? '',
        charter: c['charter'] ?? '',
        inote: c['inote'] ?? '',
        stats: c['stats'] != null ? NoteStats(
          total: c['stats']['total'] ?? 0,
          tap: c['stats']['tap'] ?? 0,
          hold: c['stats']['hold'] ?? 0,
          slide: c['stats']['slide'] ?? 0,
          breakNote: c['stats']['breakNote'] ?? 0,
          touch: c['stats']['touch'] ?? 0,
          protectedNotes: c['stats']['protectedNotes'] ?? 0,
          unprotectedNotes: c['stats']['unprotectedNotes'] ?? 0,
          protectedTap: c['stats']['protectedTap'] ?? 0,
          protectedHold: c['stats']['protectedHold'] ?? 0,
        ) : null,
      )).toList() ?? [],
      rawContent: '',
    );
  }

  static MaidataData decode(String content) {
    Map<String, String> data = {};
    
    // 使用正则表达式处理不同的换行符格式
    List<String> lines = content.split(RegExp(r'\r?\n'));
    
    // 当前正在累积的key（用于处理多行值）
    String? currentKey;
    StringBuffer currentValue = StringBuffer();
    
    for (String line in lines) {
      // 保存原始行（不trim）用于累积
      String originalLine = line;
      line = line.trim();
      
      // 如果当前正在累积多行值
      if (currentKey != null) {
        // 如果遇到新的&开头的行，说明上一个key的值结束了
        if (line.startsWith('&')) {
          // 保存当前累积的值
          String value = currentValue.toString().trim();
          if (value.isNotEmpty) {
            data[currentKey] = value;
            data[currentKey.toLowerCase()] = value;
          }
          
          // 重置累积状态
          currentKey = null;
          currentValue.clear();
        } else {
          // 继续累积值（保留原始格式）
          if (currentValue.isNotEmpty) {
            currentValue.write('\n');
          }
          currentValue.write(originalLine);
          continue;
        }
      }
      
      // 只有在没有累积多行值时才跳过空行
      if (line.isEmpty) {
        continue;
      }
      
      if (line.startsWith('&')) {
        int idx = line.indexOf('=');
        if (idx > 0) {
          String key = line.substring(0, idx);
          String value = idx < line.length - 1 ? line.substring(idx + 1) : '';
          
          // 如果值为空，可能是多行值的开始
          if (value.isEmpty) {
            currentKey = key;
            currentValue.clear();
          } else {
            data[key] = value;
            data[key.toLowerCase()] = value;
          }
        }
      }
    }
    
    // 处理最后一个累积的key
    if (currentKey != null) {
      String value = currentValue.toString().trim();
      if (value.isNotEmpty) {
        data[currentKey] = value;
        data[currentKey.toLowerCase()] = value;
      }
    }
    
    // 额外处理：使用正则表达式直接提取 inote 字段（作为备用方法，包含宴会场 inote_7）
    for (int i = 2; i <= 7; i++) {
      // 尝试使用正则表达式提取 inote 字段
      // maidata 的 inote 是多行字段，只能在下一个字段（行首的 &）处结束。
      // 不要使用 multiLine 下的 `$`：它会把每一行末尾都误判成字段结束，
      // 导致整张谱面只剩第一行，物量和 BREAK 绝赞统计全部变成 0。
      RegExp inoteRegex = RegExp(
        r'&inote_' + i.toString() + r'=([\s\S]*?)(?=\r?\n&|$)',
      );
      Match? match = inoteRegex.firstMatch(content);
      if (match != null) {
        String inoteValue = match.group(1)?.trim() ?? '';
        if (inoteValue.isNotEmpty) {
          data['&inote_$i'] = inoteValue;
          data['&inote_$i'.toLowerCase()] = inoteValue;
        }
      }
    }

    List<ChartData> charts = [];
    for (int i = 2; i <= 7; i++) {
      // 尝试多种可能的key格式
      String? level = data['&lv_$i'] ?? data['&LV_$i'] ?? data['&Lv_$i'] ?? data['&lv_${i}'];
      String? charter = data['&des_$i'] ?? data['&DES_$i'] ?? data['&Des_$i'];
      
      // 尝试多种可能的inote字段名
      String? inote;
      List<String> inoteKeyVariants = [
        '&inote_$i', '&INOTE_$i', '&Inote_$i', '&iNote_$i',
        '&inote${i}', '&INOTE${i}', '&note_$i', '&Note_$i',
        '&inote_${i}', '&INOTE_${i}',
        '&inote_$i'.toLowerCase(), '&INOTE_$i'.toLowerCase(),
      ];
      for (String key in inoteKeyVariants) {
        if (data.containsKey(key)) {
          inote = data[key];
          break;
        }
      }
      
      NoteStats? stats;
      BreakStats? breakStats;
      Map<String, List<String>>? breakDetails;
      if (inote != null && inote.isNotEmpty) {
        stats = parseInote(inote);
        List<String> validSegments = extractValidSegments(inote);
        breakStats = countBreakTypes(validSegments);
        breakDetails = collectBreakDetails(validSegments);
      }
      
      if (level != null || charter != null || inote != null) {
        charts.add(ChartData(
          difficultyIndex: i,
          level: level ?? '',
          charter: charter ?? '',
          inote: inote ?? '',
          stats: stats,
          breakStats: breakStats,
          breakDetails: breakDetails,
        ));
      }
    }

    final rawDefaultCharter = (data['&des'] ?? '').trim();
    return MaidataData(
      title: data['&title'] ?? '',
      wholeBpm: double.tryParse((data['&wholebpm'] ?? '').trim())?.round() ?? 0,
      artist: data['&artist'] ?? '',
      artistId: int.tryParse(data['&artistid'] ?? '') ?? 0,
      shortId: int.tryParse(data['&shortid'] ?? '') ?? 0,
      genre: data['&genre'] ?? '',
      genreId: int.tryParse(data['&genreid'] ?? '') ?? 0,
      cabinet: data['&cabinet'] ?? '',
      version: data['&version'] ?? '',
      defaultCharter: rawDefaultCharter == '-' ? '' : rawDefaultCharter,
      fixedOptions: fixedOptions(content),
      charts: charts,
      rawContent: content,
    );
  }

  static List<String> parseSlideSegments(String segment) {
    List<String> parts = [];
    List<String> splitParts = segment.split(_patternModifiers);

    bool isFirst = true;
    for (String part in splitParts) {
      if (part.isEmpty) continue;

      if (part.contains("[")) {
        parts.add(part);
        isFirst = false;
      } else if (isFirst) {
        parts.add(part);
        isFirst = false;
      }
    }
    return parts;
  }

  static List<String> extractValidSegments(String text) {
    List<String> result = [];

    // 1. 按逗号分割所有片段
    List<String> segments = text.split(",");

    // 2. 遍历清洗
    for (String seg in segments) {
      // 去首尾空白
      String clean = seg.trim();

      // 移除所有 {数字}、(数字)、(小数) 模式
      clean = clean.replaceAll(RegExp(r'\{\d+}'), '');
      clean = clean.replaceAll(RegExp(r'\(\d+\)'), '');
      clean = clean.replaceAll(RegExp(r'\(\d+\.\d+\)'), '');

      // 跳过空字符串
      if (clean.isEmpty) continue;

      // 跳过 {数字} / (数字)
      if (_patternPlaceholder.hasMatch(clean)) continue;

      // 跳过 (数字){数字} 形式
      if (_patternParenthesisBrace.hasMatch(clean)) continue;

      // 跳过单独 E
      if (clean == "E") continue;

      // 跳过 &inote_num=数字
      if (_patternInote.hasMatch(clean)) continue;

      // 如果包含 / 则拆分
      if (clean.contains("/")) {
        List<String> parts = clean.split("/");
        for (String part in parts) {
          String trimmedPart = part.trim();
          if (trimmedPart.isNotEmpty) {
            _processSegment(trimmedPart, result);
          }
        }
      } else {
        _processSegment(clean, result);
      }
    }

    return result;
  }

  static void _processSegment(String segment, List<String> result) {
    // 星星音符模式，如 1?<4[8:1]，直接添加，不拆分
    if (_patternStarNote.hasMatch(segment)) {
      result.add(segment);
      return;
    }
    
    bool hasModifier = segment.contains(RegExp(r'[-<>^vpqszwV]')) ||
        segment.contains("pp") ||
        segment.contains("qq");

    if (hasModifier) {
      List<String> parsedParts = parseSlideSegments(segment);
      result.addAll(parsedParts);
    } else {
      result.add(segment);
    }
  }

  static NoteType classifyNote(String note) {
    if (note.contains("b")) {
      return NoteType.BREAK;
    }
    if (_patternHold.hasMatch(note)) {
      return NoteType.HOLD;
    }
    if (_patternTouch.hasMatch(note)) {
      return NoteType.TOUCH;
    }
    // 星星音符模式，如 1?<4[8:1]，直接归为 SLIDE
    if (_patternStarNote.hasMatch(note)) {
      return NoteType.SLIDE;
    }
    if (_patternTap.hasMatch(note)) {
      return NoteType.TAP;
    }
    if (_patternBracket.hasMatch(note)) {
      return NoteType.SLIDE;
    }
    //debugPrint("[DEBUG] Unknown type: '$note'");
    return NoteType.SLIDE;
  }

  static List<int> countNoteTypes(List<String> notes) {
    List<int> counts = List.filled(NoteType.values.length, 0);
    for (String note in notes) {
      NoteType type = classifyNote(note);
      counts[type.index]++;
    }
    return counts;
  }

  static BreakType classifyBreak(String note) {
    // 保护套绝赞：带有x的
    if (note.contains('x')) {
      return BreakType.PROTECTED;
    }
    // 真绝赞TAP：形如1b的break
    RegExp trueZettaiTapPattern = RegExp(r'^\d+b$');
    if (trueZettaiTapPattern.hasMatch(note)) {
      return BreakType.TRUE_ZETTAI_TAP;
    }
    // 真绝赞HOLD：形如1bh，1hb,1bh[xxx],1hb[xxx]的break
    RegExp trueZettaiHoldPattern = RegExp(r'^\d+b(h(\[.*\])?)?$|^\d+hb(\[.*\])?$');
    if (trueZettaiHoldPattern.hasMatch(note)) {
      return BreakType.TRUE_ZETTAI_HOLD;
    }
    // 绝赞星星：不属于以上两种的
    return BreakType.STAR;
  }

  static BreakStats countBreakTypes(List<String> notes) {
    int trueZettaiTap = 0;
    int trueZettaiHold = 0;
    int protectedZettai = 0;
    int star = 0;
    
    for (String note in notes) {
      if (note.contains('b')) {
        BreakType type = classifyBreak(note);
        switch (type) {
          case BreakType.TRUE_ZETTAI_TAP:
            trueZettaiTap++;
            break;
          case BreakType.TRUE_ZETTAI_HOLD:
            trueZettaiHold++;
            break;
          case BreakType.PROTECTED:
            protectedZettai++;
            break;
          case BreakType.STAR:
            star++;
            break;
        }
      }
    }
    
    return BreakStats(
      trueZettaiTap: trueZettaiTap,
      trueZettaiHold: trueZettaiHold,
      protectedZettai: protectedZettai,
      star: star,
    );
  }

  static Map<String, List<String>> collectBreakDetails(List<String> notes) {
    List<String> trueZettaiTapList = [];
    List<String> trueZettaiHoldList = [];
    List<String> protectedList = [];
    List<String> starList = [];
    
    for (String note in notes) {
      if (note.contains('b')) {
        BreakType type = classifyBreak(note);
        switch (type) {
          case BreakType.TRUE_ZETTAI_TAP:
            trueZettaiTapList.add(note);
            break;
          case BreakType.TRUE_ZETTAI_HOLD:
            trueZettaiHoldList.add(note);
            break;
          case BreakType.PROTECTED:
            protectedList.add(note);
            break;
          case BreakType.STAR:
            starList.add(note);
            break;
        }
      }
    }
    
    return {
      'trueZettaiTap': trueZettaiTapList,
      'trueZettaiHold': trueZettaiHoldList,
      'protected': protectedList,
      'star': starList,
    };
  }

  static List<List<String>> collectByType(List<String> notes) {
    List<List<String>> result = List.generate(NoteType.values.length, (_) => []);
    for (String note in notes) {
      NoteType type = classifyNote(note);
      result[type.index].add(note);
    }
    return result;
  }

  static void debugPrintGroups(List<String> notes) {
    List<List<String>> groups = collectByType(notes);
    List<NoteType> types = NoteType.values;
    debugPrint('===== 各类型字符组集合 =====');
    for (int i = 0; i < types.length; i++) {
      List<String> group = groups[i];
      debugPrint('${types[i]}: 共 ${group.length} 个');
      int batchSize = 30;
      for (int j = 0; j < group.length; j += batchSize) {
        int end = j + batchSize;
        if (end > group.length) end = group.length;
        List<String> batch = group.sublist(j, end);
        debugPrint('  [${j+1}-$end]: ${batch.join(', ')}');
      }
      if (i < types.length - 1) {
        debugPrint('----------------------------');
      }
    }
  }

  static NoteStats parseInote(String inote) {
    List<String> validSegments = extractValidSegments(inote);
    final counts = List<int>.filled(NoteType.values.length, 0);
    var protectedNotes = 0;
    var unprotectedNotes = 0;
    var protectedTap = 0;
    var protectedHold = 0;
    for (final note in validSegments) {
      final type = classifyNote(note);
      counts[type.index]++;
      if (type == NoteType.TAP || type == NoteType.HOLD) {
        if (note.contains('x')) {
          protectedNotes++;
          if (type == NoteType.TAP) protectedTap++;
          if (type == NoteType.HOLD) protectedHold++;
        } else {
          unprotectedNotes++;
        }
      } else if (type == NoteType.BREAK) {
        final breakType = classifyBreak(note);
        if (breakType == BreakType.PROTECTED) {
          protectedNotes++;
        } else if (breakType == BreakType.TRUE_ZETTAI_TAP ||
            breakType == BreakType.TRUE_ZETTAI_HOLD) {
          unprotectedNotes++;
        }
      }
    }
    
    //debugPrintGroups(validSegments);
    
    return NoteStats(
      total: validSegments.length,
      tap: counts[NoteType.TAP.index],
      hold: counts[NoteType.HOLD.index],
      slide: counts[NoteType.SLIDE.index],
      breakNote: counts[NoteType.BREAK.index],
      touch: counts[NoteType.TOUCH.index],
      protectedNotes: protectedNotes,
      unprotectedNotes: unprotectedNotes,
      protectedTap: protectedTap,
      protectedHold: protectedHold,
    );
  }

  static Song toSong(MaidataData maidata) {
    List<double> ds = [];
    List<String> level = [];
    List<int> cids = [];
    List<Chart> charts = [];
    
    List<int> availableDifficulties = maidata.charts
        .map((c) => c.difficultyIndex)
        .where((idx) => idx >= 2 && idx <= 7)
        .toList()
        ..sort();
    
    bool hasFewDifficulties = availableDifficulties.length <= 2;
    
    for (int diffIdx in availableDifficulties) {
      ChartData chartData = maidata.charts.firstWhere(
        (c) => c.difficultyIndex == diffIdx,
      );
      
      double? dsValue = _parseLevelToDs(chartData.level);
      ds.add(dsValue ?? 0.0);
      
      String levelStr;
      if (hasFewDifficulties) {
        levelStr = _convertDsToLevelUncertain(dsValue ?? 0.0);
      } else {
        levelStr = _convertDsToLevel(dsValue ?? 0.0);
      }
      level.add(levelStr);
      
      cids.add(0);
      
      List<int> notes = [];
      if (chartData.stats != null) {
        notes = [
          chartData.stats!.tap,
          chartData.stats!.hold,
          chartData.stats!.slide,
          chartData.stats!.breakNote,
          chartData.stats!.touch,
        ];
      } else {
        notes = [0, 0, 0, 0, 0];
      }
      
      charts.add(Chart(
        notes: notes,
        charter: chartData.charter,
      ));
    }
    
    String type = _determineType(maidata.cabinet);
    
    return Song(
      id: maidata.shortId.toString(),
      title: maidata.title,
      type: type,
      ds: ds,
      level: level,
      cids: cids,
      charts: charts,
      basicInfo: BasicInfo(
        title: maidata.title,
        artist: maidata.artist,
        genre: _mapGenre(maidata.genre),
        bpm: maidata.wholeBpm,
        releaseDate: '',
        from: maidata.version,
        isNew: false,
      ),
    );
  }
  
  static String _convertDsToLevelUncertain(double ds) {
    if (ds <= 0) return '?';
    
    int integerPart = ds.floor();
    double decimalPart = ds - integerPart;
    
    if (decimalPart >= 0.6) {
      return '${integerPart}+?';
    } else {
      return '${integerPart}?';
    }
  }
  
  static String _mapGenre(String genre) {
    final Map<String, String> genreMapping = {
      'maimai': '舞萌',
      'POPSアニメ': '流行&动漫',
      'niconicoボーカロイド': 'niconico & VOCALOID',
      'ゲームバラエティ': '其他游戏',
      '東方Project': '东方Project',
      'オンゲキCHUNITHM': '音击&中二节奏',
    };
    return genreMapping[genre] ?? genre;
  }
  
  static String _determineType(String cabinet) {
    if (cabinet.toUpperCase() == 'DX') {
      return 'DX';
    } else if (cabinet.toUpperCase() == 'SD') {
      return 'SD';
    } else {
      return ChartDifficulty.utageLabel;
    }
  }
  
  static double? _parseLevelToDs(String levelStr) {
    if (levelStr.isEmpty) return null;
    
    String str = levelStr.replaceAll('?', '');
    
    if (str.contains('+')) {
      String numPart = str.replaceAll('+', '');
      int? intPart = int.tryParse(numPart);
      if (intPart != null) {
        return intPart + 0.6;
      }
    }
    
    double? parsed = double.tryParse(str);
    if (parsed != null) {
      return parsed;
    }
    
    return null;
  }
  
  static String _convertDsToLevel(double ds) {
    if (ds <= 0) return '?';
    
    int integerPart = ds.floor();
    double decimalPart = ds - integerPart;
    
    if (decimalPart >= 0.6) {
      return '${integerPart}+';
    } else {
      return '$integerPart';
    }
  }
}

enum NoteType {
  TAP,
  HOLD,
  SLIDE,
  BREAK,
  TOUCH,
}

enum BreakType {
  TRUE_ZETTAI_TAP,  // 真绝赞TAP：形如1b的break
  TRUE_ZETTAI_HOLD, // 真绝赞HOLD：形如1bh，1hb,1bh[xxx],1hb[xxx]的break
  PROTECTED,        // 保护套绝赞：带有x的
  STAR,             // 绝赞星星：不属于以上两种的
}

class BreakStats {
  final int trueZettaiTap;
  final int trueZettaiHold;
  final int protectedZettai;
  final int star;

  BreakStats({
    required this.trueZettaiTap,
    required this.trueZettaiHold,
    required this.protectedZettai,
    required this.star,
  });

  @override
  String toString() {
    return 'BreakStats{trueZettaiTap: $trueZettaiTap, trueZettaiHold: $trueZettaiHold, protectedZettai: $protectedZettai, star: $star}';
  }
}

class NoteStats {
  final int total;
  final int tap;
  final int hold;
  final int slide;
  final int breakNote;
  final int touch;
  /// TAP/HOLD 中含 x 的音符，以及 BREAK 中的保护套绝赞。
  final int protectedNotes;
  /// TAP/HOLD 中不含 x 的音符，以及真绝赞 TAP/HOLD；不含绝赞星星。
  final int unprotectedNotes;
  /// 仅普通 TAP/HOLD 中含 x 的数量，BREAK 的保护套绝赞单独统计。
  final int protectedTap;
  final int protectedHold;

  NoteStats({
    required this.total,
    required this.tap,
    required this.hold,
    required this.slide,
    required this.breakNote,
    required this.touch,
    this.protectedNotes = 0,
    this.unprotectedNotes = 0,
    this.protectedTap = 0,
    this.protectedHold = 0,
  });

  @override
  String toString() {
    return 'NoteStats{total: $total, tap: $tap, hold: $hold, slide: $slide, break: $breakNote, touch: $touch}';
  }
}

class ChartData {
  final int difficultyIndex;
  final String level;
  final String charter;
  final String inote;
  final NoteStats? stats;
  final BreakStats? breakStats;
  final Map<String, List<String>>? breakDetails;

  ChartData({
    required this.difficultyIndex,
    required this.level,
    required this.charter,
    required this.inote,
    this.stats,
    this.breakStats,
    this.breakDetails,
  });

  String get difficultyName {
    return ChartDifficulty.maidataLabelOf(difficultyIndex);
  }
}

class MaidataData {
  final String title;
  final int wholeBpm;
  final String artist;
  final int artistId;
  final int shortId;
  final String genre;
  final int genreId;
  final String cabinet;
  final String version;
  final String defaultCharter;
  final List<ChartData> charts;
  final String rawContent;
  final List<String> fixedOptions;

  MaidataData({
    required this.title,
    required this.wholeBpm,
    required this.artist,
    required this.artistId,
    required this.shortId,
    required this.genre,
    required this.genreId,
    required this.cabinet,
    required this.version,
    this.defaultCharter = '',
    required this.charts,
    required this.rawContent,
    this.fixedOptions = const [],
  });
}
