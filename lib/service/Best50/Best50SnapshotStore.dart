import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'Best50PngMetadata.dart';

class Best50SnapshotStore {
  static const maxSnapshots = 30;
  static const maxInspectImageBytes = 25 * 1024 * 1024;
  static const kindStructured = 'structured';
  static const kindImage = 'image';

  static bool isImageArchive(Map<String, dynamic> snapshot) =>
      snapshot['kind'] == kindImage;
  static String formatDateNow([DateTime? now]) =>
      (now ?? DateTime.now()).toString().substring(0, 16);
  static String keyForAccount(String accountKey) => 'b50_snapshots_$accountKey';

  static Future<List<Map<String, dynamic>>> load(String accountKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(keyForAccount(accountKey));
    if (raw == null) return [];
    final rows = jsonDecode(raw) as List;
    return rows
        .cast<Map<String, dynamic>>()
        .map(Best50PngMetadata.normalizeSnapshot)
        .toList();
  }

  static Future<Directory> _directory(String accountKey) async {
    if (accountKey.isEmpty ||
        accountKey == '.' ||
        accountKey == '..' ||
        accountKey.contains(RegExp(r'[\\/:]'))) {
      throw const FormatException('账号无效，请重新选择账号');
    }
    final root = await getApplicationSupportDirectory();
    return Directory(p.join(root.path, 'b50_history_images', accountKey));
  }

  static Future<void> _cleanup(String accountKey, dynamic path) async {
    if (path is! String) return;
    try {
      final dir = await _directory(accountKey);
      if (!p.equals(p.dirname(path), dir.path) ||
          !RegExp(r'^[0-9a-f-]{36}\.(png|jpe?g|webp)$')
              .hasMatch(p.basename(path))) return;
      await File(path).delete();
    } catch (_) {
      // 归档副本可能已被系统清理。
    }
  }

  static Future<List<Map<String, dynamic>>> _save(
      String accountKey,
      List<Map<String, dynamic>> rows,
      List<Map<String, dynamic>> removed) async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(keyForAccount(accountKey), jsonEncode(rows))) {
      throw const FileSystemException('快照保存失败，请检查剩余空间后重试');
    }
    for (final row in removed) {
      if (!rows.any((item) => item['imagePath'] == row['imagePath'])) {
        await _cleanup(accountKey, row['imagePath']);
      }
    }
    return rows;
  }

  static Future<List<Map<String, dynamic>>> _insert(
      String accountKey, Map<String, dynamic> item) async {
    final rows = await load(accountKey);
    rows.insert(0, item);
    return _save(accountKey, rows.take(maxSnapshots).toList(),
        rows.skip(maxSnapshots).toList());
  }

  static Future<List<Map<String, dynamic>>> saveStructured(
    String accountKey, {
    required int rating,
    required List<Map<String, dynamic>> sdSongs,
    required List<Map<String, dynamic>> dxSongs,
    String? date,
    int? timestamp,
    String? note,
    String? sourceImagePath,
  }) {
    final now = timestamp == null
        ? DateTime.now()
        : DateTime.fromMillisecondsSinceEpoch(timestamp);
    return _insert(
        accountKey,
        Best50PngMetadata.normalizeSnapshot({
          'kind': kindStructured,
          'date': date ?? formatDateNow(now),
          'timestamp': timestamp ?? now.millisecondsSinceEpoch,
          'rating': rating,
          'charts': {'sd': sdSongs, 'dx': dxSongs},
          if (note != null) 'note': note,
          if (sourceImagePath != null) 'sourceImagePath': sourceImagePath,
        }));
  }

  static Future<Map<String, dynamic>?> inspectImageFile(File imageFile) async {
    try {
      if (!await imageFile.exists() ||
          await imageFile.length() > maxInspectImageBytes) return null;
      return Best50PngMetadata.extract(await imageFile.readAsBytes());
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> saveImageArchive(
    String accountKey, {
    required File sourceFile,
    required String date,
    int rating = 0,
    String note = '',
  }) async {
    if (await sourceFile.length() > maxInspectImageBytes)
      throw const FormatException('请选择不超过 25 MB 的图片');
    final suffix = p.extension(sourceFile.path).toLowerCase();
    final ext = const ['.png', '.jpg', '.jpeg', '.webp'].contains(suffix)
        ? suffix
        : '.png';
    final dir = await _directory(accountKey);
    await dir.create(recursive: true);
    final path = p.join(dir.path, '${const Uuid().v4()}$ext');
    try {
      await sourceFile.copy(path);
      return await _insert(accountKey, {
        'kind': kindImage,
        'date': date,
        'timestamp': DateTime.now().millisecondsSinceEpoch,
        'rating': rating,
        'note': note,
        'imagePath': path
      });
    } catch (_) {
      await _cleanup(accountKey, path);
      rethrow;
    }
  }

  static Future<List<Map<String, dynamic>>> importFromJson(
      String accountKey, String jsonText) async {
    const invalid = FormatException('JSON 格式不正确，需要包含 rating 与 charts.sd/dx 列表');
    dynamic root;
    try {
      root = jsonDecode(jsonText);
    } on FormatException {
      throw invalid;
    }
    if (root is! Map) throw invalid;
    final item = root['snapshot'] ?? root['data'] ?? root;
    if (item is! Map || item['rating'] is! num || item['charts'] is! Map)
      throw invalid;
    List<Map<String, dynamic>> songs(String key) {
      final rows = item['charts'][key];
      if (rows is! List || rows.any((row) => row is! Map<String, dynamic>))
        throw invalid;
      return rows.cast<Map<String, dynamic>>();
    }

    return saveStructured(accountKey,
        rating: (item['rating'] as num).toInt(),
        sdSongs: songs('sd'),
        dxSongs: songs('dx'),
        date: item['date']?.toString(),
        timestamp: int.tryParse(item['timestamp'].toString()),
        note: item['note']?.toString());
  }

  static String exportToJson(Map<String, dynamic> snapshot) =>
      const JsonEncoder.withIndent('  ')
          .convert(Best50PngMetadata.normalizeSnapshot(snapshot));

  static Future<List<Map<String, dynamic>>> deleteAt(
      String accountKey, int index) async {
    final rows = await load(accountKey);
    if (index < 0 || index >= rows.length) return rows;
    final removed = rows.removeAt(index);
    return _save(accountKey, rows, [removed]);
  }
}
