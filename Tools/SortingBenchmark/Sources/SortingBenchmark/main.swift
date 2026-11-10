import Foundation
import FoundationModels
import SortedNotesCore

// Aufruf:
//   swift run --package-path Tools/SortingBenchmark -c release [alle|standard] [--pruefset] [--nur <id>]
//     [--vorfilter sortieren|<Anzahl>] [--vorfilter-recall] [--lernen <n>] [--rueckfrage]
//   ... [alle|standard] --text "<Notiz>"   (eine Notiz prüfen, wie beim Import)
// `alle`: alle Kategorien aktiv (Standard), `standard`: Vorauswahl beim ersten Start.
// `FoundationModelsClassifier.swift` ist ein Symlink auf die Datei der App,
// getestet wird also genau derselbe Code.

let arguments = Array(CommandLine.arguments.dropFirst())

if let message = FoundationModelsClassifier.unavailableMessage {
    print(message)
    exit(1)
}

let categories: [NoteCategory]
if arguments.contains("standard") {
    let ids = Set(CategoryCatalog.defaultSelectionIDs)
    categories = CategoryCatalog.selectable.filter { ids.contains($0.id) } + [CategoryCatalog.other]
} else {
    categories = CategoryCatalog.all
}

// `--text`: eine einzelne Notiz prüfen. Zeigt beide Antworten der doppelten Prüfung
// (Feature I35) und die Entscheidung, die die App beim Import treffen würde.
if let index = arguments.firstIndex(of: "--text"), index + 1 < arguments.count {
    let text = arguments[index + 1]
    let classifier = FoundationModelsClassifier()
    let candidates = ClassificationPrompt.ordered(categories)
    func name(_ answer: String) -> String {
        categories.first { $0.id == answer || $0.name.lowercased() == answer.lowercased() }?.name ?? answer
    }
    do {
        let normal = try await classifier.classify(text, among: categories, examples: [])
        let reversed = try await classifier.classify(text, among: Array(categories.reversed()), examples: [])
        print("Normale Reihenfolge:   \(name(normal))")
        print("Umgekehrte Reihenfolge: \(name(reversed))")
    } catch {
        print("Fehler: \(error)")
    }
    let decision = await NoteSorter(classifier: classifier).decision(for: text, among: candidates, strict: true)
    print("Import-Entscheidung:   \(decision.map { name($0.categoryID) } ?? "später erneut")")
    if let suggestions = decision?.suggestionIDs, !suggestions.isEmpty {
        print("Vorschläge:            \(suggestions.map(name).joined(separator: ", "))")
    }
    exit(0)
}

// `--pruefset`: das zurückgehaltene Prüfset statt des Entwicklungssets.
var cases = arguments.contains("--pruefset") ? SortingTestSet.holdout : SortingTestSet.cases
if let index = arguments.firstIndex(of: "--nur"), index + 1 < arguments.count {
    cases = cases.filter { $0.expected == arguments[index + 1] }
}

// `--vorfilter-recall`: Nur den Vorfilter messen (ohne Sprachmodell): Wie oft ist
// eine richtige Themenkategorie unter den besten k?
if arguments.contains("--vorfilter-recall") {
    let topicCases = cases.filter { !ClassificationPrompt.catchAllIDs.contains($0.expected) }
    for kind in [EmbeddingCategoryScorer.Kind.sentence, .contextual] {
        let scorer = EmbeddingCategoryScorer(kind: kind)
        var bestRanks: [Int] = []
        for testCase in topicCases {
            let scores = await scorer.scores(for: testCase.text, among: categories, examples: [])
            let ranks = ([testCase.expected] + testCase.alsoAccepted).compactMap {
                CategoryShortlist.rank(of: $0, in: categories, scores: scores)
            }
            bestRanks.append(ranks.min() ?? Int.max)
        }
        let line = [1, 3, 5, 8, 12].map { k in
            "top\(k): \(Int((Double(bestRanks.filter { $0 < k }.count) / Double(bestRanks.count) * 100).rounded())) %"
        }.joined(separator: "  ")
        print("\(kind): \(line)  (\(topicCases.count) Notizen)")
    }
    exit(0)
}

// `--vorfilter sortieren` oder `--vorfilter <Anzahl>`: Embedding-Vorfilter vor dem Modell.
var scorer: EmbeddingCategoryScorer?
var prefilter = NoteSorter.Prefilter.reorder
if let index = arguments.firstIndex(of: "--vorfilter"), index + 1 < arguments.count {
    scorer = EmbeddingCategoryScorer()
    if let size = Int(arguments[index + 1]) { prefilter = .shortlist(size: size) }
}

let total = cases.count
let start = Date()
let evaluation = await SortingEvaluation.run(
    FoundationModelsClassifier(),
    categories: categories,
    cases: cases,
    scorer: scorer,
    prefilter: prefilter,
    withAlternative: arguments.contains("--rueckfrage")
) { result, done in
    let mark = result.isCorrect ? "✓" : "✗"
    let alternative = result.alternative.map { " (oder \($0)\(result.alternativeIsCorrect ? " ✓" : ""))" } ?? ""
    print("[\(done)/\(total)] \(mark) \(result.answer ?? "nicht verfügbar")\(alternative) ← \(result.testCase.text)")
}

print("")
print(evaluation.report())
print("")
print("Dauer: \(Int(Date().timeIntervalSince(start))) s")

// `--lernen <n>`: Lernen aus Korrekturen (I2) simulieren. Die ersten n Fehlgriffe
// gelten als vom Nutzer korrigiert und gehen als Beispiele in den Prompt, wie in der
// App (`NoteSorter` wählt pro Notiz die ähnlichen aus). Danach werden die übrigen Notizen erneut sortiert.
if let index = arguments.firstIndex(of: "--lernen"), index + 1 < arguments.count,
   let count = Int(arguments[index + 1]) {
    let corrected = evaluation.failures.prefix(count).map(\.testCase)
    let examples = corrected.map {
        SortingExample(text: $0.text, categoryID: $0.primaryID(activeIDs: Set(categories.map(\.id))))
    }
    let remaining = cases.filter { !corrected.contains($0) }
    let before = evaluation.results.filter { !corrected.contains($0.testCase) }

    print("")
    print("Lernen aus Korrekturen mit \(examples.count) Beispielen")
    let after = await SortingEvaluation.run(
        FoundationModelsClassifier(),
        categories: categories,
        cases: remaining,
        examples: examples,
        scorer: scorer,
        prefilter: prefilter
    )
    print("Ohne Beispiele: \(before.filter(\.isCorrect).count) von \(before.count)")
    print("Mit Beispielen: \(after.correctCount) von \(after.results.count) (\(Int((after.accuracy * 100).rounded())) %)")
    let fixed = after.results.filter { r in r.isCorrect && !(before.first { $0.testCase == r.testCase }?.isCorrect ?? true) }.count
    let broken = after.results.filter { r in !r.isCorrect && (before.first { $0.testCase == r.testCase }?.isCorrect ?? false) }.count
    print("Neu richtig: \(fixed), neu falsch: \(broken)")

    // Wiederkehrende Notizen: Wird eine korrigierte Notiz beim nächsten Mal richtig sortiert?
    let repeated = await SortingEvaluation.run(
        FoundationModelsClassifier(),
        categories: categories,
        cases: corrected,
        examples: examples,
        scorer: scorer,
        prefilter: prefilter
    )
    print("Korrigierte Notizen erneut sortiert: \(repeated.correctCount) von \(repeated.results.count) jetzt richtig (vorher 0)")
}

