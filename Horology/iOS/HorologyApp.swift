import SwiftUI
import SwiftData
import DesignSystem

/// The iPhone entry point for Horology.
///
/// Each app target has exactly one `@main` type. This one compiles only into
/// the iOS app; `HorologyMacApp.swift` is its macOS twin. Everything they
/// show comes from the `Horology/Shared` folder, which both targets compile.
@main
struct HorologyApp: App {
    /// The app-wide database. Created once, injected into the environment
    /// so every view can `@Query` and insert models.
    private let container = ModelContainerFactory.makeShared()
    /// The app-wide Pro entitlement state (StoreKit arrives in CP11).
    @State private var pro = ProStore()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(pro)
        }
        .modelContainer(container)
    }
}

/// The iPhone's top-level navigation: one tab per pillar of the app.
/// Focus / Today / More fill in over the next checkpoints.
struct RootTabView: View {
    var body: some View {
        TabView {
            Tab("Clocks", systemImage: "globe") {
                NavigationStack { WorldClockScreen() }
            }
            Tab("Focus", systemImage: "timer") {
                NavigationStack { DesignGalleryView() } // placeholder until CP8
            }
            Tab("Today", systemImage: "chart.bar.doc.horizontal") {
                NavigationStack { EmptyView() } // Day Ring arrives in Phase 3
            }
        }
    }
}
