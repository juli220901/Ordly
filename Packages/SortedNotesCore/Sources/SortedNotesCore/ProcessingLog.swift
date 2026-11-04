import Foundation

// Feature I18: Verarbeitungsprotokoll, um die Arbeit des Sprachmodells am Gerät
// nachvollziehen und Beispiele weitergeben zu können.

public struct ProcessingLogEntry: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case sorted
        case processed
        case suggestion

        public var title: String {
            switch self {
            case .sorted: "Einsortiert"
            case .processed: "Aufbereitet"
            case .suggestion: "Kategorie-Vorschlag"
            }
        }
    }

    public let id: UUID
    public let date: Date
    public let kind: Kind
    public let input: String
    public let result: String
    /// Zusätzliche Angaben, z. B. Einstellungen der Kategorie.
    public let detail: String
    public let durationMilliseconds: Int

    public init(
        id: UUID = UUID(),
        date: Date = .now,
        kind: Kind,
        input: String,
        result: String,
        detail: String = "",
        durationMilliseconds: Int
    ) {
        self.id = id
        self.date = date
        self.kind = kind
        self.input = input
        self.result = result
        self.detail = detail
        self.durationMilliseconds = durationMilliseconds
    }
}

public struct ProcessingLog: Codable, Equatable, Sendable {
    public static let maxEntries = 50

    /// Neueste zuerst.
    public private(set) var entries: [ProcessingLogEntry]

    public init(entries: [ProcessingLogEntry] = []) {
        self.entries = Array(entries.prefix(Self.maxEntries))
    }

    public mutating func add(_ entry: ProcessingLogEntry) {
        entries.insert(entry, at: 0)
        if entries.count > Self.maxEntries {
            entries.removeLast(entries.count - Self.maxEntries)
        }
    }

    public mutating func removeAll() {
        entries.removeAll()
    }

    /// Lesbarer Text zum Kopieren, z. B. um Beispiele weiterzugeben.
    public var exportText: String {
        let formatter = ISO8601DateFormatter()
        return entries.map { entry in
            var lines = [
                "[\(formatter.string(from: entry.date))] \(entry.kind.title) (\(entry.durationMilliseconds) ms)",
                "Eingabe: \(entry.input)",
                "Ergebnis: \(entry.result)",
            ]
            if !entry.detail.isEmpty {
                lines.append("Details: \(entry.detail)")
            }
            return lines.joined(separator: "\n")
        }.joined(separator: "\n\n")
    }
}
