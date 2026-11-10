import Testing
@testable import SortedNotesCore

struct NoteTextFormatTests {
    @Test func parsesStoredLines() {
        #expect(ListLine("\t○ Milch") == ListLine(indent: 1, marker: .checkbox(isDone: false), content: "Milch"))
        #expect(ListLine("● Eier").marker == .checkbox(isDone: true))
        #expect(ListLine("12. Punkt").marker == .number(12))
        #expect(ListLine("2.5 kg Mehl").marker == nil)
        #expect(ListLine("\tEinfach Text") == ListLine(content: "\tEinfach Text"))
    }

    @Test func returnContinuesList() {
        let edit = NoteTextFormat.newline(in: "3. Brot", caret: 7)
        #expect(edit == LineEdit(range: 7..<7, replacement: "\n4. ", caret: 11))
        #expect(NoteTextFormat.newline(in: "● Erledigt", caret: 10)?.replacement == "\n○ ")
        #expect(NoteTextFormat.newline(in: "\t• Unterpunkt", caret: 13)?.replacement == "\n\t• ")
        #expect(NoteTextFormat.newline(in: "Kein Eintrag", caret: 5) == nil)
    }

    @Test func returnOnEmptyItemEndsList() {
        #expect(NoteTextFormat.newline(in: "○ ", caret: 2) == LineEdit(range: 0..<2, replacement: "", caret: 0))
        #expect(NoteTextFormat.newline(in: "\t• ", caret: 3)?.replacement == "• ")
    }

    @Test func shortcutsLikeAppleNotes() {
        #expect(NoteTextFormat.shortcut(beforeCaret: "-")?.replacement == "– ")
        #expect(NoteTextFormat.shortcut(beforeCaret: "*")?.replacement == "• ")
        #expect(NoteTextFormat.shortcut(beforeCaret: "\t[]")?.replacement == "\t○ ")
        #expect(NoteTextFormat.shortcut(beforeCaret: "Ein -") == nil)
    }

    @Test func toggleAddsAndRemovesLists() {
        let lines = ["Milch", "Eier"]
        let checklist = NoteTextFormat.toggle(.checklist, lines: lines)
        #expect(checklist == ["○ Milch", "○ Eier"])
        #expect(NoteTextFormat.toggle(.checklist, lines: checklist) == lines)
        #expect(NoteTextFormat.toggle(.numbered, lines: checklist) == ["1. Milch", "2. Eier"])
        #expect(NoteTextFormat.toggle(.numbered, lines: ["Drei"], previousLine: "2. Zwei") == ["3. Drei"])
    }

    @Test func indentAndCheck() {
        #expect(NoteTextFormat.indent(lines: ["• A", "Text"], by: 1) == ["\t• A", "Text"])
        #expect(NoteTextFormat.indent(lines: ["• A"], by: -1) == ["• A"])
        #expect(NoteTextFormat.toggleCheckbox("\t○ Milch") == "\t● Milch")
        #expect(NoteTextFormat.toggleCheckbox("• Milch") == nil)
    }

    @Test func renumbersFollowingItems() {
        let lines = ["1. A", "2. Neu", "2. B", "\t• Unter", "3. C", "Text", "1. X"]
        #expect(NoteTextFormat.renumber(lines: lines, after: 1) == ["1. A", "2. Neu", "3. B", "\t• Unter", "3. C", "Text", "1. X"])
        // Nach dem eingerückten Punkt (kein nummerierter) endet die Zählung.
        #expect(NoteTextFormat.renumber(lines: ["1. A", "1. B", "1. C"], after: 0) == ["1. A", "2. B", "3. C"])
    }

    @Test func normalizesAppleNotesLists() {
        let imported = "Einkauf\u{2028}\t•\tMilch\n\n\t•\tEier\n\t\t◦\tBio\n\t1.\tErstens\n\t2.\tZweitens\u{FFFC}\n\n\n\nEnde\u{00A0}"
        let expected = "Einkauf\n• Milch\n• Eier\n\t• Bio\n1. Erstens\n2. Zweitens\n\nEnde"
        #expect(NoteTextFormat.normalizedImport(imported) == expected)
        #expect(NoteTextFormat.normalizedImport(expected) == expected)
    }

    @Test func normalizesChecklistsAndMarkdown() {
        let imported = "- [ ] Milch\n- [x] Eier\n☐ Brot\n✓ Butter\n* Punkt\n- Strich\n2.5 kg Mehl"
        let expected = "○ Milch\n● Eier\n○ Brot\n● Butter\n• Punkt\n– Strich\n2.5 kg Mehl"
        #expect(NoteTextFormat.normalizedImport(imported) == expected)
    }

    @Test func splitterStripsListMarkers() {
        #expect(NoteItemSplitter.items(from: "○ Milch\n● Eier\n\t– Brot") == ["Milch", "Eier", "Brot"])
    }
}
