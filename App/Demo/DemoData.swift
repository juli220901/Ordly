import Foundation
import SortedNotesCore
import SwiftData
import UIKit

/// Startet die App mit Beispieldaten, z. B. `-demo categories`. Für Screenshots in der CI.
enum DemoScene: String {
    /// Kategorie-Auswahl ohne Einführung
    case onboarding
    /// Feature I28
    case einfuehrung
    case editor
    case categories
    /// Ankreuzliste mit Abteilungen und zusammengefassten Einträgen
    case einkauf
    /// Ankreuzliste mit Fristen
    case todo
    /// Notizen mit Angeheftetem, ähnlichen Notizen und Wiedervorlage
    case business
    case settings
    /// Einstellungen → Kategorien
    case kategorien
    /// Einstellungen → Favoritenleiste
    case favoriten
    case papierkorb
    /// Einstellungen → Kategorien → Ideen & Projekte
    case stil
    /// Einstellungen → Verarbeitungsprotokoll
    case protokoll
    /// Einstellungen → Apple Notizen importieren (Feature I31)
    case import_ = "import"
    /// Feature F7: Notiz mit Terminvorschlag
    case termin
    /// Feature F8: Entwurf mit Fotos
    case foto
    /// Feature I11
    case archiv
    /// Fortschrittsbalken beim Einsortieren vieler importierter Notizen (Feature I31)
    case fortschritt
    /// Hinweis „Sonstiges neu sortieren?“ nach einer neuen Kategorie (Feature I33)
    case neusortieren
    /// Editor mit Checkliste, Aufzählung und nummerierter Liste (Feature I39)
    case listen
    /// Funktionen-Tour, Station „Deine Übersicht“ (Feature I38)
    case tour

    static let current: DemoScene? = {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-demo"), arguments.indices.contains(index + 1) else {
            return nil
        }
        return DemoScene(rawValue: arguments[index + 1])
    }()

    var initialPath: [Route] {
        switch self {
        case .categories, .neusortieren: [.categories]
        case .einkauf: [.categories, .category("einkauf")]
        case .todo: [.categories, .category("todo")]
        case .business: [.categories, .category("business")]
        case .papierkorb: [.categories, .trash]
        case .archiv: [.categories, .archive]
        // Die Notiz wird über ihre Kennung geöffnet, wie bei einer Wiedervorlage.
        case .termin: [.categories, .category("todo"), .reminder(DemoData.appointmentNoteID)]
        default: []
        }
    }

    var showsSettings: Bool {
        !settingsPath.isEmpty || self == .settings || self == .tour
    }

    var settingsPath: [SettingsRoute] {
        switch self {
        case .kategorien: [.categories]
        case .favoriten: [.favorites]
        case .stil: [.categories, .categoryOptions("business")]
        case .protokoll: [.processingLog]
        case .import_: [.importGuide]
        default: []
        }
    }

    /// Feature I38: Station der Szene `tour`, z. B. `-tourStep lock`. Standard: „Deine Übersicht“.
    static var tourStart: FeatureTour.Step {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: "-tourStep"), arguments.indices.contains(index + 1) else {
            return .overview
        }
        return FeatureTour.Step(rawValue: arguments[index + 1]) ?? .overview
    }

    var draft: String {
        switch self {
        case .editor: "Morgen Oma anrufen\nGeburtstagsgeschenk für Lea: Kletterkurs?"
        // Feature I39
        case .listen: "Umzug am Samstag\n● Transporter mieten\n○ Kartons besorgen\n\t○ Klebeband\n○ Helfer fragen\n\nMitbringen:\n• Akkuschrauber\n• Snacks für alle\n\nAblauf\n1. Küche\n2. Schlafzimmer\n3. Wohnzimmer, das ist am meisten Arbeit und dauert vermutlich bis zum Abend"
        default: ""
        }
    }

    var isOnboarding: Bool {
        self == .onboarding || self == .einfuehrung
    }
}

enum DemoData {
    /// Feature F7: Kennung der Beispielnotiz mit Termin (Szene `termin`).
    static let appointmentNoteID = "demo-termin"

    /// Muss vor dem Anlegen von `CategoryStore` und `ProcessingLogStore` laufen.
    static func prepareSettings(for scene: DemoScene) {
        let defaults = UserDefaults.standard
        defaults.set(!scene.isOnboarding, forKey: SettingsKey.onboardingCompleted)
        defaults.set(PaperStyle.lined.rawValue, forKey: SettingsKey.paperStyle)
        defaults.set(scene.draft, forKey: SettingsKey.draft)
        for feature in AppFeature.allCases {
            defaults.removeObject(forKey: feature.settingsKey)
        }
        defaults.set(true, forKey: AppFeature.favoritesBar.settingsKey)
        defaults.set(true, forKey: AppFeature.processingLog.settingsKey)
        defaults.removeObject(forKey: SettingsKey.suggestionDismissedAt)
        defaults.removeObject(forKey: SettingsKey.dismissedSimilarPairs)

        var configuration = CategoryConfiguration.default
        let wine = configuration.addCustomCategory(
            name: "Weinliste", symbol: "wineglass", hint: "Weine, die ich probieren oder kaufen möchte"
        )
        configuration.setFavorite(true, for: wine.id)
        configuration.setOptions(
            CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .bullets),
            for: "business"
        )
        configuration.setOptions(CategoryOptions(isLocked: true), for: "gedanken")
        configuration.setSelected(true, for: "gedanken")
        if let data = try? JSONEncoder().encode(configuration) {
            defaults.set(data, forKey: SettingsKey.categoryConfiguration)
        }
        // Feature I33: in der Szene `neusortieren` ist die Weinliste seit dem letzten Mal neu.
        let activeIDs = configuration.activeCategories.map(\.id)
        defaults.set(
            (scene == .neusortieren ? activeIDs.filter { $0 != wine.id } : activeIDs).sorted().joined(separator: ","),
            forKey: SettingsKey.resortCategorySnapshot
        )

        var log = ProcessingLog()
        log.add(ProcessingLogEntry(
            kind: .sorted, input: "Ich muss noch Milch und zwei Packungen Eier kaufen",
            result: "Einkaufsliste", durationMilliseconds: 412
        ))
        log.add(ProcessingLogEntry(
            kind: .processed, input: "Ich muss noch Milch und zwei Packungen Eier kaufen",
            result: "Milch\n2 Packungen Eier\nEinträge: Milch [Kühlregal] | 2 Packungen Eier [Kühlregal]",
            detail: "Einkaufsliste: Ankreuzliste · Aufs Nötigste gekürzt · Abteilungen", durationMilliseconds: 958
        ))
        if let data = try? JSONEncoder().encode(log) {
            defaults.set(data, forKey: SettingsKey.processingLog)
        }
    }

    @MainActor
    static func insertNotes(for scene: DemoScene, in context: ModelContext) {
        guard !scene.isOnboarding else { return }
        let now = Date.now
        let notes: [(String, String?, TimeInterval)] = [
            ("Hafermilch, Eier, Tomaten, Basilikum", "einkauf", 600),
            ("Spülmittel\nBackpapier", "einkauf", 7_200),
            ("Kaffeebohnen\nEier", "einkauf", 90_000),
            ("Steuererklärung bis Freitag", "todo", 20_000),
            ("Fahrrad zur Inspektion bringen", "todo", 30_000),
            ("Heute noch Oma anrufen", "todo", 3_000),
            ("Zahnarzt Dienstag 14 Uhr\nVersichertenkarte mitnehmen", "todo", 1_800),
            ("Dune Teil 3", "filme", 3_600),
            ("Severance Staffel 3", "filme", 200_000),
            ("Notiz-App mit KI-Sortierung\nEine App, die Notizen automatisch in Kategorien sortiert.\n• Sortierung per KI\n• läuft lokal auf dem iPhone",
             "business", 400_000),
            ("App, die Notizen automatisch in Kategorien sortiert, mit Listen", "business", 100_000),
            ("Notizen automatisch sortieren in Kategorien, als App mit Listen", "business", 50_000),
            ("Fahrradladen mit Café im Viertel", "business", 600_000),
            ("Vorbild: https://www.example.com/fahrradcafe", "business", 700_000),
            ("Der Gesang der Flusskrebse", "buecher", 500_000),
            ("Ofengemüse mit Feta und Honig", "rezepte", 300_000),
            ("Grüner Veltliner vom Weingut Bründlmayer", "weinliste", 250_000),
            ("Interessante Wolkenform heute gesehen", "sonstiges", 150_000),
            ("Fahrradkette ölen", "sonstiges", 140_000),
            ("Neuen Fahrradhelm kaufen", "sonstiges", 130_000),
            ("Fahrradtour an der Isar planen", "sonstiges", 120_000),
            ("Schlauch für das Fahrrad besorgen", "sonstiges", 110_000),
            ("Lea mag Bouldern", nil, 60),
        ]
        for (text, categoryID, age) in notes {
            let note = Note(text: text, createdAt: now - age, categoryID: categoryID, needsProcessing: false)
            context.insert(note)
            if categoryID == "einkauf" || categoryID == "todo" {
                for (position, entry) in NoteItemSplitter.items(from: text).enumerated() {
                    let item = ListItem(text: entry, position: position, isDone: entry == "Kaffeebohnen")
                    item.section = categoryID == "einkauf" ? DemoTextModel.aisle(for: entry).rawValue : nil
                    context.insert(item)
                    item.note = note
                }
            }
            if text.hasPrefix("Notiz-App") {
                note.isPinned = true
            }
            if text.hasPrefix("Zahnarzt") {
                note.reminderID = appointmentNoteID
            }
            if text.hasPrefix("Fahrradladen") {
                note.remindAt = now.addingTimeInterval(86_400)
                note.reminderID = "demo"
                // Feature F8
                let image = NoteImage(data: sampleImage(title: "Café", hue: 0.08), position: 0)
                image.analyzedAt = now
                context.insert(image)
                image.note = note
            }
        }

        // Feature I11
        for (text, categoryID, age) in [
            ("Geschenk für Papa: Werkzeugkasten", "geschenke", 2_000_000.0),
            ("Kinoabend: Oppenheimer", "filme", 3_000_000.0),
        ] {
            let note = Note(text: text, createdAt: now - age, categoryID: categoryID, needsProcessing: false)
            note.archivedAt = now - age / 2
            context.insert(note)
        }

        let trashed = Note(
            text: "Alter Einkaufszettel vom Wochenende", createdAt: now - 900_000,
            categoryID: "sonstiges", needsProcessing: false
        )
        trashed.deletedAt = now - 86_400
        context.insert(trashed)

        // Feature I31: viele frisch importierte, noch unsortierte Notizen.
        if scene == .fortschritt {
            for index in 1...40 {
                let note = Note(text: "Importierte Notiz \(index)", createdAt: now - Double(index) * 86_400)
                note.importKey = NoteImport.key(text: note.text, createdAt: note.createdAt)
                context.insert(note)
            }
        }
        try? context.save()
    }
}

extension DemoData {
    /// Feature F8: Fotos am Entwurf für die Szene `foto`, sonst keine.
    @MainActor
    static func prepareDraftImages(_ images: DraftImages, for scene: DemoScene) {
        images.removeAll()
        guard scene == .foto else { return }
        images.add(sampleImage(title: "Rezept", hue: 0.33))
        images.add(sampleImage(title: "Etikett", hue: 0.95))
    }

    /// Ein einfarbiges Beispielfoto mit Schrift, ohne Bilddateien im Projekt.
    static func sampleImage(title: String, hue: CGFloat) -> Data {
        let size = CGSize(width: 600, height: 600)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor(hue: hue, saturation: 0.45, brightness: 0.85, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 90, weight: .bold),
                .foregroundColor: UIColor.white,
            ]
            let text = title as NSString
            let textSize = text.size(withAttributes: attributes)
            text.draw(
                at: CGPoint(x: (size.width - textSize.width) / 2, y: (size.height - textSize.height) / 2),
                withAttributes: attributes
            )
        }
        return image.jpegData(compressionQuality: 0.8) ?? Data()
    }
}

/// Sortiert im Demo-Modus alles nach „Sonstiges“, ohne Sprachmodell.
struct DemoClassifier: NoteClassifier {
    func classify(_ note: String, among categories: [NoteCategory], examples: [SortingExample]) async throws -> String {
        // Langsam, damit der Fortschritt auf den Screenshots zu sehen ist.
        if DemoScene.current == .fortschritt {
            try await Task.sleep(for: .milliseconds(400))
        }
        return CategoryCatalog.otherID
    }
}

/// Ersetzt im Demo-Modus das Sprachmodell durch einfache Regeln.
struct DemoTextModel: NoteShortener, NoteRewriter, NoteSplitter, AisleAssigner, CategorySuggester {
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

    func aisles(for items: [String]) async throws -> [Aisle] {
        items.map(Self.aisle(for:))
    }

    func suggestCategory(for notes: [String], existing: [NoteCategory]) async throws -> CategorySuggestion? {
        let indices = notes.indices.filter { notes[$0].localizedCaseInsensitiveContains("fahrrad") }
        return CategorySuggestion(name: "Fahrrad", hint: "Reparaturen, Zubehör und Touren rund ums Fahrrad", noteIndices: indices)
    }

    static func aisle(for item: String) -> Aisle {
        let text = item.lowercased()
        if ["milch", "eier", "käse", "joghurt"].contains(where: { text.contains($0) }) { return .dairy }
        if ["tomate", "basilikum", "apfel", "salat"].contains(where: { text.contains($0) }) { return .produce }
        if ["spülmittel", "backpapier"].contains(where: { text.contains($0) }) { return .household }
        if ["kaffee", "nudeln", "reis"].contains(where: { text.contains($0) }) { return .pantry }
        return .other
    }
}
