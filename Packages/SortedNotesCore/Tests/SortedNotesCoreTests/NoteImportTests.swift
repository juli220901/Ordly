import Foundation
import Testing
@testable import SortedNotesCore

struct NoteImportTests {
    private let date = Date(timeIntervalSince1970: 1_780_000_000.4)

    @Test func sameNoteGivesSameKey() {
        let a = NoteImport.key(text: "Einkauf\nMilch  Brot ", createdAt: date)
        let b = NoteImport.key(text: "einkauf milch brot", createdAt: date.addingTimeInterval(0.3))
        #expect(a == b)
    }

    @Test func differentTextOrDateGivesDifferentKey() {
        let a = NoteImport.key(text: "Milch", createdAt: date)
        #expect(a != NoteImport.key(text: "Brot", createdAt: date))
        #expect(a != NoteImport.key(text: "Milch", createdAt: date.addingTimeInterval(60)))
        #expect(a != NoteImport.key(text: "Milch", createdAt: nil))
    }

    @Test func keyIsStable() {
        // Darf sich nie ändern, sonst legt ein erneuter Import Doppel an.
        #expect(NoteImport.key(text: "a", createdAt: nil) == "af63dc4c8601ec8c")
        #expect(NoteImport.key(text: "a", createdAt: Date(timeIntervalSince1970: 60)) == "af63dc4c8601ec8c-60")
    }

    @Test func recognizesFragments() {
        let text = "Erste Zeile vom Song.\nZweite Zeile, noch eine."
        #expect(NoteImport.isFragment("Zweite Zeile noch eine", of: text))
        #expect(!NoteImport.isFragment(text, of: text))
        #expect(!NoteImport.isFragment("Zweite Zeile, ganz anders", of: text))
        #expect(!NoteImport.isFragment("", of: text))
    }

    @Test func matchesFolderToCategory() {
        let categories = CategoryCatalog.all
        let shopping = categories.first { $0.id == "einkauf" }!
        #expect(NoteImport.categoryID(forFolder: shopping.name.uppercased(), in: categories) == "einkauf")
        #expect(NoteImport.categoryID(forFolder: " einkauf ", in: categories) == "einkauf")
        #expect(NoteImport.categoryID(forFolder: "Notizen", in: categories) == nil)
        #expect(NoteImport.categoryID(forFolder: nil, in: categories) == nil)
    }
}
