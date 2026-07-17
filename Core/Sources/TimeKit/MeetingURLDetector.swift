import Foundation

/// A video-call link found inside a calendar event.
public struct MeetingLink: Sendable, Equatable {
    public enum Service: String, Sendable {
        case zoom, meet, teams, webex, facetime, generic
    }

    public let url: URL
    public let service: Service

    public init(url: URL, service: Service) {
        self.url = url
        self.service = service
    }
}

/// Finds the "Join" link in an event's URL/location/notes.
///
/// Pure string logic — no EventKit — so it lives in Core and is tested
/// headless. The macOS Meeting Mode feeds it the event's fields in
/// priority order (url, location, notes).
public enum MeetingURLDetector {

    /// Scans the given texts (nil-safe, in priority order) and returns the
    /// best link: the first URL recognized as a known meeting service, or —
    /// only if no known service appears anywhere — the first https URL at
    /// all (the "generic" fallback for services we don't know yet).
    public static func detect(in texts: [String?]) -> MeetingLink? {
        var firstGeneric: MeetingLink?

        for text in texts {
            guard let text, !text.isEmpty else { continue }
            for url in urls(in: text) {
                let service = classify(url)
                if service != .generic {
                    return MeetingLink(url: url, service: service)
                }
                if firstGeneric == nil {
                    firstGeneric = MeetingLink(url: url, service: .generic)
                }
            }
        }
        return firstGeneric
    }

    /// All http(s) URLs in a blob of text, in order of appearance.
    static func urls(in text: String) -> [URL] {
        // One deliberately-simple pattern: scheme + everything that isn't
        // whitespace or an obvious delimiter. Calendar notes are messy
        // (HTML, angle brackets), so we trim trailing punctuation too.
        let pattern = /https?:\/\/[^\s<>"')\]]+/
        return text.matches(of: pattern).compactMap { match in
            var candidate = String(match.output)
            // Links in prose often end with sentence punctuation.
            while let last = candidate.last, ".,;:!?".contains(last) {
                candidate.removeLast()
            }
            return URL(string: candidate)
        }
    }

    /// Which service does this URL belong to?
    static func classify(_ url: URL) -> MeetingLink.Service {
        let host = (url.host() ?? "").lowercased()
        let path = url.path().lowercased()

        if host.hasSuffix("zoom.us") || host.hasSuffix("zoomgov.com") {
            // Join links look like /j/123456789 or /wc/join/...
            if path.contains("/j/") || path.contains("/join") || path.contains("/wc/") {
                return .zoom
            }
            return .zoom
        }
        if host == "meet.google.com" { return .meet }
        if host.hasSuffix("teams.microsoft.com") || host.hasSuffix("teams.live.com") {
            return path.contains("meetup-join") || path.contains("/l/") ? .teams : .teams
        }
        if host.hasSuffix(".webex.com") { return .webex }
        if host == "facetime.apple.com" { return .facetime }
        return .generic
    }
}
