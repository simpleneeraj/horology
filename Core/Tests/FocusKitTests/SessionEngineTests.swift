import Foundation
import Testing
@testable import FocusKit

// Test-first: these describe how the session engine must behave BEFORE the
// implementation exists. The engine is a pure value type — every test hands
// it explicit `Date`s, so nothing here depends on real time passing.

private let t0 = Date(timeIntervalSince1970: 1_780_000_000) // fixed anchor

private extension SessionEngine {
    /// Shorthand: a running engine started at `t0` with classic pomodoro.
    static func started() -> SessionEngine {
        var engine = SessionEngine()
        _ = engine.handle(.start(.classicPomodoro()), at: t0)
        return engine
    }
}

@Suite("FocusConfiguration")
struct ConfigurationTests {

    @Test("Classic pomodoro: W S W S W S W L — 8 segments")
    func classicShape() {
        let config = FocusConfiguration.classicPomodoro()
        #expect(config.segments.count == 8)
        #expect(config.segments[0].kind == .work)
        #expect(config.segments[1].kind == .shortBreak)
        #expect(config.segments[6].kind == .work)
        #expect(config.segments[7].kind == .longBreak)
        #expect(config.segments[0].duration == 25 * 60)
        #expect(config.segments[1].duration == 5 * 60)
        #expect(config.segments[7].duration == 15 * 60)
    }

    @Test("Single-block config for one-tap menu bar starts")
    func singleBlock() {
        let config = FocusConfiguration.single(minutes: 45)
        #expect(config.segments.count == 1)
        #expect(config.segments[0].kind == .work)
        #expect(config.segments[0].duration == 45 * 60)
    }
}

@Suite("SessionEngine — basics")
struct SessionEngineBasicTests {

    @Test("Fresh engine is idle with an empty snapshot")
    func idleSnapshot() {
        let engine = SessionEngine()
        let snap = engine.snapshot(at: t0)
        #expect(snap.isActive == false)
        #expect(snap.segmentKind == nil)
    }

    @Test("Start schedules a notification for every segment boundary")
    func startSchedulesAllBoundaries() {
        var engine = SessionEngine()
        let effects = engine.handle(.start(.classicPomodoro()), at: t0)
        let scheduled = effects.compactMap { effect -> Date? in
            if case .scheduleEndNotification(let date, _) = effect { return date }
            return nil
        }
        // 8 segments → 8 boundaries; the first is work-end at t0+25m.
        #expect(scheduled.count == 8)
        #expect(scheduled.first == t0.addingTimeInterval(25 * 60))
        // The final boundary is the end of the whole cycle:
        // 4×25m work + 3×5m breaks + 15m long break = 130 minutes.
        #expect(scheduled.last == t0.addingTimeInterval(130 * 60))
    }

    @Test("Snapshot mid-work reports remaining time and progress")
    func midWorkSnapshot() {
        let engine = SessionEngine.started()
        let snap = engine.snapshot(at: t0.addingTimeInterval(300))
        #expect(snap.isActive)
        #expect(snap.segmentKind == .work)
        #expect(snap.remaining == 1200)
        #expect(abs(snap.progress - 0.2) < 0.001)
        #expect(snap.completedWorkSegments == 0)
    }

    @Test("Starting twice is ignored")
    func doubleStartIgnored() {
        var engine = SessionEngine.started()
        let effects = engine.handle(.start(.classicPomodoro()), at: t0.addingTimeInterval(60))
        #expect(effects.isEmpty)
        // Still the original session: remaining reflects t0 start.
        let snap = engine.snapshot(at: t0.addingTimeInterval(300))
        #expect(snap.remaining == 1200)
    }
}

@Suite("SessionEngine — pause and resume")
struct SessionEnginePauseTests {

    @Test("Paused time does not count against the segment")
    func pauseFreezesClock() {
        var engine = SessionEngine.started()
        _ = engine.handle(.pause, at: t0.addingTimeInterval(600))   // 10 min in
        _ = engine.handle(.resume, at: t0.addingTimeInterval(900))  // 5 min paused
        // 1 min after resume → 11 min of actual work → 14 min remaining.
        let snap = engine.snapshot(at: t0.addingTimeInterval(960))
        #expect(snap.remaining == 1500 - 660)
        #expect(snap.isPaused == false)
    }

    @Test("While paused, the snapshot freezes at the pause moment")
    func pausedSnapshotFrozen() {
        var engine = SessionEngine.started()
        _ = engine.handle(.pause, at: t0.addingTimeInterval(600))
        // Even an hour later, remaining is still what it was at pause time.
        let snap = engine.snapshot(at: t0.addingTimeInterval(4200))
        #expect(snap.isPaused)
        #expect(snap.remaining == 900)
    }

    @Test("Pause cancels notifications; resume reschedules the remaining ones")
    func pauseResumeNotifications() {
        var engine = SessionEngine.started()
        let pauseEffects = engine.handle(.pause, at: t0.addingTimeInterval(600))
        #expect(pauseEffects.contains(.cancelEndNotifications))

        let resumeEffects = engine.handle(.resume, at: t0.addingTimeInterval(900))
        let rescheduled = resumeEffects.compactMap { effect -> Date? in
            if case .scheduleEndNotification(let date, _) = effect { return date }
            return nil
        }
        // All 8 boundaries still ahead, shifted by the 5-minute pause.
        #expect(rescheduled.count == 8)
        #expect(rescheduled.first == t0.addingTimeInterval(1500 + 300))
    }
}

@Suite("SessionEngine — reconcile after suspension")
struct SessionEngineReconcileTests {

    @Test("Sleeping through a work segment completes it with a full record")
    func reconcileCompletesWork() {
        var engine = SessionEngine.started()
        // App wakes 10 seconds into the first break.
        let effects = engine.reconcile(at: t0.addingTimeInterval(25 * 60 + 10))

        let records = effects.compactMap { effect -> SessionRecord? in
            if case .recorded(let r) = effect { return r }
            return nil
        }
        #expect(records.count == 1)
        #expect(records[0].kind == .focus)
        #expect(records[0].completed)
        #expect(records[0].focusedSeconds == 25 * 60)
        #expect(records[0].startUTC == t0)

        let snap = engine.snapshot(at: t0.addingTimeInterval(25 * 60 + 10))
        #expect(snap.segmentKind == .shortBreak)
        #expect(snap.completedWorkSegments == 1)
    }

    @Test("Sleeping past the entire cycle finishes the session")
    func reconcileFinishesSession() {
        var engine = SessionEngine.started()
        let effects = engine.reconcile(at: t0.addingTimeInterval(200 * 60))

        #expect(effects.contains(.sessionFinished))
        let workRecords = effects.compactMap { effect -> SessionRecord? in
            if case .recorded(let r) = effect, r.kind == .focus { return r }
            return nil
        }
        #expect(workRecords.count == 4)
        #expect(workRecords.allSatisfy { $0.completed })
        #expect(engine.snapshot(at: t0.addingTimeInterval(200 * 60)).isActive == false)
    }

    @Test("Reconcile while paused changes nothing")
    func reconcileWhilePaused() {
        var engine = SessionEngine.started()
        _ = engine.handle(.pause, at: t0.addingTimeInterval(600))
        let effects = engine.reconcile(at: t0.addingTimeInterval(90 * 60))
        #expect(effects.isEmpty)
        #expect(engine.snapshot(at: t0.addingTimeInterval(90 * 60)).isPaused)
    }
}

@Suite("SessionEngine — stop and skip")
struct SessionEngineStopSkipTests {

    @Test("Stopping mid-work records the partial time as not-completed")
    func stopRecordsPartial() {
        var engine = SessionEngine.started()
        let effects = engine.handle(.stop, at: t0.addingTimeInterval(720)) // 12 min

        let records = effects.compactMap { effect -> SessionRecord? in
            if case .recorded(let r) = effect { return r }
            return nil
        }
        #expect(records.count == 1)
        #expect(records[0].completed == false)
        #expect(records[0].focusedSeconds == 720)
        #expect(effects.contains(.cancelEndNotifications))
        #expect(engine.snapshot(at: t0.addingTimeInterval(721)).isActive == false)
    }

    @Test("Skipping a break jumps straight into the next work segment")
    func skipBreak() {
        var engine = SessionEngine.started()
        // Finish first work segment naturally…
        _ = engine.reconcile(at: t0.addingTimeInterval(25 * 60 + 60)) // 1 min into break
        // …then skip the rest of the break.
        _ = engine.handle(.skip, at: t0.addingTimeInterval(25 * 60 + 120))

        let snap = engine.snapshot(at: t0.addingTimeInterval(25 * 60 + 120))
        #expect(snap.segmentKind == .work)
        #expect(snap.remaining == 25 * 60)
    }
}
