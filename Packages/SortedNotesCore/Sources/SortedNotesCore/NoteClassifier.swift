/// Ordnet eine Notiz einer Kategorie zu, z. B. per Sprachmodell.
public protocol NoteClassifier: Sendable {
    /// Liefert die ID (oder den Namen) der passenden Kategorie aus `categories`.
    func classify(_ note: String, among categories: [NoteCategory]) async throws -> String
}

public enum ClassificationError: Error, Equatable {
    /// Das Modell ist gerade nicht nutzbar (nicht geladen, Apple Intelligence aus,
    /// Ratenbegrenzung im Hintergrund). Die Notiz bleibt unsortiert und wird später
    /// erneut versucht.
    case temporarilyUnavailable
}
