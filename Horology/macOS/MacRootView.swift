import SwiftUI
import DesignSystem

/// The Mac main window: a top navigation bar (no sidebar). The five time
/// tools live in a centered segmented control — mirroring Apple's own Clock
/// app — while Today and Settings sit as icon buttons on the trailing edge.
/// Every destination reuses the exact screens the iPhone shows.
struct MacRootView: View {

    enum Section: String, CaseIterable, Identifiable {
        case clocks, alarms, focus, timers, stopwatch, today, settings
        var id: String { rawValue }

        /// The five primary tools shown in the top segmented control.
        static let primary: [Section] = [.clocks, .alarms, .focus, .timers, .stopwatch]

        var title: LocalizedStringKey {
            switch self {
            case .clocks: "Clocks"
            case .alarms: "Alarms"
            case .focus: "Focus"
            case .timers: "Timers"
            case .stopwatch: "Stopwatch"
            case .today: "Today"
            case .settings: "Settings"
            }
        }

        var symbol: String {
            switch self {
            case .clocks: "globe"
            case .alarms: "alarm"
            case .focus: "timer"
            case .timers: "gauge.with.needle"
            case .stopwatch: "stopwatch"
            case .today: "flame"
            case .settings: "gearshape"
            }
        }
    }

    @Environment(\.hPalette) private var palette
    @State private var selection: Section = .clocks

    var body: some View {
        NavigationStack {
            destination
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(palette.surfacePrimary)
                // The centered segmented control is the screen's identity — the
                // window title would just repeat it on the left.
                .toolbar(removing: .title)
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        sectionPicker
                    }
                    ToolbarItemGroup(placement: .primaryAction) {
                        Button(Section.today.title, systemImage: Section.today.symbol) {
                            selection = .today
                        }
                        .help("Today")

                        Button(Section.settings.title, systemImage: Section.settings.symbol) {
                            selection = .settings
                        }
                        .help("Settings")
                    }
                }
        }
        .frame(minWidth: 760, minHeight: 520)
    }

    /// The centered segmented control. `.today` / `.settings` simply aren't
    /// tags here, so selecting them leaves the control unhighlighted — exactly
    /// the behavior we want for the two "utility" destinations.
    private var sectionPicker: some View {
        Picker("Section", selection: $selection) {
            ForEach(Section.primary) { section in
                Text(section.title).tag(section)
            }
        }
        .pickerStyle(.segmented)
        .frame(minWidth: 420)
    }

    @ViewBuilder
    private var destination: some View {
        switch selection {
        case .clocks: WorldClockScreen()
        case .alarms: AlarmsScreen()
        case .focus: FocusScreen()
        case .timers: TimersScreen()
        case .stopwatch: StopwatchScreen()
        case .today: StreaksScreen()
        case .settings: SettingsScreen()
        }
    }
}
