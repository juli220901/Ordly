import Testing
@testable import SortedNotesCore

/// Gibt eine feste Antwort zurück oder wirft einen Fehler und merkt sich die Aufrufe.
private final class StubClassifier: NoteClassifier, @unchecked Sendable {
    let result: Result<String, any Error>
    private(set) var receivedCategories: [[NoteCategory]] = []

    init(_ result: Result<String, any Error>) {
        self.result = result
    }

    func classify(
        _ note: String,
        among categories: [NoteCategory],
        examples: [SortingExample]
    ) async throws -> String {
        receivedCategories.append(categories)
        return try result.get()
    }
}

private struct SomeError: Error {}

struct NoteSorterTests {
    let categories = CategoryConfiguration(selectedIDs: ["einkauf", "filme"]).activeCategories

    @Test func returnsTheClassifiedCategory() async {
        let sorter = NoteSorter(classifier: StubClassifier(.success("filme")))
        #expect(await sorter.categoryID(for: "Dune 3 schauen", among: categories) == "filme")
    }

    @Test func acceptsNamesAndSloppyAnswers() async {
        let byName = NoteSorter(classifier: StubClassifier(.success("Einkaufsliste")))
        #expect(await byName.categoryID(for: "Milch", among: categories) == "einkauf")

        let sloppy = NoteSorter(classifier: StubClassifier(.success("  \"Filme\".\n")))
        #expect(await sloppy.categoryID(for: "Dune", among: categories) == "filme")
    }

    @Test func rejectedContentGoesToOtherWithReason() async {
        let sorter = NoteSorter(classifier: StubClassifier(.failure(ClassificationError.contentRejected)))
        let decision = await sorter.decision(for: "derber Text", among: categories)
        #expect(decision?.categoryID == "sonstiges")
        #expect(decision?.failure?.contains("Inhaltsfilter") == true)
    }

    @Test func otherErrorsGoToOtherWithReason() async {
        let sorter = NoteSorter(classifier: StubClassifier(.failure(SomeError())))
        let assignments = await sorter.assignments(for: "Milch", among: categories, splitter: nil)
        #expect(assignments?.first?.categoryID == "sonstiges")
        #expect(assignments?.first?.failure != nil)
    }

    @Test func answerWithoutErrorHasNoReason() async {
        let sorter = NoteSorter(classifier: StubClassifier(.success("filme")))
        #expect(await sorter.decision(for: "Dune", among: categories)?.failure == nil)
    }

    @Test func findsCategoryNameInFreeAnswer() {
        let categories = [
            NoteCategory(id: "texte", name: "Texte", symbol: "doc", hint: ""),
            NoteCategory(id: "rap", name: "Rap-Texte", symbol: "music.mic", hint: ""),
            CategoryCatalog.other,
        ]
        #expect(ClassificationPrompt.categoryName(in: "Die passende Kategorie ist „Rap-Texte“.", among: categories) == "Rap-Texte")
        #expect(ClassificationPrompt.categoryName(in: "texte", among: categories) == "Texte")
        #expect(ClassificationPrompt.categoryName(in: "Keine Ahnung", among: categories) == nil)
    }

    @Test func unknownAnswerFallsBackToOther() async {
        let sorter = NoteSorter(classifier: StubClassifier(.success("reisen")))
        #expect(await sorter.categoryID(for: "Nach Rom fliegen", among: categories) == "sonstiges")
    }

    @Test func emptyNoteGoesToOtherWithoutAskingTheModel() async {
        let classifier = StubClassifier(.success("filme"))
        let sorter = NoteSorter(classifier: classifier)
        #expect(await sorter.categoryID(for: "  \n ", among: categories) == "sonstiges")
        #expect(classifier.receivedCategories.isEmpty)
    }

    @Test func onlyOtherSelectedSkipsTheModel() async {
        let classifier = StubClassifier(.success("filme"))
        let sorter = NoteSorter(classifier: classifier)
        #expect(await sorter.categoryID(for: "Irgendwas", among: [CategoryCatalog.other]) == "sonstiges")
        #expect(classifier.receivedCategories.isEmpty)
    }

    @Test func otherIsOfferedExactlyOnceAndLast() async {
        let classifier = StubClassifier(.success("filme"))
        let sorter = NoteSorter(classifier: classifier)
        let withoutOther = categories.filter { $0 != CategoryCatalog.other }
        _ = await sorter.categoryID(for: "Dune", among: withoutOther)
        #expect(classifier.receivedCategories.first?.map(\.id) == ["einkauf", "filme", "sonstiges"])
    }

    @Test func unavailableModelMeansTryAgainLater() async {
        let sorter = NoteSorter(classifier: StubClassifier(.failure(ClassificationError.temporarilyUnavailable)))
        #expect(await sorter.categoryID(for: "Milch", among: categories) == nil)
    }

    @Test func otherErrorsFallBackToOther() async {
        let sorter = NoteSorter(classifier: StubClassifier(.failure(SomeError())))
        #expect(await sorter.categoryID(for: "Milch", among: categories) == "sonstiges")
    }
}

private struct StubSplitter: NoteSplitter {
    let result: Result<[String], any Error>

    func segments(of note: String) async throws -> [String] {
        try result.get()
    }
}

/// Ordnet anhand von Stichwörtern zu, um das Aufteilen ohne Modell zu testen.
private struct KeywordClassifier: NoteClassifier {
    func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
        if note.contains("Milch") || note.contains("Eier") { return "einkauf" }
        if note.contains("Dune") { return "filme" }
        return "sonstiges"
    }
}

struct NoteSplittingTests {
    let categories = CategoryConfiguration(selectedIDs: ["einkauf", "filme"]).activeCategories
    let sorter = NoteSorter(classifier: KeywordClassifier())
    let note = "Milch und Eier kaufen, außerdem Dune 3 anschauen"

    @Test func splitsIntoCategories() async {
        let splitter = StubSplitter(result: .success(["Milch und Eier kaufen", "außerdem Dune 3 anschauen"]))
        let result = await sorter.assignments(for: note, among: categories, splitter: splitter)
        #expect(result == [
            Assignment(text: "Milch und Eier kaufen", categoryID: "einkauf"),
            Assignment(text: "außerdem Dune 3 anschauen", categoryID: "filme"),
        ])
    }

    @Test func segmentsOfTheSameCategoryKeepTheOriginalNote() async {
        let shopping = "Milch und Eier kaufen heute Abend"
        let splitter = StubSplitter(result: .success(["Milch und", "Eier kaufen heute Abend"]))
        #expect(await sorter.assignments(for: shopping, among: categories, splitter: splitter)
                == [Assignment(text: shopping, categoryID: "einkauf")])
    }

    @Test func groupsSegmentsByCategory() async {
        let splitter = StubSplitter(result: .success(["Milch kaufen", "Dune 3 anschauen", "Eier kaufen"]))
        let result = await sorter.assignments(for: "Milch kaufen, Dune 3 anschauen, Eier kaufen", among: categories, splitter: splitter)
        #expect(result == [
            Assignment(text: "Milch kaufen\nEier kaufen", categoryID: "einkauf"),
            Assignment(text: "Dune 3 anschauen", categoryID: "filme"),
        ])
    }

    @Test func losingContentPreventsSplitting() async {
        let splitter = StubSplitter(result: .success(["Milch", "Dune"]))
        let result = await sorter.assignments(for: note, among: categories, splitter: splitter)
        #expect(result?.count == 1)
        #expect(result?.first?.text == note)
    }

    @Test func paraphrasedOrPartlyLostSegmentsPreventSplitting() async {
        let paraphrased = StubSplitter(result: .success(["Milch und Eier besorgen", "außerdem Dune 3 anschauen"]))
        #expect(await sorter.assignments(for: note, among: categories, splitter: paraphrased)?.count == 1)

        let long = "Milch und Eier kaufen, außerdem Dune 3 anschauen und danach noch die Fortsetzung"
        let shortened = StubSplitter(result: .success(["Milch und Eier kaufen", "außerdem Dune 3 anschauen"]))
        let result = await sorter.assignments(for: long, among: categories, splitter: shortened)
        #expect(result?.count == 1)
        #expect(result?.first?.text == long)
    }

    @Test func longNotesAreNeverSplit() async {
        let verse = String(repeating: "Ich schreib die Zeilen nachts, Milch im Kühlschrank, Dune im Kopf\n", count: 10)
        let splitter = StubSplitter(result: .success(verse.split(separator: "\n").map(String.init)))
        let result = await sorter.assignments(for: verse, among: categories, splitter: splitter)
        #expect(result?.count == 1)
    }

    @Test func noSplitterOrShortNoteOrErrorClassifiesWhole() async {
        #expect(await sorter.assignments(for: note, among: categories, splitter: nil)?.count == 1)

        let failing = StubSplitter(result: .failure(ClassificationError.temporarilyUnavailable))
        #expect(await sorter.assignments(for: "Milch und Dune", among: categories, splitter: failing)
                == [Assignment(text: "Milch und Dune", categoryID: "einkauf")])

        #expect(await sorter.assignments(for: note, among: categories, splitter: failing) == nil)

        struct Broken: Error {}
        let broken = StubSplitter(result: .failure(Broken()))
        #expect(await sorter.assignments(for: note, among: categories, splitter: broken)?.count == 1)
    }

    @Test func splitPromptContainsTheNote() {
        #expect(SplitPrompt(note: note).text.contains(note))
    }
}

/// Antwortet je nach Reihenfolge der Kategorien und merkt sich die Aufrufe (Feature I35).
private final class OrderClassifier: NoteClassifier, @unchecked Sendable {
    /// Antwort, wenn „Sonstiges“ zur Wahl steht: erste bzw. zweite Abfrage.
    /// Ohne „Sonstiges“ ist die Antwort die erste Kategorie der Liste.
    let answers: [String]
    private(set) var calls: [[String]] = []

    init(_ answers: [String]) {
        self.answers = answers
    }

    func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
        let ids = categories.map(\.id)
        calls.append(ids)
        guard ids.contains(CategoryCatalog.otherID) else { return ids[0] }
        let withOther = calls.filter { $0.contains(CategoryCatalog.otherID) }.count
        return answers[min(withOther, answers.count) - 1]
    }
}

struct CautiousSortingTests {
    let categories = CategoryConfiguration(selectedIDs: ["einkauf", "filme", "auto"]).activeCategories

    @Test func stableAnswerIsKept() async {
        let classifier = OrderClassifier(["filme", "filme"])
        let decision = await NoteSorter(classifier: classifier).decision(for: "Dune", among: categories, cautious: true)
        #expect(decision?.categoryID == "filme")
        #expect(decision?.suggestionIDs == nil)
        #expect(classifier.calls.count == 2)
    }

    @Test func disagreementGoesToOtherWithBothAsSuggestions() async {
        let classifier = OrderClassifier(["auto", "einkauf"])
        let decision = await NoteSorter(classifier: classifier).decision(
            for: "Lichtschalter, Honig, Mehrfachstecker", among: categories, cautious: true
        )
        #expect(decision?.categoryID == "sonstiges")
        #expect(decision?.suggestionIDs == ["auto", "einkauf"])
    }

    @Test func otherInOneOrderAsksAgainWithoutOther() async {
        let classifier = OrderClassifier(["auto", "sonstiges"])
        let decision = await NoteSorter(classifier: classifier).decision(for: "Irgendwas", among: categories, cautious: true)
        #expect(decision?.categoryID == "sonstiges")
        #expect(decision?.suggestionIDs?.first == "auto")
        #expect((decision?.suggestionIDs?.count ?? 0) >= 2)
        #expect(classifier.calls.dropFirst(2).allSatisfy { !$0.contains("sonstiges") })
    }

    @Test func withoutCautionOnlyOneCall() async {
        let classifier = OrderClassifier(["auto", "einkauf"])
        let decision = await NoteSorter(classifier: classifier).decision(for: "Irgendwas", among: categories)
        #expect(decision?.categoryID == "auto")
        #expect(classifier.calls.count == 1)
    }

    @Test func suggestionsNeverContainOtherAndIncludeCorrections() async {
        let classifier = OrderClassifier(["sonstiges"])
        let examples = [SortingExample(text: "Mehrfachstecker kaufen", categoryID: "einkauf")]
        let ids = await NoteSorter(classifier: classifier).suggestions(
            for: "Mehrfachstecker", among: categories, examples: examples
        )
        #expect(ids?.contains("sonstiges") == false)
        #expect(ids?.contains("einkauf") == true)
        #expect((ids?.count ?? 0) <= NoteSorter.maxSuggestions)
    }

    @Test func suggestionsWaitWhileModelIsUnavailable() async {
        let sorter = NoteSorter(classifier: StubClassifier(.failure(ClassificationError.temporarilyUnavailable)))
        #expect(await sorter.suggestions(for: "Milch", among: categories) == nil)
    }

    @Test func promptWithoutOtherHasNoOtherRule() {
        let topics = categories.filter { $0.id != CategoryCatalog.otherID }
        let prompt = ClassificationPrompt(note: "Milch", categories: topics)
        #expect(!prompt.instructions.contains("Sonstiges"))
        #expect(ClassificationPrompt(note: "Milch", categories: categories).instructions.contains("Sonstiges"))
    }
}
