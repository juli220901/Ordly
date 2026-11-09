import Foundation

/// Feature F7: Wie erkannte Termine in den Kalender kommen.
public enum CalendarEntryMode: String, CaseIterable, Identifiable, Sendable {
    /// Knopf im Hinweis nach dem Sortieren, Antippen öffnet Apples Dialog.
    case suggest
    /// Apples Dialog öffnet sich direkt nach dem Sortieren.
    case openDialog
    /// Ohne Rückfrage eintragen. Braucht einmal die Erlaubnis, Termine hinzuzufügen.
    case automatic

    public static let settingsKey = "calendarEntryMode"
    public static let defaultMode = CalendarEntryMode.openDialog

    public var id: Self { self }

    public var title: String {
        switch self {
        case .suggest: "Vorschlagen"
        case .openDialog: "Dialog direkt öffnen"
        case .automatic: "Automatisch eintragen"
        }
    }

    public var summary: String {
        switch self {
        case .suggest:
            "Nach dem Sortieren erscheint „In den Kalender“. Antippen öffnet Apples Dialog."
        case .openDialog:
            "Nach dem Sortieren öffnet sich gleich Apples Dialog. Du tippst nur noch „Hinzufügen“."
        case .automatic:
            "Termine landen ohne Rückfrage in deinem Standardkalender. Ordly darf dafür Termine hinzufügen, deinen Kalender aber nicht lesen."
        }
    }
}
