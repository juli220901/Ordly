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

struct ClassificationPromptTests {
    @Test func listsEveryCategoryAndTheNote() {
        let categories = CategoryConfiguration(selectedIDs: ["einkauf", "filme"]).activeCategories
        let prompt = ClassificationPrompt(note: "Milch und Brot", categories: categories)
        for category in categories {
            #expect(prompt.instructions.contains("- \(category.name): \(category.hint)"))
        }
        #expect(prompt.text.contains("Milch und Brot"))
        #expect(prompt.instructions.contains("„Sonstiges“"))
        #expect(!prompt.instructions.contains("früher"))
    }

    @Test func includesOnlyMatchingExamples() {
        let categories = CategoryConfiguration(selectedIDs: ["einkauf"]).activeCategories
        let examples = [
            SortingExample(text: "Hafermilch", categoryID: "einkauf"),
            SortingExample(text: "Dune", categoryID: "filme"),
        ]
        let prompt = ClassificationPrompt(note: "Brot", categories: categories, examples: examples)
        #expect(prompt.instructions.contains("„Hafermilch“ → Einkaufsliste"))
        #expect(!prompt.instructions.contains("Dune"))
    }

    @Test func truncatesLongNotes() {
        let note = String(repeating: "a", count: ClassificationPrompt.maxNoteLength + 500)
        let prompt = ClassificationPrompt(note: note, categories: [CategoryCatalog.other])
        #expect(!prompt.text.contains(String(repeating: "a", count: ClassificationPrompt.maxNoteLength + 1)))
        #expect(prompt.text.contains(String(repeating: "a", count: ClassificationPrompt.maxNoteLength)))
    }
}
