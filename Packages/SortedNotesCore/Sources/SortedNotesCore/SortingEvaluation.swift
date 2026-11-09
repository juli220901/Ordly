import Foundation


/// Lässt einen `NoteClassifier` über `SortingTestSet` laufen und wertet aus,
/// wie viele Notizen richtig einsortiert wurden.
public struct SortingEvaluation: Sendable {
    public struct Result: Hashable, Sendable {
        public let testCase: SortingTestCase
        /// Antwort des Klassifizierers, `nil` bei einem Fehler.
        public let answer: String?
        public let isCorrect: Bool
    }

    public let results: [Result]
    public let categories: [NoteCategory]

    public var correctCount: Int { results.filter(\.isCorrect).count }

    public var accuracy: Double {
        results.isEmpty ? 0 : Double(correctCount) / Double(results.count)
    }

    public var failures: [Result] { results.filter { !$0.isCorrect } }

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
        progress: @Sendable (Result, Int) -> Void = { _, _ in }
    ) async -> SortingEvaluation {
        let active = Set(categories.map(\.id))
        let sorter = NoteSorter(classifier: classifier, scorer: scorer, prefilter: prefilter)
        var results: [Result] = []
        for (index, testCase) in cases.enumerated() {
            // Wie in der App: Fehler des Modells ergeben „Sonstiges“, `nil` heißt „nicht verfügbar“.
            let resolved = await sorter.categoryID(for: testCase.text, among: categories, examples: examples)
            let result = Result(
                testCase: testCase,
                answer: resolved,
                isCorrect: resolved.map(testCase.acceptedIDs(activeIDs: active).contains) ?? false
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
