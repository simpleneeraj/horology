import Foundation
import Testing
@testable import FocusKit

private let t0 = Date(timeIntervalSince1970: 1_780_000_000)

@Suite("CountdownTimer")
struct CountdownTimerTests {

    @Test("Running timer counts down against the wall clock")
    func countsDown() {
        var timer = CountdownTimer(name: "Chai", duration: 240)
        timer.start(at: t0)
        #expect(timer.remaining(at: t0.addingTimeInterval(60)) == 180)
        #expect(timer.isFinished(at: t0.addingTimeInterval(240)))
    }

    @Test("Pause freezes the remaining time; resume shifts the end")
    func pauseResume() {
        var timer = CountdownTimer(name: "Chai", duration: 240)
        timer.start(at: t0)
        timer.pause(at: t0.addingTimeInterval(100))          // 140 left
        #expect(timer.remaining(at: t0.addingTimeInterval(9_999)) == 140)
        timer.resume(at: t0.addingTimeInterval(500))
        #expect(timer.remaining(at: t0.addingTimeInterval(550)) == 90)
        #expect(timer.endDate == t0.addingTimeInterval(640))
    }

    @Test("Sleeping past the end clamps remaining at zero")
    func clampsAtZero() {
        var timer = CountdownTimer(name: "Chai", duration: 240)
        timer.start(at: t0)
        #expect(timer.remaining(at: t0.addingTimeInterval(9_999)) == 0)
    }
}

@Suite("Stopwatch")
struct StopwatchTests {

    @Test("Elapsed accumulates across pauses")
    func pauseAccumulation() {
        var watch = Stopwatch()
        watch.startOrResume(at: t0)
        watch.pause(at: t0.addingTimeInterval(30))
        // Frozen while paused…
        #expect(watch.elapsed(at: t0.addingTimeInterval(999)) == 30)
        watch.startOrResume(at: t0.addingTimeInterval(100))
        #expect(watch.elapsed(at: t0.addingTimeInterval(130)) == 60)
    }

    @Test("Laps record cumulative times and derive splits")
    func lapsAndSplits() {
        var watch = Stopwatch()
        watch.startOrResume(at: t0)
        watch.lap(at: t0.addingTimeInterval(50))
        watch.lap(at: t0.addingTimeInterval(120))
        #expect(watch.laps == [50, 120])
        #expect(watch.lapSplits == [50, 70])
    }

    @Test("Reset clears everything")
    func resetClears() {
        var watch = Stopwatch()
        watch.startOrResume(at: t0)
        watch.lap(at: t0.addingTimeInterval(10))
        watch.reset()
        #expect(watch.elapsed(at: t0.addingTimeInterval(999)) == 0)
        #expect(watch.laps.isEmpty)
    }
}
