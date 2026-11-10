import Foundation

// Feature I6: Daten für die Widgets. Die App schreibt sie als JSON in die
// gemeinsame App Group, das Widget liest nur diese Datei und nie die Datenbank.

public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public static let appGroupID = "group.com.juli220901.sortednotes"
    public static let fileName = "widget-snapshot.json"
    /// Mehr passt auch ins mittlere Widget nicht.
    public static let maximumItems = 8

    /// Eine Kategorie fürs Widget: bei Ankreuzlisten die offenen Einträge, sonst die
    /// Titel der neuesten Notizen.
    public struct List: Codable, Equatable, Sendable {
        public var categoryID: String
        public var title: String
        public var symbol: String
        /// Die ersten offenen Einträge, gleiche schon zusammengefasst („Milch ×2“),
        /// oder die Titel der neuesten Notizen.
        public var items: [String]
        /// Alle offenen Einträge bzw. Notizen, auch die nicht angezeigten.
        public var openCount: Int
        /// `false` bei Kategorien, die Notizen einzeln zeigen.
        public var isChecklist: Bool

        public init(categoryID: String, title: String, symbol: String, items: [String], openCount: Int, isChecklist: Bool = true) {
            self.categoryID = categoryID
            self.title = title
            self.symbol = symbol
            self.items = items
            self.openCount = openCount
            self.isChecklist = isChecklist
        }

        private enum CodingKeys: String, CodingKey {
            case categoryID, title, symbol, items, openCount, isChecklist
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            categoryID = try container.decode(String.self, forKey: .categoryID)
            title = try container.decode(String.self, forKey: .title)
            symbol = try container.decode(String.self, forKey: .symbol)
            items = try container.decode([String].self, forKey: .items)
            openCount = try container.decode(Int.self, forKey: .openCount)
            isChecklist = try container.decodeIfPresent(Bool.self, forKey: .isChecklist) ?? true
        }
    }

    /// `false`, wenn Widgets in den Einstellungen ausgeschaltet sind.
    public var isEnabled: Bool
    /// Was ein Widget ohne gewählte Kategorie zeigt (`listCategoryID(among:)`).
    public var list: List?
    /// Alle Kategorien, die man im Widget auswählen kann, in der Reihenfolge der
    /// Übersicht. Gesperrte (Feature I25) fehlen.
    public var lists: [List]
    public var updatedAt: Date

    public init(isEnabled: Bool, list: List?, lists: [List] = [], updatedAt: Date) {
        self.isEnabled = isEnabled
        self.list = list
        self.lists = lists
        self.updatedAt = updatedAt
    }

    private enum CodingKeys: String, CodingKey {
        case isEnabled, list, lists, updatedAt
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        isEnabled = try container.decode(Bool.self, forKey: .isEnabled)
        list = try container.decodeIfPresent(List.self, forKey: .list)
        lists = try container.decodeIfPresent([List].self, forKey: .lists) ?? []
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    /// Was ein Widget zeigt: die gewählte Kategorie, ohne Wahl die Voreinstellung.
    /// `nil`, wenn die gewählte gerade nicht verfügbar ist (gesperrt oder abgewählt).
    public func list(forCategoryID categoryID: String?) -> List? {
        guard let categoryID else { return list }
        // Widgets, die noch auf eine zusammengelegte Kategorie eingestellt sind.
        let id = CategoryCatalog.currentID(for: categoryID)
        return lists.first { $0.categoryID == id }
    }

    /// Notizen-Kategorie: die Titel der neuesten Notizen (neueste zuerst übergeben).
    public static func notesList(categoryID: String, title: String, symbol: String, noteTitles: [String]) -> List {
        List(
            categoryID: categoryID,
            title: title,
            symbol: symbol,
            items: Array(noteTitles.prefix(maximumItems)),
            openCount: noteTitles.count,
            isChecklist: false
        )
    }

    /// Baut die Liste aus den offenen Einträgen, in der Reihenfolge der App.
    public static func list(
        categoryID: String,
        title: String,
        symbol: String,
        openItems: [String],
        mergesDuplicates: Bool
    ) -> List {
        let labels: [String]
        if mergesDuplicates {
            labels = ChecklistGrouping.groups(of: openItems).map { group in
                ChecklistGrouping.label(for: openItems[group[0]], count: group.count)
            }
        } else {
            labels = openItems
        }
        return List(
            categoryID: categoryID,
            title: title,
            symbol: symbol,
            items: Array(labels.prefix(maximumItems)),
            openCount: labels.count
        )
    }

    /// Welche Ankreuzliste das Widget zeigt: die Einkaufsliste, wenn sie eine
    /// Ankreuzliste ist, sonst die erste ausgewählte Ankreuzliste.
    public static func listCategoryID(among checklistCategoryIDs: [String]) -> String? {
        checklistCategoryIDs.contains("einkauf") ? "einkauf" : checklistCategoryIDs.first
    }
}
