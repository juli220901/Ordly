import SortedNotesCore
import SwiftData
import SwiftUI

struct CategoriesView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @Environment(CategoryStore.self) private var store
    @AppStorage(AppFeature.search.settingsKey) private var showsSearch = AppFeature.search.isEnabledByDefault
    @AppStorage(AppFeature.trash.settingsKey) private var showsTrash = AppFeature.trash.isEnabledByDefault
    @AppStorage(AppFeature.archive.settingsKey) private var showsArchive = AppFeature.archive.isEnabledByDefault
    @AppStorage(AppFeature.allNotes.settingsKey) private var showsAllNotes = AppFeature.allNotes.isEnabledByDefault
    @Query(filter: #Predicate<Note> { $0.deletedAt == nil && $0.archivedAt == nil }, sort: \Note.createdAt, order: .reverse)
    private var notes: [Note]
    @Query(filter: #Predicate<Note> { $0.deletedAt != nil }) private var trashedNotes: [Note]
    /// Feature I11
    @Query(filter: #Predicate<Note> { $0.deletedAt == nil && $0.archivedAt != nil }, sort: \Note.createdAt, order: .reverse)
    private var archivedNotes: [Note]
    /// Feature I32
    @AppStorage(AppFeature.manageCategories.settingsKey)
    private var managesCategories = AppFeature.manageCategories.isEnabledByDefault
    @State private var showsNewCategory = false
    /// Feature I33
    @AppStorage(AppFeature.resortOther.settingsKey) private var allowsResort = AppFeature.resortOther.isEnabledByDefault
    @AppStorage(SettingsKey.resortCategorySnapshot) private var resortSnapshot = ""
    @AppStorage(AppFeature.mergeDuplicates.settingsKey)
    private var mergesDuplicates = AppFeature.mergeDuplicates.isEnabledByDefault
    @State private var query = ""
    /// Feature I37
    @AppStorage(AppFeature.arrangeCategories.settingsKey)
    private var arrangesCategories = AppFeature.arrangeCategories.isEnabledByDefault

    var body: some View {
        Group {
            if query.isEmpty {
                overview
            } else {
                searchResults
            }
        }
        .navigationTitle("Kategorien")
        .noteListToolbar(count: nil)
        .toolbar {
            // Feature I37: Griffe zum Verschieben einblenden.
            if arrangesCategories, query.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    EditButton()
                }
            }
        }
        .sheet(isPresented: $showsNewCategory) {
            CustomCategoryForm(category: nil)
        }
        .searchField(if: showsSearch, text: $query)
        .onAppear {
            // Feature I33: beim ersten Mal den Ausgangsstand merken, ohne Hinweis.
            if resortSnapshot.isEmpty {
                resortSnapshot = activeIDsKey
            }
        }
        .task(id: otherNotes.count) {
            await coordinator.refreshCategorySuggestion(otherNotes: otherNotes)
        }
    }

    /// Bei Ankreuzlisten die offenen Einträge wie in der Liste selbst, sonst die Notizen.
    private func displayedCount(for categoryID: String, notes: [Note]) -> Int {
        let inCategory = notes.filter { $0.categoryID == categoryID }
        guard store.configuration.options(for: categoryID).display == .checklist else { return inCategory.count }
        return ChecklistView.openCount(of: inCategory, mergesDuplicates: mergesDuplicates)
    }

    /// Feature I33: aktive Kategorien als vergleichbarer Text.
    private var activeIDsKey: String {
        store.configuration.activeCategories.map(\.id).sorted().joined(separator: ",")
    }

    /// Feature I33: Hinweis, wenn seit dem letzten Mal Kategorien dazugekommen sind
    /// und in „Sonstiges“ Notizen liegen, die das Modell dort abgelegt hat.
    private var resortBanner: (count: Int, names: [String])? {
        guard allowsResort, !resortSnapshot.isEmpty else { return nil }
        let known = Set(resortSnapshot.split(separator: ",").map(String.init))
        let added = store.configuration.activeCategories.filter { !known.contains($0.id) }
        let count = otherNotes.filter { !$0.isManuallyAssigned }.count
        guard !added.isEmpty, count > 0 else { return nil }
        return (count, added.map(\.name))
    }

    /// Feature I21: Notizen in „Sonstiges“, neueste zuerst.
    private var otherNotes: [Note] {
        notes.filter { $0.categoryID == CategoryCatalog.otherID }
    }

    private var overview: some View {
        let counts = Dictionary(grouping: notes, by: \.categoryID).mapValues(\.count)
        let pending = counts[nil] ?? 0

        return List {
            // Feature I33: nach neuen Kategorien „Sonstiges“ neu sortieren.
            if let banner = resortBanner {
                ResortBanner(count: banner.count, newNames: banner.names) {
                    withAnimation {
                        coordinator.resortOther()
                        resortSnapshot = activeIDsKey
                    }
                } onDismiss: {
                    withAnimation { resortSnapshot = activeIDsKey }
                }
            }

            if let suggestion = coordinator.categorySuggestion {
                CategorySuggestionBanner(
                    suggestion: suggestion.suggestion,
                    onAccept: { withAnimation { coordinator.acceptCategorySuggestion() } },
                    onDismiss: { withAnimation { coordinator.dismissCategorySuggestion(otherCount: otherNotes.count) } }
                )
            }

            // Nach einem Import (Feature I31) dauert das Einsortieren eine Weile.
            if let progress = coordinator.progress {
                Section {
                    SortProgressView(progress: progress)
                        .font(.subheadline)
                        .padding(.vertical, 4)
                }
            }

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

            // Feature I29: ohne die gesperrten Kategorien gezählt.
            if showsAllNotes, !notes.isEmpty {
                Section {
                    NavigationLink(value: Route.allNotes) {
                        HStack {
                            Label("Alle Notizen", systemImage: "tray.full")
                            Spacer()
                            CountText(count: notes.filter { !coordinator.isLocked($0.categoryID) }.count)
                        }
                    }
                }
            }

            let visible = visibleCategories(counts: counts)
            // Feature I37: angeheftete Kategorien ganz oben.
            let pinned = arrangesCategories ? store.configuration.pinned(among: visible) : []
            let pinnedIDs = Set(pinned.map(\.id))
            let rest = visible.filter { !pinnedIDs.contains($0.id) }

            if !pinned.isEmpty {
                Section("Angeheftet") {
                    ForEach(pinned) { category in
                        categoryRow(category)
                    }
                    .onMove { source, destination in
                        let ids = CategoryConfiguration.moving(pinned.map(\.id), from: source, to: destination)
                        store.configuration.reorderPinned(ids)
                    }
                }
            }

            Section {
                ForEach(rest) { category in
                    categoryRow(category)
                        // „Sonstiges“ bleibt immer unten.
                        .moveDisabled(category.id == CategoryCatalog.otherID)
                }
                .onMove(perform: arrangesCategories ? { source, destination in
                    let ids = CategoryConfiguration.moving(rest.map(\.id), from: source, to: destination)
                    store.configuration.reorderCategories(ids)
                } : nil)
            }

            if showsArchive, !archivedNotes.isEmpty {
                Section {
                    NavigationLink(value: Route.archive) {
                        HStack {
                            Label("Archiv", systemImage: "archivebox")
                            Spacer()
                            CountText(count: archivedNotes.count)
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

            // Feature I32
            if managesCategories {
                Section {
                    NavigationLink {
                        CategorySelectionView()
                    } label: {
                        Label("Kategorien auswählen", systemImage: "checklist")
                    }
                    Button {
                        showsNewCategory = true
                    } label: {
                        Label("Neue Kategorie", systemImage: "folder.badge.plus")
                    }
                }
            }
        }
    }

    private var searchResults: some View {
        // Notizen gesperrter Kategorien (Feature I25) tauchen in der Suche nicht auf.
        // Archivierte (I11) schon, und auch Text auf Fotos (F8) wird durchsucht.
        let matches = (notes + archivedNotes).filter { note in
            !coordinator.isLocked(note.categoryID) && (
                note.text.localizedStandardContains(query)
                    || (note.originalText?.localizedStandardContains(query) ?? false)
                    || note.allItems.contains { $0.text.localizedStandardContains(query) }
                    || (note.images ?? []).contains { $0.recognizedText?.localizedStandardContains(query) ?? false }
            )
        }
        .sorted { $0.createdAt > $1.createdAt }
        return List {
            ForEach(NoteSection.byDate(matches)) { section in
                NoteSectionView(section: section) { note in
                    NavigationLink {
                        NoteDetailView(note: note)
                    } label: {
                        NoteRow(note: note, showsCategory: true)
                    }
                }
            }
        }
        .overlay {
            if matches.isEmpty {
                ContentUnavailableView.search(text: query)
            }
        }
    }

    private func categoryRow(_ category: NoteCategory) -> some View {
        NavigationLink(value: Route.category(category.id)) {
            HStack {
                Label(category.name, systemImage: category.symbol)
                Spacer()
                if coordinator.isLocked(category.id) {
                    Image(systemName: "lock.fill")
                        .foregroundStyle(.secondary)
                }
                CountText(count: displayedCount(for: category.id, notes: notes))
            }
        }
        // Feature I37
        .swipeActions(edge: .leading) {
            if arrangesCategories {
                pinButton(for: category)
                    .tint(.orange)
            }
        }
        .contextMenu {
            if arrangesCategories {
                pinButton(for: category)
            }
        }
    }

    /// Feature I37
    private func pinButton(for category: NoteCategory) -> some View {
        let isPinned = store.configuration.isPinnedCategory(category.id)
        return Button(isPinned ? "Lösen" : "Oben anheften", systemImage: isPinned ? "pin.slash" : "pin") {
            withAnimation { store.configuration.setPinned(!isPinned, forCategory: category.id) }
        }
    }

    /// Ausgewählte Kategorien plus abgewählte, in denen noch Notizen liegen, in der
    /// eigenen Reihenfolge (Feature I37). „Sonstiges“ zuletzt.
    private func visibleCategories(counts: [String?: Int]) -> [NoteCategory] {
        let visible = store.configuration.allCategories.filter { store.configuration.isSelected($0.id) || counts[$0.id] != nil }
        return arrangesCategories ? store.configuration.arranged(visible) : visible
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

/// Feature I33: Angebot, „Sonstiges“ nach neuen Kategorien neu zu sortieren.
private struct ResortBanner: View {
    let count: Int
    let newNames: [String]
    let onResort: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("Sonstiges neu sortieren?", systemImage: "arrow.triangle.2.circlepath")
                    .font(.subheadline.weight(.semibold))
                Text("Neu: \(newNames.joined(separator: ", ")). \(count == 1 ? "1 Notiz" : "\(count) Notizen") aus „Sonstiges“ könnten jetzt besser passen.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Neu sortieren", action: onResort)
                        .buttonStyle(.borderedProminent)
                    Button("Nein danke", action: onDismiss)
                        .buttonStyle(.bordered)
                }
                .controlSize(.small)
            }
            .padding(.vertical, 4)
        }
    }
}

/// Feature I21: Vorschlag für eine neue Kategorie.
private struct CategorySuggestionBanner: View {
    let suggestion: CategorySuggestion
    let onAccept: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("Neue Kategorie „\(suggestion.name)“?", systemImage: "wand.and.stars")
                    .font(.subheadline.weight(.semibold))
                Text("\(suggestion.noteIndices.count) Notizen aus „Sonstiges“ passen zu: \(suggestion.hint)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                HStack {
                    Button("Anlegen", action: onAccept)
                        .buttonStyle(.borderedProminent)
                    Button("Nein danke", action: onDismiss)
                        .buttonStyle(.bordered)
                }
                .controlSize(.small)
            }
            .padding(.vertical, 4)
        }
    }
}
