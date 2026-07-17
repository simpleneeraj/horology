import Foundation

/// The plan for a focus session: an ordered list of timed segments.
///
/// This one little array is deliberately the future "custom sequences"
/// feature (Phase 2): a user-defined routine like "50 work → 10 break →
/// 30 email" is just a different list of segments. Phase 1 ships two
/// factory presets.
public struct FocusConfiguration: Sendable, Codable, Equatable {

    public enum SegmentKind: String, Sendable, Codable {
        case work
        case shortBreak
        case longBreak
    }

    public struct Segment: Sendable, Codable, Equatable {
        public let kind: SegmentKind
        /// Planned length in seconds.
        public let duration: TimeInterval

        public init(kind: SegmentKind, duration: TimeInterval) {
            self.kind = kind
            self.duration = duration
        }
    }

    public let segments: [Segment]

    public init(segments: [Segment]) {
        self.segments = segments
    }

    /// The classic pomodoro cycle: 25 work / 5 break, four rounds, ending
    /// in one long 15-minute break. Shape: W S W S W S W L.
    public static func classicPomodoro(
        work: TimeInterval = 25 * 60,
        shortBreak: TimeInterval = 5 * 60,
        longBreak: TimeInterval = 15 * 60,
        rounds: Int = 4
    ) -> FocusConfiguration {
        var segments: [Segment] = []
        for round in 1...max(rounds, 1) {
            segments.append(Segment(kind: .work, duration: work))
            if round < rounds {
                segments.append(Segment(kind: .shortBreak, duration: shortBreak))
            } else {
                segments.append(Segment(kind: .longBreak, duration: longBreak))
            }
        }
        return FocusConfiguration(segments: segments)
    }

    /// One uninterrupted work block — what the Mac menu bar's one-tap
    /// "Start Focus · 25 min" (and the 15/45/60 preset chips) starts.
    public static func single(minutes: Int) -> FocusConfiguration {
        FocusConfiguration(segments: [
            Segment(kind: .work, duration: TimeInterval(minutes * 60))
        ])
    }
}
