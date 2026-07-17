import Foundation
import Observation

/// Which paid feature a paywall was triggered by. Each contextual paywall
/// names the feature the user just bumped into — that context is why
/// conversion works, so the enum travels with every paywall presentation.
enum ProFeature: String {
    case unlimitedClocks
    case statsDashboard
    case customSequences
}

/// The single source of truth for "does this user have Pro?".
///
/// `@Observable` means SwiftUI views that read `isPro` automatically
/// re-render when it changes — no manual notifications.
///
/// Checkpoint 11 replaces the stored flag with real StoreKit 2 entitlement
/// checking. The API surface (isPro / isUnlocked) stays the same, which is
/// also what will let a Dodo-licensed direct-download Mac build plug in
/// later without touching any feature gate.
@Observable
final class ProStore {
    /// Placeholder until StoreKit lands in Checkpoint 11.
    var isPro = false

    /// Free-tier limits, named so call sites read as English.
    static let freeClockLimit = 3
    static let freeTimerLimit = 2

    func isUnlocked(_ feature: ProFeature) -> Bool {
        isPro
    }
}
