import Foundation
import SortedNotesCore
import SwiftData
import WidgetKit

// Feature I6: schreibt die Daten für die Widgets in die gemeinsame App Group.
// Das Widget öffnet nie die Datenbank selbst, es liest nur diese kleine Datei.

@MainActor
enum WidgetSync {
    private static var lastWritten: WidgetSnapshot?

    static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: WidgetSnapshot.appGroupID)?
            .appendingPathComponent(WidgetSnapshot.fileName)
    }

    /// Aktualisiert die Widgets, wenn sich etwas geändert hat.
    static func update(context: ModelContext, configuration: CategoryConfiguration) {
        guard DemoScene.current == nil, let fileURL else { return }
        let snapshot = makeSnapshot(context: context, configuration: configuration)
        // `updatedAt` zählt nicht als Änderung.
        if var previous = lastWritten {
            previous.updatedAt = snapshot.updatedAt
            if previous == snapshot { return }
        }
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
        lastWritten = snapshot
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func makeSnapshot(context: ModelContext, configuration: CategoryConfiguration) -> WidgetSnapshot {
        guard AppFeature.widgets.isEnabled else {
            return WidgetSnapshot(isEnabled: false, list: nil, updatedAt: .now)
        }
        // Gesperrte Kategorien (Feature I25) zeigen keine Einträge auf dem Sperrbildschirm
        // und tauchen auch in der Auswahl des Widgets nicht auf.
        let locks = AppFeature.categoryLock.isEnabled
        let categories = configuration.arranged(configuration.activeCategories)
            .filter { !(locks && configuration.options(for: $0.id).isLocked) }

        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.deletedAt == nil && $0.archivedAt == nil && $0.categoryID != nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let notesByCategory = Dictionary(grouping: (try? context.fetch(descriptor)) ?? [], by: { $0.categoryID ?? "" })
        let mergesDuplicates = AppFeature.mergeDuplicates.isEnabled

        let lists = categories.map { category in
            let notes = notesByCategory[category.id] ?? []
            if configuration.options(for: category.id).display == .checklist {
                let open = notes.flatMap(\.sortedItems).filter { !$0.isDone }.map(\.text)
                return WidgetSnapshot.list(
                    categoryID: category.id, title: category.name, symbol: category.symbol,
                    openItems: open, mergesDuplicates: mergesDuplicates
                )
            }
            // Neueste zuerst, wie in der Liste der Kategorie.
            let titles = notes.reversed().map { note in
                let title = NoteListLayout.titleAndPreview(of: note.displayText).title
                return title.isEmpty ? "Neue Notiz" : title
            }
            return WidgetSnapshot.notesList(categoryID: category.id, title: category.name, symbol: category.symbol, noteTitles: titles)
        }

        // Ohne gewählte Kategorie wie bisher: die Einkaufsliste, sonst die erste Ankreuzliste.
        let checklists = lists.filter(\.isChecklist).map(\.categoryID)
        let defaultList = WidgetSnapshot.listCategoryID(among: checklists).flatMap { id in lists.first { $0.categoryID == id } }
        return WidgetSnapshot(isEnabled: true, list: defaultList, lists: lists, updatedAt: .now)
    }
}
