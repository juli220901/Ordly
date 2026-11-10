import LocalAuthentication
import Observation
import SortedNotesCore
import SwiftData
import UIKit
import UserNotifications

/// Speichert neue Notizen, sortiert unsortierte ein (und teilt sie bei mehreren
/// Themen auf) und bereitet sie danach je nach Kategorie auf. Verwaltet außerdem
/// Papierkorb, Kategorie-Vorschläge, gesperrte Kategorien und Wiedervorlagen.
@MainActor
@Observable
final class SortingCoordinator {
    struct SortResult: Equatable {
        let id = UUID()
        /// Mehrere Kategorien, wenn die Notiz aufgeteilt wurde.
        let categories: [NoteCategory]
        /// Feature I17: die betroffenen Notizen, um sie schnell umzusortieren.
        let noteIDs: [PersistentIdentifier]
        /// Feature F5: zweite mögliche Kategorie, wenn sich das Modell nicht sicher war.
        var alternative: NoteCategory? = nil
        /// Feature F7: Termin, der automatisch eingetragen wurde.
        var addedAppointment: AppointmentSuggestion? = nil
    }

    /// Feature I21: Vorschlag für eine neue Kategorie samt passender Notizen.
    struct PendingSuggestion: Equatable {
        let suggestion: CategorySuggestion
        let noteIDs: [PersistentIdentifier]
    }

    static let trashRetention: TimeInterval = 30 * 24 * 60 * 60

    private(set) var isSorting = false

    /// Fortschritt, solange mehrere Notizen einsortiert oder aufbereitet werden (z. B. nach einem Import).
    struct Progress: Equatable {
        enum Phase {
            /// Kategorie wählen
            case sorting
            /// Kürzen, Ankreuzliste usw.
            case processing
        }

        let phase: Phase
        var done: Int
        let total: Int

        var fraction: Double { total > 0 ? Double(done) / Double(total) : 0 }
    }

    /// `nil` bei nur einer Notiz, dann reicht die kurze Rückmeldung.
    private(set) var progress: Progress?
    /// Zuletzt einsortierte Notiz, für die kurze Rückmeldung im Editor.
    private(set) var lastResult: SortResult?
    private(set) var categorySuggestion: PendingSuggestion?
    /// Feature I25: in dieser Sitzung entsperrte Kategorien.
    private(set) var unlockedCategoryIDs: Set<String> = []
    /// Feature I22: Wiedervorlage, die nach dem Antippen einer Mitteilung geöffnet werden soll.
    var reminderToOpen: String?

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let sorter: NoteSorter
    @ObservationIgnored private let splitter: any NoteSplitter
    @ObservationIgnored private let processor: NoteProcessor
    @ObservationIgnored private let suggester: any CategorySuggester
    @ObservationIgnored private let categories: CategoryStore
    @ObservationIgnored private let log: ProcessingLogStore
    @ObservationIgnored private let status: @MainActor () -> String?
    @ObservationIgnored private var currentTask: Task<Void, Never>?
    @ObservationIgnored private var isSuggesting = false

    init(
        context: ModelContext,
        sorter: NoteSorter,
        splitter: any NoteSplitter,
        processor: NoteProcessor,
        suggester: any CategorySuggester,
        categories: CategoryStore,
        log: ProcessingLogStore,
        status: @escaping @MainActor () -> String?
    ) {
        self.context = context
        self.sorter = sorter
        self.splitter = splitter
        self.processor = processor
        self.suggester = suggester
        self.categories = categories
        self.log = log
        self.status = status
    }

    /// Hinweis, warum gerade nicht sortiert werden kann.
    var unavailableMessage: String? {
        status()
    }

    /// Speichert den Text als neue Notiz, mit `categoryID` direkt in dieser Kategorie.
    /// `images` sind JPEG-Daten (Feature F8). Gibt `false` zurück, wenn Text und Fotos leer sind.
    @discardableResult
    func addNote(_ text: String, images: [Data] = [], categoryID: String? = nil) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty || !images.isEmpty else { return false }

        let note = Note(text: trimmed, categoryID: categoryID)
        if categoryID != nil {
            note.isManuallyAssigned = true
        }
        context.insert(note)
        for (position, data) in images.enumerated() {
            let image = NoteImage(data: data, position: position)
            context.insert(image)
            image.note = note
        }
        try? context.save()

        if let categoryID {
            if !trimmed.isEmpty {
                categories.configuration.recordExample(text: trimmed, categoryID: categoryID)
            }
            if let category = categories.configuration.category(withID: categoryID) {
                let ids = [note.persistentModelID]
                lastResult = SortResult(categories: [category], noteIDs: ids, addedAppointment: addAppointmentAutomatically(for: ids))
            }
        }
        return true
    }

    /// Feature I31: Ergebnis eines Imports aus Apple Notizen.
    enum ImportOutcome {
        case imported
        /// Die Notiz gab es schon, sie war aber zerlegt oder unvollständig und wurde wiederhergestellt.
        case repaired
        case duplicate
        case empty
    }

    /// Feature I31: legt eine Notiz aus Apple Notizen an. Passt der Ordner zu einer
    /// Kategorie, landet sie dort, sonst sortiert das Modell sie beim nächsten Öffnen.
    /// Bereits importierte Notizen werden übersprungen.
    func importNote(_ text: String, createdAt: Date?, folder: String?) -> ImportOutcome {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }

        // Die Kennung kommt vom Originaltext, damit frühere Importe weiter erkannt werden.
        let key: String? = NoteImport.key(text: trimmed, createdAt: createdAt)
        // Feature I39: Listen aus Apple Notizen in das Listenformat von Ordly bringen.
        let formatted = NoteTextFormat.normalizedImport(trimmed)
        let existing = FetchDescriptor<Note>(predicate: #Predicate { $0.importKey == key })
        if let note = try? context.fetch(existing).first {
            // Früher beim Aufteilen zerlegt? Dann aus dem Original wiederherstellen.
            guard note.deletedAt == nil, NoteImport.isFragment(note.originalText ?? note.text, of: formatted) else {
                return .duplicate
            }
            repair(note, fullText: formatted)
            return .repaired
        }

        let categoryID = NoteImport.categoryID(forFolder: folder, in: categories.configuration.activeCategories)
        let note = Note(text: formatted, createdAt: createdAt ?? .now, categoryID: categoryID)
        note.importKey = key
        context.insert(note)
        try? context.save()
        return .imported
    }

    /// Notizen zusammengelegter Kategorien (`CategoryCatalog.mergedIDs`) in die neue
    /// verschieben. Läuft bei jedem Start, damit auch Notizen von älteren Geräten
    /// (iCloud-Sync) ankommen. Eigene Kategorien mit derselben Kennung bleiben.
    func moveNotesOfMergedCategories() {
        let customIDs = Set(categories.configuration.customCategories.map(\.id))
        var changed = false
        for (old, new) in CategoryCatalog.mergedIDs where !customIDs.contains(old) {
            let oldID: String? = old
            let descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.categoryID == oldID })
            for note in (try? context.fetch(descriptor)) ?? [] {
                note.categoryID = new
                changed = true
            }
        }
        // Feature I35: Vorschläge gibt es nur in „Sonstiges“.
        let other: String? = CategoryCatalog.otherID
        let inOther = FetchDescriptor<Note>(predicate: #Predicate { $0.categoryID == other })
        for note in (try? context.fetch(inOther)) ?? [] where !note.suggestedCategoryIDs.isEmpty {
            var seen = Set<String>()
            let ids = note.suggestedCategoryIDs.map(CategoryCatalog.currentID).filter { seen.insert($0).inserted }
            if ids != note.suggestedCategoryIDs {
                note.suggestedCategoryIDs = ids
                changed = true
            }
        }
        if changed { try? context.save() }
    }

    /// Feature I39: bringt früher importierte Notizen einmalig in das Listenformat.
    func formatImportedNotes() {
        let defaults = UserDefaults.standard
        guard defaults.integer(forKey: SettingsKey.importFormatVersion) < 1 else { return }
        let descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.importKey != nil })
        for note in (try? context.fetch(descriptor)) ?? [] {
            let text = NoteTextFormat.normalizedImport(note.text)
            if text != note.text { note.text = text }
            if let original = note.originalText {
                let formatted = NoteTextFormat.normalizedImport(original)
                if formatted != original { note.originalText = formatted }
            }
        }
        try? context.save()
        defaults.set(1, forKey: SettingsKey.importFormatVersion)
    }

    /// Feature I31: stellt eine beim Aufteilen zerlegte Notiz wieder her. Die abgespaltenen
    /// Teile (gleicher Zeitpunkt, Text steckt im Original) werden gelöscht, die Notiz wird
    /// neu einsortiert, diesmal ohne Aufteilen.
    private func repair(_ note: Note, fullText: String) {
        let createdAt = note.createdAt
        let siblings = FetchDescriptor<Note>(predicate: #Predicate { $0.createdAt == createdAt && $0.importKey == nil })
        for part in (try? context.fetch(siblings)) ?? [] where NoteImport.isFragment(part.originalText ?? part.text, of: fullText) {
            removeReminder(for: part)
            context.delete(part)
        }
        note.text = fullText
        note.originalText = nil
        for item in note.allItems {
            context.delete(item)
        }
        note.categoryID = nil
        note.sortedAt = nil
        note.isManuallyAssigned = false
        note.suggestedCategoryIDs = []
        note.needsProcessing = true
        try? context.save()
    }

    /// Feature I33: Notizen, die beim Neusortieren keine Rückmeldung auslösen sollen.
    private var quietNoteIDs: Set<PersistentIdentifier> = []

    /// Feature I33: Notizen in „Sonstiges“, die das Modell dorthin gelegt hat (nicht von Hand verschoben).
    func resortableOtherNotes() -> [Note] {
        let other: String? = CategoryCatalog.otherID
        let descriptor = FetchDescriptor<Note>(predicate: #Predicate { note in
            note.categoryID == other && note.deletedAt == nil && note.archivedAt == nil && !note.isManuallyAssigned
        })
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Feature I33: sortiert die Notizen aus „Sonstiges“ noch einmal, z. B. nach dem Anlegen
    /// neuer Kategorien. Von Hand dorthin verschobene bleiben. Gibt die Anzahl zurück.
    @discardableResult
    func resortOther() -> Int {
        resort(resortableOtherNotes())
    }

    /// Feature I36: Notizen, die „Alle neu sortieren“ anfassen darf. Es bleiben: von Hand
    /// verschobene, über den Ordner zugeordnete Importe (nie vom Modell sortiert), Notizen
    /// mit abgehakten Einträgen (die Häkchen gingen verloren) und gesperrte Kategorien.
    func resortableNotes() -> [Note] {
        let descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.deletedAt == nil && $0.archivedAt == nil })
        let notes = (try? context.fetch(descriptor)) ?? []
        let configuration = categories.configuration
        let locksCategories = AppFeature.categoryLock.isEnabled
        return notes.filter { note in
            guard let categoryID = note.categoryID, note.sortedAt != nil, !note.isManuallyAssigned else { return false }
            if locksCategories, configuration.options(for: categoryID).isLocked { return false }
            return !note.allItems.contains(where: \.isDone)
        }
    }

    /// Feature I36: sortiert alle Notizen noch einmal, still und streng (I35).
    /// Gibt die Anzahl zurück.
    @discardableResult
    func resortAll() -> Int {
        resort(resortableNotes())
    }

    /// Setzt die Notizen zurück, als wären sie neu geschrieben, und sortiert sie still und streng neu.
    private func resort(_ notes: [Note]) -> Int {
        for note in notes {
            // Wie neu geschrieben: ursprünglicher Text, keine Einträge.
            if let original = note.originalText {
                note.text = original
                note.originalText = nil
            }
            for item in note.allItems {
                context.delete(item)
            }
            note.categoryID = nil
            note.sortedAt = nil
            note.suggestedCategoryIDs = []
            note.needsProcessing = true
            quietNoteIDs.insert(note.persistentModelID)
        }
        try? context.save()
        sortPending()
        return notes.count
    }

    /// Verschiebt eine Notiz von Hand. Das merkt sich die App als Beispiel fürs Sortieren.
    func move(_ note: Note, to categoryID: String) {
        guard note.categoryID != categoryID else { return }
        note.categoryID = categoryID
        note.sortedAt = .now
        note.isManuallyAssigned = true
        note.suggestedCategoryIDs = []
        note.needsProcessing = true
        let example = note.originalText ?? note.text
        if !example.isEmpty {
            categories.configuration.recordExample(text: example, categoryID: categoryID)
        }
        try? context.save()
        sortPending()
    }

    /// Feature I17: „Ändern“ in der Rückmeldung.
    /// Feature F7: Terminvorschlag für eine gerade einsortierte Notiz.
    func calendarDraft(for result: SortResult) -> CalendarDraft? {
        calendarDraft(for: result.noteIDs)
    }

    private func calendarDraft(for noteIDs: [PersistentIdentifier]) -> CalendarDraft? {
        guard AppFeature.calendarEvents.isEnabled else { return nil }
        for id in noteIDs {
            if let note = context.model(for: id) as? Note,
               note.calendarEventAddedAt == nil,
               let appointment = note.appointment() {
                return CalendarDraft(note: note, appointment: appointment)
            }
        }
        return nil
    }

    /// Feature F7, Einstellung „Automatisch eintragen“: trägt den Termin ohne
    /// Dialog ein. Ohne Erlaubnis bleibt es beim Vorschlag.
    private func addAppointmentAutomatically(for noteIDs: [PersistentIdentifier]) -> AppointmentSuggestion? {
        guard CalendarEntryMode.current == .automatic, CalendarWriter.canWrite,
              let draft = calendarDraft(for: noteIDs),
              CalendarWriter.add(draft.appointment, notes: draft.note.originalText ?? draft.note.text) else { return nil }
        draft.note.calendarEventAddedAt = .now
        try? context.save()
        return draft.appointment
    }

    func changeCategory(of result: SortResult, to categoryID: String) {
        for id in result.noteIDs {
            if let note = context.model(for: id) as? Note, note.deletedAt == nil {
                move(note, to: categoryID)
            }
        }
        if let category = categories.configuration.category(withID: categoryID) {
            lastResult = SortResult(categories: [category], noteIDs: result.noteIDs)
        }
    }

    // MARK: Papierkorb

    /// Legt die Notiz in den Papierkorb oder löscht sie endgültig, wenn er ausgeschaltet ist.
    func delete(_ note: Note) {
        removeReminder(for: note)
        if AppFeature.trash.isEnabled {
            note.deletedAt = .now
        } else {
            context.delete(note)
        }
        try? context.save()
    }

    func restore(_ note: Note) {
        note.deletedAt = nil
        try? context.save()
    }

    func deletePermanently(_ notes: [Note]) {
        for note in notes {
            removeReminder(for: note)
            context.delete(note)
        }
        try? context.save()
    }

    /// Löscht Notizen, die länger als 30 Tage im Papierkorb liegen.
    func purgeTrash() {
        let cutoff = Date.now.addingTimeInterval(-Self.trashRetention)
        let descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.deletedAt != nil })
        let expired = ((try? context.fetch(descriptor)) ?? []).filter { note in
            note.deletedAt.map { $0 < cutoff } ?? false
        }
        if !expired.isEmpty {
            deletePermanently(expired)
        }
    }

    // MARK: Anheften, ähnliche Notizen (Feature I26, I24)

    func togglePin(_ note: Note) {
        note.isPinned.toggle()
        try? context.save()
    }

    /// Hängt den Text der zweiten Notiz an die erste und legt die zweite in den Papierkorb.
    /// Fotos (Feature F8) wandern mit.
    func merge(_ second: Note, into first: Note) {
        first.text += "\n\n" + second.text
        first.updatedAt = .now
        let offset = (first.images ?? []).count
        for (index, image) in second.sortedImages.enumerated() {
            image.position = offset + index
            image.note = first
        }
        delete(second)
    }

    // MARK: Archiv (Feature I11)

    func archive(_ note: Note) {
        note.archivedAt = .now
        note.isPinned = false
        try? context.save()
    }

    func unarchive(_ note: Note) {
        note.archivedAt = nil
        try? context.save()
    }

    // MARK: Fotos (Feature F8)

    /// Hängt Fotos an eine bestehende Notiz. Ausgewertet werden sie beim nächsten Durchlauf.
    func addImages(_ images: [Data], to note: Note) {
        let offset = (note.images ?? []).map(\.position).max().map { $0 + 1 } ?? 0
        for (index, data) in images.enumerated() {
            let image = NoteImage(data: data, position: offset + index)
            context.insert(image)
            image.note = note
        }
        note.updatedAt = .now
        try? context.save()
        sortPending()
    }

    /// Entfernt ein Foto. Eine Notiz ohne Text und ohne Fotos kommt in den Papierkorb.
    func deleteImage(_ image: NoteImage) {
        let note = image.note
        context.delete(image)
        if let note, note.text.isEmpty, (note.images ?? []).allSatisfy({ $0 == image }) {
            delete(note)
        }
        try? context.save()
    }

    // MARK: Erinnerungen-App (Feature I3)

    func markAddedToReminders(_ notes: [Note], checkingOff items: [ListItem] = []) {
        for note in notes {
            note.remindersAddedAt = .now
        }
        for item in items {
            item.isDone = true
        }
        try? context.save()
    }

    // MARK: Zurücksetzen (Feature I34)

    /// Bricht das Sortieren ab und löscht alle Notizen, Einträge, Fotos und
    /// Mitteilungen. Einstellungen setzt `DataReset` zurück.
    func deleteEverything() {
        currentTask?.cancel()
        currentTask = nil
        isSorting = false
        progress = nil
        lastResult = nil
        categorySuggestion = nil
        unlockedCategoryIDs = []
        quietNoteIDs = []
        reminderToOpen = nil

        try? context.delete(model: ListItem.self)
        try? context.delete(model: NoteImage.self)
        try? context.delete(model: Note.self)
        try? context.save()

        let notifications = UNUserNotificationCenter.current()
        notifications.removeAllPendingNotificationRequests()
        notifications.removeAllDeliveredNotifications()
    }

    // MARK: Widgets (Feature I6)

    func updateWidgets() {
        WidgetSync.update(context: context, configuration: categories.configuration)
    }

    // MARK: Wiedervorlage (Feature I22)

    /// `false`, wenn Mitteilungen nicht erlaubt sind.
    func setReminder(for note: Note, at date: Date) async -> Bool {
        let id = note.reminderID ?? UUID().uuidString
        let title = note.categoryID.flatMap(categories.configuration.category(withID:))?.name ?? "Ordly"
        guard await ReminderScheduler.schedule(id: id, title: title, body: note.text, at: date) else { return false }
        note.reminderID = id
        note.remindAt = date
        try? context.save()
        return true
    }

    func removeReminder(for note: Note) {
        if let id = note.reminderID {
            ReminderScheduler.cancel(id: id)
        }
        note.remindAt = nil
        try? context.save()
    }

    // MARK: Gesperrte Kategorien (Feature I25)

    func isLocked(_ categoryID: String?) -> Bool {
        guard let categoryID, AppFeature.categoryLock.isEnabled else { return false }
        return categories.configuration.options(for: categoryID).isLocked && !unlockedCategoryIDs.contains(categoryID)
    }

    func unlock(_ categoryID: String) async {
        let authentication = LAContext()
        let reason = "Gesperrte Kategorie öffnen"
        if (try? await authentication.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)) == true {
            unlockedCategoryIDs.insert(categoryID)
        }
    }

    func lockAll() {
        unlockedCategoryIDs.removeAll()
    }

    // MARK: Kategorie-Vorschläge (Feature I21)

    /// Sucht einen Vorschlag, wenn sich genug Notizen in „Sonstiges“ gesammelt haben.
    func refreshCategorySuggestion(otherNotes: [Note]) async {
        guard AppFeature.categorySuggestions.isEnabled, !isSuggesting, categorySuggestion == nil else { return }
        let defaults = UserDefaults.standard
        let dismissedAt = defaults.object(forKey: SettingsKey.suggestionDismissedAt) as? Int
        guard CategorySuggestionRules.shouldSuggest(otherCount: otherNotes.count, dismissedAtCount: dismissedAt) else {
            return
        }

        isSuggesting = true
        defer { isSuggesting = false }

        let notes = Array(otherNotes.prefix(CategorySuggestionRules.maximumNotes))
        let texts = notes.map(\.text)
        let existing = categories.configuration.allCategories
        let start = ContinuousClock.now

        let raw: CategorySuggestion?
        do {
            raw = try await suggester.suggestCategory(for: texts, existing: existing)
        } catch let error as ClassificationError where error == .temporarilyUnavailable {
            return
        } catch {
            raw = nil
        }

        guard let suggestion = CategorySuggestionRules.validated(raw, noteCount: notes.count, existing: existing) else {
            // Kein gemeinsames Thema: erst mit weiteren Notizen erneut versuchen.
            defaults.set(otherNotes.count, forKey: SettingsKey.suggestionDismissedAt)
            record(.suggestion, input: texts.joined(separator: " | "), result: "kein Vorschlag", since: start)
            return
        }
        record(
            .suggestion,
            input: texts.joined(separator: " | "),
            result: "\(suggestion.name): \(suggestion.hint)",
            detail: "Notizen \(suggestion.noteIndices.map { String($0 + 1) }.joined(separator: ", "))",
            since: start
        )
        categorySuggestion = PendingSuggestion(
            suggestion: suggestion,
            noteIDs: suggestion.noteIndices.map { notes[$0].persistentModelID }
        )
    }

    func acceptCategorySuggestion() {
        guard let pending = categorySuggestion else { return }
        categorySuggestion = nil
        let category = categories.configuration.addCustomCategory(
            name: pending.suggestion.name, symbol: "folder", hint: pending.suggestion.hint
        )
        for id in pending.noteIDs {
            if let note = context.model(for: id) as? Note, note.deletedAt == nil {
                move(note, to: category.id)
            }
        }
    }

    func dismissCategorySuggestion(otherCount: Int) {
        UserDefaults.standard.set(otherCount, forKey: SettingsKey.suggestionDismissedAt)
        categorySuggestion = nil
    }

    // MARK: Sortieren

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
        defer { updateWidgets() }
        let pending = pendingNotes()
        let images = unanalyzedImages()
        guard !pending.isEmpty || !unprocessedNotes().isEmpty || !images.isEmpty else { return }

        isSorting = !pending.isEmpty
        defer {
            isSorting = false
            progress = nil
        }

        await analyze(images)
        guard await classify(pendingNotes()) else { return }
        await process(unprocessedNotes())
    }

    /// Feature F8: Fotos, die Vision noch nicht ausgewertet hat.
    private func unanalyzedImages() -> [NoteImage] {
        let descriptor = FetchDescriptor<NoteImage>(predicate: #Predicate { $0.analyzedAt == nil })
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Feature F8: Text und Bildinhalte der Fotos auslesen, vor dem Sortieren.
    private func analyze(_ images: [NoteImage]) async {
        for image in images {
            guard !Task.isCancelled else { break }
            guard let data = image.data else {
                image.analyzedAt = .now
                continue
            }
            let analysis = await ImageAnalyzer.analyze(data)
            guard image.modelContext != nil, !image.isDeleted else { continue }
            image.recognizedText = analysis.recognizedText
            image.labels = analysis.labels.joined(separator: ",")
            image.analyzedAt = .now
        }
        try? context.save()
    }

    private func pendingNotes() -> [Note] {
        guard AppFeature.automaticSorting.isEnabled else { return [] }
        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.categoryID == nil && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    private func unprocessedNotes() -> [Note] {
        let descriptor = FetchDescriptor<Note>(
            predicate: #Predicate { $0.needsProcessing && $0.categoryID != nil && $0.deletedAt == nil },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Gibt `false` zurück, wenn das Modell gerade nicht verfügbar ist.
    private func classify(_ notes: [Note]) async -> Bool {
        progress = notes.count > 1 ? Progress(phase: .sorting, done: 0, total: notes.count) : nil
        defer { progress = nil }
        let configuration = categories.configuration
        let candidates = configuration.activeCategories
        // Alle gespeicherten Korrekturen; `NoteSorter` wählt pro Notiz die ähnlichen aus.
        let examples = configuration.examples(for: candidates, limit: CategoryConfiguration.maxExamples)
        let allowedSplitter = AppFeature.splitNotes.isEnabled ? splitter : nil

        for note in notes {
            guard !Task.isCancelled else { return false }
            defer { progress?.done += 1 }
            // Feature F8: Text auf Fotos und Bildinhalte zählen beim Sortieren mit.
            // Notizen mit Fotos werden nicht aufgeteilt, die Fotos gehören zur ganzen Notiz.
            let images = note.sortedImages
            let input = images.isEmpty
                ? note.text
                : ImageContext.classificationText(note: note.text, images: images.map(\.analysis))
            // Importierte (I31) und neu sortierte (I33) Notizen bleiben ganz: Sie wurden
            // bewusst so geschrieben, und Aufteilen zerlegte z. B. Songtexte Zeile für Zeile.
            let isResorted = note.importKey != nil || quietNoteIDs.contains(note.persistentModelID)
            let canSplit = images.isEmpty && !isResorted
            let start = ContinuousClock.now
            guard let assignments = await sorter.assignments(
                for: input, among: candidates, examples: examples, splitter: canSplit ? allowedSplitter : nil,
                withAlternative: AppFeature.askWhenUnsure.isEnabled,  // Feature F5
                // Feature I35: Bei importierten und neu sortierten Notizen zählt nur eine
                // stabile Antwort, unsichere landen mit Vorschlägen in „Sonstiges“.
                strict: isResorted
            ), let first = assignments.first else {
                return false
            }
            // Notiz könnte während des Sortierens gelöscht oder von Hand zugeordnet worden sein.
            guard isAlive(note), note.categoryID == nil, note.deletedAt == nil else { continue }

            // Bei mehreren Themen behält die Notiz den ersten Teil, für die übrigen
            // entstehen neue Notizen mit demselben Zeitpunkt.
            var sortedNotes = [note]
            if assignments.count > 1 {
                note.text = first.text
                for assignment in assignments.dropFirst() {
                    let part = Note(text: assignment.text, createdAt: note.createdAt, categoryID: assignment.categoryID)
                    context.insert(part)
                    sortedNotes.append(part)
                }
            }
            note.categoryID = first.categoryID
            note.sortedAt = .now
            note.suggestedCategoryIDs = first.suggestionIDs  // Feature I35
            try? context.save()

            let sortedInto = assignments.compactMap { configuration.category(withID: $0.categoryID) }
            // Feature F5: Rückfrage nur bei nicht aufgeteilten Notizen.
            let alternative = assignments.count == 1
                ? first.alternativeID.flatMap { configuration.category(withID: $0) }
                : nil
            // Feature I31/I33: Importierte und neu sortierte Notizen sortieren sich still ein,
            // ohne Rückmeldung und Kalender.
            let isQuiet = note.importKey != nil || quietNoteIDs.remove(note.persistentModelID) != nil
            if !sortedInto.isEmpty, !isQuiet {
                let ids = sortedNotes.map(\.persistentModelID)
                lastResult = SortResult(
                    categories: sortedInto,
                    noteIDs: ids,
                    alternative: alternative,
                    addedAppointment: addAppointmentAutomatically(for: ids)
                )
            }
            record(
                .sorted,
                input: input,
                result: assignments.map { assignment in
                    let name = configuration.category(withID: assignment.categoryID)?.name ?? assignment.categoryID
                    return assignments.count > 1 ? "\(name): \(assignment.text)" : name
                }.joined(separator: " | "),
                detail: first.failure.map { "Sonstiges, weil \($0)" }
                    ?? suggestionSummary(first.suggestionIDs, in: configuration)
                    ?? (assignments.count > 1
                        ? "aufgeteilt in \(assignments.count) Teile"
                        : alternative.map { "unsicher, Rückfrage: \($0.name)" } ?? ""),
                since: start
            )
        }
        return true
    }

    /// Feature I35: Vorschläge fürs Protokoll, `nil` ohne Vorschläge.
    private func suggestionSummary(_ ids: [String], in configuration: CategoryConfiguration) -> String? {
        guard !ids.isEmpty else { return nil }
        let names = ids.map { configuration.category(withID: $0)?.name ?? $0 }
        return "unsicher, Vorschläge: " + names.joined(separator: ", ")
    }

    private func process(_ notes: [Note]) async {
        // Nur bei vielen Notizen, einzelne sind schnell aufbereitet.
        progress = notes.count > 3 ? Progress(phase: .processing, done: 0, total: notes.count) : nil
        defer { progress = nil }
        for note in notes {
            guard !Task.isCancelled else { return }
            defer { progress?.done += 1 }
            guard let categoryID = note.categoryID,
                  let category = categories.configuration.category(withID: categoryID) else {
                note.needsProcessing = false
                continue
            }

            // Feature F8: Notizen nur aus Fotos haben keinen Text zum Aufbereiten.
            if (note.originalText ?? note.text).isEmpty {
                note.needsProcessing = false
                try? context.save()
                continue
            }

            var options = categories.configuration.options(for: categoryID)
            if !AppFeature.aisleGrouping.isEnabled {
                options.groupsByAisle = false
            }
            let source = note.originalText ?? note.text
            let start = ContinuousClock.now
            guard let result = await processor.process(source, in: category, options: options) else { return }
            guard isAlive(note), note.categoryID == categoryID else { continue }
            apply(result, to: note, source: source)

            if options.needsProcessing {
                var output = result.text
                if !result.items.isEmpty {
                    output += "\nEinträge: " + result.items.enumerated().map { index, item in
                        result.sections.indices.contains(index) ? "\(item) [\(result.sections[index].title)]" : item
                    }.joined(separator: " | ")
                }
                record(.processed, input: source, result: output, detail: "\(category.name): \(describe(options))", since: start)
            }
        }
    }

    private func apply(_ result: ProcessedNote, to note: Note, source: String) {
        for item in note.allItems {
            context.delete(item)
        }
        for (position, text) in result.items.enumerated() {
            let item = ListItem(text: text, position: position)
            if result.sections.indices.contains(position) {
                item.section = result.sections[position].rawValue
            }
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

    // MARK: Protokoll (Feature I18)

    private func record(
        _ kind: ProcessingLogEntry.Kind,
        input: String,
        result: String,
        detail: String = "",
        since start: ContinuousClock.Instant
    ) {
        guard AppFeature.processingLog.isEnabled else { return }
        let elapsed = (ContinuousClock.now - start).components
        let milliseconds = Int(elapsed.seconds) * 1000 + Int(elapsed.attoseconds / 1_000_000_000_000_000)
        log.add(ProcessingLogEntry(kind: kind, input: input, result: result, detail: detail, durationMilliseconds: milliseconds))
    }

    private func describe(_ options: CategoryOptions) -> String {
        var parts = [options.display.title, options.textProcessing.title]
        if options.textProcessing == .polished { parts.append(options.polishStyle.title) }
        if options.corrects { parts.append("korrigiert") }
        if options.groupsByAisle { parts.append("Abteilungen") }
        return parts.joined(separator: " · ")
    }
}
