import Foundation
import SortedNotesCore
import SwiftData

/// Startet die App mit Beispieldaten, z. B. `-demo categories`. Für Screenshots in der CI.
enum DemoScene: String {
    case onboarding
    case editor
    case categories
    case einkauf
    case settings

    static let current: DemoScene? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-demo"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return DemoScene(rawValue: arguments[index + 1])
    }()

    var initialPath: [Route] {
        switch self {
        case .onboarding, .editor, .settings: []
        case .categories: [.categories]
        case .einkauf: [.categories, .category("einkauf")]
        }
    }
}

enum DemoData {
    @MainActor
    static func prepare(_ scene: DemoScene, in context: ModelContext) {
        let defaults = UserDefaults.standard
        defaults.set(scene != .onboarding, forKey: SettingsKey.onboardingCompleted)
        defaults.set(CategorySelection.default.rawValue, forKey: SettingsKey.selectedCategories)
        defaults.set(PaperStyle.lined.rawValue, forKey: SettingsKey.paperStyle)
        defaults.set(scene == .editor ? "Morgen Oma anrufen\nGeburtstagsgeschenk für Lea: Kletterkurs?" : "",
                     forKey: SettingsKey.draft)

        guard scene != .onboarding else { return }
        let now = Date.now
        let notes: [(String, String?, TimeInterval)] = [
            ("Hafermilch, Eier, Tomaten, Basilikum", "einkauf", 600),
            ("Spülmittel und Backpapier", "einkauf", 7_200),
            ("Kaffeebohnen", "einkauf", 90_000),
            ("Dune Teil 3 im Kino anschauen", "filme", 3_600),
            ("Severance Staffel 3", "filme", 200_000),
            ("App, die Notizen automatisch sortiert", "business", 400_000),
            ("Steuererklärung bis Ende Juli", "todo", 20_000),
            ("Der Gesang der Flusskrebse", "buecher", 500_000),
            ("Ofengemüse mit Feta und Honig", "rezepte", 300_000),
            ("Interessante Wolkenform heute gesehen", "sonstiges", 150_000),
            ("Lea mag Bouldern", nil, 60),
        ]
        for (text, categoryID, age) in notes {
            context.insert(Note(text: text, createdAt: now - age, categoryID: categoryID))
        }
        try? context.save()
    }
}

/// Sortiert im Demo-Modus alles nach „Sonstiges“, ohne Sprachmodell.
struct DemoClassifier: NoteClassifier {
    func classify(_ note: String, among categories: [NoteCategory]) async throws -> String {
        CategoryCatalog.otherID
    }
}
