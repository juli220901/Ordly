import Foundation

/// Bestimmt die Kategorie einer Notiz und fängt alle Sonderfälle ab,
/// sodass am Ende immer eine gültige Kategorie herauskommt (oder `nil` für „später“).
public struct NoteSorter: Sendable {
    private let classifier: any NoteClassifier

    public init(classifier: any NoteClassifier) {
        self.classifier = classifier
    }

    /// Liefert die ID einer der übergebenen Kategorien oder „Sonstiges“.
    /// `nil` heißt: Das Modell ist gerade nicht verfügbar, später erneut versuchen.
    public func categoryID(
        for note: String,
        among categories: [NoteCategory],
        examples: [SortingExample] = []
    ) async -> String? {
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        var candidates = categories.filter { $0.id != CategoryCatalog.otherID }
        guard !text.isEmpty, !candidates.isEmpty else { return CategoryCatalog.otherID }
        candidates.append(CategoryCatalog.other)

        do {
            let answer = try await classifier.classify(text, among: candidates, examples: examples)
            return Self.resolve(answer, among: candidates)
        } catch ClassificationError.temporarilyUnavailable {
            return nil
        } catch is CancellationError {
            return nil
        } catch {
            return CategoryCatalog.otherID
        }
    }

    /// Ordnet die Modellantwort einer Kategorie zu: per ID oder Name, sonst „Sonstiges“.
    static func resolve(_ answer: String, among categories: [NoteCategory]) -> String {
        let normalized = answer
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            .lowercased()
        let match = categories.first { $0.id == normalized || $0.name.lowercased() == normalized }
        return match?.id ?? CategoryCatalog.otherID
    }
}
