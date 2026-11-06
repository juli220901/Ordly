import Foundation
import Testing
@testable import SortedNotesCore

// Feature F7

/// Fester Kalender in UTC, damit Datumstests überall gleich laufen.
private let calendar: Calendar = {
    var calendar = DeadlineParser.germanCalendar
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

private func at(_ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: hour, minute: minute))!
}

/// Mittwoch, 4. November 2026, 10 Uhr
private let wednesday = at(11, 4, 10)

struct AppointmentDetectorTests {
    func appointment(_ text: String, allowsAllDay: Bool = false) -> AppointmentSuggestion? {
        AppointmentDetector.appointment(in: text, relativeTo: wednesday, allowsAllDay: allowsAllDay, calendar: calendar)
    }

    @Test func weekdayWithTime() {
        let result = appointment("Zahnarzt Dienstag 14 Uhr")
        #expect(result == AppointmentSuggestion(title: "Zahnarzt", start: at(11, 10, 14), end: at(11, 10, 15), isAllDay: false))
        #expect(appointment("Zahnarzt am Dienstag um 14 Uhr")?.title == "Zahnarzt")
    }

    @Test func relativeDaysAndMinutes() {
        let result = appointment("Morgen um 9:30 Friseur")
        #expect(result?.title == "Friseur")
        #expect(result?.start == at(11, 5, 9, 30))
        #expect(appointment("Kino mit Lea Freitag 20:15")?.start == at(11, 6, 20, 15))
        #expect(appointment("Kino mit Lea Freitag 20:15")?.title == "Kino mit Lea")
        #expect(appointment("Arzt um 10.30 Uhr am 12.11.2026")?.start == at(11, 12, 10, 30))
        #expect(appointment("Arzt um 10.30 Uhr am 12.11.2026")?.title == "Arzt")
    }

    @Test func timeRanges() {
        let result = appointment("Elternabend am 12.11. von 19 bis 21 Uhr")
        #expect(result?.title == "Elternabend")
        #expect(result?.start == at(11, 12, 19))
        #expect(result?.end == at(11, 12, 21))
        #expect(appointment("Meeting morgen 14:00 – 15:30")?.end == at(11, 5, 15, 30))
    }

    @Test func afternoonAndMorningHours() {
        #expect(appointment("Treffen mit Tom übermorgen um 3")?.start == at(11, 6, 15))
        #expect(appointment("Treffen mit Tom übermorgen um 3")?.title == "Treffen mit Tom")
        #expect(appointment("Abendessen morgen abend um 8")?.start == at(11, 5, 20))
        #expect(appointment("Morgen früh um 6 Flughafen")?.start == at(11, 5, 6))
        #expect(appointment("Morgen 07:30 Physio")?.start == at(11, 5, 7, 30))
    }

    @Test func needsDateAndTime() {
        #expect(appointment("Laden schließt um 20 Uhr") == nil)
        #expect(appointment("Steuererklärung bis Freitag") == nil)
        #expect(appointment("Milch, Eier, 2 Packungen Nudeln") == nil)
        #expect(appointment("Morgen um 3 Packungen Eier kaufen") == nil)
    }

    @Test func allDayOnlyWhenAllowed() {
        let result = appointment("Steuererklärung bis Freitag", allowsAllDay: true)
        #expect(result == AppointmentSuggestion(title: "Steuererklärung", start: at(11, 6), end: at(11, 7), isAllDay: true))
        #expect(appointment("Geburtstag Lea 12. Dezember", allowsAllDay: true)?.title == "Geburtstag Lea")
    }

    @Test func titleUsesFirstLineAndFallsBack() {
        #expect(AppointmentDetector.title(from: "Zahnarzt Dienstag 14 Uhr\nVersichertenkarte mitnehmen") == "Zahnarzt")
        #expect(AppointmentDetector.title(from: "morgen um 14 Uhr") == "Termin")
        #expect(AppointmentDetector.title(from: "Am Freitag, 18 Uhr: Probe") == "Probe")
        #expect(AppointmentDetector.title(from: "essen mit Oma, Sonntag 12 Uhr") == "Essen mit Oma")
    }

    @Test func clockTimes() {
        #expect(AppointmentDetector.times(in: "um 14 Uhr")?.start == ClockTime(hour: 14, minute: 0))
        #expect(AppointmentDetector.times(in: "2,5 kg Mehl") == nil)
        #expect(AppointmentDetector.times(in: "am 12.11.") == nil)
        #expect(AppointmentDetector.times(in: "25:00") == nil)
    }
}
