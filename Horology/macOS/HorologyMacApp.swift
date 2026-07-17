import SwiftUI
import SwiftData
import DesignSystem

/// The macOS entry point for Horology.
///
/// `@main` tells Swift "start the program here". SwiftUI then reads the
/// `body` property to discover the app's *scenes*. The `MenuBarExtra`
/// scene — the clock living in the Mac menu bar with one-tap focus
/// controls — arrives in Checkpoint 14.
@main
struct HorologyMacApp: App {
    private let container = ModelContainerFactory.makeShared()
    @State private var pro = ProStore()

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WorldClockScreen()
            }
            .environment(pro)
        }
        .modelContainer(container)
    }
}
