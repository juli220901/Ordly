import Observation
import SortedNotesCore
import SwiftData
import UIKit

/// Speichert neue Notizen und sortiert alle unsortierten nacheinander ein.
@MainActor
@Observable
final class SortingCoordinator {
    struct SortResult: Equatable {
        let id = UUID()
        let category: NoteCategory
    }

    private(set) var isSorting = false
    /// Zuletzt einsortierte Notiz, für die kurze Rückmeldung im Editor.
    private(set) var lastResult: SortResult?

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let sorter: NoteSorter
    @ObservationIgnored private let status: @MainActor () -> String?
    @ObservationIgnored private var currentTask: Task<Void, Never>?

    init(context: ModelContext, sorter: NoteSorter, status: @escaping @MainActor () -> String?) {
        self.context = context
        self.sorter = sorter
        self.status = status
    }

    /// Hinweis, warum gerade nicht sortiert werden kann.
    var unavailableMessage: String? {
        status()
    }

    /// Speichert den Text als unsortierte Notiz. Gibt `false` zurück, wenn er leer ist.
    @discardableResult
    func addNote(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        context.insert(Note(text: trimmed))
        try? context.save()
        return true
    }

    /// Startet das Sortieren, falls es nicht schon läuft.
    func sortPending() {
        guard currentTask == nil else { return }
        currentTask = Task {
            await sortAllPending()
            currentTask = nil
        }
    }

    /// Wie `sortPending()`, bittet iOS aber um etwas Rechenzeit nach dem Schließen.
    /// Reicht die Zeit nicht, bleiben die Notizen unsortiert und werden beim
    /// nächsten Öffnen einsortiert.
    func sortPendingInBackground() {
        let application = UIApplication.shared
        var identifier = UIBackgroundTaskIdentifier.invalid
        let finish = {
            guard identifier != .invalid else { return }
            application.endBackgroundTask(identifier)
            identifier = .invalid
        }
        identifier = application.beginBackgroundTask(withName: "Notizen sortieren") { [weak self] in
            self?.currentTask?.cancel()
            finish()
        }

        sortPending()
        let task = currentTask
        Task {
            await task?.value
            finish()
        }
    }

    private func sortAllPending() async {
        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.categoryID == nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        guard let pending = try? context.fetch(descriptor), !pending.isEmpty else { return }

        isSorting = true
        defer { isSorting = false }
        let categories = CategorySelection.stored.categories

        for note in pending {
            guard !Task.isCancelled else { return }
            // `nil`: Modell gerade nicht verfügbar, die übrigen Notizen später versuchen.
            guard let categoryID = await sorter.categoryID(for: note.text, among: categories) else { return }
            // Notiz könnte während des Sortierens gelöscht oder verschoben worden sein.
            guard note.modelContext != nil, !note.isDeleted, note.categoryID == nil else { continue }

            note.categoryID = categoryID
            note.sortedAt = .now
            try? context.save()
            if let category = CategoryCatalog.category(withID: categoryID) {
                lastResult = SortResult(category: category)
            }
        }
    }
}
