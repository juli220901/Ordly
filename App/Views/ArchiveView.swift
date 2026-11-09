import SwiftData
import SwiftUI

/// Feature I11: archivierte Notizen, neueste zuerst. Sie bleiben, bis man sie löscht.
struct ArchiveView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @Query(
        filter: #Predicate<Note> { $0.archivedAt != nil && $0.deletedAt == nil },
        sort: \Note.archivedAt,
        order: .reverse
    )
    private var notes: [Note]

    var body: some View {
        List {
            Section {
                ForEach(notes) { note in
                    NavigationLink {
                        NoteDetailView(note: note)
                    } label: {
                        NoteRow(note: note, showsCategory: true)
                    }
                    .swipeActions(edge: .leading) {
                        Button("Zurückholen", systemImage: "arrow.uturn.backward") {
                            withAnimation { coordinator.unarchive(note) }
                        }
                        .tint(.accentColor)
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Löschen", systemImage: "trash", role: .destructive) {
                            withAnimation { coordinator.delete(note) }
                        }
                    }
                    .contextMenu {
                        Button("Zurückholen", systemImage: "arrow.uturn.backward") {
                            coordinator.unarchive(note)
                        }
                        Button("Löschen", systemImage: "trash", role: .destructive) {
                            coordinator.delete(note)
                        }
                    }
                }
            } footer: {
                if !notes.isEmpty {
                    Text("Nach rechts wischen holt eine Notiz in ihre Kategorie zurück.")
                }
            }
        }
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView(
                    "Archiv ist leer",
                    systemImage: "archivebox",
                    description: Text("Archivierte Notizen verschwinden aus ihrer Kategorie und landen hier.")
                )
            }
        }
        .navigationTitle("Archiv")
    }
}
