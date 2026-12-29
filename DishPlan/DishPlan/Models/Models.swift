import Foundation
import SwiftUI

// MARK: - Stores (max 3 in MVP)

enum GroceryStore: String, CaseIterable, Identifiable, Codable {
    case kroger = "Kroger"
    case instacart = "Instacart"
    case walmart = "Walmart"

    var id: String { rawValue }

    var symbol: String {
        switch self {
        case .kroger: return "storefront"
        case .instacart: return "cart"
        case .walmart: return "sparkles"
        }
    }

    /// Handoff link (MVP: web URL; deep links can be added per SDK approval).
    var handoffURL: URL? {
        switch self {
        case .kroger: return URL(string: "https://www.kroger.com")
        case .instacart: return URL(string: "https://www.instacart.com")
        case .walmart: return URL(string: "https://www.walmart.com")
        }
    }
}

// MARK: - Ingredient

struct Ingredient: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var quantity: Double       // amount the recipe needs (in `unit`)
    var unit: String           // recipe unit, e.g. "clove", "tbsp", "lb"
    var aisle: String
    /// The pack you actually buy at the store (e.g. a 2 oz jar, a 1 lb pack).
    /// Whole-pack pricing: you pay for this pack, not per teaspoon.
    var packSize: Double
    var packUnit: String
    var packPrice: Double
    /// Rough kcal for one `unit` of this ingredient (generic reference data).
    var caloriesPerUnit: Double = 0

    /// Cost of the amount needed if priced per recipe unit (for reference only).
    var recipeCost: Double {
        let perUnit = packPrice / max(packSize, 0.0001)
        return quantity * perUnit
    }
}

// MARK: - Recipe

struct Recipe: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var ingredients: [Ingredient]
    var instructions: String
    var servings: Int
    var readyInMinutes: Int
    var dietTags: [String] = []   // "paleo", "keto"
    /// Observed on the dinner row: "❄ freeze the salmon". Set when a recipe's
    /// protein/produce is better frozen if not cooked this week.
    var thawNote: String? = nil
    /// Asset name for the dish photo.
    var imageName: String? = nil
    /// Community thumbs counts, shown on rows ("👍 46 👎 10") and in the detail.
    var communityUp: Int? = nil
    var communityDown: Int? = nil

    var upCount: Int { communityUp ?? 0 }
    var downCount: Int { communityDown ?? 0 }

    /// Whole-pack cost of this recipe: each ingredient rounds up to a full pack.
    var totalPrice: Double { ingredients.reduce(0) { $0 + $1.packPrice } }

    /// Rough calories for the whole recipe, from generic ingredient data.
    var calories: Double { ingredients.reduce(0) { $0 + $1.quantity * $1.caloriesPerUnit } }
    /// Calories per serving (the "cal" number shown on rows and in the detail).
    var caloriesPerServing: Int { Int((calories / Double(max(servings, 1))).rounded()) }

    func scaled(to servings: Int) -> Recipe {
        let factor = Double(servings) / Double(max(self.servings, 1))
        var copy = self
        copy.id = id
        copy.servings = servings
        copy.ingredients = ingredients.map { ing in
            var i = ing
            i.quantity = (ing.quantity * factor * 100).rounded() / 100
            return i
        }
        return copy
    }
}

// MARK: - Dinner assignment (one night)

struct DinnerAssignment: Identifiable, Codable, Hashable {
    var id = UUID()
    var nightIndex: Int              // 0 = Sunday ... 6 = Saturday
    var recipe: Recipe
    var servings: Int
    var isSkipped: Bool = false
    var rating: Int? = nil           // 1...5
    var movedFromNight: Int? = nil
    /// "I cooked it" — drives the weekly progress on Home.
    var cooked: Bool = false
    /// Thumbs vote: 1 = up, -1 = down, nil = none.
    var thumb: Int? = nil

    var effectivePrice: Double { isSkipped ? 0 : recipe.scaled(to: servings).totalPrice }
}

// MARK: - Pantry item

struct PantryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var quantity: Double
    var unit: String

    static let common: [PantryItem] = [
        PantryItem(name: "Salt", quantity: 1, unit: "each"),
        PantryItem(name: "Black pepper", quantity: 1, unit: "each"),
        PantryItem(name: "Olive oil", quantity: 1, unit: "bottle"),
        PantryItem(name: "Garlic", quantity: 1, unit: "head"),
        PantryItem(name: "Onion", quantity: 1, unit: "each"),
    ]
}

// MARK: - Grocery list item (priced pack line)

struct GroceryItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var packs: Int              // how many packs to buy
    var packSize: Double
    var packUnit: String
    var aisle: String           // e.g. "Produce"
    var price: Double           // packs × pack price
    var isPurchased: Bool = false
    var pantryDeducted: Double = 0   // amount already on hand, in packUnit
    /// When the pack is bigger than the week needs, what to do with the extra.
    var leftoverHint: String? = nil

    /// Display like TapCook's grocery rows: "1× 1 lb", "2× 3 count".
    var packLabel: String {
        let size = packSize == packSize.rounded() ? String(Int(packSize)) : String(format: "%.1f", packSize)
        return "\(packs)× \(size) \(packUnit)"
    }
}

// MARK: - Weekly plan

struct WeekPlan: Codable, Hashable {
    var weekStart: Date
    var dinners: [DinnerAssignment]      // always 7, ordered Sun..Sat
    var basket: [GroceryItem]
    /// Leftovers from oversized packs, kept for the "Storing it" tab.
    var storing: [StoredItem] = []

    var totalDinnerPrice: Double { dinners.reduce(0) { $0 + $1.effectivePrice } }
    var totalBasketPrice: Double { basket.filter { !$0.isPurchased }.reduce(0) { $0 + $1.price } }
    var activeCount: Int { dinners.filter { !$0.isSkipped }.count }
    var cookedCount: Int { dinners.filter { !$0.isSkipped && $0.cooked }.count }
}

/// Something left over from a bigger pack, for the "Storing it" tab.
struct StoredItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var quantity: Double
    var unit: String
    var note: String
}

// MARK: - App settings (UserDefaults-backed)

@Observable
final class AppSettings {
    var zipCode: String = ""
    var store: GroceryStore = .kroger
    var peopleCount: Int = 2
    var budget: Double = 120
    var cookingNights: Set<Int> = Set(1...5)
    var shoppingDay: Int = 0
    var paleoFilter: Bool = false
    var ketoFilter: Bool = false
    var excludedIngredients: [String] = []
    var householdCode: String = ""
    var freeWeekUsed: Bool = false

    // Observed onboarding steps from the public listing/screens:
    var primaryGoal: String = ""          // e.g. "Spending way too much on groceries"
    var dietType: String = "Anything"     // "Anything" | "High protein" ...
    var appliances: Set<String> = []      // "Oven", "Slow cooker", "Stovetop"
    var allergies: [String] = []          // convenience only — not allergen control
    var cheapestWeek: Bool = false
    var kidFriendly: Bool = false
    var referralCode: String = ""
    /// Recipes the user marked with a thumbs-up / hid (hidden excluded from planning).
    var favoriteRecipeIDs: [UUID] = []
    var hiddenRecipeIDs: [UUID] = []

    // Subscription: $9.99/month or $29.99/year, 7-day free trial on yearly.
    var trialStartDate: Date? = nil
    var isSubscribed: Bool = false
    var plan: SubscriptionPlan = .yearly

    enum SubscriptionPlan: String, Codable, CaseIterable {
        case monthly = "Monthly"
        case yearly = "Yearly"
    }

    var trialActive: Bool {
        guard let start = trialStartDate, !isSubscribed else { return false }
        return Date().timeIntervalSince(start) < 7 * 24 * 3600
    }

    /// Subscription gate: the plan screen requires an active trial or paid plan.
    var hasAccess: Bool { trialActive || isSubscribed }

    var isPro: Bool { isSubscribed }

    var priceLabel: String {
        plan == .yearly ? "$29.99/year · 7-day free trial" : "$9.99/month"
    }

    var nightNames: [String] { ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"] }

    /// Title of the current dinner for "today", read from the saved plan (for the
    /// dinner reminder body). Returns a generic line when no plan is saved yet.
    func planDinnerTitle() -> String {
        guard let data = UserDefaults.standard.data(forKey: "DishPlan.Plan.v1"),
              let plan = try? JSONDecoder().decode(WeekPlan.self, from: data),
              !plan.dinners.isEmpty else { return "your planned dinner" }
        let weekday = Calendar.current.component(.weekday, from: Date()) - 1  // 0 = Sunday
        let dinner = plan.dinners.first { $0.nightIndex == weekday && !$0.isSkipped }
            ?? plan.dinners.first { !$0.isSkipped }
        return dinner?.recipe.title ?? "your planned dinner"
    }

    /// True only after the user finishes the final onboarding step (not merely
    /// once a ZIP is typed — the ZIP is bound live and would otherwise cut the
    /// flow short at step 1).
    var onboardingComplete: Bool = false

    var hasCompletedOnboarding: Bool { onboardingComplete }

    /// Shared singleton so @Bindable views can bind to the same instance.
    static let shared = AppSettings()

    // MARK: persistence

    private static let key = "DishPlan.AppSettings.v1"

    private struct Snapshot: Codable {
        var zipCode: String
        var store: GroceryStore
        var peopleCount: Int
        var budget: Double
        var cookingNights: [Int]
        var shoppingDay: Int
        var paleoFilter: Bool
        var ketoFilter: Bool
        var excludedIngredients: [String]
        var householdCode: String
        var freeWeekUsed: Bool
        var primaryGoal: String?
        var dietType: String?
        var appliances: [String]?
        var allergies: [String]?
        var cheapestWeek: Bool?
        var kidFriendly: Bool?
        var trialStartDate: Date?
        var isSubscribed: Bool?
        var plan: SubscriptionPlan?
        var onboardingComplete: Bool?
        var referralCode: String?
        var favoriteRecipeIDs: [UUID]?
        var hiddenRecipeIDs: [UUID]?
    }

    func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.key),
              let s = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        zipCode = s.zipCode
        store = s.store
        peopleCount = s.peopleCount
        budget = s.budget
        cookingNights = Set(s.cookingNights)
        shoppingDay = s.shoppingDay
        paleoFilter = s.paleoFilter
        ketoFilter = s.ketoFilter
        excludedIngredients = s.excludedIngredients
        householdCode = s.householdCode
        freeWeekUsed = s.freeWeekUsed
        primaryGoal = s.primaryGoal ?? ""
        dietType = s.dietType ?? "Anything"
        appliances = Set(s.appliances ?? [])
        allergies = s.allergies ?? []
        cheapestWeek = s.cheapestWeek ?? false
        kidFriendly = s.kidFriendly ?? false
        trialStartDate = s.trialStartDate
        isSubscribed = s.isSubscribed ?? false
        plan = s.plan ?? .yearly
        onboardingComplete = s.onboardingComplete ?? false
        referralCode = s.referralCode ?? ""
        favoriteRecipeIDs = s.favoriteRecipeIDs ?? []
        hiddenRecipeIDs = s.hiddenRecipeIDs ?? []
    }

    func save() {
        let s = Snapshot(
            zipCode: zipCode, store: store, peopleCount: peopleCount, budget: budget,
            cookingNights: cookingNights.sorted(), shoppingDay: shoppingDay,
            paleoFilter: paleoFilter, ketoFilter: ketoFilter,
            excludedIngredients: excludedIngredients, householdCode: householdCode,
            freeWeekUsed: freeWeekUsed,
            primaryGoal: primaryGoal, dietType: dietType,
            appliances: Array(appliances), allergies: allergies,
            cheapestWeek: cheapestWeek, kidFriendly: kidFriendly,
            trialStartDate: trialStartDate, isSubscribed: isSubscribed, plan: plan,
            onboardingComplete: onboardingComplete,
            referralCode: referralCode,
            favoriteRecipeIDs: favoriteRecipeIDs,
            hiddenRecipeIDs: hiddenRecipeIDs
        )
        if let data = try? JSONEncoder().encode(s) {
            UserDefaults.standard.set(data, forKey: Self.key)
        }
    }
}
