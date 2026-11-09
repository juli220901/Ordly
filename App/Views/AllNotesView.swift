import SortedNotesCore
import SwiftData
import SwiftUI

/// Feature I29: alle Notizen aus allen Kategorien, die neuesten zuerst. Notizen
/// gesperrter Kategorien (Feature I25) fehlen, archivierte (I11) auch.
struct AllNotesView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @AppStorage(AppFeature.archive.settingsKey) private var allowsArchive = AppFeature.archive.isEnabledByDefault
    @Query(
        filter: #Predicate<Note> { $0.deletedAt == nil && $0.archivedAt == nil },
        sort: \Note.createdAt,
        order: .reverse
    )
    private var notes: [Note]

    var body: some View {
        let visible = notes.filter { !coordinator.isLocked($0.categoryID) }

        List {
            ForEach(NoteSection.byDate(visible)) { section in
                NoteSectionView(section: section) { note in
                NavigationLink {
                    NoteDetailView(note: note)
                } label: {
                    NoteRow(note: note, showsCategory: true)
                }
                .swipeActions(edge: .trailing) {
                    Button("Löschen", systemImage: "trash", role: .destructive) {
                        withAnimation { coordinator.delete(note) }
                    }
                    if allowsArchive {
                        Button("Archivieren", systemImage: "archivebox") {
                            withAnimation { coordinator.archive(note) }
                        }
                        .tint(.indigo)
                    }
                }
                .contextMenu {
                    MoveMenu(note: note)
                    if allowsArchive {
                        Button("Archivieren", systemImage: "archivebox") {
                            coordinator.archive(note)
                        }
                    }
                    Button("Löschen", systemImage: "trash", role: .destructive) {
                        coordinator.delete(note)
                    }
                }
                }
            }
        }
        .noteListToolbar(count: visible.count)
        .overlay {
            if visible.isEmpty {
                ContentUnavailableView("Noch keine Notizen", systemImage: "tray.full")
            }
        }
        .navigationTitle("Alle Notizen")
    }
}
