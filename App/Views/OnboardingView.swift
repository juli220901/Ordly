import SortedNotesCore
import SwiftUI

struct OnboardingView: View {
    @AppStorage(SettingsKey.onboardingCompleted) private var onboardingCompleted = false
    @AppStorage(SettingsKey.selectedCategories) private var selection = CategorySelection.default

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Du schreibst, sortedNotes sortiert. Wähle die Kategorien, in die deine Notizen einsortiert werden sollen. Das kannst du später jederzeit ändern.")
                        .foregroundStyle(.secondary)
                    CategoryGrid(selection: $selection)
                }
                .padding()
            }
            .navigationTitle("Willkommen")
            .safeAreaInset(edge: .bottom) {
                Button {
                    onboardingCompleted = true
                } label: {
                    Text("Los geht's")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
            }
        }
    }
}

/// Raster zum An- und Abwählen der Kategorien. „Sonstiges“ ist immer aktiv.
struct CategoryGrid: View {
    @Binding var selection: CategorySelection

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
            ForEach(CategoryCatalog.selectable) { category in
                CategoryChip(category: category, isSelected: selection.contains(category.id)) {
                    selection.toggle(category.id)
                }
            }
            CategoryChip(category: CategoryCatalog.other, isSelected: true, action: nil)
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

private struct CategoryChip: View {
    let category: NoteCategory
    let isSelected: Bool
    /// `nil`: Kategorie kann nicht abgewählt werden.
    let action: (() -> Void)?

    var body: some View {
        Button {
            action?()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: category.symbol)
                    .frame(width: 22)
                Text(category.name)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
                    .minimumScaleFactor(0.85)
                Spacer(minLength: 0)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
            }
            .font(.subheadline)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(isSelected ? Color.accentColor.opacity(0.12) : Color(.secondarySystemBackground))
            )
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
