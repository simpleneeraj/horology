import Foundation
import Observation
import SwiftData
import FocusKit

/// The bridge between the pure `SessionEngine` and the real world:
/// SwiftData history, notifications, and (soon) the menu bar and widgets.
///
/// There is exactly ONE FocusStore per app process, shared by every surface
/// — the iPhone Focus tab, the Mac window, and the menu bar all observe the
/// same object, which is how a session started from the menu bar shows up
/// everywhere instantly.
@Observable
@MainActor
final class FocusStore {

    /// The pure state machine. Private(set): every mutation goes through
    /// the intent methods below so effects are never dropped.
    private(set) var engine = SessionEngine()

    /// Bumped every time a session finishes — views observe it to fire the
    /// success haptic (`.sensoryFeedback(.success, trigger:)`).
    private(set) var finishCount = 0

    /// The engine survives process death: encoded here on every change,
    /// decoded + reconciled on next launch. A killed app mid-session picks
    /// up exactly where the wall clock says it should be.
    private static let persistenceKey = "focusEngineState"

    private let modelContext: ModelContext
    private let scheduler = NotificationScheduler()

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        restore()
    }

    // MARK: Intents (the only way UI mutates the engine)

    func start(_ configuration: FocusConfiguration, now: Date = .now) {
        Task { await scheduler.ensurePermission() }
        apply(engine.handle(.start(configuration), at: now))
    }

    func pause(now: Date = .now) { apply(engine.handle(.pause, at: now)) }
    func resume(now: Date = .now) { apply(engine.handle(.resume, at: now)) }
    func skip(now: Date = .now) { apply(engine.handle(.skip, at: now)) }
    func stop(now: Date = .now) { apply(engine.handle(.stop, at: now)) }

    /// Call on every UI tick and on app foregrounding — heals suspension.
    func tick(now: Date = .now) {
        let effects = engine.reconcile(at: now)
        if !effects.isEmpty { apply(effects) }
    }

    func snapshot(at now: Date = .now) -> SessionEngine.Snapshot {
        engine.snapshot(at: now)
    }

    // MARK: Effect execution

    private func apply(_ effects: [SessionEngine.Effect]) {
        var boundaryIndex = 0
        for effect in effects {
            switch effect {
            case .recorded(let record):
                // Append-only history — the streak engine reads these back.
                modelContext.insert(FocusSessionModel(record: record))

            case .scheduleEndNotification(let date, let segment):
                scheduler.scheduleBoundary(at: date, segment: segment, index: boundaryIndex)
                boundaryIndex += 1

            case .cancelEndNotifications:
                scheduler.cancelBoundaries()

            case .sessionFinished:
                finishCount += 1
            }
        }
        persist()
        // Anything that changed the session probably changed what the
        // widgets should show.
        WidgetBridge.refresh(modelContext: modelContext, focus: self)
        #if os(iOS)
        // Mirror the session into the Dynamic Island / Lock Screen.
        LiveActivityManager.sync(with: engine.snapshot(at: .now))
        #endif
    }

    // MARK: Crash/quit recovery

    private func persist() {
        if let data = try? JSONEncoder().encode(engine) {
            UserDefaults.standard.set(data, forKey: Self.persistenceKey)
        }
    }

    private func restore() {
        guard
            let data = UserDefaults.standard.data(forKey: Self.persistenceKey),
            let saved = try? JSONDecoder().decode(SessionEngine.self, from: data)
        else { return }
        engine = saved
        // Whatever happened while we were dead, account for it now.
        tick()
    }
}
