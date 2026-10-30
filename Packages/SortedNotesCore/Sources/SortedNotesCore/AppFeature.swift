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
    case sortButton
    case sortingFeedback
    case favoritesBar
    case search

    public var id: String { rawValue }

    /// Schlüssel in `UserDefaults`.
    public var settingsKey: String { "feature.\(rawValue)" }

    public var title: String {
        switch self {
        case .automaticSorting: "Automatisch sortieren"
        case .sortButton: "Einsortieren-Knopf"
        case .sortingFeedback: "Rückmeldung nach dem Sortieren"
        case .favoritesBar: "Favoritenleiste"
        case .search: "Suche"
        }
    }

    public var summary: String {
        switch self {
        case .automaticSorting:
            "Apple Intelligence sortiert neue Notizen beim Schließen ein. Ausgeschaltet sortierst du selbst, z. B. über die Favoritenleiste."
        case .sortButton:
            "Knopf im Editor, um eine Notiz sofort einzusortieren. Ohne ihn wird beim Schließen der App sortiert."
        case .sortingFeedback:
            "Kurzer Hinweis oben im Bild, in welche Kategorie eine Notiz einsortiert wurde."
        case .favoritesBar:
            "Leiste über der Tastatur, mit der du eine Notiz mit einem Tipp in eine Kategorie legst."
        case .search:
            "Suchfeld in der Kategorien-Übersicht, um alle Notizen zu durchsuchen."
        }
    }

    public var symbol: String {
        switch self {
        case .automaticSorting: "sparkles"
        case .sortButton: "tray.and.arrow.down"
        case .sortingFeedback: "text.bubble"
        case .favoritesBar: "star"
        case .search: "magnifyingglass"
        }
    }

    public var isEnabledByDefault: Bool {
        switch self {
        case .automaticSorting, .sortButton, .sortingFeedback, .search: true
        case .favoritesBar: false
        }
    }
}
