import SwiftUI

@main
struct DishPlanApp: App {
    @State private var settings = AppSettings.shared
    @State private var store = PlanStore()

    init() {
        let s = AppSettings.shared
        s.load()

        // UI-test / debug seed: `-DishPlanSeedOnboarding YES` populates a sample household
        // so screenshots of the main flow can be captured without manual onboarding.
        if ProcessInfo.processInfo.arguments.contains("-DishPlanSeedOnboarding") {
            if s.zipCode.isEmpty {
                s.zipCode = "94103"
                s.store = .kroger
                s.peopleCount = 2
                s.budget = 120
                s.cookingNights = Set(1...5)
                s.shoppingDay = 0
                s.primaryGoal = "Spending way too much on groceries"
                s.dietType = "Anything"
                s.trialStartDate = Date()
                s.onboardingComplete = true
                s.save()
            }
        }
        // Debug: presets filled but onboarding stopped at the generating step,
        // to exercise loading → paywall → main.
        if ProcessInfo.processInfo.arguments.contains("-DishPlanOnboardAtGenerating") {
            if s.zipCode.isEmpty {
                s.zipCode = "94103"
                s.store = .kroger
                s.peopleCount = 2
                s.budget = 120
                s.cookingNights = Set(1...5)
                s.shoppingDay = 0
                s.dietType = "Anything"
                s.primaryGoal = "Spending way too much on groceries"
                s.onboardingComplete = false
                s.trialStartDate = nil
                s.isSubscribed = false
                s.save()
            }
        }

        // Always mark onboarding complete when the seeded plan exists.
        if ProcessInfo.processInfo.arguments.contains("-DishPlanSeedOnboarding") {
            if !s.onboardingComplete {
                s.onboardingComplete = true
                s.trialStartDate = s.trialStartDate ?? Date()
                s.save()
            }
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(settings)
                .environment(store)
        }
    }
}

/// App-level state shared across tabs.
@Observable
final class PlanStore {
    var currentPlan: WeekPlan?
    /// Future weeks beyond this one: offset 1 = next week, offset 2 = the week after.
    var futurePlans: [Int: WeekPlan] = [:]
    var pantry: [PantryItem] = PantryItem.common
    var history: [WeekPlan] = []     // previous weeks (most recent first)
    /// Which week the Plan tab shows: -1 previous, 0 this week, 1 next week, 2 week after.
    var weekOffset: Int = 0

    func loadPlan(settings: AppSettings) {
        guard currentPlan == nil else { return }
        if let pantryData = UserDefaults.standard.data(forKey: "DishPlan.Pantry.v1"),
           let decodedPantry = try? JSONDecoder().decode([PantryItem].self, from: pantryData) {
            pantry = decodedPantry
        }
        if let data = UserDefaults.standard.data(forKey: "DishPlan.Plan.v1"),
           let decoded = try? JSONDecoder().decode(WeekPlan.self, from: data) {
            currentPlan = decoded
        } else {
            currentPlan = MealPlanner.generateWeek(settings: settings)
            save()
        }
    }

    func save() {
        guard let plan = currentPlan,
              let data = try? JSONEncoder().encode(plan) else { return }
        UserDefaults.standard.set(data, forKey: "DishPlan.Plan.v1")
    }

    /// The plan for the currently selected week tab.
    var displayedPlan: WeekPlan? {
        if weekOffset >= 1 { return futurePlans[weekOffset] ?? currentPlan }
        if weekOffset == -1 { return history.first ?? currentPlan }
        return currentPlan
    }

    /// Replace the displayed plan for the selected week (mutating helper).
    func updateDisplayed(_ transform: (inout WeekPlan) -> Void) {
        if weekOffset >= 1, var p = futurePlans[weekOffset] {
            transform(&p); futurePlans[weekOffset] = p
        } else if weekOffset == -1, !history.isEmpty {
            var p = history[0]; transform(&p); history[0] = p
        } else if var p = currentPlan {
            transform(&p); currentPlan = p
        }
        save()
    }

    /// Ensure the future week at `offset` (1 = next, 2 = week after) exists.
    func ensureFuturePlan(offset: Int, settings: AppSettings) {
        guard offset >= 1, futurePlans[offset] == nil else { return }
        let base = currentPlan ?? MealPlanner.generateWeek(settings: settings)
        let excluded = Set(futurePlans.values.flatMap { $0.dinners.filter { !$0.isSkipped }.map { $0.recipe.id } })
            .union(Set(base.dinners.filter { !$0.isSkipped }.map { $0.recipe.id }))
        let start = base.weekStart.addingTimeInterval(Double(offset) * 7 * 24 * 3600)

        let eligible = MealPlanner.eligibleRecipes(for: settings)
        let pool = (eligible.isEmpty ? RecipeCatalog.all : eligible)
        var rotation = pool.filter { !excluded.contains($0.id) }
        if rotation.isEmpty { rotation = pool }

        var dinners: [DinnerAssignment] = []
        for night in 0..<7 {
            if settings.cookingNights.contains(night) {
                if rotation.isEmpty { rotation = pool }
                let recipe = rotation.removeFirst()
                dinners.append(DinnerAssignment(nightIndex: night, recipe: recipe, servings: settings.peopleCount))
            } else {
                dinners.append(DinnerAssignment(nightIndex: night, recipe: pool[0], servings: settings.peopleCount, isSkipped: true))
            }
        }
        var future = WeekPlan(weekStart: start, dinners: dinners, basket: [])
        let built = MealPlanner.buildBasketWithStoring(for: future, settings: settings, pantry: pantry)
        future.basket = built.basket
        future.storing = built.storing
        futurePlans[offset] = future
        save()
    }

    /// Back-compat alias used elsewhere.
    func ensureNextPlan(settings: AppSettings) { ensureFuturePlan(offset: 1, settings: settings) }

    /// Rebuild the displayed week (keeps it as a fresh plan for that week offset).
    func regenerateDisplayed(settings: AppSettings) {
        let start = displayedPlan?.weekStart ?? Date()
        let fresh = MealPlanner.generateWeek(settings: settings, weekStart: start)
        if weekOffset >= 1 {
            futurePlans[weekOffset] = fresh
        } else {
            if let old = currentPlan { history.insert(old, at: 0); if history.count > 3 { history.removeLast(history.count - 3) } }
            currentPlan = fresh
        }
        save()
    }

    /// Re-price the displayed week's basket after settings changes.
    func refreshDisplayedBasket(settings: AppSettings) {
        if weekOffset >= 1, var p = futurePlans[weekOffset] {
            MealPlanner.refreshBasket(&p, settings: settings, pantry: pantry); futurePlans[weekOffset] = p; save()
        } else if weekOffset == -1, !history.isEmpty {
            var p = history[0]; MealPlanner.refreshBasket(&p, settings: settings, pantry: pantry); history[0] = p; save()
        } else if var p = currentPlan {
            MealPlanner.refreshBasket(&p, settings: settings, pantry: pantry); currentPlan = p; save()
        }
    }

    /// Items that are better bought fresh later (produce/protein/refrigerated).
    static let freshLaterKeywords: [String] = [
        // produce and proteins that are better bought close to cooking
        "lettuce", "spinach", "asparagus", "broccoli", "cherry tomatoes", "zucchini",
        "cucumber", "tomato", "bell pepper", "avocado", "lemon", "green beans",
        "chicken", "beef", "salmon", "ground turkey"
    ]

    /// Combined two-week basket (this week + next week) and the "fresh to grab later" list.
    func twoWeekShop(settings: AppSettings) -> (combined: [GroceryItem], freshLater: [GroceryItem]) {
        ensureFuturePlan(offset: 1, settings: settings)
        let thisBasket = currentPlan?.basket ?? []
        let nextBasket = futurePlans[1]?.basket ?? []

        // Merge by name: sum packs and price.
        var merged: [String: GroceryItem] = [:]
        for item in thisBasket + nextBasket {
            let key = item.name.lowercased()
            if var existing = merged[key] {
                existing.packs += item.packs
                existing.price += item.price
                existing.pantryDeducted += item.pantryDeducted
                merged[key] = existing
            } else {
                merged[key] = item
            }
        }
        let combined = merged.values.sorted { ($0.aisle, $0.name) < ($1.aisle, $1.name) }
        let freshLater = combined.filter { item in
            let n = item.name.lowercased()
            // Exclude preserved/shelf-stable forms that share a produce word.
            if n.contains("sun-dried") || n.contains("crushed") || n.contains("canned") { return false }
            return Self.freshLaterKeywords.contains(where: { n.contains($0) })
        }
        return (combined, freshLater)
    }

    /// Reprice the displayed week's basket from the Kroger API (when configured).
    @MainActor
    func applyLivePrices(config: KrogerConfig) async -> (updated: Int, failed: Int) {
        guard var plan = displayedPlan else { return (0, 0) }
        let result = await MealPlanner.applyKrogerPrices(to: &plan.basket, config: config)
        if weekOffset >= 1 { futurePlans[weekOffset] = plan }
        else if weekOffset == -1, !history.isEmpty { history[0] = plan }
        else { currentPlan = plan }
        save()
        return result
    }

    func clearDisplayedWeek() {
        updateDisplayed { plan in
            for i in plan.dinners.indices { plan.dinners[i].isSkipped = true }
            plan.basket = []
            plan.storing = []
        }
    }

    func regenerate(settings: AppSettings) {
        if let old = currentPlan {
            history.insert(old, at: 0)
            if history.count > 3 { history.removeLast(history.count - 3) }
        }
        currentPlan = MealPlanner.generateWeek(settings: settings)
        save()
    }

    /// Ensure a plan exists after onboarding, without wiping one already built.
    func regenerateIfNeeded(settings: AppSettings) {
        if currentPlan == nil {
            currentPlan = MealPlanner.generateWeek(settings: settings)
            save()
        }
    }

    /// Rebuild the basket after pantry edits.
    func refreshBasket(settings: AppSettings) {
        guard var plan = currentPlan else { return }
        MealPlanner.refreshBasket(&plan, settings: settings, pantry: pantry)
        currentPlan = plan
        save()
    }

    func swap(night: Int, settings: AppSettings) {
        updateDisplayed { plan in
            guard let idx = plan.dinners.firstIndex(where: { $0.nightIndex == night }) else { return }
            let current = plan.dinners[idx].recipe
            let next = MealPlanner.swappedRecipe(for: current, in: plan, settings: settings)
            plan.dinners[idx].recipe = next
            plan.dinners[idx].isSkipped = false
            MealPlanner.refreshBasket(&plan, settings: settings, pantry: pantry)
        }
    }

    func replaceDinner(night: Int, recipe: Recipe, settings: AppSettings) {
        updateDisplayed { plan in
            guard let idx = plan.dinners.firstIndex(where: { $0.nightIndex == night }) else { return }
            plan.dinners[idx].recipe = recipe
            plan.dinners[idx].isSkipped = false
            MealPlanner.refreshBasket(&plan, settings: settings, pantry: pantry)
        }
    }

    func toggleSkip(night: Int, settings: AppSettings) {
        updateDisplayed { plan in
            guard let idx = plan.dinners.firstIndex(where: { $0.nightIndex == night }) else { return }
            plan.dinners[idx].isSkipped.toggle()
            MealPlanner.refreshBasket(&plan, settings: settings, pantry: pantry)
        }
    }

    func updateDinner(night: Int, assignment: DinnerAssignment, settings: AppSettings) {
        updateDisplayed { plan in
            guard let idx = plan.dinners.firstIndex(where: { $0.nightIndex == night }) else { return }
            plan.dinners[idx] = assignment
            MealPlanner.refreshBasket(&plan, settings: settings, pantry: pantry)
        }
        // A thumbs-up saves the recipe to Favorites.
        if assignment.thumb == 1, !settings.favoriteRecipeIDs.contains(assignment.recipe.id) {
            settings.favoriteRecipeIDs.append(assignment.recipe.id)
            settings.save()
        }
    }

    func setCooked(night: Int, cooked: Bool, settings: AppSettings) {
        updateDisplayed { plan in
            guard let idx = plan.dinners.firstIndex(where: { $0.nightIndex == night }) else { return }
            plan.dinners[idx].cooked = cooked
        }
    }

    /// Move the dinner at `from` to the night `to`, swapping with whatever is there
    /// (or landing on a skipped night).
    func rescheduleDinner(from: Int, to: Int, settings: AppSettings) {
        guard from != to else { return }
        updateDisplayed { plan in
            guard let fromIdx = plan.dinners.firstIndex(where: { $0.nightIndex == from }),
                  let toIdx = plan.dinners.firstIndex(where: { $0.nightIndex == to }) else { return }
            if plan.dinners[toIdx].isSkipped {
                let moved = plan.dinners[fromIdx]
                plan.dinners[toIdx].recipe = moved.recipe
                plan.dinners[toIdx].servings = moved.servings
                plan.dinners[toIdx].isSkipped = false
                plan.dinners[toIdx].cooked = false
                plan.dinners[fromIdx].isSkipped = true
                plan.dinners[fromIdx].cooked = false
            } else {
                plan.dinners.swapAt(fromIdx, toIdx)
                for i in plan.dinners.indices { plan.dinners[i].nightIndex = i }
            }
            MealPlanner.refreshBasket(&plan, settings: settings, pantry: pantry)
        }
    }

    func moveDinner(from night: Int, settings: AppSettings) {
        updateDisplayed { plan in
            guard let idx = plan.dinners.firstIndex(where: { $0.nightIndex == night }) else { return }
            let n = plan.dinners.count
            guard n > 1 else { return }
            for step in 1..<n {
                let nextIdx = (idx + step) % n
                if !plan.dinners[nextIdx].isSkipped {
                    plan.dinners.swapAt(idx, nextIdx)
                    for i in plan.dinners.indices { plan.dinners[i].nightIndex = i }
                    return
                }
            }
        }
    }

    func restoreHistory(index: Int) {
        guard index >= 0 && index < history.count else { return }
        let old = history[index]
        if let current = currentPlan {
            history.insert(current, at: 0)
            if history.count > 3 { history.removeLast(history.count - 3) }
        }
        currentPlan = old
        save()
    }

    func togglePurchased(id: UUID) {
        updateDisplayed { plan in
            guard let idx = plan.basket.firstIndex(where: { $0.id == id }) else { return }
            plan.basket[idx].isPurchased.toggle()
        }
    }

    func addOwnItem(name: String) {
        guard !name.isEmpty else { return }
        updateDisplayed { plan in
            plan.basket.append(GroceryItem(name: name, packs: 1, packSize: 1, packUnit: "each", aisle: "Other", price: 0))
        }
    }

    func addPantryItem(_ item: PantryItem) {
        pantry.append(item)
        if var plan = currentPlan {
            MealPlanner.refreshBasket(&plan, settings: AppSettings(), pantry: pantry)
            currentPlan = plan
            save()
        }
        savePantry()
    }

    func removePantryItem(at offsets: IndexSet) {
        pantry.remove(atOffsets: offsets)
        savePantry()
    }

    func removePantry(named name: String) {
        pantry.removeAll { $0.name == name }
        savePantry()
    }

    private func savePantry() {
        if let data = try? JSONEncoder().encode(pantry) {
            UserDefaults.standard.set(data, forKey: "DishPlan.Pantry.v1")
        }
    }
}

struct RootView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    @State private var showGate = false

    var body: some View {
        Group {
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowPaywall") {
                PaywallView()
            } else if settings.hasCompletedOnboarding {
                // Hard paywall observed in the listing: building/viewing a week
                // requires a subscription (after the 7-day trial starts).
                if settings.hasAccess {
                    MainTabView()
                } else {
                    PaywallView()
                }
            } else {
                OnboardingView()
            }
        }
    }
}

// MARK: - Main tabs

struct MainTabView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView()
                .tabItem { Label("Home", systemImage: "house") }
                .tag(0)
            PlanView()
                .tabItem { Label("Plan", systemImage: "calendar") }
                .tag(1)
            GroceryListView()
                .tabItem { Label("Grocery", systemImage: "cart") }
                .tag(2)
            KitchenView()
                .tabItem { Label("Kitchen", systemImage: "cabinet") }
                .tag(3)
            ProfileView()
                .tabItem { Label("You", systemImage: "person") }
                .tag(4)
        }
        .onAppear {
            store.loadPlan(settings: settings)
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowPlan") { selectedTab = 1 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowNext") { selectedTab = 1; store.ensureNextPlan(settings: settings); store.weekOffset = 1 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowList") { selectedTab = 2 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowTwoWeek") { selectedTab = 2 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowStoring") { selectedTab = 2 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowPantry") { selectedTab = 3 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowSettings") { selectedTab = 4 }
        }
    }
}
