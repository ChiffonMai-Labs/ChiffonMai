/// 自建问卷调查平台的不可变数据模型与条件逻辑辅助。
enum SurveyStatus {
  draft('draft'),
  open('open'),
  closed('closed');

  final String apiValue;
  const SurveyStatus(this.apiValue);

  static SurveyStatus fromApi(String? raw) {
    for (final s in values) {
      if (s.apiValue == raw) return s;
    }
    return SurveyStatus.open;
  }
}

enum SurveyQuestionType {
  single('single'),
  multiple('multiple'),
  rating('rating'),
  text('text'),
  textarea('textarea');

  final String apiValue;
  const SurveyQuestionType(this.apiValue);

  static SurveyQuestionType fromApi(String? raw) {
    for (final t in values) {
      if (t.apiValue == raw) return t;
    }
    return SurveyQuestionType.text;
  }
}

class SurveyOption {
  final String id;
  final String label;
  final bool allowOther;

  const SurveyOption({
    required this.id,
    required this.label,
    this.allowOther = false,
  });

  factory SurveyOption.fromJson(Map<String, dynamic> json) => SurveyOption(
        id: json['id']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        allowOther: json['allowOther'] == true,
      );
}

class SurveyCondition {
  final String questionId;
  final String operator;
  final List<String> values;

  const SurveyCondition({
    required this.questionId,
    required this.operator,
    this.values = const [],
  });

  factory SurveyCondition.fromJson(Map<String, dynamic> json) => SurveyCondition(
        questionId: json['questionId']?.toString() ?? '',
        operator: json['operator']?.toString() ?? 'equals',
        values: (json['values'] as List? ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
      );
}

class SurveyQuestion {
  final String id;
  final SurveyQuestionType type;
  final String title;
  final String description;
  final bool required;
  final List<SurveyOption> options;
  final int? minSelect;
  final int? maxSelect;
  final int scaleMin;
  final int scaleMax;
  final String minLabel;
  final String midLabel;
  final String maxLabel;
  final String placeholder;
  final int maxLength;
  final SurveyCondition? showWhen;

  const SurveyQuestion({
    required this.id,
    required this.type,
    required this.title,
    this.description = '',
    this.required = false,
    this.options = const [],
    this.minSelect,
    this.maxSelect,
    this.scaleMin = 1,
    this.scaleMax = 5,
    this.minLabel = '',
    this.midLabel = '',
    this.maxLabel = '',
    this.placeholder = '',
    this.maxLength = 1000,
    this.showWhen,
  });

  bool get isConditional => showWhen != null;

  factory SurveyQuestion.fromJson(Map<String, dynamic> json) {
    final type = SurveyQuestionType.fromApi(json['type']?.toString());
    final rawOpts = json['options'] as List? ?? const [];
    return SurveyQuestion(
      id: json['id']?.toString() ?? '',
      type: type,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      required: json['required'] == true,
      options: rawOpts
          .whereType<Map>()
          .map((e) => SurveyOption.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      minSelect: (json['minSelect'] as num?)?.toInt(),
      maxSelect: (json['maxSelect'] as num?)?.toInt(),
      scaleMin: (json['scaleMin'] as num?)?.toInt() ?? 1,
      scaleMax: (json['scaleMax'] as num?)?.toInt() ?? 5,
      minLabel: json['minLabel']?.toString() ?? '',
      midLabel: json['midLabel']?.toString() ?? '',
      maxLabel: json['maxLabel']?.toString() ?? '',
      placeholder: json['placeholder']?.toString() ?? '',
      maxLength: (json['maxLength'] as num?)?.toInt() ??
          (type == SurveyQuestionType.text ? 200 : 1000),
      showWhen: json['showWhen'] is Map
          ? SurveyCondition.fromJson(
              Map<String, dynamic>.from(json['showWhen'] as Map),
            )
          : null,
    );
  }

  /// 提取单选或多选答案中的选项 ID 列表。
  static List<String> selectedOptionIds(dynamic answer) {
    if (answer == null) return const [];
    if (answer is String) {
      final trimmed = answer.trim();
      return trimmed.isEmpty ? const [] : [trimmed];
    }
    if (answer is List) {
      return answer
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(growable: false);
    }
    if (answer is Map) {
      final single = answer['optionId'];
      if (single is String && single.trim().isNotEmpty) {
        return [single.trim()];
      }
      final multi = answer['optionIds'];
      if (multi is List) {
        return multi
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      }
    }
    return const [];
  }

  /// 提取选项中的“其他”补充文本。
  static String otherTextOf(dynamic answer) {
    if (answer is Map) {
      return answer['otherText']?.toString().trim() ?? '';
    }
    return '';
  }

  /// 判断某道题的答案是否非空。
  static bool isAnswerFilled(dynamic answer) {
    if (answer == null) return false;
    if (answer is num) return answer.isFinite;
    if (answer is String) return answer.trim().isNotEmpty;
    if (answer is List) return answer.isNotEmpty;
    if (answer is Map) return selectedOptionIds(answer).isNotEmpty;
    return false;
  }

  /// 根据当前答案判断该题是否满足展示条件。
  bool isVisibleFor(Map<String, dynamic> answers) {
    final cond = showWhen;
    if (cond == null) return true;
    final targetAnswer = answers[cond.questionId];
    switch (cond.operator) {
      case 'filled':
        return isAnswerFilled(targetAnswer);
      case 'equals':
        final selected = selectedOptionIds(targetAnswer);
        return selected.isNotEmpty && cond.values.contains(selected.first);
      case 'in':
        final selected = selectedOptionIds(targetAnswer);
        return selected.any(cond.values.contains);
      default:
        return false;
    }
  }

  /// 判断当前答案是否满足该题的填写要求（包括多选最少项数）。
  bool isSatisfiedBy(dynamic answer) {
    if (!required) {
      if (type == SurveyQuestionType.multiple && minSelect != null) {
        final count = selectedOptionIds(answer).length;
        return count == 0 || count >= minSelect!;
      }
      return true;
    }
    switch (type) {
      case SurveyQuestionType.single:
        return selectedOptionIds(answer).isNotEmpty;
      case SurveyQuestionType.multiple:
        final minCount = minSelect ?? 1;
        return selectedOptionIds(answer).length >= minCount;
      case SurveyQuestionType.rating:
        final numVal = answer is num ? answer.toInt() : int.tryParse('$answer');
        return numVal != null && numVal >= scaleMin && numVal <= scaleMax;
      case SurveyQuestionType.text:
      case SurveyQuestionType.textarea:
        return answer is String && answer.trim().isNotEmpty;
    }
  }
}

class SurveyHubStats {
  final int openCount;
  final int closedCount;
  final int submittedCount;
  final int totalResponses;
  final int totalCount;

  const SurveyHubStats({
    this.openCount = 0,
    this.closedCount = 0,
    this.submittedCount = 0,
    this.totalResponses = 0,
    this.totalCount = 0,
  });

  factory SurveyHubStats.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const SurveyHubStats();
    return SurveyHubStats(
      openCount: (json['openCount'] as num?)?.toInt() ?? 0,
      closedCount: (json['closedCount'] as num?)?.toInt() ?? 0,
      submittedCount: (json['submittedCount'] as num?)?.toInt() ?? 0,
      totalResponses: (json['totalResponses'] as num?)?.toInt() ?? 0,
      totalCount: (json['totalCount'] as num?)?.toInt() ?? 0,
    );
  }
}

DateTime? _parseIso(dynamic raw) {
  if (raw == null) return null;
  return DateTime.tryParse(raw.toString())?.toLocal();
}

class AppSurveySummary {
  final int id;
  final String slug;
  final String title;
  final String description;
  final String endMessage;
  final SurveyStatus status;
  final int estimatedMinutes;
  final int rewardExp;
  final int questionCount;
  final bool isPinned;
  final bool allowEdit;
  final bool showResults;
  final int responseCount;
  final bool hasSubmitted;
  final DateTime? mySubmittedAt;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<SurveyQuestion> questions;

  bool get isExpired => endsAt != null && DateTime.now().isAfter(endsAt!);
  bool get isNotStarted => startsAt != null && DateTime.now().isBefore(startsAt!);
  bool get isAcceptingResponses =>
      status == SurveyStatus.open && !isExpired && !isNotStarted;

  const AppSurveySummary({
    required this.id,
    required this.slug,
    required this.title,
    this.description = '',
    this.endMessage = '',
    this.status = SurveyStatus.open,
    this.estimatedMinutes = 3,
    this.rewardExp = 0,
    this.questionCount = 0,
    this.isPinned = false,
    this.allowEdit = true,
    this.showResults = true,
    this.responseCount = 0,
    this.hasSubmitted = false,
    this.mySubmittedAt,
    this.startsAt,
    this.endsAt,
    this.createdAt,
    this.updatedAt,
    this.questions = const [],
  });

  factory AppSurveySummary.fromJson(Map<String, dynamic> json) {
    final rawQuestions = json['questions'] as List? ?? const [];
    final parsedQuestions = rawQuestions
        .whereType<Map>()
        .map((e) => SurveyQuestion.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
    return AppSurveySummary(
      id: (json['id'] as num?)?.toInt() ?? 0,
      slug: json['slug']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      endMessage: json['endMessage']?.toString() ?? '',
      status: SurveyStatus.fromApi(json['status']?.toString()),
      rewardExp: (json['rewardExp'] as num?)?.toInt() ?? 0,
      estimatedMinutes: (json['estimatedMinutes'] as num?)?.toInt() ?? 3,
      questionCount: (json['questionCount'] as num?)?.toInt() ??
          parsedQuestions.length,
      isPinned: json['isPinned'] == true,
      allowEdit: json['allowEdit'] != false,
      showResults: json['showResults'] != false,
      responseCount: (json['responseCount'] as num?)?.toInt() ?? 0,
      hasSubmitted: json['hasSubmitted'] == true,
      mySubmittedAt: _parseIso(json['mySubmittedAt']),
      startsAt: _parseIso(json['startsAt']),
      endsAt: _parseIso(json['endsAt']),
      createdAt: _parseIso(json['createdAt']),
      updatedAt: _parseIso(json['updatedAt']),
      questions: parsedQuestions,
    );
  }

  AppSurveySummary copyWith({
    SurveyStatus? status,
    bool? isPinned,
    bool? allowEdit,
    bool? showResults,
    int? responseCount,
    bool? hasSubmitted,
    DateTime? mySubmittedAt,
  }) =>
      AppSurveySummary(
        id: id,
        slug: slug,
        title: title,
        description: description,
        endMessage: endMessage,
        status: status ?? this.status,
        estimatedMinutes: estimatedMinutes,
        rewardExp: rewardExp,
        questionCount: questionCount,
        isPinned: isPinned ?? this.isPinned,
        allowEdit: allowEdit ?? this.allowEdit,
        showResults: showResults ?? this.showResults,
        responseCount: responseCount ?? this.responseCount,
        hasSubmitted: hasSubmitted ?? this.hasSubmitted,
        mySubmittedAt: mySubmittedAt ?? this.mySubmittedAt,
        startsAt: startsAt,
        endsAt: endsAt,
        createdAt: createdAt,
        updatedAt: updatedAt,
        questions: questions,
      );
}

class SurveyResponseRecord {
  final int id;
  final int surveyId;
  final String? playerId;
  final String nickname;
  final int? avatarId;
  final Map<String, dynamic> answers;
  final String? appVersion;
  final String? platform;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const SurveyResponseRecord({
    required this.id,
    required this.surveyId,
    this.playerId,
    this.nickname = '',
    this.avatarId,
    this.answers = const {},
    this.appVersion,
    this.platform,
    this.createdAt,
    this.updatedAt,
  });

  factory SurveyResponseRecord.fromJson(Map<String, dynamic> json) =>
      SurveyResponseRecord(
        id: (json['id'] as num?)?.toInt() ?? 0,
        surveyId: (json['surveyId'] as num?)?.toInt() ?? 0,
        playerId: json['playerId']?.toString(),
        nickname: json['nickname']?.toString() ?? '',
        avatarId: (json['avatarId'] as num?)?.toInt(),
        answers: json['answers'] is Map
            ? Map<String, dynamic>.from(json['answers'] as Map)
            : const {},
        appVersion: json['appVersion']?.toString(),
        platform: json['platform']?.toString(),
        createdAt: _parseIso(json['createdAt']),
        updatedAt: _parseIso(json['updatedAt']),
      );
}

class SurveyOptionStat {
  final String id;
  final String label;
  final int count;
  final double ratio;

  const SurveyOptionStat({
    required this.id,
    required this.label,
    required this.count,
    required this.ratio,
  });

  factory SurveyOptionStat.fromJson(Map<String, dynamic> json) =>
      SurveyOptionStat(
        id: json['id']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
        ratio: (json['ratio'] as num?)?.toDouble() ?? 0,
      );
}

class SurveyRatingBucket {
  final int value;
  final int count;
  final double ratio;

  const SurveyRatingBucket({
    required this.value,
    required this.count,
    required this.ratio,
  });

  factory SurveyRatingBucket.fromJson(Map<String, dynamic> json) =>
      SurveyRatingBucket(
        value: (json['value'] as num?)?.toInt() ?? 0,
        count: (json['count'] as num?)?.toInt() ?? 0,
        ratio: (json['ratio'] as num?)?.toDouble() ?? 0,
      );
}

class SurveyTextSample {
  final int responseId;
  final String nickname;
  final String? appVersion;
  final String? platform;
  final String text;
  final DateTime? updatedAt;

  const SurveyTextSample({
    required this.responseId,
    required this.nickname,
    this.appVersion,
    this.platform,
    required this.text,
    this.updatedAt,
  });

  factory SurveyTextSample.fromJson(Map<String, dynamic> json) =>
      SurveyTextSample(
        responseId: (json['responseId'] as num?)?.toInt() ?? 0,
        nickname: json['nickname']?.toString() ?? '',
        appVersion: json['appVersion']?.toString(),
        platform: json['platform']?.toString(),
        text: json['text']?.toString() ?? '',
        updatedAt: _parseIso(json['updatedAt']),
      );
}

class SurveyQuestionStat {
  final String questionId;
  final SurveyQuestionType type;
  final String title;
  final int answeredCount;
  final int otherCount;
  final List<SurveyOptionStat> options;
  final int scaleMin;
  final int scaleMax;
  final String minLabel;
  final String midLabel;
  final String maxLabel;
  final double average;
  final List<SurveyRatingBucket> buckets;
  final List<SurveyTextSample>? samples;

  const SurveyQuestionStat({
    required this.questionId,
    required this.type,
    required this.title,
    this.answeredCount = 0,
    this.otherCount = 0,
    this.options = const [],
    this.scaleMin = 1,
    this.scaleMax = 5,
    this.minLabel = '',
    this.midLabel = '',
    this.maxLabel = '',
    this.average = 0,
    this.buckets = const [],
    this.samples,
  });

  factory SurveyQuestionStat.fromJson(Map<String, dynamic> json) {
    final rawSamples = json['samples'];
    return SurveyQuestionStat(
      questionId: json['questionId']?.toString() ?? '',
      type: SurveyQuestionType.fromApi(json['type']?.toString()),
      title: json['title']?.toString() ?? '',
      answeredCount: (json['answeredCount'] as num?)?.toInt() ?? 0,
      otherCount: (json['otherCount'] as num?)?.toInt() ?? 0,
      options: (json['options'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SurveyOptionStat.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      scaleMin: (json['scaleMin'] as num?)?.toInt() ?? 1,
      scaleMax: (json['scaleMax'] as num?)?.toInt() ?? 5,
      minLabel: json['minLabel']?.toString() ?? '',
      midLabel: json['midLabel']?.toString() ?? '',
      maxLabel: json['maxLabel']?.toString() ?? '',
      average: (json['average'] as num?)?.toDouble() ?? 0,
      buckets: (json['buckets'] as List? ?? const [])
          .whereType<Map>()
          .map((e) => SurveyRatingBucket.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false),
      samples: rawSamples is List
          ? rawSamples
              .whereType<Map>()
              .map(
                (e) => SurveyTextSample.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList(growable: false)
          : null,
    );
  }
}

class SurveyStatsResult {
  final int surveyId;
  final String slug;
  final int totalResponses;
  final List<SurveyQuestionStat> questions;

  const SurveyStatsResult({
    required this.surveyId,
    required this.slug,
    this.totalResponses = 0,
    this.questions = const [],
  });

  factory SurveyStatsResult.fromJson(Map<String, dynamic> json) =>
      SurveyStatsResult(
        surveyId: (json['surveyId'] as num?)?.toInt() ?? 0,
        slug: json['slug']?.toString() ?? '',
        totalResponses: (json['totalResponses'] as num?)?.toInt() ?? 0,
        questions: (json['questions'] as List? ?? const [])
            .whereType<Map>()
            .map(
              (e) => SurveyQuestionStat.fromJson(Map<String, dynamic>.from(e)),
            )
            .toList(growable: false),
      );
}

class SurveyListResult {
  final SurveyHubStats stats;
  final List<AppSurveySummary> items;

  const SurveyListResult({
    required this.stats,
    required this.items,
  });
}

class AppSurveyDetail {
  final AppSurveySummary survey;
  final SurveyResponseRecord? myResponse;
  final SurveyStatsResult? stats;
  final bool updated;

  const AppSurveyDetail({
    required this.survey,
    this.myResponse,
    this.stats,
    this.updated = false,
  });

  factory AppSurveyDetail.fromJson(Map<String, dynamic> json) {
    final respJson = json['myResponse'] ?? json['response'];
    return AppSurveyDetail(
      survey: AppSurveySummary.fromJson(
        Map<String, dynamic>.from(json['survey'] as Map),
      ),
      myResponse: respJson is Map
          ? SurveyResponseRecord.fromJson(Map<String, dynamic>.from(respJson))
          : null,
      stats: json['stats'] is Map
          ? SurveyStatsResult.fromJson(
              Map<String, dynamic>.from(json['stats'] as Map),
            )
          : null,
      updated: json['updated'] == true,
    );
  }
}

class SurveyAdminResponsesPage {
  final int total;
  final int? nextOffset;
  final List<SurveyResponseRecord> items;

  const SurveyAdminResponsesPage({
    required this.total,
    this.nextOffset,
    required this.items,
  });
}
