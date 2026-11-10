import SortedNotesCore
import SwiftData
import SwiftUI

/// Alle Einträge einer Kategorie als gemeinsame Liste zum Abhaken. Gleiche Einträge
/// werden zusammengefasst (Feature I19) und auf Wunsch nach Abteilungen gruppiert (I20).
struct ChecklistView: View {
    let categoryID: String
    let symbol: String
    @Environment(\.modelContext) private var context
    @Environment(CategoryStore.self) private var store
    @AppStorage(AppFeature.mergeDuplicates.settingsKey)
    private var mergesDuplicates = AppFeature.mergeDuplicates.isEnabledByDefault
    @AppStorage(AppFeature.aisleGrouping.settingsKey)
    private var allowsAisles = AppFeature.aisleGrouping.isEnabledByDefault
    @AppStorage(AppFeature.remindersApp.settingsKey)
    private var allowsReminders = AppFeature.remindersApp.isEnabledByDefault
    @State private var calendarDraft: CalendarDraft?
    @State private var remindersExport: RemindersExport?
    @Query private var notes: [Note]

    init(categoryID: String, symbol: String) {
        self.categoryID = categoryID
        self.symbol = symbol
        _notes = Query(
            filter: Note.visible(inCategory: categoryID),
            sort: \Note.createdAt
        )
    }

    /// Eine Zeile der Liste: ein Eintrag oder mehrere gleiche.
    struct Entry: Identifiable {
        let items: [ListItem]
        let label: String
        var id: PersistentIdentifier { items[0].persistentModelID }
        var aisle: Aisle { items.first?.section.flatMap(Aisle.init(rawValue:)) ?? .other }
    }

    /// Offene Zeilen der Liste, so gezählt, wie sie angezeigt werden: gleiche Einträge
    /// zusammengefasst (I19), dazu Notizen, deren Einträge noch entstehen. Für die
    /// Zahl in der Kategorien-Übersicht und unten in der Liste.
    static func openCount(of notes: [Note], mergesDuplicates: Bool) -> Int {
        let open = notes.flatMap(\.sortedItems).filter { !$0.isDone }.map(\.text)
        let rows = mergesDuplicates ? ChecklistGrouping.groups(of: open).count : open.count
        let waiting = notes.filter { $0.allItems.isEmpty && !$0.text.isEmpty }.count
        return rows + waiting
    }

    private func entries(for items: [ListItem]) -> [Entry] {
        guard mergesDuplicates else {
            return items.map { Entry(items: [$0], label: $0.text) }
        }
        return ChecklistGrouping.groups(of: items.map(\.text)).map { indices in
            let group = indices.map { items[$0] }
            return Entry(items: group, label: ChecklistGrouping.label(for: group[0].text, count: group.count))
        }
    }

    var body: some View {
        let items = notes.flatMap(\.sortedItems)
        let open = entries(for: items.filter { !$0.isDone })
        let done = entries(for: items.filter(\.isDone))
        let processing = notes.filter { $0.allItems.isEmpty && $0.needsProcessing && !$0.text.isEmpty }
        // Feature F8: Notizen mit Fotos, die Fotos tauchen in der Liste selbst nicht auf.
        let photoNotes = notes.filter { !($0.images ?? []).isEmpty }
        let groupsByAisle = allowsAisles && store.configuration.options(for: categoryID).groupsByAisle

        List {
            if !processing.isEmpty {
                Section {
                    ForEach(processing) { note in
                        HStack(spacing: 12) {
                            ProgressView()
                            Text(note.text)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                    }
                }
            }

            if groupsByAisle {
                ForEach(Aisle.allCases, id: \.self) { aisle in
                    let section = open.filter { $0.aisle == aisle }
                    if !section.isEmpty {
                        Section(aisle.title) {
                            rows(section)
                        }
                    }
                }
            } else {
                Section {
                    rows(open)
                }
            }

            if !photoNotes.isEmpty {
                Section("Fotos") {
                    ForEach(photoNotes.reversed()) { note in
                        NavigationLink {
                            NoteDetailView(note: note)
                        } label: {
                            NoteRow(note: note)
                        }
                    }
                }
            }

            if !done.isEmpty {
                Section {
                    rows(done)
                } header: {
                    HStack {
                        Text("Erledigt")
                        Spacer()
                        Button("Alle löschen") {
                            withAnimation { delete(done.flatMap(\.items)) }
                        }
                        .font(.footnote)
                        .textCase(nil)
                    }
                }
            }
        }
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView(
                    "Liste ist leer",
                    systemImage: symbol,
                    description: Text("Neue Notizen erscheinen hier als Einträge zum Abhaken.")
                )
            }
        }
        .toolbar {
            // Feature I3: offene Einträge an die Erinnerungen-App.
            if allowsReminders, !open.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("An Erinnerungen übergeben", systemImage: "list.bullet.rectangle") {
                        remindersExport = .items(open.flatMap(\.items))
                    }
                }
            }
        }
        .noteListToolbar(status: { () -> String? in
            let count = Self.openCount(of: notes, mergesDuplicates: mergesDuplicates)
            return count > 0 ? "\(count) offen" : nil
        }())
        .task(id: notes.count) {
            createMissingItems()
        }
        .calendarEventSheet($calendarDraft)
        .remindersExportSheet($remindersExport)
    }

    private func rows(_ entries: [Entry]) -> some View {
        ForEach(entries) { entry in
            ChecklistRow(entry: entry) {
                calendarDraft = $0
            } onExport: {
                remindersExport = $0
            }
        }
        .onDelete { offsets in
            delete(offsets.flatMap { entries[$0].items })
        }
    }

    /// Notizen, die vor dem Umstellen auf Ankreuzliste entstanden sind, werden ohne
    /// Sprachmodell in Einträge zerlegt.
    private func createMissingItems() {
        var changed = false
        for note in notes where note.allItems.isEmpty && !note.needsProcessing && !note.text.isEmpty {
            let entries = NoteItemSplitter.items(from: note.originalText ?? note.text)
            for (position, text) in (entries.isEmpty ? [note.text] : entries).enumerated() {
                let item = ListItem(text: text, position: position)
                context.insert(item)
                item.note = note
            }
            changed = true
        }
        if changed {
            try? context.save()
        }
    }

    /// Löscht Einträge. Notizen ohne verbleibende Einträge werden mitgelöscht.
    private func delete(_ itemsToDelete: [ListItem]) {
        let ids = Set(itemsToDelete.map(\.persistentModelID))
        for note in notes {
            let affected = note.allItems.filter { ids.contains($0.persistentModelID) }
            guard !affected.isEmpty else { continue }
            if affected.count == note.allItems.count {
                context.delete(note)
            } else {
                for item in affected {
                    context.delete(item)
                }
            }
        }
        try? context.save()
    }
}

private struct ChecklistRow: View {
    let entry: ChecklistView.Entry
    /// Feature F7
    let onAddToCalendar: (CalendarDraft) -> Void
    /// Feature I3
    let onExport: (RemindersExport) -> Void
    @Environment(CategoryStore.self) private var store
    @Environment(SortingCoordinator.self) private var coordinator
    @AppStorage(AppFeature.remindersApp.settingsKey)
    private var allowsReminders = AppFeature.remindersApp.isEnabledByDefault
    @AppStorage(AppFeature.archive.settingsKey) private var allowsArchive = AppFeature.archive.isEnabledByDefault

    private var isDone: Bool {
        entry.items.allSatisfy(\.isDone)
    }

    var body: some View {
        Button {
            let newValue = !isDone
            withAnimation {
                for item in entry.items {
                    item.isDone = newValue
                }
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(isDone ? Color.accentColor : Color.secondary)
                VStack(alignment: .leading, spacing: 2) {
                    Text(entry.label)
                        .strikethrough(isDone)
                        .foregroundStyle(isDone ? .secondary : .primary)
                    if !isDone, let deadline = entry.items.compactMap({ $0.note?.deadline(using: store.configuration) }).min() {
                        DeadlineBadge(deadline: deadline)
                            .font(.caption)
                    }
                }
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isDone)
        .contextMenu {
            if let note = entry.items.first?.note {
                Section("Aus der Notiz") {
                    Text(note.originalText ?? note.text)
                }
                ReminderMenu(note: note)
                CalendarMenuButton(note: note, onSelect: onAddToCalendar)
                if allowsReminders, !isDone {
                    Button("An Erinnerungen übergeben", systemImage: "list.bullet.rectangle") {
                        onExport(.items(entry.items))
                    }
                }
                MoveMenu(note: note)
                if allowsArchive {
                    Button("Notiz archivieren", systemImage: "archivebox") {
                        coordinator.archive(note)
                    }
                }
            }
        }
    }
}
