import Foundation

/// Kürzt eine Notiz auf ihre wesentlichen Einträge, z. B. per Sprachmodell.
public protocol NoteShortener: Sendable {
    func essentials(of note: String, in category: NoteCategory) async throws -> [String]
}

public enum RewriteStyle: Sendable {
    /// Nur Rechtschreibung, Grammatik und Zeichensetzung.
    case corrected
    /// In klaren, ganzen Sätzen ausformuliert.
    case polished
}

/// Überarbeitet den Text einer Notiz, z. B. per Sprachmodell.
public protocol NoteRewriter: Sendable {
    func rewrite(_ note: String, style: RewriteStyle, in category: NoteCategory) async throws -> String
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
        text = Self.noteBlock(note: note, category: category)
    }

    static func noteBlock(note: String, category: NoteCategory) -> String {
        """
        Kategorie: \(category.name) (\(category.hint))

        Notiz:
        \"\"\"
        \(note.prefix(ClassificationPrompt.maxNoteLength))
        \"\"\"
        """
    }
}

/// Anweisungen und Eingabe für Korrigieren und Ausformulieren.
public struct RewritePrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(note: String, style: RewriteStyle, category: NoteCategory) {
        switch style {
        case .corrected:
            instructions = """
            Du korrigierst persönliche Notizen. Korrigiere nur Rechtschreibung, Grammatik und \
            Zeichensetzung. Ändere keine Wörter, nicht den Stil und nicht die Reihenfolge. \
            Stichpunkte bleiben Stichpunkte, Zeilenumbrüche bleiben erhalten. \
            Gib nur den korrigierten Text zurück, ohne Einleitung oder Kommentar.
            """
        case .polished:
            instructions = """
            Du formulierst persönliche Notizen aus. Mach aus der Notiz einen klaren, gut \
            lesbaren Text in ganzen Sätzen, in der Ich-Form und im Ton der Notiz. Behalte alle \
            Informationen und erfinde nichts dazu. Aufzählungen dürfen Aufzählungen bleiben. \
            Gib nur den Text zurück, ohne Überschrift, Einleitung oder Kommentar.
            """
        }
        text = ShorteningPrompt.noteBlock(note: note, category: category)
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
    private let rewriter: any NoteRewriter

    public init(shortener: any NoteShortener, rewriter: any NoteRewriter) {
        self.shortener = shortener
        self.rewriter = rewriter
    }

    /// `nil` heißt: Das Modell ist gerade nicht verfügbar, später erneut versuchen.
    public func process(_ note: String, in category: NoteCategory, options: CategoryOptions) async -> ProcessedNote? {
        let original = note.trimmingCharacters(in: .whitespacesAndNewlines)
        let text: String
        var entries: [String] = []

        do {
            switch options.textProcessing {
            case .original:
                text = original
            case .corrected:
                text = try await rewritten(original, style: .corrected, in: category)
            case .polished:
                text = try await rewritten(original, style: .polished, in: category)
            case .shortened:
                entries = try await essentials(of: original, in: category)
                text = entries.isEmpty ? original : entries.joined(separator: "\n")
            }
        } catch {
            return nil
        }

        switch options.display {
        case .text:
            return ProcessedNote(text: text, items: [])
        case .checklist:
            let items = entries.isEmpty ? NoteItemSplitter.items(from: text) : entries
            return ProcessedNote(text: text, items: items.isEmpty ? [text] : items)
        }
    }

    /// Wirft nur, wenn später erneut versucht werden soll. Andere Fehler ergeben das Original.
    private func rewritten(_ note: String, style: RewriteStyle, in category: NoteCategory) async throws -> String {
        do {
            let result = try await rewriter.rewrite(note, style: style, in: category)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return result.isEmpty ? note : result
        } catch let error where Self.isRetryable(error) {
            throw error
        } catch {
            return note
        }
    }

    /// Wirft nur, wenn später erneut versucht werden soll. Bei anderen Fehlern wird ohne
    /// Modell zerlegt.
    private func essentials(of note: String, in category: NoteCategory) async throws -> [String] {
        var entries: [String]
        do {
            entries = try await shortener.essentials(of: note, in: category)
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
