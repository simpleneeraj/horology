import SwiftUI
import DesignSystem
import TimeKit

/// One row in the world-clock list: face, city, date, offset, day/night tint.
struct ClockCard: View {
    @Environment(\.hPalette) private var palette

    let city: City
    let customLabel: String?
    let faceStyle: ClockFaceStyle
    /// The current instant, injected by the parent's TimelineView so every
    /// card ticks in the same frame.
    let now: Date

    var body: some View {
        guard let zone = city.timeZone else {
            // Unresolvable zone (should never happen — the DB is validated).
            return AnyView(EmptyView())
        }

        let delta = ZoneMath.delta(
            home: .current,
            remote: zone,
            at: now,
            calendar: .current
        )
        let phase = DayNight.phase(latitude: city.latitude, longitude: city.longitude, at: now)

        return AnyView(
            HCard {
                HStack(spacing: Spacing.lg) {
                    if faceStyle == .analog {
                        AnalogFaceView(date: now, timeZone: zone)
                            .frame(width: Spacing.xl5 + Spacing.xl, height: Spacing.xl5 + Spacing.xl)
                    }

                    VStack(alignment: .leading, spacing: Spacing.xxs) {
                        Text(customLabel ?? city.name)
                            .font(TypeScale.headline)
                            .foregroundStyle(palette.textPrimary)
                        Text(OffsetLabel.string(for: delta, locale: .current))
                            .font(TypeScale.footnote)
                            .foregroundStyle(palette.textSecondary)
                        Text(now, format: Date.FormatStyle(date: .abbreviated, time: .none, timeZone: zone))
                            .font(TypeScale.caption)
                            .foregroundStyle(palette.textTertiary)
                    }

                    Spacer(minLength: Spacing.sm)

                    VStack(alignment: .trailing, spacing: Spacing.xxs) {
                        if faceStyle == .digital {
                            DigitalFaceView(date: now, timeZone: zone)
                        }
                        // The phase icon doubles as a non-color signal for
                        // day vs night (accessibility rule: color is never
                        // the only cue).
                        Image(systemName: phaseSymbol(phase))
                            .font(TypeScale.footnote)
                            .foregroundStyle(phase == .day ? palette.warning : palette.meetingBlue)
                            .accessibilityHidden(true)
                    }
                }
            }
            .overlay(
                // Night cities get a soft blue wash, dusk a warm one —
                // a glanceable "is it late there?" signal.
                RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
                    .fill(tint(for: phase))
                    .allowsHitTesting(false)
            )
            .accessibilityElement(children: .combine)
        )
    }

    private func phaseSymbol(_ phase: SolarPhase) -> String {
        switch phase {
        case .day: "sun.max.fill"
        case .civilTwilight: "sun.horizon.fill"
        case .night: "moon.fill"
        }
    }

    private func tint(for phase: SolarPhase) -> Color {
        switch phase {
        case .day: .clear
        case .civilTwilight: palette.accent.opacity(0.07)
        case .night: palette.meetingBlue.opacity(0.08)
        }
    }
}
