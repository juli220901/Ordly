/// Zusatzfunktionen, die man in den Einstellungen einzeln ausschalten kann,
/// damit die App so schlicht bleibt, wie man sie haben möchte.
///
/// Nur Funktionen mit sichtbaren Elementen in der Oberfläche bekommen einen
/// Eintrag. Neue Funktion: Fall hinzufügen, Texte und Standardwert festlegen,
/// in der Oberfläche über `@AppStorage(feature.settingsKey)` abfragen.
public enum AppFeature: String, CaseIterable, Identifiable, Sendable {
    case sortButton
    case sortingFeedback

    public var id: String { rawValue }

    /// Schlüssel in `UserDefaults`.
    public var settingsKey: String { "feature.\(rawValue)" }

    public var title: String {
        switch self {
        case .sortButton: "Einsortieren-Knopf"
        case .sortingFeedback: "Rückmeldung nach dem Sortieren"
        }
    }

    public var summary: String {
        switch self {
        case .sortButton:
            "Knopf im Editor, um eine Notiz sofort einzusortieren. Ohne ihn wird beim Schließen der App sortiert."
        case .sortingFeedback:
            "Kurzer Hinweis unten im Bild, in welche Kategorie eine Notiz einsortiert wurde."
        }
    }

    public var symbol: String {
        switch self {
        case .sortButton: "tray.and.arrow.down"
        case .sortingFeedback: "text.bubble"
        }
    }

    public var isEnabledByDefault: Bool {
        switch self {
        case .sortButton, .sortingFeedback: true
        }
    }
}
