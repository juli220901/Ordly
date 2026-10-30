import Testing
@testable import SortedNotesCore

struct NoteItemSplitterTests {
    @Test func splitsLinesAndRemovesMarkers() {
        let text = """
        - Milch
        • Eier

        1. Brot
        2) Butter
        [ ] Käse
        """
        #expect(NoteItemSplitter.items(from: text) == ["Milch", "Eier", "Brot", "Butter", "Käse"])
    }

    @Test func splitsSingleLineAtCommasAndFinalUnd() {
        #expect(NoteItemSplitter.items(from: "Hafermilch, Eier, Tomaten und Basilikum")
                == ["Hafermilch", "Eier", "Tomaten", "Basilikum"])
        #expect(NoteItemSplitter.items(from: "Spülmittel; Backpapier") == ["Spülmittel", "Backpapier"])
    }

    @Test func keepsSingleThingsAndQuantities() {
        #expect(NoteItemSplitter.items(from: "Salz und Pfeffer") == ["Salz und Pfeffer"])
        #expect(NoteItemSplitter.items(from: "2.5 kg Mehl") == ["2.5 kg Mehl"])
        #expect(NoteItemSplitter.items(from: "  \n ").isEmpty)
    }
}

private struct StubShortener: NoteShortener {
    let result: Result<[String], any Error>

    func essentials(of note: String, in category: NoteCategory) async throws -> [String] {
        try result.get()
    }
}

private struct StubRewriter: NoteRewriter {
    let result: Result<String, any Error>

    func rewrite(_ note: String, style: RewriteStyle, in category: NoteCategory) async throws -> String {
        try result.get()
    }
}

private struct SomeError: Error {}

private func makeProcessor(
    shortener: Result<[String], any Error> = .failure(SomeError()),
    rewriter: Result<String, any Error> = .failure(SomeError())
) -> NoteProcessor {
    NoteProcessor(shortener: StubShortener(result: shortener), rewriter: StubRewriter(result: rewriter))
}

struct NoteProcessorTests {
    let shopping = CategoryCatalog.category(withID: "einkauf")!
    let sentence = "Ich muss noch Milch und zwei Packungen Eier kaufen"

    @Test func shortenedChecklistUsesModelEntries() async {
        let processor = makeProcessor(shortener: .success(["Milch", " 2 Packungen Eier ", ""]))
        let result = await processor.process(sentence, in: shopping, options: .init(display: .checklist, textProcessing: .shortened))
        #expect(result == ProcessedNote(text: "Milch\n2 Packungen Eier", items: ["Milch", "2 Packungen Eier"]))
    }

    @Test func shortenedTextReplacesTheText() async {
        let processor = makeProcessor(shortener: .success(["Dune Teil 3"]))
        let result = await processor.process("Unbedingt Dune Teil 3 schauen", in: shopping, options: .init(textProcessing: .shortened))
        #expect(result == ProcessedNote(text: "Dune Teil 3", items: []))
    }

    @Test func originalChecklistSplitsWithoutModel() async {
        let processor = makeProcessor(shortener: .failure(SomeError()))
        let result = await processor.process("Milch, Eier", in: shopping, options: .init(display: .checklist))
        #expect(result == ProcessedNote(text: "Milch, Eier", items: ["Milch", "Eier"]))
    }

    @Test func modelErrorFallsBackToSplitting() async {
        let processor = makeProcessor(shortener: .failure(SomeError()))
        let result = await processor.process("Milch, Eier", in: shopping, options: .init(display: .checklist, textProcessing: .shortened))
        #expect(result?.items == ["Milch", "Eier"])
    }

    @Test func unavailableModelMeansLater() async {
        let processor = makeProcessor(shortener: .failure(ClassificationError.temporarilyUnavailable))
        let result = await processor.process(sentence, in: shopping, options: .init(textProcessing: .shortened))
        #expect(result == nil)
    }

    @Test func plainOptionsKeepTheNote() async {
        let processor = makeProcessor(shortener: .success(["egal"]))
        let result = await processor.process("  Ein Gedanke \n", in: shopping, options: .init())
        #expect(result == ProcessedNote(text: "Ein Gedanke", items: []))
    }

    @Test func correctedTextReplacesTextAndFeedsTheChecklist() async {
        let result = await makeProcessor(rewriter: .success(" Milch, Eier \n")).process(
            "milch, eir", in: shopping, options: .init(display: .checklist, textProcessing: .corrected)
        )
        #expect(result == ProcessedNote(text: "Milch, Eier", items: ["Milch", "Eier"]))
    }

    @Test func rewriteErrorsKeepTheOriginalUnlessRetryable() async {
        let failed = await makeProcessor(rewriter: .failure(SomeError()))
            .process("ein gedanke", in: shopping, options: .init(textProcessing: .polished))
        #expect(failed == ProcessedNote(text: "ein gedanke", items: []))

        let empty = await makeProcessor(rewriter: .success("  "))
            .process("ein gedanke", in: shopping, options: .init(textProcessing: .corrected))
        #expect(empty?.text == "ein gedanke")

        let later = await makeProcessor(rewriter: .failure(ClassificationError.temporarilyUnavailable))
            .process("ein gedanke", in: shopping, options: .init(textProcessing: .polished))
        #expect(later == nil)
    }

    @Test func rewritePromptsDiffer() {
        let corrected = RewritePrompt(note: "test", style: .corrected, category: shopping)
        let polished = RewritePrompt(note: "test", style: .polished, category: shopping)
        #expect(corrected.instructions != polished.instructions)
        #expect(corrected.text.contains("test") && corrected.text.contains("Einkaufsliste"))
    }

    @Test func shorteningPromptContainsCategoryAndNote() {
        let prompt = ShorteningPrompt(note: sentence, category: shopping)
        #expect(prompt.text.contains("Einkaufsliste"))
        #expect(prompt.text.contains(sentence))
        #expect(prompt.instructions.contains("Mengen"))
    }
}
