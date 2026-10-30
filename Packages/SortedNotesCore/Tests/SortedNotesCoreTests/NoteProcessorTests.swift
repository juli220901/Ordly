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

/// Merkt sich, wie das Modell aufgerufen wurde, und liefert feste Antworten.
private final class StubTextModel: NoteShortener, NoteRewriter, @unchecked Sendable {
    let shortened: Result<[String], any Error>
    let correction: Result<String, any Error>
    let polish: Result<PolishedText, any Error>
    private(set) var calls: [String] = []

    init(
        shortened: Result<[String], any Error> = .failure(SomeError()),
        correction: Result<String, any Error> = .failure(SomeError()),
        polish: Result<PolishedText, any Error> = .failure(SomeError())
    ) {
        self.shortened = shortened
        self.correction = correction
        self.polish = polish
    }

    func essentials(of note: String, in category: NoteCategory, correctingSpelling: Bool) async throws -> [String] {
        calls.append("kürzen\(correctingSpelling ? "+korrigieren" : "")")
        return try shortened.get()
    }

    func correct(_ note: String, in category: NoteCategory) async throws -> String {
        calls.append("korrigieren")
        return try correction.get()
    }

    func polish(_ note: String, style: PolishStyle, in category: NoteCategory) async throws -> PolishedText {
        calls.append("ausformulieren:\(style.rawValue)")
        return try polish.get()
    }
}

private struct SomeError: Error {}

private func makeProcessor(
    shortener: Result<[String], any Error> = .failure(SomeError()),
    rewriter: Result<String, any Error> = .failure(SomeError())
) -> NoteProcessor {
    let model = StubTextModel(shortened: shortener, correction: rewriter)
    return NoteProcessor(shortener: model, rewriter: model)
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

    @Test func correctionCombinesWithOriginalAndChecklist() async {
        let result = await makeProcessor(rewriter: .success(" Milch, Eier \n")).process(
            "milch, eir", in: shopping, options: .init(display: .checklist, corrects: true)
        )
        #expect(result == ProcessedNote(text: "Milch, Eier", items: ["Milch", "Eier"]))
    }

    @Test func correctionIsPassedToShortening() async {
        let model = StubTextModel(shortened: .success(["Milch"]))
        let processor = NoteProcessor(shortener: model, rewriter: model)
        _ = await processor.process("milch kaufn", in: shopping, options: .init(textProcessing: .shortened, corrects: true))
        #expect(model.calls == ["kürzen+korrigieren"])
    }

    @Test func polishingUsesTheStyleAndFormatsFields() async {
        let draft = PolishedText(title: "Notiz-App", text: "Sortiert Notizen.", points: ["- KI", "lokal", " "])
        let model = StubTextModel(polish: .success(draft))
        let processor = NoteProcessor(shortener: model, rewriter: model)
        let result = await processor.process(
            "ich hab ne idee", in: shopping, options: .init(textProcessing: .polished, polishStyle: .bullets)
        )
        #expect(model.calls == ["ausformulieren:bullets"])
        #expect(result == ProcessedNote(text: "Notiz-App\nSortiert Notizen.\n• KI\n• lokal", items: []))
    }

    @Test func rewriteErrorsKeepTheOriginalUnlessRetryable() async {
        let failed = await makeProcessor(rewriter: .failure(SomeError()))
            .process("ein gedanke", in: shopping, options: .init(corrects: true))
        #expect(failed == ProcessedNote(text: "ein gedanke", items: []))

        let empty = await makeProcessor(rewriter: .success("  "))
            .process("ein gedanke", in: shopping, options: .init(corrects: true))
        #expect(empty?.text == "ein gedanke")

        let later = await makeProcessor(rewriter: .failure(ClassificationError.temporarilyUnavailable))
            .process("ein gedanke", in: shopping, options: .init(corrects: true))
        #expect(later == nil)

        let emptyPolish = StubTextModel(polish: .success(PolishedText()))
        let polished = await NoteProcessor(shortener: emptyPolish, rewriter: emptyPolish)
            .process("ein gedanke", in: shopping, options: .init(textProcessing: .polished))
        #expect(polished?.text == "ein gedanke")
    }

    @Test func formattingSkipsEmptyParts() {
        #expect(PolishedText(text: "Nur ein Satz.").formatted == "Nur ein Satz.")
        #expect(PolishedText(title: "Titel", points: ["• a", "2. b"]).formatted == "Titel\n• a\n• b")
        #expect(PolishedText().formatted.isEmpty)
    }

    @Test func promptsMentionStyleAndDropIntroductions() {
        let business = CategoryCatalog.category(withID: "business")!
        let structured = PolishPrompt(note: "test", style: .structured, category: business)
        let concise = PolishPrompt(note: "test", style: .concise, category: business)
        #expect(structured.instructions != concise.instructions)
        #expect(structured.instructions.contains("Ich habe eine Business-Idee, und zwar"))
        #expect(structured.instructions.contains("Business-Ideen"))
        #expect(structured.text.contains("test"))
        #expect(CorrectionPrompt(note: "test", category: business).instructions.contains("Rechtschreibung"))
        #expect(ShorteningPrompt(note: "x", category: shopping, correctingSpelling: true).instructions.contains("Rechtschreibfehler"))
        #expect(!ShorteningPrompt(note: "x", category: shopping).instructions.contains("Rechtschreibfehler"))
    }

    @Test func shorteningPromptContainsCategoryAndNote() {
        let prompt = ShorteningPrompt(note: sentence, category: shopping)
        #expect(prompt.text.contains("Einkaufsliste"))
        #expect(prompt.text.contains(sentence))
        #expect(prompt.instructions.contains("Mengen"))
    }
}
