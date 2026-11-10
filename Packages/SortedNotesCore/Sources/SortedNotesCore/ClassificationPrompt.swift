/// Anweisungen und Eingabe für das Sprachmodell.
public struct ClassificationPrompt: Sendable, Equatable {
    /// Das On-Device-Modell hat ein kleines Kontextfenster, lange Notizen werden gekürzt.
    public static let maxNoteLength = 1500

    public let instructions: String
    public let text: String

    public init(note: String, categories: [NoteCategory], examples: [SortingExample] = []) {
        let ids = Set(categories.map(\.id))
        // Das Modell antwortet mit dem Namen statt der ID: Namen sind für das Modell
        // eindeutiger (die ID „business“ las es z. B. als „beruflich“).
        func name(_ id: String) -> String {
            categories.first { $0.id == id }?.name ?? id
        }
        var rules = [
            "Entscheide nach dem Thema der Notiz: Worum geht es? Wähle die Kategorie, die dieses Thema am genauesten beschreibt.",
        ]
        if ids.contains("todo") {
            rules.append("„\(name("todo"))“ nur für Aufgaben, die zu keiner thematischen Kategorie aus der Liste gehören.")
        }
        if ids.contains("termine") {
            rules.append("„\(name("termine"))“ nur, wenn die Notiz ein konkretes Datum, einen Wochentag oder eine Uhrzeit nennt und es vor allem um diesen Zeitpunkt geht.")
        }
        // Feature I35: Für Vorschläge fragt `NoteSorter` auch ohne „Sonstiges“.
        if ids.contains(CategoryCatalog.otherID) {
            rules.append("„\(name(CategoryCatalog.otherID))“ nur, wenn die Notiz zu keiner anderen Kategorie auch nur ungefähr passt.")
        }

        let list = Self.ordered(categories)
            .map { "- \($0.name): \($0.hint)" }
            .joined(separator: "\n")

        let exampleLines = examples
            .filter { ids.contains($0.categoryID) }
            .map { "- „\($0.text)“ → \(name($0.categoryID))" }
        let exampleBlock = exampleLines.isEmpty
            ? ""
            : "\n\nSo habe ich früher selbst sortiert:\n" + exampleLines.joined(separator: "\n")

        instructions = """
        Du sortierst kurze persönliche Notizen in Kategorien. \
        Wähle genau eine Kategorie aus der Liste und antworte nur mit ihrem Namen.

        \(rules.map { "- \($0)" }.joined(separator: "\n"))

        Kategorien:
        \(list)\(exampleBlock)
        """

        text = """
        Notiz:
        \"\"\"
        \(note.prefix(Self.maxNoteLength))
        \"\"\"
        """
    }

    /// Kategoriename in einer frei formulierten Antwort, z. B. „Die Kategorie ist Rap-Texte.“
    /// Bei mehreren Treffern gewinnt der längste Name („Rap-Texte“ vor „Texte“).
    public static func categoryName(in answer: String, among categories: [NoteCategory]) -> String? {
        let lowered = answer.lowercased()
        return categories
            .filter { lowered.contains($0.name.lowercased()) }
            .max { $0.name.count < $1.name.count }?
            .name
    }

    /// Sammelkategorien, die nach der Form statt nach dem Thema sortieren.
    public static let catchAllIDs = ["todo", "termine", CategoryCatalog.otherID]

    /// Das kleine Modell bevorzugt Kategorien am Anfang der Liste. Deshalb stehen
    /// die Themenkategorien vorne und die Sammelkategorien am Ende.
    public static func ordered(_ categories: [NoteCategory]) -> [NoteCategory] {
        let topics = categories.filter { !catchAllIDs.contains($0.id) }
        let catchAll = catchAllIDs.compactMap { id in categories.first { $0.id == id } }
        return topics + catchAll
    }
}
