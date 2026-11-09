/// Bewertet, wie gut eine Notiz thematisch zu den Kategorien passt (höher = besser),
/// z. B. per Text-Embeddings. Schnell und ohne Sprachmodell.
public protocol CategoryScorer: Sendable {
    func scores(for note: String, among categories: [NoteCategory], examples: [SortingExample]) async -> [String: Double]
}

/// Vorfilter: Das Sprachmodell sortiert zuverlässiger, wenn es nur zwischen
/// wenigen Kategorien wählen muss. Die Themenkategorien mit der besten Bewertung
/// bleiben, die Sammelkategorien (To-dos, Termine, Sonstiges) sind immer dabei,
/// weil sie nach der Form statt nach dem Thema sortieren.
public enum CategoryShortlist {
    /// Ab so vielen Themenkategorien wird vorgefiltert.
    public static let defaultSize = 8

    public static func candidates(
        from categories: [NoteCategory],
        scores: [String: Double],
        size: Int = defaultSize
    ) -> [NoteCategory] {
        let topics = categories.filter { !ClassificationPrompt.catchAllIDs.contains($0.id) }
        // Ohne Bewertung (z. B. Embeddings nicht verfügbar) wird nicht gefiltert.
        guard topics.count > size, !scores.isEmpty else { return categories }

        let kept = Set(
            topics
                .sorted { scores[$0.id, default: -.infinity] > scores[$1.id, default: -.infinity] }
                .prefix(size)
                .map(\.id)
        )
        // Ursprüngliche Reihenfolge beibehalten, damit die Bewertung die Wahl nicht vorwegnimmt.
        return categories.filter { kept.contains($0.id) || ClassificationPrompt.catchAllIDs.contains($0.id) }
    }

    /// Rang der Kategorie `id` unter den Themenkategorien (0 = beste), für den Benchmark.
    public static func rank(of id: String, in categories: [NoteCategory], scores: [String: Double]) -> Int? {
        categories
            .filter { !ClassificationPrompt.catchAllIDs.contains($0.id) }
            .sorted { scores[$0.id, default: -.infinity] > scores[$1.id, default: -.infinity] }
            .firstIndex { $0.id == id }
    }
}
