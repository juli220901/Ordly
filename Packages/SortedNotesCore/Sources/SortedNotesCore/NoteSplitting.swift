import Foundation

/// Teilt eine Notiz in Abschnitte zu verschiedenen Themen, z. B. per Sprachmodell.
public protocol NoteSplitter: Sendable {
    func segments(of note: String) async throws -> [String]
}

/// Anweisungen und Eingabe für das Aufteilen einer Notiz.
public struct SplitPrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(note: String) {
        instructions = """
        Eine persönliche Notiz kann mehrere unabhängige Themen enthalten, z. B. Einkäufe und \
        einen Film. Teile die Notiz in Abschnitte, sodass jeder Abschnitt genau ein Thema hat. \
        Übernimm den Wortlaut, lass nichts weg und erfinde nichts. Gehört alles zu einem Thema, \
        gib genau einen Abschnitt zurück: die ganze Notiz. Eine Einkaufsliste ist ein Thema.

        Beispiele:
        „Milch und Eier kaufen, außerdem Dune 3 anschauen“ → „Milch und Eier kaufen“ | „Dune 3 anschauen“
        „Brot, Butter, Käse“ → „Brot, Butter, Käse“
        """
        text = """
        Notiz:
        \"\"\"
        \(note.prefix(ClassificationPrompt.maxNoteLength))
        \"\"\"
        """
    }
}

/// Nur Buchstaben und Ziffern, klein geschrieben: zum Vergleichen von Texten, egal
/// wie Satzzeichen, Zeilenumbrüche und Leerzeichen gesetzt sind.
enum TextEssence {
    static func of(_ text: String) -> String {
        String(text.lowercased().filter { $0.isLetter || $0.isNumber })
    }
}

/// Ein Teil einer Notiz und die Kategorie, in die er gehört.
public struct Assignment: Equatable, Sendable {
    public let text: String
    public let categoryID: String
    /// Feature F5: Alternative für die Rückfrage, nur bei nicht aufgeteilten Notizen.
    public let alternativeID: String?
    /// Grund, wenn das Modell nicht antworten konnte (siehe `NoteSorter.Decision.failure`).
    public let failure: String?
    /// Feature I35: mögliche Kategorien, wenn die Notiz unsicher in „Sonstiges“ gelandet ist.
    public let suggestionIDs: [String]

    public init(text: String, categoryID: String, alternativeID: String? = nil, failure: String? = nil, suggestionIDs: [String] = []) {
        self.text = text
        self.categoryID = categoryID
        self.alternativeID = alternativeID
        self.failure = failure
        self.suggestionIDs = suggestionIDs
    }
}

extension NoteSorter {
    /// Ordnet eine Notiz zu und teilt sie bei mehreren Themen auf. Abschnitte mit
    /// derselben Kategorie werden wieder zusammengeführt. Ohne `splitter` oder wenn
    /// alles zu einer Kategorie gehört, gibt es genau eine Zuordnung mit dem
    /// unveränderten Text. `nil` heißt: später erneut versuchen.
    public func assignments(
        for note: String,
        among categories: [NoteCategory],
        examples: [SortingExample] = [],
        splitter: (any NoteSplitter)?,
        withAlternative: Bool = false,
        strict: Bool = false
    ) async -> [Assignment]? {
        let text = note.trimmingCharacters(in: .whitespacesAndNewlines)

        if let splitter, Self.mightContainSeveralTopics(text) {
            do {
                let segments = try await splitter.segments(of: text)
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                if segments.count > 1, Self.segments(segments, cover: text) {
                    var groups: [(categoryID: String, texts: [String])] = []
                    for segment in segments {
                        guard let id = await categoryID(for: segment, among: categories, examples: examples) else {
                            return nil
                        }
                        if let index = groups.firstIndex(where: { $0.categoryID == id }) {
                            groups[index].texts.append(segment)
                        } else {
                            groups.append((id, [segment]))
                        }
                    }
                    if groups.count == 1 {
                        return [Assignment(text: text, categoryID: groups[0].categoryID)]
                    }
                    return groups.map { Assignment(text: $0.texts.joined(separator: "\n"), categoryID: $0.categoryID) }
                }
            } catch let error where NoteProcessor.isRetryable(error) {
                return nil
            } catch {
                // Aufteilen fehlgeschlagen: als Ganzes einsortieren.
            }
        }

        guard let decision = await decision(
            for: text, among: categories, examples: examples, withAlternative: withAlternative, strict: strict
        ) else { return nil }
        return [Assignment(
            text: text, categoryID: decision.categoryID, alternativeID: decision.alternativeID,
            failure: decision.failure, suggestionIDs: decision.suggestionIDs
        )]
    }

    /// Aufgeteilt werden nur kurze Notizen, wie man sie schnell notiert („Milch kaufen,
    /// außerdem Dune schauen“). Längere Texte wie Songtexte oder Tagebucheinträge bleiben
    /// ganz, das Modell würde sie sonst Zeile für Zeile zerlegen.
    public static let maxSplitLength = 500

    /// Sehr kurze und lange Notizen werden nicht aufgeteilt.
    static func mightContainSeveralTopics(_ text: String) -> Bool {
        text.count <= maxSplitLength && text.split(whereSeparator: \.isWhitespace).count >= 4
    }

    /// Schutz davor, dass beim Aufteilen Inhalt verloren geht: Jeder Teil muss wörtlich
    /// in der Notiz stehen (ohne Satzzeichen und Leerraum), und zusammen müssen die Teile
    /// praktisch die ganze Notiz abdecken.
    static func segments(_ segments: [String], cover text: String) -> Bool {
        let source = TextEssence.of(text)
        guard !source.isEmpty else { return false }
        var covered = 0
        for segment in segments {
            let essence = TextEssence.of(segment)
            guard !essence.isEmpty, source.contains(essence) else { return false }
            covered += essence.count
        }
        return Double(covered) >= 0.95 * Double(source.count)
    }
}
