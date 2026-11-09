import Foundation

// Feature F8: Fotos in Notizen. Das Sprachmodell versteht nur Text. Die App liest
// deshalb vorher mit dem Vision-Framework Text und grobe Bildinhalte aus dem Foto,
// und dieser Text kommt zusammen mit der Notiz zum Sortieren.

/// Was Vision in einem Foto erkannt hat.
public struct ImageAnalysis: Equatable, Sendable {
    /// Gelesener Text, Zeilen mit Zeilenumbruch getrennt.
    public var recognizedText: String
    /// Grobe Bildinhalte, wichtigste zuerst, z. B. „food“, „plant“.
    public var labels: [String]

    public init(recognizedText: String = "", labels: [String] = []) {
        self.recognizedText = recognizedText
        self.labels = labels
    }
}

public enum ImageContext {
    /// Höchstens so viele Zeichen Bildtext je Foto, damit der Prompt klein bleibt.
    public static let maximumTextLength = 400
    /// Höchstens so viele Bildinhalte je Foto.
    public static let maximumLabels = 3

    /// Text für das Sortieren: Notiztext plus je Foto Bildtext und Bildinhalte.
    /// Ohne verwertbare Fotos bleibt der Notiztext unverändert.
    public static func classificationText(note: String, images: [ImageAnalysis]) -> String {
        var parts: [String] = []
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            parts.append(trimmed)
        }
        for image in images {
            let text = condensed(image.recognizedText)
            let labels = image.labels.prefix(maximumLabels).map { $0.replacingOccurrences(of: "_", with: " ") }
            var line: [String] = []
            if !text.isEmpty {
                line.append("Text auf dem Foto: \(text)")
            }
            if !labels.isEmpty {
                line.append("Auf dem Foto zu sehen: \(labels.joined(separator: ", "))")
            }
            if !line.isEmpty {
                parts.append(line.joined(separator: ". "))
            }
        }
        return parts.joined(separator: "\n")
    }

    /// Zeilen zusammengefasst und gekürzt.
    static func condensed(_ text: String) -> String {
        let joined = text
            .split(whereSeparator: \.isNewline)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        guard joined.count > maximumTextLength else { return joined }
        return String(joined.prefix(maximumTextLength)).trimmingCharacters(in: .whitespaces) + " …"
    }
}
