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
