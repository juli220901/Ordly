import Foundation
import SortedNotesCore

enum SettingsKey {
    static let onboardingCompleted = "onboardingCompleted"
    static let selectedCategories = "selectedCategories"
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

extension CategorySelection {
    /// Die aktuell gespeicherte Auswahl, außerhalb von Views ohne `@AppStorage`.
    static var stored: CategorySelection {
        UserDefaults.standard.string(forKey: SettingsKey.selectedCategories)
            .map(CategorySelection.init(rawValue:)) ?? .default
    }
}
