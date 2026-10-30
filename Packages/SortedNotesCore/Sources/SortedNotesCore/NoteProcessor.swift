import Foundation

/// Kürzt eine Notiz auf ihre wesentlichen Einträge, z. B. per Sprachmodell.
public protocol NoteShortener: Sendable {
    func essentials(of note: String, in category: NoteCategory) async throws -> [String]
}

/// Anweisungen und Eingabe für das Kürzen aufs Nötigste.
public struct ShorteningPrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(note: String, category: NoteCategory) {
        instructions = """
        Du kürzt persönliche Notizen auf das Nötigste. Gib die wesentlichen Einträge der Notiz \
        als Liste zurück, jeden so kurz wie möglich. Lass Füllwörter wie „ich muss noch“, \
        „unbedingt“ oder „kaufen“ weg. Behalte Mengen, Marken, Namen und wichtige Details. \
        Erfinde nichts dazu. Mehrere Dinge werden zu mehreren Einträgen, eine einzelne Sache \
        zu einem Eintrag.

        Beispiele:
        „Ich muss noch Milch und zwei Packungen Eier kaufen“ → Milch | 2 Packungen Eier
        „Unbedingt mal Dune Teil 3 im Kino anschauen“ → Dune Teil 3
        „Bis Freitag die Steuererklärung fertig machen“ → Steuererklärung bis Freitag
        """

        text = """
        Kategorie: \(category.name) (\(category.hint))

        Notiz:
        \"\"\"
        \(note.prefix(ClassificationPrompt.maxNoteLength))
        \"\"\"
        """
    }
}

/// Ergebnis der Aufbereitung: der anzuzeigende Text und, bei Ankreuzlisten, die Einträge.
public struct ProcessedNote: Equatable, Sendable {
    public var text: String
    public var items: [String]

    public init(text: String, items: [String]) {
        self.text = text
        self.items = items
    }
}

/// Bereitet eine einsortierte Notiz gemäß den Einstellungen ihrer Kategorie auf.
public struct NoteProcessor: Sendable {
    private let shortener: any NoteShortener

    public init(shortener: any NoteShortener) {
        self.shortener = shortener
    }

    /// `nil` heißt: Das Modell ist gerade nicht verfügbar, später erneut versuchen.
    public func process(_ note: String, in category: NoteCategory, options: CategoryOptions) async -> ProcessedNote? {
        let original = note.trimmingCharacters(in: .whitespacesAndNewlines)
        var entries: [String] = []

        switch options.textProcessing {
        case .original:
            if options.display == .checklist {
                entries = NoteItemSplitter.items(from: original)
            }
        case .shortened:
            do {
                entries = try await shortener.essentials(of: original, in: category)
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
            } catch ClassificationError.temporarilyUnavailable {
                return nil
            } catch is CancellationError {
                return nil
            } catch {
                entries = []
            }
            if entries.isEmpty {
                entries = NoteItemSplitter.items(from: original)
            }
        }

        switch options.display {
        case .text:
            let text = options.textProcessing == .shortened && !entries.isEmpty
                ? entries.joined(separator: "\n")
                : original
            return ProcessedNote(text: text, items: [])
        case .checklist:
            return ProcessedNote(text: original, items: entries.isEmpty ? [original] : entries)
        }
    }
}
