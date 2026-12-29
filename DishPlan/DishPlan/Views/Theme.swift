import SwiftUI

// MARK: - Design system
//
// Clean, white, large left-aligned headings, thin progress bar, dark pill
// buttons — closer to the observed TapCook layout while keeping DishPlan's own
// identity (name, fork icon, colors).

// MARK: Onboarding scaffold

struct OnboardingScaffold<Content: View>: View {
    let progress: Double
    let title: String
    var subtitle: String? = nil
    var continueTitle: String = "Continue"
    var continueEnabled: Bool = true
    var hideContinue: Bool = false
    var onBack: (() -> Void)? = nil
    var onContinue: () -> Void = {}
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                Button {
                    onBack?()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.headline)
                        .frame(width: 32, height: 32, alignment: .leading)
                }
                .opacity(onBack == nil ? 0 : 1)
                .disabled(onBack == nil)

                ProgressView(value: max(0, min(1, progress)))
                    .tint(.primary)
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(title)
                            .font(.system(size: 30, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                        if let subtitle {
                            Text(subtitle)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }

                    content
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 24)
            }

            if !hideContinue {
                Button(continueTitle, action: onContinue)
                    .buttonStyle(DarkPillButton())
                    .disabled(!continueEnabled)
                    .opacity(continueEnabled ? 1 : 0.35)
                    .padding(.horizontal, 20)
                    .padding(.top, 8)
                    .padding(.bottom, 6)
            }
        }
        .background(Color(.systemBackground).ignoresSafeArea())
        .navigationBarHidden(true)
    }
}

// MARK: Buttons

struct DarkPillButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .background(Color.primary)
            .foregroundStyle(Color(.systemBackground))
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

struct OutlinePillButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.vertical, 10)
            .padding(.horizontal, 16)
            .background(Color(.systemBackground))
            .overlay(Capsule().stroke(Color.primary, lineWidth: 1.5))
            .clipShape(Capsule())
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

// MARK: Selectable cards / chips

struct ChoiceCard: View {
    let title: String
    var subtitle: String? = nil
    var symbol: String? = nil
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.title3)
                        .frame(width: 28)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                    if let subtitle {
                        Text(subtitle)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if selected {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(.primary)
                }
            }
            .padding(14)
            .background(selected ? Color(.secondarySystemBackground) : Color(.systemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(selected ? Color.primary : Color(.separator).opacity(0.5),
                            lineWidth: selected ? 2 : 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

struct ToggleChip: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(selected ? Color.primary : Color(.systemBackground))
                .foregroundStyle(selected ? Color(.systemBackground) : Color.primary)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(selected ? Color.primary : Color(.separator).opacity(0.5), lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: Cards (used across Plan / Grocery / Kitchen)

struct Card<Content: View>: View {
    let title: String
    var subtitle: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.caption.weight(.semibold))
                    .tracking(1.1)
                    .foregroundStyle(.secondary)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

// MARK: Small helper for day letters

enum DayLetters {
    static let short = ["S", "M", "T", "W", "T", "F", "S"]       // Sun..Sat
    static let names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
}
