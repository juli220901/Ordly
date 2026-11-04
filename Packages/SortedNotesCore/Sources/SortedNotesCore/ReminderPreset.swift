import Foundation

// Feature I22: Wiedervorlage einer Notiz zu einem Zeitpunkt.

/// Schnellauswahl für den Zeitpunkt einer Wiedervorlage.
public enum ReminderPreset: String, CaseIterable, Identifiable, Sendable {
    case tonight
    case tomorrowMorning
    case inThreeDays
    case saturday
    case nextWeek

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .tonight: "Heute Abend (19 Uhr)"
        case .tomorrowMorning: "Morgen früh (9 Uhr)"
        case .inThreeDays: "In 3 Tagen (9 Uhr)"
        case .saturday: "Am Samstag (10 Uhr)"
        case .nextWeek: "Nächste Woche (Montag, 9 Uhr)"
        }
    }

    public var symbol: String {
        switch self {
        case .tonight: "moon"
        case .tomorrowMorning: "sunrise"
        case .inThreeDays: "calendar"
        case .saturday: "sun.max"
        case .nextWeek: "calendar.badge.clock"
        }
    }

    /// „Heute Abend“ nur, solange es noch nicht Abend ist.
    public func isAvailable(at now: Date, calendar: Calendar = DeadlineParser.germanCalendar) -> Bool {
        self != .tonight || calendar.component(.hour, from: now) < 18
    }

    public func date(after now: Date, calendar: Calendar = DeadlineParser.germanCalendar) -> Date {
        let today = calendar.startOfDay(for: now)
        let weekday = calendar.component(.weekday, from: today)

        func at(daysFromToday days: Int, hour: Int) -> Date {
            let day = calendar.date(byAdding: .day, value: days, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day) ?? day
        }

        switch self {
        case .tonight:
            return at(daysFromToday: 0, hour: 19)
        case .tomorrowMorning:
            return at(daysFromToday: 1, hour: 9)
        case .inThreeDays:
            return at(daysFromToday: 3, hour: 9)
        case .saturday:
            var days = (7 - weekday + 7) % 7
            if days == 0 { days = 7 }
            return at(daysFromToday: days, hour: 10)
        case .nextWeek:
            var days = (2 - weekday + 7) % 7
            if days == 0 { days = 7 }
            return at(daysFromToday: days, hour: 9)
        }
    }
}
