import '../../utils/ChartDifficulty.dart';

/// 漂流瓶等级筛选键（与后端 `VALID_LEVEL_BUCKETS` 对齐，禁用译文做逻辑判断）。
enum SongBottleLevelKey {
  all('all'),
  le11('le11'),
  lv12('12'),
  lv12p('12+'),
  lv13('13'),
  lv13p('13+'),
  lv14('14'),
  lv14p('14+'),
  lv15('15'),
  utage('utage');

  final String apiValue;
  const SongBottleLevelKey(this.apiValue);

  static String bucketFromChart({
    required String songId,
    required String songType,
    required String level,
    required double ds,
  }) {
    if (ChartDifficulty.isUtageSong(songId, type: songType) ||
        level.contains('宴') ||
        level.contains('?')) {
      return utage.apiValue;
    }
    if (ds > 0) {
      if (ds < 12) return le11.apiValue;
      if (ds < 12.6) return lv12.apiValue;
      if (ds < 13) return lv12p.apiValue;
      if (ds < 13.6) return lv13.apiValue;
      if (ds < 14) return lv13p.apiValue;
      if (ds < 14.6) return lv14.apiValue;
      if (ds < 15) return lv14p.apiValue;
      return lv15.apiValue;
    }
    final cleaned = level.trim();
    if (const {'12', '12+', '13', '13+', '14', '14+', '15'}.contains(cleaned)) {
      return cleaned;
    }
    final numPart = int.tryParse(cleaned.replaceAll('+', ''));
    if (numPart != null) {
      if (numPart <= 11) return le11.apiValue;
      if (numPart >= 15) return lv15.apiValue;
      return cleaned;
    }
    return le11.apiValue;
  }
}

enum SongBottleStatus {
  active('active'),
  archived('archived'),
  hidden('hidden');

  final String apiValue;
  const SongBottleStatus(this.apiValue);

  static SongBottleStatus fromApi(String? raw) => switch (raw) {
        'archived' => SongBottleStatus.archived,
        'hidden' => SongBottleStatus.hidden,
        _ => SongBottleStatus.active,
      };
}

class SongBottleReply {
  final int id;
  final int bottleId;
  final String message;
  final bool isMine;
  final bool isAnonymous;
  final String? authorPlayerId;
  final String authorNickname;
  final int? authorAvatarId;
  final DateTime? createdAt;

  const SongBottleReply({
    required this.id,
    required this.bottleId,
    required this.message,
    this.isMine = false,
    this.isAnonymous = false,
    this.authorPlayerId,
    this.authorNickname = '匿名玩家',
    this.authorAvatarId,
    this.createdAt,
  });

  factory SongBottleReply.fromJson(Map<String, dynamic> json) {
    return SongBottleReply(
      id: (json['id'] as num?)?.toInt() ?? 0,
      bottleId: (json['bottleId'] as num?)?.toInt() ?? 0,
      message: (json['message'] ?? '').toString(),
      isMine: json['isMine'] == true,
      isAnonymous: json['isAnonymous'] == true,
      authorPlayerId: _nonEmpty(json['authorPlayerId']),
      authorNickname: _nonEmpty(json['authorNickname']) ?? '匿名玩家',
      authorAvatarId: (json['authorAvatarId'] as num?)?.toInt(),
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class SongBottle {
  final int id;
  final String songId;
  final String songType;
  final String songTitle;
  final String songArtist;
  final int levelIndex;
  final String levelLabel;
  final double ds;
  final String message;
  final bool isAnonymous;
  final String? authorPlayerId;
  final String authorNickname;
  final int? authorAvatarId;
  final SongBottleStatus status;
  final int driftedCount;
  final int maxDrift;
  final int replyCount;
  final int maxReplies;
  final bool isMine;
  final List<SongBottleReply> replies;
  final DateTime? createdAt;

  const SongBottle({
    required this.id,
    required this.songId,
    required this.songType,
    required this.songTitle,
    this.songArtist = '',
    required this.levelIndex,
    required this.levelLabel,
    this.ds = 0,
    required this.message,
    this.isAnonymous = false,
    this.authorPlayerId,
    this.authorNickname = '匿名玩家',
    this.authorAvatarId,
    this.status = SongBottleStatus.active,
    this.driftedCount = 0,
    this.maxDrift = 20,
    this.replyCount = 0,
    this.maxReplies = 10,
    this.isMine = false,
    this.replies = const [],
    this.createdAt,
  });

  bool get isUtage =>
      ChartDifficulty.isUtageSong(songId, type: songType) ||
      levelLabel == SongBottleLevelKey.utage.apiValue;

  String get displayDifficultySuffix =>
      isUtage ? '' : (ds > 0 ? ' ${ds.toStringAsFixed(1)}' : ' $levelLabel');

  factory SongBottle.fromJson(Map<String, dynamic> json) {
    final rawReplies = json['replies'];
    return SongBottle(
      id: (json['id'] as num?)?.toInt() ?? 0,
      songId: (json['songId'] ?? '').toString(),
      songType: (json['songType'] ?? 'SD').toString(),
      songTitle: (json['songTitle'] ?? '').toString(),
      songArtist: (json['songArtist'] ?? '').toString(),
      levelIndex: (json['levelIndex'] as num?)?.toInt() ?? 3,
      levelLabel: (json['levelLabel'] ?? '').toString(),
      ds: (json['ds'] as num?)?.toDouble() ?? 0.0,
      message: (json['message'] ?? '').toString(),
      isAnonymous: json['isAnonymous'] == true,
      authorPlayerId: _nonEmpty(json['authorPlayerId']),
      authorNickname: _nonEmpty(json['authorNickname']) ?? '匿名玩家',
      authorAvatarId: (json['authorAvatarId'] as num?)?.toInt(),
      status: SongBottleStatus.fromApi(json['status']?.toString()),
      driftedCount: (json['driftedCount'] as num?)?.toInt() ?? 0,
      maxDrift: (json['maxDrift'] as num?)?.toInt() ?? 20,
      replyCount: (json['replyCount'] as num?)?.toInt() ?? 0,
      maxReplies: (json['maxReplies'] as num?)?.toInt() ?? 10,
      isMine: json['isMine'] == true,
      replies: rawReplies is List
          ? rawReplies
              .whereType<Map>()
              .map(
                  (e) => SongBottleReply.fromJson(Map<String, dynamic>.from(e)))
              .toList()
          : const [],
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class SongBottleRepliedRecord {
  final int replyId;
  final int bottleId;
  final String songId;
  final String songType;
  final String songTitle;
  final String songArtist;
  final int levelIndex;
  final String levelLabel;
  final double ds;
  final String bottleAuthorNickname;
  final String message;
  final bool isAnonymous;
  final DateTime? createdAt;

  const SongBottleRepliedRecord({
    required this.replyId,
    required this.bottleId,
    required this.songId,
    required this.songType,
    required this.songTitle,
    this.songArtist = '',
    required this.levelIndex,
    required this.levelLabel,
    this.ds = 0,
    this.bottleAuthorNickname = '匿名玩家',
    required this.message,
    this.isAnonymous = false,
    this.createdAt,
  });

  factory SongBottleRepliedRecord.fromJson(Map<String, dynamic> json) {
    return SongBottleRepliedRecord(
      replyId: (json['replyId'] as num?)?.toInt() ?? 0,
      bottleId: (json['bottleId'] as num?)?.toInt() ?? 0,
      songId: (json['songId'] ?? '').toString(),
      songType: (json['songType'] ?? 'SD').toString(),
      songTitle: (json['songTitle'] ?? '').toString(),
      songArtist: (json['songArtist'] ?? '').toString(),
      levelIndex: (json['levelIndex'] as num?)?.toInt() ?? 3,
      levelLabel: (json['levelLabel'] ?? '').toString(),
      ds: (json['ds'] as num?)?.toDouble() ?? 0.0,
      bottleAuthorNickname: _nonEmpty(json['bottleAuthorNickname']) ?? '匿名玩家',
      message: (json['message'] ?? '').toString(),
      isAnonymous: json['isAnonymous'] == true,
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class SongBottleStats {
  final int activeTotal;
  final Map<String, int> byLevel;
  final int maxDrift;
  final int maxReplies;
  final int maxAgeDays;

  const SongBottleStats({
    this.activeTotal = 0,
    this.byLevel = const {},
    this.maxDrift = 20,
    this.maxReplies = 10,
    this.maxAgeDays = 30,
  });

  factory SongBottleStats.fromJson(Map<String, dynamic> json) {
    final rawBy = json['byLevel'];
    final byLevel = <String, int>{};
    if (rawBy is Map) {
      rawBy.forEach((k, v) {
        byLevel[k.toString()] = (v as num?)?.toInt() ?? 0;
      });
    }
    final limits = json['limits'] is Map ? json['limits'] as Map : const {};
    return SongBottleStats(
      activeTotal: (json['activeTotal'] as num?)?.toInt() ?? 0,
      byLevel: byLevel,
      maxDrift: (limits['maxDrift'] as num?)?.toInt() ?? 20,
      maxReplies: (limits['maxReplies'] as num?)?.toInt() ?? 10,
      maxAgeDays: (limits['maxAgeDays'] as num?)?.toInt() ?? 30,
    );
  }
}

class SongBottleDrawResult {
  final SongBottle? bottle;
  final int poolCount;

  const SongBottleDrawResult({required this.bottle, required this.poolCount});
}

class SongBottleMineResult {
  final List<SongBottle> sent;
  final List<SongBottleRepliedRecord> replied;

  const SongBottleMineResult({
    this.sent = const [],
    this.replied = const [],
  });
}

String? _nonEmpty(Object? raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  return s.isEmpty ? null : s;
}

DateTime? _parseDate(Object? raw) {
  if (raw == null) return null;
  return DateTime.tryParse(raw.toString())?.toLocal();
}

class SongBottleBlock {
  final int id;
  final DateTime? createdAt;

  SongBottleBlock.fromJson(Map<String, dynamic> data)
      : id = (data['id'] as num).toInt(),
        createdAt = _parseDate(data['createdAt']);
}
