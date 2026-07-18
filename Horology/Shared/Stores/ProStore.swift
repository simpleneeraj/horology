import Foundation
import Observation
import StoreKit

/// Which paid feature a paywall was triggered by. Contextual paywalls name
/// the feature the user just bumped into — that context is why conversion
/// works, so the enum travels with every paywall presentation.
enum ProFeature: String {
    case unlimitedClocks
    case unlimitedTimers
    case midnightTheme
}

/// The single source of truth for "does this user have Pro?" — now backed
/// by real StoreKit 2 entitlements.
///
/// How StoreKit 2 works, in one breath: the App Store keeps the receipt;
/// `Transaction.currentEntitlements` streams the verified purchases this
/// Apple ID owns right now; `Transaction.updates` pushes changes (renewals,
/// refunds, purchases made on another device) while the app runs. We fold
/// both into one boolean.
///
/// This class is ALSO the abstraction seam for a future direct-download Mac
/// build sold via a merchant of record (Dodo Payments): that build would set
/// `isPro` from a license key instead — none of the feature gates would change.
@Observable
@MainActor
final class ProStore {

    enum ProductID {
        static let monthly = "com.neeraj.horology.pro.monthly"
        static let yearly = "com.neeraj.horology.pro.yearly"
        static let lifetime = "com.neeraj.horology.pro.lifetime"
        static let all: Set<String> = [monthly, yearly, lifetime]
    }

    /// Matches the subscription group id in Config/Horology.storekit.
    static let subscriptionGroupID = "F1E2D3C4"

    /// Free-tier limits, named so call sites read as English.
    static let freeClockLimit = 3
    static let freeTimerLimit = 2

    private(set) var isPro = false
    /// The lifetime product, loaded for the paywall's one-time-purchase row.
    private(set) var lifetimeProduct: Product?

    /// Local unlock override — the same seam a future license-key Mac build
    /// would use. When `UserDefaults` key `devProUnlock` is true, Pro is on
    /// regardless of StoreKit entitlements (used for local/dev unlocks).
    static let overrideDefaultsKey = "devProUnlock"
    private var overrideUnlock: Bool {
        UserDefaults.standard.bool(forKey: Self.overrideDefaultsKey)
    }

    private var updatesTask: Task<Void, Never>?

    init() {
        // One long-lived listener for entitlement changes, alive as long
        // as the store (i.e., the app).
        updatesTask = Task { [weak self] in
            await self?.refreshEntitlements()
            await self?.loadProducts()
            for await _ in Transaction.updates {
                await self?.refreshEntitlements()
            }
        }
    }

    func isUnlocked(_ feature: ProFeature) -> Bool {
        isPro
    }

    // MARK: Purchasing

    func purchaseLifetime() async {
        guard let lifetimeProduct else { return }
        // `purchase()` shows the system sheet; a `.success` comes back with
        // a signed transaction we must verify and finish.
        guard let result = try? await lifetimeProduct.purchase() else { return }
        if case .success(let verification) = result,
           case .verified(let transaction) = verification {
            await transaction.finish()
            await refreshEntitlements()
        }
    }

    /// "Restore purchases" — asks the App Store to re-sync this Apple ID.
    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlements()
    }

    /// Re-derives `isPro` from the verified entitlements stream.
    func refreshEntitlements() async {
        var pro = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               ProductID.all.contains(transaction.productID),
               transaction.revocationDate == nil {
                pro = true
            }
        }
        isPro = pro || overrideUnlock
    }

    private func loadProducts() async {
        let products = (try? await Product.products(for: [ProductID.lifetime])) ?? []
        lifetimeProduct = products.first
    }
}
