import '../../utils/ChartDifficulty.dart';
import '../../utils/StringUtil.dart';
import 'ChartHistoryCore.dart';
import 'LxnsLocalHistory.dart';

enum HistoryCsvKind { plays, ratingTrend, unknown }

class CsvImportPreview {
  final HistoryCsvKind kind;
  final List<RatingPoint> ratingPoints = [];
  final List<LxnsRow> lxnsRows = [];
  final List<String> skipReasons = [];
  int totalRows = 0;
  int get validCount => ratingPoints.length + lxnsRows.length;
  int get skippedCount => totalRows - validCount;
  DateTime? earliestTime, latestTime;
  CsvImportPreview(this.kind);

  void _include(DateTime time) {
    if (earliestTime == null || time.isBefore(earliestTime!))
      earliestTime = time;
    if (latestTime == null || time.isAfter(latestTime!)) latestTime = time;
  }
}

abstract final class HistoryCsvCodec {
  static const _plays = {
    'song_id': 'id songid 曲目id 歌曲id musicid',
    'song_name': 'songname title name 曲名 歌名 歌曲名称',
    'type': 'songtype charttype 类型 谱面类型',
    'level_index': 'levelindex difficultyindex diff 难度索引 difficulty',
    'level': '定数 等级 level_label',
    'achievements': 'achievement score acc 达成率 分数',
    'dx_score': 'dxscore dx分数 dx分',
    'dx_rating': 'dxrating ra rating 单曲ra',
    'fc': 'combo fullcombo 连击',
    'fs': 'sync fullsync 同步',
    'rate': 'rank grade 评级',
    'play_time': 'playtime playedat time 游玩时间',
    'upload_time': 'uploadtime uploadedat createdat 上传时间',
  };
  static const _trend = {
    'date': '日期 time timestamp date_time',
    'rating': 'total dx_rating dxrating ra 评分 rating值',
    'best35': 'b35 old old_rating',
    'best15': 'b15 new new_rating',
    'record_count': 'count records recordcount 曲目数 成绩数',
  };

  static String formatRow(List<String> cells) => cells
      .map((s) =>
          s.contains(RegExp('[",\r\n]')) ? '"${s.replaceAll('"', '""')}"' : s)
      .join(',');

  static List<List<String>> parseRows(String input) =>
      _scan(input).map((r) => r.cells).toList();

  // 只在引号外分行，保留字段里的原始换行符。格式错误随记录交给预览处理。
  static Iterable<({List<String> cells, bool invalid})> _scan(
      String input) sync* {
    var row = <String>[];
    final cell = StringBuffer();
    bool quoted = false, closed = false, invalid = false;
    void finish() {
      row.add(cell.toString());
      cell.clear();
      closed = false;
    }

    for (var i = input.startsWith('\uFEFF') ? 1 : 0; i < input.length; i++) {
      final c = input[i];
      if (quoted) {
        if (c != '"') {
          cell.write(c);
        } else if (i + 1 < input.length && input[i + 1] == '"') {
          cell.write('"');
          i++;
        } else {
          quoted = false;
          closed = true;
        }
      } else if (c == ',') {
        finish();
      } else if (c == '\r' || c == '\n') {
        finish();
        yield (cells: row, invalid: invalid);
        row = [];
        invalid = false;
        if (c == '\r' && i + 1 < input.length && input[i + 1] == '\n') i++;
      } else if (c == '"' && cell.isEmpty && !closed) {
        quoted = true;
      } else {
        if (closed || c == '"') invalid = true;
        cell.write(c);
      }
    }
    if (row.isNotEmpty || cell.isNotEmpty || quoted || closed) {
      finish();
      yield (cells: row, invalid: invalid || quoted);
    }
  }

  static String _type(String value) => switch (value.trim().toLowerCase()) {
        'utage' || '宴' || '宴会场' => '宴',
        'dx' || 'deluxe' => StringUtil.formatSongType('DX'),
        'st' || 'sd' || 'standard' || '' => StringUtil.formatSongType('ST'),
        _ => throw const FormatException('type'),
      };

  static String _encode(
      Iterable<String> columns, Iterable<List<Object?>> records, bool bom) {
    final out = StringBuffer(bom ? '\uFEFF' : '')
      ..write(formatRow(columns.toList()));
    for (final row in records) {
      out.write('\r\n');
      out.write(formatRow([for (final value in row) value?.toString() ?? '']));
    }
    return out.toString();
  }

  static String encodeRatingTrend(List<RatingPoint> points,
          {bool includeBom = true}) =>
      _encode(
          _trend.keys,
          points.map((p) => [
                p.day.toUtc().toIso8601String(),
                p.rating,
                p.best35,
                p.best15,
                p.recordCount
              ]),
          includeBom);

  static String encodePlays(List<LxnsRow> rows, {bool includeBom = true}) =>
      _encode(
          _plays.keys,
          rows.map((r) => [
                r['id'] ?? r['song_id'],
                r['song_name'] ?? r['title'],
                _type(r['type']?.toString() ?? ''),
                r['level_index'],
                r['level'],
                r['achievements'],
                r['dx_score'],
                r['dx_rating'],
                r['fc'],
                r['fs'],
                r['rate'],
                r['play_time'],
                r['upload_time']
              ]),
          includeBom);

  static String _normalize(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'[_\s-]'), '');
  static Map<String, int> _columns(
      List<String> header, Map<String, String> schema) {
    final aliases = {
      for (final field in schema.entries)
        for (final alias in [field.key, ...field.value.split(' ')])
          _normalize(alias): field.key
    };
    return {
      for (final (index, name) in header.indexed)
        if (aliases[_normalize(name)] case final String key) key: index
    };
  }

  static CsvImportPreview parse(String rawCsv) {
    final rows = _scan(rawCsv).iterator;
    if (!rows.moveNext()) return CsvImportPreview(HistoryCsvKind.unknown);
    final header = rows.current;
    final plays = _columns(header.cells, _plays);
    final trend = _columns(header.cells, _trend);
    final kind = header.invalid
        ? HistoryCsvKind.unknown
        : ['song_id', 'level_index', 'achievements'].every(plays.containsKey)
            ? HistoryCsvKind.plays
            : ['date', 'rating'].every(trend.containsKey)
                ? HistoryCsvKind.ratingTrend
                : HistoryCsvKind.unknown;
    final preview = CsvImportPreview(kind);
    final columns = kind == HistoryCsvKind.plays ? plays : trend;
    while (rows.moveNext()) {
      final row = rows.current;
      preview.totalRows++;
      try {
        if (kind == HistoryCsvKind.unknown) {
          throw const FormatException('header');
        }
        if (row.invalid || row.cells.length != header.cells.length) {
          throw const FormatException('CSV');
        }
        final fields = {
          for (final c in columns.entries) c.key: row.cells[c.value]
        };
        _read(preview, fields);
      } catch (error) {
        if (preview.skipReasons.length < 10) {
          final reason = error is FormatException ? error.message : 'CSV';
          preview.skipReasons.add('${preview.totalRows + 1}: $reason');
        }
      }
    }
    return preview;
  }

  static void _read(CsvImportPreview preview, Map<String, String> fields) {
    String get(String key) => fields[key]?.trim() ?? '';
    int integer(String key, {int min = 0}) {
      final value = int.tryParse(get(key), radix: 10);
      if (value == null || value < min) throw FormatException(key);
      return value;
    }

    int? optional(String key) => get(key).isEmpty ? null : integer(key);
    double number(String key) {
      final text = get(key);
      final value = double.tryParse(
          key == 'achievements' ? text.replaceFirst(RegExp(r'%$'), '') : text);
      if (value == null ||
          !value.isFinite ||
          value < 0 ||
          key == 'achievements' && value > 202) throw FormatException(key);
      return value;
    }

    DateTime? time(String key) {
      final text = get(key);
      if (text.isEmpty) return null;
      final parsed = DateTime.tryParse(text);
      if (parsed == null) throw FormatException(key);
      // DateTime.tryParse 会把不存在的日期进位到下个月。
      final parts = RegExp(r'^(\d{4})-?(\d{2})-?(\d{2})').firstMatch(text);
      if (parts != null) {
        final month = int.parse(parts[2]!);
        final day = int.parse(parts[3]!);
        final date = DateTime.utc(int.parse(parts[1]!), month, day);
        if (date.month != month || date.day != day) throw FormatException(key);
      }
      return parsed;
    }

    if (preview.kind == HistoryCsvKind.ratingTrend) {
      final date = time('date') ?? (throw const FormatException('date'));
      preview.ratingPoints.add(RatingPoint(
          tMs: date.millisecondsSinceEpoch,
          rating: integer('rating', min: 1),
          best35: optional('best35') ?? 0,
          best15: optional('best15') ?? 0,
          recordCount: optional('record_count') ?? 0));
      preview._include(date);
      return;
    }
    final label = get('level_index');
    final level =
        int.tryParse(label, radix: 10) ?? ChartDifficulty.indexOf(label);
    if (level == null || !ChartDifficulty.isValid(level)) {
      throw const FormatException('level_index');
    }
    final played = time('play_time'), uploaded = time('upload_time');
    final stamp =
        played ?? uploaded ?? (throw const FormatException('play_time'));
    final type = _type(get('type'));
    final achievements = number('achievements');
    if (type != '宴' && achievements > 101) {
      throw const FormatException('achievements');
    }
    preview.lxnsRows.add({
      'id': integer('song_id', min: 1),
      'type': type,
      'level_index': level,
      'achievements': achievements,
      'dx_score': optional('dx_score'),
      if (get('dx_rating').isNotEmpty) 'dx_rating': number('dx_rating'),
      for (final key in ['song_name', 'level', 'fc', 'fs', 'rate'])
        if (get(key).isNotEmpty) key: fields[key],
      if (played != null) 'play_time': get('play_time'),
      if (uploaded != null) 'upload_time': get('upload_time'),
    });
    preview._include(stamp);
  }
}
