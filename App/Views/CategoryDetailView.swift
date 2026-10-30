import SortedNotesCore
import SwiftData
import SwiftUI

/// Notizen einer Kategorie, bei `categoryID == nil` die noch unsortierten.
struct CategoryDetailView: View {
    let categoryID: String?
    @Environment(\.modelContext) private var context
    @Query private var notes: [Note]

    init(categoryID: String?) {
        self.categoryID = categoryID
        _notes = Query(
            filter: #Predicate<Note> { $0.categoryID == categoryID },
            sort: \Note.createdAt,
            order: .reverse
        )
    }

    private var category: NoteCategory? {
        categoryID.flatMap(CategoryCatalog.category(withID:))
    }

    var body: some View {
        List {
            ForEach(notes) { note in
                NavigationLink {
                    NoteDetailView(note: note)
                } label: {
                    NoteRow(note: note)
                }
                .contextMenu {
                    MoveMenu(note: note)
                    Button("Löschen", systemImage: "trash", role: .destructive) {
                        context.delete(note)
                    }
                }
            }
            .onDelete { offsets in
                for index in offsets {
                    context.delete(notes[index])
                }
            }
        }
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView(
                    "Noch keine Notizen",
                    systemImage: category?.symbol ?? "tray",
                    description: Text("Neue Notizen landen hier automatisch.")
                )
            }
        }
        .navigationTitle(category?.name ?? "Noch nicht sortiert")
    }
}

private struct NoteRow: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(note.text)
                .lineLimit(3)
            Text(note.createdAt, format: .relative(presentation: .named))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

/// Menüeinträge zum Verschieben einer Notiz in eine andere Kategorie.
struct MoveMenu: View {
    let note: Note
    @AppStorage(SettingsKey.selectedCategories) private var selection = CategorySelection.default

    var body: some View {
        Menu("Verschieben nach", systemImage: "folder") {
            ForEach(selection.categories) { category in
                Button(category.name, systemImage: category.symbol) {
                    note.categoryID = category.id
                    note.sortedAt = .now
                    note.isManuallyAssigned = true
                }
                .disabled(category.id == note.categoryID)
            }
        }
    }
}

struct NoteDetailView: View {
    @Bindable var note: Note
    @AppStorage(SettingsKey.paperStyle) private var paperStyle = PaperStyle.lined

    var body: some View {
        EditorView(text: $note.text, paperStyle: paperStyle, focusOnAppear: false)
            .navigationTitle(note.createdAt.formatted(date: .abbreviated, time: .shortened))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    MoveMenu(note: note)
                }
            }
            .onChange(of: note.text) {
                note.updatedAt = .now
            }
    }
}
