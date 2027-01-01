/// 问题反馈与功能许愿中心的数据模型定义。
enum IssueType {
  bug('bug'),
  feature('feature'),
  other('other');

  final String apiValue;
  const IssueType(this.apiValue);

  static IssueType fromApi(String? raw) => switch (raw) {
        'bug' => IssueType.bug,
        'feature' => IssueType.feature,
        _ => IssueType.other,
      };
}

enum IssueVerificationStatus {
  unverified('unverified'),
  verified('verified');

  final String apiValue;
  const IssueVerificationStatus(this.apiValue);

  static IssueVerificationStatus fromApi(String? raw) => raw == 'verified'
      ? IssueVerificationStatus.verified
      : IssueVerificationStatus.unverified;
}

enum IssueStatus {
  open('open'),
  triaging('triaging'),
  inProgress('in_progress'),
  partial('partial'),
  deferred('deferred'),
  resolved('resolved'),
  closed('closed');

  final String apiValue;
  const IssueStatus(this.apiValue);

  static IssueStatus fromApi(String? raw) => switch (raw) {
        'open' => IssueStatus.open,
        'triaging' => IssueStatus.triaging,
        'in_progress' => IssueStatus.inProgress,
        'partial' => IssueStatus.partial,
        'deferred' => IssueStatus.deferred,
        'resolved' => IssueStatus.resolved,
        'closed' => IssueStatus.closed,
        _ => IssueStatus.open,
      };
}

enum IssueSort {
  updated('updated'),
  votes('votes'),
  newest('newest');

  final String apiValue;
  const IssueSort(this.apiValue);
}

/// 服务端白名单内的模块标签键。
abstract final class IssueLabelKeys {
  static const List<String> all = <String>[
    'sync',
    'ui',
    'score',
    'chart',
    'library',
    'community',
    'update',
    'performance',
  ];
}

class IssueStats {
  final int total;
  final int open;
  final int triaging;
  final int inProgress;
  final int partial;
  final int deferred;
  final int resolved;
  final int closed;

  const IssueStats({
    this.total = 0,
    this.open = 0,
    this.triaging = 0,
    this.inProgress = 0,
    this.partial = 0,
    this.deferred = 0,
    this.resolved = 0,
    this.closed = 0,
  });

  int get working => triaging + inProgress;

  factory IssueStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const IssueStats();
    return IssueStats(
      total: (json['total'] as num?)?.toInt() ?? 0,
      open: (json['open'] as num?)?.toInt() ?? 0,
      triaging: (json['triaging'] as num?)?.toInt() ?? 0,
      inProgress: (json['inProgress'] as num?)?.toInt() ?? 0,
      partial: (json['partial'] as num?)?.toInt() ?? 0,
      deferred: (json['deferred'] as num?)?.toInt() ?? 0,
      resolved: (json['resolved'] as num?)?.toInt() ?? 0,
      closed: (json['closed'] as num?)?.toInt() ?? 0,
    );
  }
}

class AppIssueSummary {
  final int id;
  final IssueType type;
  final IssueStatus status;
  final IssueVerificationStatus verificationStatus;
  final String title;
  final String body;
  final List<String> labels;
  final List<String> images;
  final String? targetVersion;
  final bool isPinned;
  final bool isHidden;
  final String? authorPlayerId;
  final String authorNickname;
  final int? authorAvatarId;
  final String? appVersion;
  final String? platform;
  final String? contactPrivate;
  final int upvoteCount;
  final int commentCount;
  final bool hasUpvoted;
  final bool isMine;
  final int? lastOfficialReplyId;
  final int? lastProgressEventId;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const AppIssueSummary({
    required this.id,
    required this.type,
    required this.status,
    this.verificationStatus = IssueVerificationStatus.unverified,
    required this.title,
    required this.body,
    this.labels = const [],
    this.images = const [],
    this.targetVersion,
    this.isPinned = false,
    this.isHidden = false,
    this.authorPlayerId,
    this.authorNickname = '匿名玩家',
    this.authorAvatarId,
    this.appVersion,
    this.platform,
    this.contactPrivate,
    this.upvoteCount = 0,
    this.commentCount = 0,
    this.hasUpvoted = false,
    this.isMine = false,
    this.lastOfficialReplyId,
    this.lastProgressEventId,
    this.createdAt,
    this.updatedAt,
  });

  factory AppIssueSummary.fromJson(Map<String, dynamic> json) {
    final rawLabels = json['labels'];
    final labels = rawLabels is List
        ? rawLabels.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final rawImages = json['images'];
    final images = rawImages is List
        ? rawImages.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    return AppIssueSummary(
      id: (json['id'] as num).toInt(),
      type: IssueType.fromApi(json['type']?.toString()),
      status: IssueStatus.fromApi(json['status']?.toString()),
      verificationStatus: IssueVerificationStatus.fromApi(
        json['verificationStatus']?.toString(),
      ),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      labels: labels,
      images: images,
      targetVersion: _nonEmpty(json['targetVersion']),
      isPinned: json['isPinned'] == true,
      isHidden: json['isHidden'] == true,
      authorPlayerId: _nonEmpty(json['authorPlayerId']),
      authorNickname: _nonEmpty(json['authorNickname']) ?? '匿名玩家',
      authorAvatarId: (json['authorAvatarId'] as num?)?.toInt(),
      appVersion: _nonEmpty(json['appVersion']),
      platform: _nonEmpty(json['platform']),
      contactPrivate: _nonEmpty(json['contactPrivate']),
      upvoteCount: (json['upvoteCount'] as num?)?.toInt() ?? 0,
      commentCount: (json['commentCount'] as num?)?.toInt() ?? 0,
      hasUpvoted: json['hasUpvoted'] == true,
      isMine: json['isMine'] == true,
      lastOfficialReplyId: json.containsKey('lastOfficialReplyId')
          ? (json['lastOfficialReplyId'] as num?)?.toInt()
          : null,
      lastProgressEventId: json.containsKey('lastProgressEventId')
          ? (json['lastProgressEventId'] as num?)?.toInt()
          : null,
      createdAt: _parseDate(json['createdAt']),
      updatedAt: _parseDate(json['updatedAt']),
    );
  }

  AppIssueSummary copyWith({
    IssueType? type,
    IssueStatus? status,
    IssueVerificationStatus? verificationStatus,
    String? title,
    String? body,
    List<String>? labels,
    List<String>? images,
    String? targetVersion,
    bool clearTargetVersion = false,
    bool? isPinned,
    bool? isHidden,
    int? upvoteCount,
    int? commentCount,
    bool? hasUpvoted,
    int? lastOfficialReplyId,
    int? lastProgressEventId,
    DateTime? updatedAt,
  }) {
    return AppIssueSummary(
      id: id,
      type: type ?? this.type,
      status: status ?? this.status,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      title: title ?? this.title,
      body: body ?? this.body,
      labels: labels ?? this.labels,
      images: images ?? this.images,
      targetVersion:
          clearTargetVersion ? null : (targetVersion ?? this.targetVersion),
      isPinned: isPinned ?? this.isPinned,
      isHidden: isHidden ?? this.isHidden,
      authorPlayerId: authorPlayerId,
      authorNickname: authorNickname,
      authorAvatarId: authorAvatarId,
      appVersion: appVersion,
      platform: platform,
      contactPrivate: contactPrivate,
      upvoteCount: upvoteCount ?? this.upvoteCount,
      commentCount: commentCount ?? this.commentCount,
      hasUpvoted: hasUpvoted ?? this.hasUpvoted,
      isMine: isMine,
      lastOfficialReplyId: lastOfficialReplyId ?? this.lastOfficialReplyId,
      lastProgressEventId: lastProgressEventId ?? this.lastProgressEventId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class AppIssueCommentQuote {
  final int id;
  final String authorNickname;
  final bool isOfficial;
  final String body;

  const AppIssueCommentQuote({
    required this.id,
    this.authorNickname = '匿名玩家',
    this.isOfficial = false,
    this.body = '',
  });

  factory AppIssueCommentQuote.fromJson(Map<String, dynamic> json) {
    return AppIssueCommentQuote(
      id: (json['id'] as num?)?.toInt() ?? 0,
      authorNickname: _nonEmpty(json['authorNickname']) ?? '匿名玩家',
      isOfficial: json['isOfficial'] == true,
      body: (json['body'] ?? '').toString(),
    );
  }
}

class AppIssueComment {
  final int id;
  final int issueId;
  final String? authorPlayerId;
  final String authorNickname;
  final int? authorAvatarId;
  final bool isOfficial;
  final bool isAuthor;
  /// 当前设备或账号发表的非官方评论，与反馈提交者身份无关。
  final bool isMine;
  final String body;
  final List<String> images;
  final int? replyToCommentId;
  final AppIssueCommentQuote? replyTo;
  final DateTime? createdAt;

  const AppIssueComment({
    required this.id,
    required this.issueId,
    this.authorPlayerId,
    this.authorNickname = '匿名玩家',
    this.authorAvatarId,
    this.isOfficial = false,
    this.isAuthor = false,
    this.isMine = false,
    required this.body,
    this.images = const [],
    this.replyToCommentId,
    this.replyTo,
    this.createdAt,
  });

  factory AppIssueComment.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'];
    final images = rawImages is List
        ? rawImages.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    final rawReplyTo = json['replyTo'];
    return AppIssueComment(
      id: (json['id'] as num).toInt(),
      issueId: (json['issueId'] as num?)?.toInt() ?? 0,
      authorPlayerId: _nonEmpty(json['authorPlayerId']),
      authorNickname: _nonEmpty(json['authorNickname']) ?? '匿名玩家',
      authorAvatarId: (json['authorAvatarId'] as num?)?.toInt(),
      isOfficial: json['isOfficial'] == true,
      isAuthor: json['isAuthor'] == true,
      isMine: json['isMine'] == true,
      body: (json['body'] ?? '').toString(),
      images: images,
      replyToCommentId: (json['replyToCommentId'] as num?)?.toInt(),
      replyTo: rawReplyTo is Map
          ? AppIssueCommentQuote.fromJson(Map<String, dynamic>.from(rawReplyTo))
          : null,
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class AppIssueEvent {
  final int id;
  final int issueId;
  final String eventType;
  final String actorName;
  final bool isOfficial;
  final String? fromValue;
  final String? toValue;
  final String? note;
  final DateTime? createdAt;

  const AppIssueEvent({
    required this.id,
    required this.issueId,
    required this.eventType,
    required this.actorName,
    this.isOfficial = false,
    this.fromValue,
    this.toValue,
    this.note,
    this.createdAt,
  });

  factory AppIssueEvent.fromJson(Map<String, dynamic> json) {
    return AppIssueEvent(
      id: (json['id'] as num).toInt(),
      issueId: (json['issueId'] as num?)?.toInt() ?? 0,
      eventType: (json['eventType'] ?? '').toString(),
      actorName: _nonEmpty(json['actorName']) ?? 'ChiffonOwO',
      isOfficial: json['isOfficial'] == true,
      fromValue: _nonEmpty(json['fromValue']),
      toValue: _nonEmpty(json['toValue']),
      note: _nonEmpty(json['note']),
      createdAt: _parseDate(json['createdAt']),
    );
  }
}

class IssueTimelineEntry {
  final AppIssueComment? comment;
  final AppIssueEvent? event;

  const IssueTimelineEntry.comment(AppIssueComment this.comment) : event = null;
  const IssueTimelineEntry.event(AppIssueEvent this.event) : comment = null;

  bool get isEvent => event != null;
  DateTime get sortTime =>
      (comment?.createdAt ?? event?.createdAt) ??
      DateTime.fromMillisecondsSinceEpoch(0);
}

class AppIssueDetail {
  final AppIssueSummary issue;
  final List<AppIssueComment> comments;
  final List<AppIssueEvent> events;

  const AppIssueDetail({
    required this.issue,
    this.comments = const [],
    this.events = const [],
  });

  factory AppIssueDetail.fromJson(Map<String, dynamic> json) {
    final issueJson = Map<String, dynamic>.from(json['issue'] as Map);
    final rawComments = json['comments'] as List? ?? const [];
    final rawEvents = json['events'] as List? ?? const [];
    return AppIssueDetail(
      issue: AppIssueSummary.fromJson(issueJson),
      comments: rawComments
          .whereType<Map>()
          .map((e) => AppIssueComment.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      events: rawEvents
          .whereType<Map>()
          .map((e) => AppIssueEvent.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  /// 判断是否为官方处理进度变化事件（与服务端 lastProgressEventId 统计口径一致）。
  static bool isOfficialProgressEventType(String eventType) =>
      eventType == 'status_change' ||
      eventType == 'reopened' ||
      eventType == 'version_set';

  /// 当前详情中官方回复的最大编号（无记录返回 0）。
  int get maxOfficialReplyId {
    var maxId = 0;
    for (final c in comments) {
      if (c.isOfficial && c.id > maxId) maxId = c.id;
    }
    return maxId;
  }

  /// 当前详情中官方进度变化事件的最大编号（无记录返回 0）。
  int get maxProgressEventId {
    var maxId = 0;
    for (final e in events) {
      if (e.isOfficial && isOfficialProgressEventType(e.eventType) && e.id > maxId) {
        maxId = e.id;
      }
    }
    return maxId;
  }

  /// 将状态变更事件与讨论评论按时间顺序混排展示。
  List<IssueTimelineEntry> get timeline {
    final entries = <IssueTimelineEntry>[
      for (final e in events) IssueTimelineEntry.event(e),
      for (final c in comments) IssueTimelineEntry.comment(c),
    ];
    entries.sort((a, b) => a.sortTime.compareTo(b.sortTime));
    return entries;
  }
}

class IssuePageResult {
  final IssueStats stats;
  final List<AppIssueSummary> items;
  final int total;
  final int? nextOffset;

  const IssuePageResult({
    required this.stats,
    required this.items,
    required this.total,
    required this.nextOffset,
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
