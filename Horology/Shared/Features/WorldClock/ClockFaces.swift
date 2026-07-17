import SwiftUI
import DesignSystem

/// The two Phase-1 clock faces. The user picks one in Settings; the choice
/// applies to every clock card.
enum ClockFaceStyle: String, CaseIterable {
    case digital
    case analog
}

/// Big digital time for one time zone, e.g. "09:41" — always monospaced
/// digits so the display never wobbles as seconds tick.
struct DigitalFaceView: View {
    @Environment(\.hPalette) private var palette

    let date: Date
    let timeZone: TimeZone

    var body: some View {
        Text(date, format: timeStyle)
            .font(TypeScale.timerMedium)
            .foregroundStyle(palette.textPrimary)
    }

    /// `.shortened` respects the user's 12/24-hour setting and locale —
    /// never hand-format times with "HH:mm".
    private var timeStyle: Date.FormatStyle {
        Date.FormatStyle(date: .none, time: .shortened, timeZone: timeZone)
    }
}

/// A minimal analog face: hour/minute/second hands rotated to the moment
/// in the given zone. Drawn with plain shapes — crisp at any size.
struct AnalogFaceView: View {
    @Environment(\.hPalette) private var palette

    let date: Date
    let timeZone: TimeZone

    var body: some View {
        // Split the instant into hour/minute/second AS SEEN in the city.
        var calendar = Calendar(identifier: .gregorian)
        let _ = { calendar.timeZone = timeZone }()
        let parts = calendar.dateComponents([.hour, .minute, .second], from: date)
        let hour = Double(parts.hour ?? 0)
        let minute = Double(parts.minute ?? 0)
        let second = Double(parts.second ?? 0)

        ZStack {
            Circle()
                .strokeBorder(palette.surfaceTertiary, lineWidth: 2)
            // Hour hand: 360° per 12 h, nudged along by the minutes.
            hand(width: 4, lengthRatio: 0.55, color: palette.textPrimary)
                .rotationEffect(.degrees((hour.truncatingRemainder(dividingBy: 12) + minute / 60) * 30))
            // Minute hand: 360° per 60 min.
            hand(width: 3, lengthRatio: 0.78, color: palette.textPrimary)
                .rotationEffect(.degrees((minute + second / 60) * 6))
            // Second hand in the accent amber.
            hand(width: 1.5, lengthRatio: 0.85, color: palette.accent)
                .rotationEffect(.degrees(second * 6))
            Circle()
                .fill(palette.accent)
                .frame(width: Spacing.xs + 1, height: Spacing.xs + 1)
        }
        // The face is decorative; the card's text carries the information.
        .accessibilityHidden(true)
    }

    /// One clock hand: a rounded bar from the center outward.
    /// (Rotation happens around the view center, so the bar is offset to
    /// stick out from the middle.)
    private func hand(width: CGFloat, lengthRatio: CGFloat, color: Color) -> some View {
        GeometryReader { geo in
            let radius = min(geo.size.width, geo.size.height) / 2
            Capsule()
                .fill(color)
                .frame(width: width, height: radius * lengthRatio)
                .position(x: geo.size.width / 2, y: geo.size.height / 2 - radius * lengthRatio / 2)
        }
    }
}

#Preview("Faces") {
    HStack(spacing: Spacing.xxl) {
        AnalogFaceView(date: .now, timeZone: TimeZone(identifier: "Asia/Kolkata")!)
            .frame(width: 84, height: 84)
        DigitalFaceView(date: .now, timeZone: TimeZone(identifier: "Asia/Kolkata")!)
    }
    .padding(Spacing.lg)
}
