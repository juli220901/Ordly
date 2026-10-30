/// Eine Kategorie, in die Notizen einsortiert werden.
public struct NoteCategory: Identifiable, Hashable, Codable, Sendable {
    /// Stabile ID, wird gespeichert und dem Sprachmodell als Antwortwert vorgegeben.
    public let id: String
    public let name: String
    /// Name eines SF Symbols.
    public let symbol: String
    /// Kurze Beschreibung, die dem Sprachmodell bei der Zuordnung hilft.
    public let hint: String

    public init(id: String, name: String, symbol: String, hint: String) {
        self.id = id
        self.name = name
        self.symbol = symbol
        self.hint = hint
    }
}
