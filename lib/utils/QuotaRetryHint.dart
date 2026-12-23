import 'package:my_first_flutter_app/l10n/AppMessages.dart';
import 'dart:convert';

/// 从上游 429 响应中提取配额恢复提示，避免客户端只显示笼统的“稍后重试”。
String quotaRetryHint(String body) {
  final fallback = appL10n.flowWaitForRetryAfterSecondsOrQuotaResetAtBefore;
  dynamic decoded;
  try {
    decoded = jsonDecode(body);
  } catch (_) {
    return fallback;
  }
  if (decoded is! Map) return fallback;
  return retryTimeHint(decoded) ?? fallback;
}

/// 只有实际返回等待时间时才追加提示，避免覆盖服务给出的具体原因。
String? retryTimeHint(Map decoded, {String? retryAfter}) {
  final retry = decoded['retryAfterSeconds'] ?? int.tryParse(retryAfter ?? '');
  final quota = decoded['quota'];
  final reset = decoded['retryAt'] ?? (quota is Map ? quota['resetAt'] : null);
  if (retry is num && retry.isFinite && retry > 0) {
    return appL10n.flowRetryAfterSecondsP0S(retry.ceil().toString());
  }
  final time = switch (reset) {
    String value => DateTime.tryParse(value.trim()),
    int value when value >= 1000000000000 && value < 10000000000000 =>
      DateTime.fromMillisecondsSinceEpoch(value),
    _ => null,
  };
  if (time == null || !time.isAfter(DateTime.now())) return null;
  return appL10n.helpRetryAt(time.toLocal().toString().split('.').first);
}
