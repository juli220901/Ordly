import SortedNotesCore
import SwiftData
import SwiftUI

/// Alle Einträge einer Kategorie als gemeinsame Liste zum Abhaken.
struct ChecklistView: View {
    let categoryID: String
    let symbol: String
    @Environment(\.modelContext) private var context
    @Query private var notes: [Note]

    init(categoryID: String, symbol: String) {
        self.categoryID = categoryID
        self.symbol = symbol
        _notes = Query(
            filter: #Predicate<Note> { $0.categoryID == categoryID && $0.deletedAt == nil },
            sort: \Note.createdAt
        )
    }

    var body: some View {
        let items = notes.flatMap(\.sortedItems)
        let open = items.filter { !$0.isDone }
        let done = items.filter(\.isDone)
        let processing = notes.filter { $0.items.isEmpty && $0.needsProcessing }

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

            Section {
                ForEach(open) { item in
                    ChecklistRow(item: item)
                }
                .onDelete { offsets in
                    delete(offsets.map { open[$0] })
                }
            }

            if !done.isEmpty {
                Section {
                    ForEach(done) { item in
                        ChecklistRow(item: item)
                    }
                    .onDelete { offsets in
                        delete(offsets.map { done[$0] })
                    }
                } header: {
                    HStack {
                        Text("Erledigt")
                        Spacer()
                        Button("Alle löschen") {
                            withAnimation { delete(done) }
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
        .task(id: notes.count) {
            createMissingItems()
        }
    }

    /// Notizen, die vor dem Umstellen auf Ankreuzliste entstanden sind, werden ohne
    /// Sprachmodell in Einträge zerlegt.
    private func createMissingItems() {
        var changed = false
        for note in notes where note.items.isEmpty && !note.needsProcessing {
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
            let affected = note.items.filter { ids.contains($0.persistentModelID) }
            guard !affected.isEmpty else { continue }
            if affected.count == note.items.count {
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
    @Bindable var item: ListItem

    var body: some View {
        Button {
            withAnimation {
                item.isDone.toggle()
            }
        } label: {
            HStack(spacing: 12) {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(item.isDone ? Color.accentColor : Color.secondary)
                Text(item.text)
                    .strikethrough(item.isDone)
                    .foregroundStyle(item.isDone ? .secondary : .primary)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: item.isDone)
        .contextMenu {
            if let note = item.note {
                Section("Aus der Notiz") {
                    Text(note.originalText ?? note.text)
                }
                MoveMenu(note: note)
            }
        }
    }
}
