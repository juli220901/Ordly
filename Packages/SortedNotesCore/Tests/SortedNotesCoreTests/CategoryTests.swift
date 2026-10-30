import Testing
@testable import SortedNotesCore

struct CategoryCatalogTests {
    @Test func idsAreUnique() {
        let ids = CategoryCatalog.all.map(\.id)
        #expect(Set(ids).count == ids.count)
    }

    @Test func otherIsLastAndNotSelectable() {
        #expect(CategoryCatalog.all.last == CategoryCatalog.other)
        #expect(!CategoryCatalog.selectable.contains(CategoryCatalog.other))
    }

    @Test func defaultSelectionExistsInCatalog() {
        for id in CategoryCatalog.defaultSelectionIDs {
            #expect(CategoryCatalog.category(withID: id) != nil, "\(id) fehlt im Katalog")
        }
    }

    @Test func idsAreSimpleLowercaseWords() {
        for category in CategoryCatalog.all {
            #expect(category.id.allSatisfy { $0.isLetter && $0.isASCII && $0.isLowercase })
            #expect(!category.name.isEmpty && !category.symbol.isEmpty && !category.hint.isEmpty)
        }
    }
}

struct CategorySelectionTests {
    @Test func otherIsAlwaysIncludedLast() {
        let selection = CategorySelection(ids: ["filme", "einkauf"])
        #expect(selection.categories.map(\.id) == ["einkauf", "filme", "sonstiges"])
        #expect(selection.contains("sonstiges"))
    }

    @Test func ignoresUnknownAndDuplicateIDs() {
        let selection = CategorySelection(ids: ["einkauf", "gibtsnicht", "einkauf", "sonstiges"])
        #expect(selection.ids == ["einkauf"])
    }

    @Test func rawValueRoundTrip() {
        let selection = CategorySelection(ids: ["todo", "reisen", "buecher"])
        #expect(CategorySelection(rawValue: selection.rawValue) == selection)
        #expect(CategorySelection(rawValue: "").categories == [CategoryCatalog.other])
    }

    @Test func toggle() {
        var selection = CategorySelection(ids: ["todo"])
        selection.toggle("einkauf")
        #expect(selection.ids == ["einkauf", "todo"])
        selection.toggle("todo")
        #expect(selection.ids == ["einkauf"])
    }
}

struct ClassificationPromptTests {
    @Test func listsEveryCategoryAndTheNote() {
        let categories = CategorySelection(ids: ["einkauf", "filme"]).categories
        let prompt = ClassificationPrompt(note: "Milch und Brot", categories: categories)
        for category in categories {
            #expect(prompt.text.contains("- \(category.id): \(category.name)"))
        }
        #expect(prompt.text.contains("Milch und Brot"))
        #expect(prompt.instructions.contains("sonstiges"))
    }

    @Test func truncatesLongNotes() {
        let note = String(repeating: "a", count: ClassificationPrompt.maxNoteLength + 500)
        let prompt = ClassificationPrompt(note: note, categories: [CategoryCatalog.other])
        #expect(!prompt.text.contains(String(repeating: "a", count: ClassificationPrompt.maxNoteLength + 1)))
        #expect(prompt.text.contains(String(repeating: "a", count: ClassificationPrompt.maxNoteLength)))
    }
}
