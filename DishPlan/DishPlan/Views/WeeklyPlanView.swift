import SwiftUI

// MARK: - Home
//
// Observed home screen: tonight's featured meal with "Start Cooking", a weekly
// progress indicator, upcoming dinners with Swap, and a grocery total summary.

struct HomeView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    @State private var selectedNight: Int?
    @State private var swapNight: Int?
    @State private var rescheduleNight: Int?

    var body: some View {
        NavigationStack {
            ScrollView {
                if let plan = store.displayedPlan {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        weekChips
                        featuredCard(plan)
                        progressCard(plan)
                        upcomingSection(plan)
                        groceryTotalCard(plan)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                } else {
                    ProgressView("Building your week…")
                        .padding(.top, 80)
                }
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(item: $selectedNight) { night in
                if let plan = store.displayedPlan {
                    DinnerDetailView(night: night, assignment: plan.dinners[night])
                }
            }
            .sheet(item: $swapNight) { night in
                SwapModal(night: night)
            }
            .sheet(item: $rescheduleNight) { night in
                RescheduleModal(night: night)
            }
        }
        .onAppear { store.loadPlan(settings: settings) }
    }

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "fork.knife")
                .font(.system(size: 20, weight: .semibold))
            Text("DishPlan")
                .font(.system(size: 24, weight: .bold))
            Spacer()
        }
        .padding(.top, 6)
    }

    private var weekChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                weekChip("Last week", offset: -1)
                weekChip("This week", offset: 0)
                weekChip("Next week", offset: 1)
                weekChip(monthLabel, offset: 2)
            }
        }
    }

    private var monthLabel: String {
        let base = store.currentPlan?.weekStart ?? Date()
        return base.addingTimeInterval(14 * 24 * 3600).formatted(.dateTime.month(.abbreviated))
    }

    private func weekChip(_ title: String, offset: Int) -> some View {
        let selected = store.weekOffset == offset
        let disabled = offset == -1 && store.history.isEmpty
        return Button {
            guard !disabled else { return }
            if offset >= 1 { store.ensureFuturePlan(offset: offset, settings: settings) }
            store.weekOffset = offset
        } label: {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(selected ? Color.primary : Color(.systemBackground))
                .foregroundStyle(selected ? Color(.systemBackground) : Color.primary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? Color.primary : Color(.separator).opacity(0.6), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }

    private func featuredDinner(_ plan: WeekPlan) -> DinnerAssignment? {
        let weekday = Calendar.current.component(.weekday, from: Date()) - 1
        return plan.dinners.first { $0.nightIndex == weekday && !$0.isSkipped }
            ?? plan.dinners.first { !$0.isSkipped }
    }

    private func featuredCard(_ plan: WeekPlan) -> some View {
        Group {
            if let dinner = featuredDinner(plan) {
                VStack(alignment: .leading, spacing: 12) {
                    if let imageName = dinner.recipe.imageName {
                        Image(imageName)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 200)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .clipped()
                    }
                    Text("TONIGHT · \(DayLetters.names[dinner.nightIndex].uppercased())")
                        .font(.caption.weight(.semibold))
                        .tracking(1.1)
                        .foregroundStyle(.orange)
                    Text(dinner.recipe.title)
                        .font(.system(size: 28, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 6) {
                        Text("$\(String(format: "%.2f", dinner.effectivePrice / Double(max(dinner.servings, 1))))")
                        Text("·")
                        Text("\(dinner.recipe.readyInMinutes)m")
                        Text("· serves \(dinner.servings)")
                        Text("· ~\(dinner.recipe.caloriesPerServing) cal")
                        if dinner.cooked {
                            Text("· cooked").foregroundStyle(.green)
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                    if let note = dinner.recipe.thawNote {
                        Label(note, systemImage: "snowflake")
                            .font(.caption)
                            .foregroundStyle(.blue)
                    }

                    Button {
                        selectedNight = dinner.nightIndex
                    } label: {
                        Label(dinner.cooked ? "Cook again" : "Start Cooking", systemImage: "flame.fill")
                    }
                    .buttonStyle(DarkPillButton())
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 22))
            }
        }
    }

    private func progressCard(_ plan: WeekPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("THIS WEEK'S PROGRESS")
                    .font(.caption.weight(.semibold))
                    .tracking(1.1)
                    .foregroundStyle(.secondary)
                Spacer()
                Text("\(plan.cookedCount) of \(plan.activeCount) cooked")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: Double(plan.cookedCount), total: Double(max(plan.activeCount, 1)))
                .tint(.primary)
        }
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }

    private func upcomingSection(_ plan: WeekPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("UPCOMING DINNERS")
                .font(.caption.weight(.semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            ForEach(plan.dinners.sorted { $0.nightIndex < $1.nightIndex }) { dinner in
                DinnerRow(
                    dinner: dinner,
                    onTap: { selectedNight = dinner.nightIndex },
                    onSwap: { swapNight = dinner.nightIndex },
                    onReschedule: { rescheduleNight = dinner.nightIndex },
                    onSkip: { store.toggleSkip(night: dinner.nightIndex, settings: settings) },
                    onCook: { store.setCooked(night: dinner.nightIndex, cooked: !dinner.cooked, settings: settings) }
                )
            }
        }
    }

    private func groceryTotalCard(_ plan: WeekPlan) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("GROCERY ESTIMATE")
                .font(.caption.weight(.semibold))
                .tracking(1.1)
                .foregroundStyle(.secondary)
            HStack(alignment: .firstTextBaseline) {
                Text("$\(String(format: "%.2f", plan.totalBasketPrice))")
                    .font(.system(size: 30, weight: .bold))
                Spacer()
                Text("\(plan.basket.filter { !$0.isPurchased }.count) items · \(settings.store.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            NavigationLink {
                GroceryListView()
            } label: {
                Text("View grocery list")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
        }
        .padding(16)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: - Dinner row

struct DinnerRow: View {
    let dinner: DinnerAssignment
    let onTap: () -> Void
    let onSwap: () -> Void
    let onReschedule: () -> Void
    let onSkip: () -> Void
    let onCook: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Button(action: onTap) {
                HStack(alignment: .top, spacing: 12) {
                    if !dinner.isSkipped, let imageName = dinner.recipe.imageName {
                        Image(imageName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .clipped()
                    }
                    VStack(alignment: .leading, spacing: 3) {
                    Text(DayLetters.names[dinner.nightIndex].uppercased())
                        .font(.caption.weight(.semibold))
                        .tracking(1.1)
                        .foregroundStyle(.orange)
                    Text(dinner.isSkipped ? "Not cooking" : dinner.recipe.title)
                        .font(.headline)
                        .foregroundStyle(dinner.isSkipped ? Color.secondary : Color.primary)
                        .multilineTextAlignment(.leading)
                    if !dinner.isSkipped {
                        HStack(spacing: 4) {
                            Text("$\(String(format: "%.2f", dinner.effectivePrice / Double(max(dinner.servings, 1))))")
                            Text("·")
                            Text("\(dinner.recipe.readyInMinutes)m")
                            Text("·")
                            Text("~\(dinner.recipe.caloriesPerServing) cal")
                            Text("·")
                            HStack(spacing: 2) {
                                Image(systemName: "hand.thumbsup")
                                Text("\(dinner.recipe.upCount)")
                            }
                            HStack(spacing: 2) {
                                Image(systemName: "hand.thumbsdown")
                                Text("\(dinner.recipe.downCount)")
                            }
                            if dinner.cooked {
                                Text("· ✓ cooked").foregroundStyle(.green)
                            }
                        }
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    }
                    Spacer(minLength: 0)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            if !dinner.isSkipped {
                Menu {
                    Button {
                        onReschedule()
                    } label: { Label("Reschedule", systemImage: "calendar") }
                    Button {
                        onCook()
                    } label: {
                        Label(dinner.cooked ? "Unmark cooked" : "I cooked it",
                              systemImage: dinner.cooked ? "arrow.uturn.backward" : "checkmark.circle")
                    }
                    Button(role: .destructive) {
                        onSkip()
                    } label: { Label("Skip night", systemImage: "minus.circle") }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.headline)
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else {
                Button(action: onSkip) {
                    Image(systemName: "plus.circle")
                }
                .buttonStyle(.plain)
            }
        }
        .padding(14)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .contextMenu {
            if !dinner.isSkipped {
                Button("Reschedule", action: onReschedule)
                Button(dinner.cooked ? "Unmark cooked" : "I cooked it", action: onCook)
                Button("Skip night", role: .destructive, action: onSkip)
            }
        }
    }
}

// MARK: - Plan (settings for the week)
//
// Observed Plan screen: week chips, "N dinners planned / Build a different
// week / Clear this week", COOKING FOR, NIGHTS YOU'RE COOKING, SHOPPING DAY,
// GROCERY BUDGET.

struct PlanView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store

    var body: some View {
        NavigationStack {
            ScrollView {
                if let plan = store.displayedPlan {
                    VStack(spacing: 14) {
                        weekChipRow
                        summaryCard(plan)
                        cookingForCard
                        nightsCard
                        shoppingDayCard
                        budgetCard
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                } else {
                    ProgressView("Building your week…")
                        .padding(.top, 80)
                }
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .navigationTitle("Plan")
        }
        .onAppear { store.loadPlan(settings: settings) }
    }

    private var monthLabel: String {
        let base = store.currentPlan?.weekStart ?? Date()
        return base.addingTimeInterval(14 * 24 * 3600).formatted(.dateTime.month(.abbreviated))
    }

    private var weekChipRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip("Last week", offset: -1)
                chip("This week", offset: 0)
                chip("Next week", offset: 1)
                chip(monthLabel, offset: 2)
            }
        }
        .padding(.top, 6)
    }

    private func chip(_ title: String, offset: Int) -> some View {
        let selected = store.weekOffset == offset
        let disabled = offset == -1 && store.history.isEmpty
        return Button {
            guard !disabled else { return }
            if offset >= 1 { store.ensureFuturePlan(offset: offset, settings: settings) }
            store.weekOffset = offset
        } label: {
            Text(title)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(selected ? Color.primary : Color(.systemBackground))
                .foregroundStyle(selected ? Color(.systemBackground) : Color.primary)
                .clipShape(Capsule())
                .overlay(Capsule().stroke(selected ? Color.primary : Color(.separator).opacity(0.6), lineWidth: 1.5))
        }
        .buttonStyle(.plain)
        .disabled(disabled)
        .opacity(disabled ? 0.35 : 1)
    }

    private func summaryCard(_ plan: WeekPlan) -> some View {
        let label: String = {
            switch store.weekOffset {
            case 1: return "NEXT WEEK"
            case 2: return monthLabel.uppercased()
            case -1: return "LAST WEEK"
            default: return "THIS WEEK"
            }
        }()
        return Card(title: label, subtitle: "$\(String(format: "%.2f", plan.totalBasketPrice))") {
            Text("\(plan.activeCount) dinner\(plan.activeCount == 1 ? "" : "s") planned")
                .font(.headline)
            Button {
                store.regenerateDisplayed(settings: settings)
            } label: {
                Label("Build a different week", systemImage: "arrow.triangle.2.circlepath")
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.bordered)
            Button("Clear this week") {
                store.clearDisplayedWeek()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
        }
    }

    private var cookingForCard: some View {
        @Bindable var s = settings
        return Card(title: "Cooking for") {
            HStack(spacing: 14) {
                Button {
                    s.peopleCount = max(1, s.peopleCount - 1)
                    settings.save()
                    store.refreshDisplayedBasket(settings: settings)
                } label: {
                    Image(systemName: "minus")
                        .frame(width: 36, height: 36)
                        .background(Color(.systemBackground))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Text("\(s.peopleCount)")
                    .font(.title.bold())
                    .frame(minWidth: 32)

                Button {
                    s.peopleCount = min(8, s.peopleCount + 1)
                    settings.save()
                    store.refreshDisplayedBasket(settings: settings)
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 36, height: 36)
                        .background(Color(.systemBackground))
                        .clipShape(Circle())
                }
                .buttonStyle(.plain)

                Text("people").foregroundStyle(.secondary)
                Spacer()
            }
            Toggle("Show kid friendly dinners", isOn: $s.kidFriendly)
                .onChange(of: s.kidFriendly) { _, _ in settings.save() }
        }
    }

    private var nightsCard: some View {
        let letters = ["M", "T", "W", "T", "F", "S", "S"]
        return Card(title: "Nights you're cooking") {
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { i in
                    let night = (i + 1) % 7
                    let on = settings.cookingNights.contains(night)
                    Button {
                        if on { settings.cookingNights.remove(night) } else { settings.cookingNights.insert(night) }
                        settings.save()
                        store.refreshDisplayedBasket(settings: settings)
                    } label: {
                        Text(letters[i])
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(on ? Color(.systemBackground) : Color(.secondarySystemBackground))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(on ? Color.primary : Color(.separator).opacity(0.5), lineWidth: on ? 2 : 1))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
            }
            Text("\(settings.cookingNights.count) dinner\(settings.cookingNights.count == 1 ? "" : "s") a week")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var shoppingDayCard: some View {
        Card(title: "Shopping day") {
            Picker("Shopping day", selection: Binding(
                get: { settings.shoppingDay },
                set: { settings.shoppingDay = $0; settings.save() }
            )) {
                ForEach(0..<7, id: \.self) { i in
                    Text(DayLetters.names[i]).tag(i)
                }
            }
            .pickerStyle(.segmented)
            Text("Pick the day you usually shop. Reminders use this day.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var budgetCard: some View {
        Card(title: "Grocery budget") {
            HStack(alignment: .firstTextBaseline) {
                Text("$\(Int(settings.budget))")
                    .font(.title.bold())
                Spacer()
                Text("a week").font(.caption).foregroundStyle(.secondary)
            }
            Slider(value: Binding(
                get: { settings.budget },
                set: { settings.budget = $0; settings.save() }
            ), in: 40...400, step: 10)
            .tint(.primary)
        }
    }
}

// MARK: - Dinner detail / cooking view

struct DinnerDetailView: View {
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let night: Int
    @State var assignment: DinnerAssignment

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let imageName = assignment.recipe.imageName {
                        Image(imageName)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 20))
                            .clipped()
                    }
                    Card(title: assignment.recipe.title,
                         subtitle: "\(assignment.recipe.readyInMinutes) min · serves \(assignment.servings) · ~\(assignment.recipe.caloriesPerServing) cal/serving") {
                        Stepper(value: $assignment.servings, in: 1...12) {
                            Text("Servings: \(assignment.servings)")
                        }
                        Text("$\(String(format: "%.2f", assignment.effectivePrice)) estimated")
                            .font(.headline)
                        if let note = assignment.recipe.thawNote {
                            Label(note, systemImage: "snowflake")
                                .font(.caption)
                                .foregroundStyle(.blue)
                        }
                    }

                    Card(title: "Nutrition (estimate)") {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("\(assignment.recipe.caloriesPerServing)")
                                .font(.system(size: 36, weight: .bold))
                            Text("cal per serving")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Spacer()
                        }
                        Text("Rough estimate from generic ingredient data — it doesn't account for the specific products you buy and is not medical advice.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Card(title: "Ingredients") {
                        ForEach(assignment.recipe.scaled(to: assignment.servings).ingredients) { ing in
                            HStack {
                                Text(ing.name)
                                Spacer()
                                Text("\(String(format: "%.1f", ing.quantity)) \(ing.unit)")
                                    .foregroundStyle(.secondary)
                            }
                            .font(.subheadline)
                        }
                    }

                    Card(title: "Instructions") {
                        Text(assignment.recipe.instructions)
                            .font(.subheadline)
                    }

                    Card(title: "Was it good?") {
                        HStack(spacing: 16) {
                            Button {
                                toggleThumb(1)
                            } label: {
                                Label("Loved it · \(assignment.recipe.upCount)",
                                      systemImage: assignment.thumb == 1 ? "hand.thumbsup.fill" : "hand.thumbsup")
                            }
                            .buttonStyle(.bordered)
                            Button {
                                toggleThumb(-1)
                            } label: {
                                Label("Not for us · \(assignment.recipe.downCount)",
                                      systemImage: assignment.thumb == -1 ? "hand.thumbsdown.fill" : "hand.thumbsdown")
                            }
                            .buttonStyle(.bordered)
                        }
                    }

                    Button {
                        assignment.cooked.toggle()
                    } label: {
                        Label(assignment.cooked ? "Cooked it ✓" : "I cooked it",
                              systemImage: assignment.cooked ? "checkmark.circle.fill" : "checkmark.circle")
                    }
                    .buttonStyle(DarkPillButton())

                    Button {
                        settings.hiddenRecipeIDs.append(assignment.recipe.id)
                        settings.save()
                        if let plan = store.displayedPlan,
                           let alt = MealPlanner.eligibleRecipes(for: settings).first(where: { $0.id != assignment.recipe.id }) {
                            store.replaceDinner(night: night, recipe: alt, settings: settings)
                        }
                        dismiss()
                    } label: {
                        Label("Hide this recipe", systemImage: "eye.slash")
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                }
                .padding(20)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .navigationTitle(DayLetters.names[night])
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        store.updateDinner(night: night, assignment: assignment, settings: settings)
                        dismiss()
                    }
                }
            }
        }
    }
}

extension DinnerDetailView {
    private func toggleThumb(_ value: Int) {
        let old = assignment.thumb
        assignment.thumb = (old == value) ? nil : value
        var up = assignment.recipe.upCount
        var down = assignment.recipe.downCount
        if old == 1 { up -= 1 } else if old == -1 { down -= 1 }
        if assignment.thumb == 1 { up += 1 } else if assignment.thumb == -1 { down += 1 }
        assignment.recipe.communityUp = max(0, up)
        assignment.recipe.communityDown = max(0, down)
    }
}

// MARK: - Swap modal (alternatives with price deltas)

struct SwapModal: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    let night: Int

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 12) {
                    if let plan = store.displayedPlan,
                       let current = plan.dinners.first(where: { $0.nightIndex == night }) {
                        Text("Swap \(current.recipe.title)")
                            .font(.subheadline.weight(.semibold))
                            .padding(.top, 6)

                        ForEach(alternatives(plan, current), id: \.id) { recipe in
                            Button {
                                store.replaceDinner(night: night, recipe: recipe, settings: settings)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    if let imageName = recipe.imageName {
                                        Image(imageName)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 56, height: 56)
                                            .clipShape(RoundedRectangle(cornerRadius: 10))
                                            .clipped()
                                    }
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(recipe.title).font(.body).foregroundStyle(.primary)
                                        HStack(spacing: 4) {
                                            Text("\(recipe.readyInMinutes) min · ~\(recipe.caloriesPerServing) cal ·")
                                            Image(systemName: "hand.thumbsup")
                                            Text("\(recipe.upCount)")
                                        }
                                        .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    deltaLabel(recipe, current)
                                }
                                .padding(14)
                                .background(Color(.secondarySystemGroupedBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(20)
            }
            .navigationTitle("Swap dinner")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }

    private func alternatives(_ plan: WeekPlan, _ current: DinnerAssignment) -> [Recipe] {
        let eligible = MealPlanner.eligibleRecipes(for: settings)
        let used = Set(plan.dinners.filter { !$0.isSkipped }.map { $0.recipe.id })
        return eligible.filter { !used.contains($0.id) && $0.id != current.recipe.id }
    }

    private func deltaLabel(_ recipe: Recipe, _ current: DinnerAssignment) -> some View {
        let newPrice = recipe.scaled(to: current.servings).totalPrice
        let diff = newPrice - current.effectivePrice
        let sign = diff >= 0 ? "+" : "-"
        return Text("\(sign)$\(String(format: "%.2f", abs(diff)))")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(diff <= 0 ? Color.green : Color.red)
    }
}

// MARK: - Reschedule modal

struct RescheduleModal: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppSettings.self) private var settings
    @Environment(PlanStore.self) private var store
    let night: Int

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Move this dinner to another night")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 4)
                    ForEach(0..<7, id: \.self) { day in
                        Button {
                            store.rescheduleDinner(from: night, to: day, settings: settings)
                            dismiss()
                        } label: {
                            HStack {
                                Text(DayLetters.names[day])
                                    .font(.body.weight(.medium))
                                    .foregroundStyle(.primary)
                                Spacer()
                                if day == night {
                                    Text("Current")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                            .padding(14)
                            .background(day == night ? Color(.secondarySystemBackground) : Color(.systemBackground))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(day == night ? Color.primary : Color(.separator).opacity(0.5), lineWidth: 1)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                        }
                        .buttonStyle(.plain)
                        .disabled(day == night)
                    }
                }
                .padding(20)
            }
            .navigationTitle("Reschedule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Paywall

struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable private var settings: AppSettings
    @State private var subscriptions = SubscriptionManager()
    @State private var purchasing = false
    @State private var message: String?
    /// When provided, called after a successful purchase or "Continue for free".
    var onFinish: (() -> Void)? = nil

    init(onFinish: (() -> Void)? = nil) {
        self.onFinish = onFinish
        self.settings = AppSettings.shared
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    Image(systemName: "fork.knife.circle.fill")
                        .font(.system(size: 52))
                        .foregroundStyle(.primary)
                        .padding(.top, 24)
                    Text("DishPlan Pro")
                        .font(.title.bold())
                    Text("Get your week of dinners and a priced grocery list.")
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)

                    VStack(alignment: .leading, spacing: 10) {
                        feature("Weekly dinners and one grocery list")
                        feature("Priced at your store")
                        feature("Swap any dinner — list updates")
                        feature("Pantry staples deducted every week")
                        feature("Previous weeks (3)")
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(spacing: 10) {
                        planOption(.yearly, title: yearlyTitle, note: "7-day free trial")
                        planOption(.monthly, title: monthlyTitle, note: "Billed monthly")
                    }

                    Button {
                        Task { await buy() }
                    } label: {
                        HStack {
                            if purchasing { ProgressView() }
                            Text(purchasing ? "Working…" : buyLabel)
                        }
                    }
                    .buttonStyle(DarkPillButton())
                    .disabled(purchasing)

                    Button("Continue for free") { continueFree() }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    if let message {
                        Text(message)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    Text("Grocery prices are estimates, not live prices from any retailer. Prices are shown before you purchase, in your local currency.")
                        .font(.caption2)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
            }
            .background(Color(.systemBackground).ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if onFinish == nil { Button("Close") { dismiss() } }
                }
            }
            .task {
                await subscriptions.loadProducts()
                if await subscriptions.hasActiveSubscription() {
                    settings.isSubscribed = true
                    settings.save()
                }
            }
        }
    }

    private var yearlyTitle: String {
        if let price = subscriptions.yearlyProduct?.displayPrice { return "\(price)/year" }
        return "$29.99/year"
    }
    private var monthlyTitle: String {
        if let price = subscriptions.monthlyProduct?.displayPrice { return "\(price)/month" }
        return "$9.99/month"
    }
    private var buyLabel: String {
        settings.plan == .yearly ? "Start my free trial" : "Subscribe — \(monthlyTitle)"
    }

    private func finish() {
        if let onFinish { onFinish() } else { dismiss() }
    }

    private func continueFree() {
        settings.trialStartDate = Date()
        settings.save()
        finish()
    }

    private func buy() async {
        purchasing = true
        defer { purchasing = false }
        let productID = settings.plan == .yearly ? SubscriptionManager.yearlyID : SubscriptionManager.monthlyID

        if subscriptions.products.isEmpty {
            // StoreKit products not available in this build: subscribe locally.
            settings.isSubscribed = true
            settings.trialStartDate = Date()
            settings.save()
            message = "StoreKit products not loaded — subscribed locally for this build."
            finish()
            return
        }

        if await subscriptions.purchase(productID) {
            settings.isSubscribed = true
            settings.trialStartDate = Date()
            settings.save()
            finish()
        } else if let err = subscriptions.lastError {
            message = err
        }
    }

    private func planOption(_ plan: AppSettings.SubscriptionPlan, title: String, note: String) -> some View {
        Button {
            settings.plan = plan
            settings.save()
        } label: {
            HStack {
                Image(systemName: settings.plan == plan ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(settings.plan == plan ? Color.primary : Color.secondary)
                VStack(alignment: .leading) {
                    Text(title).font(.headline).foregroundStyle(.primary)
                    Text(note).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(settings.plan == plan ? Color.primary : Color.clear, lineWidth: 2)
            )
        }
        .buttonStyle(.plain)
    }

    private func feature(_ s: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill").foregroundStyle(.primary)
            Text(s)
        }
    }
}

extension Int: @retroactive Identifiable {
    public var id: Int { self }
}
