import '../l10n/app_localizations.dart';
import '../service/ChartPlay/ChartRiskJudge.dart';
import '../service/ChartPlay/SlideRiskCore.dart';
import '../widgets/ChartPlayMetronome.dart';

/// 面向普通玩家的单条风险条目（用于总览与补充预警卡片）。
class SlideRiskIssue {
  const SlideRiskIssue({
    required this.startTick,
    required this.endTick,
    required this.displayTick,
    required this.level,
    required this.title,
    required this.headline,
    required this.detail,
    required this.suggestions,
    this.kind,
    this.hands = 0,
    this.starNumber = 0,
    this.technicalLines = const [],
    this.isSecondary = false,
  });

  final int startTick;
  final int endTick;
  final int displayTick;
  final ChartRiskLevel level;
  final MuriKind? kind;
  final int hands;
  final int starNumber;
  final String title;
  final String headline;
  final String detail;
  final List<String> suggestions;
  final List<String> technicalLines;
  final bool isSecondary;
}

/// 谱面风险摘要统计（供歌曲详情卡、总览页头与播放页徽章共用）。
class SlideRiskSummary {
  const SlideRiskSummary({
    required this.highCount,
    required this.warnCount,
    required this.riskyStarCount,
    required this.fixCount,
    required this.secondaryCount,
  });

  final int highCount;
  final int warnCount;
  final int riskyStarCount;
  final int fixCount;
  final int secondaryCount;

  bool get hasPrimaryIssue => highCount > 0 || warnCount > 0;
}

/// 将底层检测报告转换为普通玩家能读懂的文案、问题列表和节拍器标记。
class SlideRiskFormatter {
  const SlideRiskFormatter._();

  static final RegExp _touchHoldReg = RegExp(r'^TOUCH HOLD\s+(.+)$');
  static final RegExp _touchReg = RegExp(r'^TOUCH\s+(.+)$');
  static final RegExp _holdReg = RegExp(r'^HOLD\s+(.+)$');
  static final RegExp _tapReg = RegExp(r'^TAP\s+(.+)$');
  static final RegExp _starPrefixReg = RegExp(r'^★(\d+)\s+(.+)$');

  /// 主列表时间格式：m:ss.SS（精确到 0.01 秒，易读不显杂乱）。
  static String formatClock(int tick) {
    final cs = (tick * 100 / riskHz).round().clamp(0, 9999999);
    final minutes = cs ~/ 6000;
    final seconds = (cs ~/ 100) % 60;
    final hundredths = cs % 100;
    return '$minutes:${seconds.toString().padLeft(2, '0')}.${hundredths.toString().padLeft(2, '0')}';
  }

  /// 细节展开用高精度时间：m:ss.SSS。
  static String formatClockPrecise(int tick) {
    final ms = (tick * 1000 / riskHz).round().clamp(0, 99999999);
    final minutes = ms ~/ 60000;
    final seconds = (ms ~/ 1000) % 60;
    final millis = ms % 1000;
    return '$minutes:${seconds.toString().padLeft(2, '0')}.${millis.toString().padLeft(3, '0')}';
  }

  /// 将内部音符标签（如 `TAP 3`、`TOUCH HOLD C1`、`1 → 5`）转换为易读描述。
  static String formatNoteName(AppLocalizations l, String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return trimmed;
    if (trimmed.contains(' + ')) {
      return trimmed
          .split(' + ')
          .map((part) => formatNoteName(l, part))
          .join(' + ');
    }
    final starMatch = _starPrefixReg.firstMatch(trimmed);
    if (starMatch != null) {
      final num = int.tryParse(starMatch.group(1)!);
      final rest = formatNoteName(l, starMatch.group(2)!);
      return num == null ? rest : '${l.riskStarBadge(num)} $rest';
    }
    final touchHoldMatch = _touchHoldReg.firstMatch(trimmed);
    if (touchHoldMatch != null) {
      return l.riskNoteTouchHold(touchHoldMatch.group(1)!);
    }
    final touchMatch = _touchReg.firstMatch(trimmed);
    if (touchMatch != null) {
      return l.riskNoteTouch(touchMatch.group(1)!);
    }
    final holdMatch = _holdReg.firstMatch(trimmed);
    if (holdMatch != null) {
      return l.riskNoteHold(holdMatch.group(1)!);
    }
    final tapMatch = _tapReg.firstMatch(trimmed);
    if (tapMatch != null) {
      return l.riskNoteKey(tapMatch.group(1)!);
    }
    if (trimmed.contains('→')) {
      return l.riskNoteSlide(trimmed);
    }
    return trimmed;
  }

  /// 五类冲突的人话标题。
  static String kindTitle(AppLocalizations l, MuriKind kind) => switch (kind) {
        MuriKind.slideTooFast => l.muriInner,
        MuriKind.slideHeadTap => l.muriOuter,
        MuriKind.tapOnSlide => l.muriTail,
        MuriKind.multiTouch => l.muriHands,
        MuriKind.overlap => l.muriOverlap,
      };

  /// 节拍器顶部极短标签（1~2 字或短词）。
  static String kindShortTag(AppLocalizations l, MuriKind kind) =>
      switch (kind) {
        MuriKind.slideTooFast => l.riskTagEarly,
        MuriKind.slideHeadTap => l.riskTagOuter,
        MuriKind.tapOnSlide => l.riskTagTail,
        MuriKind.multiTouch => l.riskTagHands,
        MuriKind.overlap => l.riskTagOverlap,
      };

  /// 星星风险等级的人话名称。
  static String starLevelLabel(AppLocalizations l, SlideFinding s) {
    if (s.warning) return l.riskSlow;
    if (s.tails.isNotEmpty && s.severity <= 1) return l.riskTail;
    return switch (s.severity) {
      3 => l.riskHigh,
      2 => l.riskNear,
      1 => l.riskLow,
      0 => l.riskClear,
      _ => l.riskUnknown,
    };
  }

  /// 单条手序/防蹭调整动作的人话建议文案。
  static String formatStepAdvice(AppLocalizations l, HandStep step) =>
      switch (step.move) {
        MoveKind.normal => '',
        MoveKind.button => l.riskAdviceButton,
        MoveKind.delay => l.riskAdviceDelay(step.ms.abs()),
        MoveKind.bend => l.riskAdviceDetour,
        MoveKind.shift =>
          l.riskAdviceShift('${step.ms > 0 ? "+" : ""}${step.ms}'),
      };

  /// 简洁的调整胶囊标题（用于解法列表卡片）。
  static String formatMoveBadge(AppLocalizations l, HandStep step) =>
      switch (step.move) {
        MoveKind.normal => '',
        MoveKind.button => l.muriButton,
        MoveKind.delay => '${l.muriLate} +${step.ms} ms',
        MoveKind.bend => l.muriDetour,
        MoveKind.shift => '${l.muriShift} ${step.ms > 0 ? "+" : ""}${step.ms} ms',
      };

  /// 计算简明摘要计数。
  static SlideRiskSummary summarize(ChartRiskReport report) {
    final stars = report.stars;
    final dynamicEvents =
        report.events.where((e) => !e.predicted).toList(growable: false);
    final staticEvents =
        report.events.where((e) => e.predicted).toList(growable: false);
    final starByNum = {for (final s in stars) s.number: s};
    var highCount = 0;
    var warnCount = 0;
    final coveredStars = <int>{};
    for (final e in dynamicEvents) {
      final star = e.star == 0 ? null : starByNum[e.star];
      if (star != null && e.kind == MuriKind.slideTooFast) {
        coveredStars.add(star.number);
      }
      if (star != null && star.warning) {
        warnCount++;
      } else {
        highCount++;
      }
    }
    for (final s in stars) {
      if (coveredStars.contains(s.number)) continue;
      if (s.warning || s.tails.isNotEmpty) {
        warnCount++;
      }
    }
    final riskyStarCount =
        stars.where((s) => s.primary || s.severity >= 2).length;
    final fixCount =
        report.plan.steps.where((s) => s.move != MoveKind.normal).length;
    final extraStars =
        stars.where((s) => !s.primary && s.severity > 0).length;
    return SlideRiskSummary(
      highCount: highCount,
      warnCount: warnCount,
      riskyStarCount: riskyStarCount,
      fixCount: fixCount,
      secondaryCount: staticEvents.length + extraStars,
    );
  }

  /// 提取需要直接印在节拍器轨道上的风险标记，按 time 升序且合并 0.06s 内邻近标记。
  static List<ChartMetronomeRiskMark> toMetronomeMarks(
    AppLocalizations l,
    ChartRiskReport report,
  ) {
    final stars = report.stars;
    final starByNum = {for (final s in stars) s.number: s};
    final raw = <ChartMetronomeRiskMark>[];
    final coveredStars = <int>{};

    for (final e in report.events) {
      final star = e.star == 0 ? null : starByNum[e.star];
      final time = e.tick / riskHz;
      if (e.predicted) {
        // 静态预警（如撞尾、外键）也印在节拍器精确碰撞时刻，不涂整段底带。
        raw.add(ChartMetronomeRiskMark(
          time: time,
          level: ChartRiskLevel.warning,
          tag: kindShortTag(l, e.kind),
        ));
        continue;
      }
      if (star != null && e.kind == MuriKind.slideTooFast) {
        coveredStars.add(star.number);
      }
      final endTime = star != null ? star.end / riskHz : null;
      final level = (star != null && star.warning)
          ? ChartRiskLevel.warning
          : ChartRiskLevel.high;
      final tag = (star != null && star.warning)
          ? l.riskTagSlow
          : kindShortTag(l, e.kind);
      raw.add(ChartMetronomeRiskMark(
        time: time,
        endTime: endTime != null && endTime > time ? endTime : null,
        level: level,
        tag: tag,
      ));
    }

    for (final s in stars) {
      if (coveredStars.contains(s.number)) continue;
      final ChartRiskLevel? level;
      final String tag;
      if (s.warning) {
        level = ChartRiskLevel.warning;
        tag = l.riskTagSlow;
      } else if (s.tails.isNotEmpty) {
        level = ChartRiskLevel.warning;
        tag = l.riskTagTail;
      } else if (s.severity >= 2) {
        level = ChartRiskLevel.warning;
        tag = l.riskTagTight;
      } else if (s.severity == 1) {
        level = ChartRiskLevel.caution;
        tag = l.riskTagTight;
      } else {
        level = null;
        tag = '';
      }
      if (level == null) continue;
      final time = s.at / riskHz;
      final endTime = s.end / riskHz;
      raw.add(ChartMetronomeRiskMark(
        time: time,
        endTime: endTime > time ? endTime : null,
        level: level,
        tag: tag,
      ));
    }

    if (raw.isEmpty) return const [];
    raw.sort((a, b) => a.time.compareTo(b.time));

    final merged = <ChartMetronomeRiskMark>[raw.first];
    for (var i = 1; i < raw.length; i++) {
      final curr = raw[i];
      final prev = merged.last;
      if (curr.time - prev.time < 0.06) {
        final keepCurr = curr.level.index < prev.level.index;
        final prevEnd = prev.endTime ?? prev.time;
        final currEnd = curr.endTime ?? curr.time;
        final maxEnd = prevEnd > currEnd ? prevEnd : currEnd;
        final baseTime = keepCurr ? curr.time : prev.time;
        merged[merged.length - 1] = ChartMetronomeRiskMark(
          time: baseTime,
          endTime: maxEnd > baseTime ? maxEnd : null,
          level: keepCurr ? curr.level : prev.level,
          tag: keepCurr ? curr.tag : prev.tag,
        );
      } else {
        merged.add(curr);
      }
    }
    return merged;
  }

  /// 构建「风险总览」使用的核心问题列表与补充预警列表。
  static ({List<SlideRiskIssue> primary, List<SlideRiskIssue> secondary})
      buildOverviewIssues(AppLocalizations l, ChartRiskReport report) {
    final stars = report.stars;
    final starByNum = {for (final s in stars) s.number: s};
    final changedSteps = report.plan.steps
        .where((s) => s.move != MoveKind.normal)
        .toList(growable: false);

    List<String> matchSuggestions(int start, int end) {
      final out = <String>[];
      for (final step in changedSteps) {
        if (step.start <= end && step.end >= start) {
          final advice = formatStepAdvice(l, step);
          if (advice.isNotEmpty) {
            final name = formatNoteName(l, step.name);
            final line = '$name：$advice';
            if (!out.contains(line)) out.add(line);
          }
        }
      }
      return out;
    }

    SlideRiskIssue issueFromEvent(MuriEvent e, {required bool isSecondary}) {
      final star = e.star == 0 ? null : starByNum[e.star];
      final startTick =
          star != null && star.start < e.tick ? star.start : e.tick;
      final endTick = star != null && star.end > e.tick ? star.end : e.tick;
      final target = formatNoteName(l, e.affected);
      final source = e.source.isEmpty ? '' : formatNoteName(l, e.source);
      final deltaMs = (e.delta * 1000 / riskHz).round();
      final level = isSecondary
          ? ChartRiskLevel.caution
          : (star != null && star.warning)
              ? ChartRiskLevel.warning
              : ChartRiskLevel.high;

      final String headline;
      if (e.kind == MuriKind.slideTooFast && star != null) {
        headline = star.warning
            ? l.riskHeadlineSlideSlow(star.number, star.path, star.earlyMs)
            : l.riskHeadlineSlideEarly(star.number, star.path, star.earlyMs);
      } else {
        headline = switch (e.kind) {
          MuriKind.slideTooFast =>
            target.isEmpty ? l.muriInner : l.riskDetailAffected(target),
          MuriKind.slideHeadTap => l.riskHeadlineOuter(target),
          MuriKind.tapOnSlide => l.riskHeadlineTail(target),
          MuriKind.multiTouch => l.riskHeadlineHands(e.hands),
          MuriKind.overlap => l.riskHeadlineOverlap(target),
        };
      }

      final detailParts = <String>[];
      if (source.isNotEmpty) {
        detailParts.add(l.riskDetailTrigger(source));
      } else if (e.kind == MuriKind.multiTouch && target.isNotEmpty) {
        detailParts.add(l.riskDetailAffected(target));
      } else if (e.kind == MuriKind.slideTooFast &&
          star != null &&
          star.cause.isNotEmpty) {
        detailParts.add(l.riskDetailTrigger(formatNoteName(l, star.cause)));
      }
      if (deltaMs < 0) {
        detailParts.add(l.riskDetailEarlyMs(-deltaMs));
      } else if (deltaMs > 0) {
        detailParts.add(l.riskDetailLateMs(deltaMs));
      }

      final tech = <String>[];
      if (star != null) {
        if (star.route.isNotEmpty) {
          tech.add(l.riskDetailRoute(star.route.join(' → ')));
        }
        if (star.trials > 0) {
          tech.add(l.riskDetailTrials(star.trials, star.failures));
        }
      }
      tech.add(formatClockPrecise(e.tick));

      return SlideRiskIssue(
        startTick: startTick,
        endTick: endTick,
        displayTick: e.tick,
        level: level,
        kind: e.kind,
        hands: e.hands,
        starNumber: e.star,
        title: (star != null && star.warning)
            ? l.riskSlow
            : kindTitle(l, e.kind),
        headline: headline,
        detail: detailParts.join(' · '),
        suggestions: isSecondary ? const [] : matchSuggestions(startTick, endTick),
        technicalLines: tech,
        isSecondary: isSecondary,
      );
    }

    final primary = <SlideRiskIssue>[];
    final secondary = <SlideRiskIssue>[];
    final coveredDynamicStars = <int>{};

    for (final e in report.events) {
      if (e.predicted) {
        secondary.add(issueFromEvent(e, isSecondary: true));
      } else {
        if (e.star > 0 && e.kind == MuriKind.slideTooFast) {
          coveredDynamicStars.add(e.star);
        }
        primary.add(issueFromEvent(e, isSecondary: false));
      }
    }

    for (final s in stars) {
      if (coveredDynamicStars.contains(s.number)) continue;
      if (s.warning || s.tails.isNotEmpty) {
        final hasTail = s.tails.isNotEmpty;
        final details = <String>[
          for (final (lane, ms) in s.tails) l.riskDetailTailAreas(lane, ms),
          if (s.warning && s.cause.isNotEmpty)
            l.riskDetailTrigger(formatNoteName(l, s.cause)),
        ];
        final tech = <String>[
          if (s.route.isNotEmpty) l.riskDetailRoute(s.route.join(' → ')),
          if (s.trials > 0) l.riskDetailTrials(s.trials, s.failures),
          formatClockPrecise(s.at),
        ];
        primary.add(SlideRiskIssue(
          startTick: s.start,
          endTick: s.end,
          displayTick: s.at,
          level: ChartRiskLevel.warning,
          kind: hasTail ? MuriKind.tapOnSlide : MuriKind.slideTooFast,
          starNumber: s.number,
          title: hasTail ? l.riskTail : l.riskSlow,
          headline: hasTail
              ? l.riskHeadlineStarTail(s.number, s.path)
              : l.riskHeadlineSlideSlow(s.number, s.path, s.earlyMs),
          detail: details.join(' · '),
          suggestions: matchSuggestions(s.start, s.end),
          technicalLines: tech,
        ));
      } else if (!s.primary && s.severity > 0) {
        final level = s.severity >= 2
            ? ChartRiskLevel.warning
            : ChartRiskLevel.caution;
        secondary.add(SlideRiskIssue(
          startTick: s.start,
          endTick: s.end,
          displayTick: s.at,
          level: level,
          kind: MuriKind.slideTooFast,
          starNumber: s.number,
          title: starLevelLabel(l, s),
          headline: l.riskHeadlineSlideEarly(s.number, s.path, s.earlyMs),
          detail: l.riskDetailTrials(s.trials, s.failures),
          suggestions: const [],
          technicalLines: [
            if (s.route.isNotEmpty) l.riskDetailRoute(s.route.join(' → ')),
            formatClockPrecise(s.at),
          ],
          isSecondary: true,
        ));
      }
    }

    primary.sort((a, b) => a.displayTick.compareTo(b.displayTick));
    secondary.sort((a, b) => a.displayTick.compareTo(b.displayTick));
    return (primary: primary, secondary: secondary);
  }
}
