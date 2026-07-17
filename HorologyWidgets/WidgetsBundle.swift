import WidgetKit
import SwiftUI

/// Every widget Horology offers. Each widget lives in its own file;
/// this bundle just lists them.
@main
struct HorologyWidgetsBundle: WidgetBundle {
    var body: some Widget {
        StreakWidget()
        FocusWidget()
        WorldClockWidget()
        FocusLiveActivity()
    }
}
