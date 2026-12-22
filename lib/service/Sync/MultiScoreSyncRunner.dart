import 'SyncLiveActivity.dart';
import 'SyncStatsService.dart';

/// 用户主动取消同步流程的强类型信号，严禁通过错误文案字符串推断取消。
class SyncCancelledException implements Exception {
  const SyncCancelledException();
}

enum MultiScoreSyncStatus { succeeded, failed, cancelled }

class MultiScoreSyncResult {
  final SyncPlatform platform;
  final String message;
  final bool ok;
  final MultiScoreSyncStatus status;

  const MultiScoreSyncResult({
    required this.platform,
    required this.message,
    required this.ok,
    MultiScoreSyncStatus? status,
  }) : status = status ??
            (ok ? MultiScoreSyncStatus.succeeded : MultiScoreSyncStatus.failed);
}

class MultiScoreSyncBatchResult {
  final List<MultiScoreSyncResult> results;
  final bool cancelled;

  const MultiScoreSyncBatchResult({
    required this.results,
    required this.cancelled,
  });
}

/// 多端同步按 AWMC NET → 水鱼 → 落雪串行执行。
/// 不提前创建 Future；一个目标失败后仍继续下一个勾选的目标；
/// 遇到 [SyncCancelledException] 时立即终止，不将当前及剩余未执行平台标记为失败。
class MultiScoreSyncRunner {
  static Future<MultiScoreSyncBatchResult> runDetailed({
    required Set<SyncPlatform> platforms,
    required Future<String> Function(SyncPlatform platform) execute,
  }) async {
    final results = <MultiScoreSyncResult>[];
    var cancelled = false;
    final activity =
        SyncLiveActivity(SyncPlatform.values.where(platforms.contains));
    for (final platform in SyncPlatform.values) {
      if (!platforms.contains(platform)) continue;
      activity.running(platform);
      try {
        final message = await execute(platform);
        results.add(MultiScoreSyncResult(
          platform: platform,
          message: message,
          ok: true,
          status: MultiScoreSyncStatus.succeeded,
        ));
      } on SyncCancelledException {
        cancelled = true;
        break;
      } catch (error) {
        results.add(MultiScoreSyncResult(
          platform: platform,
          message: '$error',
          ok: false,
          status: MultiScoreSyncStatus.failed,
        ));
      }
      activity.settled(platform, ok: results.last.ok);
    }
    activity.finish(cancelled: cancelled);
    return MultiScoreSyncBatchResult(results: results, cancelled: cancelled);
  }

  static Future<List<MultiScoreSyncResult>> run({
    required Set<SyncPlatform> platforms,
    required Future<String> Function(SyncPlatform platform) execute,
  }) async {
    final batch = await runDetailed(platforms: platforms, execute: execute);
    return batch.results;
  }
}
