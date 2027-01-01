import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'dart:ui' show PlatformDispatcher;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/ExportPathUtil.dart';
import '../../utils/SensitiveRedactor.dart';
import '../../utils/WindowDiagnostics.dart';

/// 一次采集的只读报告，查看和导出共用相同的分段与换行。
@immutable
class LogReportSnapshot {
  final DateTime generatedAt;
  final List<String> headerLines;
  final List<String> currentSessionLines;
  final List<String> previousSessionLines;

  const LogReportSnapshot({
    required this.generatedAt,
    required this.headerLines,
    required this.currentSessionLines,
    required this.previousSessionLines,
  });

  String get fullText => (StringBuffer()
        ..writeln(headerLines.join('\n'))
        ..writeln('--- 上次会话末尾日志（如有） ---')
        ..writeln(previousSessionLines.join('\n'))
        ..writeln('--- 本次最近日志 ---')
        ..writeln(currentSessionLines.join('\n')))
      .toString();
}

/// 轻量日志环形缓存。只保留最近 2000 行，用户主动点击时写到公开目录。
class LogExportService {
  LogExportService._();
  static final instance = LogExportService._();
  static const _maxLines = 2000;
  static const int maxDiagnosticSnippetLines = 100;
  static const int maxDiagnosticSnippetUtf8Bytes = 16384;
  static final RegExp _controlCharsMultiline =
      RegExp(r'[\u0000-\u0008\u000b\u000c\u000e-\u001f\u007f]');
  static final RegExp _sensitiveLineRegex = RegExp(
    r'(?:cookie|authorization|password|passwd|token|secret|api[-_]?key|x-[-\w]*key|player_?id|openid)["\x27]?\s*[:=]',
    caseSensitive: false,
  );
  static final RegExp _phoneRegex =
      RegExp(r'(?:\+?86[- ]?)?1[3-9](?:[ -]?\d){9}');
  static final RegExp _diagnosticPriorityRegex = RegExp(
    r'\[FlutterError\]|\[UnhandledError\]|\[AppError\]|\[HTTP\]|\[Crash\]|Error|Exception|失败|超时|异常|HTTP\s*[45]\d\d|cm-[0-9a-f]{6}-[0-9a-f]{4}|status|sync|oauth|warn',
    caseSensitive: false,
  );
  static final RegExp _diagnosticNoiseRegex = RegExp(
    r'\[Window\]\s*(?:安全区变化|窗口变化|补画后|生命周期)',
  );
  static final RegExp _diagnosticErrorKeepRegex = RegExp(
    r'Error|Exception|失败|异常|崩溃',
    caseSensitive: false,
  );
  static final RegExp _timestampPrefixRegex = RegExp(
    r'^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z?\s+',
  );
  static final RegExp _stackFrameRegex = RegExp(r'^#\d+\s+');
  final List<String> _lines = [];
  bool _installed = false;
  final _startedAt = DateTime.now();
  int _characters = 0;
  Timer? _flushTimer;
  Future<void> _writes = Future<void>.value();
  Future<void>? _ready;
  File? _sessionFile;
  String _previousSession = '';
  String? _cachedAppVersion;

  /// 已缓存的应用版本号（如 `3.0.1+42`），未加载完成前可能为空。
  String? get cachedAppVersion => _cachedAppVersion;

  /// 预热版本信息，供同步构建错误诊断条使用。
  Future<void> preloadAppInfo() async {
    if (_cachedAppVersion != null) return;
    try {
      final info = await PackageInfo.fromPlatform();
      _cachedAppVersion = '${info.version}+${info.buildNumber}';
    } catch (_) {}
  }

  static String _stripTimestamp(String line) =>
      line.replaceFirst(_timestampPrefixRegex, '');

  /// 过滤低价值窗口/安全区噪声、压缩长调用栈，并折叠连续重复行。
  static List<String> filterAndCompactLines(
    Iterable<String> rawLines, {
    int maxStackFrames = 4,
    bool sanitizeSensitive = false,
  }) {
    final normalized = <String>[];
    var stackFramesSeen = 0;
    var omittedFrames = 0;

    void flushOmittedFrames() {
      if (omittedFrames > 0) {
        normalized.add('... (省略其余 $omittedFrames 帧)');
        omittedFrames = 0;
      }
      stackFramesSeen = 0;
    }

    for (final entry in rawLines) {
      final splitLines =
          entry.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n');
      for (final rawLine in splitLines) {
        final cleaned = rawLine.replaceAll(_controlCharsMultiline, '').trim();
        if (cleaned.isEmpty) continue;
        if (_diagnosticNoiseRegex.hasMatch(cleaned) &&
            !_diagnosticErrorKeepRegex.hasMatch(cleaned)) {
          continue;
        }
        if (_stackFrameRegex.hasMatch(cleaned)) {
          stackFramesSeen++;
          if (maxStackFrames >= 0 && stackFramesSeen > maxStackFrames) {
            omittedFrames++;
            continue;
          }
        } else {
          flushOmittedFrames();
        }
        String line;
        if (sanitizeSensitive) {
          if (_sensitiveLineRegex.hasMatch(cleaned) || cleaned.contains('@')) {
            line = '[敏感行已隐藏]';
          } else {
            line = SensitiveRedactor.redact(cleaned)
                .replaceAll(_phoneRegex, '[手机号已隐藏]');
          }
        } else {
          line = SensitiveRedactor.redact(cleaned);
        }
        if (line.length > 500) {
          line = '${line.substring(0, 500)}…';
        }
        normalized.add(line);
      }
    }
    flushOmittedFrames();
    if (normalized.isEmpty) return const [];

    // 折叠连续重复行（忽略行首 ISO 时间戳），保留最新一条并标注重复次数。
    final compacted = <String>[];
    String? prevKey;
    String? lastLine;
    var repeatCount = 0;

    void flushRepeat() {
      if (lastLine == null) return;
      compacted.add(
        repeatCount > 1 ? '$lastLine (重复 $repeatCount 次)' : lastLine!,
      );
      prevKey = null;
      lastLine = null;
      repeatCount = 0;
    }

    for (final line in normalized) {
      final key = _stripTimestamp(line);
      if (prevKey == key) {
        lastLine = line;
        repeatCount++;
      } else {
        flushRepeat();
        prevKey = key;
        lastLine = line;
        repeatCount = 1;
      }
    }
    flushRepeat();
    return compacted;
  }

  static List<String> _selectPrioritized(
    List<String> lines, {
    required int maxLines,
    required double priorityShare,
  }) {
    if (lines.length <= maxLines) return lines;
    final priorityBudget = (maxLines * priorityShare).floor().clamp(1, maxLines);
    final tailCount = (maxLines - priorityBudget).clamp(0, maxLines);
    final splitIndex = lines.length - tailCount;
    final priorityIndices = <int>[];
    for (var i = splitIndex - 1;
        i >= 0 && priorityIndices.length < priorityBudget;
        i--) {
      if (_diagnosticPriorityRegex.hasMatch(lines[i])) {
        priorityIndices.add(i);
      }
    }
    priorityIndices.sort();
    final selected = <String>[
      for (final idx in priorityIndices) lines[idx],
      ...lines.sublist(splitIndex),
    ];
    if (selected.length < maxLines) {
      // 高优先级行不足时，用末尾窗口之前最近的行补齐上下文。
      final used = priorityIndices.toSet();
      final fill = <int>[];
      for (var i = splitIndex - 1;
          i >= 0 && selected.length + fill.length < maxLines;
          i--) {
        if (!used.contains(i)) fill.add(i);
      }
      if (fill.isNotEmpty) {
        final merged = <int>[...priorityIndices, ...fill]..sort();
        return [
          for (final idx in merged) lines[idx],
          ...lines.sublist(splitIndex),
        ];
      }
    }
    return selected;
  }

  /// 返回最近若干条已脱敏的内存日志，供复制排查信息附带。
  List<String> recentLines({int maxLines = 15}) {
    if (_lines.isEmpty || maxLines <= 0) return const [];
    final start = _lines.length > maxLines ? _lines.length - maxLines : 0;
    return List<String>.unmodifiable(_lines.sublist(start));
  }

  /// 返回精简、去噪并优先突出网络请求与页面错误的最近诊断日志。
  List<String> recentDiagnosticLines({int maxLines = 20}) {
    if (_lines.isEmpty || maxLines <= 0) return const [];
    final compacted = filterAndCompactLines(_lines, maxStackFrames: 4);
    if (compacted.isEmpty) return const [];
    return List<String>.unmodifiable(
      _selectPrioritized(compacted, maxLines: maxLines, priorityShare: 0.6),
    );
  }

  @visibleForTesting
  void appendForTest(String message) {
    final safe = redact(message);
    final line = '${DateTime.now().toIso8601String()} $safe';
    _lines.add(line);
    _characters += line.length;
  }

  @visibleForTesting
  void resetForTest() {
    _lines.clear();
    _characters = 0;
    _previousSession = '';
  }

  /// 提取最近具有排查价值的已脱敏日志片段，供问题上报预览与提交共用。
  /// 严格保证纯文本无非法控制字符、不超过 [maxLines] 行且 UTF-8 编码不超过 [maxUtf8Bytes] 字节。
  /// 本方法禁止调用 `debugPrint`，避免再次把待上传片段写入调试日志。
  Future<String> buildRecentDiagnosticSnippet({
    int maxLines = maxDiagnosticSnippetLines,
    int maxUtf8Bytes = maxDiagnosticSnippetUtf8Bytes,
  }) async {
    if (maxLines <= 0 || maxUtf8Bytes <= 0) return '';
    await _ready;

    final rawCandidates = <String>[];
    if (_lines.length < 20 && _previousSession.trim().isNotEmpty) {
      rawCandidates.addAll(
        _previousSession.replaceAll('\r\n', '\n').replaceAll('\r', '\n').split('\n'),
      );
      if (_lines.isNotEmpty) {
        rawCandidates.add('--- 当前会话 ---');
      }
    }
    rawCandidates.addAll(_lines);
    if (rawCandidates.isEmpty) return '';

    final sanitized = filterAndCompactLines(
      rawCandidates,
      maxStackFrames: 6,
      sanitizeSensitive: true,
    );
    if (sanitized.isEmpty) return '';

    final selected = _selectPrioritized(
      sanitized,
      maxLines: maxLines,
      priorityShare: 0.4,
    );

    // 从末尾倒序累积，保证优先保留最新日志且总字节数严格不超过上限。
    final keptReversed = <String>[];
    var totalBytes = 0;
    for (var i = selected.length - 1;
        i >= 0 && keptReversed.length < maxLines;
        i--) {
      final line = selected[i];
      final lineBytes = utf8.encode(line).length;
      final extraSep = keptReversed.isEmpty ? 0 : 1;
      if (totalBytes + extraSep + lineBytes <= maxUtf8Bytes) {
        keptReversed.add(line);
        totalBytes += extraSep + lineBytes;
      } else if (keptReversed.isEmpty) {
        keptReversed.add(_truncateUtf8(line, maxUtf8Bytes));
        break;
      } else {
        break;
      }
    }
    return keptReversed.reversed.join('\n').trim();
  }

  static String _truncateUtf8(String text, int maxBytes) {
    if (utf8.encode(text).length <= maxBytes) return text;
    final runes = text.runes.toList(growable: false);
    var low = 0;
    var high = runes.length;
    while (low < high) {
      final mid = (low + high + 1) >> 1;
      final candidate = String.fromCharCodes(runes.take(mid));
      if (utf8.encode(candidate).length <= maxBytes) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return String.fromCharCodes(runes.take(low));
  }

  @visibleForTesting
  static String redact(String text) => SensitiveRedactor.redact(text);

  Future<void> _prepareSession() async {
    try {
      final dir = await getApplicationSupportDirectory();
      _sessionFile = File('${dir.path}/recent-diagnostic-log.txt');
      if (await _sessionFile!.exists() &&
          await _sessionFile!.length() <= 1024 * 1024) {
        _previousSession = redact(await _sessionFile!.readAsString());
      }
    } catch (_) {
      // 日志持久化不可用时继续保留本次内存日志。
    }
  }

  Future<void> _persist() {
    final text = _lines.join('\n');
    _writes = _writes.then((_) async {
      await _ready;
      final file = _sessionFile;
      if (file == null) return;
      try {
        await file.writeAsString(text, flush: true);
      } catch (_) {}
    });
    return _writes;
  }

  /// 关键诊断阶段立即写入现有日志文件；未安装日志收集时不产生文件。
  Future<void> flush() async {
    if (!_installed) return;
    await _ready;
    await _persist();
  }

  void install() {
    if (_installed) return;
    // 必须在替换全局回调之前捕获原始实现。late 延迟读取会在第一次日志
    // 到来时再次读到包装器本身，形成递归，debug 模式下很快就会堆栈溢出。
    final original = debugPrint;
    _installed = true;
    _ready = _prepareSession();
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null && message.isNotEmpty) {
        var safe = redact(message);
        if (safe.length > 6000) safe = '${safe.substring(0, 6000)}…[已截断]';
        final line = '${DateTime.now().toIso8601String()} $safe';
        _lines.add(line);
        _characters += line.length;
        while (_lines.length > _maxLines || _characters > 256 * 1024) {
          _characters -= _lines.removeAt(0).length;
        }
        if (_flushTimer?.isActive != true) {
          _flushTimer =
              Timer(const Duration(seconds: 2), () => unawaited(_persist()));
        }
      }
      original(message, wrapWidth: wrapWidth);
    };
    // Release 版布局错误的 ErrorWidget 可能只呈现一块灰黑区域。
    // 保留原错误处理，同时把异常和调用栈纳入应用内导出的日志，避免仅看
    // logcat 的 Surface 警告就误判小窗黑屏的原因。
    final originalFlutterError = FlutterError.onError;
    FlutterError.onError = (details) {
      debugPrint(
          '[FlutterError] ${details.exceptionAsString()}\n${details.stack ?? ""}');
      originalFlutterError?.call(details);
    };
    final originalPlatformError = PlatformDispatcher.instance.onError;
    PlatformDispatcher.instance.onError = (error, stack) {
      debugPrint('[UnhandledError] $error\n$stack');
      return originalPlatformError?.call(error, stack) ?? false;
    };
  }

  Future<LogReportSnapshot> buildReportSnapshot() async {
    await _ready;
    try {
      await _persist();
    } catch (_) {
      // 持久化失败时仍可查看内存里的日志。
    }
    final info = await PackageInfo.fromPlatform();
    final prefs = await SharedPreferences.getInstance();
    final generatedAt = DateTime.now();
    final previous = const LineSplitter().convert(_previousSession);
    while (previous.isNotEmpty && previous.last.isEmpty) {
      previous.removeLast();
    }
    return LogReportSnapshot(
      generatedAt: generatedAt,
      headerLines: List.unmodifiable([
        'ChiffonMai 日志导出',
        '时间: ${generatedAt.toIso8601String()}',
        '版本: ${info.version}+${info.buildNumber}',
        '本次启动: ${_startedAt.toIso8601String()}',
        '平台: ${Platform.operatingSystem} ${Platform.operatingSystemVersion}',
        '生命周期: ${WidgetsBinding.instance.lifecycleState}',
        '允许帧调度: ${WidgetsBinding.instance.framesEnabled}',
        '导航样式: ${prefs.getString('navigation_bar_style') ?? 'standard'}',
        '页面动画: ${prefs.getBool('navigation_transition_enabled') ?? true}',
        '沉浸式状态栏: ${prefs.getBool('immersive_status_bar_enabled') ?? false}',
        for (final view in PlatformDispatcher.instance.views)
          '窗口: ${WindowDiagnostics.view(view)}',
        '说明: 此文件是应用日志；Android 原生 Surface/Vulkan/系统窗口问题仍需完整 adb logcat。',
      ]),
      previousSessionLines: List.unmodifiable(previous),
      currentSessionLines: List.unmodifiable(_lines),
    );
  }

  Future<File> export({void Function(String path)? onFallback}) async {
    final snapshot = await buildReportSnapshot();
    return ExportPathUtil.writeExportTextFile(
        fileName: 'chiffonmai-log-${snapshot.generatedAt.millisecondsSinceEpoch}.txt',
        content: snapshot.fullText,
        subDir: '日志',
        onFallback: onFallback,
        allowPrivateFallback: false);
  }
}
