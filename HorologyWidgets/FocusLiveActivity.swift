import ActivityKit
import WidgetKit
import SwiftUI
import DesignSystem

/// The focus session in the Dynamic Island and on the Lock Screen.
struct FocusLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivityAttributes.self) { context in
            // Lock Screen banner.
            LockScreenFocusView(state: context.state)
                .activityBackgroundTint(nil)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    phaseIcon(context.state)
                        .padding(.leading, Spacing.sm)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    countdown(context.state)
                        .padding(.trailing, Spacing.sm)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(context.state.isBreak ? "On a break" : "Focusing")
                        .font(TypeScale.caption)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                phaseIcon(context.state)
            } compactTrailing: {
                countdown(context.state)
                    // Fixed width stops the island jiggling as digits change.
                    .frame(width: Spacing.xl5 + Spacing.sm)
            } minimal: {
                phaseIcon(context.state)
            }
        }
    }

    private func phaseIcon(_ state: FocusActivityAttributes.ContentState) -> some View {
        Image(systemName: state.isBreak ? "cup.and.saucer.fill" : "brain.head.profile")
            .foregroundStyle(state.isBreak ? HPalette().meetingBlue : HPalette().focusGreen)
    }

    @ViewBuilder
    private func countdown(_ state: FocusActivityAttributes.ContentState) -> some View {
        if state.isPaused {
            Text("Paused")
                .font(TypeScale.caption)
                .foregroundStyle(.secondary)
        } else {
            Text(timerInterval: Date.now...max(state.endDate, .now), countsDown: true)
                .font(TypeScale.caption.weight(.semibold))
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

private struct LockScreenFocusView: View {
    let state: FocusActivityAttributes.ContentState
    private let palette = HPalette()

    var body: some View {
        HStack(spacing: Spacing.md) {
            Image(systemName: state.isBreak ? "cup.and.saucer.fill" : "brain.head.profile")
                .font(TypeScale.title2)
                .foregroundStyle(state.isBreak ? palette.meetingBlue : palette.focusGreen)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(state.isBreak ? "Break" : "Focus")
                    .font(TypeScale.headline)
                if state.isPaused {
                    Text("Paused")
                        .font(TypeScale.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(timerInterval: Date.now...max(state.endDate, .now), countsDown: true)
                        .font(TypeScale.timerMedium)
                }
            }
            Spacer()
        }
        .padding(Spacing.lg)
        .accessibilityElement(children: .combine)
    }
}
