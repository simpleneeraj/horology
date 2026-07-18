import SwiftUI
import DesignSystem
import FocusKit

/// The stopwatch, with laps. On the Mac: Space = start/stop, L = lap
/// (the spec's keyboard shortcuts).
struct StopwatchScreen: View {
    @Environment(\.hPalette) private var palette

    /// Persisted as JSON so a running stopwatch survives relaunch —
    /// wall-clock anchoring makes the restored value still correct.
    @AppStorage("stopwatchState") private var savedState = Data()
    @State private var watch = Stopwatch()

    var body: some View {
        TimelineView(.animation(minimumInterval: 0.05, paused: !watch.isRunning)) { context in
            VStack(spacing: Spacing.xxl) {
                Spacer()
                Text(display(watch.elapsed(at: context.date)))
                    .font(TypeScale.timerDisplay)
                    .foregroundStyle(palette.textPrimary)
                    .accessibilityLabel(Text("Elapsed time"))

                HStack(spacing: Spacing.md) {
                    if watch.isRunning {
                        HButton("Lap", kind: .secondary) { mutate { $0.lap(at: .now) } }
                            .keyboardShortcut("l", modifiers: [])
                        HButton("Stop", kind: .destructive) { mutate { $0.pause(at: .now) } }
                            .keyboardShortcut(.space, modifiers: [])
                    } else {
                        if watch.elapsed(at: context.date) > 0 {
                            HButton("Reset", kind: .secondary) { mutate { $0.reset() } }
                        }
                        HButton("Start", systemImage: "play.fill") {
                            mutate { $0.startOrResume(at: .now) }
                        }
                        .keyboardShortcut(.space, modifiers: [])
                    }
                }

                lapList
                Spacer()
            }
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity)
            .padding(Spacing.lg)
        }
        .background(palette.surfacePrimary)
        .navigationTitle(Text("Stopwatch"))
        .onAppear(perform: restore)
    }

    @ViewBuilder
    private var lapList: some View {
        if !watch.laps.isEmpty {
            ScrollView {
                VStack(spacing: Spacing.xs) {
                    // Newest lap on top, numbered from 1.
                    ForEach(Array(watch.lapSplits.enumerated().reversed()), id: \.offset) { index, split in
                        HStack {
                            Text("Lap \(index + 1)")
                                .font(TypeScale.subheadline)
                                .foregroundStyle(palette.textSecondary)
                            Spacer()
                            Text(display(split))
                                .font(TypeScale.mono)
                                .foregroundStyle(palette.textPrimary)
                        }
                        .padding(.horizontal, Spacing.lg)
                        .frame(minHeight: Spacing.xl3)
                    }
                }
            }
            .frame(maxHeight: 260)
        }
    }

    /// "01:23.45" — minutes:seconds.centiseconds.
    private func display(_ elapsed: TimeInterval) -> String {
        let totalCentis = Int(elapsed * 100)
        let minutes = totalCentis / 6000
        let seconds = (totalCentis / 100) % 60
        let centis = totalCentis % 100
        return String(format: "%02d:%02d.%02d", minutes, seconds, centis)
    }

    // MARK: Persistence

    private func mutate(_ change: (inout Stopwatch) -> Void) {
        change(&watch)
        savedState = (try? JSONEncoder().encode(watch)) ?? Data()
    }

    private func restore() {
        if let restored = try? JSONDecoder().decode(Stopwatch.self, from: savedState) {
            watch = restored
        }
    }
}
