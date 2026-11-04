// Feature I20: Ankreuzlisten nach Supermarkt-Abteilungen gruppieren.

/// Abteilung im Supermarkt, in der Reihenfolge eines typischen Rundgangs.
public enum Aisle: String, CaseIterable, Codable, Sendable {
    case produce
    case bakery
    case dairy
    case meat
    case frozen
    case pantry
    case drinks
    case snacks
    case drugstore
    case household
    case other

    public var title: String {
        switch self {
        case .produce: "Obst & Gemüse"
        case .bakery: "Brot & Backwaren"
        case .dairy: "Kühlregal"
        case .meat: "Fleisch & Fisch"
        case .frozen: "Tiefkühl"
        case .pantry: "Vorrat"
        case .drinks: "Getränke"
        case .snacks: "Süßes & Snacks"
        case .drugstore: "Drogerie"
        case .household: "Haushalt"
        case .other: "Sonstiges"
        }
    }

    /// Kurze Erklärung für das Sprachmodell.
    var hint: String {
        switch self {
        case .produce: "Obst, Gemüse, Kräuter, Salat"
        case .bakery: "Brot, Brötchen, Kuchen"
        case .dairy: "Milch, Joghurt, Käse, Butter, Eier, Hafermilch"
        case .meat: "Fleisch, Wurst, Fisch"
        case .frozen: "Tiefkühlware, Eis"
        case .pantry: "Nudeln, Reis, Mehl, Konserven, Gewürze, Öl, Kaffee, Tee"
        case .drinks: "Wasser, Saft, Bier, Wein, Limo"
        case .snacks: "Schokolade, Chips, Kekse, Süßigkeiten"
        case .drugstore: "Zahnpasta, Shampoo, Duschgel, Kosmetik, Medikamente"
        case .household: "Spülmittel, Putzmittel, Backpapier, Müllbeutel, Batterien"
        case .other: "alles andere"
        }
    }
}

/// Ordnet Listeneinträge Abteilungen zu, z. B. per Sprachmodell.
public protocol AisleAssigner: Sendable {
    /// Liefert für jeden Eintrag in derselben Reihenfolge eine Abteilung.
    func aisles(for items: [String]) async throws -> [Aisle]
}

/// Anweisungen und Eingabe für das Zuordnen von Abteilungen.
public struct AislePrompt: Sendable, Equatable {
    public let instructions: String
    public let text: String

    public init(items: [String]) {
        let aisles = Aisle.allCases.map { "- \($0.rawValue): \($0.title) (\($0.hint))" }.joined(separator: "\n")
        instructions = """
        Du ordnest Einträge einer Einkaufsliste den Abteilungen eines Supermarkts zu. \
        Gib für jeden Eintrag genau eine Abteilung zurück, in derselben Reihenfolge wie die Einträge.

        Abteilungen:
        \(aisles)
        """
        text = "Einträge:\n" + items.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n")
    }
}

extension Aisle {
    /// Gleicht die Antwort des Modells an die Anzahl der Einträge an.
    static func aligned(_ aisles: [Aisle], count: Int) -> [Aisle] {
        Array((aisles + Array(repeating: .other, count: max(0, count - aisles.count))).prefix(count))
    }
}
