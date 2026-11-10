import Foundation
import SwiftData

// Alle Felder haben Standardwerte und alle Beziehungen sind optional, weil
// iCloud-Sync (Feature I12, CloudKit) das verlangt.

@Model
final class Note {
    var text: String = ""
    var createdAt: Date = Date.now
    var updatedAt: Date = Date.now
    /// ID aus der `CategoryConfiguration`, `nil` solange die Notiz noch nicht sortiert ist.
    var categoryID: String?
    var sortedAt: Date?
    /// Vom Nutzer zugeordnet statt vom Modell einsortiert.
    var isManuallyAssigned: Bool = false
    /// Ursprünglicher Text, falls er beim Kürzen ersetzt wurde.
    var originalText: String? = nil
    /// Muss nach dem Einsortieren noch gekürzt bzw. in Einträge zerlegt werden.
    /// Standardwert `false`, damit Notizen aus älteren Versionen unverändert bleiben.
    var needsProcessing: Bool = false
    /// Zeitpunkt, zu dem die Notiz in den Papierkorb gelegt wurde.
    var deletedAt: Date? = nil
    /// Feature I11: Zeitpunkt, zu dem die Notiz archiviert wurde.
    var archivedAt: Date? = nil
    /// Feature I26: oben in der Kategorie angeheftet.
    var isPinned: Bool = false
    /// Feature I22: Zeitpunkt der Wiedervorlage und Kennung der Mitteilung.
    var remindAt: Date? = nil
    var reminderID: String? = nil
    /// Feature F7: Zeitpunkt, zu dem der erkannte Termin in den Kalender eingetragen wurde.
    var calendarEventAddedAt: Date? = nil
    /// Feature I3: Zeitpunkt, zu dem die Notiz an die Erinnerungen-App übergeben wurde.
    var remindersAddedAt: Date? = nil
    /// Feature I31: Kennung aus `NoteImport.key`, wenn die Notiz aus Apple Notizen importiert wurde.
    var importKey: String? = nil
    /// Feature I35: mögliche Kategorien für eine Notiz in „Sonstiges“, mit Komma getrennt.
    /// `nil` heißt: noch nicht ermittelt.
    var suggestedCategoryIDs: String? = nil
    @Relationship(deleteRule: .cascade, inverse: \ListItem.note)
    var items: [ListItem]? = []
    /// Feature F8
    @Relationship(deleteRule: .cascade, inverse: \NoteImage.note)
    var images: [NoteImage]? = []

    init(text: String, createdAt: Date = .now, categoryID: String? = nil, needsProcessing: Bool = true) {
        self.text = text
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.categoryID = categoryID
        self.sortedAt = categoryID == nil ? nil : createdAt
        self.isManuallyAssigned = false
        self.needsProcessing = needsProcessing
    }

    /// Feature I35
    var suggestionIDs: [String] {
        (suggestedCategoryIDs ?? "").split(separator: ",").map(String.init)
    }

    var allItems: [ListItem] {
        items ?? []
    }

    var sortedItems: [ListItem] {
        allItems.sorted { $0.position < $1.position }
    }

    /// Feature F8
    var sortedImages: [NoteImage] {
        (images ?? []).sorted { $0.position < $1.position }
    }

    /// Text für Listen: bei reinen Fotonotizen „Foto“.
    var displayText: String {
        if !text.isEmpty { return text }
        let count = images?.count ?? 0
        return count > 1 ? "\(count) Fotos" : count == 1 ? "Foto" : ""
    }

    /// Notizen einer Kategorie, die weder im Papierkorb noch im Archiv liegen.
    /// Die Kategorie ist bewusst `String?` wie im Modell: Mit `String` braucht der
    /// Compiler für das Predicate zu lange und bricht den Build ab.
    static func visible(inCategory categoryID: String?) -> Predicate<Note> {
        #Predicate<Note> { note in
            note.categoryID == categoryID && note.deletedAt == nil && note.archivedAt == nil
        }
    }
}

/// Ein Eintrag einer Ankreuzliste, gehört zu einer Notiz.
@Model
final class ListItem {
    var text: String = ""
    var isDone: Bool = false
    var position: Int = 0
    /// Feature I20: `Aisle.rawValue` der Supermarkt-Abteilung.
    var section: String? = nil
    var note: Note?

    init(text: String, position: Int, isDone: Bool = false) {
        self.text = text
        self.position = position
        self.isDone = isDone
    }
}

/// Feature F8: ein Foto einer Notiz.
@Model
final class NoteImage {
    /// JPEG, außerhalb der Datenbank gespeichert.
    @Attribute(.externalStorage) var data: Data?
    var position: Int = 0
    var createdAt: Date = Date.now
    /// Von Vision erkannt, `nil` solange noch nicht ausgewertet.
    var recognizedText: String? = nil
    /// Grobe Bildinhalte, mit Komma getrennt.
    var labels: String? = nil
    var analyzedAt: Date? = nil
    var note: Note?

    init(data: Data, position: Int) {
        self.data = data
        self.position = position
    }
}
