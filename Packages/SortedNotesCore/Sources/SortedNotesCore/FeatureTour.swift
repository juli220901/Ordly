/// Feature I38: Funktionen-Tour in den Einstellungen. Jede Station stellt eine
/// Handvoll verwandter Funktionen mit einer kleinen Animation vor.
///
/// Neue Funktion in `AppFeature`: einer Station zuordnen oder in `hiddenFeatures`
/// aufnehmen. Der Test `everyFeatureIsInTheTour` erinnert daran.
public enum FeatureTour {
    public enum Step: String, CaseIterable, Identifiable, Sendable {
        case sorting
        case splitting
        case other
        case editor
        case checklists
        case overview
        case notes
        case tidyUp
        case remember
        case lock
        case everywhere

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .sorting: "Schreiben, Ordly sortiert"
            case .splitting: "Mehrere Themen in einer Notiz"
            case .other: "„Sonstiges“ bleibt klein"
            case .editor: "Schneller ablegen"
            case .checklists: "Listen, die mitdenken"
            case .overview: "Deine Übersicht"
            case .notes: "Wichtiges im Blick"
            case .tidyUp: "Aufräumen ohne Reue"
            case .remember: "Nichts vergessen"
            case .lock: "Privates bleibt privat"
            case .everywhere: "Ordly überall"
            }
        }

        public var text: String {
            switch self {
            case .sorting:
                "Schreib einfach auf das leere Blatt. Beim Schließen der App sortiert Apple Intelligence die Notiz ein, lokal auf deinem iPhone. Ein kurzer Hinweis zeigt, wo sie gelandet ist."
            case .splitting:
                "Steht in einer Notiz mehr als ein Thema, verteilt Ordly die Teile auf die passenden Kategorien."
            case .other:
                "Was nirgends passt, landet in „Sonstiges“. Sammelt sich dort Ähnliches, schlägt Ordly eine neue Kategorie vor und sortiert auf Wunsch neu."
            case .editor:
                "Checklisten und Aufzählungen schreibst du wie in Apple Notizen. Mit der Favoritenleiste legst du eine Notiz mit einem Tipp ab, Fotos hängst du direkt an."
            case .checklists:
                "Einkäufe und To-dos werden zu Ankreuzlisten: nach Abteilungen im Supermarkt gruppiert, doppelte Einträge zusammengefasst, Fristen erkannt."
            case .overview:
                "Hefte deine wichtigsten Kategorien oben an und bring sie in deine Reihenfolge. Die Suche und „Alle Notizen“ finden alles wieder."
            case .notes:
                "Wichtige Notizen heftest du in ihrer Kategorie oben an. Ähnliche Notizen werden zum Zusammenführen angeboten, Links zeigen eine Vorschau."
            case .tidyUp:
                "Erledigtes wandert ins Archiv statt in den Müll. Und was du löschst, bleibt noch 30 Tage im Papierkorb."
            case .remember:
                "Lass dir eine Notiz später wieder anzeigen. Termine trägst du mit einem Tipp in den Kalender ein, Listen übergibst du an Erinnerungen."
            case .lock:
                "Tagebuch, Finanzen oder Gesundheit sperrst du mit Face ID. Gesperrte Kategorien tauchen nirgends sonst auf."
            case .everywhere:
                "Widgets bringen deine Einkaufsliste auf den Home-Bildschirm. Deine Apple Notizen holst du per Kurzbefehl, iCloud hält alle Geräte gleich."
            }
        }

        /// Kurz, wo man die Funktion findet.
        public var hint: String {
            switch self {
            case .sorting: "Sofort sortieren: Knopf oben im Editor. Falsch einsortiert? „Ändern“ im Hinweis."
            case .splitting: "Passiert von selbst, z. B. bei „Milch kaufen und Dune schauen“."
            case .other: "Der Vorschlag erscheint oben in der Kategorien-Übersicht."
            case .editor: "Listen: Knöpfe über der Tastatur oder „-“ und Leerzeichen. Kreis antippen zum Abhaken."
            case .checklists: "Pro Kategorie einstellbar unter Einstellungen → Kategorien."
            case .overview: "Kategorie nach rechts wischen zum Anheften, „Bearbeiten“ zum Verschieben."
            case .notes: "Notiz lange drücken oder nach rechts wischen zum Anheften."
            case .tidyUp: "Notiz nach links wischen. Archiv und Papierkorb stehen unten in der Übersicht."
            case .remember: "Glocke und Kalender findest du oben in jeder Notiz."
            case .lock: "Einstellungen → Kategorien → Kategorie wählen → Sperren."
            case .everywhere: "Widget: Home-Bildschirm lange drücken → Bearbeiten → Ordly."
            }
        }

        public var symbol: String {
            switch self {
            case .sorting: "sparkles"
            case .splitting: "scissors"
            case .other: "wand.and.stars"
            case .editor: "star"
            case .checklists: "checklist"
            case .overview: "pin"
            case .notes: "pin.circle"
            case .tidyUp: "archivebox"
            case .remember: "bell"
            case .lock: "faceid"
            case .everywhere: "widget.small"
            }
        }

        /// Funktionen, die diese Station vorstellt.
        public var features: [AppFeature] {
            switch self {
            case .sorting: [.automaticSorting, .sortButton, .sortingFeedback, .quickChange, .askWhenUnsure]
            case .splitting: [.splitNotes]
            case .other: [.categorySuggestions, .resortOther, .otherSuggestions, .resortAll]
            case .editor: [.textLists, .favoritesBar, .images]
            case .checklists: [.aisleGrouping, .mergeDuplicates, .deadlines]
            case .overview: [.arrangeCategories, .manageCategories, .search, .allNotes]
            case .notes: [.pinning, .similarNotes, .linkPreviews, .newNoteButton]
            case .tidyUp: [.archive, .trash]
            case .remember: [.reminders, .calendarEvents, .remindersApp]
            case .lock: [.categoryLock]
            case .everywhere: [.widgets, .importNotes, .iCloudSync]
            }
        }

        /// Ausgeschaltet, wenn keine der vorgestellten Funktionen an ist.
        public func isEnabled(_ isFeatureEnabled: (AppFeature) -> Bool) -> Bool {
            features.contains(where: isFeatureEnabled)
        }
    }

    /// Funktionen ohne eigene Station: Einführung, die Tour selbst, Entwickleroptionen.
    public static let hiddenFeatures: Set<AppFeature> = [.introduction, .featureTour, .processingLog]
}
