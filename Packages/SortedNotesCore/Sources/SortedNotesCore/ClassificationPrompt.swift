/// Anweisungen und Eingabe für das Sprachmodell.
public struct ClassificationPrompt: Sendable, Equatable {
    /// Das On-Device-Modell hat ein kleines Kontextfenster, lange Notizen werden gekürzt.
    public static let maxNoteLength = 1500

    public let instructions: String
    public let text: String

    public init(note: String, categories: [NoteCategory]) {
        instructions = """
        Du sortierst kurze persönliche Notizen in Kategorien. \
        Wähle genau eine Kategorie aus der Liste und antworte nur mit ihrer ID. \
        Wenn keine Kategorie eindeutig passt, antworte mit „\(CategoryCatalog.otherID)“.
        """

        let list = categories
            .map { "- \($0.id): \($0.name) (\($0.hint))" }
            .joined(separator: "\n")

        text = """
        Kategorien:
        \(list)

        Notiz:
        \"\"\"
        \(note.prefix(Self.maxNoteLength))
        \"\"\"
        """
    }
}
