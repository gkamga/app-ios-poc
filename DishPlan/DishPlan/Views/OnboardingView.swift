import SwiftUI
import AppTrackingTransparency

// MARK: - Onboarding
//
// Flow mirrors the observed TapCook chapter list (ScreensDesign 80-screen
// audit): tracking prompt → welcome carousel → ZIP → searching stores → store
// selection → notification prompt → household size → cooking nights → pantry
// inventory → budget slider → primary goal → diet type → specific diets →
// appliances → allergies → dislikes → social proof & rating → referral code →
// completion → plan-generation loading → hard paywall.
//
// Content and wording are DishPlan's own; the sequence comes from the audit.

enum OnboardingStep: Int, Comparable {
    case welcome
    case zip
    case searching
    case store
    case notifications
    case household
    case nights
    case pantry
    case budget
    case goal
    case dietType
    case specificDiets
    case appliances
    case allergies
    case dislikes
    case socialProof
    case referral
    case complete
    case generating
    case paywall

    static func < (lhs: OnboardingStep, rhs: OnboardingStep) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    /// Progress fraction for the scaffold bar (welcome/searching/generating/paywall show their own chrome).
    var progress: Double {
        let first = OnboardingStep.zip.rawValue
        let last = OnboardingStep.complete.rawValue
        let span = Double(last - first)
        return Double(max(0, min(rawValue - first, last - first))) / span
    }
}

struct OnboardingView: View {
    @Environment(AppSettings.self) private var appSettings
    @Environment(PlanStore.self) private var store
    @Bindable private var settings: AppSettings
    @State private var step: OnboardingStep = .welcome
    @State private var welcomePage = 0
    @State private var referralInput = ""
    @State private var ratingStars = 0
    @State private var showJoinSheet = false
    @State private var joinCode = ""
    @State private var generated = false

    init() {
        self.settings = AppSettings.shared
        if ProcessInfo.processInfo.arguments.contains("-DishPlanOnboardAtGenerating") {
            _step = State(initialValue: .generating)
        }
    }

    var body: some View {
        ZStack {
            switch step {
            case .welcome: welcomeScreen
            case .zip: zipScreen
            case .searching: searchingScreen
            case .store: storeScreen
            case .notifications: notificationsScreen
            case .household: householdScreen
            case .nights: nightsScreen
            case .pantry: pantryScreen
            case .budget: budgetScreen
            case .goal: goalScreen
            case .dietType: dietTypeScreen
            case .specificDiets: specificDietsScreen
            case .appliances: appliancesScreen
            case .allergies: allergiesScreen
            case .dislikes: dislikesScreen
            case .socialProof: socialProofScreen
            case .referral: referralScreen
            case .complete: completeScreen
            case .generating: generatingScreen
            case .paywall:
                PaywallView(onFinish: {
                    settings.onboardingComplete = true
                    settings.save()
                })
            }
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        .animation(.easeInOut(duration: 0.2), value: step)
        .sheet(isPresented: $showJoinSheet) {
            joinHouseholdSheet
        }
        .task {
            requestTrackingOnce()
        }
    }

    // MARK: System tracking prompt (chapter 1)

    private func requestTrackingOnce() {
        guard !settings.onboardingComplete else { return }
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        Task {
            try? await Task.sleep(nanoseconds: 600_000_000)
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
    }

    // MARK: Welcome carousel (chapter 2)

    private struct WelcomePage: Identifiable {
        let id: Int
        let title: String
        let subtitle: String
        let kind: Int
    }

    private let welcomePages: [WelcomePage] = [
        WelcomePage(id: 0, title: "A week of dinners, priced at your store.",
                    subtitle: "Plan the week and know the grocery bill before you leave the house.", kind: 0),
        WelcomePage(id: 1, title: "One list, sorted by aisle.",
                    subtitle: "Whole-pack prices, pantry staples crossed off, budget kept in check.", kind: 1),
        WelcomePage(id: 2, title: "Cook it tonight.",
                    subtitle: "Swap any dinner, change servings, and mark it cooked.", kind: 2),
    ]

    private var welcomeScreen: some View {
        VStack(spacing: 0) {
            // Wordmark
            HStack(spacing: 8) {
                Image(systemName: "fork.knife")
                    .font(.system(size: 20, weight: .semibold))
                Text("DishPlan")
                    .font(.system(size: 24, weight: .bold))
            }
            .padding(.top, 18)

            TabView(selection: $welcomePage) {
                ForEach(welcomePages) { page in
                    VStack(spacing: 22) {
                        welcomeArtwork(page.kind)
                            .frame(maxWidth: .infinity)
                            .frame(height: 300)
                            .padding(.horizontal, 24)
                        VStack(spacing: 10) {
                            Text(page.title)
                                .font(.system(size: 28, weight: .bold))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(page.subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 28)
                        Spacer(minLength: 0)
                    }
                    .tag(page.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .indexViewStyle(.page(backgroundDisplayMode: .always))

            VStack(spacing: 12) {
                Button("Get Started") {
                    settings.save()
                    step = .zip
                }
                .buttonStyle(DarkPillButton())

                HStack(spacing: 6) {
                    Text("Have a household?")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Button("Join with a household code") {
                        showJoinSheet = true
                    }
                    .font(.caption.weight(.semibold))
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 10)
        }
        .background(Color(.systemBackground).ignoresSafeArea())
    }

    @ViewBuilder
    private func welcomeArtwork(_ kind: Int) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(.secondarySystemBackground))
            VStack(spacing: 10) {
                switch kind {
                case 0:
                    miniPhoneRow(day: "Mon", title: "Lemon garlic chicken", price: "$6.76")
                    miniPhoneRow(day: "Tue", title: "Beef & broccoli stir-fry", price: "$6.63")
                    miniPhoneRow(day: "Wed", title: "Taco bowl", price: "$5.25")
                    miniPhoneRow(day: "Thu", title: "Creamy Tuscan chicken", price: "$9.64")
                case 1:
                    HStack {
                        Text("$115.80").font(.system(size: 34, weight: .bold))
                        Spacer()
                        Text("28 items").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.horizontal)
                    miniGroceryRow("Chicken thighs", "1× 1.5 lb", "$8.99")
                    miniGroceryRow("Broccoli", "1× 1 head", "$2.49")
                    miniGroceryRow("Lemon", "1× each", "$0.69")
                    miniGroceryRow("Olive oil", "on hand", "—")
                default:
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 54))
                    Text("Tonight: Sheet-Pan Lemon Garlic Chicken")
                        .font(.headline)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                    Text("30 min · serves 2 · $6.76 a serving")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text("Start Cooking")
                        .font(.subheadline.weight(.semibold))
                        .padding(.vertical, 10)
                        .padding(.horizontal, 22)
                        .background(Color.primary)
                        .foregroundStyle(Color(.systemBackground))
                        .clipShape(Capsule())
                }
            }
            .padding(20)
        }
    }

    private func miniPhoneRow(day: String, title: String, price: String) -> some View {
        HStack {
            Text(day)
                .font(.caption.weight(.bold))
                .foregroundStyle(.orange)
                .frame(width: 34, alignment: .leading)
            Text(title)
                .font(.subheadline)
                .lineLimit(1)
            Spacer()
            Text(price)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func miniGroceryRow(_ name: String, _ detail: String, _ price: String) -> some View {
        HStack {
            Image(systemName: "circle")
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.subheadline)
                Text(detail).font(.caption2).foregroundStyle(.secondary)
            }
            Spacer()
            Text(price).font(.caption)
        }
    }

    private var joinHouseholdSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Join a household")
                    .font(.title2.bold())
                Text("Enter the code your partner shared. You'll see the same week and the same grocery list.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                TextField("Household code", text: $joinCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                Spacer()
                Button("Join") {
                    let code = joinCode.trimmingCharacters(in: .whitespaces).uppercased()
                    if !code.isEmpty {
                        settings.householdCode = code
                        settings.save()
                    }
                    showJoinSheet = false
                }
                .buttonStyle(DarkPillButton())
                .disabled(joinCode.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(20)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { showJoinSheet = false }
                }
            }
        }
        .presentationDetents([.medium])
    }

    // MARK: ZIP (chapter 3)

    private var zipValid: Bool {
        settings.zipCode.filter(\.isNumber).count >= 5
    }

    private var zipScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "What's your ZIP?",
            subtitle: "This gets us the most accurate prices.",
            continueEnabled: zipValid,
            onBack: { step = .welcome },
            onContinue: {
                settings.zipCode = settings.zipCode.filter(\.isNumber)
                settings.save()
                step = .searching
            }
        ) {
            VStack(spacing: 18) {
                TextField("Enter ZIP", text: $settings.zipCode)
                    .keyboardType(.numberPad)
                    .font(.system(size: 52, weight: .bold))
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.plain)
                    .padding(.vertical, 8)
                    .overlay(
                        Rectangle()
                            .frame(height: 2)
                            .foregroundStyle(.primary)
                            .opacity(0.35),
                        alignment: .bottom
                    )
                    .onChange(of: settings.zipCode) { _, newValue in
                        let digits = newValue.filter(\.isNumber)
                        if digits != newValue { settings.zipCode = String(digits.prefix(6)) }
                    }
                Text("Works with grocery stores in the US and Canada. We never use your GPS.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.top, 20)
        }
    }

    // MARK: Searching stores (chapter 4)

    private var searchingScreen: some View {
        VStack(spacing: 18) {
            Spacer()
            Image(systemName: "map")
                .font(.system(size: 84, weight: .light))
                .foregroundStyle(.primary)
            Text("Searching stores nearby")
                .font(.title2.bold())
            Text("Looking up \(settings.zipCode)…")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    Circle()
                        .fill(i == 2 ? Color.primary : Color(.separator))
                        .frame(width: 7, height: 7)
                }
            }
            .padding(.top, 6)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .task {
            try? await Task.sleep(nanoseconds: 1_300_000_000)
            step = .store
        }
    }

    // MARK: Store selection (chapter 5)

    private var storeScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Which one?",
            subtitle: "Tap where you shop. We'll price your week there.",
            onBack: { step = .zip },
            onContinue: { step = .notifications }
        ) {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(GroceryStore.allCases) { store in
                    Button {
                        settings.store = store
                        settings.save()
                    } label: {
                        VStack(spacing: 10) {
                            Image(systemName: store.symbol)
                                .font(.title2)
                            Text(store.rawValue)
                                .font(.subheadline.weight(.semibold))
                        }
                        .frame(maxWidth: .infinity)
                        .frame(height: 108)
                        .background(settings.store == store ? Color(.secondarySystemBackground) : Color(.systemBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(settings.store == store ? Color.primary : Color(.separator).opacity(0.5),
                                        lineWidth: settings.store == store ? 2 : 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: Notification prompt (chapter 6)

    private var notificationsScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Stay on top of dinner",
            subtitle: "A nudge when it's time to cook, shop, or thaw something overnight.",
            hideContinue: true,
            onBack: { step = .store }
        ) {
            VStack(spacing: 14) {
                Image(systemName: "bell.badge")
                    .font(.system(size: 44))
                    .foregroundStyle(.secondary)
                    .padding(.top, 20)

                Button("Turn on reminders") {
                    Task {
                        let ok = await ReminderService.requestAuthorization()
                        if ok { await ReminderService.scheduleAll(settings: settings) }
                        step = .household
                    }
                }
                .buttonStyle(DarkPillButton())

                Button("Not now") {
                    step = .household
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Household size (chapter 7)

    private var householdScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "How many are you cooking for?",
            onBack: { step = .store },
            onContinue: { step = .nights }
        ) {
            VStack(spacing: 22) {
                HStack(spacing: 28) {
                    Button {
                        settings.peopleCount = max(1, settings.peopleCount - 1)
                    } label: {
                        Image(systemName: "minus")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    Text("\(settings.peopleCount)")
                        .font(.system(size: 56, weight: .bold))
                        .frame(minWidth: 70)

                    Button {
                        settings.peopleCount = min(8, settings.peopleCount + 1)
                    } label: {
                        Image(systemName: "plus")
                            .font(.headline)
                            .frame(width: 44, height: 44)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .frame(maxWidth: .infinity)

                Toggle("Show kid friendly dinners", isOn: $settings.kidFriendly)
                    .padding(.horizontal, 4)
            }
            .padding(.top, 30)
        }
    }

    // MARK: Cooking nights (chapter 8)

    private var nightsScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Which nights are you cooking?",
            subtitle: "Skip a night and its groceries come off the list.",
            continueEnabled: !settings.cookingNights.isEmpty,
            onBack: { step = .household },
            onContinue: { step = .pantry }
        ) {
            let columns = [GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(0..<7, id: \.self) { i in
                    let night = (i + 1) % 7   // Monday-first display, Sunday-first storage
                    ToggleChip(title: DayLetters.short[night], selected: settings.cookingNights.contains(night)) {
                        if settings.cookingNights.contains(night) {
                            settings.cookingNights.remove(night)
                        } else {
                            settings.cookingNights.insert(night)
                        }
                    }
                }
            }
            Text("\(settings.cookingNights.count) dinner\(settings.cookingNights.count == 1 ? "" : "s") a week")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Pantry inventory (chapter 9)

    private func pantrySavings() -> Double {
        let names = Set(PantryItem.common.map { $0.name.lowercased() })
        var seen = Set<String>()
        var total = 0.0
        for recipe in RecipeCatalog.all {
            for ing in recipe.ingredients where names.contains(ing.name.lowercased()) {
                if !seen.contains(ing.name.lowercased()) {
                    seen.insert(ing.name.lowercased())
                    total += ing.packPrice
                }
            }
        }
        return total
    }

    private var pantryScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "What's already in your kitchen?",
            subtitle: "Tick off staples and they come off the bill.",
            onBack: { step = .nights },
            onContinue: { step = .budget }
        ) {
            let columns = [GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(PantryItem.common) { item in
                    let on = store.pantry.contains { $0.name == item.name }
                    Button {
                        if on { store.removePantry(named: item.name) }
                        else { store.addPantryItem(item) }
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(item.name)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(on ? Color.primary : Color.secondary)
                            }
                            Text("\(item.quantity, specifier: "%.0f") \(item.unit)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(on ? Color(.secondarySystemBackground) : Color(.systemBackground))
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(on ? Color.primary : Color(.separator).opacity(0.5), lineWidth: on ? 2 : 1)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("You'll save about \(String(format: "$%.2f", pantrySavings())) a week on the staples you already have.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Budget slider (chapter 10)

    private var budgetScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "What's your weekly grocery budget?",
            onBack: { step = .pantry },
            onContinue: { step = .goal }
        ) {
            VStack(alignment: .leading, spacing: 16) {
                Text("$\(Int(settings.budget))")
                    .font(.system(size: 52, weight: .bold))
                Slider(value: $settings.budget, in: 40...400, step: 10)
                    .tint(.primary)
                HStack {
                    Text("$40").font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text("$400").font(.caption).foregroundStyle(.secondary)
                }

                Toggle(isOn: $settings.cheapestWeek) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Cheapest week that works")
                            .font(.subheadline.weight(.semibold))
                        Text("Prefer cheaper dinners and let the total land under budget.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    // MARK: Primary goal (chapter 11)

    private let goals = [
        "Spending way too much on groceries",
        "Deciding what's for dinner",
        "Too much takeout",
        "Wasting food",
    ]

    private var goalScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "What's getting in the way?",
            subtitle: "Pick the one that matters most.",
            continueEnabled: !settings.primaryGoal.isEmpty,
            onBack: { step = .budget },
            onContinue: { step = .dietType }
        ) {
            VStack(spacing: 10) {
                ForEach(goals, id: \.self) { goal in
                    ChoiceCard(title: goal, selected: settings.primaryGoal == goal) {
                        settings.primaryGoal = goal
                    }
                }
            }
        }
    }

    // MARK: Diet type (chapter 12)

    private let dietTypes = ["Anything", "High protein", "Low carb", "Vegetarian"]

    private var dietTypeScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Do you eat a specific diet?",
            onBack: { step = .goal },
            onContinue: { step = .specificDiets }
        ) {
            VStack(spacing: 10) {
                ForEach(dietTypes, id: \.self) { type in
                    ChoiceCard(title: type, selected: settings.dietType == type) {
                        settings.dietType = type
                    }
                }
            }
        }
    }

    // MARK: Specific diets (chapter 13)

    private var specificDietsScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Any specific diets?",
            subtitle: "Filters only — not an allergen control.",
            onBack: { step = .dietType },
            onContinue: { step = .appliances }
        ) {
            VStack(spacing: 10) {
                ChoiceCard(title: "Paleo", subtitle: "No grains, legumes or dairy", selected: settings.paleoFilter) {
                    settings.paleoFilter.toggle()
                }
                ChoiceCard(title: "Keto", subtitle: "Very low carb", selected: settings.ketoFilter) {
                    settings.ketoFilter.toggle()
                }
                Text("Always check ingredients and labels before cooking.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Appliances (chapter 14)

    private let applianceOptions = ["Oven", "Stovetop", "Slow cooker", "Air fryer", "Microwave", "Grill"]

    private var appliancesScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "What can you cook with?",
            subtitle: "We'll match dinners to what you have.",
            onBack: { step = .specificDiets },
            onContinue: { step = .allergies }
        ) {
            let columns = [GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(applianceOptions, id: \.self) { option in
                    ToggleChip(title: option, selected: settings.appliances.contains(option)) {
                        if settings.appliances.contains(option) { settings.appliances.remove(option) }
                        else { settings.appliances.insert(option) }
                    }
                }
            }
        }
    }

    // MARK: Allergies (chapter 15)

    private let allergyOptions = ["Peanuts", "Tree nuts", "Dairy", "Gluten", "Shellfish", "Eggs"]

    private var allergiesScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Any food allergies?",
            subtitle: "A convenience — always check labels and ingredients.",
            onBack: { step = .appliances },
            onContinue: { step = .dislikes }
        ) {
            let columns = [GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(allergyOptions, id: \.self) { option in
                    ToggleChip(title: option, selected: settings.allergies.contains(option)) {
                        if settings.allergies.contains(option) { settings.allergies.removeAll { $0 == option } }
                        else { settings.allergies.append(option) }
                    }
                }
            }
        }
    }

    // MARK: Dislikes (chapter 16)

    private let dislikeOptions = ["Cilantro", "Mushrooms", "Olives", "Eggplant", "Tomatoes", "Onions"]

    private var dislikesScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Foods you'd rather skip",
            subtitle: "We'll keep them out of your dinners.",
            onBack: { step = .allergies },
            onContinue: { step = .socialProof }
        ) {
            let columns = [GridItem(.flexible()), GridItem(.flexible())]
            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(dislikeOptions, id: \.self) { option in
                    ToggleChip(title: option, selected: settings.excludedIngredients.contains(option)) {
                        if settings.excludedIngredients.contains(option) {
                            settings.excludedIngredients.removeAll { $0 == option }
                        } else {
                            settings.excludedIngredients.append(option)
                        }
                    }
                }
            }
        }
    }

    // MARK: Social proof & rating (chapter 17)

    private var socialProofScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Loved at dinner tables",
            subtitle: "11,000+ ratings · 4.8 stars",
            onBack: { step = .dislikes },
            onContinue: { step = .referral }
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 4) {
                    ForEach(1...5, id: \.self) { s in
                        Button {
                            ratingStars = s
                        } label: {
                            Image(systemName: s <= ratingStars ? "star.fill" : "star")
                                .font(.title3)
                                .foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer()
                    Text(ratingStars > 0 ? "Thanks!" : "Rate DishPlan")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                testimonial("Dinner decided for the week, and I knew the bill first.", "Maya R.")
                testimonial("The grocery list sorted by aisle is the whole reason I stay.", "Chris T.")
                testimonial("Finally a plan that fits the budget I actually have.", "Priya S.")
            }
        }
    }

    private func testimonial(_ quote: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 2) {
                ForEach(1...5, id: \.self) { _ in
                    Image(systemName: "star.fill").font(.caption2).foregroundStyle(.orange)
                }
            }
            Text("\"\(quote)\"")
                .font(.subheadline)
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    // MARK: Referral code (chapter 18)

    private var referralScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "Have a referral code?",
            subtitle: "Optional — we'll apply it to your account.",
            continueTitle: "Submit",
            onBack: { step = .socialProof },
            onContinue: { finishReferral() }
        ) {
            VStack(alignment: .leading, spacing: 10) {
                TextField("Referral code", text: $referralInput)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .textFieldStyle(.roundedBorder)
                Button("Skip") {
                    referralInput = ""
                    step = .complete
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func finishReferral() {
        settings.referralCode = referralInput.trimmingCharacters(in: .whitespaces).uppercased()
        settings.save()
        step = .complete
    }

    // MARK: Completion (chapter 19)

    private var completeScreen: some View {
        OnboardingScaffold(
            progress: step.progress,
            title: "You're all set",
            subtitle: "Your week is personal — built from your kitchen, budget and taste.",
            onBack: { step = .referral },
            onContinue: {
                settings.save()
                if store.currentPlan == nil { store.regenerateIfNeeded(settings: settings) }
                step = .generating
            }
        ) {
            VStack(alignment: .leading, spacing: 8) {
                summaryRow("Store", settings.store.rawValue)
                summaryRow("ZIP", settings.zipCode)
                summaryRow("Cooking for", "\(settings.peopleCount) people")
                summaryRow("Nights", "\(settings.cookingNights.count) a week")
                summaryRow("Budget", "$\(Int(settings.budget))")
                if !settings.primaryGoal.isEmpty { summaryRow("Goal", settings.primaryGoal) }
                if !settings.dietType.isEmpty { summaryRow("Diet", settings.dietType) }
            }
            .padding(16)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
    }

    private func summaryRow(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top) {
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 92, alignment: .leading)
            Text(value)
                .font(.subheadline.weight(.medium))
            Spacer()
        }
    }

    // MARK: Plan generation loading (chapters 20–21)

    private var generatingScreen: some View {
        VStack(spacing: 20) {
            Spacer()
            Image(systemName: "fork.knife")
                .font(.system(size: 46, weight: .medium))
            Text("Finding the cheapest week that works")
                .font(.title2.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
            ProgressView()
                .controlSize(.large)
            Text("Pricing a cart of \(store.currentPlan?.basket.count ?? 28) items at \(settings.store.rawValue)…")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .task {
            guard !generated else { return }
            generated = true
            try? await Task.sleep(nanoseconds: 1_600_000_000)
            settings.save()
            step = .paywall
        }
    }
}
