import SortedNotesCore
import SwiftUI

struct OnboardingView: View {
    @AppStorage(SettingsKey.onboardingCompleted) private var onboardingCompleted = false
    /// Feature I28: zuerst die kurze Einführung.
    @State private var showsIntroduction = AppFeature.introduction.isEnabled && DemoScene.current != .onboarding

    var body: some View {
        if showsIntroduction {
            IntroductionView {
                withAnimation { showsIntroduction = false }
            }
        } else {
            categorySelection
        }
    }

    private var categorySelection: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Du schreibst, sortedNotes sortiert. Wähle die Kategorien, in die deine Notizen einsortiert werden sollen. Das kannst du später jederzeit ändern.")
                        .foregroundStyle(.secondary)
                    CategoryGrid()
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

/// Feature I28: Eine Beispielnotiz sortiert sich vor den Augen ein.
private struct IntroductionView: View {
    let onContinue: () -> Void
    @State private var isSorted = false

    private let chips = [
        (id: "einkauf", name: "Einkauf", symbol: "cart"),
        (id: "filme", name: "Filme", symbol: "film"),
        (id: "business", name: "Ideen", symbol: "lightbulb"),
    ]

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Text("Einfach losschreiben")
                .font(.largeTitle.bold())

            VStack(spacing: 36) {
                Text("Milch und Eier kaufen")
                    .font(.title3)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 28)
                    .frame(maxWidth: 260)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16))
                    .scaleEffect(isSorted ? 0.3 : 1)
                    .offset(y: isSorted ? 90 : 0)
                    .opacity(isSorted ? 0 : 1)

                HStack(spacing: 8) {
                    ForEach(chips, id: \.id) { category in
                        let isTarget = isSorted && category.id == "einkauf"
                        Label(category.name, systemImage: category.symbol)
                            .fixedSize()
                            .font(.footnote.weight(.medium))
                            .lineLimit(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(
                                isTarget ? Color.accentColor.opacity(0.25) : Color(.secondarySystemBackground),
                                in: Capsule()
                            )
                            .scaleEffect(isTarget ? 1.1 : 1)
                    }
                }
            }
            .frame(height: 220)

            Text("Beim Schließen der App sortiert Apple Intelligence deine Notiz in die passende Kategorie – lokal auf deinem iPhone.")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
            Spacer()

            Button(action: onContinue) {
                Text("Weiter")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(24)
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1.6))
                withAnimation(.spring(duration: 0.8)) { isSorted.toggle() }
            }
        }
    }
}

/// Raster zum An- und Abwählen der Kategorien. „Sonstiges“ ist immer aktiv.
struct CategoryGrid: View {
    @Environment(CategoryStore.self) private var store

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10)], spacing: 10) {
            ForEach(store.configuration.selectableCategories) { category in
                CategoryChip(category: category, isSelected: store.configuration.isSelected(category.id)) {
                    store.configuration.toggleSelection(of: category.id)
                }
            }
            CategoryChip(category: CategoryCatalog.other, isSelected: true, action: nil)
        }
        .sensoryFeedback(.selection, trigger: store.configuration.selectedIDs)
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
