import SwiftUI
import DesignSystem
import FocusKit

/// The Focus tab: classic pomodoro with the big ring.
struct FocusScreen: View {
    @Environment(\.hPalette) private var palette
    @Environment(FocusStore.self) private var store
    @Environment(\.scenePhase) private var scenePhase

    /// Selected quick-start length for single blocks (menu-bar parity).
    @State private var quickMinutes = 25

    var body: some View {
        // 1-second cadence only matters while a session runs; idle screens
        // wake once a minute purely to keep the date fresh.
        TimelineView(.periodic(from: .now, by: store.snapshot().isActive ? 1 : 60)) { context in
            let snap = store.snapshot(at: context.date)
            VStack(spacing: Spacing.xxl) {
                if snap.isActive {
                    activeSession(snap, now: context.date)
                } else {
                    idleState
                }
            }
            .frame(maxWidth: 480)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(Spacing.lg)
            .onChange(of: context.date) { _, newNow in
                // Heal missed boundaries (device slept, app suspended…).
                store.tick(now: newNow)
            }
        }
        .background(palette.surfacePrimary)
        .navigationTitle(Text("Focus"))
        // The success haptic when a full session completes (iOS; quietly
        // ignored on macOS).
        .sensoryFeedback(.success, trigger: store.finishCount)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { store.tick() }
        }
    }

    // MARK: Idle

    private var idleState: some View {
        VStack(spacing: Spacing.xxl) {
            Spacer()
            HRing(progress: 0) {
                VStack(spacing: Spacing.xs) {
                    Text("\(quickMinutes):00")
                        .font(TypeScale.timerDisplay)
                        .foregroundStyle(palette.textPrimary)
                    Text("Ready when you are")
                        .font(TypeScale.subheadline)
                        .foregroundStyle(palette.textSecondary)
                }
            }
            .frame(maxWidth: 280, maxHeight: 280)

            // Quick-start lengths. 25 uses the full classic cycle with
            // breaks; other lengths run one clean block.
            HStack(spacing: Spacing.sm) {
                ForEach([15, 25, 45, 60], id: \.self) { minutes in
                    HTag("\(minutes)m", isSelected: quickMinutes == minutes) {
                        quickMinutes = minutes
                    }
                }
            }

            VStack(spacing: Spacing.sm) {
                HButton("Start Focus", systemImage: "play.fill") {
                    store.start(configuration)
                }
                if quickMinutes == 25 {
                    Text("Classic pomodoro · 4 × 25 min with breaks")
                        .font(TypeScale.caption)
                        .foregroundStyle(palette.textTertiary)
                }
            }
            Spacer()
        }
    }

    private var configuration: FocusConfiguration {
        quickMinutes == 25 ? .classicPomodoro() : .single(minutes: quickMinutes)
    }

    // MARK: Active

    private func activeSession(_ snap: SessionEngine.Snapshot, now: Date) -> some View {
        VStack(spacing: Spacing.xxl) {
            Spacer()
            HRing(
                progress: snap.progress,
                tint: snap.segmentKind == .work ? palette.focusGreen : palette.meetingBlue
            ) {
                VStack(spacing: Spacing.xs) {
                    Text(remainingText(snap.remaining))
                        .font(TypeScale.timerDisplay)
                        .foregroundStyle(palette.textPrimary)
                    Text(phaseName(snap.segmentKind))
                        .font(TypeScale.subheadline)
                        .foregroundStyle(palette.textSecondary)
                }
            }
            .frame(maxWidth: 280, maxHeight: 280)

            sessionCounter(snap)

            VStack(spacing: Spacing.sm) {
                if snap.isPaused {
                    HButton("Resume", systemImage: "play.fill") { store.resume() }
                } else {
                    HButton("Pause", systemImage: "pause.fill", kind: .secondary) { store.pause() }
                }
                HStack(spacing: Spacing.md) {
                    HButton("Skip", kind: .secondary) { store.skip() }
                    HButton("Stop", kind: .destructive) { store.stop() }
                }
            }
            Spacer()
        }
    }

    /// The four dots showing pomodoro round progress.
    private func sessionCounter(_ snap: SessionEngine.Snapshot) -> some View {
        HStack(spacing: Spacing.sm) {
            ForEach(0..<4, id: \.self) { index in
                Circle()
                    .fill(index < snap.completedWorkSegments ? palette.focusGreen : palette.surfaceTertiary)
                    .frame(width: Spacing.sm, height: Spacing.sm)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(snap.completedWorkSegments) of 4 focus blocks complete")
    }

    private func remainingText(_ remaining: TimeInterval) -> String {
        // Duration.formatted gives locale-correct "24:59" style output.
        Duration.seconds(max(remaining, 0)).formatted(.time(pattern: .minuteSecond))
    }

    private func phaseName(_ kind: FocusConfiguration.SegmentKind?) -> LocalizedStringKey {
        switch kind {
        case .work, .none: "Focus"
        case .shortBreak: "Break"
        case .longBreak: "Long break"
        }
    }
}
