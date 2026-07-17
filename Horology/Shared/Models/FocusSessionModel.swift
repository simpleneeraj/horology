import Foundation
import SwiftData
import FocusKit

/// A persisted `SessionRecord` — one row of focus/break history.
///
/// Same rules as every model: dumb row, CloudKit-compatible (defaults
/// everywhere, no unique constraints), and the engine value type is the
/// real currency — this class only ferries it to/from disk.
///
/// History is append-only: rows are inserted when a block ends and never
/// edited. That's what makes future iCloud sync conflict-free.
@Model
final class FocusSessionModel {
    var recordID: UUID = UUID()
    var startUTC: Date = Date.now
    var endUTC: Date = Date.now
    /// Raw value of `SessionRecord.Kind` ("focus" / "rest").
    var kindRaw: String = SessionRecord.Kind.focus.rawValue
    var completed: Bool = false
    var focusedSeconds: Int = 0

    init(record: SessionRecord) {
        self.recordID = record.id
        self.startUTC = record.startUTC
        self.endUTC = record.endUTC
        self.kindRaw = record.kind.rawValue
        self.completed = record.completed
        self.focusedSeconds = record.focusedSeconds
    }

    /// Back to the engine's value type (for StreakKit, stats, widgets).
    var record: SessionRecord {
        SessionRecord(
            id: recordID,
            startUTC: startUTC,
            endUTC: endUTC,
            kind: SessionRecord.Kind(rawValue: kindRaw) ?? .focus,
            completed: completed,
            focusedSeconds: focusedSeconds
        )
    }
}
