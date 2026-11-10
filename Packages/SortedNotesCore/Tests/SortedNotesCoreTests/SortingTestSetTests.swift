import Testing
@testable import SortedNotesCore

struct SortingTestSetTests {
    @Test func allCategoryIDsExist() {
        let ids = Set(CategoryCatalog.all.map(\.id))
        for testCase in SortingTestSet.cases {
            #expect(ids.contains(testCase.expected), "\(testCase.text)")
            for id in testCase.alsoAccepted {
                #expect(ids.contains(id), "\(testCase.text)")
            }
        }
    }

    @Test func everyCategoryHasSeveralNotes() {
        let counts = Dictionary(grouping: SortingTestSet.cases, by: \.expected).mapValues(\.count)
        for category in CategoryCatalog.all {
            #expect(counts[category.id, default: 0] >= 5, "\(category.id)")
        }
    }

    @Test func notesAreUnique() {
        let texts = SortingTestSet.cases.map(\.text)
        #expect(Set(texts).count == texts.count)
    }

    @Test func inactiveCategoryFallsBackToOther() {
        let testCase = SortingTestCase("Zahnarzt Dienstag", "termine", alsoAccepted: ["gesundheit"])
        #expect(testCase.acceptedIDs(activeIDs: ["termine", "gesundheit"]) == ["termine", "gesundheit"])
        #expect(testCase.acceptedIDs(activeIDs: ["gesundheit"]) == ["gesundheit"])
        #expect(testCase.primaryID(activeIDs: ["gesundheit"]) == "gesundheit")
        #expect(testCase.acceptedIDs(activeIDs: ["einkauf"]) == [CategoryCatalog.otherID])
    }

    @Test func evaluationCountsCorrectAnswers() async {
        struct Fixed: NoteClassifier {
            func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
                note.contains("Milch") ? "Einkaufsliste" : "todo"
            }
        }
        let cases = [
            SortingTestCase("Milch holen", "einkauf"),
            SortingTestCase("Müll rausbringen", "todo"),
            SortingTestCase("Dune schauen", "filme"),
        ]
        let evaluation = await SortingEvaluation.run(Fixed(), cases: cases)
        #expect(evaluation.correctCount == 2)
        #expect(evaluation.failures.map(\.testCase.text) == ["Dune schauen"])
        #expect(evaluation.report().contains("Richtig: 2 von 3"))
    }
}

struct SortingHoldoutTests {
    @Test func holdoutIsSeparateAndValid() {
        let ids = Set(CategoryCatalog.all.map(\.id))
        let devTexts = Set(SortingTestSet.cases.map(\.text))
        for testCase in SortingTestSet.holdout {
            #expect(ids.contains(testCase.expected), "\(testCase.text)")
            #expect(testCase.alsoAccepted.allSatisfy(ids.contains), "\(testCase.text)")
            #expect(!devTexts.contains(testCase.text), "\(testCase.text)")
        }
        let covered = Set(SortingTestSet.holdout.map(\.expected))
        #expect(covered == ids)
    }
}

struct ExampleSelectionTests {
    let examples = [
        SortingExample(text: "Pfandflaschen wegbringen", categoryID: "todo"),
        SortingExample(text: "Abo-Box für Snacks", categoryID: "business"),
        SortingExample(text: "Bananen und Milch", categoryID: "einkauf"),
    ]

    @Test func keepsOnlySimilarExamples() {
        let selected = ExampleSelection.relevant(examples, to: "Pfandflasche zum Supermarkt")
        #expect(selected.map(\.categoryID) == ["todo"])
    }

    @Test func noSimilarityMeansNoExamples() {
        #expect(ExampleSelection.relevant(examples, to: "Dune schauen").isEmpty)
    }

    @Test func stemsIgnoreShortAndFillerWords() {
        #expect(ExampleSelection.stems(of: "Noch eine Banane und Bananen") == ["banan"])
    }

    @Test func sorterPassesOnlyRelevantExamples() async {
        final class Recorder: NoteClassifier, @unchecked Sendable {
            var received: [SortingExample] = []
            func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
                received = examples
                return "einkauf"
            }
        }
        let recorder = Recorder()
        let sorter = NoteSorter(classifier: recorder)
        _ = await sorter.categoryID(for: "Bananen kaufen", among: CategoryCatalog.all, examples: examples)
        #expect(recorder.received.map(\.categoryID) == ["einkauf"])
    }
}

struct AskWhenUnsureTests {
    /// Antwortet mit der ersten Kategorie der Liste, wie ein stark positionsabhängiges Modell.
    struct FirstInList: NoteClassifier {
        func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
            categories.first { $0.id != CategoryCatalog.otherID }?.id ?? CategoryCatalog.otherID
        }
    }

    struct Always: NoteClassifier {
        let id: String
        func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String { id }
    }

    let categories = CategoryConfiguration(selectedIDs: ["filme", "buecher"]).activeCategories

    @Test func unstableAnswerOffersAlternative() async {
        let decision = await NoteSorter(classifier: FirstInList())
            .decision(for: "Der Schwarm", among: categories, withAlternative: true)
        #expect(decision?.categoryID == "filme")
        #expect(decision?.alternativeID == "buecher")
    }

    @Test func stableAnswerHasNoAlternative() async {
        let decision = await NoteSorter(classifier: Always(id: "buecher"))
            .decision(for: "Der Schwarm", among: categories, withAlternative: true)
        #expect(decision == NoteSorter.Decision(categoryID: "buecher"))
    }

    @Test func noAlternativeWhenNotAsked() async {
        let decision = await NoteSorter(classifier: FirstInList())
            .decision(for: "Der Schwarm", among: categories)
        #expect(decision?.alternativeID == nil)
    }

    @Test func otherIsNeverOfferedAsAlternative() async {
        struct OtherWhenReversed: NoteClassifier {
            func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
                categories.first?.id == CategoryCatalog.otherID ? CategoryCatalog.otherID : "filme"
            }
        }
        let decision = await NoteSorter(classifier: OtherWhenReversed())
            .decision(for: "Der Schwarm", among: categories, withAlternative: true)
        #expect(decision == NoteSorter.Decision(categoryID: "filme"))
    }
    // MARK: Feature I35

    @Test func strictKeepsStableTopic() async {
        let decision = await NoteSorter(classifier: Always(id: "buecher"))
            .decision(for: "Der Schwarm", among: categories, strict: true)
        #expect(decision == NoteSorter.Decision(categoryID: "buecher"))
    }

    @Test func strictSendsUnstableAnswerToOtherWithSuggestions() async {
        let decision = await NoteSorter(classifier: FirstInList())
            .decision(for: "Der Schwarm", among: categories, strict: true)
        #expect(decision?.categoryID == CategoryCatalog.otherID)
        #expect(decision?.suggestionIDs == ["filme", "buecher"])
    }

    @Test func strictAsksWithoutOtherWhenModelChoosesOther() async {
        struct OtherUnlessMissing: NoteClassifier {
            func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
                categories.contains { $0.id == CategoryCatalog.otherID } ? CategoryCatalog.otherID : categories[0].id
            }
        }
        let decision = await NoteSorter(classifier: OtherUnlessMissing())
            .decision(for: "python3 -m venv .venv", among: categories, strict: true)
        #expect(decision?.categoryID == CategoryCatalog.otherID)
        #expect(decision?.suggestionIDs == ["filme", "buecher"])
    }

    @Test func strictPassesSuggestionsThroughAssignments() async {
        let assignments = await NoteSorter(classifier: FirstInList())
            .assignments(for: "Der Schwarm", among: categories, splitter: nil, strict: true)
        #expect(assignments?.first?.categoryID == CategoryCatalog.otherID)
        #expect(assignments?.first?.suggestionIDs == ["filme", "buecher"])
    }
}
