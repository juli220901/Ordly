import Foundation

// Feature I3: To-dos und Einkaufslisten an Apples Erinnerungen-App übergeben.
// Titel und Fälligkeit rechnet der Code aus, wie bei den Terminen (F7).

/// Eine Erinnerung, die zum Übernehmen vorgeschlagen wird.
public struct ReminderDraft: Equatable, Sendable, Identifiable {
    public var id: Int
    public var title: String
    /// Ganzer Text, wenn er länger als der Titel ist.
    public var notes: String?
    /// Fälligkeit, mit Uhrzeit nur bei `hasTime`.
    public var due: Date?
    public var hasTime: Bool

    public init(id: Int, title: String, notes: String? = nil, due: Date? = nil, hasTime: Bool = false) {
        self.id = id
        self.title = title
        self.notes = notes
        self.due = due
        self.hasTime = hasTime
    }
}

public enum ReminderDrafts {
    /// Eine Erinnerung für eine ganze Notiz: erste Zeile als Titel, Rest als Notiz.
    public static func draft(
        forNote text: String,
        createdAt: Date,
        id: Int = 0,
        calendar: Calendar = DeadlineParser.germanCalendar
    ) -> ReminderDraft {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var draft = draft(for: firstLine(of: trimmed), source: trimmed, createdAt: createdAt, id: id, calendar: calendar)
        if trimmed.contains(where: \.isNewline) || trimmed != draft.title {
            draft.notes = trimmed
        }
        return draft
    }

    /// Je Eintrag einer Ankreuzliste eine Erinnerung. Gleiche Einträge nur einmal.
    public static func drafts(
        forItems items: [String],
        createdAt: Date,
        calendar: Calendar = DeadlineParser.germanCalendar
    ) -> [ReminderDraft] {
        var seen = Set<String>()
        var result: [ReminderDraft] = []
        for item in items {
            let text = item.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, seen.insert(ChecklistGrouping.key(for: text)).inserted else { continue }
            result.append(draft(for: text, source: text, createdAt: createdAt, id: result.count, calendar: calendar))
        }
        return result
    }

    private static func draft(
        for line: String,
        source: String,
        createdAt: Date,
        id: Int,
        calendar: Calendar
    ) -> ReminderDraft {
        let fallbackTitle = String(line.prefix(120))
        if let appointment = AppointmentDetector.appointment(in: source, relativeTo: createdAt, calendar: calendar) {
            return ReminderDraft(id: id, title: title(appointment.title, fallback: fallbackTitle), due: appointment.start, hasTime: true)
        }
        if let day = DeadlineParser.deadline(in: source, relativeTo: createdAt, calendar: calendar) {
            let stripped = AppointmentDetector.title(from: line)
            return ReminderDraft(id: id, title: title(stripped, fallback: fallbackTitle), due: day)
        }
        return ReminderDraft(id: id, title: fallbackTitle)
    }

    /// Der Titel ohne Datum, außer davon bleibt nichts übrig („Termin“).
    private static func title(_ candidate: String, fallback: String) -> String {
        candidate == "Termin" || candidate.isEmpty ? fallback : candidate
    }

    private static func firstLine(of text: String) -> String {
        text.split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty } ?? text
    }
}
