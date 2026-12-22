import ActivityKit
import SwiftUI
import WidgetKit

/// 多端同步的锁屏横幅和灵动岛。
struct SyncLiveActivity: Widget {
  private static let accent = Color(red: 0.5, green: 0.84, blue: 0.84)

  var body: some WidgetConfiguration {
    ActivityConfiguration(for: SyncActivityAttributes.self) { context in
      VStack(alignment: .leading, spacing: 10) {
        HStack {
          Label(title(context.state, stale: context.isStale), systemImage: icon(context.state))
            .font(.system(size: 15, weight: .semibold))
          Spacer()
          count(context.state).font(.outfit(15))
        }
        bar(context.state)
        targets(context.state)
      }
      .padding(16)
      .foregroundStyle(.white)
      .activityBackgroundTint(Color(red: 0.11, green: 0.15, blue: 0.15))
      .activitySystemActionForegroundColor(.white)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Image(systemName: icon(context.state)).foregroundStyle(Self.accent)
        }
        DynamicIslandExpandedRegion(.trailing) {
          count(context.state).font(.outfit(15))
        }
        DynamicIslandExpandedRegion(.center) {
          Text(title(context.state, stale: context.isStale))
            .font(.system(size: 15, weight: .semibold))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        DynamicIslandExpandedRegion(.bottom) {
          VStack(spacing: 8) {
            bar(context.state)
            targets(context.state)
          }
        }
      } compactLeading: {
        Image(systemName: icon(context.state)).foregroundStyle(Self.accent)
      } compactTrailing: {
        count(context.state).font(.outfit(14)).foregroundStyle(Self.accent)
      } minimal: {
        Image(systemName: icon(context.state)).foregroundStyle(Self.accent)
      }
      .keylineTint(Self.accent)
    }
  }

  private func title(_ state: SyncActivityAttributes.ContentState, stale: Bool) -> String {
    if state.finished {
      return state.failed == 0
        ? WidgetL10n.text("成绩同步完成")
        : WidgetL10n.format("%@ 个目标同步失败", "\(state.failed)")
    }
    // App 在后台被系统挂起后进度不会再变，这时不能继续说「正在同步」
    return WidgetL10n.text(stale ? "打开 App 查看同步进度" : "正在同步成绩")
  }

  private func icon(_ state: SyncActivityAttributes.ContentState) -> String {
    if !state.finished { return "arrow.triangle.2.circlepath" }
    return state.failed == 0 ? "checkmark.circle.fill" : "exclamationmark.triangle.fill"
  }

  private func count(_ state: SyncActivityAttributes.ContentState) -> Text {
    Text("\(state.completed)/\(state.targets.count)")
  }

  private func bar(_ state: SyncActivityAttributes.ContentState) -> some View {
    ProgressView(value: Double(state.completed), total: Double(max(1, state.targets.count)))
      .tint(Self.accent)
  }

  private func targets(_ state: SyncActivityAttributes.ContentState) -> some View {
    HStack(spacing: 12) {
      ForEach(state.targets, id: \.name) { target in
        HStack(spacing: 4) {
          Image(systemName: symbol(target.state))
          Text(target.name)
        }
        .foregroundStyle(target.state == "waiting" ? .white.opacity(0.6) : .white)
      }
      Spacer(minLength: 0)
    }
    .font(.system(size: 12, weight: .medium))
    .lineLimit(1)
    .minimumScaleFactor(0.7)
  }

  private func symbol(_ state: String) -> String {
    switch state {
    case "done": return "checkmark"
    case "failed": return "xmark"
    case "running": return "arrow.triangle.2.circlepath"
    default: return "circle.dotted"
    }
  }
}
