import SortedNotesCore
import SwiftData
import SwiftUI

struct CategoriesView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @AppStorage(SettingsKey.selectedCategories) private var selection = CategorySelection.default
    @Query private var notes: [Note]

    var body: some View {
        let counts = Dictionary(grouping: notes, by: \.categoryID).mapValues(\.count)
        let pending = counts[nil] ?? 0

        List {
            if pending > 0 {
                Section {
                    NavigationLink(value: Route.category(nil)) {
                        HStack {
                            Label("Noch nicht sortiert", systemImage: "hourglass")
                            Spacer()
                            if coordinator.isSorting {
                                ProgressView()
                            } else {
                                CountText(count: pending)
                            }
                        }
                    }
                } footer: {
                    if let message = coordinator.unavailableMessage {
                        Text(message)
                    }
                }
            }

            Section {
                ForEach(visibleCategories(counts: counts)) { category in
                    NavigationLink(value: Route.category(category.id)) {
                        HStack {
                            Label(category.name, systemImage: category.symbol)
                            Spacer()
                            CountText(count: counts[category.id] ?? 0)
                        }
                    }
                }
            }
        }
        .navigationTitle("Kategorien")
    }

    /// Ausgewählte Kategorien plus abgewählte, in denen noch Notizen liegen. „Sonstiges“ zuletzt.
    private func visibleCategories(counts: [String?: Int]) -> [NoteCategory] {
        CategoryCatalog.selectable.filter { selection.contains($0.id) || counts[$0.id] != nil }
            + [CategoryCatalog.other]
    }
}

private struct CountText: View {
    let count: Int

    var body: some View {
        Text(count, format: .number)
            .foregroundStyle(.secondary)
            .monospacedDigit()
    }
}
