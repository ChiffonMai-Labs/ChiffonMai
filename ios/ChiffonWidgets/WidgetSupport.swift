import SwiftUI
import UIKit
import WidgetKit

/// 文案跟随 App 内选的语言，而不只是系统语言（规则同安卓的 NativeL10n）。
enum WidgetL10n {
  static func text(_ key: String) -> String {
    bundle.localizedString(forKey: key, value: key, table: nil)
  }

  static func format(_ key: String, _ args: CVarArg...) -> String {
    String(format: text(key), arguments: args)
  }

  static var isChinese: Bool { tag.hasPrefix("zh") }

  static var locale: Locale { Locale(identifier: tag) }

  private static var bundle: Bundle {
    guard let path = Bundle.main.path(forResource: tag, ofType: "lproj"),
          let bundle = Bundle(path: path) else { return .main }
    return bundle
  }

  static var tag: String {
    switch WidgetShared.defaults?.string(forKey: "language") {
    case "simplifiedChinese": return "zh-Hans"
    case "traditionalChinese": return "zh-Hant"
    case "english": return "en"
    case "japanese": return "ja"
    default: break
    }
    for language in Locale.preferredLanguages {
      if language.hasPrefix("zh") {
        let hant = language.contains("Hant")
          || (!language.contains("Hans")
            && ["TW", "HK", "MO"].contains { language.hasSuffix($0) })
        return hant ? "zh-Hant" : "zh-Hans"
      }
      if language.hasPrefix("en") { return "en" }
      if language.hasPrefix("ja") { return "ja" }
    }
    return "zh-Hans"
  }
}

/// 色值与安卓小组件的 home_widget_colors.xml 一致。
enum WidgetPalette {
  static let background = dynamic(0xFFFFFF, 0x1C2726)
  static let ink = dynamic(0x16302F, 0xE6EEEE)
  static let muted = dynamic(0x4F6463, 0xA9BAB9)
  static let primary = dynamic(0x006A6A, 0x7FD6D6)
  static let line = dynamic(0xDCE5E4, 0x334341)
  static let ok = dynamic(0x1F7A45, 0x7BD69B)
  static let warn = dynamic(0xB45F06, 0xF5B35C)
  static let off = dynamic(0x8A9493, 0x7F8E8D)

  static func tone(_ tone: String?) -> Color {
    switch tone {
    case "ok": return ok
    case "warn": return warn
    default: return off
    }
  }

  /// 难度色，与 AppColors.difficultyForeground 一致；没选难度时用主色。
  static func difficulty(_ index: Int?) -> Color {
    switch index {
    case 0: return dynamic(0x4CAF50, 0x4CAF50)
    case 1: return dynamic(0xFF9800, 0xFF9800)
    case 2: return dynamic(0xE91E63, 0xE91E63)
    case 3: return dynamic(0x9966CC, 0x9966CC)
    case 4: return dynamic(0x9C27B0, 0xC77BD6)
    default: return primary
    }
  }

  /// 功能入口的底色和图标色，算法和色值与 AppColors.featureTint 一致。
  static func feature(_ title: String) -> (background: Color, foreground: Color) {
    switch title.utf16.reduce(0, { $0 + Int($1) }) % 4 {
    case 0: return (dynamic(0xD5ECEB, 0x1E3A39), dynamic(0x00504F, 0xA5DAD8))
    case 1: return (dynamic(0xE4E0F5, 0x2E2A4A), dynamic(0x4A3F86, 0xC9C2F2))
    case 2: return (dynamic(0xF6E3D3, 0x43301E), dynamic(0x7A3F0B, 0xF2C9A2))
    default: return (dynamic(0xF7DCE5, 0x44222F), dynamic(0x8A1F48, 0xF5B5CB))
    }
  }

  private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
    Color(UIColor { $0.userInterfaceStyle == .dark ? rgb(dark) : rgb(light) })
  }

  private static func rgb(_ value: UInt32) -> UIColor {
    UIColor(
      red: CGFloat((value >> 16) & 0xFF) / 255,
      green: CGFloat((value >> 8) & 0xFF) / 255,
      blue: CGFloat(value & 0xFF) / 255,
      alpha: 1)
  }
}

extension Font {
  /// 数字用随包的 Outfit，中文由系统字体补上。
  static func outfit(_ size: CGFloat, bold: Bool = false) -> Font {
    .custom(bold ? "Outfit-Bold" : "Outfit-Medium", fixedSize: size).monospacedDigit()
  }
}

extension View {
  /// iOS 17 起背景要交给系统，内边距也由系统给；iOS 16 自己铺。
  @ViewBuilder
  func widgetSurface(_ color: Color = WidgetPalette.background) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(color, for: .widget)
    } else {
      padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(color)
    }
  }

  /// 锁屏样式没有底色，但 iOS 17 仍要求声明容器背景。
  @ViewBuilder
  func accessorySurface() -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(for: .widget) { Color.clear }
    } else {
      self
    }
  }
}

struct WidgetTitle: View {
  let icon: String
  let text: String

  var body: some View {
    HStack(spacing: 5) {
      Image(systemName: icon)
      Text(text)
    }
    .font(.system(size: 12, weight: .medium))
    .foregroundStyle(WidgetPalette.muted)
    .lineLimit(1)
    .minimumScaleFactor(0.8)
  }
}

/// 标题栏：左边名称，右边一句补充。
struct WidgetHeader: View {
  let icon: String
  let title: String
  var note: String?

  var body: some View {
    HStack(spacing: 8) {
      WidgetTitle(icon: icon, text: title)
      Spacer(minLength: 0)
      if let note {
        Text(note)
          .font(.outfit(12))
          .foregroundStyle(WidgetPalette.muted)
          .lineLimit(1)
          .minimumScaleFactor(0.8)
      }
    }
  }
}

struct WidgetEmptyState: View {
  let icon: String
  let title: String
  let text: String

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      WidgetTitle(icon: icon, text: title)
      Text(text)
        .font(.system(size: 14))
        .foregroundStyle(WidgetPalette.muted)
        .multilineTextAlignment(.center)
        .minimumScaleFactor(0.8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
  }
}

/// 最多显示 [limit] 行；小屏机型放不下时少显示一两行，不挤出边距。
struct WidgetRows<Item: Identifiable, Row: View>: View {
  let items: [Item]
  let limit: Int
  @ViewBuilder let row: (Item) -> Row

  var body: some View {
    ViewThatFits(in: .vertical) {
      rows(limit)
      rows(limit - 1)
      rows(max(1, limit - 2))
    }
  }

  private func rows(_ count: Int) -> some View {
    VStack(spacing: 8) {
      ForEach(items.prefix(count)) { row($0) }
    }
  }
}

/// 歌曲行：难度色条、歌名、说明，右侧内容由调用方给。
struct WidgetSongRow<Trailing: View>: View {
  let title: String
  let meta: String
  let level: Int?
  var done = false
  @ViewBuilder let trailing: () -> Trailing

  var body: some View {
    HStack(spacing: 10) {
      RoundedRectangle(cornerRadius: 2)
        .fill(WidgetPalette.difficulty(level))
        .frame(width: 4, height: 32)
      VStack(alignment: .leading, spacing: 1) {
        Text(title)
          .font(.system(size: 15, weight: .semibold))
          .foregroundStyle(WidgetPalette.ink)
          .strikethrough(done)
        if !meta.isEmpty {
          Text(meta).font(.outfit(12)).foregroundStyle(WidgetPalette.muted)
        }
      }
      .lineLimit(1)
      .minimumScaleFactor(0.75)
      .opacity(done ? 0.5 : 1)
      Spacer(minLength: 0)
      trailing()
    }
    .frame(height: 36)
  }
}
