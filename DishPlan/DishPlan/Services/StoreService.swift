import Foundation
import UserNotifications

// MARK: - Kroger Developer API (real client, configuration-driven)
//
// Real store prices come from the Kroger Developer API when a client ID/secret
// is configured (KrogerConfig). Without credentials the app keeps using the
// bundled regular-price estimates, so the app still works offline.
//
// Flow (Kroger Public API v1):
//   1) POST https://api.kroger.com/v1/connect/oauth2/token   (client_credentials, scope=product.compact)
//      -> access_token (30 min)
//   2) GET  https://api.kroger.com/v1/locations?filter.zipCode.near=ZIP&filter.limit=1
//      -> locationId (a specific store in the user's ZIP)
//   3) GET  https://api.kroger.com/v1/products?filter.term=<ingredient>&filter.locationId=<id>&filter.limit=1
//      -> items[0].price.regular + items[0].aisleLocations[0].description
//
// We only read regular prices (never sale/promo) so estimates behave like the
// listing's "never a sale" rule.

struct KrogerConfig: Codable, Equatable {
    var clientID: String = ""
    var clientSecret: String = ""
    var zipCode: String = ""

    var isConfigured: Bool {
        !clientID.isEmpty && !clientSecret.isEmpty && !zipCode.isEmpty
    }

    static let storageKey = "DishPlan.KrogerConfig.v1"

    static func load() -> KrogerConfig {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let c = try? JSONDecoder().decode(KrogerConfig.self, from: data) else { return KrogerConfig() }
        return c
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            UserDefaults.standard.set(data, forKey: Self.storageKey)
        }
    }
}

struct KrogerPrice: Codable, Equatable {
    var regular: Double
    var description: String      // product description
    var aisle: String?           // aisle description if present
}

enum KrogerError: Error, LocalizedError {
    case notConfigured
    case tokenFailed(Int)
    case requestFailed(Int)
    case noResults
    case decoding

    var errorDescription: String? {
        switch self {
        case .notConfigured: return "Kroger API is not configured."
        case .tokenFailed(let c): return "Kroger auth failed (HTTP \(c))."
        case .requestFailed(let c): return "Kroger request failed (HTTP \(c))."
        case .noResults: return "No Kroger product matched that ingredient."
        case .decoding: return "Kroger returned an unexpected response."
        }
    }
}

final class KrogerClient {
    private var token: String?
    private var tokenExpiresAt: Date = .distantPast
    private var locationId: String?
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    // MARK: Token (client_credentials)

    private func accessToken(config: KrogerConfig) async throws -> String {
        if let token, Date() < tokenExpiresAt { return token }

        guard let url = URL(string: "https://api.kroger.com/v1/connect/oauth2/token") else {
            throw KrogerError.notConfigured
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        let basic = Data("\(config.clientID):\(config.clientSecret)".utf8).base64EncodedString()
        request.setValue("Basic \(basic)", forHTTPHeaderField: "Authorization")
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        request.httpBody = Data("grant_type=client_credentials&scope=product.compact".utf8)

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw KrogerError.decoding }
        guard (200..<300).contains(http.statusCode) else { throw KrogerError.tokenFailed(http.statusCode) }

        struct TokenResponse: Decodable {
            let access_token: String
            let expires_in: Double?
        }
        guard let decoded = try? JSONDecoder().decode(TokenResponse.self, from: data) else {
            throw KrogerError.decoding
        }
        token = decoded.access_token
        let ttl = decoded.expires_in ?? 1800
        tokenExpiresAt = Date().addingTimeInterval(max(60, ttl - 60))
        return decoded.access_token
    }

    // MARK: Location lookup (ZIP -> locationId)

    func locationId(config: KrogerConfig) async throws -> String {
        if let locationId { return locationId }
        let token = try await accessToken(config: config)

        var comps = URLComponents(string: "https://api.kroger.com/v1/locations")!
        comps.queryItems = [
            URLQueryItem(name: "filter.zipCode.near", value: config.zipCode),
            URLQueryItem(name: "filter.limit", value: "1"),
        ]
        var request = URLRequest(url: comps.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw KrogerError.decoding }
        guard (200..<300).contains(http.statusCode) else { throw KrogerError.requestFailed(http.statusCode) }

        struct LocationsResponse: Decodable {
            struct Loc: Decodable { let locationId: String }
            let data: [Loc]
        }
        guard let decoded = try? JSONDecoder().decode(LocationsResponse.self, from: data),
              let first = decoded.data.first else {
            throw KrogerError.noResults
        }
        locationId = first.locationId
        return first.locationId
    }

    // MARK: Product search (term -> regular price + aisle)

    func price(for term: String, config: KrogerConfig) async throws -> KrogerPrice {
        let token = try await accessToken(config: config)
        let location = try await locationId(config: config)

        var comps = URLComponents(string: "https://api.kroger.com/v1/products")!
        comps.queryItems = [
            URLQueryItem(name: "filter.term", value: term),
            URLQueryItem(name: "filter.locationId", value: location),
            URLQueryItem(name: "filter.limit", value: "1"),
            URLQueryItem(name: "filter.fulfillment", value: "aisle"),
        ]
        var request = URLRequest(url: comps.url!)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw KrogerError.decoding }
        guard (200..<300).contains(http.statusCode) else { throw KrogerError.requestFailed(http.statusCode) }

        struct ProductsResponse: Decodable {
            struct Item: Decodable {
                struct ItemPrice: Decodable { let regular: Double? }
                struct Aisle: Decodable { let description: String? }
                let description: String?
                let price: ItemPrice?
                let aisleLocations: [Aisle]?
            }
            let data: [Item]
        }
        guard let decoded = try? JSONDecoder().decode(ProductsResponse.self, from: data),
              let item = decoded.data.first,
              let regular = item.price?.regular else {
            throw KrogerError.noResults
        }
        return KrogerPrice(
            regular: regular,
            description: item.description ?? term,
            aisle: item.aisleLocations?.first?.description
        )
    }
}

/// Adds live-price lookup on top of the bundled estimates. When a Kroger config
/// is present, each basket line is repriced from the Kroger API; failures keep
/// the estimate (never breaks the list).
extension MealPlanner {
    static func applyKrogerPrices(
        to basket: inout [GroceryItem],
        config: KrogerConfig
    ) async -> (updated: Int, failed: Int) {
        guard config.isConfigured else { return (0, 0) }
        let client = KrogerClient()
        var updated = 0
        var failed = 0

        for i in basket.indices {
            let name = basket[i].name
            do {
                let price = try await client.price(for: name, config: config)
                // Regular store price × packs (total price is per-pack in our model).
                let perPack = price.regular
                basket[i].price = perPack * Double(max(basket[i].packs, 1))
                if let aisle = price.aisle {
                    basket[i].aisle = aisle
                }
                updated += 1
            } catch {
                failed += 1
            }
        }
        return (updated, failed)
    }
}

// MARK: - Handoff + export + reminders

enum StoreServiceAPI {
    /// Build a shoppable list handoff URL. Instacart is approval-based, so
    /// until approved we hand the user to the store search for their items.
    static func handoffURL(for store: GroceryStore, items: [GroceryItem]) -> URL? {
        let q = query(for: items)
        switch store {
        case .kroger: return URL(string: "https://www.kroger.com/search?query=\(q)")
        case .instacart: return URL(string: "https://www.instacart.com/store/search?query=\(q)")
        case .walmart: return URL(string: "https://www.walmart.com/search?q=\(q)")
        }
    }

    /// Export providers observed in the listing: Instacart and DoorDash.
    static let exportProviders = ["Instacart", "DoorDash"]

    static func exportURL(provider: String, items: [GroceryItem]) -> URL? {
        let q = query(for: items)
        switch provider {
        case "Instacart": return URL(string: "https://www.instacart.com/store/search?query=\(q)")
        case "DoorDash": return URL(string: "https://www.doordash.com/search/store/\(q)/")
        default: return nil
        }
    }

    private static func query(for items: [GroceryItem]) -> String {
        items.prefix(8).map { $0.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "" }
            .joined(separator: "%20")
    }
}

// MARK: - Local reminders (UNUserNotificationCenter)

enum ReminderService {
    static let identifierPrefix = "dishplan.reminder."

    /// Request notification permission (idempotent).
    static func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    /// Schedule the two recurring reminders from settings: dinner tonight at 17:00,
    /// shopping day at 09:00. Local-only (no push server), matching the listing.
    static func scheduleAll(settings: AppSettings) async {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [
            identifierPrefix + "dinner", identifierPrefix + "shopping",
        ])

        // Dinner tonight (weekday of today), 17:00.
        let dinner = UNMutableNotificationContent()
        dinner.title = "What's for dinner?"
        dinner.body = "Tonight: \(settings.planDinnerTitle())"
        dinner.sound = .default
        var dinnerComps = DateComponents()
        dinnerComps.hour = 17
        dinnerComps.minute = 0
        let dinnerTrigger = UNCalendarNotificationTrigger(dateMatching: dinnerComps, repeats: true)
        let dinnerReq = UNNotificationRequest(
            identifier: identifierPrefix + "dinner", content: dinner, trigger: dinnerTrigger)
        try? await center.add(dinnerReq)

        // Shopping reminder on the chosen shopping day at 09:00.
        let shopping = UNMutableNotificationContent()
        shopping.title = "Time to shop"
        shopping.body = "Your DishPlan grocery list is ready."
        shopping.sound = .default
        var shopComps = DateComponents()
        shopComps.weekday = settings.shoppingDay + 1   // Calendar weekday: 1 = Sunday
        shopComps.hour = 9
        shopComps.minute = 0
        let shopTrigger = UNCalendarNotificationTrigger(dateMatching: shopComps, repeats: true)
        let shopReq = UNNotificationRequest(
            identifier: identifierPrefix + "shopping", content: shopping, trigger: shopTrigger)
        try? await center.add(shopReq)
    }
}

// MARK: - Household sync code

/// The listing says a code shares a household's plan across two phones.
/// Until a backend is wired, the code is generated and can be applied locally
/// to copy the current household settings, and the UI explains that sync is
/// pending.
enum HouseholdSync {
    static func makeCode() -> String {
        let chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        return String((0..<6).map { _ in chars.randomElement()! })
    }
}
