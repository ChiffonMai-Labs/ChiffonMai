import ActivityKit
import Foundation

/// App 与小组件扩展共用的约定，两个 target 都编译这个文件。
enum WidgetShared {
  /// 要和两份 .entitlements 里的 App Group 一致。
  static let appGroup = "group.cloud.chiffonmai.app"
  static let urlScheme = "chiffonmai"

  enum Kind {
    static let rating = "ChiffonRating"
    static let server = "ChiffonServer"
    static let nextPlay = "ChiffonNextPlay"
    static let favorites = "ChiffonFavorites"
    static let improvements = "ChiffonImprovements"
  }

  /// 小组件里勾选「打完」、还没被 App 处理的条目编号。
  static let nextPlayDoneKey = "next_play_done"

  /// 签名里没有 App Group 时返回 nil，小组件退回占位内容，不影响 App。
  static var defaults: UserDefaults? {
    guard FileManager.default.containerURL(
      forSecurityApplicationGroupIdentifier: appGroup) != nil else { return nil }
    return UserDefaults(suiteName: appGroup)
  }

  /// 点击后要打开的功能。功能名就是 FeatureRegistry 里的中文标题。
  static func featureURL(_ title: String) -> URL? {
    var components = URLComponents()
    components.scheme = urlScheme
    components.host = "open"
    components.queryItems = [URLQueryItem(name: "feature", value: title)]
    return components.url
  }

  static func feature(from url: URL) -> String? {
    guard url.scheme == urlScheme else { return nil }
    return URLComponents(url: url, resolvingAgainstBaseURL: false)?
      .queryItems?.first { $0.name == "feature" }?.value
  }
}

/// 多端同步的实时活动。
@available(iOS 16.1, *)
struct SyncActivityAttributes: ActivityAttributes {
  struct Target: Codable, Hashable {
    var name: String
    /// waiting / running / done / failed
    var state: String
  }

  struct ContentState: Codable, Hashable {
    var targets: [Target]
    var finished: Bool

    /// 已经有结果的目标数，失败也算处理完。
    var completed: Int {
      targets.filter { $0.state == "done" || $0.state == "failed" }.count
    }
    var failed: Int { targets.filter { $0.state == "failed" }.count }
  }
}
