import Foundation

// Feature I19: Gleiche Einträge in Ankreuzlisten zusammenfassen.

public enum ChecklistGrouping {
    /// Vergleichsschlüssel: Groß-/Kleinschreibung, mehrfache Leerzeichen und
    /// Satzzeichen am Ende spielen keine Rolle.
    public static func key(for text: String) -> String {
        text.lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .trimmingCharacters(in: .punctuationCharacters)
    }

    /// Indizes gleicher Einträge, gruppiert in der Reihenfolge ihres ersten Auftretens.
    public static func groups(of texts: [String]) -> [[Int]] {
        var order: [String] = []
        var indices: [String: [Int]] = [:]
        for (index, text) in texts.enumerated() {
            let key = key(for: text)
            if indices[key] == nil {
                order.append(key)
            }
            indices[key, default: []].append(index)
        }
        return order.compactMap { indices[$0] }
    }

    /// „Milch ×2“ für mehrfache Einträge, sonst der Text selbst.
    public static func label(for text: String, count: Int) -> String {
        count > 1 ? "\(text) ×\(count)" : text
    }
}
