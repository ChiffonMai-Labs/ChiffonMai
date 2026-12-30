import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../api/ApiUrls.dart';
import '../../l10n/AppMessages.dart';
import '../../utils/ApiClient.dart';
import '../../utils/AppError.dart';
import '../../utils/SecureCredentialStore.dart';
import '../../utils/StringUtil.dart';
import 'LxnsLocalHistory.dart';

enum RecentPlayMode { recent50, fullHistory }

class RecentPlayRecord {
  final int songId;
  final int rawSongId;
  final String songName;
  final String songType;
  final int levelIndex;
  final double achievements;
  final int dxScore;
  final double dxRating;
  final String? fc;
  final String? fs;
  final String? rate;
  final DateTime? playTime;
  final DateTime? uploadTime;
  final bool isUtage;

  const RecentPlayRecord({
    required this.songId,
    required this.rawSongId,
    required this.songName,
    required this.songType,
    required this.levelIndex,
    required this.achievements,
    required this.dxScore,
    required this.dxRating,
    required this.isUtage,
    this.fc,
    this.fs,
    this.rate,
    this.playTime,
    this.uploadTime,
  });

  DateTime? get effectiveTime => playTime ?? uploadTime;

  factory RecentPlayRecord.fromLxnsJson(Map<String, dynamic> json) {
    num number(dynamic value) => num.tryParse('$value') ?? 0;
    final id = number(json['id'] ?? json['song_id']).toInt();
    final rawType = json['type'].toString().toUpperCase();
    final utage = rawType == 'UTAGE' || rawType == '宴';
    final type = utage ? '宴' : StringUtil.formatSongType(rawType);
    final offset = utage
        ? 100000
        : type == 'DX'
            ? 10000
            : 0;
    return RecentPlayRecord(
      songId: id < offset ? id + offset : id,
      rawSongId: id,
      songName: (json['song_name'] ?? json['title'] ?? '').toString(),
      songType: type,
      levelIndex: number(json['level_index']).toInt(),
      achievements: number(json['achievements']).toDouble(),
      dxScore: number(json['dx_score'] ?? json['dxScore']).toInt(),
      dxRating: number(json['dx_rating'] ?? json['ra']).toDouble(),
      fc: json['fc']?.toString(),
      fs: json['fs']?.toString(),
      rate: json['rate']?.toString(),
      playTime: DateTime.tryParse(json['play_time'].toString()),
      uploadTime: DateTime.tryParse(json['upload_time'].toString()),
      isUtage: utage,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': rawSongId,
        'song_name': songName,
        'type': songType,
        'level_index': levelIndex,
        'achievements': achievements,
        'dx_score': dxScore,
        'dx_rating': dxRating,
        'fc': fc,
        'fs': fs,
        'rate': rate,
        'play_time': playTime?.toIso8601String(),
        'upload_time': uploadTime?.toIso8601String(),
      };
}

class RecentPlayResult {
  final List<RecentPlayRecord> records;
  final bool fromLocalCache;
  final bool fromServerCache;
  final bool usedPersonalKey;
  final DateTime? fetchedAt;

  const RecentPlayResult(
      {required this.records,
      required this.fromLocalCache,
      required this.fromServerCache,
      required this.usedPersonalKey,
      this.fetchedAt});
}

class RecentPlayService {
  static final RecentPlayService instance = RecentPlayService();
  final http.Client _client;
  final Future<http.Response> Function(Uri uri) _proxyGet;

  RecentPlayService(
      {http.Client? directClient,
      Future<http.Response> Function(Uri uri)? proxyGet})
      : _client = directClient ?? http.Client(),
        _proxyGet = proxyGet ?? ApiClient.get;

  LxnsLocalHistory _history(String code) {
    try {
      return LxnsLocalHistory(code);
    } on LxnsFailure {
      throw AppError(
          code: 'INVALID_FRIEND_CODE',
          userMessage: '落雪好友码格式不正确',
          suggestion: appL10n.lxAccount);
    }
  }

  Future<String?> readSavedKey(String friendCode) async =>
      _history(friendCode).key();
  Future<void> clearPersonalKey(String friendCode) async =>
      _history(friendCode).forget();
  Future<void> savePersonalKey(String friendCode, String key) async {
    final history = _history(friendCode);
    if (key.trim().isEmpty) return history.forget();
    await SecureCredentialStore.write('local_lxns_key_$friendCode', key.trim());
  }

  Future<File> _file(String code, RecentPlayMode mode) async {
    final root = await getApplicationSupportDirectory();
    return File('${root.path}/recent_plays/${code}_${mode.name}.json');
  }

  RecentPlayResult _result(Map<String, dynamic> body,
      {bool local = false, bool personal = false}) {
    final records = (body['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(RecentPlayRecord.fromLxnsJson)
        .toList();
    records.sort((a, b) {
      final x = a.effectiveTime, y = b.effectiveTime;
      if (x == null) return y == null ? 0 : 1;
      return y == null ? -1 : y.compareTo(x);
    });
    return RecentPlayResult(
        records: records,
        fromLocalCache: local,
        fromServerCache: body['cached'] == true,
        usedPersonalKey: personal,
        fetchedAt:
            DateTime.tryParse(body['fetchedAt'].toString()) ?? DateTime.now());
  }

  Future<RecentPlayResult?> readLocalCache(
      String friendCode, RecentPlayMode mode) async {
    _history(friendCode);
    try {
      final file = await _file(friendCode, mode);
      final body =
          jsonDecode(await file.readAsString()) as Map<String, dynamic>;
      if (DateTime.tryParse(body['fetchedAt'].toString()) == null) return null;
      return _result(body,
          local: true, personal: body['usedPersonalKey'] == true);
    } catch (_) {
      return null;
    }
  }

  AppError _failed() =>
      AppError(code: 'LXNS_FETCH_FAILED', userMessage: appL10n.lxNetwork);

  Future<RecentPlayResult> _proxy(
      String code,
      bool recent,
      bool refresh, {
      int? songId,
      String? songType,
      int? levelIndex,
    }) async {
    final uri = Uri.parse(recent
            ? ApiUrls.LuoXueRecentsProxyUrl
            : ApiUrls.LuoXueScoreHistoryProxyUrl)
        .replace(queryParameters: {
      'friend_code': code,
      if (!recent && songId != null) 'song_id': '$songId',
      if (!recent && songType != null) 'song_type': songType,
      if (!recent && levelIndex != null) 'level_index': '$levelIndex',
      if (refresh) 'refresh': '1'
    });
    final response = await _proxyGet(uri);
    if (response.statusCode != 200) throw _proxyError(response);
    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (body['success'] == false) throw _proxyError(response);
    return _result(body);
  }

  AppError _proxyError(http.Response response) {
    final error = ApiClient.parseError(response);
    // 兼容通用解析器把 LXNS_XXX 改写成 SRV-LXNS-XXX 的情况，优先保留服务端原始业务码。
    String code = error.code;
    try {
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
      if (raw is Map && raw['code'] is String) {
        final rawCode = (raw['code'] as String).trim();
        if (rawCode.startsWith('LXNS_')) {
          code = rawCode;
        }
      }
    } catch (_) {}
    if (code.startsWith('SRV-LXNS-')) {
      code = code.substring(4).replaceAll('-', '_');
    } else {
      code = code.replaceFirst(RegExp(r'^SRV-(?=LXNS_)'), '');
    }
    return error.copyWith(code: code);
  }

  Future<RecentPlayResult> _direct(
      String code,
      bool recent,
      String token, {
      int? songId,
      String? songType,
      int? levelIndex,
    }) async {
    final path = recent ? 'recents' : 'score/history';
    final uri = Uri.parse('${ApiUrls.LuoXueApiBaseUrl}/maimai/player/$code/$path')
        .replace(
      queryParameters: recent
          ? null
          : {
              'song_id': '$songId',
              'song_type': songType!,
              'level_index': '$levelIndex',
            },
    );
    final request = http.Request('GET', uri)
      ..followRedirects = false
      ..headers['Authorization'] = token;
    final response = await _client
        .send(request)
        .then(http.Response.fromStream)
        .timeout(const Duration(seconds: 15));
    final status = response.statusCode;
    if (status == 401 || status == 403) {
      throw AppError(
          code: 'LXNS_PRIVACY_DENIED',
          userMessage: appL10n.lxAccess,
          httpStatus: status);
    }
    if (status == 429) {
      throw AppError(
          code: 'LXNS_RATE_LIMITED',
          userMessage: appL10n.lxLimited,
          httpStatus: status);
    }
    final body =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (status == 404 && body['message'] == 'score not found') {
      return _result({'data': []}, personal: true);
    }
    if (status != 200 || body['success'] == false) throw _failed();
    return _result({'data': body['data']}, personal: true);
  }

  Future<RecentPlayResult> fetch({
    required String friendCode,
    required RecentPlayMode mode,
    bool forceRefresh = false,
    String? personalKeyOverride,
    int? songId,
    String? songType,
    int? levelIndex,
  }) async {
    _history(friendCode);
    final recent = mode == RecentPlayMode.recent50;
    String? normalizedType;
    if (!recent) {
      normalizedType = switch (songType?.trim().toLowerCase()) {
        'standard' || 'st' || 'sd' => 'standard',
        'dx' => 'dx',
        'utage' || '宴' => 'utage',
        _ => null,
      };
      if (songId == null ||
          songId <= 0 ||
          normalizedType == null ||
          levelIndex == null ||
          levelIndex < 0 ||
          levelIndex > 4) {
        throw AppError(
          code: 'INVALID_SCORE_FILTER',
          userMessage: '查询单谱上传历史需要提供完整的谱面参数',
        );
      }
    }
    final token = personalKeyOverride?.trim() ?? '';
    late final RecentPlayResult result;
    try {
      if (token.isNotEmpty) {
        result = await _direct(
          friendCode,
          recent,
          token,
          songId: songId,
          songType: normalizedType,
          levelIndex: levelIndex,
        );
      } else {
        try {
          result = await _proxy(
            friendCode,
            recent,
            forceRefresh,
            songId: songId,
            songType: normalizedType,
            levelIndex: levelIndex,
          );
        } on AppError catch (error) {
          if (error.code != 'LXNS_DEV_KEY_UNCONFIGURED') rethrow;
          final saved = (await readSavedKey(friendCode))?.trim() ?? '';
          if (saved.isEmpty) rethrow;
          result = await _direct(
            friendCode,
            recent,
            saved,
            songId: songId,
            songType: normalizedType,
            levelIndex: levelIndex,
          );
        }
      }
    } on AppError {
      rethrow;
    } catch (_) {
      throw _failed();
    }

    try {
      final file = await _file(friendCode, mode);
      await file.parent.create(recursive: true);
      final tmp =
          File('${file.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
      await tmp.writeAsString(
          jsonEncode({
            'data': result.records,
            'cached': result.fromServerCache,
            'usedPersonalKey': result.usedPersonalKey,
            'fetchedAt': result.fetchedAt?.toIso8601String(),
          }),
          flush: true);
      await tmp.rename(file.path);
    } catch (_) {
      // 本地缓存不可写时，仍返回已获取的记录。
    }
    return result;
  }
}
