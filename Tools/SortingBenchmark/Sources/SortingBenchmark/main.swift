import Foundation
import FoundationModels
import SortedNotesCore

// Aufruf:
//   swift run --package-path Tools/SortingBenchmark -c release [alle|standard] [--pruefset] [--nur <id>]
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

// `--pruefset`: das zurückgehaltene Prüfset statt des Entwicklungssets.
var cases = arguments.contains("--pruefset") ? SortingTestSet.holdout : SortingTestSet.cases
if let index = arguments.firstIndex(of: "--nur"), index + 1 < arguments.count {
    cases = cases.filter { $0.expected == arguments[index + 1] }
}

let total = cases.count
let start = Date()
let evaluation = await SortingEvaluation.run(
    FoundationModelsClassifier(),
    categories: categories,
    cases: cases
) { result, done in
    let mark = result.isCorrect ? "✓" : "✗"
    print("[\(done)/\(total)] \(mark) \(result.answer ?? "nicht verfügbar") ← \(result.testCase.text)")
}

print("")
print(evaluation.report())
print("")
print("Dauer: \(Int(Date().timeIntervalSince(start))) s")
