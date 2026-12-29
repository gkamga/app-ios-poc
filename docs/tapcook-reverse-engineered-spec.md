# TapCook — Reverse-Engineered Behavior Spec (from public surfaces)

**Method:** REA web route — no binary/IPA was required. Evidence is the app's own
public web presence (landing page, terms, privacy policy) plus the App Store
listing and the ScreensDesign screen inventory. Screens were inspected directly
(not paraphrased). All statements below are **observed** unless marked inferred.

**REA MCP session (rea-agents 7.1.0, 2026-12-29):** captured the three public
pages with the `rea-playwright-browser-scenario` provider over a controlled
headless Chromium (loopback CDP, 430×932). DOM, accessibility text, URL and a
screenshot were retained as Evidence; the session was closed after capture and
the complete Evidence exported to `docs/rea/tapcook-home-evidence.json`.
Evidence IDs and limitations: `docs/rea/EVIDENCE.md`.

**Evidence sources**
- https://tapcook.co/ — landing page, real app screenshots (plan, week, grocery)
- https://tapcook.co/terms — pricing, behavior, disclosures
- https://tapcook.co/privacy — architecture (on-device vs. backend)
- https://apps.apple.com/us/app/tapcook-budget-meal-plans/id6769601354
- https://screensdesign.com/apps/tapcook-budget-meal-plans/ — 80 screens, 6:11 video

---

## 1. Observed navigation (from real screens)

Bottom bar, 5 tabs: **Home · (2nd icon) · (calendar/plan icon) · Grocery · Profile**.
The Plan tab and Grocery tab are the two primary surfaces.
Top segmented control: **Last week · This week · Next week · Oct** — week paging.

## 2. Observed Plan screen (screenshot `plan-660.jpg`)

- Title "Plan".
- Week chips: Last week • · This week • · Next week (selected) · Oct.
- Summary card: "NEXT WEEK", "$115.02", "5 dinners planned",
  big button **"Build a different week"**, text **"Clear this week"**.
- Card "COOKING FOR": stepper − 4 + "people"; toggle **"Show kid friendly dinners"**.
- Card "NIGHTS YOU'RE COOKING": M T W T F S S as square toggles,
  caption "5 dinners a week".
- Card "SHOPPING DAY": "Sunday ..." with "Pick ..." helper text.
- Card "GROCERY BUDGET" (below fold).

## 3. Observed Week timeline (screenshot `week-660.jpg`)

- Header "TapCook" (logo — not reused), week chips as above.
- "NEXT WEEK'S DINNERS" with a rule.
- Per dinner row: food photo · **MONDAY** (eyebrow) · title · line
  "**$2.04 · 30m · 👍 33**" · cuisine ("Mexican") · **⋯** overflow · **"Swap"
  button** (pill).
- Third row shows a storage/thaw chip: "❄ freeze the salmo…" (freeze hint).
- Rating counts are shown as community thumbs (👍 46 👎 10), not a 1–5 star.

## 4. Observed Grocery screen (screenshot `grocery-990.jpg`)

- Title "Grocery"; truck icon and share/export icon top-right with
  "**Instacart · DoorDash ↑**".
- Subtitle: "**Next week · Oct 5–11 · 🛒 Shop Sun 4 Oct ✎**" (shopping day + edit).
- Segmented: **Shopping list | Storing it (2)**.
- Pagination dots (7) under the segment — week pager.
- Total card: "OCT 5–11", "**$115.02**", store logo, "**30 items left · Price
  Chopper**", link "**ℹ How we price this**".
- Section header "FRESH" → aisle subheader "PRODUCE".
- Item row: circle checkbox · name · price (bold, right) · subline
  "**1× 1 lb**" (pack count × pack size).
- Tab bar centered on Grocery (selected state is a filled dark pill).

## 5. Pricing model (terms, landing) — observed

- Prices are **estimates, not live retailer prices**: national reference price
  per ingredient × chain factor × region factor (US ZIP / CA postal code).
- **Whole-pack pricing**: "A recipe might call for a teaspoon of cumin. You
  still go home with the whole jar. TapCook prices the jar." → price the pack.
- **Regular prices only** (never sale prices).
- **Pantry deduction**: tick what you own → crossed off, total drops, "that
  week and every week after".
- Same item bought across dinners is aggregated into one pack line (`1× 1 lb`).
- No connection to retailer pricing/inventory/checkout; no affiliation.

## 6. Planning behavior (landing + terms) — observed

- Swap any dinner → list and total update in one tap.
- Mark a night "not cooking" (eating out/leftovers) → that dinner's groceries
  come off the list.
- Two-week trip: plan two weeks, shop once, short fresh list for later.
- Freezer carry-over: oversized pack → tells you what to freeze; a later week
  reuses it instead of buying more.
- Household code shares the week; one subscription covers household.
- Reminders: dinner tonight, when to shop, what to thaw the night before.
- Previous weeks shown (3 weeks per listing) — "storing it" stack on Grocery.

## 7. Architecture (privacy policy) — observed

- **Planning and pricing run on-device** with shipped recipe/price data.
- Plan copy synced to **Supabase** under an anonymous ID (no name/email).
- Store lookup from typed ZIP/postal (no GPS): iPhone via Apple, Android via
  backend/Google + Zippopotam.us/OpenStreetMap fallback.
- Subscriptions via **RevenueCat**; payment by Apple/Google.
- Notifications scheduled **locally** (no push server).
- Ratings stored per voter id; creator/referral codes tracked by install id.
- US + Canada; no other regions yet.

## 8. Pricing / paywall — observed

- **$9.99/month**, **$29.99/year** with **7-day free trial on yearly only**
  (monthly bills immediately).
- One subscription covers the household; cancel in App Store/Play.
- Hard paywall after onboarding (ScreensDesign chapters: onboarding → plan
  generation → hard paywall).

## 9. What this means for DishPlan (inferred mapping)

| TapCook observed | DishPlan current | Gap |
|---|---|---|
| Whole-pack pricing (pack count × size) | **whole-pack model implemented** (`packs`, `packSize`, `packUnit`, `packPrice`) | done |
| Grocery: Shopping list / Storing it (2) | Shopping list / Storing it (13) segmented | done |
| "How we price this" link | pricing explainer sheet | done |
| Freeze/salmon thaw chip on dinner row | **thaw/freeze chip on night row + detail** (snowflake, "thaw salmon the night before") | done |
| Pantry deducted every week, stays off | deducted per build | ok |
| Week pager: Last / This / Next / +month | **Last/This/Next + month chip** (offset 2 = week after, own plan) | done |
| Grocery: Shopping list / Storing it (2) | single list | **needs Storing tab** |
| 5-tab bar (Home/…/Plan/Grocery/Profile) | 4 tabs | close enough for MVP |
| Traffic-light: thumbs up/down counts | 1–5 stars in detail | minor |
| Freeze/salmon thaw chip on dinner row | none | **needs thaw hint** |
| "Build a different week" + Clear week | **both implemented** in plan summary card | done |
| Cook-for stepper + kid-friendly toggle on Plan | **on Plan** (COOKING FOR card) | done |
| nights toggles + shopping day on Plan | **on Plan** (NIGHTS/YOU'RE COOKING, SHOPPING DAY) | done |
| "How we price this" link | paywall note | **add explainer** |
| two-week shop, fresh-later list | **two-week basket + "Fresh — grab these later" sheet** | done |
| household code (Supabase) | **generate + join code UI**, local-only (no backend) | partial: UI done, sync backend not wired |
| 7-day trial yearly-only | trial both | **fix** |

---

## Screen-by-screen mapping (ScreensDesign chapters → DishPlan)

Evidence: `docs/rea/screensdesign-evidence.json` (24-chapter outline + 80 screen
alt descriptions, captured 2026-12-29 via REA CLI browser scenario).

| Observed chapter | DishPlan implementation |
|---|---|
| System Tracking Prompt | real ATT prompt at launch (`ATTrackingManager`, Info.plist key added) |
| Welcome Carousel | 3-page carousel, Get Started, "Join with a household code" |
| ZIP Code Entry | "What's your ZIP?" big field, underline, progress bar |
| Store Selection | "Searching stores nearby" transition → 2-col store grid (3 stores per MVP cap) |
| System Notification Prompt | "Stay on top of dinner" screen requesting notification auth |
| Household Size | "How many are you cooking for?" − N + and kid-friendly toggle |
| Cooking Nights | M T W T F S S letter chips, default Mon–Fri |
| Pantry Inventory | staple cards with checkmarks + weekly savings summary |
| Budget Slider | big budget, slider, "Cheapest week that works" toggle |
| Primary Goal | "What's getting in the way?" choice cards |
| Diet Type | Anything / High protein / Low carb / Vegetarian |
| Specific Diets | Paleo / Keto cards with allergy warning |
| Appliance Selection | 6 appliance chips |
| Allergies | 6 allergy chips with label warning |
| Dislikes | 6 dislike chips |
| Social Proof & Rating | 4.8 stars, testimonials, tappable star rating |
| Referral Code | optional field + Submit + Skip |
| Plan Generation Transition | "Finding the cheapest week that works" loading screen |
| Hard Paywall | "$29.99/yr 7-day trial · $9.99/mo" paywall after loading; Continue for free |
| Viewing and Cooking a Meal | Home featured "TONIGHT" card with dish photo → Start Cooking → recipe detail (photo, ingredients, thumbs counts, "I cooked it") |
| Modifying the Meal Plan | Home dinner rows with dish thumbnails and community thumbs counts (👍 46 👎 10), Swap modal (price deltas), Reschedule modal, skip; Plan tab Build a different week / Clear this week |
| Updating Kitchen Inventory | Kitchen tab: savings card, search, categorized checklist |
| Adjusting Plan Settings | Plan tab: week chips, COOKING FOR, NIGHTS, SHOPPING DAY, GROCERY BUDGET |
| Managing Grocery List | Grocery tab: Shopping list / Storing it, aisle groups, pack pricing, how-we-price, export, two-week shop, own items |

Observed vs. deliberately changed:
- Store count capped at 3 (Kroger / Instacart / Walmart) per the MVP brief,
  where the observed audit shows 4 grocery chains in onboarding.
- No TapCook name/logo/imagery reused; own fork icon and copy.
- Prices remain estimates (no retailer connection), matching the published
  terms and the app's own "an estimate, not a quote" disclosure.

## Photos and community counts (added after the screen audit)

- **Dish photos**: each of the 10 recipes now carries an `imageName` asset; the
  photo shows on the Home featured card, each dinner row thumbnail, the recipe
  detail hero, and the swap modal. Illustrative Unsplash photos (see
  `DishPlan/CREDITS.md`); original TapCook imagery is not used.
- **Community thumbs**: each recipe has `communityUp`/`communityDown` counts
  (e.g. Sheet-Pan Lemon Garlic Chicken 46/10, Creamy Tuscan Chicken 52/12),
  rendered with SF Symbols on rows and in the detail. Tapping "Loved it" or
  "Not for us" increments/decrements the counts and persists with the plan;
  a thumbs-up also adds the recipe to Favorites.

## Calories (nutrition estimate)

TapCook's terms note that any nutrition figures would be rough estimates from
generic ingredient data, not medical advice. DishPlan now shows them:

- `Ingredient.caloriesPerUnit` (kcal per recipe unit) for all 47 catalog
  ingredients; `Recipe.calories` sums quantity × kcal and
  `Recipe.caloriesPerServing` divides by servings. Scaling servings keeps the
  per-serving number constant.
- Shown as "~397 cal" on the Home featured card and each dinner row (alongside
  price, time and community thumbs), and as a **Nutrition (estimate)** card with
  the per-serving number plus the estimate/not-medical-advice disclaimer in the
  recipe detail. The swap modal also shows calories per alternative.
- Values are generic reference estimates (e.g. Beef & Broccoli Stir-Fry ≈ 434
  cal/serving), so they will differ from the packaged products the user buys.
