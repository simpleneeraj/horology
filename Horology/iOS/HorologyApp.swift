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
    private let container: ModelContainer
    /// The app-wide Pro entitlement state (StoreKit arrives in CP11).
    @State private var pro = ProStore()
    /// The one focus-session brain shared by every screen and widget.
    @State private var focus: FocusStore

    init() {
        let container = ModelContainerFactory.makeShared()
        self.container = container
        // `mainContext` is the UI-thread SwiftData context; the store uses
        // it to append session history rows.
        self._focus = State(initialValue: FocusStore(modelContext: container.mainContext))
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(pro)
                .environment(focus)
        }
        .modelContainer(container)
    }
}

/// The iPhone's top-level navigation: one tab per pillar of the app.
struct RootTabView: View {
    @AppStorage("appTheme") private var appTheme = HTheme.system.rawValue

    /// Midnight is a Pro *look*: dark scheme plus the warm palette swap.
    private var theme: HTheme { HTheme(rawValue: appTheme) ?? .system }

    var body: some View {
        themedTabs
            .onboardingGate()
            .hTheme(theme)
            .preferredColorScheme(theme == .midnight ? .dark : nil)
    }

    private var themedTabs: some View {
        TabView {
            Tab("Clocks", systemImage: "globe") {
                NavigationStack { WorldClockScreen() }
            }
            Tab("Alarms", systemImage: "alarm") {
                NavigationStack { AlarmsScreen() }
            }
            Tab("Focus", systemImage: "timer") {
                NavigationStack { FocusScreen() }
            }
            Tab("Timers", systemImage: "gauge.with.needle") {
                NavigationStack { TimersScreen().toolbar { stopwatchLink } }
            }
            Tab("Today", systemImage: "flame") {
                NavigationStack { StreaksScreen().toolbar { settingsLink } }
            }
        }
    }

    private var stopwatchLink: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            NavigationLink {
                StopwatchScreen()
            } label: {
                Label("Stopwatch", systemImage: "stopwatch")
            }
        }
    }

    private var settingsLink: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            NavigationLink {
                SettingsScreen()
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
        }
    }
}
