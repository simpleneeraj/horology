import Foundation

/// One named countdown ("Chai · 4:00").
///
/// Same wall-clock philosophy as `SessionEngine`: the timer stores *when it
/// will end*, not a ticking count. Sleep the Mac for an hour and the maths
/// still comes out right.
public struct CountdownTimer: Sendable, Codable, Equatable, Identifiable {

    public enum State: Sendable, Codable, Equatable {
        case idle
        /// Running until this absolute moment.
        case running(endsAt: Date)
        /// Paused with this much left on the clock.
        case paused(remaining: TimeInterval)
    }

    public let id: UUID
    public var name: String
    /// The full length this timer counts down from.
    public var duration: TimeInterval
    public private(set) var state: State = .idle

    public init(id: UUID = UUID(), name: String, duration: TimeInterval) {
        self.id = id
        self.name = name
        self.duration = duration
    }

    public mutating func start(at now: Date) {
        state = .running(endsAt: now.addingTimeInterval(duration))
    }

    public mutating func pause(at now: Date) {
        guard case .running(let endsAt) = state else { return }
        state = .paused(remaining: max(endsAt.timeIntervalSince(now), 0))
    }

    public mutating func resume(at now: Date) {
        guard case .paused(let remaining) = state else { return }
        state = .running(endsAt: now.addingTimeInterval(remaining))
    }

    public mutating func reset() {
        state = .idle
    }

    public func remaining(at now: Date) -> TimeInterval {
        switch state {
        case .idle: duration
        case .running(let endsAt): max(endsAt.timeIntervalSince(now), 0)
        case .paused(let remaining): remaining
        }
    }

    public func isFinished(at now: Date) -> Bool {
        if case .running(let endsAt) = state { return now >= endsAt }
        return false
    }

    /// When the "time's up" notification should fire (nil unless running).
    public var endDate: Date? {
        if case .running(let endsAt) = state { return endsAt }
        return nil
    }
}
