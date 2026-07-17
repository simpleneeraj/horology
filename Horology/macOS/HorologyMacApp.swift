import SwiftUI

/// The macOS entry point for Horology.
///
/// `@main` tells Swift "start the program here". SwiftUI then reads the
/// `body` property to discover the app's *scenes* (windows, menu bar items…).
/// In a later checkpoint this file will also declare the `MenuBarExtra` scene —
/// the clock that lives in the Mac menu bar with one-tap focus controls.
@main
struct HorologyMacApp: App {
    var body: some Scene {
        WindowGroup {
            PlaceholderHomeView()
        }
    }
}
