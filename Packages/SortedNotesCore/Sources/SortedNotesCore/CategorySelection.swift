/// Die Kategorien, die der Nutzer ausgewählt hat. „Sonstiges“ ist immer dabei.
///
/// `RawRepresentable` mit `String`, damit sich die Auswahl direkt per
/// `@AppStorage` speichern lässt.
public struct CategorySelection: Hashable, Sendable, RawRepresentable {
    /// Ausgewählte IDs aus `CategoryCatalog.selectable`, in Katalog-Reihenfolge.
    public private(set) var ids: [String]

    public init(ids: some Sequence<String>) {
        let chosen = Set(ids)
        self.ids = CategoryCatalog.selectable.map(\.id).filter(chosen.contains)
    }

    public static let `default` = CategorySelection(ids: CategoryCatalog.defaultSelectionIDs)

    /// Ausgewählte Kategorien, „Sonstiges“ zuletzt.
    public var categories: [NoteCategory] {
        ids.compactMap(CategoryCatalog.category(withID:)) + [CategoryCatalog.other]
    }

    public func contains(_ id: String) -> Bool {
        id == CategoryCatalog.otherID || ids.contains(id)
    }

    public mutating func toggle(_ id: String) {
        if ids.contains(id) {
            self = CategorySelection(ids: ids.filter { $0 != id })
        } else {
            self = CategorySelection(ids: ids + [id])
        }
    }

    public var rawValue: String {
        ids.joined(separator: ",")
    }

    public init(rawValue: String) {
        self.init(ids: rawValue.split(separator: ",").map(String.init))
    }
}
