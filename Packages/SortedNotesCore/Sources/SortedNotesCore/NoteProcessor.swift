import Foundation

/// Kürzt eine Notiz auf ihre wesentlichen Einträge, z. B. per Sprachmodell.
public protocol NoteShortener: Sendable {
    func essentials(of note: String, in category: NoteCategory, correctingSpelling: Bool) async throws -> [String]
}

/// Überarbeitet den Text einer Notiz, z. B. per Sprachmodell.
public protocol NoteRewriter: Sendable {
    /// Korrigiert nur Rechtschreibung, Grammatik und Zeichensetzung.
    func correct(_ note: String, in category: NoteCategory) async throws -> String
    /// Formuliert die Notiz im gewählten Stil aus.
    func polish(_ note: String, style: PolishStyle, in category: NoteCategory) async throws -> PolishedText
}

/// Ausformulierte Notiz in festen Feldern. Das Format setzt die App zusammen,
/// damit das Modell keine Einleitungen oder eigene Formatierung hinzufügen kann.
public struct PolishedText: Equatable, Sendable {
    public var title: String
    public var text: String
    public var points: [String]

    public init(title: String = "", text: String = "", points: [String] = []) {
        self.title = title
        self.text = text
        self.points = points
    }

    /// Titel, Text und Stichpunkte („• “) je in eigenen Zeilen, leere Teile entfallen.
    public var formatted: String {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let points = points
            .map { NoteItemSplitter.clean(Substring($0)) }
            .filter { !$0.isEmpty }
            .map { "• \($0)" }
        return ([title, text] + points).filter { !$0.isEmpty }.joined(separator: "\n")
    }
}

// MARK: Prompts

private func noteBlock(_ note: String, category: NoteCategory) -> String {
    """
    Kategorie: \(category.name) (\(category.hint))

    Notiz:
    \"\"\"
    \(note.prefix(ClassificationPrompt.maxNoteLength))
    \"\"\"
    """
}

/// Anweisungen und Eingabe für das Kürzen aufs Nötigste.
public struct ShorteningPrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(note: String, category: NoteCategory, correctingSpelling: Bool = false) {
        let correction = correctingSpelling ? " Korrigiere dabei Rechtschreibfehler." : ""
        instructions = """
        Du kürzt persönliche Notizen auf das Nötigste. Gib die wesentlichen Einträge der Notiz \
        als Liste zurück, jeden so kurz wie möglich. Lass Füllwörter wie „ich muss noch“, \
        „unbedingt“ oder „kaufen“ weg. Behalte Mengen, Marken, Namen und wichtige Details. \
        Erfinde nichts dazu. Mehrere Dinge werden zu mehreren Einträgen, eine einzelne Sache \
        zu einem Eintrag.\(correction)

        Beispiele:
        „Ich muss noch Milch und zwei Packungen Eier kaufen“ → Milch | 2 Packungen Eier
        „Unbedingt mal Dune Teil 3 im Kino anschauen“ → Dune Teil 3
        „Bis Freitag die Steuererklärung fertig machen“ → Steuererklärung bis Freitag
        """
        text = noteBlock(note, category: category)
    }
}

/// Anweisungen und Eingabe für das Korrigieren.
public struct CorrectionPrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(note: String, category: NoteCategory) {
        instructions = """
        Du korrigierst persönliche Notizen. Korrigiere nur Rechtschreibung, Grammatik und \
        Zeichensetzung. Ändere keine Wörter, nicht den Stil und nicht die Reihenfolge. \
        Stichpunkte bleiben Stichpunkte, Zeilenumbrüche bleiben erhalten. \
        Gib nur den korrigierten Text zurück, ohne Einleitung oder Kommentar.
        """
        text = noteBlock(note, category: category)
    }
}

/// Anweisungen und Eingabe für das Ausformulieren in einem Stil.
public struct PolishPrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(note: String, style: PolishStyle, category: NoteCategory) {
        instructions = """
        Du bringst persönliche Notizen in eine klare, gut lesbare Form. Die Notiz liegt \
        bereits in der Kategorie „\(category.name)“.

        Regeln:
        - Lass Einleitungen und Sätze weg, die nur ankündigen, worum es geht, z. B. \
        „Ich habe eine Business-Idee, und zwar …“, „Notiz an mich: …“ oder \
        „Ich wollte mir merken, dass …“. Beginne direkt mit dem Inhalt.
        - Behalte alle Informationen und erfinde nichts dazu.
        - Korrigiere Rechtschreibung und Grammatik.
        - Keine Grußformeln, keine Kommentare, keine Markdown-Zeichen.
        - \(style.instructions)

        Beispiel für den Stil „Strukturiert“:
        „ich hab ne business idee und zwar eine app die notizen sortiert mit ki, lokal aufm handy \
        und mit checklisten“ → Titel: Notiz-App mit KI-Sortierung | Text: Eine App, die Notizen \
        automatisch in Kategorien sortiert. | Stichpunkte: Sortierung per KI; läuft lokal auf \
        dem Handy; Checklisten
        """
        text = noteBlock(note, category: category)
    }
}

// MARK: Aufbereitung

/// Ergebnis der Aufbereitung: der anzuzeigende Text und, bei Ankreuzlisten, die Einträge
/// samt Abteilung (Feature I20, sonst leer).
public struct ProcessedNote: Equatable, Sendable {
    public var text: String
    public var items: [String]
    public var sections: [Aisle]

    public init(text: String, items: [String], sections: [Aisle] = []) {
        self.text = text
        self.items = items
        self.sections = sections
    }
}

/// Bereitet eine einsortierte Notiz gemäß den Einstellungen ihrer Kategorie auf.
public struct NoteProcessor: Sendable {
    private let shortener: any NoteShortener
    private let rewriter: any NoteRewriter
    private let aisleAssigner: (any AisleAssigner)?

    public init(shortener: any NoteShortener, rewriter: any NoteRewriter, aisleAssigner: (any AisleAssigner)? = nil) {
        self.shortener = shortener
        self.rewriter = rewriter
        self.aisleAssigner = aisleAssigner
    }

    /// `nil` heißt: Das Modell ist gerade nicht verfügbar, später erneut versuchen.
    public func process(_ note: String, in category: NoteCategory, options: CategoryOptions) async -> ProcessedNote? {
        let original = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let text: String
        var entries: [String] = []

        do {
            switch options.textProcessing {
            case .original:
                text = options.corrects ? try await corrected(original, in: category) : original
            case .polished:
                text = try await polished(original, style: options.polishStyle, in: category)
            case .shortened:
                entries = try await essentials(of: original, in: category, correctingSpelling: options.corrects)
                text = entries.isEmpty ? original : entries.joined(separator: "\n")
            }
        } catch {
            return nil
        }

        switch options.display {
        case .text:
            return ProcessedNote(text: text, items: [])
        case .checklist:
            let split = entries.isEmpty ? NoteItemSplitter.items(from: text) : entries
            let items = split.isEmpty ? [text] : split
            guard options.groupsByAisle else {
                return ProcessedNote(text: text, items: items)
            }
            do {
                return ProcessedNote(text: text, items: items, sections: try await aisles(for: items))
            } catch {
                return nil
            }
        }
    }

    /// Feature I20. Wirft nur, wenn später erneut versucht werden soll.
    private func aisles(for items: [String]) async throws -> [Aisle] {
        guard let aisleAssigner else { return [] }
        do {
            return Aisle.aligned(try await aisleAssigner.aisles(for: items), count: items.count)
        } catch let error where Self.isRetryable(error) {
            throw error
        } catch {
            return []
        }
    }

    // Die Hilfsfunktionen werfen nur, wenn später erneut versucht werden soll.
    // Andere Fehler ergeben das Original bzw. ein Zerlegen ohne Modell.

    private func corrected(_ note: String, in category: NoteCategory) async throws -> String {
        do {
            let result = try await rewriter.correct(note, in: category)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return result.isEmpty ? note : result
        } catch let error where Self.isRetryable(error) {
            throw error
        } catch {
            return note
        }
    }

    private func polished(_ note: String, style: PolishStyle, in category: NoteCategory) async throws -> String {
        do {
            let result = try await rewriter.polish(note, style: style, in: category).formatted
            return result.isEmpty ? note : result
        } catch let error where Self.isRetryable(error) {
            throw error
        } catch {
            return note
        }
    }

    private func essentials(of note: String, in category: NoteCategory, correctingSpelling: Bool) async throws -> [String] {
        var entries: [String]
        do {
            entries = try await shortener.essentials(of: note, in: category, correctingSpelling: correctingSpelling)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
        } catch let error where Self.isRetryable(error) {
            throw error
        } catch {
            entries = []
        }
        return entries.isEmpty ? NoteItemSplitter.items(from: note) : entries
    }

    static func isRetryable(_ error: any Error) -> Bool {
        error is CancellationError || (error as? ClassificationError) == .temporarilyUnavailable
    }
}
