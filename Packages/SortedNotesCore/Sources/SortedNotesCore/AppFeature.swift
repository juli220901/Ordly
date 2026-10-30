/// Zusatzfunktionen, die man in den Einstellungen einzeln ausschalten kann,
/// damit die App so schlicht bleibt, wie man sie haben möchte.
///
/// Nur Funktionen mit sichtbaren Elementen in der Oberfläche (oder einem
/// grundlegend anderen Verhalten) bekommen einen Eintrag. Neue Funktion: Fall
/// hinzufügen, Texte und Standardwert festlegen, in der Oberfläche über
/// `@AppStorage(feature.settingsKey)` abfragen. Reihenfolge = Reihenfolge in
/// den Einstellungen.
public enum AppFeature: String, CaseIterable, Identifiable, Sendable {
    case automaticSorting
    case splitNotes
    case sortButton
    case sortingFeedback
    case favoritesBar
    case search
    case trash

    public var id: String { rawValue }

    /// Schlüssel in `UserDefaults`.
    public var settingsKey: String { "feature.\(rawValue)" }

    public var title: String {
        switch self {
        case .automaticSorting: "Automatisch sortieren"
        case .splitNotes: "Notizen aufteilen"
        case .sortButton: "Einsortieren-Knopf"
        case .sortingFeedback: "Rückmeldung nach dem Sortieren"
        case .favoritesBar: "Favoritenleiste"
        case .search: "Suche"
        case .trash: "Papierkorb"
        }
    }

    public var summary: String {
        switch self {
        case .automaticSorting:
            "Apple Intelligence sortiert neue Notizen beim Schließen ein. Ausgeschaltet sortierst du selbst, z. B. über die Favoritenleiste."
        case .splitNotes:
            "Enthält eine Notiz mehrere Themen, z. B. Einkäufe und einen Film, wird sie auf die passenden Kategorien verteilt."
        case .sortButton:
            "Knopf im Editor, um eine Notiz sofort einzusortieren. Ohne ihn wird beim Schließen der App sortiert."
        case .sortingFeedback:
            "Kurzer Hinweis oben im Bild, in welche Kategorie eine Notiz einsortiert wurde."
        case .favoritesBar:
            "Leiste über der Tastatur, mit der du eine Notiz mit einem Tipp in eine Kategorie legst."
        case .search:
            "Suchfeld in der Kategorien-Übersicht, um alle Notizen zu durchsuchen."
        case .trash:
            "Gelöschte Notizen bleiben 30 Tage im Papierkorb und lassen sich wiederherstellen. Ausgeschaltet wird sofort endgültig gelöscht."
        }
    }

    public var symbol: String {
        switch self {
        case .automaticSorting: "sparkles"
        case .sortButton: "tray.and.arrow.down"
        case .sortingFeedback: "text.bubble"
        case .favoritesBar: "star"
        case .search: "magnifyingglass"
        case .splitNotes: "scissors"
        case .trash: "trash"
        }
    }

    public var isEnabledByDefault: Bool {
        switch self {
        case .automaticSorting, .splitNotes, .sortButton, .sortingFeedback, .search, .trash: true
        case .favoritesBar: false
        }
    }
}
