import Observation
import SortedNotesCore
import SwiftData
import UIKit

/// Speichert neue Notizen, sortiert unsortierte ein und bereitet sie danach je
/// nach Kategorie auf (kürzen, in Listeneinträge zerlegen).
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
    @ObservationIgnored private let processor: NoteProcessor
    @ObservationIgnored private let categories: CategoryStore
    @ObservationIgnored private let status: @MainActor () -> String?
    @ObservationIgnored private var currentTask: Task<Void, Never>?

    init(
        context: ModelContext,
        sorter: NoteSorter,
        processor: NoteProcessor,
        categories: CategoryStore,
        status: @escaping @MainActor () -> String?
    ) {
        self.context = context
        self.sorter = sorter
        self.processor = processor
        self.categories = categories
        self.status = status
    }

    /// Hinweis, warum gerade nicht sortiert werden kann.
    var unavailableMessage: String? {
        status()
    }

    /// Speichert den Text als neue Notiz, mit `categoryID` direkt in dieser Kategorie.
    /// Gibt `false` zurück, wenn der Text leer ist.
    @discardableResult
    func addNote(_ text: String, categoryID: String? = nil) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }

        let note = Note(text: trimmed, categoryID: categoryID)
        if let categoryID {
            note.isManuallyAssigned = true
            categories.configuration.recordExample(text: trimmed, categoryID: categoryID)
            if let category = categories.configuration.category(withID: categoryID) {
                lastResult = SortResult(category: category)
            }
        }
        context.insert(note)
        try? context.save()
        return true
    }

    /// Verschiebt eine Notiz von Hand. Das merkt sich die App als Beispiel fürs Sortieren.
    func move(_ note: Note, to categoryID: String) {
        guard note.categoryID != categoryID else { return }
        note.categoryID = categoryID
        note.sortedAt = .now
        note.isManuallyAssigned = true
        note.needsProcessing = true
        categories.configuration.recordExample(text: note.originalText ?? note.text, categoryID: categoryID)
        try? context.save()
        sortPending()
    }

    /// Startet Sortieren und Aufbereiten, falls es nicht schon läuft.
    func sortPending() {
        guard currentTask == nil else { return }
        currentTask = Task {
            await runPipeline()
            currentTask = nil
        }
    }

    /// Wie `sortPending()`, bittet iOS aber um etwas Rechenzeit nach dem Schließen.
    /// Reicht die Zeit nicht, wird der Rest beim nächsten Öffnen erledigt.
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

    // MARK: Ablauf

    private func runPipeline() async {
        let pending = pendingNotes()
        guard !pending.isEmpty || !unprocessedNotes().isEmpty else { return }

        isSorting = true
        defer { isSorting = false }

        guard await classify(pending) else { return }
        await process(unprocessedNotes())
    }

    private func pendingNotes() -> [Note] {
        guard AppFeature.automaticSorting.isEnabled else { return [] }
        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.categoryID == nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    private func unprocessedNotes() -> [Note] {
        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.needsProcessing && $0.categoryID != nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Gibt `false` zurück, wenn das Modell gerade nicht verfügbar ist.
    private func classify(_ notes: [Note]) async -> Bool {
        let configuration = categories.configuration
        let candidates = configuration.activeCategories
        let examples = configuration.examples(for: candidates)

        for note in notes {
            guard !Task.isCancelled else { return false }
            guard let categoryID = await sorter.categoryID(for: note.text, among: candidates, examples: examples) else {
                return false
            }
            // Notiz könnte während des Sortierens gelöscht oder von Hand zugeordnet worden sein.
            guard isAlive(note), note.categoryID == nil else { continue }

            note.categoryID = categoryID
            note.sortedAt = .now
            try? context.save()
            if let category = configuration.category(withID: categoryID) {
                lastResult = SortResult(category: category)
            }
        }
        return true
    }

    private func process(_ notes: [Note]) async {
        for note in notes {
            guard !Task.isCancelled else { return }
            guard let categoryID = note.categoryID,
                  let category = categories.configuration.category(withID: categoryID) else {
                note.needsProcessing = false
                continue
            }

            let options = categories.configuration.options(for: categoryID)
            let source = note.originalText ?? note.text
            guard let result = await processor.process(source, in: category, options: options) else { return }
            guard isAlive(note), note.categoryID == categoryID else { continue }
            apply(result, to: note, source: source)
        }
    }

    private func apply(_ result: ProcessedNote, to note: Note, source: String) {
        for item in note.items {
            context.delete(item)
        }
        for (position, text) in result.items.enumerated() {
            let item = ListItem(text: text, position: position)
            context.insert(item)
            item.note = note
        }
        note.text = result.text
        note.originalText = result.text == source ? nil : source
        note.needsProcessing = false
        note.updatedAt = .now
        try? context.save()
    }

    private func isAlive(_ note: Note) -> Bool {
        note.modelContext != nil && !note.isDeleted
    }
}
