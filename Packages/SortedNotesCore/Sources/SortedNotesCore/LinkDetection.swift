import Foundation

// Feature I10: Links in Notizen finden, für die Vorschau mit Titel und Bild.

public enum LinkDetection {
    /// Alle Web-Links im Text, ohne Doppelte, in der Reihenfolge ihres Auftretens.
    /// Erkennt `https://…`, `http://…` und `www.…` (wird zu `https://www.…`).
    public static func links(in text: String) -> [URL] {
        let pattern = #"(?i)\b(?:https?://|www\.)[^\s<>"„“”]+"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        var seen = Set<String>()
        var result: [URL] = []
        for match in regex.matches(in: text, range: range) {
            guard let matchRange = Range(match.range, in: text) else { continue }
            var candidate = String(text[matchRange])
            // Satzzeichen am Ende gehören meist zum Satz, nicht zum Link.
            while let last = candidate.last, ".,;:!?)]}'’".contains(last) {
                if last == ")", candidate.filter({ $0 == "(" }).count >= candidate.filter({ $0 == ")" }).count { break }
                candidate.removeLast()
            }
            if candidate.lowercased().hasPrefix("www.") {
                candidate = "https://" + candidate
            }
            guard let url = URL(string: candidate), let host = url.host, host.contains("."),
                  seen.insert(url.absoluteString).inserted else { continue }
            result.append(url)
        }
        return result
    }

    /// Kurzform für Listen, z. B. „chefkoch.de“ aus „https://www.chefkoch.de/rezepte/…“.
    public static func displayHost(of url: URL) -> String {
        guard var host = url.host?.lowercased() else { return url.absoluteString }
        if host.hasPrefix("www.") {
            host.removeFirst(4)
        }
        return host
    }
}
