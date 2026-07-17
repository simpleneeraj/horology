import Foundation

/// One finished (or abandoned) block of time — the atom of Horology's
/// history. Streaks, the heatmap, stats, and Wrapped are all computed from
/// arrays of these.
///
/// **Times are stored in UTC** (a `Date` is inherently an absolute instant).
/// Which calendar *day* a record belongs to is decided at display time using
/// the user's current time zone — that's the rule that keeps travel from
/// ever corrupting history: the instants never change, only the lens.
public struct SessionRecord: Sendable, Codable, Equatable, Hashable, Identifiable {

    public enum Kind: String, Sendable, Codable {
        /// A work block — the only kind that feeds streaks.
        case focus
        /// A break block — kept for stats ("work:rest ratio") only.
        case rest
    }

    public let id: UUID
    public let startUTC: Date
    public let endUTC: Date
    public let kind: Kind
    /// True when the block ran its full planned length; false when the user
    /// stopped or skipped early. Streak rule: a completed ≥10-minute focus
    /// block qualifies a day on its own.
    public let completed: Bool
    /// Actual focused seconds (excludes paused time). 0 for breaks.
    public let focusedSeconds: Int

    public init(
        id: UUID = UUID(),
        startUTC: Date,
        endUTC: Date,
        kind: Kind,
        completed: Bool,
        focusedSeconds: Int
    ) {
        self.id = id
        self.startUTC = startUTC
        self.endUTC = endUTC
        self.kind = kind
        self.completed = completed
        self.focusedSeconds = focusedSeconds
    }
}
