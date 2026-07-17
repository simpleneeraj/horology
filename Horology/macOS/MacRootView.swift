import SwiftUI
import DesignSystem

/// The Mac main window: standard sidebar navigation (HIG pattern — no
/// custom nav experiments), every destination reusing the exact screens
/// the iPhone shows.
struct MacRootView: View {

    enum Section: String, CaseIterable, Identifiable {
        case clocks, alarms, focus, timers, stopwatch, today, settings
        var id: String { rawValue }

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

    @State private var selection: Section? = .clocks

    var body: some View {
        NavigationSplitView {
            List(Section.allCases, selection: $selection) { section in
                Label(section.title, systemImage: section.symbol)
                    .tag(section)
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 200)
        } detail: {
            switch selection ?? .clocks {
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
}
