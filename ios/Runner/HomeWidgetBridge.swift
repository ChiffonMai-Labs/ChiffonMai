import ActivityKit
import Flutter
import WidgetKit

/// 与 Dart 的 HomeWidgetService 对接：存小组件数据、转交点击、管理同步实时活动。
enum HomeWidgetBridge {
  private static var channel: FlutterMethodChannel?
  private static var pendingAction: String?
  private static var dartReady = false

  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.example.app/home_widget", binaryMessenger: messenger)
    self.channel = channel
    channel.setMethodCallHandler { call, result in
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "update":
        update(args)
        result(true)
      case "refreshLanguage":
        WidgetCenter.shared.reloadAllTimelines()
        result(true)
      case "takePendingAction":
        dartReady = true
        result(pendingAction)
        pendingAction = nil
      case "getNextPlayDone":
        result(WidgetShared.defaults?.stringArray(forKey: WidgetShared.nextPlayDoneKey) ?? [])
      case "clearNextPlayDone":
        clearNextPlayDone(args["ids"] as? [String] ?? [])
        result(true)
      case "syncActivity":
        if #available(iOS 16.2, *) { SyncActivityController.handle(args) }
        result(true)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    // 上次同步途中 App 被结束时会留下没人更新的活动
    if #available(iOS 16.2, *) { SyncActivityController.endAll() }
  }

  /// 小组件点击。Dart 注册监听之前先留着，等它来取。
  static func handle(_ url: URL) -> Bool {
    guard url.scheme == WidgetShared.urlScheme else { return false }
    guard let action = WidgetShared.feature(from: url) else { return true }
    if dartReady, let channel {
      channel.invokeMethod("onAction", arguments: action)
    } else {
      pendingAction = action
    }
    return true
  }

  /// 只覆盖传了的键；值没变时不刷新，系统对刷新次数有限额。
  private static func update(_ values: [String: Any]) {
    guard let store = WidgetShared.defaults else { return }
    var changed = Set<String>()
    for (key, value) in values {
      let old = store.object(forKey: key) as? NSObject
      if value is NSNull {
        guard old != nil else { continue }
        store.removeObject(forKey: key)
      } else {
        guard let new = value as? NSObject, new != old else { continue }
        store.set(new, forKey: key)
      }
      changed.insert(key)
    }
    if changed.contains("language") {
      WidgetCenter.shared.reloadAllTimelines()
      return
    }
    if !changed.isDisjoint(with: ["rating", "b35", "b15", "rating_delta", "rating_series"]) {
      WidgetCenter.shared.reloadTimelines(ofKind: WidgetShared.Kind.rating)
    }
    if !changed.isDisjoint(with: ["next_play", "next_play_total"]) {
      WidgetCenter.shared.reloadTimelines(ofKind: WidgetShared.Kind.nextPlay)
    }
    if changed.contains("favorites") {
      WidgetCenter.shared.reloadTimelines(ofKind: WidgetShared.Kind.favorites)
    }
    if !changed.isDisjoint(with: ["improvements", "improvement_day", "improvement_total"]) {
      WidgetCenter.shared.reloadTimelines(ofKind: WidgetShared.Kind.improvements)
    }
  }

  private static func clearNextPlayDone(_ ids: [String]) {
    guard let store = WidgetShared.defaults else { return }
    let key = WidgetShared.nextPlayDoneKey
    let rest = (store.stringArray(forKey: key) ?? []).filter { !ids.contains($0) }
    store.set(rest, forKey: key)
    WidgetCenter.shared.reloadTimelines(ofKind: WidgetShared.Kind.nextPlay)
  }
}

/// 只在主线程调用。更新是异步的，用一条任务链保证先后顺序。
@available(iOS 16.2, *)
private enum SyncActivityController {
  private static var current: Activity<SyncActivityAttributes>?
  private static var chain: Task<Void, Never>?

  /// 超过这个时间没有新进展，就提示用户打开 App。
  private static let staleAfter: TimeInterval = 3 * 60

  /// phase：start / update / finish / cancel
  static func handle(_ args: [String: Any]) {
    let targets = (args["targets"] as? [[String: String]] ?? []).map {
      SyncActivityAttributes.Target(name: $0["name"] ?? "", state: $0["state"] ?? "waiting")
    }
    let phase = args["phase"] as? String
    let content = ActivityContent(
      state: SyncActivityAttributes.ContentState(targets: targets, finished: phase == "finish"),
      staleDate: phase == "finish" ? nil : Date().addingTimeInterval(staleAfter))

    if phase == "start" {
      endAll()
      guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
      do {
        current = try Activity.request(attributes: SyncActivityAttributes(), content: content)
      } catch {
        NSLog("启动同步实时活动失败: \(error)")
      }
      return
    }
    guard let activity = current else { return }
    if phase != "update" { current = nil }
    enqueue {
      switch phase {
      case "update":
        await activity.update(content)
      case "finish":
        await activity.end(content, dismissalPolicy: .after(Date().addingTimeInterval(60)))
      default:
        await activity.end(nil, dismissalPolicy: .immediate)
      }
    }
  }

  static func endAll() {
    current = nil
    let leftovers = Activity<SyncActivityAttributes>.activities
    guard !leftovers.isEmpty else { return }
    enqueue {
      for activity in leftovers {
        await activity.end(nil, dismissalPolicy: .immediate)
      }
    }
  }

  private static func enqueue(_ work: @escaping () async -> Void) {
    let previous = chain
    chain = Task {
      await previous?.value
      await work()
    }
  }
}
