import SwiftUI
import WidgetKit

struct ServerStatus {
  struct Service: Identifiable {
    var id: Int
    var name: String
    var tone: String
    var latency: Int?
  }

  var headline: String
  var detail: String
  var tone: String
  var sampledAt: Date?
  var services: [Service] = []

  static var unknown: ServerStatus {
    ServerStatus(
      headline: WidgetL10n.text("暂时未知"),
      detail: WidgetL10n.text("联网后自动更新"), tone: "off")
  }
}

struct ServerEntry: TimelineEntry {
  var date = Date()
  var status: ServerStatus
}

/// 舞萌状态是公开接口，扩展自己取，不依赖 App 是否打开。
private enum ServerStatusClient {
  private struct Payload: Decodable {
    struct Service: Decodable {
      var key: String?
      var name: String?
      var state: String?
      var latency: Double?

      private enum CodingKeys: CodingKey { case key, name, state, latency }

      /// 单个字段缺失或类型不对时留空，不影响整份数据。
      init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        key = try? values.decode(String.self, forKey: .key)
        name = try? values.decode(String.self, forKey: .name)
        state = try? values.decode(String.self, forKey: .state)
        latency = try? values.decode(Double.self, forKey: .latency)
      }
    }
    struct Latency: Decodable { var current_ms: Double? }
    var timestamp: String
    var status: String
    var verdict_text: String?
    var services: [Service]
    var latency: Latency?
  }

  private static let url = URL(string: "https://mai.chongxi.us/api/bot")!
  private static let cacheKey = "server_payload"

  /// 超过这个时间的采样不再当作当前状态。
  private static let maxAge: TimeInterval = 2 * 60 * 60

  static func fetch() async -> ServerStatus {
    var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
    request.timeoutInterval = 8
    if let (data, response) = try? await URLSession.shared.data(for: request),
       (response as? HTTPURLResponse)?.statusCode == 200,
       let status = parse(data) {
      WidgetShared.defaults?.set(data, forKey: cacheKey)
      return status
    }
    return cached()
  }

  private static func cached() -> ServerStatus {
    guard let data = WidgetShared.defaults?.data(forKey: cacheKey),
          let status = parse(data) else { return .unknown }
    return status
  }

  private static func parse(_ data: Data) -> ServerStatus? {
    guard let payload = try? JSONDecoder().decode(Payload.self, from: data),
          !payload.services.isEmpty, payload.status != "unknown",
          let time = ISO8601DateFormatter().date(from: payload.timestamp),
          Date().timeIntervalSince(time) < maxAge else { return nil }
    let healthy = payload.status == "normal"
    let fallback = WidgetL10n.text(healthy ? "服务正常" : "服务异常")
    // 接口的描述只有中文
    let verdict = payload.verdict_text ?? ""
    let services = payload.services.enumerated().map { index, item in
      ServerStatus.Service(
        id: index, name: name(of: item), tone: tone(of: item.state),
        latency: item.latency.map { Int($0) })
    }
    let up = services.filter { $0.tone == "ok" }.count
    var parts = [WidgetL10n.format("%@ 正常", "\(up)/\(payload.services.count)")]
    if let ms = payload.latency?.current_ms { parts.append("\(Int(ms)) ms") }
    return ServerStatus(
      headline: WidgetL10n.isChinese && !verdict.isEmpty ? verdict : fallback,
      detail: parts.joined(separator: " · "),
      tone: healthy ? "ok" : "warn",
      sampledAt: time,
      services: services)
  }

  private static func tone(of state: String?) -> String {
    switch state ?? "" {
    case "ok", "normal", "up": return "ok"
    case "", "unknown": return "off"
    default: return "warn"
    }
  }

  /// 接口给的名称是简体中文，其它语言按 key 取译名。
  private static func name(of service: Payload.Service) -> String {
    let fallback = service.name ?? service.key ?? "--"
    guard WidgetL10n.tag != "zh-Hans", let key = service.key else { return fallback }
    let localized = WidgetL10n.text("server.\(key)")
    return localized == "server.\(key)" ? fallback : localized
  }
}

struct ServerProvider: TimelineProvider {
  func placeholder(in context: Context) -> ServerEntry { ServerEntry(status: .unknown) }

  func getSnapshot(in context: Context, completion: @escaping (ServerEntry) -> Void) {
    Task { completion(ServerEntry(status: await ServerStatusClient.fetch())) }
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<ServerEntry>) -> Void) {
    Task {
      let status = await ServerStatusClient.fetch()
      let next = Date().addingTimeInterval(30 * 60)
      completion(Timeline(entries: [ServerEntry(status: status)], policy: .after(next)))
    }
  }
}

struct ServerWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShared.Kind.server, provider: ServerProvider()) {
      ServerWidgetView(entry: $0)
        .widgetURL(WidgetShared.featureURL("服务器状态"))
    }
    .configurationDisplayName("舞萌状态")
    .description("显示舞萌服务器是否正常")
    .supportedFamilies([.systemSmall, .systemMedium, .accessoryInline])
  }
}

struct ServerWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: ServerEntry

  var body: some View {
    if family == .accessoryInline {
      Label(entry.status.headline, systemImage: "server.rack").accessorySurface()
    } else if family == .systemMedium {
      medium.widgetSurface()
    } else {
      small.widgetSurface()
    }
  }

  private var small: some View {
    VStack(alignment: .leading, spacing: 0) {
      WidgetTitle(icon: "server.rack", text: WidgetL10n.text("舞萌状态"))
      headline.lineLimit(2).padding(.top, 12)
      Text(entry.status.detail)
        .font(.outfit(13))
        .foregroundStyle(WidgetPalette.muted)
        .lineLimit(2)
        .minimumScaleFactor(0.8)
        .padding(.top, 5)
      Spacer(minLength: 6)
      if let updated {
        Text(updated)
          .font(.outfit(12))
          .foregroundStyle(WidgetPalette.muted)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  private var medium: some View {
    VStack(alignment: .leading, spacing: 0) {
      WidgetHeader(icon: "server.rack", title: WidgetL10n.text("舞萌状态"), note: updated)
      headline.lineLimit(1).padding(.top, 6)
      Spacer(minLength: 6)
      if entry.status.services.isEmpty {
        Text(entry.status.detail)
          .font(.outfit(13))
          .foregroundStyle(WidgetPalette.muted)
        Spacer(minLength: 0)
      } else {
        LazyVGrid(
          columns: Array(repeating: GridItem(.flexible(), spacing: 20), count: 2), spacing: 5
        ) {
          ForEach(entry.status.services.prefix(6)) { serviceRow($0) }
        }
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  private func serviceRow(_ service: ServerStatus.Service) -> some View {
    HStack(spacing: 6) {
      Circle()
        .fill(WidgetPalette.tone(service.tone))
        .frame(width: 7, height: 7)
      Text(service.name)
        .font(.system(size: 13))
        .foregroundStyle(WidgetPalette.ink)
        .minimumScaleFactor(0.7)
      Spacer(minLength: 4)
      if let latency = service.latency {
        Text("\(String(latency)) ms")
          .font(.outfit(12))
          .foregroundStyle(WidgetPalette.muted)
          .fixedSize()
      }
    }
    .lineLimit(1)
    .frame(height: 16)
    .accessibilityElement(children: .combine)
    .accessibilityValue(
      service.tone == "ok" ? WidgetL10n.text("服务正常")
        : service.tone == "warn" ? WidgetL10n.text("服务异常") : WidgetL10n.text("暂时未知"))
  }

  private var headline: some View {
    HStack(alignment: .firstTextBaseline, spacing: 7) {
      Circle()
        .fill(WidgetPalette.tone(entry.status.tone))
        .frame(width: 10, height: 10)
        .widgetAccentable()
      Text(entry.status.headline)
        .font(.system(size: 20, weight: .bold))
        .foregroundStyle(WidgetPalette.ink)
        .minimumScaleFactor(0.7)
    }
  }

  private var updated: String? {
    entry.status.sampledAt.map { WidgetL10n.format("%@ 更新", Self.clock.string(from: $0)) }
  }

  private static let clock: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "HH:mm"
    return formatter
  }()
}
