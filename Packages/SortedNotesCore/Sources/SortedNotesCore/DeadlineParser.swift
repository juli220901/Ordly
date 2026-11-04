import Foundation

// Feature I23: Fristen in Notizen erkennen. Bewusst ohne Sprachmodell, damit
// Datumsrechnungen wie „übermorgen“ immer stimmen.

public enum DeadlineParser {
    /// Kalender für deutsche Angaben: Woche beginnt am Montag.
    public static var germanCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = Locale(identifier: "de_DE")
        calendar.firstWeekday = 2
        return calendar
    }

    private static let weekdays = ["sonntag", "montag", "dienstag", "mittwoch", "donnerstag", "freitag", "samstag"]
    private static let months = [
        "januar", "februar", "märz", "april", "mai", "juni",
        "juli", "august", "september", "oktober", "november", "dezember",
    ]
    private static let numberWords = [
        "einem": 1, "einer": 1, "einen": 1, "ein": 1, "zwei": 2, "drei": 3, "vier": 4, "fünf": 5,
        "sechs": 6, "sieben": 7, "acht": 8, "neun": 9, "zehn": 10,
    ]

    /// Der früheste erkannte Tag (Tagesbeginn) relativ zu `reference`, sonst `nil`.
    public static func deadline(in text: String, relativeTo reference: Date, calendar: Calendar = germanCalendar) -> Date? {
        let text = text.lowercased()
        let today = calendar.startOfDay(for: reference)
        var candidates: [Date] = []

        func add(days: Int) {
            if let date = calendar.date(byAdding: .day, value: days, to: today) {
                candidates.append(date)
            }
        }

        if contains(#"\bübermorgen\b"#, in: text) { add(days: 2) }
        if contains(#"(?<!über)\bmorgen\b"#, in: text) { add(days: 1) }
        if contains(#"\bheute\b"#, in: text) { add(days: 0) }

        // „in 3 Tagen“, „in zwei Wochen“, „in einem Monat“
        for match in matches(#"\bin (\d+|einem|einer|einen|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn) (tag|tagen|woche|wochen|monat|monaten)\b"#, in: text) {
            let amount = Int(match[1]) ?? numberWords[match[1]] ?? 0
            let component: Calendar.Component = match[2].hasPrefix("tag") ? .day : match[2].hasPrefix("woche") ? .weekOfYear : .month
            if amount > 0, let date = calendar.date(byAdding: component, value: amount, to: today) {
                candidates.append(date)
            }
        }

        // Wochentage: nächstes Vorkommen nach heute
        let todayWeekday = calendar.component(.weekday, from: today)
        for (index, name) in weekdays.enumerated() where contains(#"\b"# + name + #"\b"#, in: text) {
            var days = (index + 1 - todayWeekday + 7) % 7
            if days == 0 { days = 7 }
            add(days: days)
        }

        if contains(#"\bnächste woche\b"#, in: text) {
            let days = (2 - todayWeekday + 7) % 7
            add(days: days == 0 ? 7 : days)
        }
        if contains(#"\b(ende der woche|wochenende)\b"#, in: text) {
            let saturday = 7
            let days = (saturday - todayWeekday + 7) % 7
            add(days: days)
        }

        if contains(#"\b(ende des monats|monatsende|ende monat)\b"#, in: text),
           let range = calendar.range(of: .day, in: .month, for: today) {
            let day = calendar.component(.day, from: today)
            add(days: range.count - day)
        }

        // „Ende Juli“, „Anfang März“, „bis Juli“
        for match in matches(#"\b(ende|anfang|mitte|bis) (\#(months.joined(separator: "|")))\b"#, in: text) {
            guard let month = months.firstIndex(of: match[2]).map({ $0 + 1 }) else { continue }
            let day: Int?
            switch match[1] {
            case "anfang": day = 1
            case "mitte": day = 15
            default: day = nil
            }
            if let date = upcoming(month: month, day: day, after: today, calendar: calendar) {
                candidates.append(date)
            }
        }

        // „12. November“
        for match in matches(#"\b(\d{1,2})\. (\#(months.joined(separator: "|")))\b"#, in: text) {
            guard let day = Int(match[1]), let month = months.firstIndex(of: match[2]).map({ $0 + 1 }) else { continue }
            if let date = upcoming(month: month, day: day, after: today, calendar: calendar) {
                candidates.append(date)
            }
        }

        // „12.11.“ oder „12.11.2026“ (nicht „2.5 kg“)
        for match in matches(#"(?<![\d.])(\d{1,2})\.(\d{1,2})\.(\d{4}|\d{2})?(?![\d])"#, in: text) {
            guard let day = Int(match[1]), let month = Int(match[2]) else { continue }
            if let year = Int(match[3]) {
                let fullYear = year < 100 ? 2000 + year : year
                if let date = calendar.date(from: DateComponents(year: fullYear, month: month, day: day)),
                   calendar.component(.day, from: date) == day {
                    candidates.append(date)
                }
            } else if let date = upcoming(month: month, day: day, after: today, calendar: calendar) {
                candidates.append(date)
            }
        }

        return candidates.min()
    }

    /// Nächstes Vorkommen eines Tages im Monat (ohne Tag: Monatsende), ab heute.
    private static func upcoming(month: Int, day: Int?, after today: Date, calendar: Calendar) -> Date? {
        guard (1...12).contains(month) else { return nil }
        let year = calendar.component(.year, from: today)
        for candidateYear in [year, year + 1] {
            guard let firstOfMonth = calendar.date(from: DateComponents(year: candidateYear, month: month, day: 1)),
                  let days = calendar.range(of: .day, in: .month, for: firstOfMonth) else { continue }
            let targetDay = day ?? days.count
            guard days.contains(targetDay),
                  let date = calendar.date(from: DateComponents(year: candidateYear, month: month, day: targetDay)) else {
                return nil
            }
            if date >= today {
                return date
            }
        }
        return nil
    }

    private static func contains(_ pattern: String, in text: String) -> Bool {
        !matches(pattern, in: text).isEmpty
    }

    /// Alle Treffer, je mit Gesamttreffer und Gruppen (leere Gruppe = "").
    private static func matches(_ pattern: String, in text: String) -> [[String]] {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: range).map { result in
            (0..<result.numberOfRanges).map { index in
                Range(result.range(at: index), in: text).map { String(text[$0]) } ?? ""
            }
        }
    }
}

/// Wie dringend eine Frist ist.
public enum DeadlineStatus: Equatable, Sendable {
    case overdue
    case today
    case tomorrow
    case upcoming(days: Int)

    public init(deadline: Date, now: Date, calendar: Calendar = DeadlineParser.germanCalendar) {
        let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: deadline)).day ?? 0
        switch days {
        case ..<0: self = .overdue
        case 0: self = .today
        case 1: self = .tomorrow
        default: self = .upcoming(days: days)
        }
    }

    /// Fällig in den nächsten zwei Tagen oder schon vorbei.
    public var isUrgent: Bool {
        switch self {
        case .overdue, .today, .tomorrow: true
        case .upcoming: false
        }
    }
}
