import Foundation
import Testing
@testable import SortedNotesCore

/// Fester Kalender in UTC, damit Datumstests überall gleich laufen.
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

struct DeadlineParserTests {
    func deadline(_ text: String) -> Date? {
        DeadlineParser.deadline(in: text, relativeTo: wednesday, calendar: calendar)
    }

    @Test func relativeDays() {
        #expect(deadline("Heute noch anrufen") == day(2026, 11, 4))
        #expect(deadline("morgen Müll rausbringen") == day(2026, 11, 5))
        #expect(deadline("übermorgen Paket abholen") == day(2026, 11, 6))
        #expect(deadline("in 3 Tagen zurückgeben") == day(2026, 11, 7))
        #expect(deadline("in zwei Wochen Zahnarzt") == day(2026, 11, 18))
        #expect(deadline("morgens joggen") == nil)
    }

    @Test func weekdaysAndWeeks() {
        #expect(deadline("Steuererklärung bis Freitag") == day(2026, 11, 6))
        #expect(deadline("am Mittwoch Reifen wechseln") == day(2026, 11, 11))
        #expect(deadline("nächste Woche Bericht abgeben") == day(2026, 11, 9))
        #expect(deadline("am Wochenende Garage aufräumen") == day(2026, 11, 7))
        #expect(deadline("montags Sport") == nil)
    }

    @Test func monthsAndDates() {
        #expect(deadline("bis Ende des Monats kündigen") == day(2026, 11, 30))
        #expect(deadline("Ende Juli Urlaub buchen") == day(2027, 7, 31))
        #expect(deadline("Anfang Dezember Geschenke") == day(2026, 12, 1))
        #expect(deadline("Termin am 12. November") == day(2026, 11, 12))
        #expect(deadline("Abgabe 20.11.") == day(2026, 11, 20))
        #expect(deadline("Abgabe 3.2.2027") == day(2027, 2, 3))
        #expect(deadline("Rechnung vom 1.10.") == day(2027, 10, 1))
        #expect(deadline("2.5 kg Mehl") == nil)
        #expect(deadline("31.2.") == nil)
    }

    @Test func earliestWins() {
        #expect(deadline("Freitag oder spätestens 30.11.") == day(2026, 11, 6))
    }

    @Test func status() {
        #expect(DeadlineStatus(deadline: day(2026, 11, 3), now: wednesday, calendar: calendar) == .overdue)
        #expect(DeadlineStatus(deadline: day(2026, 11, 4), now: wednesday, calendar: calendar) == .today)
        #expect(DeadlineStatus(deadline: day(2026, 11, 5), now: wednesday, calendar: calendar) == .tomorrow)
        #expect(DeadlineStatus(deadline: day(2026, 11, 9), now: wednesday, calendar: calendar) == .upcoming(days: 5))
        #expect(DeadlineStatus.today.isUrgent && !DeadlineStatus.upcoming(days: 3).isUrgent)
    }
}

struct ReminderPresetTests {
    @Test func dates() {
        #expect(ReminderPreset.tonight.date(after: wednesday, calendar: calendar) == day(2026, 11, 4, hour: 19))
        #expect(ReminderPreset.tomorrowMorning.date(after: wednesday, calendar: calendar) == day(2026, 11, 5, hour: 9))
        #expect(ReminderPreset.inThreeDays.date(after: wednesday, calendar: calendar) == day(2026, 11, 7, hour: 9))
        #expect(ReminderPreset.saturday.date(after: wednesday, calendar: calendar) == day(2026, 11, 7, hour: 10))
        #expect(ReminderPreset.nextWeek.date(after: wednesday, calendar: calendar) == day(2026, 11, 9, hour: 9))
    }

    @Test func tonightOnlyBeforeEvening() {
        #expect(ReminderPreset.tonight.isAvailable(at: wednesday, calendar: calendar))
        #expect(!ReminderPreset.tonight.isAvailable(at: day(2026, 11, 4, hour: 20), calendar: calendar))
        #expect(ReminderPreset.saturday.isAvailable(at: day(2026, 11, 4, hour: 20), calendar: calendar))
    }
}

struct ChecklistGroupingTests {
    @Test func groupsEqualEntries() {
        let texts = ["Milch", "Eier", "milch.", " Milch ", "Brot"]
        #expect(ChecklistGrouping.groups(of: texts) == [[0, 2, 3], [1], [4]])
        #expect(ChecklistGrouping.label(for: "Milch", count: 3) == "Milch ×3")
        #expect(ChecklistGrouping.label(for: "Eier", count: 1) == "Eier")
        #expect(ChecklistGrouping.key(for: "2 Packungen Eier") != ChecklistGrouping.key(for: "Eier"))
    }
}

struct SimilarNotesTests {
    @Test func findsSimilarIdeas() {
        let texts = [
            "App, die Notizen automatisch in Kategorien sortiert",
            "Notizen automatisch sortieren in Kategorien per KI",
            "Fahrradladen mit Café eröffnen",
            "Milch",
        ]
        let pairs = SimilarNotes.pairs(in: texts)
        #expect(pairs.count == 1)
        #expect(pairs.first?.first == 0 && pairs.first?.second == 1)
        #expect(SimilarNotes.similarity("Milch", "Milch") == 0)
    }
}

struct CategorySuggestionTests {
    let existing = CategoryConfiguration.default.activeCategories

    @Test func whenToSuggest() {
        #expect(!CategorySuggestionRules.shouldSuggest(otherCount: 4, dismissedAtCount: nil))
        #expect(CategorySuggestionRules.shouldSuggest(otherCount: 5, dismissedAtCount: nil))
        #expect(!CategorySuggestionRules.shouldSuggest(otherCount: 8, dismissedAtCount: 5))
        #expect(CategorySuggestionRules.shouldSuggest(otherCount: 10, dismissedAtCount: 5))
    }

    @Test func validation() {
        let valid = CategorySuggestionRules.validated(
            CategorySuggestion(name: " Weinliste. ", hint: "", noteIndices: [0, 2, 2, 9]),
            noteCount: 5, existing: existing
        )
        #expect(valid == CategorySuggestion(name: "Weinliste", hint: "Weinliste", noteIndices: [0, 2]))

        #expect(CategorySuggestionRules.validated(
            CategorySuggestion(name: "Einkaufsliste", hint: "", noteIndices: [0, 1]), noteCount: 5, existing: existing
        ) == nil)
        #expect(CategorySuggestionRules.validated(
            CategorySuggestion(name: "", hint: "", noteIndices: [0, 1]), noteCount: 5, existing: existing
        ) == nil)
        #expect(CategorySuggestionRules.validated(
            CategorySuggestion(name: "Weine", hint: "", noteIndices: [0]), noteCount: 5, existing: existing
        ) == nil)
    }

    @Test func similarNamesAreRejected() {
        let custom = existing + [NoteCategory(id: "projektideen", name: "Projektideen", symbol: "hammer", hint: "")]
        for name in ["Ideen & Projekte", "Neue Ideen", "Projekte", "Einkäufe Liste", "business-ideen"] {
            #expect(CategorySuggestionRules.validated(
                CategorySuggestion(name: name, hint: "", noteIndices: [0, 1]), noteCount: 5, existing: custom
            ) == nil, "\(name)")
        }
        #expect(CategorySuggestionRules.validated(
            CategorySuggestion(name: "Weinliste", hint: "", noteIndices: [0, 1]), noteCount: 5, existing: custom
        ) != nil)
    }

    @Test func promptListsNotesAndCategories() {
        let prompt = CategorySuggestionPrompt(notes: ["Riesling probieren", "Merlot\nkaufen"], existing: existing)
        #expect(prompt.text.contains("1. Riesling probieren"))
        #expect(prompt.text.contains("2. Merlot kaufen"))
        #expect(prompt.instructions.contains("Einkaufsliste"))
    }
}

struct ProcessingLogTests {
    @Test func keepsNewestFirstAndCaps() {
        var log = ProcessingLog()
        for index in 0..<(ProcessingLog.maxEntries + 3) {
            log.add(ProcessingLogEntry(kind: .sorted, input: "Notiz \(index)", result: "Sonstiges", durationMilliseconds: index))
        }
        #expect(log.entries.count == ProcessingLog.maxEntries)
        #expect(log.entries.first?.input == "Notiz \(ProcessingLog.maxEntries + 2)")
        #expect(log.exportText.contains("Eingabe: Notiz"))

        let fixed = ProcessingLog(entries: [
            ProcessingLogEntry(date: Date(timeIntervalSince1970: 1_000), kind: .processed, input: "a", result: "b", durationMilliseconds: 5),
        ])
        let data = try? JSONEncoder().encode(fixed)
        #expect(data.flatMap { try? JSONDecoder().decode(ProcessingLog.self, from: $0) }?.entries.first?.input == "a")

        log.removeAll()
        #expect(log.entries.isEmpty)
    }
}

private struct StubAisles: AisleAssigner {
    let result: Result<[Aisle], any Error>

    func aisles(for items: [String]) async throws -> [Aisle] {
        try result.get()
    }
}

private struct PassThroughModel: NoteShortener, NoteRewriter {
    func essentials(of note: String, in category: NoteCategory, correctingSpelling: Bool) async throws -> [String] {
        NoteItemSplitter.items(from: note)
    }

    func correct(_ note: String, in category: NoteCategory) async throws -> String { note }

    func polish(_ note: String, style: PolishStyle, in category: NoteCategory) async throws -> PolishedText {
        PolishedText(text: note)
    }
}

struct AisleTests {
    let shopping = CategoryCatalog.category(withID: "einkauf")!
    let options = CategoryOptions(display: .checklist, groupsByAisle: true)

    @Test func assignsAndAlignsAisles() async {
        let processor = NoteProcessor(
            shortener: PassThroughModel(), rewriter: PassThroughModel(),
            aisleAssigner: StubAisles(result: .success([.dairy]))
        )
        let result = await processor.process("Milch, Spülmittel", in: shopping, options: options)
        #expect(result == ProcessedNote(text: "Milch, Spülmittel", items: ["Milch", "Spülmittel"], sections: [.dairy, .other]))
    }

    @Test func errorsAndDisabledOptionSkipAisles() async {
        let failing = NoteProcessor(
            shortener: PassThroughModel(), rewriter: PassThroughModel(),
            aisleAssigner: StubAisles(result: .failure(CancellationError()))
        )
        #expect(await failing.process("Milch", in: shopping, options: options) == nil)

        let withoutOption = NoteProcessor(
            shortener: PassThroughModel(), rewriter: PassThroughModel(),
            aisleAssigner: StubAisles(result: .success([.dairy]))
        )
        let result = await withoutOption.process("Milch", in: shopping, options: CategoryOptions(display: .checklist))
        #expect(result?.sections.isEmpty == true)
    }

    @Test func promptNumbersItems() {
        let prompt = AislePrompt(items: ["Milch", "Brot"])
        #expect(prompt.text.contains("1. Milch") && prompt.text.contains("2. Brot"))
        #expect(prompt.instructions.contains("Kühlregal"))
        #expect(Aisle.aligned([.dairy, .bakery, .meat], count: 2) == [.dairy, .bakery])
    }

    @Test func optionsDecodeNewFieldsWithDefaults() throws {
        let decoded = try JSONDecoder().decode(CategoryOptions.self, from: Data(#"{"display":"checklist"}"#.utf8))
        #expect(!decoded.groupsByAisle && !decoded.detectsDeadlines && !decoded.isLocked)
        let options = CategoryOptions(groupsByAisle: true, detectsDeadlines: true, isLocked: true)
        #expect(try JSONDecoder().decode(CategoryOptions.self, from: JSONEncoder().encode(options)) == options)
    }

    @Test func everyFeatureHasAGroupAndListID() {
        for feature in AppFeature.allCases {
            #expect(!feature.listID.isEmpty)
            #expect(AppFeature.Group.allCases.contains(feature.group))
        }
    }
}
