import Foundation
import SortedNotesCore

enum SettingsKey {
    static let onboardingCompleted = "onboardingCompleted"
    /// Kategorie-Auswahl aus der ersten Version, nur noch für die Migration gelesen.
    static let selectedCategories = "selectedCategories"
    static let categoryConfiguration = "categoryConfiguration"
    static let paperStyle = "paperStyle"
    /// Text, der gerade im Editor steht und noch nicht als Notiz gespeichert ist.
    static let draft = "draft"
    /// Feature I18
    static let processingLog = "processingLog"
    /// Feature I21: Anzahl der Notizen in „Sonstiges“ beim letzten abgelehnten Vorschlag.
    static let suggestionDismissedAt = "categorySuggestionDismissedAt"
    /// Feature I24: abgelehnte Paare ähnlicher Notizen.
    static let dismissedSimilarPairs = "dismissedSimilarPairs"
    /// Feature I33: aktive Kategorien beim letzten Neusortieren (mit Komma getrennt).
    static let resortCategorySnapshot = "resortCategorySnapshot"
    /// Feature I39: Stand der einmaligen Formatierung importierter Notizen.
    static let importFormatVersion = "importFormatVersion"
}

enum PaperStyle: String, CaseIterable, Identifiable {
    case blank
    case lined

    var id: Self { self }

    var title: String {
        switch self {
        case .blank: "Weiß"
        case .lined: "Liniert"
        }
    }
}

extension AppFeature {
    /// Aktueller Schalterstand, außerhalb von Views ohne `@AppStorage`.
    var isEnabled: Bool {
        UserDefaults.standard.object(forKey: settingsKey) as? Bool ?? isEnabledByDefault
    }
}

extension Note {
    /// Feature I23: erkannte Frist, wenn Funktion und Kategorie-Einstellung es erlauben.
    func deadline(using configuration: CategoryConfiguration) -> Date? {
        guard AppFeature.deadlines.isEnabled,
              let categoryID,
              configuration.options(for: categoryID).detectsDeadlines else { return nil }
        return DeadlineParser.deadline(in: originalText ?? text, relativeTo: createdAt, calendar: .current)
    }

    /// Feature F7: erkannter Termin, wenn die Funktion an ist und er noch bevorsteht.
    func appointment(now: Date = .now) -> AppointmentSuggestion? {
        guard AppFeature.calendarEvents.isEnabled, deletedAt == nil else { return nil }
        let suggestion = AppointmentDetector.appointment(
            in: originalText ?? text,
            relativeTo: createdAt,
            allowsAllDay: categoryID.map { AppointmentDetector.allDayCategoryIDs.contains($0) } ?? false,
            calendar: .current
        )
        guard let suggestion, suggestion.end > now else { return nil }
        return suggestion
    }
}
