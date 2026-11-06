import Foundation
import SwiftData

@Model
final class Note {
    var text: String
    var createdAt: Date
    var updatedAt: Date
    /// ID aus der `CategoryConfiguration`, `nil` solange die Notiz noch nicht sortiert ist.
    var categoryID: String?
    var sortedAt: Date?
    /// Vom Nutzer zugeordnet statt vom Modell einsortiert.
    var isManuallyAssigned: Bool
    /// Ursprünglicher Text, falls er beim Kürzen ersetzt wurde.
    var originalText: String? = nil
    /// Muss nach dem Einsortieren noch gekürzt bzw. in Einträge zerlegt werden.
    /// Standardwert `false`, damit Notizen aus älteren Versionen unverändert bleiben.
    var needsProcessing: Bool = false
    /// Zeitpunkt, zu dem die Notiz in den Papierkorb gelegt wurde.
    var deletedAt: Date? = nil
    /// Feature I26: oben in der Kategorie angeheftet.
    var isPinned: Bool = false
    /// Feature I22: Zeitpunkt der Wiedervorlage und Kennung der Mitteilung.
    var remindAt: Date? = nil
    var reminderID: String? = nil
    /// Feature F7: Zeitpunkt, zu dem der erkannte Termin in den Kalender eingetragen wurde.
    var calendarEventAddedAt: Date? = nil
    @Relationship(deleteRule: .cascade, inverse: \ListItem.note)
    var items: [ListItem] = []

    init(text: String, createdAt: Date = .now, categoryID: String? = nil, needsProcessing: Bool = true) {
        self.text = text
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.categoryID = categoryID
        self.sortedAt = categoryID == nil ? nil : createdAt
        self.isManuallyAssigned = false
        self.needsProcessing = needsProcessing
    }

    var sortedItems: [ListItem] {
        items.sorted { $0.position < $1.position }
    }
}

/// Ein Eintrag einer Ankreuzliste, gehört zu einer Notiz.
@Model
final class ListItem {
    var text: String
    var isDone: Bool
    var position: Int
    /// Feature I20: `Aisle.rawValue` der Supermarkt-Abteilung.
    var section: String? = nil
    var note: Note?

    init(text: String, position: Int, isDone: Bool = false) {
        self.text = text
        self.position = position
        self.isDone = isDone
    }
}
