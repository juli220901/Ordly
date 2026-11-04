import Foundation

// Feature I24: Ähnliche Notizen erkennen. Ohne Sprachmodell über gemeinsame
// Wörter, damit es schnell und vorhersehbar ist.

public struct SimilarPair: Equatable, Sendable {
    public let first: Int
    public let second: Int
    public let score: Double
}

public enum SimilarNotes {
    /// Ab diesem Anteil gemeinsamer Wörter gelten zwei Notizen als ähnlich.
    public static let threshold = 0.5

    private static let stopwords: Set<String> = [
        "und", "oder", "aber", "der", "die", "das", "den", "dem", "des", "ein", "eine", "einen", "einem", "einer",
        "ich", "du", "er", "sie", "es", "wir", "ihr", "mit", "für", "von", "auf", "aus", "bei", "nach", "zum", "zur",
        "ist", "sind", "war", "hat", "habe", "haben", "wird", "werden", "noch", "auch", "nur", "mal", "dass", "wie",
        "was", "wenn", "dann", "nicht", "kein", "keine", "mehr", "sehr", "man", "mir", "mich", "dir", "sich", "zwar",
        "idee", "business", "app",
    ]

    /// Inhaltswörter einer Notiz: klein geschrieben, ab drei Buchstaben, ohne Füllwörter.
    public static func words(_ text: String) -> Set<String> {
        let tokens = text.lowercased().split { !$0.isLetter && !$0.isNumber }.map(String.init)
        return Set(tokens.filter { $0.count >= 3 && !stopwords.contains($0) })
    }

    /// Anteil gemeinsamer Inhaltswörter (Jaccard-Index), 0 bei zu wenig Inhalt.
    public static func similarity(_ first: String, _ second: String) -> Double {
        let a = words(first)
        let b = words(second)
        guard a.count >= 2, b.count >= 2 else { return 0 }
        return Double(a.intersection(b).count) / Double(a.union(b).count)
    }

    /// Ähnliche Paare, ähnlichste zuerst.
    public static func pairs(in texts: [String], threshold: Double = threshold) -> [SimilarPair] {
        let wordSets = texts.map(words)
        var result: [SimilarPair] = []
        for i in texts.indices {
            for j in texts.indices where j > i {
                let a = wordSets[i]
                let b = wordSets[j]
                guard a.count >= 2, b.count >= 2 else { continue }
                let score = Double(a.intersection(b).count) / Double(a.union(b).count)
                if score >= threshold {
                    result.append(SimilarPair(first: i, second: j, score: score))
                }
            }
        }
        return result.sorted { $0.score > $1.score }
    }
}
