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
    private let container: ModelContainer
    @State private var pro = ProStore()
    @State private var focus: FocusStore

    init() {
        let container = ModelContainerFactory.makeShared()
        self.container = container
        self._focus = State(initialValue: FocusStore(modelContext: container.mainContext))
    }

    @AppStorage("appTheme") private var appTheme = HTheme.system.rawValue

    var body: some Scene {
        WindowGroup {
            NavigationStack {
                WorldClockScreen()
            }
            .onboardingGate()
            .environment(pro)
            .environment(focus)
            .hTheme(HTheme(rawValue: appTheme) ?? .system)
            .preferredColorScheme(appTheme == HTheme.midnight.rawValue ? .dark : nil)
        }
        .modelContainer(container)
    }
}
