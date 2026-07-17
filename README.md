# Horology

**Your whole day, one clock.** A premium, native world-clock + focus/pomodoro +
meeting app for iOS 26 and macOS 26. Local-first, no servers, ever.

## Project layout

```
Horology.xcodeproj      Hand-maintained project: 3 targets (iOS app, macOS app,
                        widget extension) using synchronized folder groups
Config/                 Entitlements, StoreKit test config, xcconfigs
                        (Local.xcconfig is gitignored — put DEVELOPMENT_TEAM there)
Core/                   Local Swift package — the engine room:
  DesignSystem/         Tokens (Spacing/Radius/TypeScale/Motion), HPalette with
                        the Midnight theme, 9 reusable H-components
  TimeKit/              Zone math, offset labels, NOAA day/night, 15k-city DB,
                        meeting-URL detection
  FocusKit/             SessionEngine (pomodoro state machine), timers, stopwatch
  StreakKit/            Streak rules + heatmap grid (timezone-travel safe)
Horology/Shared/        SwiftUI features + SwiftData models compiled into BOTH apps
Horology/iOS|macOS/     Platform entry points, menu bar, Live Activity
Horology/WidgetShared/  App ⇄ widget data contract (app-group container)
HorologyWidgets/        Streak, focus, world-clock widgets + Live Activity UI
Tools/                  generate-cities.swift (DB refresh), lint-tokens.sh
```

## Development

```sh
# Engine tests (no Xcode, no simulator — runs in seconds)
swift test --package-path Core

# Builds
xcodebuild -project Horology.xcodeproj -scheme Horology-macOS build CODE_SIGNING_ALLOWED=NO
xcodebuild -project Horology.xcodeproj -scheme Horology-iOS \
  -destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO

# Design-token lint (no raw colors/spacing in views; 400-line file cap)
bash Tools/lint-tokens.sh
```

Signing: no team is committed. Create `Config/Local.xcconfig` with
`DEVELOPMENT_TEAM = XXXXXXXXXX` to sign with your account. iCloud/CloudKit
sync is schema-ready but intentionally off (`ModelContainerFactory.syncEnabled`).

StoreKit testing: the shared `Horology-iOS` scheme references
`Config/Horology.storekit` (Monthly $2.49 / Yearly $17.99 with 7-day trial /
Lifetime $39.99) so purchases work in the simulator sandbox.

## Ground rules (from the product spec)

- Engines in `Core` are pure `Sendable` value types — no AppKit/UIKit, tested
  headless, watchOS-ready. Sessions are stored in UTC; calendar days are
  derived at render time in the user's current zone (travel never breaks a streak).
- Views use design tokens only — `Tools/lint-tokens.sh` enforces it.
- Paywalls are contextual only (4th clock, 3rd timer, Midnight theme) and
  never appear on first launch.
- The Mac menu bar uses one coalesced timer (1/min idle, 1/sec during a
  countdown) and never loads the city database.

## Data & licenses

City data © [GeoNames](https://www.geonames.org), licensed
[CC-BY 4.0](https://creativecommons.org/licenses/by/4.0/). Regenerate with
`Tools/generate-cities.swift` (see file header).

Everything the app records stays on device. No analytics, no accounts, no network calls.
