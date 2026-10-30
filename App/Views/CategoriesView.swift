import SortedNotesCore
import SwiftData
import SwiftUI

struct CategoriesView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @Environment(CategoryStore.self) private var store
    @AppStorage(AppFeature.search.settingsKey) private var showsSearch = AppFeature.search.isEnabledByDefault
    @AppStorage(AppFeature.trash.settingsKey) private var showsTrash = AppFeature.trash.isEnabledByDefault
    @Query(filter: #Predicate<Note> { $0.deletedAt == nil }, sort: \Note.createdAt, order: .reverse)
    private var notes: [Note]
    @Query(filter: #Predicate<Note> { $0.deletedAt != nil }) private var trashedNotes: [Note]
    @State private var query = ""

    var body: some View {
        Group {
            if query.isEmpty {
                overview
            } else {
                searchResults
            }
        }
        .navigationTitle("Kategorien")
        .searchField(if: showsSearch, text: $query)
    }

    private var overview: some View {
        let counts = Dictionary(grouping: notes, by: \.categoryID).mapValues(\.count)
        let pending = counts[nil] ?? 0

        return List {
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
                    } else if !AppFeature.automaticSorting.isEnabled {
                        Text("Automatisches Sortieren ist ausgeschaltet. Verschiebe die Notizen selbst.")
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

            if showsTrash, !trashedNotes.isEmpty {
                Section {
                    NavigationLink(value: Route.trash) {
                        HStack {
                            Label("Papierkorb", systemImage: "trash")
                            Spacer()
                            CountText(count: trashedNotes.count)
                        }
                    }
                }
            }
        }
    }

    private var searchResults: some View {
        let matches = notes.filter { note in
            note.text.localizedStandardContains(query)
                || (note.originalText?.localizedStandardContains(query) ?? false)
                || note.items.contains { $0.text.localizedStandardContains(query) }
        }
        return List(matches) { note in
            NavigationLink {
                NoteDetailView(note: note)
            } label: {
                NoteRow(note: note, showsCategory: true)
            }
        }
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
    }

    /// Ausgewählte Kategorien plus abgewählte, in denen noch Notizen liegen. „Sonstiges“ zuletzt.
    private func visibleCategories(counts: [String?: Int]) -> [NoteCategory] {
        store.configuration.allCategories.filter { store.configuration.isSelected($0.id) || counts[$0.id] != nil }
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

private extension View {
    @ViewBuilder
    func searchField(if isEnabled: Bool, text: Binding<String>) -> some View {
        if isEnabled {
            searchable(text: text, prompt: "Alle Notizen durchsuchen")
        } else {
            self
        }
    }
}
