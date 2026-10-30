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
    /// Einstellungen → Kategorien
    case kategorien
    /// Einstellungen → Favoritenleiste
    case favoriten
    case papierkorb
    /// Einstellungen → Kategorien → Business-Ideen
    case stil

    static let current: DemoScene? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-demo"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return DemoScene(rawValue: arguments[index + 1])
    }()

    var initialPath: [Route] {
        switch self {
        case .onboarding, .editor, .settings, .kategorien, .favoriten, .stil: []
        case .papierkorb: [.categories, .trash]
        case .categories: [.categories]
        case .einkauf: [.categories, .category("einkauf")]
        }
    }

    var showsSettings: Bool {
        !settingsPath.isEmpty || self == .settings
    }

    var settingsPath: [SettingsRoute] {
        switch self {
        case .kategorien: [.categories]
        case .favoriten: [.favorites]
        case .stil: [.categories, .categoryOptions("business")]
        default: []
        }
    }
}

enum DemoData {
    /// Muss vor dem Anlegen des `CategoryStore` laufen, der die Einstellungen liest.
    static func prepareSettings(for scene: DemoScene) {
        let defaults = UserDefaults.standard
        defaults.set(scene != .onboarding, forKey: SettingsKey.onboardingCompleted)
        defaults.set(PaperStyle.lined.rawValue, forKey: SettingsKey.paperStyle)
        defaults.set(scene == .editor ? "Morgen Oma anrufen\nGeburtstagsgeschenk für Lea: Kletterkurs?" : "",
                     forKey: SettingsKey.draft)
        for feature in AppFeature.allCases {
            defaults.removeObject(forKey: feature.settingsKey)
        }
        defaults.set(true, forKey: AppFeature.favoritesBar.settingsKey)

        var configuration = CategoryConfiguration.default
        let wine = configuration.addCustomCategory(
            name: "Weinliste", symbol: "wineglass", hint: "Weine, die ich probieren oder kaufen möchte"
        )
        configuration.setFavorite(true, for: wine.id)
        configuration.setOptions(
            CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .structured),
            for: "business"
        )
        if let data = try? JSONEncoder().encode(configuration) {
            defaults.set(data, forKey: SettingsKey.categoryConfiguration)
        }
    }

    @MainActor
    static func insertNotes(for scene: DemoScene, in context: ModelContext) {
        guard scene != .onboarding else { return }
        let now = Date.now
        let notes: [(String, String?, TimeInterval)] = [
            ("Hafermilch, Eier, Tomaten, Basilikum", "einkauf", 600),
            ("Spülmittel\nBackpapier", "einkauf", 7_200),
            ("Kaffeebohnen", "einkauf", 90_000),
            ("Dune Teil 3", "filme", 3_600),
            ("Severance Staffel 3", "filme", 200_000),
            ("Notiz-App mit KI-Sortierung\nEine App, die Notizen automatisch in Kategorien sortiert.\n• Sortierung per KI\n• läuft lokal auf dem iPhone\n• Ankreuzlisten", "business", 400_000),
            ("Steuererklärung bis Ende Juli", "todo", 20_000),
            ("Der Gesang der Flusskrebse", "buecher", 500_000),
            ("Ofengemüse mit Feta und Honig", "rezepte", 300_000),
            ("Grüner Veltliner vom Weingut Bründlmayer", "weinliste", 250_000),
            ("Interessante Wolkenform heute gesehen", "sonstiges", 150_000),
            ("Lea mag Bouldern", nil, 60),
        ]
        let trashed = Note(text: "Alter Einkaufszettel vom Wochenende", createdAt: now - 900_000, categoryID: "sonstiges", needsProcessing: false)
        trashed.deletedAt = now - 86_400
        context.insert(trashed)
        for (text, categoryID, age) in notes {
            let note = Note(text: text, createdAt: now - age, categoryID: categoryID, needsProcessing: false)
            context.insert(note)
            if categoryID == "einkauf" {
                for (position, entry) in NoteItemSplitter.items(from: text).enumerated() {
                    let item = ListItem(text: entry, position: position, isDone: entry == "Kaffeebohnen")
                    context.insert(item)
                    item.note = note
                }
            }
        }
        try? context.save()
    }
}

/// Sortiert im Demo-Modus alles nach „Sonstiges“, ohne Sprachmodell.
struct DemoClassifier: NoteClassifier {
    func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
        CategoryCatalog.otherID
    }
}

/// Ersetzt im Demo-Modus das Sprachmodell: zerlegt nur nach Zeilen und Kommas,
/// teilt nicht auf und lässt den Text unverändert.
struct DemoTextModel: NoteShortener, NoteRewriter, NoteSplitter {
    func essentials(of note: String, in category: NoteCategory, correctingSpelling: Bool) async throws -> [String] {
        NoteItemSplitter.items(from: note)
    }

    func correct(_ note: String, in category: NoteCategory) async throws -> String {
        note
    }

    func polish(_ note: String, style: PolishStyle, in category: NoteCategory) async throws -> PolishedText {
        PolishedText(text: note)
    }

    func segments(of note: String) async throws -> [String] {
        [note]
    }
}
