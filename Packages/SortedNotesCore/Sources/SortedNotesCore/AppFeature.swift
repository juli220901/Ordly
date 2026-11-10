/// Zusatzfunktionen, die man in den Einstellungen einzeln ausschalten kann,
/// damit die App so schlicht bleibt, wie man sie haben möchte.
///
/// Nur Funktionen mit sichtbaren Elementen in der Oberfläche (oder einem
/// grundlegend anderen Verhalten) bekommen einen Eintrag. Neue Funktion: Fall
/// hinzufügen, Texte, Gruppe und Standardwert festlegen, in der Oberfläche über
/// `@AppStorage(feature.settingsKey)` bzw. `feature.isEnabled` abfragen und in
/// `docs/FEATURE-SCHALTER.md` eintragen. Reihenfolge = Reihenfolge in den
/// Einstellungen.
public enum AppFeature: String, CaseIterable, Identifiable, Sendable {
    case automaticSorting
    case splitNotes
    case categorySuggestions
    case resortOther
    case otherSuggestions
    case resortAll
    case sortButton
    case sortingFeedback
    case quickChange
    case askWhenUnsure
    case favoritesBar
    case images
    case textLists
    case mergeDuplicates
    case aisleGrouping
    case deadlines
    case pinning
    case similarNotes
    case search
    case allNotes
    case newNoteButton
    case manageCategories
    case arrangeCategories
    case trash
    case archive
    case linkPreviews
    case reminders
    case calendarEvents
    case remindersApp
    case categoryLock
    case introduction
    case featureTour
    case widgets
    case importNotes
    case iCloudSync
    case processingLog

    /// Abschnitte in den Einstellungen.
    public enum Group: String, CaseIterable, Sendable {
        case sorting
        case editor
        case notes
        case privacy
        case general
        case development

        public var title: String {
            switch self {
            case .sorting: "Sortieren"
            case .editor: "Editor"
            case .notes: "Listen & Notizen"
            case .privacy: "Erinnern & Schützen"
            case .general: "Allgemein"
            case .development: "Entwicklung"
            }
        }
    }

    public var id: String { rawValue }

    /// Schlüssel in `UserDefaults`.
    public var settingsKey: String { "feature.\(rawValue)" }

    /// Nummer in `docs/FEATURES.md`.
    public var listID: String {
        switch self {
        case .automaticSorting, .favoritesBar: "F6"
        case .splitNotes: "I1"
        case .categorySuggestions: "I21"
        case .resortOther: "I33"
        case .otherSuggestions: "I35"
        case .resortAll: "I36"
        case .sortButton: "F3"
        case .sortingFeedback: "–"
        case .quickChange: "I17"
        case .askWhenUnsure: "F5"
        case .mergeDuplicates: "I19"
        case .aisleGrouping: "I20"
        case .deadlines: "I23"
        case .pinning: "I26"
        case .similarNotes: "I24"
        case .search: "I4"
        case .allNotes: "I29"
        case .newNoteButton: "I30"
        case .manageCategories: "I32"
        case .arrangeCategories: "I37"
        case .trash: "I5"
        case .reminders: "I22"
        case .calendarEvents: "F7"
        case .categoryLock: "I25"
        case .introduction: "I28"
        case .featureTour: "I38"
        case .processingLog: "I18"
        case .images: "F8"
        case .archive: "I11"
        case .linkPreviews: "I10"
        case .remindersApp: "I3"
        case .widgets: "I6"
        case .importNotes: "I31"
        case .iCloudSync: "I12"
        case .textLists: "I39"
        }
    }

    public var group: Group {
        switch self {
        case .automaticSorting, .splitNotes, .categorySuggestions, .resortOther, .otherSuggestions, .resortAll, .askWhenUnsure: .sorting
        case .sortButton, .sortingFeedback, .quickChange, .favoritesBar, .images, .textLists: .editor
        case .mergeDuplicates, .aisleGrouping, .deadlines, .pinning, .similarNotes, .search, .allNotes, .newNoteButton, .manageCategories, .arrangeCategories, .trash, .archive, .linkPreviews: .notes
        case .reminders, .calendarEvents, .remindersApp, .categoryLock: .privacy
        case .introduction, .featureTour, .widgets, .importNotes, .iCloudSync: .general
        case .processingLog: .development
        }
    }

    public var title: String {
        switch self {
        case .automaticSorting: "Automatisch sortieren"
        case .splitNotes: "Notizen aufteilen"
        case .categorySuggestions: "Neue Kategorien vorschlagen"
        case .resortOther: "Sonstiges neu sortieren"
        case .otherSuggestions: "Vorschläge in Sonstiges"
        case .resortAll: "Alle Notizen neu sortieren"
        case .sortButton: "Einsortieren-Knopf"
        case .sortingFeedback: "Rückmeldung nach dem Sortieren"
        case .quickChange: "„Ändern“ in der Rückmeldung"
        case .askWhenUnsure: "Rückfrage bei Unsicherheit"
        case .favoritesBar: "Favoritenleiste"
        case .mergeDuplicates: "Gleiche Einträge zusammenfassen"
        case .aisleGrouping: "Nach Abteilungen gruppieren"
        case .deadlines: "Fristen erkennen"
        case .pinning: "Notizen anheften"
        case .similarNotes: "Ähnliche Notizen erkennen"
        case .search: "Suche"
        case .allNotes: "Alle Notizen"
        case .newNoteButton: "Neue Notiz aus den Listen"
        case .manageCategories: "Kategorien in der Übersicht verwalten"
        case .arrangeCategories: "Kategorien anordnen"
        case .trash: "Papierkorb"
        case .reminders: "Wiedervorlage"
        case .calendarEvents: "Termine in den Kalender"
        case .categoryLock: "Kategorien sperren"
        case .introduction: "Einführung beim ersten Start"
        case .featureTour: "Funktionen-Tour"
        case .processingLog: "Verarbeitungsprotokoll"
        case .images: "Fotos in Notizen"
        case .archive: "Archiv"
        case .linkPreviews: "Link-Vorschau"
        case .remindersApp: "An Erinnerungen übergeben"
        case .widgets: "Widgets"
        case .importNotes: "Import aus Apple Notizen"
        case .iCloudSync: "iCloud-Sync"
        case .textLists: "Listen im Editor"
        }
    }

    public var summary: String {
        switch self {
        case .automaticSorting:
            "Apple Intelligence sortiert neue Notizen beim Schließen ein. Ausgeschaltet sortierst du selbst, z. B. über die Favoritenleiste."
        case .splitNotes:
            "Enthält eine Notiz mehrere Themen, z. B. Einkäufe und einen Film, wird sie auf die passenden Kategorien verteilt."
        case .categorySuggestions:
            "Landen viele ähnliche Notizen in „Sonstiges“, schlägt die Kategorien-Übersicht eine passende neue Kategorie vor."
        case .resortOther:
            "Notizen aus „Sonstiges“ noch einmal sortieren lassen, z. B. nach neuen Kategorien. Von dir dorthin verschobene bleiben."
        case .resortAll:
            "Knopf in den Einstellungen, der alle Notizen noch einmal sortiert, z. B. nach neuen Kategorien. Von dir verschobene, abgehakte und gesperrte bleiben."
        case .otherSuggestions:
            "War sich Apple Intelligence bei importierten oder neu sortierten Notizen nicht sicher, stehen sie in „Sonstiges“ mit Knöpfen für die möglichen Kategorien."
        case .sortButton:
            "Knopf im Editor, um eine Notiz sofort einzusortieren. Ohne ihn wird beim Schließen der App sortiert."
        case .sortingFeedback:
            "Kurzer Hinweis oben im Bild, in welche Kategorie eine Notiz einsortiert wurde."
        case .quickChange:
            "Im Hinweis nach dem Sortieren wählst du mit „Ändern“ direkt eine andere Kategorie."
        case .askWhenUnsure:
            "Ist sich Apple Intelligence nicht sicher, fragt der Hinweis nach dem Sortieren nach, z. B. „Oder Bücher?“. Das Sortieren dauert dann etwa doppelt so lange."
        case .favoritesBar:
            "Leiste über der Tastatur, mit der du eine Notiz mit einem Tipp in eine Kategorie legst."
        case .mergeDuplicates:
            "Gleiche Einträge in Ankreuzlisten erscheinen nur einmal, z. B. „Milch ×2“."
        case .aisleGrouping:
            "Ankreuzlisten lassen sich pro Kategorie nach Abteilungen im Supermarkt gruppieren, z. B. Obst & Gemüse oder Kühlregal."
        case .deadlines:
            "Fristen wie „bis Freitag“ oder „12.11.“ werden erkannt und angezeigt, Überfälliges steht oben. Pro Kategorie einstellbar."
        case .pinning:
            "Wichtige Notizen lassen sich in ihrer Kategorie oben anheften."
        case .similarNotes:
            "Ähnliche Notizen in einer Kategorie werden erkannt und zum Zusammenführen angeboten."
        case .allNotes:
            "Eintrag „Alle Notizen“ in der Kategorien-Übersicht: alle Notizen aus allen Kategorien, die neuesten zuerst."
        case .manageCategories:
            "Unten in der Kategorien-Übersicht: Kategorien auswählen und neue anlegen, ohne Umweg über die Einstellungen."
        case .arrangeCategories:
            "Kategorien in der Übersicht oben anheften (nach rechts wischen) und über „Bearbeiten“ in deine Reihenfolge schieben."
        case .newNoteButton:
            "Knopf unten rechts in Kategorien und Listen, der direkt zum leeren Blatt springt."
        case .search:
            "Suchfeld in der Kategorien-Übersicht, um alle Notizen zu durchsuchen."
        case .trash:
            "Gelöschte Notizen bleiben 30 Tage im Papierkorb und lassen sich wiederherstellen. Ausgeschaltet wird sofort endgültig gelöscht."
        case .reminders:
            "Eine Notiz zu einem Zeitpunkt wieder anzeigen lassen, z. B. „morgen früh“, per Mitteilung."
        case .calendarEvents:
            "Erkennt Termine wie „Zahnarzt Dienstag 14 Uhr“ und schlägt vor, sie in den Kalender einzutragen. Du bestätigst jeden Termin selbst."
        case .categoryLock:
            "Einzelne Kategorien wie Tagebuch oder Finanzen mit Face ID sperren. Pro Kategorie einstellbar."
        case .introduction:
            "Kurze Einführung beim ersten Start, in der sich eine Beispielnotiz einsortiert."
        case .featureTour:
            "Eintrag oben in den Einstellungen, der alle Funktionen mit kleinen Animationen nacheinander vorstellt."
        case .processingLog:
            "Zeigt für die letzten Notizen Original, Kategorie und Ergebnis von Apple Intelligence, zum Kopieren und Weitergeben."
        case .images:
            "Fotos aus der Mediathek, der Kamera oder der Zwischenablage an eine Notiz hängen. Text auf dem Foto hilft beim Sortieren."
        case .archive:
            "Erledigte Notizen archivieren statt löschen. Sie verschwinden aus der Kategorie und bleiben im Archiv auffindbar."
        case .linkPreviews:
            "Zeigt für Links in Notizen Titel und Vorschaubild der Webseite. Dafür lädt Ordly die Seite aus dem Internet."
        case .remindersApp:
            "To-dos und Einkaufslisten in Apples Erinnerungen-App übernehmen. Du wählst vorher aus, was übernommen wird."
        case .widgets:
            "Widgets für Home- und Sperrbildschirm: neue Notiz mit einem Tipp und eine Kategorie deiner Wahl auf einen Blick, z. B. die Einkaufsliste."
        case .importNotes:
            "Aktion für die Kurzbefehle-App, mit der du deine Apple Notizen nach Ordly holst. Ordly sortiert sie danach ein."
        case .textLists:
            "Leiste über der Tastatur für Checklisten, Aufzählungen und nummerierte Listen wie in Apple Notizen. „-“ oder „*“ und ein Leerzeichen beginnen eine Liste."
        case .iCloudSync:
            "Notizen und Kategorien über iCloud mit deinen anderen Geräten abgleichen. Wirkt nach dem nächsten Start der App."
        }
    }

    public var symbol: String {
        switch self {
        case .automaticSorting: "sparkles"
        case .splitNotes: "scissors"
        case .categorySuggestions: "wand.and.stars"
        case .resortOther: "arrow.triangle.2.circlepath"
        case .otherSuggestions: "hand.tap"
        case .resortAll: "arrow.clockwise"
        case .sortButton: "tray.and.arrow.down"
        case .sortingFeedback: "text.bubble"
        case .quickChange: "arrow.triangle.swap"
        case .askWhenUnsure: "questionmark.bubble"
        case .favoritesBar: "star"
        case .mergeDuplicates: "square.stack.3d.up"
        case .aisleGrouping: "basket"
        case .deadlines: "clock.badge.exclamationmark"
        case .pinning: "pin"
        case .similarNotes: "rectangle.on.rectangle"
        case .search: "magnifyingglass"
        case .allNotes: "tray.full"
        case .newNoteButton: "square.and.pencil"
        case .manageCategories: "folder.badge.plus"
        case .arrangeCategories: "arrow.up.arrow.down"
        case .trash: "trash"
        case .reminders: "bell"
        case .calendarEvents: "calendar.badge.plus"
        case .categoryLock: "lock"
        case .introduction: "play.circle"
        case .featureTour: "map"
        case .processingLog: "list.bullet.clipboard"
        case .images: "photo"
        case .archive: "archivebox"
        case .linkPreviews: "link"
        case .remindersApp: "list.bullet.rectangle"
        case .widgets: "widget.small"
        case .importNotes: "square.and.arrow.down"
        case .iCloudSync: "icloud"
        case .textLists: "checklist"
        }
    }

    public var isEnabledByDefault: Bool {
        switch self {
        case .favoritesBar, .processingLog, .iCloudSync, .askWhenUnsure: false
        default: true
        }
    }
}
