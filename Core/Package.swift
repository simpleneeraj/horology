// swift-tools-version: 6.2
//
// This manifest describes the "Core" package — the engine room of Horology.
//
// Why a package instead of putting everything in the app?
//  1. The logic here (time-zone math, session timing, streak rules) is pure
//     Swift with no UI. Keeping it UI-free means we can test it in seconds
//     from the command line:  swift test --package-path Core
//  2. Both the iPhone app, the Mac app, the widgets — and one day an Apple
//     Watch app — import these same modules. Write once, run everywhere.
//
// Rule for this package: NO AppKit or UIKit imports, ever. SwiftUI is allowed
// only in DesignSystem (SwiftUI itself runs on every Apple platform).

import PackageDescription

let package = Package(
    name: "Core",
    // Needed because targets ship localized resources (String Catalogs).
    defaultLocalization: "en",
    // The oldest OS versions the package supports. These match the app targets.
    platforms: [
        .iOS(.v26),
        .macOS(.v26),
    ],
    // Products are what the apps can import. One product per module keeps
    // imports honest: the menu bar code can import TimeKit without dragging
    // the whole design system along.
    products: [
        .library(name: "DesignSystem", targets: ["DesignSystem"]),
        .library(name: "TimeKit", targets: ["TimeKit"]),
        .library(name: "FocusKit", targets: ["FocusKit"]),
        .library(name: "StreakKit", targets: ["StreakKit"]),
    ],
    targets: [
        // The design system: semantic colors, spacing, reusable components.
        // The Resources folder holds Colors.xcassets — the semantic color
        // definitions with light/dark/Midnight variants.
        .target(name: "DesignSystem", resources: [.process("Resources")]),

        // Time-zone math, the offline city database, day/night calculation.
        // Resources: the city database (checkpoint 6) and localized strings.
        .target(name: "TimeKit", resources: [.process("Resources")]),

        // Focus sessions, countdown timers, stopwatch — the timing engines.
        .target(name: "FocusKit"),

        // Streaks and the contribution heatmap. It depends on FocusKit
        // because streaks are computed FROM focus session records.
        .target(name: "StreakKit", dependencies: ["FocusKit"]),

        // Test targets. "Test-first" is the rule for engines: the DST and
        // streak edge-case tests get written BEFORE the implementations.
        .testTarget(name: "TimeKitTests", dependencies: ["TimeKit"]),
        .testTarget(name: "FocusKitTests", dependencies: ["FocusKit"]),
        .testTarget(name: "StreakKitTests", dependencies: ["StreakKit"]),
    ]
)
