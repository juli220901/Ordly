/// Einstellungen einer Kategorie: wie Notizen dargestellt und aufbereitet werden.
public struct CategoryOptions: Codable, Hashable, Sendable {
    public enum Display: String, Codable, CaseIterable, Sendable {
        case text
        case checklist

        public var title: String {
            switch self {
            case .text: "Notizen"
            case .checklist: "Ankreuzliste"
            }
        }

        public var summary: String {
            switch self {
            case .text:
                "Jede Notiz wird einzeln angezeigt."
            case .checklist:
                "Die Einträge aller Notizen erscheinen als gemeinsame Liste zum Abhaken."
            }
        }
    }

    public enum TextProcessing: String, Codable, CaseIterable, Sendable {
        case original
        case corrected
        case polished
        case shortened

        public var title: String {
            switch self {
            case .original: "Original"
            case .corrected: "Korrigiert"
            case .polished: "Ausformuliert"
            case .shortened: "Aufs Nötigste gekürzt"
            }
        }

        public var summary: String {
            switch self {
            case .original:
                "Der Text bleibt, wie du ihn geschrieben hast."
            case .corrected:
                "Apple Intelligence korrigiert Rechtschreibung, Grammatik und Zeichensetzung, ändert aber nichts am Inhalt. Das Original bleibt gespeichert."
            case .polished:
                "Apple Intelligence formuliert die Notiz in klaren, ganzen Sätzen aus, ohne etwas dazuzuerfinden. Das Original bleibt gespeichert."
            case .shortened:
                "Apple Intelligence behält nur das Wesentliche, z. B. „Milch“ statt „Ich muss noch Milch kaufen“. Das Original bleibt gespeichert."
            }
        }
    }

    public var display: Display
    public var textProcessing: TextProcessing

    public init(display: Display = .text, textProcessing: TextProcessing = .original) {
        self.display = display
        self.textProcessing = textProcessing
    }

    /// Ob eine Notiz nach dem Einsortieren noch aufbereitet werden muss.
    public var needsProcessing: Bool {
        display == .checklist || textProcessing != .original
    }
}
