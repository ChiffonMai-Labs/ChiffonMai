import SwiftUI
import WidgetKit

struct ImprovedSong: Codable, Identifiable {
  var id: String
  var title: String
  /// 难度和当前达成率，由 App 拼好。
  var meta: String
  /// 提升量；为空表示新增的谱面。
  var gain: String?
  var level: Int?
}

struct ImprovementsEntry: TimelineEntry {
  var date = Date()
  var songs: [ImprovedSong]
  var total: Int
  /// yyyy-MM-dd
  var day: String?

  /// 只用于小组件库预览。
  static let sample = ImprovementsEntry(
    songs: [
      ImprovedSong(
        id: "1", title: "Song A", meta: "MASTER 13.7 · 100.5012%", gain: "+0.3200%", level: 3),
      ImprovedSong(id: "2", title: "Song B", meta: "EXPERT 11.2 · 99.8750%", level: 2),
    ], total: 2)

  static func load() -> ImprovementsEntry {
    let store = WidgetShared.defaults
    let songs = (store?.string(forKey: "improvements")?.data(using: .utf8))
      .flatMap { try? JSONDecoder().decode([ImprovedSong].self, from: $0) } ?? []
    return ImprovementsEntry(
      songs: songs,
      total: store?.integer(forKey: "improvement_total") ?? 0,
      day: store?.string(forKey: "improvement_day"))
  }

  /// 「12/20 · 5 首」
  var summary: String {
    let shortDay = day.map { $0.split(separator: "-").suffix(2).joined(separator: "/") }
    return [shortDay, WidgetL10n.format("%@ 首", "\(total)")]
      .compactMap { $0 }.joined(separator: " · ")
  }
}

struct ImprovementsProvider: TimelineProvider {
  func placeholder(in context: Context) -> ImprovementsEntry { .sample }

  func getSnapshot(in context: Context, completion: @escaping (ImprovementsEntry) -> Void) {
    let entry = ImprovementsEntry.load()
    completion(context.isPreview && entry.songs.isEmpty ? .sample : entry)
  }

  func getTimeline(
    in context: Context, completion: @escaping (Timeline<ImprovementsEntry>) -> Void
  ) {
    completion(Timeline(entries: [.load()], policy: .never))
  }
}

struct ImprovementsWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShared.Kind.improvements, provider: ImprovementsProvider()) {
      ImprovementsWidgetView(entry: $0)
        .widgetSurface()
        .widgetURL(WidgetShared.featureURL("成绩提升历史"))
    }
    .configurationDisplayName("最近进步")
    .description("查看最近一天提升的成绩")
    .supportedFamilies([.systemMedium, .systemLarge])
  }
}

struct ImprovementsWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: ImprovementsEntry

  var body: some View {
    let title = WidgetL10n.text("最近进步")
    if entry.songs.isEmpty {
      WidgetEmptyState(
        icon: "sparkles", title: title,
        text: WidgetL10n.text("还没有提升记录，刷新成绩后会显示在这里"))
    } else {
      VStack(alignment: .leading, spacing: 8) {
        WidgetHeader(icon: "sparkles", title: title, note: entry.summary)
        WidgetRows(items: entry.songs, limit: family == .systemLarge ? 7 : 2) { row($0) }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
  }

  private func row(_ song: ImprovedSong) -> some View {
    WidgetSongRow(title: song.title, meta: song.meta, level: song.level) {
      Text(song.gain ?? WidgetL10n.text("新增"))
        .font(.outfit(14, bold: true))
        .foregroundStyle(WidgetPalette.ok)
        .lineLimit(1)
        .fixedSize()
        .widgetAccentable()
    }
  }
}
