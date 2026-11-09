import Foundation

// Feature I6: Daten für die Widgets. Die App schreibt sie als JSON in die
// gemeinsame App Group, das Widget liest nur diese Datei und nie die Datenbank.

public struct WidgetSnapshot: Codable, Equatable, Sendable {
    public static let appGroupID = "group.com.juli220901.sortednotes"
    public static let fileName = "widget-snapshot.json"
    /// Mehr passt auch ins mittlere Widget nicht.
    public static let maximumItems = 8

    /// Eine Ankreuzliste, z. B. die Einkaufsliste.
    public struct List: Codable, Equatable, Sendable {
        public var categoryID: String
        public var title: String
        public var symbol: String
        /// Die ersten offenen Einträge, gleiche schon zusammengefasst („Milch ×2“).
        public var items: [String]
        /// Alle offenen Einträge, auch die nicht angezeigten.
        public var openCount: Int

        public init(categoryID: String, title: String, symbol: String, items: [String], openCount: Int) {
            self.categoryID = categoryID
            self.title = title
            self.symbol = symbol
            self.items = items
            self.openCount = openCount
        }
    }

    /// `false`, wenn Widgets in den Einstellungen ausgeschaltet sind.
    public var isEnabled: Bool
    public var list: List?
    public var updatedAt: Date

    public init(isEnabled: Bool, list: List?, updatedAt: Date) {
        self.isEnabled = isEnabled
        self.list = list
        self.updatedAt = updatedAt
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
