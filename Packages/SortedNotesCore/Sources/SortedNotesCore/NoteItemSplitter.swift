import Foundation

/// Zerlegt eine Notiz ohne Sprachmodell in einzelne Einträge für Ankreuzlisten.
public enum NoteItemSplitter {
    /// Jede Zeile wird ein Eintrag. Bei nur einer Zeile wird an Kommas und Semikolons
    /// getrennt, und ein „und“ im letzten Teil einer Aufzählung trennt ebenfalls
    /// („Milch, Eier und Brot“). Aufzählungszeichen und Nummerierungen werden entfernt.
    public static func items(from text: String) -> [String] {
        let lines = text.split(whereSeparator: \.isNewline).map(clean).filter { !$0.isEmpty }
        guard lines.count == 1, let line = lines.first else { return lines }

        var parts = line.split(whereSeparator: { $0 == "," || $0 == ";" }).map(clean).filter { !$0.isEmpty }
        if parts.count > 1, let last = parts.last, last.contains(" und ") {
            parts.removeLast()
            parts += last.components(separatedBy: " und ").map { clean(Substring($0)) }.filter { !$0.isEmpty }
        }
        return parts
    }

    static func clean(_ raw: Substring) -> String {
        var text = Substring(raw.trimmingCharacters(in: .whitespaces))

        for marker in ["[ ]", "[x]", "[X]", "- ", "• ", "* ", "– ", "· ", "○ ", "● "] where text.hasPrefix(marker) {
            text = Substring(text.dropFirst(marker.count).trimmingCharacters(in: .whitespaces))
        }

        // Nummerierung wie „1. Milch“ oder „2) Eier“, aber nicht „2.5 kg Mehl“.
        let digits = text.prefix(while: \.isNumber)
        let rest = text.dropFirst(digits.count)
        if !digits.isEmpty, let marker = rest.first, marker == "." || marker == ")",
           rest.dropFirst().first?.isWhitespace == true {
            text = rest.dropFirst()
        }

        return text.trimmingCharacters(in: .whitespaces)
    }
}
