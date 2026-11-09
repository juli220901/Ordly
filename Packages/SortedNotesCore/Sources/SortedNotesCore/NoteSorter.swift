import Foundation

/// Bestimmt die Kategorie einer Notiz und fängt alle Sonderfälle ab,
/// sodass am Ende immer eine gültige Kategorie herauskommt (oder `nil` für „später“).
public struct NoteSorter: Sendable {
    /// Wie der Vorfilter (`CategoryScorer`) genutzt wird.
    public enum Prefilter: Sendable, Equatable {
        /// Nur die `size` am besten bewerteten Themenkategorien kommen zum Modell.
        case shortlist(size: Int)
        /// Alle Kategorien, die am besten bewerteten zuerst.
        case reorder
    }

    private let classifier: any NoteClassifier
    private let scorer: (any CategoryScorer)?
    private let prefilter: Prefilter

    public init(classifier: any NoteClassifier, scorer: (any CategoryScorer)? = nil, prefilter: Prefilter = .reorder) {
        self.classifier = classifier
        self.scorer = scorer
        self.prefilter = prefilter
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
        let candidateIDs = Set(candidates.map(\.id))
        let examples = ExampleSelection.relevant(examples.filter { candidateIDs.contains($0.categoryID) }, to: text)

        if let scorer {
            let scores = await scorer.scores(for: text, among: candidates, examples: examples)
            candidates = Self.apply(prefilter, to: candidates, scores: scores)
        }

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

    static func apply(_ prefilter: Prefilter, to categories: [NoteCategory], scores: [String: Double]) -> [NoteCategory] {
        guard !scores.isEmpty else { return categories }
        switch prefilter {
        case .shortlist(let size):
            return CategoryShortlist.candidates(from: categories, scores: scores, size: size)
        case .reorder:
            // Stabil sortieren: gleiche Bewertung behält die bisherige Reihenfolge.
            return categories.enumerated()
                .sorted { lhs, rhs in
                    let a = scores[lhs.element.id, default: -.infinity]
                    let b = scores[rhs.element.id, default: -.infinity]
                    return a != b ? a > b : lhs.offset < rhs.offset
                }
                .map(\.element)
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
