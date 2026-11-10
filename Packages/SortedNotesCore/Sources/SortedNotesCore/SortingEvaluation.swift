import Foundation


/// Lässt einen `NoteClassifier` über `SortingTestSet` laufen und wertet aus,
/// wie viele Notizen richtig einsortiert wurden.
public struct SortingEvaluation: Sendable {
    public struct Result: Hashable, Sendable {
        public let testCase: SortingTestCase
        /// Antwort des Klassifizierers, `nil` bei einem Fehler.
        public let answer: String?
        public let isCorrect: Bool
        /// Feature F5: Alternative für die Rückfrage.
        public let alternative: String?
        /// Die Alternative ist richtig: Die Rückfrage hätte den Fehler behoben.
        public let alternativeIsCorrect: Bool
        /// Feature I35: Vorschläge, wenn die Notiz vorsichtig nach „Sonstiges“ kam.
        public var suggestions: [String]? = nil
        /// Einer der Vorschläge ist richtig: Ein Tipp hätte die Notiz richtig einsortiert.
        public var suggestionIsCorrect = false
    }

    public let results: [Result]
    public let categories: [NoteCategory]

    public var correctCount: Int { results.filter(\.isCorrect).count }

    public var accuracy: Double {
        results.isEmpty ? 0 : Double(correctCount) / Double(results.count)
    }

    public var failures: [Result] { results.filter { !$0.isCorrect } }

    /// Feature F5: Wie gut trifft die Rückfrage? `asked`: mit Alternative,
    /// `rescued`: falsch, aber Alternative richtig, `needless`: richtig und trotzdem gefragt.
    public var askSummary: (asked: Int, rescued: Int, needless: Int) {
        let asked = results.filter { $0.alternative != nil }
        return (
            asked.count,
            asked.filter { !$0.isCorrect && $0.alternativeIsCorrect }.count,
            asked.filter(\.isCorrect).count
        )
    }

    /// Feature I35: `parked`: vorsichtig nach „Sonstiges“ gelegt, obwohl eine andere Kategorie
    /// richtig wäre, `rescued`: davon mit richtigem Vorschlag.
    public var cautionSummary: (parked: Int, rescued: Int) {
        let parked = results.filter { $0.suggestions != nil && !$0.isCorrect }
        return (parked.count, parked.filter(\.suggestionIsCorrect).count)
    }

    /// Trefferquote pro erwarteter Kategorie (bei den aktiven Kategorien).
    public var perCategory: [(categoryID: String, correct: Int, total: Int)] {
        let active = Set(categories.map(\.id))
        let grouped = Dictionary(grouping: results) { $0.testCase.primaryID(activeIDs: active) }
        return categories.compactMap { category in
            guard let group = grouped[category.id] else { return nil }
            return (category.id, group.filter(\.isCorrect).count, group.count)
        }
    }

    public init(results: [Result], categories: [NoteCategory]) {
        self.results = results
        self.categories = categories
    }

    /// Sortiert alle Testnotizen. `progress` wird nach jeder Notiz aufgerufen.
    public static func run(
        _ classifier: some NoteClassifier,
        categories: [NoteCategory] = CategoryCatalog.all,
        cases: [SortingTestCase] = SortingTestSet.cases,
        examples: [SortingExample] = [],
        scorer: (any CategoryScorer)? = nil,
        prefilter: NoteSorter.Prefilter = .reorder,
        withAlternative: Bool = false,
        cautious: Bool = false,
        progress: @Sendable (Result, Int) -> Void = { _, _ in }
    ) async -> SortingEvaluation {
        let active = Set(categories.map(\.id))
        let sorter = NoteSorter(classifier: classifier, scorer: scorer, prefilter: prefilter)
        var results: [Result] = []
        for (index, testCase) in cases.enumerated() {
            // Wie in der App: Fehler des Modells ergeben „Sonstiges“, `nil` heißt „nicht verfügbar“.
            let decision = await sorter.decision(
                for: testCase.text, among: categories, examples: examples, withAlternative: withAlternative,
                cautious: cautious
            )
            let accepted = testCase.acceptedIDs(activeIDs: active)
            let result = Result(
                testCase: testCase,
                answer: decision?.categoryID,
                isCorrect: decision.map { accepted.contains($0.categoryID) } ?? false,
                alternative: decision?.alternativeID,
                alternativeIsCorrect: decision?.alternativeID.map(accepted.contains) ?? false,
                suggestions: decision?.suggestionIDs,
                suggestionIsCorrect: decision?.suggestionIDs?.contains(where: accepted.contains) ?? false
            )
            results.append(result)
            progress(result, index + 1)
        }
        return SortingEvaluation(results: results, categories: categories)
    }

    /// Lesbarer Bericht auf Deutsch.
    public func report() -> String {
        func percent(_ value: Double) -> String { "\(Int((value * 100).rounded())) %" }
        func name(_ id: String?) -> String {
            guard let id else { return "nicht verfügbar" }
            return CategoryCatalog.category(withID: id)?.name ?? id
        }

        var lines = [
            "Richtig: \(correctCount) von \(results.count) (\(percent(accuracy)))",
            "Aktive Kategorien: \(categories.count)",
            "",
            "Pro Kategorie:",
        ]
        let ask = askSummary
        if ask.asked > 0 {
            let failures = results.count - correctCount
            lines.insert(contentsOf: [
                "Rückfrage bei \(ask.asked) Notizen: \(ask.rescued) von \(failures) Fehlern abgefangen, \(ask.needless) unnötig",
                "Richtig nach Rückfrage: \(correctCount + ask.rescued) von \(results.count) (\(percent(Double(correctCount + ask.rescued) / Double(results.count))))",
            ], at: 2)
        }
        let caution = cautionSummary
        if results.contains(where: { $0.suggestions != nil }) {
            lines.insert(
                "Vorsichtig nach Sonstiges: \(caution.parked) Notizen, davon \(caution.rescued) mit richtigem Vorschlag",
                at: 2
            )
        }
        for entry in perCategory.sorted(by: { Double($0.correct) / Double($0.total) < Double($1.correct) / Double($1.total) }) {
            let mark = entry.correct == entry.total ? "  " : "! "
            lines.append("\(mark)\(name(entry.categoryID)): \(entry.correct)/\(entry.total)")
        }
        if !failures.isEmpty {
            let active = Set(categories.map(\.id))
            lines += ["", "Falsch einsortiert:"]
            for failure in failures {
                let expected = name(failure.testCase.primaryID(activeIDs: active))
                lines.append("- „\(failure.testCase.text)“: \(name(failure.answer)) statt \(expected)")
            }
        }
        return lines.joined(separator: "\n")
    }
}
