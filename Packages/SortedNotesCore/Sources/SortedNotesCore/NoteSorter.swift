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

    /// Ergebnis: die Kategorie und, wenn erbeten und sinnvoll, eine Alternative für die Rückfrage.
    public struct Decision: Sendable, Equatable {
        public let categoryID: String
        /// Feature F5: zweite passende Kategorie, nie „Sonstiges“ und nie gleich `categoryID`.
        public let alternativeID: String?
        /// Warum die Notiz in „Sonstiges“ gelandet ist, wenn das Modell nicht antworten konnte.
        public let failure: String?

        public init(categoryID: String, alternativeID: String? = nil, failure: String? = nil) {
            self.categoryID = categoryID
            self.alternativeID = alternativeID
            self.failure = failure
        }
    }

    /// Liefert die ID einer der übergebenen Kategorien oder „Sonstiges“.
    /// `nil` heißt: Das Modell ist gerade nicht verfügbar, später erneut versuchen.
    public func categoryID(
        for note: String,
        among categories: [NoteCategory],
        examples: [SortingExample] = []
    ) async -> String? {
        await decision(for: note, among: categories, examples: examples)?.categoryID
    }

    /// Wie `categoryID(for:)`, mit `withAlternative` auch eine Alternative (Feature F5).
    public func decision(
        for note: String,
        among categories: [NoteCategory],
        examples: [SortingExample] = [],
        withAlternative: Bool = false
    ) async -> Decision? {
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)
        var candidates = categories.filter { $0.id != CategoryCatalog.otherID }
        guard !text.isEmpty, !candidates.isEmpty else { return Decision(categoryID: CategoryCatalog.otherID) }
        candidates.append(CategoryCatalog.other)
        let candidateIDs = Set(candidates.map(\.id))
        let examples = ExampleSelection.relevant(examples.filter { candidateIDs.contains($0.categoryID) }, to: text)

        if let scorer {
            let scores = await scorer.scores(for: text, among: candidates, examples: examples)
            candidates = Self.apply(prefilter, to: candidates, scores: scores)
        }

        do {
            let answer = try await classifier.classify(text, among: candidates, examples: examples)
            let id = Self.resolve(answer, among: candidates)
            guard withAlternative else { return Decision(categoryID: id) }

            // Feature F5: Unsicherheit erkennen, indem das Modell ein zweites Mal mit
            // umgekehrter Reihenfolge der Kategorien gefragt wird. Bleibt die Antwort
            // gleich, ist sie stabil; sonst wird die zweite Antwort als Alternative angeboten.
            // (Das Modell selbst eine Alternative nennen zu lassen, war gemessen unbrauchbar.)
            let reversed = try await classifier.classify(text, among: candidates.reversed(), examples: examples)
            let alternative = Self.match(reversed, among: candidates)
            let useful = alternative.flatMap { $0 != id && $0 != CategoryCatalog.otherID ? $0 : nil }
            return Decision(categoryID: id, alternativeID: useful)
        } catch ClassificationError.temporarilyUnavailable {
            return nil
        } catch is CancellationError {
            return nil
        } catch ClassificationError.contentRejected {
            return Decision(categoryID: CategoryCatalog.otherID, failure: "vom Inhaltsfilter von Apple Intelligence abgelehnt")
        } catch {
            return Decision(categoryID: CategoryCatalog.otherID, failure: "Fehler des Sprachmodells: \(error)")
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
        match(answer, among: categories) ?? CategoryCatalog.otherID
    }

    /// ID der Kategorie, deren ID oder Name `answer` ist, sonst `nil`.
    static func match(_ answer: String, among categories: [NoteCategory]) -> String? {
        let normalized = answer
            .trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
            .lowercased()
        return categories.first { $0.id == normalized || $0.name.lowercased() == normalized }?.id
    }
}
