# DishPlan

A lean iOS dinner planner with a priced grocery basket, modeled on the public
TapCook App Store listing and the ScreensDesign screen inventory (not hands-on
testing — no TapCook binary/IPA was available, so there was no artifact to
reverse-engineer). Distinct name, original icon, original look and feel.

## Sources used

- App Store listing: https://apps.apple.com/us/app/tapcook-budget-meal-plans/id6769601354
- ScreensDesign flow (80 screens, 6:11 video): https://screensdesign.com/apps/tapcook-budget-meal-plans/

Observed facts taken from those pages (vs. invented):
- Onboarding order: welcome → zip → store (incl. Target) → household size →
  cooking nights → **pantry inventory** → **budget slider + "cheapest week"**
  → primary goal → diet type → specific diets → **appliances** → allergies →
  dislikes → social proof/referral → plan generation → **hard paywall**.
- Inside app: tonight's featured meal + Start Cooking, weekly list,
  **swap modal with price deltas**, **reschedule/move**, kitchen inventory,
  **shopping day picker (Automatic/Monday)**, grocery list with custom items,
  **export → Instacart/DoorDash**, household code, **previous weeks (3)**,
  notification settings, favorites, hidden recipes.
- Pricing: **$9.99/month or $29.99/year, 7-day free trial on yearly**.
- Honesty line: *"Grocery Prices are estimates, not live prices from any
  retailer… adjusted for the chain and region."* Works in US and Canada.
  Dietary/"won't eat" settings are "a convenience, not an allergen control".
- Not affiliated with any grocery store.

## What it does (MVP scope)

- **Onboarding (12 steps, observed order)**: ZIP → store (3) → household →
  cooking nights → pantry inventory → budget slider + cheapest-week →
  primary goal → diet type → paleo/keto → appliances → allergies → dislikes.
- **Weekly plan**: 7 nights, one dinner per active night, with a week pager
  (Last week · This week · Next week · month), "Build a different week",
  "Clear this week", COOKING FOR stepper + kid-friendly toggle, M–S nights
  toggles, shopping day picker, budget bar, swap/skip/servings/move, and a
  per-dinner **thaw/freeze chip** ("thaw salmon the night before").
- **Priced grocery basket (whole-pack model)**: ingredients aggregated across
  the week, scaled to servings, **priced as whole packs the way you buy them**
  (`1× 8 oz`, `1× 10 count`), sorted by aisle, pantry staples deducted, plus a
  **Storing it** tab for leftovers (freeze hints only for freezable items) and
  a **"How we price this"** explainer, and a **two-week shop** sheet with a
  "Fresh — grab these later" list. Add your own items; check off bought.
- **Pantry**: staples on hand (Salt, Pepper, Olive oil, Garlic, Onion) are
  deducted from the list; add/remove items.
- **Food preferences**: Paleo/Keto filters + exclude-by-ingredient-name, with
  the listing's warning that these are not allergy-safe.
- **Dish photos**: 10 illustrative Unsplash photos on Home featured card,
  dinner rows, recipe detail and swap modal (see `CREDITS.md`).
- **Calories**: per-serving estimate on the Home featured card, dinner rows,
  recipe detail (Nutrition (estimate) card), and swap alternatives — computed
  from per-unit kcal on every ingredient, with an estimate/disclaimer note.
- **Dinner detail**: hero photo, scaled ingredient list, instructions,
  community thumbs counts (👍/👎) with "Loved it / Not for us" toggles and
  "I cooked it".
- **Household**: generate a 6-char sync code (UI only; sync backend not wired).
- **Hard paywall**: after onboarding, a 7-day trial gates plan viewing
  (simulated locally). $29.99/yr (7-day trial) or $9.99/mo. StoreKit not wired.
- **Store handoff**: opens Kroger / Instacart / Walmart search for the basket's
  item names. Kroger price API is scaffolded in `Services/StoreService.swift`
  (`KrogerConfig`, `StoreServiceAPI.price`) and dormant until credentials are set.
- **Previous weeks**: up to 3 prior plans kept in-session via the clock menu.

## Build & run

```bash
cd DishPlan
xcodebuild -project DishPlan.xcodeproj -scheme DishPlan \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' \
  -configuration Debug build CODE_SIGNING_ALLOWED=NO

xcrun simctl boot "iPhone 17"
xcrun simctl install booted ~/Library/Developer/Xcode/DerivedData/DishPlan-*/Build/Products/Debug-iphonesimulator/DishPlan.app
xcrun simctl launch booted com.geodev.dishplan
```

Debug launch arguments (used for verification/screenshots):
`-DishPlanSeedOnboarding YES`, `-DishPlanShowList YES`,
`-DishPlanShowPantry YES`, `-DishPlanShowSettings YES`.

## Structure

```
DishPlan/
  DishPlan.xcodeproj/
  DishPlan/
    DishPlanApp.swift          app entry, PlanStore, 5-tab bar, debug seeds
    Models/Models.swift        Ingredient, Recipe, DinnerAssignment (cooked,
                               thumb), WeekPlan, PantryItem, GroceryItem,
                               AppSettings (onboarding answers, subscription)
    Services/MealPlanner.swift recipe catalog + week/basket generation
    Services/StoreService.swift Kroger client, handoff URLs, reminders, ATT
    Services/SubscriptionManager.swift StoreKit products/purchase/restore
    Views/Theme.swift          design system (scaffold, dark pill, cards)
    Views/OnboardingView.swift 20-step flow matching observed chapters
    Views/WeeklyPlanView.swift Home, Plan, dinner/cooking detail,
                               swap + reschedule modals, paywall
    Views/GroceryListView.swift priced basket, export, two-week shop
    Views/PantryView.swift     Kitchen inventory + You/Profile sheets
    Assets.xcassets            original AppIcon placeholder + accent
```

## Flow (from the ScreensDesign audit)

Tracking prompt → welcome carousel → ZIP → searching stores → store grid →
notification prompt → household → nights → pantry → budget → goal → diet type
→ specific diets → appliances → allergies → dislikes → social proof → referral
→ completion → "Finding the cheapest week that works" → hard paywall → Home
(tabs: Home · Plan · Grocery · Kitchen · You).

## What is wired now

- **Live Kroger prices**: `KrogerClient` (OAuth client_credentials + locations +
  products) in `Services/StoreService.swift`; add credentials in Settings →
  "Kroger prices (live)", then tap "Use live Kroger prices" on the grocery list.
  Without credentials the bundled regular-price estimates are used.
- **StoreKit**: `SubscriptionManager` loads `com.geodev.dishplan.pro.monthly`
  ($9.99) and `.yearly` ($29.99, 7-day trial); the paywall purchases/restores
  and falls back to a local entitlement when StoreKit products are unavailable.
- **Local reminders**: "Enable reminders" requests notification permission and
  schedules dinner (17:00) and shopping-day (09:00) notifications locally.
- **Household code**: generate + join UI; sync backend not configured.
- **Two-week shop**: combined basket + "Fresh — grab these later" list.

## Known gaps (intentional)

- Household sync backend (Supabase/CloudKit) is not wired — the code is local UI.
- Store handoff opens a search page, not a pre-filled cart.
- App Store Connect products must be created for StoreKit IDs to resolve; until
  then the paywall uses the local fallback.
- Kroger credentials (client ID/secret) must be supplied by the operator.
