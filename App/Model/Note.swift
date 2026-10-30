import Foundation
import SwiftData

@Model
final class Note {
    var text: String
    var createdAt: Date
    var updatedAt: Date
    /// ID aus `CategoryCatalog`, `nil` solange die Notiz noch nicht sortiert ist.
    var categoryID: String?
    var sortedAt: Date?
    /// Vom Nutzer verschoben statt vom Modell einsortiert.
    var isManuallyAssigned: Bool

    init(text: String, createdAt: Date = .now, categoryID: String? = nil) {
        self.text = text
        self.createdAt = createdAt
        self.updatedAt = createdAt
        self.categoryID = categoryID
        self.sortedAt = categoryID == nil ? nil : createdAt
        self.isManuallyAssigned = false
    }
}
