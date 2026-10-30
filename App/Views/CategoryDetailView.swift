import SortedNotesCore
import SwiftData
import SwiftUI

/// Notizen einer Kategorie, als Ankreuzliste oder einzeln. Bei `categoryID == nil`
/// die noch unsortierten.
struct CategoryDetailView: View {
    let categoryID: String?
    @Environment(CategoryStore.self) private var store

    var body: some View {
        let category = categoryID.flatMap(store.configuration.category(withID:))

        Group {
            if let categoryID, store.configuration.options(for: categoryID).display == .checklist {
                ChecklistView(categoryID: categoryID, symbol: category?.symbol ?? "checklist")
            } else {
                NotesListView(categoryID: categoryID, symbol: category?.symbol ?? "tray")
            }
        }
        .navigationTitle(category?.name ?? (categoryID == nil ? "Noch nicht sortiert" : "Kategorie"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let categoryID, category != nil {
                    NavigationLink {
                        CategoryOptionsView(categoryID: categoryID)
                    } label: {
                        Label("Kategorie-Einstellungen", systemImage: "slider.horizontal.3")
                    }
                }
            }
        }
    }
}

private struct NotesListView: View {
    let categoryID: String?
    let symbol: String
    @Environment(SortingCoordinator.self) private var coordinator
    @Query private var notes: [Note]

    init(categoryID: String?, symbol: String) {
        self.categoryID = categoryID
        self.symbol = symbol
        _notes = Query(
            filter: #Predicate<Note> { $0.categoryID == categoryID && $0.deletedAt == nil },
            sort: \Note.createdAt,
            order: .reverse
        )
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
                        coordinator.delete(note)
                    }
                }
            }
            .onDelete { offsets in
                for note in offsets.map({ notes[$0] }) {
                    coordinator.delete(note)
                }
            }
        }
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView(
                    "Noch keine Notizen",
                    systemImage: symbol,
                    description: Text("Neue Notizen landen hier automatisch.")
                )
            }
        }
    }
}

struct NoteRow: View {
    let note: Note
    var showsCategory = false
    @Environment(CategoryStore.self) private var store

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(note.text)
                .lineLimit(3)
            HStack(spacing: 6) {
                if showsCategory {
                    let category = note.categoryID.flatMap(store.configuration.category(withID:))
                    Label(category?.name ?? "Noch nicht sortiert", systemImage: category?.symbol ?? "hourglass")
                    Text("·")
                }
                Text(note.createdAt, format: .relative(presentation: .named))
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

/// Menüeinträge zum Verschieben einer Notiz in eine andere Kategorie.
struct MoveMenu: View {
    let note: Note
    @Environment(CategoryStore.self) private var store
    @Environment(SortingCoordinator.self) private var coordinator

    var body: some View {
        Menu("Verschieben nach", systemImage: "folder") {
            ForEach(store.configuration.activeCategories) { category in
                Button(category.name, systemImage: category.symbol) {
                    coordinator.move(note, to: category.id)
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
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if let original = note.originalText {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Original")
                            .font(.caption.weight(.semibold))
                        Text(original)
                            .font(.footnote)
                    }
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(.bar)
                }
            }
            .navigationTitle(note.createdAt.formatted(date: .abbreviated, time: .shortened))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Mehr", systemImage: "ellipsis.circle") {
                        MoveMenu(note: note)
                        if let original = note.originalText {
                            Button("Original wiederherstellen", systemImage: "arrow.uturn.backward") {
                                note.text = original
                                note.originalText = nil
                            }
                        }
                    }
                }
            }
            .onChange(of: note.text) {
                note.updatedAt = .now
            }
    }
}
