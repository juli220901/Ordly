import Foundation

/// Wählt aus den früheren Korrekturen nur die aus, die der aktuellen Notiz ähneln.
///
/// Das kleine Sprachmodell übernimmt sonst die Kategorien der Beispiele auch für
/// Notizen, die nichts damit zu tun haben: Gemessen mit `Tools/SortingBenchmark`
/// machten 8 zuletzt korrigierte Beispiele die Sortierung insgesamt schlechter
/// (4 Notizen neu richtig, 10 neu falsch).
public enum ExampleSelection {
    public static let defaultLimit = 4

    public static func relevant(
        _ examples: [SortingExample],
        to note: String,
        limit: Int = defaultLimit
    ) -> [SortingExample] {
        let noteStems = stems(of: note)
        guard !noteStems.isEmpty else { return [] }
        let scored = examples.enumerated().compactMap { index, example -> (Int, Int, SortingExample)? in
            let shared = noteStems.intersection(stems(of: example.text)).count
            return shared > 0 ? (shared, index, example) : nil
        }
        // Mehr gemeinsame Wortstämme zuerst, bei Gleichstand die neuere Korrektur.
        return scored
            .sorted { $0.0 != $1.0 ? $0.0 > $1.0 : $0.1 > $1.1 }
            .prefix(limit)
            .map(\.2)
    }

    /// Grobe Wortstämme: Kleinbuchstaben, Wörter ab 4 Zeichen ohne Füllwörter,
    /// auf die ersten 5 Zeichen gekürzt („Bananen“ und „Banane“ → „banan“).
    static func stems(of text: String) -> Set<String> {
        let words = text
            .lowercased()
            .components(separatedBy: CharacterSet.letters.inverted)
            .filter { $0.count >= 4 && !stopWords.contains($0) }
        return Set(words.map { String($0.prefix(5)) })
    }

    private static let stopWords: Set<String> = [
        "aber", "alle", "also", "auch", "dann", "dass", "dein", "denn", "diese", "dieser",
        "doch", "eine", "einem", "einen", "einer", "eines", "etwas", "habe", "haben", "heute",
        "hier", "immer", "kann", "machen", "mein", "meine", "mehr", "mich", "mir", "morgen",
        "muss", "nach", "nicht", "noch", "oder", "schon", "sehr", "sein", "sind", "soll",
        "über", "unbedingt", "und", "unser", "viel", "vielleicht", "vom", "von", "wenn",
        "werden", "wieder", "will", "wird", "zum", "zur",
    ]
}
