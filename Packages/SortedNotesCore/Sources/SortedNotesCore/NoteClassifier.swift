/// Ordnet eine Notiz einer Kategorie zu, z. B. per Sprachmodell.
public protocol NoteClassifier: Sendable {
    /// Liefert die ID (oder den Namen) der passenden Kategorie aus `categories`.
    /// `examples` sind frühere manuelle Zuordnungen des Nutzers.
    func classify(
        _ note: String,
        among categories: [NoteCategory],
        examples: [SortingExample]
    ) async throws -> String
}

public enum ClassificationError: Error, Equatable {
    /// Das Modell ist gerade nicht nutzbar (nicht geladen, Apple Intelligence aus,
    /// Ratenbegrenzung im Hintergrund). Die Notiz bleibt unsortiert und wird später
    /// erneut versucht.
    case temporarilyUnavailable
    /// Der Inhaltsfilter von Apple Intelligence hat die Notiz abgelehnt, z. B. wegen
    /// derber Sprache. Die Notiz landet in „Sonstiges“.
    case contentRejected
}
