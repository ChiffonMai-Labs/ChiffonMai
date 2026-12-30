import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class Best50PngMetadata {
  static const keyword = 'ChiffonMaiB50';
  static const maxPayloadBytes = 512 * 1024;
  static const _signature = [137, 80, 78, 71, 13, 10, 26, 10];
  static final _prefix = ascii.encode('$keyword\x00');
  static final _table = List<int>.generate(256, (value) {
    for (var i = 0; i < 8; i++) {
      value = (value >>> 1) ^ (value.isOdd ? 0xedb88320 : 0);
    }
    return value;
  });

  static int _crc(Uint8List bytes, int start, int end) {
    var crc = 0xffffffff;
    for (var i = start; i < end; i++) {
      crc = _table[(crc ^ bytes[i]) & 255] ^ (crc >>> 8);
    }
    return crc ^ 0xffffffff;
  }

  static Map<String, dynamic> buildCompactPayload({
    required int rating,
    required List<Map<String, dynamic>> sdSongs,
    required List<Map<String, dynamic>> dxSongs,
    String? date,
    int? timestamp,
  }) {
    const fields = [
      'song_id',
      'title',
      'type',
      'level',
      'level_index',
      'ds',
      'achievements',
      'ra',
      'dxScore',
      'fc',
      'fs',
      'rate'
    ];
    Map<String, dynamic> compact(Map<String, dynamic> song) {
      final row = {
        for (final key in fields)
          if (song[key] != null) key: song[key]
      };
      return row;
    }

    final now = timestamp == null
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(timestamp);
    return normalizeSnapshot({
      'v': 1,
      'date': date ?? now.toString().substring(0, 16),
      'timestamp': timestamp ?? now.millisecondsSinceEpoch,
      'rating': rating,
      'charts': {
        'sd': sdSongs.map(compact).toList(),
        'dx': dxSongs.map(compact).toList()
      },
    });
  }

  // 历史存档与外部图片可能沿用旧类型，保留额外字段且不修改原数据。
  static Map<String, dynamic> normalizeSnapshot(Map<String, dynamic> snapshot) {
    final charts = snapshot['charts'];
    if (charts is! Map<String, dynamic>) return snapshot;
    Map<String, dynamic> normalizeSong(Map<String, dynamic> song) {
      if (song['type'] == null) return song;
      final type = switch (song['type'].toString().toLowerCase()) {
        'dx' => 'DX',
        'utage' || '宴' => '宴',
        _ => 'ST',
      };
      return {...song, 'type': type};
    }

    return {
      ...snapshot,
      'charts': {
        ...charts,
        for (final key in ['sd', 'dx'])
          if (charts[key] is List)
            key: [
              for (final song in charts[key])
                if (song is Map<String, dynamic>) normalizeSong(song) else song,
            ],
      },
    };
  }

  static bool _valid(Map<String, dynamic> payload) {
    final charts = payload['charts'];
    return payload['v'] == 1 &&
        payload['rating'] is num &&
        charts is Map &&
        charts['sd'] is List &&
        charts['dx'] is List;
  }

  static bool _matches(Uint8List bytes, int offset, List<int> prefix) {
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[offset + i] != prefix[i]) return false;
    }
    return true;
  }

  // 即使已经找到快照，也要验证后续块和文件末尾，避免接受截断图片。
  static int _scan(Uint8List bytes, void Function(int start, int end) onText) {
    final view = ByteData.sublistView(bytes);
    if (!_matches(bytes, 0, _signature)) throw const FormatException();
    var hasData = false;
    var pos = 8;
    while (pos + 12 <= bytes.length) {
      final size = view.getUint32(pos);
      final end = pos + 8 + size;
      if (end + 4 > bytes.length ||
          _crc(bytes, pos + 4, end) != view.getUint32(end))
        throw const FormatException();
      final type = ascii.decode(Uint8List.sublistView(bytes, pos + 4, pos + 8));
      if ((pos == 8) != (type == 'IHDR') || (type == 'IHDR' && size != 13))
        throw const FormatException();
      if (type == 'IDAT') hasData = true;
      if (type == 'IEND') {
        if (size != 0 || end + 4 != bytes.length || !hasData)
          throw const FormatException();
        return pos;
      }
      if (type == 'tEXt' &&
          size >= _prefix.length &&
          _matches(bytes, pos + 8, _prefix)) {
        onText(pos, end + 4);
      }
      pos = end + 4;
    }
    throw const FormatException();
  }

  static Uint8List embed(Uint8List pngBytes, Map<String, dynamic> snapshot) {
    try {
      if (!_valid(snapshot)) return pngBytes;
      final raw = utf8.encode(jsonEncode(normalizeSnapshot(snapshot)));
      if (raw.length > maxPayloadBytes) return pngBytes;
      final encoded = ascii.encode(base64Encode(zlib.encode(raw)));
      final size = _prefix.length + encoded.length;
      if (size > maxPayloadBytes) return pngBytes;
      final chunk = Uint8List(12 + size);
      final view = ByteData.sublistView(chunk)..setUint32(0, size);
      chunk.setAll(4, ascii.encode('tEXt'));
      chunk.setAll(8, _prefix);
      chunk.setAll(8 + _prefix.length, encoded);
      view.setUint32(8 + size, _crc(chunk, 4, 8 + size));
      final out = BytesBuilder(copy: false);
      var offset = 0;
      final end = _scan(pngBytes, (start, next) {
        out.add(Uint8List.sublistView(pngBytes, offset, start));
        offset = next;
      });
      out.add(Uint8List.sublistView(pngBytes, offset, end));
      out.add(chunk);
      out.add(Uint8List.sublistView(pngBytes, end));
      return out.takeBytes();
    } catch (_) {
      return pngBytes;
    }
  }

  static Map<String, dynamic>? extract(Uint8List imageBytes) {
    try {
      Uint8List? text;
      _scan(imageBytes, (start, end) {
        if (text != null || end - start - 12 > maxPayloadBytes)
          throw const FormatException();
        text = Uint8List.sublistView(
            imageBytes, start + 8 + _prefix.length, end - 4);
      });
      if (text == null) return null;
      final compressed = base64Decode(ascii.decode(text!));
      final output = _PayloadSink();
      zlib.decoder.startChunkedConversion(output)
        ..add(compressed)
        ..close();
      final payload = jsonDecode(utf8.decode(output.bytes.takeBytes()))
          as Map<String, dynamic>;
      return _valid(payload) ? normalizeSnapshot(payload) : null;
    } catch (_) {
      return null;
    }
  }
}

// 同时限制解压后的大小，避免小图片携带超大文本。
class _PayloadSink implements Sink<List<int>> {
  final bytes = BytesBuilder();
  @override
  void add(List<int> data) {
    if (bytes.length + data.length > Best50PngMetadata.maxPayloadBytes)
      throw const FormatException();
    bytes.add(data);
  }

  @override
  void close() {}
}
