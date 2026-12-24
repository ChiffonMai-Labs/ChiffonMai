import SwiftUI
import WidgetKit

struct FavoriteFeature: Codable, Identifiable {
  /// FeatureRegistry 里的中文标题，也是跳转标识。
  var key: String
  var label: String

  var id: String { key }
}

struct FavoritesEntry: TimelineEntry {
  var date = Date()
  var items: [FavoriteFeature]

  /// 只用于小组件库预览。
  static let sample = FavoritesEntry(items: [
    "Best50", "成绩查询", "乐曲查询", "下次想玩", "每日推荐", "随身听", "曲绘识别", "全国音游地图",
  ].map { FavoriteFeature(key: $0, label: $0) })

  static func load() -> FavoritesEntry {
    let items = (WidgetShared.defaults?.string(forKey: "favorites")?.data(using: .utf8))
      .flatMap { try? JSONDecoder().decode([FavoriteFeature].self, from: $0) } ?? []
    // 过滤升级前共享容器中保留的旧入口。
    return FavoritesEntry(items: Array(items.filter { $0.key != "支持开发者" }.prefix(8)))
  }
}

struct FavoritesProvider: TimelineProvider {
  func placeholder(in context: Context) -> FavoritesEntry { .sample }

  func getSnapshot(in context: Context, completion: @escaping (FavoritesEntry) -> Void) {
    let entry = FavoritesEntry.load()
    completion(context.isPreview && entry.items.isEmpty ? .sample : entry)
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<FavoritesEntry>) -> Void) {
    completion(Timeline(entries: [.load()], policy: .never))
  }
}

struct FavoritesWidget: Widget {
  var body: some WidgetConfiguration {
    StaticConfiguration(kind: WidgetShared.Kind.favorites, provider: FavoritesProvider()) {
      FavoritesWidgetView(entry: $0).widgetSurface()
    }
    .configurationDisplayName("常用功能")
    .description("一点直达在 App 首页收藏的功能")
    .supportedFamilies([.systemMedium])
  }
}

struct FavoritesWidgetView: View {
  let entry: FavoritesEntry

  private var rows: [[FavoriteFeature]] {
    stride(from: 0, to: entry.items.count, by: 4).map {
      Array(entry.items[$0..<min($0 + 4, entry.items.count)])
    }
  }

  var body: some View {
    if entry.items.isEmpty {
      WidgetEmptyState(
        icon: "star", title: WidgetL10n.text("常用功能"),
        text: WidgetL10n.text("在 App 里点星标收藏功能，就会显示在这里"))
    } else {
      VStack(spacing: 8) {
        ForEach(rows.indices, id: \.self) { index in
          HStack(alignment: .top, spacing: 6) {
            ForEach(rows[index]) { FavoriteTile(item: $0) }
            // 不满一行时补空位，图标保持和上一行对齐
            ForEach(rows[index].count..<4, id: \.self) { _ in
              Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
            }
          }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
  }
}

private struct FavoriteTile: View {
  @Environment(\.widgetRenderingMode) private var renderingMode
  let item: FavoriteFeature

  var body: some View {
    if let url = WidgetShared.featureURL(item.key) {
      Link(destination: url) { content }
    } else {
      content
    }
  }

  private var content: some View {
    let tint = WidgetPalette.feature(item.key)
    return VStack(spacing: 3) {
      Image(systemName: FeatureSymbol.name(for: item.key))
        .font(.system(size: 16, weight: .medium))
        .foregroundStyle(tint.foreground)
        .frame(width: 34, height: 34)
        .background(
          // 着色模式只看透明度，底色要调淡，否则图标会和底块糊在一起
          tint.background.opacity(renderingMode == .fullColor ? 1 : 0.2),
          in: RoundedRectangle(cornerRadius: 11, style: .continuous))
      Text(item.label)
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(WidgetPalette.ink)
        .lineLimit(1)
        .minimumScaleFactor(0.55)
        .frame(height: 14)
    }
    .frame(maxWidth: .infinity)
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(item.label)
  }
}

/// 功能标题到系统图标的对应，含义与 FeatureRegistry 里的 Material 图标一致。
/// 只能用 iOS 16 就有的符号。
private enum FeatureSymbol {
  static func name(for title: String) -> String { symbols[title] ?? "square.grid.2x2" }

  private static let symbols: [String: String] = [
    "乐曲查询": "music.note",
    "自定义标签": "tag",
    "非国服乐曲查询": "globe",
    "国服更新对照": "flag",
    "更新日历": "calendar",
    "版本对照": "arrow.left.arrow.right",
    "定数分布": "chart.bar",
    "曲绘识别": "photo",
    "结算画面识别": "doc.viewfinder",
    "收藏品查询": "books.vertical",
    "副屏搭配预览": "display",
    "主屏开场预览": "opticaldisc",
    "成绩查询": "list.bullet.rectangle",
    "个性化成绩查询": "checklist",
    "成绩提升历史": "chart.line.uptrend.xyaxis",
    "Rating 历史": "waveform.path.ecg",
    "成绩分析": "chart.pie",
    "好友对比": "person.2",
    "Best50": "chart.bar.fill",
    "拟合 Best50": "chart.bar.xaxis",
    "个性化 Best50": "person.crop.rectangle",
    "个性化拟合 Best50": "person.text.rectangle",
    "理想 Best50": "wand.and.stars",
    "自定义 Best50": "square.and.pencil",
    "Rating 排行榜": "list.number",
    "拟合总Rating排行榜": "chart.xyaxis.line",
    "平均达成率排行榜": "percent",
    "平均DX分数达成率排行榜": "rosette",
    "特殊排行榜": "crown",
    "牌子进度": "checkmark.seal",
    "收藏品进度": "checklist",
    "段位表": "arrow.up.circle",
    "KALEIDXSCOPE": "door.left.hand.closed",
    "单曲 Rating 计算": "function",
    "达成率计算": "percent",
    "达成率反推": "arrow.counterclockwise",
    "每日推荐": "sun.max",
    "随机乐曲": "shuffle",
    "出勤转盘": "dice",
    "吃分推荐": "bolt",
    "基于标签推荐": "tag.fill",
    "基于目标 Rating 推荐": "target",
    "基于定数区间推荐": "slider.horizontal.3",
    "收藏夹": "heart",
    "下次想玩": "music.note.list",
    "全国音游地图": "map",
    "全球音游街机地图": "globe.asia.australia",
    "单人猜歌游戏设置": "slider.horizontal.3",
    "无提示猜歌": "gamecontroller",
    "根据别名猜歌": "text.bubble",
    "舞萌开字母": "textformat.abc",
    "离线挑战": "questionmark.circle",
    "根据部分曲绘猜歌": "crop",
    "根据模糊曲绘猜歌": "drop",
    "像素曲绘猜歌": "square.grid.3x3",
    "曲绘快闪猜歌": "bolt.circle",
    "曲绘拼图猜歌": "puzzlepiece",
    "根据歌曲片段猜歌": "waveform",
    "倒放音频猜歌": "backward",
    "变速变调猜歌": "speedometer",
    "谱面片段猜歌": "waveform.circle",
    "多人猜歌游戏": "person.3",
    "随身听": "headphones",
    "自定义谱面播放": "play",
    "账号注册引导": "person.badge.plus",
    "切换账号": "person.crop.circle",
    "绑定与授权管理": "person.badge.key",
    "删除账号": "trash",
    "同步成绩到水鱼": "arrow.triangle.2.circlepath",
    "同步成绩到落雪": "snowflake",
    "同步成绩到 AWMC NET": "icloud.and.arrow.up",
    "同步成绩到多端": "laptopcomputer.and.iphone",
    "自动同步": "clock.arrow.2.circlepath",
    "拉取成绩并更新数据": "arrow.clockwise",
    "刷新机台游玩次数": "number",
    "同步机台装扮": "tshirt",
    "官方赛事与活动": "trophy",
    "跨分类资源搜索": "magnifyingglass",
    "AWMC 网关状态": "waveform.path.ecg.rectangle",
    "社团与 Festa": "person.3.fill",
    "机台足迹与道具": "shoeprints.fill",
    "系统设置": "gearshape",
    "数据备份": "externaldrive",
    "缓存管理": "internaldrive",
    "加载语录管理": "quote.bubble",
    "服务器状态": "server.rack",
    "打印日志": "doc.text",
    "最近评论": "bubble.left",
    "最近评分": "star",
    "检查更新": "arrow.down.circle",
    "公告中心": "megaphone",
    "关于 APP": "info.circle",
    "访问官方网站": "safari",
    "查看友情链接": "link",
    "问题反馈": "exclamationmark.bubble",
    "加入 QQ 群": "person.2.circle",
    "问卷调查": "list.clipboard",
  ]
}
