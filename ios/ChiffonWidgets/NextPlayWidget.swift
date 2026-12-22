import AppIntents
import SwiftUI
import WidgetKit

struct NextPlaySong: Codable, Identifiable {
  var id: String
  var title: String
  /// 难度和目标，由 App 按当前语言拼好。
  var meta: String
  var level: Int?
}

struct NextPlayEntry: TimelineEntry {
  var date = Date()
  var songs: [NextPlaySong]
  var total: Int
  var done: Set<String> = []

  var remaining: Int { max(0, total - done.count) }

  static let sample = NextPlayEntry(
    songs: [
      NextPlaySong(id: "1", title: "Song A", meta: "MASTER", level: 3),
      NextPlaySong(id: "2", title: "Song B", meta: "EXPERT", level: 2),
    ], total: 2)

  static func load() -> NextPlayEntry {
    let store = WidgetShared.defaults
    let songs = (store?.string(forKey: "next_play")?.data(using: .utf8))
      .flatMap { try? JSONDecoder().decode([NextPlaySong].self, from: $0) } ?? []
    return NextPlayEntry(
      songs: songs,
      total: store?.integer(forKey: "next_play_total") ?? 0,
      done: Set(store?.stringArray(forKey: WidgetShared.nextPlayDoneKey) ?? []))
  }
}

struct NextPlayProvider: TimelineProvider {
  func placeholder(in context: Context) -> NextPlayEntry { .sample }

  func getSnapshot(in context: Context, completion: @escaping (NextPlayEntry) -> Void) {
    let entry = NextPlayEntry.load()
    completion(context.isPreview && entry.songs.isEmpty ? .sample : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<NextPlayEntry>) -> Void) {
    completion(Timeline(entries: [.load()], policy: .never))
  }
}

/// 勾选只先记下编号，再点一次可以撤销；App 下次打开时才真正移出队列。
struct ToggleNextPlayIntent: AppIntent {
  static let title: LocalizedStringResource = "标记打完"
  static let isDiscoverable = false

  @Parameter(title: "编号")
  var songId: String

  init() {}

  init(songId: String) {
    self.songId = songId
  }

  func perform() async throws -> some IntentResult {
    if let store = WidgetShared.defaults {
      var done = store.stringArray(forKey: WidgetShared.nextPlayDoneKey) ?? []
      if let index = done.firstIndex(of: songId) {
        done.remove(at: index)
      } else {
        done.append(songId)
      }
      store.set(done, forKey: WidgetShared.nextPlayDoneKey)
    }
    return .result()
  }
}

struct NextPlayWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShared.Kind.nextPlay, provider: NextPlayProvider()) {
      NextPlayWidgetView(entry: $0)
        .widgetSurface()
        .widgetURL(WidgetShared.featureURL("下次想玩"))
    }
    .configurationDisplayName("下次想玩")
    .description("查看想玩的歌，打完直接勾掉")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

struct NextPlayWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: NextPlayEntry

  var body: some View {
    let title = WidgetL10n.text("下次想玩")
    if entry.songs.isEmpty {
      WidgetEmptyState(
        icon: "music.note.list", title: title,
        text: WidgetL10n.text("还没有想玩的歌，去 App 里加几首"))
    } else {
      VStack(alignment: .leading, spacing: 8) {
        WidgetHeader(
          icon: "music.note.list", title: title,
          note: WidgetL10n.format("还有 %@ 首", "\(entry.remaining)"))
        WidgetRows(items: entry.songs, limit: family == .systemLarge ? 7 : 2) {
          NextPlayRow(song: $0, done: entry.done.contains($0.id))
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
  }
}

private struct NextPlayRow: View {
  let song: NextPlaySong
  let done: Bool

  var body: some View {
    WidgetSongRow(title: song.title, meta: song.meta, level: song.level, done: done) {
      // iOS 16 的小组件不支持按钮，点整块进 App
      if #available(iOS 17.0, *) {
        Button(intent: ToggleNextPlayIntent(songId: song.id)) {
          Image(systemName: done ? "checkmark.circle.fill" : "circle")
            .font(.system(size: 24))
            .foregroundStyle(WidgetPalette.primary)
            .frame(width: 36, height: 36)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(
          "\(WidgetL10n.text(done ? "撤销打完" : "标记打完")) \(song.title)")
      }
    }
  }
}
