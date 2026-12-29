import SwiftUI

struct GroceryListView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    @State private var newItemName = ""
    @State private var showingAdd = false
    @State private var showingExport = false
    @State private var showingPricing = false
    @State private var showingTwoWeek = false
    @State private var handoffError: String?
    @State private var tab = 0   // 0 = Shopping list, 1 = Storing it
    @State private var krogerBusy = false
    @State private var krogerMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let plan = store.currentPlan {
                    VStack(spacing: 16) {
                        totalCard(plan)
                        Picker("View", selection: $tab) {
                            Text("Shopping list").tag(0)
                            Text("Storing it (\(plan.storing.count))").tag(1)
                        }
                        .pickerStyle(.segmented)

                        if tab == 0 {
                            if plan.basket.isEmpty {
                                Card(title: "Nothing to buy", subtitle: "Your pantry covers this week's ingredients.") {
                                    Text("Add your own items below, or swap a dinner.")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            ForEach(aisles(in: plan.basket), id: \.name) { aisle in
                                aisleSection(aisle)
                            }
                            addItemCard
                            twoWeekCard
                            storeHandoffCard(plan)
                        } else {
                            storingSection(plan)
                        }
                    }
                    .padding()
                } else {
                    ProgressView().padding(.top, 80)
                }
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle("Grocery List")
            .sheet(isPresented: $showingAdd) { addSheet }
            .sheet(isPresented: $showingExport) { exportSheet }
            .sheet(isPresented: $showingPricing) { pricingSheet }
            .sheet(isPresented: $showingTwoWeek) { twoWeekSheet }
            .alert("Store handoff", isPresented: .constant(handoffError != nil)) {
                Button("OK") { handoffError = nil }
            } message: {
                Text(handoffError ?? "")
            }
        }
        .onAppear {
            store.loadPlan(settings: settings)
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowStoring") { tab = 1 }
            if ProcessInfo.processInfo.arguments.contains("-DishPlanShowTwoWeek") { showingTwoWeek = true }
        }
    }

    private func totalCard(_ plan: WeekPlan) -> some View {
        Card(title: "This week", subtitle: "\(plan.basket.filter { !$0.isPurchased }.count) items left · \(settings.store.rawValue)") {
            HStack(alignment: .firstTextBaseline) {
                Text("$\(String(format: "%.2f", basketTotal(plan)))")
                    .font(.title.bold())
                Spacer()
                Text("Dinners: $\(String(format: "%.2f", plan.totalDinnerPrice))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Button {
                showingPricing = true
            } label: {
                Label("How we price this", systemImage: "info.circle")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.orange)

            if settings.store == .kroger {
                let config = KrogerConfig.load()
                if config.isConfigured {
                    Button {
                        Task { await useLivePrices(config: config) }
                    } label: {
                        HStack {
                            if krogerBusy { ProgressView().controlSize(.small) }
                            Image(systemName: "arrow.triangle.2.circlepath.circle")
                            Text(krogerBusy ? "Fetching store prices…" : "Use live Kroger prices")
                        }
                        .font(.caption)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.green)
                    if let krogerMessage {
                        Text(krogerMessage).font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private func storingSection(_ plan: WeekPlan) -> some View {
        Group {
            if plan.storing.isEmpty {
                Card(title: "Nothing to store", subtitle: "Pack leftovers appear here with a freeze hint.") {
                    Text("When a pack is bigger than the week needs, we'll tell you what to freeze.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } else {
                Card(title: "Storing it", subtitle: "Leftover packs — freeze what the week doesn't need") {
                    ForEach(plan.storing) { item in
                        HStack {
                            Image(systemName: "snowflake")
                                .foregroundStyle(.blue)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.name).font(.subheadline)
                                Text("\(fmtQty(item.quantity)) \(item.unit) · \(item.note)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
    }

    private var twoWeekCard: some View {
        Card(title: "Shop two weeks", subtitle: "One trip for two weeks — fresh things listed to grab later") {
            Button {
                showingTwoWeek = true
            } label: {
                HStack {
                    Image(systemName: "calendar.badge.plus")
                    Text("Plan two weeks at once")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .padding(.horizontal)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
        }
    }

    private var twoWeekSheet: some View {
        let result = store.twoWeekShop(settings: settings)
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Card(title: "Two-week basket", subtitle: "This week + next week") {
                        HStack(alignment: .firstTextBaseline) {
                            Text("$\(String(format: "%.2f", result.combined.reduce(0) { $0 + $1.price }))")
                                .font(.title.bold())
                            Spacer()
                            Text("\(result.combined.reduce(0) { $0 + $1.packs }) packs")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    Card(title: "Fresh — grab these later", subtitle: "\(result.freshLater.count) items best bought closer to when you'll cook them") {
                        if result.freshLater.isEmpty {
                            Text("Nothing fresh to delay.").font(.subheadline).foregroundStyle(.secondary)
                        } else {
                            ForEach(result.freshLater) { item in
                                HStack {
                                    Text(item.name).font(.subheadline)
                                    Spacer()
                                    Text("$\(String(format: "%.2f", item.price))")
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Card(title: "Everything else", subtitle: "Pantry, frozen, shelf-stable — buy both weeks now") {
                        ForEach(result.combined.filter { item in
                            !result.freshLater.contains(where: { $0.id == item.id })
                        }) { item in
                            HStack {
                                Text(item.name).font(.subheadline)
                                Spacer()
                                Text("\(item.packs)× \(item.packUnit)")
                                    .font(.caption).foregroundStyle(.secondary)
                                Text("$\(String(format: "%.2f", item.price))")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
                .padding()
            }
            .navigationTitle("Two weeks")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showingTwoWeek = false } } }
        }
    }

    private var pricingSheet: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Priced like the checkout, not the recipe.").font(.headline)
                    Text("A recipe might call for a teaspoon of cumin. You still go home with the whole jar. We price the jar — every whole pack you'll carry out of the store — so the total is a number you can plan around.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    bullet("Whole packs. Priced the way you buy them, not by the teaspoon.")
                    bullet("Regular prices. Never a sale.")
                    bullet("Your kitchen counts. Pantry items are crossed off and the total drops.")
                    Text("An estimate, not a quote: built from regular store-brand prices where you shop. Your checkout total will differ.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("How we price this")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { showingPricing = false } } }
        }
    }

    private func bullet(_ s: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•").bold()
            Text(s).font(.subheadline)
        }
    }

    private func useLivePrices(config: KrogerConfig) async {
        krogerBusy = true
        defer { krogerBusy = false }
        let result = await store.applyLivePrices(config: config)
        krogerMessage = "Updated \(result.updated) of \(result.updated + result.failed) items from Kroger."
    }

    private func basketTotal(_ plan: WeekPlan) -> Double {
        plan.basket.filter { !$0.isPurchased }.reduce(0) { $0 + $1.price }
    }

    private struct Aisle: Identifiable {
        var id: String { name }
        let name: String
        let items: [GroceryItem]
    }

    private func aisles(in items: [GroceryItem]) -> [Aisle] {
        let grouped = Dictionary(grouping: items, by: { $0.aisle })
        return grouped
            .map { Aisle(name: $0.key, items: $0.value.sorted { $0.name < $1.name }) }
            .sorted { $0.name < $1.name }
    }

    private func aisleSection(_ aisle: Aisle) -> some View {
        Card(title: aisle.name) {
            ForEach(aisle.items) { item in
                Button {
                    store.togglePurchased(id: item.id)
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: item.isPurchased ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isPurchased ? Color.green : Color.secondary)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.name)
                                .strikethrough(item.isPurchased)
                                .foregroundStyle(item.isPurchased ? Color.secondary : Color.primary)
                            Text(item.packLabel)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if item.pantryDeducted > 0 {
                                Text("Pantry covered \(fmtQty(item.pantryDeducted)) \(item.packUnit)")
                                    .font(.caption2)
                                    .foregroundStyle(.green)
                            }
                            if let hint = item.leftoverHint {
                                if hint.hasPrefix("freeze") {
                                    HStack(spacing: 3) {
                                        Image(systemName: "snowflake").font(.caption2)
                                        Text(hint).font(.caption2)
                                    }.foregroundStyle(.blue)
                                } else {
                                    Text(hint).font(.caption2).foregroundStyle(.secondary)
                                }
                            }
                        }
                        Spacer()
                        Text("$\(String(format: "%.2f", item.price))")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var addItemCard: some View {
        Button {
            newItemName = ""
            showingAdd = true
        } label: {
            Label("Add your own item", systemImage: "plus.circle.fill")
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color(.secondarySystemGroupedBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }

    private func storeHandoffCard(_ plan: WeekPlan) -> some View {
        Card(title: "Export your list", subtitle: "Copy your list, then open \(settings.store.rawValue)") {
            Button {
                showingExport = true
            } label: {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("Export grocery list")
                    Spacer()
                    Image(systemName: "chevron.right")
                }
                .padding()
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private func productsToBuy(_ plan: WeekPlan) -> [GroceryItem] {
        plan.basket.filter { !$0.isPurchased }
    }

    private var exportSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Step 1: Copy your list")
                    .font(.headline)
                Button {
                    let text = store.currentPlan?.basket.filter { !$0.isPurchased }
                        .map { "\($0.packLabel) \($0.name)" }.joined(separator: "\n") ?? ""
                    UIPasteboard.general.string = text
                } label: {
                    Label("Copy grocery list", systemImage: "doc.on.doc")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Text("Step 2: Open your store")
                    .font(.headline)
                ForEach(StoreServiceAPI.exportProviders, id: \.self) { provider in
                    Button {
                        if let plan = store.currentPlan,
                           let url = StoreServiceAPI.exportURL(provider: provider, items: productsToBuy(plan)) {
                            UIApplication.shared.open(url)
                        }
                    } label: {
                        HStack {
                            Image(systemName: "cart")
                            Text("Open \(provider)")
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
                Text("Prices in DishPlan are estimates, not live prices, so your checkout total will differ.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
            }
            .padding()
            .navigationTitle("Export list")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { showingExport = false }
                }
            }
        }
    }

    private var addSheet: some View {
        NavigationStack {
            Form {
                TextField("Item name", text: $newItemName)
                Section {
                    Text("Added items appear under Pantry with a $0 estimate until a store price is available.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Add item")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showingAdd = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add") {
                        store.addOwnItem(name: newItemName.trimmingCharacters(in: .whitespaces))
                        showingAdd = false
                    }
                    .disabled(newItemName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }

    private func fmtQty(_ q: Double) -> String {
        q == q.rounded() ? String(Int(q)) : String(format: "%.1f", q)
    }
}


