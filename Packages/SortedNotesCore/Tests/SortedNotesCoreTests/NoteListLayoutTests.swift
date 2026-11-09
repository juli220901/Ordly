import Foundation
import Testing
@testable import SortedNotesCore

private let calendar: Calendar = {
    var calendar = DeadlineParser.germanCalendar
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func day(_ year: Int, _ month: Int, _ day: Int, hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

/// Montag, 9. November 2026, 10 Uhr
private let now = day(2026, 11, 9, hour: 10)

struct NoteListLayoutTests {
    @Test func splitsTitleAndPreview() {
        let parts = NoteListLayout.titleAndPreview(of: "\n  Einkauf  \nMilch\n\nBrot ")
        #expect(parts.title == "Einkauf")
        #expect(parts.preview == "Milch Brot")
    }

    @Test func emptyTextHasNoTitle() {
        let parts = NoteListLayout.titleAndPreview(of: " \n ")
        #expect(parts.title.isEmpty)
        #expect(parts.preview.isEmpty)
    }

    @Test func groupsByDate() {
        func group(_ date: Date) -> NoteListLayout.DateGroup {
            NoteListLayout.dateGroup(for: date, now: now, calendar: calendar)
        }
        #expect(group(day(2026, 11, 9, hour: 0)) == .today)
        #expect(group(day(2026, 11, 8, hour: 23)) == .yesterday)
        #expect(group(day(2026, 11, 2)) == .previous7Days)
        #expect(group(day(2026, 11, 1)) == .previous30Days)
        #expect(group(day(2026, 10, 10)) == .previous30Days)
        #expect(group(day(2026, 10, 9)) == .month(10))
        #expect(group(day(2026, 1, 3)) == .month(1))
        #expect(group(day(2025, 12, 31)) == .year(2025))
    }

    @Test func ordersGroupsNewestFirst() {
        let dates = [day(2024, 5, 1), day(2026, 11, 9), day(2026, 3, 1), day(2026, 11, 8), day(2026, 7, 1), day(2025, 1, 1)]
        let groups = NoteListLayout.grouped(dates, now: now, calendar: calendar) { $0 }
        #expect(groups.map(\.group) == [.today, .yesterday, .month(7), .month(3), .year(2025), .year(2024)])
        #expect(groups.map(\.group.title) == ["Heute", "Gestern", "Juli", "März", "2025", "2024"])
    }

    @Test func keepsOrderWithinGroup() {
        let dates = [day(2026, 11, 9, hour: 9), day(2026, 11, 9, hour: 8), day(2026, 11, 9, hour: 9)]
        let groups = NoteListLayout.grouped(Array(dates.enumerated()), now: now, calendar: calendar) { $0.element }
        #expect(groups.first?.elements.map(\.offset) == [0, 1, 2])
    }

    @Test func rowDateFormats() {
        func rowDate(_ date: Date) -> NoteListLayout.RowDate {
            NoteListLayout.rowDate(for: date, now: now, calendar: calendar)
        }
        #expect(rowDate(day(2026, 11, 9, hour: 8)) == .time)
        #expect(rowDate(day(2026, 11, 8)) == .yesterday)
        #expect(rowDate(day(2026, 11, 4)) == .weekday)
        #expect(rowDate(day(2026, 10, 1)) == .date)
    }
}
