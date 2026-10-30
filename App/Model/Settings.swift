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
