import Foundation
import StoreKit

// MARK: - StoreKit subscription manager (DishPlan Pro)
//
// Products (App Store Connect IDs):
//   com.geodev.dishplan.pro.monthly   $9.99 / month
//   com.geodev.dishplan.pro.yearly    $29.99 / year, 7-day free trial
//
// The yearly plan is the one with the trial — matching the observed TapCook
// pricing. Monthly bills immediately.

@Observable
final class SubscriptionManager {
    static let monthlyID = "com.geodev.dishplan.pro.monthly"
    static let yearlyID = "com.geodev.dishplan.pro.yearly"

    var products: [Product] = []
    var isPurchasing = false
    var lastError: String?

    var yearlyProduct: Product? { products.first { $0.id == Self.yearlyID } }
    var monthlyProduct: Product? { products.first { $0.id == Self.monthlyID } }

    /// Load the products from the App Store.
    @MainActor
    func loadProducts() async {
        do {
            let ids = [Self.monthlyID, Self.yearlyID]
            let fetched = try await Product.products(for: ids)
            products = fetched.sorted { $0.id == Self.yearlyID && $1.id != Self.yearlyID }
        } catch {
            lastError = error.localizedDescription
        }
    }

    /// Buy a product by ID and report success.
    @MainActor
    func purchase(_ productID: String) async -> Bool {
        guard let product = products.first(where: { $0.id == productID }) else {
            lastError = "Product not available."
            return false
        }
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                switch verification {
                case .verified(let transaction):
                    await transaction.finish()
                    return true
                case .unverified:
                    lastError = "Purchase could not be verified."
                    return false
                }
            case .userCancelled, .pending:
                return false
            @unknown default:
                return false
            }
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    /// Restore purchases (App Store "Restore" requirement).
    @MainActor
    func restore() async -> Bool {
        do {
            try await AppStore.sync()
            return await hasActiveSubscription()
        } catch {
            lastError = error.localizedDescription
            return false
        }
    }

    /// Check the current entitlement.
    @MainActor
    func hasActiveSubscription() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.monthlyID || transaction.productID == Self.yearlyID {
                return true
            }
        }
        return false
    }
}
