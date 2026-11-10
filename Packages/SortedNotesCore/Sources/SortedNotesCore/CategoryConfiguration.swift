import Foundation

/// Eine vom Nutzer selbst einsortierte Notiz, die dem Modell als Beispiel dient.
public struct SortingExample: Codable, Hashable, Sendable {
    public static let maxTextLength = 120

    public let text: String
    public let categoryID: String

    public init(text: String, categoryID: String) {
        self.text = String(
            text.split(whereSeparator: \.isNewline)
                .joined(separator: " ")
                .trimmingCharacters(in: .whitespaces)
                .prefix(Self.maxTextLength)
        )
        self.categoryID = categoryID
    }
}

/// Alles, was der Nutzer an Kategorien einstellt: Auswahl, eigene Kategorien,
/// Einstellungen pro Kategorie, Favoriten und Beispiele aus Korrekturen.
/// Wird als JSON gespeichert.
public struct CategoryConfiguration: Codable, Equatable, Sendable {
    /// So viele Beispiele werden höchstens gespeichert, ältere fallen heraus.
    public static let maxExamples = 20

    public private(set) var selectedIDs: [String]
    public private(set) var customCategories: [NoteCategory]
    public private(set) var options: [String: CategoryOptions]
    public private(set) var favoriteIDs: [String]
    public private(set) var examples: [SortingExample]

    public init(
        selectedIDs: [String] = CategoryCatalog.defaultSelectionIDs,
        customCategories: [NoteCategory] = [],
        options: [String: CategoryOptions] = CategoryCatalog.defaultOptions,
        favoriteIDs: [String] = CategoryCatalog.defaultFavoriteIDs,
        examples: [SortingExample] = []
    ) {
        self.selectedIDs = selectedIDs
        self.customCategories = customCategories
        self.options = options
        self.favoriteIDs = favoriteIDs
        self.examples = examples
    }

    public static let `default` = CategoryConfiguration()

    /// Übernimmt die Auswahl aus der ersten Version (IDs mit Komma getrennt).
    public static func migrated(fromSelection rawValue: String) -> CategoryConfiguration {
        let known = Set(CategoryCatalog.selectable.map(\.id))
        let ids = rawValue.split(separator: ",").map(String.init).filter(known.contains)
        return CategoryConfiguration(selectedIDs: ids)
    }

    // MARK: Abfragen

    /// Katalog und eigene Kategorien, ohne „Sonstiges“.
    public var selectableCategories: [NoteCategory] {
        CategoryCatalog.selectable + customCategories
    }

    /// Alle bekannten Kategorien, „Sonstiges“ zuletzt.
    public var allCategories: [NoteCategory] {
        selectableCategories + [CategoryCatalog.other]
    }

    /// Ausgewählte Kategorien, „Sonstiges“ zuletzt.
    public var activeCategories: [NoteCategory] {
        allCategories.filter { isSelected($0.id) }
    }

    /// Favoriten in der festgelegten Reihenfolge, nur ausgewählte Kategorien.
    public var favorites: [NoteCategory] {
        favoriteIDs.compactMap(category(withID:)).filter { isSelected($0.id) }
    }

    public func category(withID id: String) -> NoteCategory? {
        CategoryCatalog.category(withID: id) ?? customCategories.first { $0.id == id }
    }

    public func isSelected(_ id: String) -> Bool {
        id == CategoryCatalog.otherID || selectedIDs.contains(id)
    }

    public func isFavorite(_ id: String) -> Bool {
        favoriteIDs.contains(id)
    }

    public func isCustom(_ id: String) -> Bool {
        customCategories.contains { $0.id == id }
    }

    public func options(for id: String) -> CategoryOptions {
        options[id] ?? CategoryOptions()
    }

    /// Die jüngsten Beispiele, die zu den übergebenen Kategorien gehören.
    public func examples(for categories: [NoteCategory], limit: Int = 8) -> [SortingExample] {
        let ids = Set(categories.map(\.id))
        return Array(examples.filter { ids.contains($0.categoryID) }.suffix(limit))
    }

    // MARK: Ändern

    public mutating func setSelected(_ isSelected: Bool, for id: String) {
        guard id != CategoryCatalog.otherID, category(withID: id) != nil else { return }
        selectedIDs.removeAll { $0 == id }
        if isSelected {
            selectedIDs.append(id)
        }
    }

    public mutating func toggleSelection(of id: String) {
        setSelected(!isSelected(id), for: id)
    }

    public mutating func setOptions(_ newOptions: CategoryOptions, for id: String) {
        options[id] = newOptions
    }

    public mutating func setFavorite(_ isFavorite: Bool, for id: String) {
        favoriteIDs.removeAll { $0 == id }
        if isFavorite {
            favoriteIDs.append(id)
        }
    }

    /// Legt die Reihenfolge der Favoriten fest. Unbekannte IDs werden ignoriert,
    /// nicht genannte Favoriten bleiben in ihrer Reihenfolge dahinter.
    public mutating func reorderFavorites(_ orderedIDs: [String]) {
        let ordered = orderedIDs.filter(favoriteIDs.contains)
        favoriteIDs = ordered + favoriteIDs.filter { !ordered.contains($0) }
    }

    /// Legt eine eigene Kategorie an und wählt sie direkt aus.
    @discardableResult
    public mutating func addCustomCategory(name: String, symbol: String, hint: String) -> NoteCategory {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let hint = hint.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = Self.makeID(for: name, existing: Set(allCategories.map(\.id)))
        let category = NoteCategory(id: id, name: name, symbol: symbol, hint: hint.isEmpty ? name : hint)
        customCategories.append(category)
        selectedIDs.append(id)
        return category
    }

    /// Ändert Name, Symbol oder Beschreibung einer eigenen Kategorie. Die ID bleibt.
    public mutating func updateCustomCategory(_ category: NoteCategory) {
        guard let index = customCategories.firstIndex(where: { $0.id == category.id }) else { return }
        customCategories[index] = category
    }

    public mutating func removeCustomCategory(withID id: String) {
        guard isCustom(id) else { return }
        customCategories.removeAll { $0.id == id }
        selectedIDs.removeAll { $0 == id }
        favoriteIDs.removeAll { $0 == id }
        options[id] = nil
        examples.removeAll { $0.categoryID == id }
    }

    /// Merkt sich eine manuelle Zuordnung als Beispiel für künftige Sortierungen.
    public mutating func recordExample(text: String, categoryID: String) {
        let example = SortingExample(text: text, categoryID: categoryID)
        guard !example.text.isEmpty else { return }
        examples.removeAll { $0.text == example.text }
        examples.append(example)
        if examples.count > Self.maxExamples {
            examples.removeFirst(examples.count - Self.maxExamples)
        }
    }

    // MARK: Hilfen

    /// Lesbare ID aus dem Namen, z. B. „Ideen für Urlaub“ → „ideen-fuer-urlaub“.
    /// Das Modell antwortet mit der ID, deshalb soll sie zum Namen passen.
    static func makeID(for name: String, existing: Set<String>) -> String {
        let replacements: [Character: String] = ["ä": "ae", "ö": "oe", "ü": "ue", "ß": "ss"]
        var slug = ""
        for character in name.lowercased() {
            if let replacement = replacements[character] {
                slug += replacement
            } else if character.isASCII, character.isLetter || character.isNumber {
                slug.append(character)
            } else if !slug.isEmpty, !slug.hasSuffix("-") {
                slug += "-"
            }
        }
        while slug.hasSuffix("-") {
            slug.removeLast()
        }
        if slug.isEmpty {
            slug = "eigene"
        }

        var candidate = slug
        var number = 2
        while existing.contains(candidate) {
            candidate = "\(slug)-\(number)"
            number += 1
        }
        return candidate
    }

    // MARK: Codable

    private enum CodingKeys: String, CodingKey {
        case selectedIDs, customCategories, options, favoriteIDs, examples
    }

    /// Fehlende Felder bekommen Standardwerte, damit ältere gespeicherte Stände lesbar bleiben.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = CategoryConfiguration()
        selectedIDs = try container.decodeIfPresent([String].self, forKey: .selectedIDs) ?? defaults.selectedIDs
        customCategories = try container.decodeIfPresent([NoteCategory].self, forKey: .customCategories) ?? []
        // Kategorien ohne gespeicherte Einstellung bekommen die aktuellen Voreinstellungen,
        // auch wenn diese erst nach dem Speichern dazugekommen sind. `setOptions` speichert
        // jede Änderung ausdrücklich, deshalb gewinnt immer, was der Nutzer gewählt hat.
        let stored = try container.decodeIfPresent([String: CategoryOptions].self, forKey: .options) ?? [:]
        options = defaults.options.merging(stored) { _, chosen in chosen }
        favoriteIDs = try container.decodeIfPresent([String].self, forKey: .favoriteIDs) ?? defaults.favoriteIDs
        examples = try container.decodeIfPresent([SortingExample].self, forKey: .examples) ?? []
    }
}
