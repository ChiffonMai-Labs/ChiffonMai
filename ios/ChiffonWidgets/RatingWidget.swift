import SwiftUI
import WidgetKit

struct RatingEntry: TimelineEntry {
  var date = Date()
  var rating: Int?
  var delta: Int?
  var b35 = 0
  var b15 = 0
  var series: [Int] = []

  static let sample = RatingEntry(
    rating: 15628, delta: 18, b35: 11020, b15: 4608,
    series: [15480, 15502, 15502, 15560, 15584, 15610, 15628])

  static func load() -> RatingEntry {
    guard let store = WidgetShared.defaults,
          let rating = Int(store.string(forKey: "rating") ?? ""), rating > 0 else {
      return RatingEntry()
    }
    return RatingEntry(
      rating: rating,
      delta: store.object(forKey: "rating_delta") as? Int,
      b35: store.integer(forKey: "b35"),
      b15: store.integer(forKey: "b15"),
      series: (store.string(forKey: "rating_series") ?? "")
        .split(separator: ",").compactMap { Int($0) })
  }

  var ratingText: String { rating.map { "\($0)" } ?? "--" }

  var deltaText: String? {
    guard let delta, delta != 0 else { return nil }
    return delta > 0 ? "+\(delta)" : "\(delta)"
  }

  /// 下一个整百分，用来画锁屏圆环。
  var nextHundred: Int? { rating.map { ($0 / 100 + 1) * 100 } }
}

struct RatingProvider: TimelineProvider {
  func placeholder(in context: Context) -> RatingEntry { .sample }

  func getSnapshot(in context: Context, completion: @escaping (RatingEntry) -> Void) {
    let entry = RatingEntry.load()
    // 只有小组件库的预览可以用示例数据
    completion(context.isPreview && entry.rating == nil ? .sample : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<RatingEntry>) -> Void) {
    // 数据由 App 推送，推送时会主动要求刷新
    completion(Timeline(entries: [.load()], policy: .never))
  }
}

struct RatingWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShared.Kind.rating, provider: RatingProvider()) {
      RatingWidgetView(entry: $0)
    }
    .configurationDisplayName("Rating")
    .description("显示 Rating 和最近的变化")
    .supportedFamilies([
      .systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline,
    ])
  }
}

struct RatingWidgetView: View {
  @Environment(\.widgetFamily) private var family
  let entry: RatingEntry

  var body: some View {
    switch family {
    case .accessoryCircular: circular.accessorySurface()
    case .accessoryRectangular: rectangular.accessorySurface()
    case .accessoryInline:
      Text(["Rating", entry.ratingText, entry.deltaText]
        .compactMap { $0 }.joined(separator: " "))
        .accessorySurface()
    case .systemMedium: medium.widgetSurface()
    default: small.widgetSurface()
    }
  }

  private var small: some View {
    VStack(alignment: .leading, spacing: 0) {
      WidgetTitle(icon: "chart.line.uptrend.xyaxis", text: "Rating")
      Text(entry.ratingText)
        .font(.outfit(38, bold: true))
        .foregroundStyle(WidgetPalette.primary)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .widgetAccentable()
      note
        .font(.outfit(13))
        .foregroundStyle(WidgetPalette.muted)
        .lineLimit(2)
        .minimumScaleFactor(0.8)
      Spacer(minLength: 6)
      if entry.series.count > 1 {
        RatingSparkline(values: entry.series)
          .frame(maxWidth: .infinity)
          .frame(height: 34)
          .accessibilityHidden(true)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  private var medium: some View {
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .top, spacing: 16) {
        VStack(alignment: .leading, spacing: 0) {
          WidgetTitle(icon: "chart.line.uptrend.xyaxis", text: "Rating")
          Text(entry.ratingText)
            .font(.outfit(38, bold: true))
            .foregroundStyle(WidgetPalette.primary)
            .widgetAccentable()
          if entry.rating == nil || entry.deltaText != nil {
            note.font(.outfit(13)).foregroundStyle(WidgetPalette.muted)
          }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        if entry.series.count > 1 {
          RatingSparkline(values: entry.series)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .accessibilityHidden(true)
        } else {
          Spacer(minLength: 0)
        }
      }
      if entry.b35 + entry.b15 > 0 {
        Spacer(minLength: 8)
        RatingSplit(b35: entry.b35, b15: entry.b15)
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }

  private var note: Text {
    if entry.rating == nil { return Text(WidgetL10n.text("打开 App 刷新数据")) }
    if let delta = entry.deltaText { return Text(WidgetL10n.format("较上次 %@", delta)) }
    return Text("B35 \(String(entry.b35)) · B15 \(String(entry.b15))")
  }

  private var circular: some View {
    Gauge(value: Double((entry.rating ?? 0) % 100), in: 0...100) {
      Text("Rating")
    } currentValueLabel: {
      VStack(spacing: 0) {
        Text(entry.ratingText).font(.outfit(14, bold: true))
        if let next = entry.nextHundred, let rating = entry.rating {
          Text("-\(next - rating)").font(.outfit(10))
        }
      }
      .minimumScaleFactor(0.6)
    }
    .gaugeStyle(.accessoryCircularCapacity)
    .widgetAccentable()
  }

  private var rectangular: some View {
    VStack(alignment: .leading, spacing: 1) {
      Text("Rating").font(.system(size: 12, weight: .medium))
      HStack(alignment: .firstTextBaseline, spacing: 5) {
        Text(entry.ratingText).font(.outfit(24, bold: true)).widgetAccentable()
        if let delta = entry.deltaText { Text(delta).font(.outfit(14)) }
      }
      Text(entry.rating == nil
        ? WidgetL10n.text("打开 App 刷新数据")
        : "B35 \(entry.b35) · B15 \(entry.b15)")
        .font(.outfit(12))
        .foregroundStyle(.secondary)
    }
    .lineLimit(1)
    .minimumScaleFactor(0.7)
    .frame(maxWidth: .infinity, alignment: .leading)
  }
}

/// B35 / B15 占比条，下方标数值。
private struct RatingSplit: View {
  let b35: Int
  let b15: Int

  var body: some View {
    VStack(spacing: 4) {
      GeometryReader { proxy in
        let width = max(0, proxy.size.width - 3)
        HStack(spacing: 3) {
          Capsule()
            .fill(WidgetPalette.primary)
            .frame(width: width * CGFloat(b35) / CGFloat(max(1, b35 + b15)))
          Capsule().fill(WidgetPalette.primary.opacity(0.35))
        }
      }
      .frame(height: 6)
      HStack {
        Text("B35 \(String(b35))")
        Spacer(minLength: 8)
        Text("B15 \(String(b15))")
      }
      .font(.outfit(12))
      .foregroundStyle(WidgetPalette.muted)
      .lineLimit(1)
    }
    .accessibilityElement(children: .combine)
  }
}

private struct RatingSparkline: View {
  let values: [Int]

  var body: some View {
    GeometryReader { proxy in
      let points = points(in: proxy.size)
      Path { path in
        path.addLines(points)
      }
      .stroke(
        WidgetPalette.primary,
        style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
      if let last = points.last {
        Circle()
          .fill(WidgetPalette.primary)
          .frame(width: 7, height: 7)
          .position(last)
      }
    }
  }

  private func points(in size: CGSize) -> [CGPoint] {
    guard let low = values.min(), let high = values.max(), values.count > 1 else { return [] }
    let inset: CGFloat = 4
    let width = size.width - inset * 2
    let height = size.height - inset * 2
    return values.enumerated().map { index, value in
      let x = inset + width * CGFloat(index) / CGFloat(values.count - 1)
      let ratio = high == low ? 0.5 : CGFloat(value - low) / CGFloat(high - low)
      return CGPoint(x: x, y: inset + height * (1 - ratio))
    }
  }
}
