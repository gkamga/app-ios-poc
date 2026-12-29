import Foundation

// MARK: - Sample recipe catalog (curated, lean)
// Prices are illustrative USD estimates; live store prices come from
// the Kroger Developer API when configured (see StoreService).

enum RecipeCatalog {
    static let all: [Recipe] = [
        Recipe(
            title: "Sheet-Pan Lemon Garlic Chicken",
            ingredients: [
                Ingredient(name: "Chicken thighs", quantity: 1.5, unit: "lb", aisle: "Meat", packSize: 1.5, packUnit: "lb", packPrice: 8.99, caloriesPerUnit: 800),
                Ingredient(name: "Lemon", quantity: 2, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.69, caloriesPerUnit: 17),
                Ingredient(name: "Garlic", quantity: 3, unit: "clove", aisle: "Produce", packSize: 3, packUnit: "count", packPrice: 2.16, caloriesPerUnit: 5),
                Ingredient(name: "Olive oil", quantity: 2, unit: "tbsp", aisle: "Pantry", packSize: 16.9, packUnit: "fl oz", packPrice: 9.77, caloriesPerUnit: 120),
                Ingredient(name: "Asparagus", quantity: 1, unit: "bunch", aisle: "Produce", packSize: 1, packUnit: "bunch", packPrice: 3.49, caloriesPerUnit: 100),
            ],
            instructions: "Preheat oven to 425°F. Toss chicken and asparagus with lemon, garlic, and olive oil. Roast 20–25 minutes until chicken is cooked through.",
            servings: 4, readyInMinutes: 30, dietTags: ["keto", "paleo"], thawNote: "freeze the extra chicken", imageName: "meal_chicken", communityUp: 46, communityDown: 10),
        Recipe(
            title: "Beef & Broccoli Stir-Fry",
            ingredients: [
                Ingredient(name: "Beef sirloin", quantity: 1, unit: "lb", aisle: "Meat", packSize: 1, packUnit: "lb", packPrice: 7.99, caloriesPerUnit: 900),
                Ingredient(name: "Broccoli", quantity: 1, unit: "head", aisle: "Produce", packSize: 1, packUnit: "head", packPrice: 2.49, caloriesPerUnit: 120),
                Ingredient(name: "Soy sauce", quantity: 3, unit: "tbsp", aisle: "Pantry", packSize: 10, packUnit: "fl oz", packPrice: 3.79, caloriesPerUnit: 8),
                Ingredient(name: "Ginger", quantity: 1, unit: "inch", aisle: "Produce", packSize: 4, packUnit: "oz", packPrice: 1.62, caloriesPerUnit: 10),
                Ingredient(name: "Rice", quantity: 1, unit: "cup", aisle: "Pantry", packSize: 2, packUnit: "lb", packPrice: 2.49, caloriesPerUnit: 680),
            ],
            instructions: "Slice beef thinly. Stir-fry with broccoli, ginger, and soy sauce. Serve over rice.",
            servings: 4, readyInMinutes: 25, dietTags: [], thawNote: "freeze the extra beef", imageName: "meal_beef_broccoli", communityUp: 33, communityDown: 8),
        Recipe(
            title: "Keto Taco Bowl",
            ingredients: [
                Ingredient(name: "Ground turkey", quantity: 1, unit: "lb", aisle: "Meat", packSize: 1, packUnit: "lb", packPrice: 5.49, caloriesPerUnit: 760),
                Ingredient(name: "Avocado", quantity: 1, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 1.49, caloriesPerUnit: 240),
                Ingredient(name: "Lettuce", quantity: 1, unit: "head", aisle: "Produce", packSize: 1, packUnit: "head", packPrice: 1.99, caloriesPerUnit: 70),
                Ingredient(name: "Cheese", quantity: 0.5, unit: "cup", aisle: "Dairy", packSize: 8, packUnit: "oz", packPrice: 2.99, caloriesPerUnit: 400),
                Ingredient(name: "Salsa", quantity: 0.5, unit: "cup", aisle: "Pantry", packSize: 16, packUnit: "oz", packPrice: 3.49, caloriesPerUnit: 80),
            ],
            instructions: "Brown turkey, top with lettuce, avocado, cheese, and salsa over greens instead of tortillas.",
            servings: 4, readyInMinutes: 20, dietTags: ["keto"], imageName: "meal_taco", communityUp: 28, communityDown: 6),
        Recipe(
            title: "Creamy Tuscan Chicken",
            ingredients: [
                Ingredient(name: "Chicken breast", quantity: 1.5, unit: "lb", aisle: "Meat", packSize: 1.5, packUnit: "lb", packPrice: 8.99, caloriesPerUnit: 750),
                Ingredient(name: "Heavy cream", quantity: 1, unit: "cup", aisle: "Dairy", packSize: 16, packUnit: "fl oz", packPrice: 3.99, caloriesPerUnit: 800),
                Ingredient(name: "Spinach", quantity: 2, unit: "cup", aisle: "Produce", packSize: 5, packUnit: "oz", packPrice: 2.99, caloriesPerUnit: 7),
                Ingredient(name: "Parmesan", quantity: 0.5, unit: "cup", aisle: "Dairy", packSize: 8, packUnit: "oz", packPrice: 4.99, caloriesPerUnit: 430),
                Ingredient(name: "Sun-dried tomatoes", quantity: 0.25, unit: "cup", aisle: "Pantry", packSize: 8, packUnit: "oz", packPrice: 4.49, caloriesPerUnit: 140),
            ],
            instructions: "Sear chicken, then simmer with cream, spinach, parmesan, and sun-dried tomatoes.",
            servings: 4, readyInMinutes: 30, dietTags: ["keto"], thawNote: "freeze the extra chicken", imageName: "meal_tuscan", communityUp: 52, communityDown: 12),
        Recipe(
            title: "One-Pot Pasta Primavera",
            ingredients: [
                Ingredient(name: "Pasta", quantity: 8, unit: "oz", aisle: "Pantry", packSize: 16, packUnit: "oz", packPrice: 2.49, caloriesPerUnit: 100),
                Ingredient(name: "Cherry tomatoes", quantity: 1, unit: "pint", aisle: "Produce", packSize: 1, packUnit: "pint", packPrice: 2.99, caloriesPerUnit: 150),
                Ingredient(name: "Zucchini", quantity: 2, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.99, caloriesPerUnit: 33),
                Ingredient(name: "Parmesan", quantity: 0.5, unit: "cup", aisle: "Dairy", packSize: 8, packUnit: "oz", packPrice: 4.99, caloriesPerUnit: 430),
                Ingredient(name: "Garlic", quantity: 2, unit: "clove", aisle: "Produce", packSize: 3, packUnit: "count", packPrice: 2.16, caloriesPerUnit: 5),
            ],
            instructions: "Boil pasta with garlic, tomatoes, and zucchini in one pot. Finish with parmesan.",
            servings: 4, readyInMinutes: 25, dietTags: [], imageName: "meal_pasta", communityUp: 41, communityDown: 9),
        Recipe(
            title: "Baked Salmon & Green Beans",
            ingredients: [
                Ingredient(name: "Salmon fillets", quantity: 4, unit: "each", aisle: "Seafood", packSize: 1, packUnit: "lb", packPrice: 9.99, caloriesPerUnit: 300),
                Ingredient(name: "Green beans", quantity: 1, unit: "lb", aisle: "Produce", packSize: 1, packUnit: "lb", packPrice: 2.49, caloriesPerUnit: 150),
                Ingredient(name: "Lemon", quantity: 1, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.69, caloriesPerUnit: 17),
                Ingredient(name: "Butter", quantity: 2, unit: "tbsp", aisle: "Dairy", packSize: 1, packUnit: "lb", packPrice: 5.49, caloriesPerUnit: 100),
            ],
            instructions: "Bake salmon with lemon and butter alongside green beans at 400°F for 12–15 minutes.",
            servings: 4, readyInMinutes: 20, dietTags: ["keto", "paleo"], thawNote: "thaw salmon the night before", imageName: "meal_salmon", communityUp: 37, communityDown: 14),
        Recipe(
            title: "Black Bean Quesadillas",
            ingredients: [
                Ingredient(name: "Black beans", quantity: 1, unit: "can", aisle: "Pantry", packSize: 1, packUnit: "can", packPrice: 1.09, caloriesPerUnit: 350),
                Ingredient(name: "Tortillas", quantity: 4, unit: "each", aisle: "Bakery", packSize: 10, packUnit: "count", packPrice: 3.99, caloriesPerUnit: 140),
                Ingredient(name: "Cheese", quantity: 1, unit: "cup", aisle: "Dairy", packSize: 8, packUnit: "oz", packPrice: 2.99, caloriesPerUnit: 400),
                Ingredient(name: "Corn", quantity: 1, unit: "cup", aisle: "Frozen", packSize: 1, packUnit: "cup", packPrice: 0.99, caloriesPerUnit: 130),
            ],
            instructions: "Mash beans with corn, fill tortillas with cheese, and toast until golden.",
            servings: 4, readyInMinutes: 15, dietTags: [], imageName: "meal_quesadilla", communityUp: 29, communityDown: 5),
        Recipe(
            title: "Greek Chicken Bowls",
            ingredients: [
                Ingredient(name: "Chicken breast", quantity: 1, unit: "lb", aisle: "Meat", packSize: 1.5, packUnit: "lb", packPrice: 8.99, caloriesPerUnit: 750),
                Ingredient(name: "Cucumber", quantity: 1, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.99, caloriesPerUnit: 30),
                Ingredient(name: "Tomato", quantity: 2, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.79, caloriesPerUnit: 22),
                Ingredient(name: "Feta", quantity: 0.5, unit: "cup", aisle: "Dairy", packSize: 8, packUnit: "oz", packPrice: 4.49, caloriesPerUnit: 400),
                Ingredient(name: "Hummus", quantity: 0.5, unit: "cup", aisle: "Pantry", packSize: 10, packUnit: "oz", packPrice: 3.99, caloriesPerUnit: 600),
            ],
            instructions: "Grill chicken, serve over bowls with cucumber, tomato, feta, and hummus.",
            servings: 4, readyInMinutes: 25, dietTags: ["paleo"], thawNote: "freeze the extra chicken", imageName: "meal_greek_bowl", communityUp: 34, communityDown: 7),
        Recipe(
            title: "Vegetable Omelette",
            ingredients: [
                Ingredient(name: "Eggs", quantity: 4, unit: "each", aisle: "Dairy", packSize: 12, packUnit: "count", packPrice: 4.49, caloriesPerUnit: 70),
                Ingredient(name: "Milk", quantity: 0.5, unit: "cup", aisle: "Dairy", packSize: 1, packUnit: "half gallon", packPrice: 2.99, caloriesPerUnit: 150),
                Ingredient(name: "Bell pepper", quantity: 1, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.99, caloriesPerUnit: 30),
                Ingredient(name: "Onion", quantity: 0.5, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.59, caloriesPerUnit: 60),
                Ingredient(name: "Cheddar", quantity: 0.5, unit: "cup", aisle: "Dairy", packSize: 8, packUnit: "oz", packPrice: 3.49, caloriesPerUnit: 450),
            ],
            instructions: "Whisk eggs with milk, pour into pan, add vegetables and cheese, cook until set.",
            servings: 4, readyInMinutes: 10, dietTags: ["keto"], imageName: "meal_omelette", communityUp: 18, communityDown: 4),
        Recipe(
            title: "Turkey Chili",
            ingredients: [
                Ingredient(name: "Ground turkey", quantity: 1, unit: "lb", aisle: "Meat", packSize: 1, packUnit: "lb", packPrice: 5.49, caloriesPerUnit: 760),
                Ingredient(name: "Kidney beans", quantity: 1, unit: "can", aisle: "Pantry", packSize: 1, packUnit: "can", packPrice: 1.19, caloriesPerUnit: 330),
                Ingredient(name: "Crushed tomatoes", quantity: 1, unit: "can", aisle: "Pantry", packSize: 1, packUnit: "can", packPrice: 1.49, caloriesPerUnit: 150),
                Ingredient(name: "Onion", quantity: 1, unit: "each", aisle: "Produce", packSize: 1, packUnit: "each", packPrice: 0.59, caloriesPerUnit: 60),
            ],
            instructions: "Brown turkey with onion, add beans and tomatoes, simmer 20 minutes.",
            servings: 4, readyInMinutes: 30, dietTags: ["paleo"], imageName: "meal_chili", communityUp: 26, communityDown: 8),
    ]
}

// MARK: - Meal planner + basket builder

enum MealPlanner {

    /// Eligible recipes for the current diet filters and exclusions.
    static func eligibleRecipes(for settings: AppSettings) -> [Recipe] {
        RecipeCatalog.all.filter { recipe in
            if settings.hiddenRecipeIDs.contains(recipe.id) { return false }
            if settings.paleoFilter && !recipe.dietTags.contains("paleo") { return false }
            if settings.ketoFilter && !recipe.dietTags.contains("keto") { return false }
            for excluded in settings.excludedIngredients where !excluded.isEmpty {
                if recipe.ingredients.contains(where: { $0.name.lowercased().contains(excluded.lowercased()) }) {
                    return false
                }
            }
            return true
        }
    }

    /// Build a full 7-night plan from settings.
    static func generateWeek(settings: AppSettings, weekStart: Date = Date()) -> WeekPlan {
        let eligible = eligibleRecipes(for: settings)
        let pool = eligible.isEmpty ? RecipeCatalog.all : eligible

        // Keep a rotation of un-used recipes; recycle when the pool is small.
        var dinners: [DinnerAssignment] = []
        var rotation = pool
        if rotation.isEmpty { rotation = RecipeCatalog.all }

        for night in 0..<7 {
            if settings.cookingNights.contains(night) {
                let recipe: Recipe
                if rotation.isEmpty {
                    recipe = RecipeCatalog.all[night % RecipeCatalog.all.count]
                } else {
                    recipe = rotation.removeFirst()
                    if rotation.isEmpty { rotation = pool }
                }
                dinners.append(DinnerAssignment(nightIndex: night, recipe: recipe, servings: settings.peopleCount))
            } else {
                dinners.append(DinnerAssignment(nightIndex: night, recipe: RecipeCatalog.all[0], servings: settings.peopleCount, isSkipped: true))
            }
        }

        var plan = WeekPlan(weekStart: weekStart, dinners: dinners, basket: [])
        let built = buildBasketWithStoring(for: plan, settings: settings, pantry: PantryItem.common)
        plan.basket = built.basket
        plan.storing = built.storing
        return plan
    }

    /// Swap a dinner for a different eligible recipe (keeps the list in sync).
    static func swappedRecipe(for current: Recipe, in plan: WeekPlan, settings: AppSettings) -> Recipe {
        let eligible = eligibleRecipes(for: settings)
        let pool = eligible.isEmpty ? RecipeCatalog.all : eligible
        let used = Set(plan.dinners.filter { !$0.isSkipped }.map { $0.recipe.id })
        return pool.first { !used.contains($0.id) }
            ?? pool.first { $0.id != current.id }
            ?? current
    }

    /// Aggregate ingredients across active dinners and price **whole packs** the way
    /// you actually buy them ("you still go home with the whole jar" — TapCook terms).
    /// Pantry staples on hand are deducted, and oversized packs get a freeze hint.
    /// Ingredients that freeze well (and whether a leftover note makes sense).
    static let freezable: Set<String> = [
        "chicken thighs", "chicken breast", "beef sirloin", "ground turkey",
        "salmon fillets", "broccoli", "spinach", "green beans", "corn",
        "tortillas", "pasta", "rice", "asparagus", "lemon"
    ]
    static let shelfStable: Set<String> = [
        "olive oil", "soy sauce", "rice", "pasta", "sun-dried tomatoes",
        "crushed tomatoes", "kidney beans", "black beans", "salsa",
        "parmesan", "cheddar", "cheese", "feta", "hummus"
    ]

    static func buildBasket(for plan: WeekPlan, settings: AppSettings, pantry: [PantryItem]) -> [GroceryItem] {
        buildBasketWithStoring(for: plan, settings: settings, pantry: pantry).basket
    }

    /// Returns both the priced basket and the "Storing it" leftovers.
    static func buildBasketWithStoring(for plan: WeekPlan, settings: AppSettings, pantry: [PantryItem]) -> (basket: [GroceryItem], storing: [StoredItem]) {
        var items: [GroceryItem] = []
        var storing: [StoredItem] = []

        // Sum how much of each ingredient the week needs (in its recipe unit).
        var needs: [String: (qty: Double, unit: String)] = [:]
        for dinner in plan.dinners where !dinner.isSkipped {
            let scaled = dinner.recipe.scaled(to: dinner.servings)
            for ing in scaled.ingredients {
                let key = ing.name.lowercased()
                var need = needs[key] ?? (0, ing.unit)
                need.qty += ing.quantity
                needs[key] = need
            }
        }

        // For each ingredient, compute whole packs and deduct pantry.
        for dinner in plan.dinners where !dinner.isSkipped {
            for ing in dinner.recipe.ingredients {
                let key = ing.name.lowercased()
                guard !items.contains(where: { $0.name.lowercased() == key }) else { continue }
                let need = needs[key] ?? (0, ing.unit)

                // Pantry deduction: pantry quantity is in the ingredient's recipe unit.
                let onHand = pantry.first { $0.name.lowercased() == key }?.quantity ?? 0
                let stillNeeded = max(0, need.qty - onHand)
                guard stillNeeded > 0 else { continue }

                // How many packs (in packUnit) to cover stillNeeded?
                let perPackInRecipeUnits = packSizeInRecipeUnits(ing)
                let packs = max(1, Int(ceil(stillNeeded / max(perPackInRecipeUnits, 0.0001))))
                let totalPrice = Double(packs) * ing.packPrice

                // Leftover amount after the week is covered.
                let leftover = Double(packs) * perPackInRecipeUnits - stillNeeded
                var hint: String? = nil
                if leftover >= perPackInRecipeUnits * 0.5 {
                    let name = ing.name.lowercased()
                    if freezable.contains(ing.name.lowercased()) {
                        hint = "freeze the extra \(name)"
                        storing.append(StoredItem(name: ing.name,
                                                  quantity: (leftover * 100).rounded() / 100,
                                                  unit: ing.unit,
                                                  note: "freeze leftover"))
                    } else if shelfStable.contains(ing.name.lowercased()) {
                        hint = "keeps in the pantry"
                    }
                }

                items.append(GroceryItem(
                    name: ing.name,
                    packs: packs,
                    packSize: ing.packSize,
                    packUnit: ing.packUnit,
                    aisle: ing.aisle,
                    price: totalPrice,
                    pantryDeducted: onHand,
                    leftoverHint: hint
                ))
            }
        }
        return (items.sorted { ($0.aisle, $0.name) < ($1.aisle, $1.name) }, storing)
    }

    /// How many recipe units one pack holds (usually 1:1, e.g. pack "1 lb" vs need "lb").
    private static func packSizeInRecipeUnits(_ ing: Ingredient) -> Double {
        ing.packSize
    }

    /// Re-price a plan's basket after edits (swap, servings, skip).
    static func refreshBasket(_ plan: inout WeekPlan, settings: AppSettings, pantry: [PantryItem]) {
        let purchasedNames = Set(plan.basket.filter { $0.isPurchased }.map { $0.name })
        let ownItems = plan.basket.filter { $0.pantryDeducted == 0 && !isFromRecipes($0, plan: plan) }
        let built = buildBasketWithStoring(for: plan, settings: settings, pantry: pantry)
        plan.basket = built.basket
        plan.storing = built.storing
        for i in plan.basket.indices where purchasedNames.contains(plan.basket[i].name) {
            plan.basket[i].isPurchased = true
        }
        // Keep user-added items that aren't part of any recipe.
        for own in ownItems where !plan.basket.contains(where: { $0.name == own.name }) {
            plan.basket.append(own)
        }
    }

    private static func isFromRecipes(_ item: GroceryItem, plan: WeekPlan) -> Bool {
        plan.dinners.contains { dinner in
            dinner.recipe.ingredients.contains { $0.name.caseInsensitiveCompare(item.name) == .orderedSame }
        }
    }
}
