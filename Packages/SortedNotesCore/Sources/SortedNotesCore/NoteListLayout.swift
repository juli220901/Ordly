import Foundation

/// Darstellung der Notizlisten im Stil von Apple Notizen: Titel und Vorschau je
/// Zeile, Abschnitte nach Datum.
public enum NoteListLayout {
    /// Erste nicht leere Zeile als Titel, der Rest als einzeilige Vorschau.
    public static func titleAndPreview(of text: String) -> (title: String, preview: String) {
        let lines = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard let title = lines.first else { return ("", "") }
        return (title, lines.dropFirst().joined(separator: " "))
    }

    /// Abschnitt einer Notiz nach ihrem Datum, wie in Apple Notizen.
    public enum DateGroup: Hashable, Comparable, Sendable {
        case today
        case yesterday
        case previous7Days
        case previous30Days
        /// Monat im laufenden Jahr, 1 bis 12.
        case month(Int)
        case year(Int)

        /// Sortierschlüssel: neuere Abschnitte zuerst.
        private var rank: (Int, Int) {
            switch self {
            case .today: (0, 0)
            case .yesterday: (1, 0)
            case .previous7Days: (2, 0)
            case .previous30Days: (3, 0)
            case .month(let month): (4, -month)
            case .year(let year): (5, -year)
            }
        }

        public static func < (lhs: DateGroup, rhs: DateGroup) -> Bool {
            lhs.rank < rhs.rank
        }

        public var title: String {
            switch self {
            case .today: "Heute"
            case .yesterday: "Gestern"
            case .previous7Days: "Vorherige 7 Tage"
            case .previous30Days: "Vorherige 30 Tage"
            case .month(let month): Self.monthNames.indices.contains(month - 1) ? Self.monthNames[month - 1] : "\(month)"
            case .year(let year): String(year)
            }
        }

        private static let monthNames = [
            "Januar", "Februar", "März", "April", "Mai", "Juni",
            "Juli", "August", "September", "Oktober", "November", "Dezember",
        ]
    }

    public static func dateGroup(for date: Date, now: Date = .now, calendar: Calendar = .current) -> DateGroup {
        let startOfToday = calendar.startOfDay(for: now)
        let day = calendar.startOfDay(for: date)
        let days = calendar.dateComponents([.day], from: day, to: startOfToday).day ?? 0
        if days <= 0 { return .today }
        if days == 1 { return .yesterday }
        if days <= 7 { return .previous7Days }
        if days <= 30 { return .previous30Days }
        let year = calendar.component(.year, from: date)
        if year == calendar.component(.year, from: now) {
            return .month(calendar.component(.month, from: date))
        }
        return .year(year)
    }

    /// Teilt Elemente in Datumsabschnitte. Die Reihenfolge innerhalb eines Abschnitts bleibt erhalten.
    public static func grouped<Element>(
        _ elements: [Element],
        now: Date = .now,
        calendar: Calendar = .current,
        date: (Element) -> Date
    ) -> [(group: DateGroup, elements: [Element])] {
        var groups: [DateGroup: [Element]] = [:]
        for element in elements {
            groups[dateGroup(for: date(element), now: now, calendar: calendar), default: []].append(element)
        }
        return groups.keys.sorted().map { ($0, groups[$0] ?? []) }
    }

    /// Wie das Datum in einer Zeile erscheint.
    public enum RowDate: Equatable, Sendable {
        /// Heute: nur die Uhrzeit.
        case time
        case yesterday
        /// In den letzten sieben Tagen: der Wochentag.
        case weekday
        /// Sonst das kurze Datum.
        case date
    }

    public static func rowDate(for date: Date, now: Date = .now, calendar: Calendar = .current) -> RowDate {
        switch dateGroup(for: date, now: now, calendar: calendar) {
        case .today: .time
        case .yesterday: .yesterday
        case .previous7Days: .weekday
        default: .date
        }
    }
}
