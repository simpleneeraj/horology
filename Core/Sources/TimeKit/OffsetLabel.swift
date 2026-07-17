import Foundation

/// Formats an `OffsetDelta` as the short label shown under every clock:
/// "+10h 30m, tomorrow" · "−4h" · "Same time".
public enum OffsetLabel {

    public static func string(for delta: OffsetDelta, locale: Locale) -> String {
        // No difference at all → one friendly phrase.
        if delta.seconds == 0 && delta.dayShift == .sameDay {
            return String(
                localized: "Same time",
                bundle: .module,
                comment: "Shown when a city shares the user's time zone"
            )
        }

        // DateComponentsFormatter produces properly localized unit strings
        // ("10h 30m" in English, matching units in Hindi, etc.) — far better
        // than concatenating our own "h"/"m".
        let formatter = DateComponentsFormatter()
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = locale
        formatter.calendar = calendar
        formatter.allowedUnits = [.hour, .minute]
        formatter.unitsStyle = .abbreviated
        formatter.zeroFormattingBehavior = .dropAll

        let magnitude = formatter.string(from: TimeInterval(abs(delta.seconds))) ?? ""
        // U+2212 MINUS SIGN, not a hyphen — the typographically correct one.
        let sign = delta.seconds >= 0 ? "+" : "−"

        var label = sign + magnitude

        switch delta.dayShift {
        case .tomorrow:
            let word = String(
                localized: "tomorrow",
                bundle: .module,
                comment: "Appended when the remote city is already on the next date"
            )
            label += ", " + word
        case .yesterday:
            let word = String(
                localized: "yesterday",
                bundle: .module,
                comment: "Appended when the remote city is still on the previous date"
            )
            label += ", " + word
        case .sameDay:
            break
        }

        return label
    }
}
