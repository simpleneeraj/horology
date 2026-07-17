import Foundation

/// The stopwatch: counts up, records laps.
///
/// Wall-clock anchored like everything else: while running it stores the
/// start moment plus any previously accumulated time; `elapsed(at:)` is
/// derived, never ticked.
public struct Stopwatch: Sendable, Codable, Equatable {

    public enum State: Sendable, Codable, Equatable {
        case idle
        case running(startedAt: Date, accumulated: TimeInterval)
        case paused(accumulated: TimeInterval)
    }

    public private(set) var state: State = .idle
    /// Total elapsed time at the moment each lap was taken (oldest first).
    public private(set) var laps: [TimeInterval] = []

    public init() {}

    public mutating func startOrResume(at now: Date) {
        switch state {
        case .idle:
            state = .running(startedAt: now, accumulated: 0)
        case .paused(let accumulated):
            state = .running(startedAt: now, accumulated: accumulated)
        case .running:
            break
        }
    }

    public mutating func pause(at now: Date) {
        guard case .running = state else { return }
        state = .paused(accumulated: elapsed(at: now))
    }

    public mutating func lap(at now: Date) {
        guard case .running = state else { return }
        laps.append(elapsed(at: now))
    }

    public mutating func reset() {
        state = .idle
        laps = []
    }

    public func elapsed(at now: Date) -> TimeInterval {
        switch state {
        case .idle: 0
        case .running(let startedAt, let accumulated):
            accumulated + max(now.timeIntervalSince(startedAt), 0)
        case .paused(let accumulated): accumulated
        }
    }

    public var isRunning: Bool {
        if case .running = state { return true }
        return false
    }

    /// Per-lap split times (lap durations, not cumulative totals).
    public var lapSplits: [TimeInterval] {
        zip(laps, [0] + laps).map { $0 - $1 }
    }
}
