import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../api/ApiUrls.dart';
import '../../manager/Song/ChartConstantHistoryManager.dart';
import '../../utils/JsonIsolate.dart';
import '../../utils/SecureCredentialStore.dart';
import '../Sync/LuoXueScoreUploadService.dart';

typedef LxnsRow = Map<String, dynamic>;
typedef LxnsChart = ({int song, int level});

enum LxnsFailure { account, access, network, storage, limited }

/// 仅在用户主动同步时直连落雪。与普通成绩、备份和社区上传队列隔离。
class LxnsLocalHistory {
  final String account;
  final LxnsChart? chart;
  final bool recent;
  LxnsLocalHistory(this.account, {this.chart, this.recent = false}) {
    if (!RegExp(r'^[1-9]\d{0,19}$').hasMatch(account)) {
      throw LxnsFailure.account;
    }
  }

  String get _name => chart == null
      ? (recent ? 'recent' : 'trend')
      : 'chart_${chart!.song}_${chart!.level}';
  String get _credential => 'local_lxns_key_$account';
  Future<Directory> get _dir async => Directory(
      '${(await getApplicationSupportDirectory()).path}/lxns_local/$account');

  Future<String?> key() => SecureCredentialStore.read(_credential);
  Future<void> forget() => SecureCredentialStore.delete(_credential);
  Future<void> clear() async {
    await forget();
    final dir = await _dir;
    if (await dir.exists()) await dir.delete(recursive: true);
  }

  bool _valid(LxnsRow row) {
    if (chart == null && !recent) {
      final date = row['date'];
      return date is String &&
          date.length >= 10 &&
          DateTime.tryParse(date) != null &&
          row['total'] is int;
    }
    final stamp = row['play_time'] ?? row['upload_time'];
    return row['achievements'] is num &&
        row['id'] is int &&
        row['level_index'] is int &&
        stamp is String &&
        DateTime.tryParse(stamp) != null;
  }

  Future<List<LxnsRow>> read() async {
    final file = File('${(await _dir).path}/$_name.json');
    if (!await file.exists()) return [];
    final rows = await decodeJsonInBackground(await file.readAsString());
    final list = (rows as List).cast<LxnsRow>().toList();
    if (!list.every(_valid)) throw LxnsFailure.storage;
    return list;
  }

  final failedVersions = <String>[];
  final foundVersions = <String>[];
  bool emptyResponse = false;
  bool limited = false;

  Future<List<LxnsRow>> sync(
      String token, String version, Future<bool> Function() active) async {
    final trend = chart == null && !recent;
    final versions = trend && version.isEmpty
        ? ChartConstantHistoryManager.defaultCnVersions.reversed
            .map((v) => v.id)
            .toList()
        : [version];
    final rows = <LxnsRow>[];
    limited = false;
    failedVersions.clear();
    foundVersions.clear();
    for (final v in versions) {
      if (!await active()) throw LxnsFailure.account;
      try {
        final batch = await _fetch(token, v);
        if (trend && batch.isNotEmpty) foundVersions.add(v);
        rows.addAll(batch);
      } on LxnsFailure catch (e) {
        if (trend && e == LxnsFailure.limited && rows.isNotEmpty) {
          limited = true;
          failedVersions.addAll(versions.skip(versions.indexOf(v)));
          break;
        }
        if (!trend || e != LxnsFailure.network || versions.length == 1) rethrow;
        failedVersions.add(v);
      }
      if (v != versions.last) {
        await Future<void>.delayed(const Duration(milliseconds: 550));
      }
    }
    if (failedVersions.length == versions.length) throw LxnsFailure.network;
    emptyResponse = rows.isEmpty;
    return _persist(rows, token, trend, active);
  }

  Future<List<LxnsRow>> _fetch(String token, String version) async {
    final c = chart;
    final route = c != null
        ? 'score/history'
        : recent
            ? 'recents'
            : 'trend';
    final uri =
        Uri.parse('${ApiUrls.LuoXueApiBaseUrl}/maimai/player/$account/$route')
            .replace(queryParameters: {
      if (c != null) ...{
        'song_id': LuoXueScoreUploadService.toLxnsSongId(c.song).toString(),
        'song_type': LuoXueScoreUploadService.toLxnsSongType(
            divingFishId: c.song, type: c.song >= 10000 ? 'DX' : 'ST'),
        'level_index': c.level.toString(),
      } else if (!recent && version.isNotEmpty)
        'version': version,
    });
    final client = http.Client();
    late final List<LxnsRow> rows;
    try {
      // 不使用带业务日志和自动附加认证头的通用客户端，也不跟随重定向。
      final req = http.Request('GET', uri)
        ..followRedirects = false
        ..headers['Authorization'] = token;
      final res = await client.send(req).timeout(const Duration(seconds: 15));
      if (res.statusCode == 401 || res.statusCode == 403) {
        throw LxnsFailure.access;
      }
      if (res.statusCode == 404 && recent) {
        final body = jsonDecode(await res.stream
            .bytesToString(utf8)
            .timeout(const Duration(seconds: 10)));
        if (body is Map && body['message'] == 'score not found') return [];
      }
      if (res.statusCode == 429) throw LxnsFailure.limited;
      if (res.statusCode != 200) throw LxnsFailure.network;
      final decoded = await decodeJsonInBackground(await res.stream
          .bytesToString(utf8)
          .timeout(const Duration(seconds: 20)));
      if (decoded is! Map ||
          decoded['success'] != true ||
          decoded['data'] is! List) {
        throw LxnsFailure.network;
      }
      rows = (decoded['data'] as List).cast<LxnsRow>().toList();
      if (!rows.every(_valid)) throw LxnsFailure.network;
    } on LxnsFailure {
      rethrow;
    } catch (_) {
      throw LxnsFailure.network;
    } finally {
      client.close();
    }
    return rows;
  }

  Future<List<LxnsRow>> importRows(
      List<LxnsRow> incoming, Future<bool> Function() active) async {
    if (!incoming.every(_valid)) throw LxnsFailure.storage;
    final trend = chart == null && !recent;
    if (trend) return _persist(incoming, null, true, active);

    // 恢复落雪存档的类型值，避免导出后再导入产生重复记录。
    final rows = <LxnsRow>[];
    for (final row in incoming) {
      final type = switch (row['type']) {
        'ST' => 'standard',
        'DX' => 'dx',
        '宴' => 'utage',
        final value => value,
      };
      final target = chart;
      if (target != null) {
        final id = row['id'] as int;
        final offset = type == 'utage'
            ? 100000
            : type == 'dx'
                ? 10000
                : 0;
        final song = id < offset ? id + offset : id;
        if (target.song != song || target.level != row['level_index']) continue;
      }
      rows.add({...row, 'type': type});
    }
    if (incoming.isNotEmpty && rows.isEmpty) throw LxnsFailure.storage;
    return _persist(rows, null, false, active);
  }

  Future<List<LxnsRow>> _persist(List<LxnsRow> rows, String? token, bool trend,
      Future<bool> Function() active) async {
    if (!await active()) throw LxnsFailure.account;
    final combined = merge(await read(), rows, trend: trend);
    final dir = await _dir;
    final data = await encodeJsonInBackground(combined);
    if (!await active()) throw LxnsFailure.account;
    await dir.create(recursive: true);
    final tmp = File('${dir.path}/$_name.tmp');
    await tmp.writeAsString(data, flush: true);
    if (!await active()) {
      if (await tmp.exists()) await tmp.delete();
      throw LxnsFailure.account;
    }
    await tmp.rename('${dir.path}/$_name.json');
    if (token != null && await active() && await key() != token) {
      await SecureCredentialStore.write(_credential, token);
    }
    return combined;
  }

  static String time(LxnsRow row) =>
      (row['date'] ?? row['play_time'] ?? row['upload_time']) as String;

  static List<LxnsRow> merge(List<LxnsRow> previous, List<LxnsRow> incoming,
      {required bool trend}) {
    final result = <Object, LxnsRow>{};
    for (final row in previous.followedBy(incoming)) {
      final Object id = trend
          ? row['date'] as String
          : (
              row['type'],
              row['id'],
              row['level_index'],
              time(row),
              row['achievements'],
              row['dx_score'],
              row['fc'],
              row['fs']
            );
      result[id] = row;
    }
    return result.values.toList()..sort((a, b) => time(b).compareTo(time(a)));
  }
}
