import Foundation
import Testing
@testable import SortedNotesCore

private let calendar: Calendar = {
    var calendar = DeadlineParser.germanCalendar
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

/// Mittwoch, 4. November 2026, 10 Uhr
private let wednesday = day(2026, 11, 4, hour: 10)

struct LinkDetectionTests {
    @Test func findsLinks() {
        let text = "Rezept: https://www.chefkoch.de/rezepte/123/ofengemuese.html, sieht gut aus."
        #expect(LinkDetection.links(in: text).map(\.absoluteString) == ["https://www.chefkoch.de/rezepte/123/ofengemuese.html"])
    }

    @Test func addsSchemeToWww() {
        #expect(LinkDetection.links(in: "siehe www.example.org!").map(\.absoluteString) == ["https://www.example.org"])
    }

    @Test func keepsBalancedParentheses() {
        let links = LinkDetection.links(in: "(https://de.wikipedia.org/wiki/Dune_(Film))")
        #expect(links.map(\.absoluteString) == ["https://de.wikipedia.org/wiki/Dune_(Film)"])
    }

    @Test func ignoresDuplicatesAndNonLinks() {
        #expect(LinkDetection.links(in: "https://a.de und https://a.de").count == 1)
        #expect(LinkDetection.links(in: "Milch, Eier, http://localhost").isEmpty)
        #expect(LinkDetection.links(in: "keine Links hier").isEmpty)
    }

    @Test func displayHost() {
        #expect(LinkDetection.displayHost(of: URL(string: "https://www.chefkoch.de/x")!) == "chefkoch.de")
        #expect(LinkDetection.displayHost(of: URL(string: "https://Apps.Apple.com/de")!) == "apps.apple.com")
    }
}

struct DeepLinkTests {
    @Test func roundTrip() {
        for link in [DeepLink.newNote, .category("einkauf"), .category("eigene-ä 1")] {
            #expect(DeepLink(url: link.url) == link)
        }
        #expect(DeepLink.newNote.url.absoluteString == "ordly://neu")
    }

    @Test func rejectsOtherURLs() {
        #expect(DeepLink(url: URL(string: "https://neu")!) == nil)
        #expect(DeepLink(url: URL(string: "ordly://kategorie/")!) == nil)
        #expect(DeepLink(url: URL(string: "ordly://unbekannt")!) == nil)
    }
}

struct WidgetSnapshotTests {
    @Test func mergesAndLimitsItems() {
        let items = ["Milch", "Eier", "milch"] + (1...10).map { "Artikel \($0)" }
        let list = WidgetSnapshot.list(categoryID: "einkauf", title: "Einkaufsliste", symbol: "cart",
                                       openItems: items, mergesDuplicates: true)
        #expect(list.items.first == ChecklistGrouping.label(for: "Milch", count: 2))
        #expect(list.items.count == WidgetSnapshot.maximumItems)
        #expect(list.openCount == 12)
    }

    @Test func choosesShoppingListFirst() {
        #expect(WidgetSnapshot.listCategoryID(among: ["todo", "einkauf"]) == "einkauf")
        #expect(WidgetSnapshot.listCategoryID(among: ["todo"]) == "todo")
        #expect(WidgetSnapshot.listCategoryID(among: []) == nil)
    }

    @Test func chosenCategoryOrDefault() {
        let shopping = WidgetSnapshot.List(categoryID: "einkauf", title: "Einkaufsliste", symbol: "cart", items: [], openCount: 0)
        let films = WidgetSnapshot.notesList(categoryID: "filme", title: "Filme", symbol: "film", noteTitles: ["Dune", "Alien"])
        let snapshot = WidgetSnapshot(isEnabled: true, list: shopping, lists: [shopping, films], updatedAt: wednesday)
        #expect(snapshot.list(forCategoryID: nil) == shopping)
        #expect(snapshot.list(forCategoryID: "filme") == films)
        #expect(snapshot.list(forCategoryID: "tagebuch") == nil)
        #expect(!films.isChecklist && films.openCount == 2)
    }

    @Test func readsOlderSnapshots() throws {
        let json = #"{"isEnabled":true,"updatedAt":0,"list":{"categoryID":"einkauf","title":"E","symbol":"cart","items":[],"openCount":0}}"#
        let snapshot = try JSONDecoder().decode(WidgetSnapshot.self, from: Data(json.utf8))
        #expect(snapshot.lists.isEmpty)
        #expect(snapshot.list?.isChecklist == true)
    }

    @Test func codable() throws {
        let snapshot = WidgetSnapshot(
            isEnabled: true,
            list: .init(categoryID: "einkauf", title: "Einkaufsliste", symbol: "cart", items: ["Milch"], openCount: 1),
            updatedAt: wednesday
        )
        let decoded = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(snapshot))
        #expect(decoded == snapshot)
    }
}

struct ReminderDraftTests {
    @Test func noteWithDeadline() {
        let draft = ReminderDrafts.draft(forNote: "Steuererklärung bis Freitag", createdAt: wednesday, calendar: calendar)
        #expect(draft.title == "Steuererklärung")
        #expect(draft.due == day(2026, 11, 6))
        #expect(!draft.hasTime)
        #expect(draft.notes == "Steuererklärung bis Freitag")
    }

    @Test func noteWithTime() {
        let draft = ReminderDrafts.draft(forNote: "Zahnarzt Dienstag 14 Uhr\nKarte mitnehmen", createdAt: wednesday, calendar: calendar)
        #expect(draft.title == "Zahnarzt")
        #expect(draft.due == day(2026, 11, 10, hour: 14))
        #expect(draft.hasTime)
        #expect(draft.notes == "Zahnarzt Dienstag 14 Uhr\nKarte mitnehmen")
    }

    @Test func plainNote() {
        let draft = ReminderDrafts.draft(forNote: "Fahrrad zur Inspektion", createdAt: wednesday, calendar: calendar)
        #expect(draft.title == "Fahrrad zur Inspektion")
        #expect(draft.due == nil && draft.notes == nil)
    }

    @Test func itemsWithoutDuplicates() {
        let drafts = ReminderDrafts.drafts(forItems: ["Milch", " ", "milch", "Eier morgen"], createdAt: wednesday, calendar: calendar)
        #expect(drafts.map(\.title) == ["Milch", "Eier"])
        #expect(drafts.map(\.id) == [0, 1])
        #expect(drafts[1].due == day(2026, 11, 5))
    }
}

struct ImageContextTests {
    @Test func combinesTextAndImages() {
        let text = ImageContext.classificationText(note: "  Probieren! ", images: [
            ImageAnalysis(recognizedText: "Grüner Veltliner\n2023\n", labels: ["wine_bottle", "drink", "glass", "table"]),
            ImageAnalysis(),
        ])
        #expect(text == "Probieren!\nText auf dem Foto: Grüner Veltliner 2023. Auf dem Foto zu sehen: wine bottle, drink, glass")
    }

    @Test func photoWithoutText() {
        #expect(ImageContext.classificationText(note: "", images: [ImageAnalysis(labels: ["food"])])
            == "Auf dem Foto zu sehen: food")
        #expect(ImageContext.classificationText(note: "Nur Text", images: []) == "Nur Text")
    }

    @Test func shortensLongText() {
        let long = String(repeating: "a", count: 1_000)
        let text = ImageContext.classificationText(note: "", images: [ImageAnalysis(recognizedText: long)])
        #expect(text.count < 450 && text.hasSuffix("…"))
    }
}

struct CalendarEntryModeTests {
    @Test func describedAndStable() {
        for mode in CalendarEntryMode.allCases {
            #expect(!mode.title.isEmpty && !mode.summary.isEmpty)
            #expect(CalendarEntryMode(rawValue: mode.rawValue) == mode)
        }
        #expect(CalendarEntryMode.defaultMode == .openDialog)
    }
}
