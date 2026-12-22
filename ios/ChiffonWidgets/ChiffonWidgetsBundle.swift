import SwiftUI
import WidgetKit

@main
struct ChiffonWidgetsBundle: WidgetBundle {
  var body: some Widget {
    RatingWidget()
    ServerWidget()
    NextPlayWidget()
    FavoritesWidget()
    ImprovementsWidget()
    SyncLiveActivity()
  }
}
