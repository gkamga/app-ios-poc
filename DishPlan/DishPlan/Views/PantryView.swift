import SwiftUI

// MARK: - Kitchen (pantry inventory)
//
// Observed screen: savings summary card, a search bar, and a categorized list
// of pantry ingredients with checkboxes. Ticked items come off every list.

struct KitchenCandidate: Identifiable, Hashable {
    let name: String
    let aisle: String
    let unit: String
    let price: Double
    var id: String { name.lowercased() }
}

enum KitchenCatalog {
    static func candidates() -> [KitchenCandidate] {
        var seen = Set<String>()
        var out: [KitchenCandidate] = []
        for item in PantryItem.common {
            let key = item.name.lowercased()
            if seen.insert(key).inserted {
                out.append(KitchenCandidate(name: item.name, aisle: "Staples", unit: item.unit, price: 0))
            }
        }
        for recipe in RecipeCatalog.all {
            for ing in recipe.ingredients {
                let key = ing.name.lowercased()
                if seen.insert(key).inserted {
                    out.append(KitchenCandidate(name: ing.name, aisle: ing.aisle, unit: ing.unit, price: ing.packPrice))
                }
            }
        }
        return out.sorted { ($0.aisle, $0.name) < ($1.aisle, $1.name) }
    }

    static func savings(for pantry: [PantryItem]) -> Double {
        let owned = Set(pantry.map { $0.name.lowercased() })
        return candidates().filter { owned.contains($0.name.lowercased()) }.reduce(0) { $0 + $1.price }
    }
}

struct KitchenView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    @State private var search = ""
    @State private var showingAdd = false
    @State private var newName = ""
    @State private var newQty = 1.0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    savingsCard
                    searchField
                    pantrySections
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .navigationTitle("Kitchen")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAdd = true
                    } label: {
                        Label("Add item", systemImage: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAdd) { addSheet }
        }
        .onAppear { store.loadPlan(settings: settings) }
    }

    private var savingsCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("SAVINGS")
                .font(.caption.weight(.semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            Text("About $\(String(format: "%.2f", KitchenCatalog.savings(for: store.pantry))) off this week's list")
                .font(.title3.bold())
            Text("Staples you own are crossed off every week.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("Search ingredients", text: $search)
                .autocorrectionDisabled()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var filteredCandidates: [KitchenCandidate] {
        let candidates = KitchenCatalog.candidates()
        let q = search.trimmingCharacters(in: .whitespaces).lowercased()
        return q.isEmpty ? candidates : candidates.filter { $0.name.lowercased().contains(q) }
    }

    private var pantrySections: some View {
        let groups = Dictionary(grouping: filteredCandidates, by: { $0.aisle })
        let aisles = groups.keys.sorted()
        return VStack(alignment: .leading, spacing: 18) {
            ForEach(aisles, id: \.self) { aisle in
                VStack(alignment: .leading, spacing: 8) {
                    Text(aisle.uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.1)
                        .foregroundStyle(.secondary)
                    ForEach(groups[aisle] ?? []) { item in
                        let on = store.pantry.contains { $0.name.lowercased() == item.name.lowercased() }
                        Button {
                            if on {
                                store.removePantry(named: item.name)
                            } else {
                                store.addPantryItem(PantryItem(name: item.name, quantity: 1, unit: item.unit))
                            }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(on ? Color.primary : Color.secondary)
                                Text(item.name)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text("on hand")
                                    .font(.caption)
                                    .foregroundStyle(on ? Color.secondary : Color.clear)
                            }
                            .padding(.vertical, 6)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                TextField("Ingredient name", text: $newName)
                Stepper("Quantity: \(Int(newQty))", value: $newQty, in: 1...20)
            }
            .navigationTitle("Add to kitchen")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingAdd = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        let name = newName.trimmingCharacters(in: .whitespaces)
                        if !name.isEmpty {
                            store.addPantryItem(PantryItem(name: name, quantity: newQty, unit: "each"))
                        }
                        newName = ""
                        newQty = 1
                        showingAdd = false
                    }
                    .disabled(newName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - You (profile / settings)

struct ProfileView: View {
    @Bindable private var settings: AppSettings
    @Environment(PlanStore.self) private var store
    @State private var sheet: ProfileSheet?
    @State private var showPaywall = false
    @State private var kroger = KrogerConfig.load()
    @State private var feedbackText = ""

    init() {
        self.settings = AppSettings.shared
    }

    enum ProfileSheet: Identifiable {
        case previousWeeks, favorites, hidden, household, notifications, creatorCode, feedback, share, dietary
        var id: Int {
            switch self {
            case .previousWeeks: return 0
            case .favorites: return 1
            case .hidden: return 2
            case .household: return 3
            case .notifications: return 4
            case .creatorCode: return 5
            case .feedback: return 6
            case .share: return 7
            case .dietary: return 8
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    promoRow
                    accountList
                    storeSection
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .navigationTitle("You")
            .sheet(item: $sheet) { which in
                sheetContent(which)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
        }
    }

    private var promoRow: some View {
        HStack(spacing: 12) {
            Button {
                sheet = .feedback
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "bubble.left.and.bubble.right")
                        .font(.title3)
                    Text("Send feedback")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)

            Button {
                sheet = .share
            } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.title3)
                    Text("Share DishPlan")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(14)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
        }
    }

    private var accountList: some View {
        VStack(spacing: 0) {
            profileRow("Previous weeks", icon: "clock.arrow.circlepath") { sheet = .previousWeeks }
            divider
            profileRow("Favorites", icon: "heart") { sheet = .favorites }
            divider
            profileRow("Hidden recipes", icon: "eye.slash") { sheet = .hidden }
            divider
            profileRow("Household", icon: "person.2") { sheet = .household }
            divider
            profileRow("Notifications", icon: "bell") { sheet = .notifications }
            divider
            profileRow("Creator code", icon: "ticket") { sheet = .creatorCode }
            divider
            profileRow("Dietary preferences", icon: "leaf") { sheet = .dietary }
            divider
            Button {
                showPaywall = true
            } label: {
                HStack {
                    Image(systemName: "star.fill")
                    Text("DishPlan Pro")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(settings.isSubscribed ? "Active" : "$29.99/yr")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 14)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private var divider: some View {
        Divider().padding(.leading, 34)
    }

    private func profileRow(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .frame(width: 26)
                Text(title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(.vertical, 14)
        }
        .buttonStyle(.plain)
    }

    private var storeSection: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("STORE & PRICES")
                .font(.caption.weight(.semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            Picker("Store", selection: Binding(
                get: { settings.store },
                set: { settings.store = $0; settings.save() }
            )) {
                ForEach(GroceryStore.allCases) { s in
                    Text(s.rawValue).tag(s)
                }
            }
            .pickerStyle(.menu)

            TextField("ZIP / postal code", text: $settings.zipCode)
                .keyboardType(.numberPad)
                .textFieldStyle(.roundedBorder)
                .onChange(of: settings.zipCode) { _, _ in settings.save() }

            Text("Kroger live prices (optional)")
                .font(.subheadline.weight(.semibold))
            TextField("Kroger client ID", text: $kroger.clientID)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
            SecureField("Kroger client secret", text: $kroger.clientSecret)
                .textFieldStyle(.roundedBorder)
            Button("Save Kroger credentials") {
                kroger.save()
            }
            .buttonStyle(.bordered)
            if kroger.isConfigured {
                Label("Configured — use 'Use live Kroger prices' on the Grocery tab.",
                      systemImage: "checkmark.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.green)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    // MARK: Sheets

    @ViewBuilder
    private func sheetContent(_ which: ProfileSheet) -> some View {
        switch which {
        case .previousWeeks: previousWeeksSheet
        case .favorites: favoritesSheet
        case .hidden: hiddenSheet
        case .household: householdSheet
        case .notifications: notificationsSheet
        case .creatorCode: creatorCodeSheet
        case .feedback: feedbackSheet
        case .share: shareSheet
        case .dietary: dietarySheet
        }
    }

    private var sheetHeader: some View {
        HStack {
            Spacer()
            Button { sheet = nil } label: { Image(systemName: "xmark.circle.fill") }
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .padding(.top, 12)
        .padding(.horizontal, 20)
    }

    private var previousWeeksSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            sheetHeader
            Text("Previous weeks").font(.title2.bold()).padding(.horizontal, 20)
            if store.history.isEmpty {
                Text("Past cooked weeks will appear here for three weeks.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(store.history.indices, id: \.self) { i in
                            Button {
                                store.restoreHistory(index: i)
                                sheet = nil
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Week of \(store.history[i].weekStart.formatted(.dateTime.month().day()))")
                                            .font(.body.weight(.medium))
                                            .foregroundStyle(.primary)
                                        Text("\(store.history[i].activeCount) dinners · $\(String(format: "%.2f", store.history[i].totalBasketPrice))")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right").foregroundStyle(.secondary)
                                }
                                .padding(14)
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var favoritesSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            sheetHeader
            Text("Favorites").font(.title2.bold()).padding(.horizontal, 20)
            let favorites = RecipeCatalog.all.filter { settings.favoriteRecipeIDs.contains($0.id) }
            if favorites.isEmpty {
                Text("Thumb-up a dinner and it will be saved here.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(favorites) { recipe in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(recipe.title).font(.headline)
                                Text("\(recipe.readyInMinutes) min · serves \(recipe.servings)")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var hiddenSheet: some View {
        VStack(alignment: .leading, spacing: 12) {
            sheetHeader
            Text("Hidden recipes").font(.title2.bold()).padding(.horizontal, 20)
            let hidden = RecipeCatalog.all.filter { settings.hiddenRecipeIDs.contains($0.id) }
            if hidden.isEmpty {
                Text("Nothing hidden. Recipes you hide won't be planned again.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 20)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 10) {
                        ForEach(hidden) { recipe in
                            HStack {
                                Text(recipe.title).font(.subheadline)
                                Spacer()
                                Button("Undo") {
                                    settings.hiddenRecipeIDs.removeAll { $0 == recipe.id }
                                    settings.save()
                                }
                                .buttonStyle(.bordered)
                            }
                            .padding(14)
                            .background(Color(.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .presentationDetents([.medium])
    }

    private var householdSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            sheetHeader
            Text("Household").font(.title2.bold()).padding(.horizontal, 20)
            Text("Share your week with a code, so you're both cooking from the same plan. One subscription covers the household.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            if settings.householdCode.isEmpty {
                Button("Create a household code") {
                    settings.householdCode = HouseholdSync.makeCode()
                    settings.save()
                }
                .buttonStyle(DarkPillButton())
                .padding(.horizontal, 20)
            } else {
                HStack {
                    Text(settings.householdCode)
                        .font(.title3.monospaced().bold())
                    Spacer()
                    Button("Copy") {
                        UIPasteboard.general.string = settings.householdCode
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, 20)
            }
            Text("Or join with a code from your partner:")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            HStack {
                TextField("Household code", text: Binding(
                    get: { settings.householdCode.isEmpty ? "" : settings.householdCode },
                    set: { settings.householdCode = $0.uppercased(); settings.save() }
                ))
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .textFieldStyle(.roundedBorder)
            }
            .padding(.horizontal, 20)
            Spacer()
        }
        .presentationDetents([.medium])
    }

    private var notificationsSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            sheetHeader
            Text("Notifications").font(.title2.bold()).padding(.horizontal, 20)
            Text("Dinner tonight at 17:00 · Shopping at 09:00 on your shopping day · Thaw the night before.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            Button("Turn on reminders") {
                Task {
                    let ok = await ReminderService.requestAuthorization()
                    if ok { await ReminderService.scheduleAll(settings: settings) }
                }
            }
            .buttonStyle(DarkPillButton())
            .padding(.horizontal, 20)
            Spacer()
        }
        .presentationDetents([.medium])
    }

    private var dietarySheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            sheetHeader
            Text("Dietary preferences").font(.title2.bold()).padding(.horizontal, 20)
            Toggle("Paleo", isOn: Binding(
                get: { settings.paleoFilter },
                set: { settings.paleoFilter = $0; settings.save() }
            ))
            .padding(.horizontal, 20)
            Toggle("Keto", isOn: Binding(
                get: { settings.ketoFilter },
                set: { settings.ketoFilter = $0; settings.save() }
            ))
            .padding(.horizontal, 20)
            Text("Excluded ingredients: \(settings.excludedIngredients.joined(separator: ", "))")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            Text("Filters only — not an allergen control.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            Spacer()
        }
        .presentationDetents([.medium])
    }

    private var creatorCodeSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            sheetHeader
            Text("Creator code").font(.title2.bold()).padding(.horizontal, 20)
            Text("If a creator sent you here, enter their code.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            TextField("Code", text: Binding(
                get: { settings.referralCode },
                set: { settings.referralCode = $0.uppercased(); settings.save() }
            ))
            .textInputAutocapitalization(.characters)
            .autocorrectionDisabled()
            .textFieldStyle(.roundedBorder)
            .padding(.horizontal, 20)
            Spacer()
        }
        .presentationDetents([.medium])
    }

    private var feedbackSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            sheetHeader
            Text("Send feedback").font(.title2.bold()).padding(.horizontal, 20)
            TextEditor(text: $feedbackText)
                .frame(height: 140)
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color(.separator).opacity(0.5)))
                .padding(.horizontal, 20)
            Button("Send") {
                feedbackText = ""
                sheet = nil
            }
            .buttonStyle(DarkPillButton())
            .disabled(feedbackText.trimmingCharacters(in: .whitespaces).isEmpty)
            .padding(.horizontal, 20)
            Spacer()
        }
        .presentationDetents([.medium])
    }

    private var shareSheet: some View {
        VStack(alignment: .leading, spacing: 14) {
            sheetHeader
            Text("Share DishPlan").font(.title2.bold()).padding(.horizontal, 20)
            Text("Plan a week of dinners and get one priced grocery list.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 20)
            ShareLink(item: "DishPlan — plan a week of dinners and get one priced grocery list.") {
                Text("Share")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(DarkPillButton())
            .padding(.horizontal, 20)
            Spacer()
        }
        .presentationDetents([.medium])
    }
}
