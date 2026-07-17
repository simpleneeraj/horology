import Testing
@testable import TimeKit

// Swift Testing (`import Testing`) is Apple's modern test framework:
// a function marked @Test is a test; #expect(...) is an assertion.
// Run every test in this package with:  swift test --package-path Core

@Test func packageCompilesAndLinks() {
    #expect(TimeKit.version == 1)
}
