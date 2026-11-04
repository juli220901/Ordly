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
        case polished
        case shortened

        public var title: String {
            switch self {
            case .original: "Original"
            case .polished: "Ausformuliert"
            case .shortened: "Aufs Nötigste gekürzt"
            }
        }

        public var summary: String {
            switch self {
            case .original:
                "Der Text bleibt, wie du ihn geschrieben hast."
            case .polished:
                "Apple Intelligence bringt die Notiz im gewählten Stil in Form, ohne etwas dazuzuerfinden. Einleitungen wie „Ich habe eine Idee, und zwar …“ fallen weg. Das Original bleibt gespeichert."
            case .shortened:
                "Apple Intelligence behält nur das Wesentliche, z. B. „Milch“ statt „Ich muss noch Milch kaufen“. Das Original bleibt gespeichert."
            }
        }
    }

    public var display: Display
    public var textProcessing: TextProcessing
    /// Rechtschreibung, Grammatik und Zeichensetzung korrigieren, kombinierbar mit allem anderen.
    public var corrects: Bool
    /// Stil beim Ausformulieren.
    public var polishStyle: PolishStyle
    /// Feature I20: Einträge einer Ankreuzliste nach Supermarkt-Abteilungen gruppieren.
    public var groupsByAisle: Bool
    /// Feature I23: Fristen wie „bis Freitag“ erkennen und anzeigen.
    public var detectsDeadlines: Bool
    /// Feature I25: Kategorie nur nach Face ID anzeigen.
    public var isLocked: Bool

    public init(
        display: Display = .text,
        textProcessing: TextProcessing = .original,
        corrects: Bool = false,
        polishStyle: PolishStyle = .structured,
        groupsByAisle: Bool = false,
        detectsDeadlines: Bool = false,
        isLocked: Bool = false
    ) {
        self.display = display
        self.textProcessing = textProcessing
        self.corrects = corrects
        self.polishStyle = polishStyle
        self.groupsByAisle = groupsByAisle
        self.detectsDeadlines = detectsDeadlines
        self.isLocked = isLocked
    }

    /// Ob eine Notiz nach dem Einsortieren noch aufbereitet werden muss.
    /// Fristen werden beim Anzeigen erkannt und brauchen keine Aufbereitung.
    public var needsProcessing: Bool {
        display == .checklist || textProcessing != .original || corrects
    }

    // MARK: Codable

    private enum CodingKeys: String, CodingKey {
        case display, textProcessing, corrects, polishStyle, groupsByAisle, detectsDeadlines, isLocked
    }

    /// Liest auch ältere Stände: Fehlende Felder bekommen Standardwerte, und das
    /// frühere „korrigiert“ wird zu „Original“ mit eingeschaltetem Korrigieren.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        display = (try? container.decodeIfPresent(Display.self, forKey: .display)) ?? .text
        let processing = try? container.decodeIfPresent(String.self, forKey: .textProcessing)
        textProcessing = processing.flatMap(TextProcessing.init(rawValue:)) ?? .original
        corrects = (try? container.decodeIfPresent(Bool.self, forKey: .corrects)) ?? (processing == "corrected")
        polishStyle = (try? container.decodeIfPresent(PolishStyle.self, forKey: .polishStyle)) ?? .structured
        groupsByAisle = (try? container.decodeIfPresent(Bool.self, forKey: .groupsByAisle)) ?? false
        detectsDeadlines = (try? container.decodeIfPresent(Bool.self, forKey: .detectsDeadlines)) ?? false
        isLocked = (try? container.decodeIfPresent(Bool.self, forKey: .isLocked)) ?? false
    }
}

/// Stil beim Ausformulieren einer Notiz.
public enum PolishStyle: String, Codable, CaseIterable, Sendable {
    case structured
    case sentences
    case bullets
    case concise

    public var title: String {
        switch self {
        case .structured: "Strukturiert"
        case .sentences: "Fließtext"
        case .bullets: "Stichpunkte"
        case .concise: "Kurz & knapp"
        }
    }

    public var summary: String {
        switch self {
        case .structured:
            "Kurzer Titel, ein Satz zum Kern, Details wie Features oder Schritte als Stichpunkte. Gut für Ideen und Projekte."
        case .sentences:
            "Kurzer Titel und der Inhalt in klaren, ganzen Sätzen."
        case .bullets:
            "Kurzer Titel und alles als knappe Stichpunkte."
        case .concise:
            "Höchstens zwei klare Sätze, ohne Titel."
        }
    }

    /// Anweisung an das Sprachmodell, welche Felder wie gefüllt werden.
    var instructions: String {
        switch self {
        case .structured:
            """
            Fülle alle drei Felder: einen kurzen, prägnanten Titel (höchstens sechs Wörter), \
            im Text genau einen Satz, der den Kern beschreibt, und alle Details, Merkmale, \
            Features oder Schritte als kurze Stichpunkte.
            """
        case .sentences:
            """
            Fülle den Titel (höchstens sechs Wörter) und den Text als klaren Fließtext in \
            ganzen Sätzen. Lass die Stichpunkte leer.
            """
        case .bullets:
            """
            Fülle den Titel (höchstens sechs Wörter) und schreibe den gesamten Inhalt als \
            knappe Stichpunkte. Lass den Text leer.
            """
        case .concise:
            """
            Schreibe den Inhalt im Text als höchstens zwei klare Sätze. Lass Titel und \
            Stichpunkte leer.
            """
        }
    }
}
