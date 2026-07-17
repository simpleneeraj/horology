import Foundation
import SwiftData

/// Builds the app's single SwiftData container (its on-disk database).
///
/// Why a factory instead of scattering `ModelContainer(...)` calls?
///  - The schema list lives in exactly one place.
///  - `syncEnabled` is the future CloudKit switch: today it is hard-wired
///    to `false` (no Apple Developer team yet). When sync arrives, this is
///    the only file that changes.
///  - Tests and previews can ask for an in-memory container that never
///    touches disk.
enum ModelContainerFactory {

    /// Every @Model type the app persists. Add new models HERE.
    private static let schema = Schema([
        ClockCityModel.self,
        FocusSessionModel.self,
        NamedTimerModel.self,
        AlarmModel.self,
    ])

    /// The CloudKit switch. Hard-off in Phase 1 — see plan.
    static let syncEnabled = false

    /// The real on-disk container used by the running app.
    static func makeShared() -> ModelContainer {
        do {
            let config = ModelConfiguration(schema: schema)
            return try ModelContainer(for: schema, configurations: [config])
        } catch {
            // If the store is corrupted beyond repair, a clock app should
            // start fresh rather than refuse to launch. Saved clocks are
            // re-addable; a crash loop is not recoverable by the user.
            let fresh = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return (try? ModelContainer(for: schema, configurations: [fresh]))
                ?? { fatalError("SwiftData could not create ANY container: \(error)") }()
        }
    }

    /// A throwaway container for previews and tests.
    static func makeInMemory() -> ModelContainer {
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try! ModelContainer(for: schema, configurations: [config])
    }
}
