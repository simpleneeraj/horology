import Foundation

/// The focus-session state machine.
///
/// ## Why it looks the way it does
///
/// **It's a value type with no timers.** The engine never "runs" anything.
/// It stores *when the current segment started* and answers questions like
/// "given that it is now 14:32:05, how much time is left?" That design makes
/// it immune to the classic timer bugs: the app being suspended, the Mac
/// sleeping, the process being killed. Wall-clock anchors survive all of
/// that; accumulated `Timer` ticks do not.
///
/// **It returns Effects instead of doing things.** Scheduling notifications
/// or saving to the database are side effects the *app layer* performs.
/// The engine just says what should happen — which is why it can be tested
/// in milliseconds with no mocks.
///
/// **`reconcile(at:)` is the suspension healer.** Call it whenever the app
/// wakes up (and before handling any event): it fast-forwards through every
/// segment boundary that passed while nobody was watching, emitting the
/// records those segments earned.
public struct SessionEngine: Sendable, Codable, Equatable {

    public typealias SegmentKind = FocusConfiguration.SegmentKind

    // MARK: State

    /// What the engine remembers while a session is underway.
    public struct RunState: Sendable, Codable, Equatable {
        public var configuration: FocusConfiguration
        /// Which segment of the configuration is active (0-based).
        public var segmentIndex: Int
        /// The wall-clock moment the active segment (re)started.
        /// Resuming from pause shifts this forward — that is the entire
        /// pause implementation.
        public var segmentStart: Date
        public var completedWorkSegments: Int
    }

    public enum State: Sendable, Codable, Equatable {
        case idle
        case running(RunState)
        /// `pausedAt` freezes the clock: on resume, the time spent paused
        /// is added to `segmentStart`.
        case paused(RunState, pausedAt: Date)
    }

    public private(set) var state: State = .idle

    public init() {}

    // MARK: Events & Effects

    public enum Event: Sendable, Equatable {
        case start(FocusConfiguration)
        case pause
        case resume
        case skip
        case stop
    }

    /// Side effects the app layer must perform. The engine decides *what*;
    /// the app decides *how* (UNUserNotificationCenter, SwiftData, haptics).
    public enum Effect: Sendable, Equatable {
        /// Persist this finished/partial block to history.
        case recorded(SessionRecord)
        /// Schedule a local notification for a segment's end.
        case scheduleEndNotification(at: Date, segment: SegmentKind)
        /// Cancel all scheduled segment-end notifications.
        case cancelEndNotifications
        /// The whole session finished (play the completion haptic/sound).
        case sessionFinished
    }

    // MARK: Event handling

    @discardableResult
    public mutating func handle(_ event: Event, at now: Date) -> [Effect] {
        // Heal any missed boundaries first so events act on current reality.
        var effects = reconcile(at: now)

        switch (event, state) {
        case (.start(let configuration), .idle):
            guard !configuration.segments.isEmpty else { break }
            let run = RunState(
                configuration: configuration,
                segmentIndex: 0,
                segmentStart: now,
                completedWorkSegments: 0
            )
            state = .running(run)
            effects += boundaryNotifications(for: run)

        case (.start, _):
            break // already active — ignore

        case (.pause, .running(let run)):
            state = .paused(run, pausedAt: now)
            effects.append(.cancelEndNotifications)

        case (.resume, .paused(var run, let pausedAt)):
            // The whole trick: pretend the segment started later by exactly
            // the paused duration, and the math needs no other changes.
            run.segmentStart += now.timeIntervalSince(pausedAt)
            state = .running(run)
            effects += boundaryNotifications(for: run)

        case (.skip, .running(var run)):
            effects.append(.recorded(partialRecord(for: run, endingAt: now)))
            effects.append(.cancelEndNotifications)
            run.segmentIndex += 1
            run.segmentStart = now
            if run.segmentIndex >= run.configuration.segments.count {
                state = .idle
                effects.append(.sessionFinished)
            } else {
                state = .running(run)
                effects += boundaryNotifications(for: run)
            }

        case (.stop, .running(let run)):
            effects.append(.recorded(partialRecord(for: run, endingAt: now)))
            effects.append(.cancelEndNotifications)
            state = .idle

        case (.stop, .paused(let run, let pausedAt)):
            // Time after the pause never counts as focus.
            effects.append(.recorded(partialRecord(for: run, endingAt: pausedAt)))
            effects.append(.cancelEndNotifications)
            state = .idle

        default:
            break // pause while idle, resume while running, etc. — ignore
        }

        return effects
    }

    /// Fast-forwards through every segment boundary that has already passed.
    /// Safe to call as often as you like (each UI tick, app foregrounding…).
    @discardableResult
    public mutating func reconcile(at now: Date) -> [Effect] {
        guard case .running(var run) = state else { return [] }
        var effects: [Effect] = []

        while true {
            let segment = run.configuration.segments[run.segmentIndex]
            let segmentEnd = run.segmentStart.addingTimeInterval(segment.duration)
            guard now >= segmentEnd else { break }

            // The segment ran to its natural end → a *completed* record.
            effects.append(.recorded(SessionRecord(
                startUTC: run.segmentStart,
                endUTC: segmentEnd,
                kind: segment.kind == .work ? .focus : .rest,
                completed: true,
                focusedSeconds: segment.kind == .work ? Int(segment.duration) : 0
            )))
            if segment.kind == .work {
                run.completedWorkSegments += 1
            }

            run.segmentIndex += 1
            run.segmentStart = segmentEnd
            if run.segmentIndex >= run.configuration.segments.count {
                state = .idle
                effects.append(.sessionFinished)
                return effects
            }
        }

        state = .running(run)
        return effects
    }

    // MARK: Snapshot (what the UI draws)

    public struct Snapshot: Sendable, Equatable {
        public let isActive: Bool
        public let isPaused: Bool
        /// nil when idle.
        public let segmentKind: SegmentKind?
        /// Seconds left in the current segment.
        public let remaining: TimeInterval
        /// 0…1 within the current segment — drives the HRing.
        public let progress: Double
        public let completedWorkSegments: Int
    }

    public func snapshot(at now: Date) -> Snapshot {
        let run: RunState
        let effectiveNow: Date
        switch state {
        case .idle:
            return Snapshot(
                isActive: false, isPaused: false, segmentKind: nil,
                remaining: 0, progress: 0, completedWorkSegments: 0
            )
        case .running(let r):
            run = r
            effectiveNow = now
        case .paused(let r, let pausedAt):
            run = r
            effectiveNow = pausedAt // frozen clock
        }

        let segment = run.configuration.segments[run.segmentIndex]
        let elapsed = min(max(effectiveNow.timeIntervalSince(run.segmentStart), 0), segment.duration)
        return Snapshot(
            isActive: true,
            isPaused: { if case .paused = state { true } else { false } }(),
            segmentKind: segment.kind,
            remaining: segment.duration - elapsed,
            progress: segment.duration > 0 ? elapsed / segment.duration : 0,
            completedWorkSegments: run.completedWorkSegments
        )
    }

    // MARK: Helpers

    /// One notification per remaining segment boundary, all at absolute
    /// dates — they fire even if the app is dead by then.
    private func boundaryNotifications(for run: RunState) -> [Effect] {
        var effects: [Effect] = []
        var boundary = run.segmentStart
        for index in run.segmentIndex..<run.configuration.segments.count {
            let segment = run.configuration.segments[index]
            boundary = boundary.addingTimeInterval(segment.duration)
            effects.append(.scheduleEndNotification(at: boundary, segment: segment.kind))
        }
        return effects
    }

    /// A record for a segment the user cut short (stop or skip).
    private func partialRecord(for run: RunState, endingAt end: Date) -> SessionRecord {
        let segment = run.configuration.segments[run.segmentIndex]
        let elapsed = max(end.timeIntervalSince(run.segmentStart), 0)
        return SessionRecord(
            startUTC: run.segmentStart,
            endUTC: end,
            kind: segment.kind == .work ? .focus : .rest,
            completed: false,
            focusedSeconds: segment.kind == .work ? Int(elapsed) : 0
        )
    }
}
