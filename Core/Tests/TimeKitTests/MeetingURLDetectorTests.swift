import Foundation
import Testing
@testable import TimeKit

@Suite("MeetingURLDetector")
struct MeetingURLDetectorTests {

    @Test("Zoom join link in notes")
    func zoom() {
        let link = MeetingURLDetector.detect(in: [
            nil,
            "Agenda attached.\nJoin: https://us02web.zoom.us/j/1234567890?pwd=abc",
        ])
        #expect(link?.service == .zoom)
        #expect(link?.url.absoluteString == "https://us02web.zoom.us/j/1234567890?pwd=abc")
    }

    @Test("Google Meet in the location field")
    func meet() {
        let link = MeetingURLDetector.detect(in: ["https://meet.google.com/abc-defg-hij"])
        #expect(link?.service == .meet)
    }

    @Test("Teams meetup-join deep link")
    func teams() {
        let link = MeetingURLDetector.detect(in: [
            "https://teams.microsoft.com/l/meetup-join/19%3ameeting_xyz/0",
        ])
        #expect(link?.service == .teams)
    }

    @Test("Webex personal room")
    func webex() {
        let link = MeetingURLDetector.detect(in: ["https://company.webex.com/meet/neeraj"])
        #expect(link?.service == .webex)
    }

    @Test("FaceTime link")
    func facetime() {
        let link = MeetingURLDetector.detect(in: ["https://facetime.apple.com/join#v=1&p=abc"])
        #expect(link?.service == .facetime)
    }

    @Test("Known service beats an earlier generic link")
    func knownBeatsGeneric() {
        let link = MeetingURLDetector.detect(in: [
            "Docs: https://example.com/agenda then https://meet.google.com/abc-defg-hij",
        ])
        #expect(link?.service == .meet)
    }

    @Test("Generic https fallback when nothing is recognized")
    func genericFallback() {
        let link = MeetingURLDetector.detect(in: [
            "Dial in here: https://conference.example.io/room/42.",
        ])
        #expect(link?.service == .generic)
        // Trailing sentence punctuation is trimmed.
        #expect(link?.url.absoluteString == "https://conference.example.io/room/42")
    }

    @Test("No URLs → nil")
    func nothing() {
        #expect(MeetingURLDetector.detect(in: ["Standup in room 4", nil]) == nil)
    }
}
