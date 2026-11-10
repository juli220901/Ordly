import Foundation

// Feature I21: Neue Kategorie vorschlagen, wenn sich in „Sonstiges“ ähnliche
// Notizen sammeln.

public struct CategorySuggestion: Equatable, Sendable {
    public let name: String
    public let hint: String
    /// Indizes der Notizen (in der übergebenen Liste), die in die neue Kategorie passen.
    public let noteIndices: [Int]

    public init(name: String, hint: String, noteIndices: [Int]) {
        self.name = name
        self.hint = hint
        self.noteIndices = noteIndices
    }
}

/// Schlägt eine Kategorie für eine Gruppe von Notizen vor, z. B. per Sprachmodell.
public protocol CategorySuggester: Sendable {
    /// `nil`, wenn die Notizen keine Gemeinsamkeit haben.
    func suggestCategory(for notes: [String], existing: [NoteCategory]) async throws -> CategorySuggestion?
}

public enum CategorySuggestionRules {
    /// Erst ab so vielen Notizen in „Sonstiges“ wird nach einem Vorschlag gesucht.
    public static let minimumNotes = 5
    /// So viele neue Notizen müssen nach einem abgelehnten Vorschlag dazukommen.
    public static let notesAfterDismissal = 5
    /// Höchstens so viele Notizen gehen an das Modell.
    public static let maximumNotes = 15

    public static func shouldSuggest(otherCount: Int, dismissedAtCount: Int?) -> Bool {
        otherCount >= minimumNotes && otherCount >= (dismissedAtCount ?? 0) + notesAfterDismissal
    }

    /// Bereinigt einen Vorschlag: sinnvoller Name, nicht schon vorhanden (auch nicht
    /// ähnlich, siehe `overlaps`), mindestens zwei gültige Notizen.
    public static func validated(
        _ suggestion: CategorySuggestion?,
        noteCount: Int,
        existing: [NoteCategory]
    ) -> CategorySuggestion? {
        guard let suggestion else { return nil }
        let name = suggestion.name.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        guard (2...30).contains(name.count),
              name.lowercased() != CategoryCatalog.other.name.lowercased(),
              !existing.contains(where: { overlaps(name, $0.name) }) else {
            return nil
        }
        var seen = Set<Int>()
        let indices = suggestion.noteIndices.filter { (0..<noteCount).contains($0) && seen.insert($0).inserted }
        guard indices.count >= 2 else { return nil }
        let hint = suggestion.hint.trimmingCharacters(in: .whitespacesAndNewlines)
        return CategorySuggestion(name: name, hint: hint.isEmpty ? name : hint, noteIndices: indices)
    }

    /// Zwei Kategorienamen teilen ein Wort, auch in zusammengesetzten Wörtern:
    /// „Ideen & Projekte“ überschneidet sich mit „Business-Ideen“ und „Projektideen“
    /// (Beispiele aus der Zeit vor dem Zusammenlegen).
    /// Das kleine Modell hält sich nicht an „keine vorhandene Kategorie“ und benennt
    /// bestehende Kategorien sonst einfach um.
    static func overlaps(_ name: String, _ existing: String) -> Bool {
        let a = name.lowercased()
        let b = existing.lowercased()
        guard a != b else { return true }
        return ExampleSelection.stems(of: a).contains(where: b.contains)
            || ExampleSelection.stems(of: b).contains(where: a.contains)
    }
}

/// Anweisungen und Eingabe für einen Kategorie-Vorschlag.
public struct CategorySuggestionPrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(notes: [String], existing: [NoteCategory]) {
        instructions = """
        Du hilfst, persönliche Notizen zu ordnen. Die folgenden Notizen passen in keine \
        vorhandene Kategorie. Finde, wenn möglich, ein gemeinsames Thema für mindestens zwei \
        davon und schlage eine neue Kategorie vor: einen kurzen Namen (ein bis drei Wörter), \
        eine kurze Beschreibung, was hineingehört, und die Nummern der passenden Notizen. \
        Wenn es kein gemeinsames Thema gibt, lass den Namen leer. Der Name darf keiner \
        vorhandenen Kategorie entsprechen und keine Wörter aus ihren Namen enthalten. \
        Passt das Thema zu einer vorhandenen Kategorie, lass den Namen ebenfalls leer.

        Vorhandene Kategorien: \(existing.map(\.name).joined(separator: ", "))
        """
        text = "Notizen:\n" + notes.prefix(CategorySuggestionRules.maximumNotes).enumerated().map { index, note in
            "\(index + 1). \(note.split(whereSeparator: \.isNewline).joined(separator: " ").prefix(200))"
        }.joined(separator: "\n")
    }
}
