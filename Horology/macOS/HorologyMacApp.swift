import SwiftUI
import SwiftData
import DesignSystem

/// The macOS entry point: one main window + the menu bar clock.
///
/// Both scenes share the SAME stores, which is the magic of the one-tap
/// menu bar: a session started from the dropdown is instantly visible in
/// the window, the widgets, and (via `FocusStore` persistence) survives
/// quitting the app entirely.
@main
struct HorologyMacApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let container: ModelContainer
    @State private var pro = ProStore()
    @State private var focus: FocusStore
    @State private var meetings = MeetingStore()
    @State private var menuBarClock: MenuBarClock

    @AppStorage("appTheme") private var appTheme = HTheme.system.rawValue

    init() {
        let container = ModelContainerFactory.makeShared()
        self.container = container
        let focus = FocusStore(modelContext: container.mainContext)
        self._focus = State(initialValue: focus)
        let meetings = MeetingStore()
        self._meetings = State(initialValue: meetings)
        self._menuBarClock = State(initialValue: MenuBarClock(focus: focus, meetings: meetings))
    }

    var body: some Scene {
        Window("Horology", id: "main") {
            MacRootView()
                .onboardingGate()
                .environment(pro)
                .environment(focus)
                .environment(meetings)
                .hTheme(HTheme(rawValue: appTheme) ?? .system)
                .preferredColorScheme(appTheme == HTheme.midnight.rawValue ? .dark : nil)
                .onAppear {
                    // ⌘⇧J works system-wide once registered.
                    HotkeyCenter.shared.onJoinHotkey = { meetings.joinNextMeeting() }
                    HotkeyCenter.shared.register()
                }
        }
        .modelContainer(container)
        .defaultSize(width: 900, height: 600)
        .defaultPosition(.center)
        .windowResizability(.contentMinSize)

        MenuBarExtra {
            MenuBarDropdownView()
                .environment(pro)
                .environment(focus)
                .environment(meetings)
                .hTheme(HTheme(rawValue: appTheme) ?? .system)
                .modelContainer(container)
        } label: {
            // The label refreshes via MenuBarClock's coalesced timer:
            // 1×/min idle, 1×/sec only while a countdown is showing.
            HStack(spacing: Spacing.xs) {
                Image(systemName: menuBarClock.symbolName)
                Text(menuBarClock.text)
                    .monospacedDigit()
            }
        }
        .menuBarExtraStyle(.window)
    }
}
