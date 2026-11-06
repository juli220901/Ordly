import Foundation

// Feature F7: Termine in Notizen erkennen, um sie in den Kalender einzutragen.
// Datum und Uhrzeit rechnet bewusst der Code aus, nicht das Sprachmodell: Das
// vertut sich bei relativen Angaben wie „übermorgen“ (wie bei den Fristen, I23).

/// Vorschlag für einen Kalendereintrag aus einer Notiz.
public struct AppointmentSuggestion: Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool

    public init(title: String, start: Date, end: Date, isAllDay: Bool) {
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
    }
}

/// Uhrzeit ohne Datum.
public struct ClockTime: Equatable, Sendable {
    public var hour: Int
    public var minute: Int

    public init(hour: Int, minute: Int) {
        self.hour = hour
        self.minute = minute
    }
}

public enum AppointmentDetector {
    /// Dauer, wenn die Notiz keine Endzeit nennt.
    public static let defaultDuration: TimeInterval = 3_600

    /// In diesen Kategorien wird auch ein Datum ohne Uhrzeit als ganztägiger Termin
    /// vorgeschlagen. Sonst wäre jede Frist („Steuererklärung bis Freitag“) ein Termin.
    public static let allDayCategoryIDs: Set<String> = ["termine"]

    /// Ein Termin braucht ein Datum und eine Uhrzeit („Zahnarzt Dienstag 14 Uhr“).
    /// Mit `allowsAllDay` reicht ein Datum, dann wird es ein ganztägiger Termin.
    public static func appointment(
        in text: String,
        relativeTo reference: Date,
        allowsAllDay: Bool = false,
        calendar: Calendar = DeadlineParser.germanCalendar
    ) -> AppointmentSuggestion? {
        guard let day = DeadlineParser.deadline(in: text, relativeTo: reference, calendar: calendar) else {
            return nil
        }
        let name = title(from: text)

        if let range = times(in: text) {
            guard let start = calendar.date(bySettingHour: range.start.hour, minute: range.start.minute, second: 0, of: day) else {
                return nil
            }
            var end = start.addingTimeInterval(defaultDuration)
            if let endTime = range.end,
               var candidate = calendar.date(bySettingHour: endTime.hour, minute: endTime.minute, second: 0, of: day) {
                if candidate <= start {
                    candidate = calendar.date(byAdding: .day, value: 1, to: candidate) ?? candidate
                }
                end = candidate
            }
            return AppointmentSuggestion(title: name, start: start, end: end, isAllDay: false)
        }

        guard allowsAllDay else { return nil }
        let end = calendar.date(byAdding: .day, value: 1, to: day) ?? day
        return AppointmentSuggestion(title: name, start: day, end: end, isAllDay: true)
    }

    // MARK: Uhrzeit

    /// Erste erkannte Uhrzeit, bei Zeiträumen („19 bis 21 Uhr“) mit Ende.
    public static func times(in text: String) -> (start: ClockTime, end: ClockTime?)? {
        let text = text.lowercased()
        let isAfternoon = contains(#"\b(abends?|nachmittags?)\b"#, in: text)
        let isMorning = contains(#"\b(morgens|früh|vormittags?|nachts|am morgen)\b"#, in: text)

        func clock(_ hourText: String, _ minuteText: String) -> ClockTime? {
            guard var hour = Int(hourText), (0...23).contains(hour) else { return nil }
            let minute = minuteText.isEmpty ? 0 : (Int(minuteText) ?? -1)
            guard (0...59).contains(minute) else { return nil }
            // „um 3“ meint fast immer 15 Uhr, „abends um 8“ 20 Uhr. „07:30“ bleibt morgens.
            if hour < 12 && !hourText.hasPrefix("0") {
                if isAfternoon || (!isMorning && (1...6).contains(hour)) {
                    hour += 12
                }
            }
            return ClockTime(hour: hour, minute: minute)
        }

        // Zeiträume: „14-16 Uhr“, „von 19 bis 21 Uhr“, „14:00 – 15:30“
        let ranges = [
            #"(?<![\d.:,])(\d{1,2})(?:[:.](\d{2}))?\s*(?:uhr\s*)?(?:-|–|bis)\s*(\d{1,2})(?:[:.](\d{2}))?\s*uhr\b"#,
            #"(?<![\d.:,])(\d{1,2}):(\d{2})\s*(?:-|–|bis)\s*(\d{1,2}):(\d{2})(?![\d:])"#,
        ]
        for pattern in ranges {
            for match in matches(pattern, in: text) {
                if let start = clock(match[1], match[2]), let end = clock(match[3], match[4]) {
                    return (start: start, end: Optional(end))
                }
            }
        }

        // Einzelne Uhrzeiten: „14:30“, „14.30 Uhr“, „14 Uhr“, „um 9“
        let singles = [
            #"(?<![\d.:,])(\d{1,2}):(\d{2})(?![\d:])"#,
            #"(?<![\d.:,])(\d{1,2})\.(\d{2})\s*uhr\b"#,
            #"(?<![\d.:,])(\d{1,2})()\s*uhr\b"#,
            #"\bum (\d{1,2})()(?![\d.:,]?\d)(?!\s*(?:tage|tagen|wochen|monate|monaten|minuten|stunden|prozent|%|euro|€|kg|stück|packungen|grad|°))"#,
        ]
        for pattern in singles {
            for match in matches(pattern, in: text) {
                if let start = clock(match[1], match[2]) {
                    return (start: start, end: nil)
                }
            }
        }
        return nil
    }

    // MARK: Titel

    private static let weekday = "(?:montag|dienstag|mittwoch|donnerstag|freitag|samstag|sonntag)s?"
    private static let month = "(?:januar|februar|märz|april|mai|juni|juli|august|september|oktober|november|dezember)"
    private static let fillers = "(?:am|um|ab|bis|von|vom|gegen|und)"

    /// Erste Zeile der Notiz ohne Datum und Uhrzeit, z. B. „Zahnarzt“ aus
    /// „Zahnarzt am Dienstag um 14 Uhr“. Ohne verwertbaren Rest: „Termin“.
    public static func title(from text: String) -> String {
        let line = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? ""

        let removals = [
            // Zeiträume und Uhrzeiten
            #"\b(?:von|um|ab|gegen)?\s*\d{1,2}(?:[:.]\d{2})?\s*(?:uhr\s*)?(?:-|–|bis)\s*\d{1,2}(?:[:.]\d{2})?\s*uhr\b"#,
            #"\b(?:von|um|ab|gegen)?\s*\d{1,2}:\d{2}\s*(?:-|–|bis)\s*\d{1,2}:\d{2}(?:\s*uhr\b)?"#,
            #"\b(?:um|ab|gegen)?\s*\d{1,2}(?:[:.]\d{2})?\s*uhr\b"#,
            #"\b(?:um|ab|gegen)?\s*\d{1,2}:\d{2}\b"#,
            #"\bum \d{1,2}\b"#,
            // Datumsangaben
            #"\b(?:am |ab |bis |vom )?\d{1,2}\.\s?(?:\#(month)|\d{1,2}\.(?:\d{4}|\d{2})?)(?:\s\d{4})?"#,
            #"\b(?:am |ab |bis )?(?:nächsten |kommenden |diesen )?\#(weekday)\b"#,
            #"\b(?:heute|übermorgen|morgen)(?:\s+(?:früh|vormittag|mittag|nachmittag|abend|nacht))?\b"#,
            #"\b(?:abends|morgens|nachmittags|vormittags|mittags)\b"#,
            #"\bin (?:\d+|einem|einer|einen|ein|zwei|drei|vier|fünf|sechs|sieben|acht|neun|zehn) (?:tag|tagen|woche|wochen|monat|monaten)\b"#,
            #"\b(?:nächste|kommende) woche\b"#,
            #"\b(?:am )?wochenende\b"#,
        ]

        var title = line
        for pattern in removals {
            title = replace(pattern, in: title, with: " ")
        }
        title = replace(#"\s+([,.;:!?])"#, in: title, with: "$1")
        title = replace(#"\s{2,}"#, in: title, with: " ")

        // Übrig gebliebene Füllwörter und Satzzeichen am Anfang und Ende
        var previous = ""
        while previous != title {
            previous = title
            title = title.trimmingCharacters(in: .whitespaces)
            title = replace(#"^(?:\#(fillers)\b|[,;:\-–.])\s*"#, in: title, with: "")
            title = replace(#"\s*(?:\b\#(fillers)|[,;:\-–])$"#, in: title, with: "")
        }
        title = title.trimmingCharacters(in: .whitespaces)

        guard let first = title.first else { return "Termin" }
        title = first.uppercased() + title.dropFirst()
        return title.count > 80 ? String(title.prefix(80)).trimmingCharacters(in: .whitespaces) + " …" : title
    }

    // MARK: Hilfen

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

    private static func replace(_ pattern: String, in text: String, with template: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) else { return text }
        let range = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, range: range, withTemplate: template)
    }
}
