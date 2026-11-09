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
        let checklists = configuration.activeCategories
            .filter { configuration.options(for: $0.id).display == .checklist }
            .map(\.id)
        guard let categoryID = WidgetSnapshot.listCategoryID(among: checklists),
              let category = configuration.category(withID: categoryID) else {
            return WidgetSnapshot(isEnabled: true, list: nil, updatedAt: .now)
        }
        // Gesperrte Kategorien (Feature I25) zeigen keine Einträge auf dem Sperrbildschirm.
        if AppFeature.categoryLock.isEnabled, configuration.options(for: categoryID).isLocked {
            return WidgetSnapshot(isEnabled: true, list: nil, updatedAt: .now)
        }

        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.categoryID == categoryID && $0.deletedAt == nil && $0.archivedAt == nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let notes = (try? context.fetch(descriptor)) ?? []
        let open = notes.flatMap(\.sortedItems).filter { !$0.isDone }.map(\.text)
        let list = WidgetSnapshot.list(
            categoryID: categoryID,
            title: category.name,
            symbol: category.symbol,
            openItems: open,
            mergesDuplicates: AppFeature.mergeDuplicates.isEnabled
        )
        return WidgetSnapshot(isEnabled: true, list: list, updatedAt: .now)
    }
}
