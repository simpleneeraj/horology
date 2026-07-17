import SwiftUI

/// The iPhone entry point for Horology.
///
/// Each app target has exactly one `@main` type. This one compiles only into
/// the iOS app; `HorologyMacApp.swift` is its macOS twin. Everything they
/// show comes from the `Horology/Shared` folder, which both targets compile.
/// In a later checkpoint this becomes the real `TabView` (Clocks · Focus ·
/// Today · More).
@main
struct HorologyApp: App {
    var body: some Scene {
        WindowGroup {
            PlaceholderHomeView()
        }
    }
}
