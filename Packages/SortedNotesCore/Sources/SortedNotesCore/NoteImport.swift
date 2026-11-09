import Foundation

/// Feature I31: Import aus Apple Notizen über die Kurzbefehle-App.
public enum NoteImport {
    /// Kennung einer importierten Notiz, damit ein zweiter Import keine Doppel anlegt.
    /// Gleicher Text (ohne Unterschiede bei Leerraum und Groß-/Kleinschreibung) und
    /// gleicher Zeitpunkt ergeben dieselbe Kennung.
    public static func key(text: String, createdAt: Date?) -> String {
        let hash = fnv1a(normalized(text))
        let hex = String(hash, radix: 16)
        guard let createdAt else { return hex }
        return "\(hex)-\(Int(createdAt.timeIntervalSince1970.rounded(.down)))"
    }

    static func normalized(_ text: String) -> String {
        text.lowercased()
            .split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
    }

    /// `part` ist ein echtes Stück von `text` und kürzer, z. B. nach dem Aufteilen.
    /// Dann darf ein erneuter Import die Notiz wiederherstellen.
    public static func isFragment(_ part: String, of text: String) -> Bool {
        let fragment = TextEssence.of(part)
        let whole = TextEssence.of(text)
        return !fragment.isEmpty && fragment.count < whole.count && whole.contains(fragment)
    }

    /// Kategorie, deren Name zum Ordner in Apple Notizen passt, sonst `nil` (dann sortiert das Modell).
    public static func categoryID(forFolder folder: String?, in categories: [NoteCategory]) -> String? {
        guard let folder else { return nil }
        let wanted = folded(folder)
        guard !wanted.isEmpty else { return nil }
        return categories.first { folded($0.name) == wanted || folded($0.id) == wanted }?.id
    }

    private static func folded(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "de_DE"))
    }

    /// FNV-1a mit 64 Bit: stabil über App-Starts hinweg, anders als `Hasher`.
    private static func fnv1a(_ text: String) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in text.utf8 {
            hash ^= UInt64(byte)
            hash = hash &* 0x0000_0100_0000_01b3
        }
        return hash
    }
}
