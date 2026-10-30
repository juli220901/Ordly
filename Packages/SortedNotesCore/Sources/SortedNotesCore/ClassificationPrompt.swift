/// Anweisungen und Eingabe für das Sprachmodell.
public struct ClassificationPrompt: Sendable, Equatable {
    /// Das On-Device-Modell hat ein kleines Kontextfenster, lange Notizen werden gekürzt.
    public static let maxNoteLength = 1500

    public let instructions: String
    public let text: String

    public init(note: String, categories: [NoteCategory], examples: [SortingExample] = []) {
        instructions = """
        Du sortierst kurze persönliche Notizen in Kategorien. \
        Wähle genau eine Kategorie aus der Liste und antworte nur mit ihrer ID. \
        Wenn keine Kategorie eindeutig passt, antworte mit „\(CategoryCatalog.otherID)“.
        """

        let list = categories
            .map { "- \($0.id): \($0.name) (\($0.hint))" }
            .joined(separator: "\n")

        let ids = Set(categories.map(\.id))
        let exampleLines = examples
            .filter { ids.contains($0.categoryID) }
            .map { "- „\($0.text)“ → \($0.categoryID)" }
        let exampleBlock = exampleLines.isEmpty
            ? ""
            : "\n\nSo habe ich früher selbst sortiert:\n" + exampleLines.joined(separator: "\n")

        text = """
        Kategorien:
        \(list)\(exampleBlock)

        Notiz:
        \"\"\"
        \(note.prefix(Self.maxNoteLength))
        \"\"\"
        """
    }
}
