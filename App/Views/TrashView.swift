import SwiftData
import SwiftUI

/// Gelöschte Notizen der letzten 30 Tage, zum Wiederherstellen oder endgültigen Löschen.
struct TrashView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @Query(filter: #Predicate<Note> { $0.deletedAt != nil }, sort: \Note.deletedAt, order: .reverse)
    private var notes: [Note]
    @State private var confirmsEmptying = false

    var body: some View {
        List {
            ForEach(NoteSection.byDate(notes) { $0.deletedAt ?? $0.createdAt }) { section in
                NoteSectionView(section: section) { note in
                    NoteRow(note: note, showsCategory: true)
                        .swipeActions(edge: .leading) {
                            Button("Wiederherstellen", systemImage: "arrow.uturn.backward") {
                                coordinator.restore(note)
                            }
                            .tint(.accentColor)
                        }
                        .swipeActions(edge: .trailing) {
                            Button("Endgültig löschen", systemImage: "trash", role: .destructive) {
                                coordinator.deletePermanently([note])
                            }
                        }
                        .contextMenu {
                            Button("Wiederherstellen", systemImage: "arrow.uturn.backward") {
                                coordinator.restore(note)
                            }
                            Button("Endgültig löschen", systemImage: "trash", role: .destructive) {
                                coordinator.deletePermanently([note])
                            }
                        }
                }
            }
            if !notes.isEmpty {
                Section {} footer: {
                    Text("Nach rechts wischen stellt eine Notiz wieder her. Notizen werden nach 30 Tagen endgültig gelöscht.")
                }
            }
        }
        .noteListToolbar(count: notes.count)
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView("Papierkorb ist leer", systemImage: "trash")
            }
        }
        .navigationTitle("Papierkorb")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Leeren") {
                    confirmsEmptying = true
                }
                .disabled(notes.isEmpty)
            }
        }
        .confirmationDialog("Papierkorb leeren?", isPresented: $confirmsEmptying, titleVisibility: .visible) {
            Button("Alle endgültig löschen", role: .destructive) {
                coordinator.deletePermanently(notes)
            }
        } message: {
            Text("Das kann nicht rückgängig gemacht werden.")
        }
    }
}
