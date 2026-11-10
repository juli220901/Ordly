import Foundation

/// Feature I39: Listen im Text einer Notiz, wie in Apple Notizen.
///
/// Der Text bleibt reiner Text (für iCloud, Sprachmodell und Widgets). Eine
/// Listenzeile beginnt mit Tabs für die Einrückung und einem Zeichen:
/// `○ ` offener und `● ` erledigter Checklisten-Eintrag, `• ` Aufzählung,
/// `– ` Strichliste, `1. ` nummerierte Liste.
public enum ListMarker: Equatable, Sendable {
    case checkbox(isDone: Bool)
    case bullet
    case dash
    case number(Int)

    public static let unchecked = "○"
    public static let checked = "●"

    public var text: String {
        switch self {
        case .checkbox(let isDone): (isDone ? Self.checked : Self.unchecked) + " "
        case .bullet: "• "
        case .dash: "– "
        case .number(let number): "\(number). "
        }
    }

    public var kind: ListKind {
        switch self {
        case .checkbox: .checklist
        case .bullet: .bullet
        case .dash: .dash
        case .number: .numbered
        }
    }
}

/// Listenarten für die Knöpfe über der Tastatur.
public enum ListKind: String, CaseIterable, Sendable {
    case checklist
    case bullet
    case dash
    case numbered

    public var title: String {
        switch self {
        case .checklist: "Checkliste"
        case .bullet: "Aufzählung"
        case .dash: "Strichliste"
        case .numbered: "Nummerierte Liste"
        }
    }

    public var symbol: String {
        switch self {
        case .checklist: "checklist"
        case .bullet: "list.bullet"
        case .dash: "list.dash"
        case .numbered: "list.number"
        }
    }

    func marker(number: Int) -> ListMarker {
        switch self {
        case .checklist: .checkbox(isDone: false)
        case .bullet: .bullet
        case .dash: .dash
        case .numbered: .number(number)
        }
    }
}

/// Eine Zeile, zerlegt in Einrückung, Listenzeichen und Inhalt.
public struct ListLine: Equatable, Sendable {
    public var indent: Int
    public var marker: ListMarker?
    public var content: String

    public init(indent: Int = 0, marker: ListMarker? = nil, content: String) {
        self.indent = indent
        self.marker = marker
        self.content = content
    }

    /// Zeile im gespeicherten Format lesen.
    public init(_ line: String) {
        let tabs = line.prefix(while: { $0 == "\t" })
        var rest = line.dropFirst(tabs.count)
        var marker: ListMarker?
        for candidate in [ListMarker.checkbox(isDone: false), .checkbox(isDone: true), .bullet, .dash]
        where rest.hasPrefix(candidate.text) {
            marker = candidate
            rest = rest.dropFirst(candidate.text.count)
            break
        }
        if marker == nil {
            let digits = rest.prefix(while: \.isASCIIDigit)
            if !digits.isEmpty, digits.count <= 3, rest.dropFirst(digits.count).hasPrefix(". "), let number = Int(digits) {
                marker = .number(number)
                rest = rest.dropFirst(digits.count + 2)
            }
        }
        // Tabs ohne Listenzeichen gehören zum Text.
        self.init(indent: marker == nil ? 0 : tabs.count,
                  marker: marker,
                  content: String(marker == nil ? Substring(line) : rest))
    }

    /// Einrückung und Listenzeichen, z. B. `"\t○ "`.
    public var prefix: String {
        guard let marker else { return "" }
        return String(repeating: "\t", count: indent) + marker.text
    }

    public var text: String { prefix + content }

    /// Länge des Präfixes in UTF-16, für `NSRange`.
    public var prefixLength: Int { prefix.utf16.count }
}

/// Bearbeitung einer Zeile: Bereich in der Zeile (UTF-16) ersetzen, danach Cursor setzen.
public struct LineEdit: Equatable, Sendable {
    public let range: Range<Int>
    public let replacement: String
    /// Cursor relativ zum Zeilenanfang.
    public let caret: Int
}

public enum NoteTextFormat {
    // MARK: Tippen

    /// Return in einer Listenzeile: neuer Eintrag gleicher Art. Bei leerem Eintrag
    /// endet die Liste (eingerückt: erst eine Stufe zurück). `nil`: normaler Umbruch.
    public static func newline(in line: String, caret: Int) -> LineEdit? {
        let parsed = ListLine(line)
        guard let marker = parsed.marker, caret >= parsed.prefixLength else { return nil }

        if parsed.content.trimmingCharacters(in: .whitespaces).isEmpty {
            var ended = parsed
            if parsed.indent > 0 {
                ended.indent -= 1
            } else {
                ended.marker = nil
            }
            return LineEdit(range: 0..<line.utf16.count, replacement: ended.prefix, caret: ended.prefixLength)
        }

        let next: ListMarker = switch marker {
        case .number(let number): .number(number + 1)
        case .checkbox: .checkbox(isDone: false)
        default: marker
        }
        let insertion = "\n" + ListLine(indent: parsed.indent, marker: next, content: "").prefix
        return LineEdit(range: caret..<caret, replacement: insertion, caret: caret + insertion.utf16.count)
    }

    /// Leerzeichen nach einem Kürzel am Zeilenanfang wie in Apple Notizen:
    /// `-` → Strichliste, `*` → Aufzählung, `[]` → Checkliste. `beforeCaret` ist
    /// der Text vom Zeilenanfang bis zum Cursor.
    public static func shortcut(beforeCaret: String) -> LineEdit? {
        let tabs = beforeCaret.prefix(while: { $0 == "\t" })
        let marker: ListMarker? = switch beforeCaret.dropFirst(tabs.count) {
        case "-": .dash
        case "*": .bullet
        case "[]", "[ ]": .checkbox(isDone: false)
        default: nil
        }
        guard let marker else { return nil }
        let prefix = ListLine(indent: tabs.count, marker: marker, content: "").prefix
        return LineEdit(range: 0..<beforeCaret.utf16.count, replacement: prefix, caret: prefix.utf16.count)
    }

    // MARK: Knöpfe

    /// Listenart für die Zeilen setzen. Haben alle Zeilen sie schon, wird sie entfernt.
    /// Nummern laufen fort, wenn die Zeile davor schon nummeriert ist.
    public static func toggle(_ kind: ListKind, lines: [String], previousLine: String? = nil) -> [String] {
        let parsed = lines.map(ListLine.init)
        if parsed.allSatisfy({ $0.marker?.kind == kind }) {
            return parsed.map { ListLine(content: $0.content).text }
        }
        var number = 1
        if kind == .numbered, let previousLine, case .number(let previous)? = ListLine(previousLine).marker {
            number = previous + 1
        }
        return parsed.map { line in
            var line = line
            line.marker = kind.marker(number: number)
            number += 1
            return line.text
        }
    }

    /// Einrücken (`by: 1`) oder ausrücken (`by: -1`), nur Listenzeilen.
    public static func indent(lines: [String], by step: Int) -> [String] {
        lines.map { text in
            var line = ListLine(text)
            guard line.marker != nil else { return text }
            line.indent = min(max(line.indent + step, 0), 6)
            return line.text
        }
    }

    /// Checklisten-Eintrag abhaken oder wieder öffnen. `nil`, wenn die Zeile keiner ist.
    public static func toggleCheckbox(_ line: String) -> String? {
        var parsed = ListLine(line)
        guard case .checkbox(let isDone)? = parsed.marker else { return nil }
        parsed.marker = .checkbox(isDone: !isDone)
        return parsed.text
    }

    /// Nummerierte Zeilen nach `index` fortlaufend zählen, solange die Liste weitergeht.
    public static func renumber(lines: [String], after index: Int) -> [String] {
        guard lines.indices.contains(index), case .number(var number)? = ListLine(lines[index]).marker else { return lines }
        let indent = ListLine(lines[index]).indent
        var result = lines
        for position in result.indices where position > index {
            var line = ListLine(result[position])
            guard case .number? = line.marker else { break }
            if line.indent > indent { continue }
            guard line.indent == indent else { break }
            number += 1
            line.marker = .number(number)
            result[position] = line.text
        }
        return result
    }

    // MARK: Import

    /// Text aus Apple Notizen (über Kurzbefehle) ins Listenformat bringen. Listen
    /// kommen dort z. B. als `"\t•\tMilch"` oder `"\t\t◦\tEier"`, Absätze mit
    /// U+2028, Anhänge als U+FFFC. Mehrfach anwendbar, ändert dann nichts mehr.
    public static func normalizedImport(_ text: String) -> String {
        var cleaned = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        for separator in ["\u{2028}", "\u{2029}", "\u{0085}"] {
            cleaned = cleaned.replacingOccurrences(of: separator, with: "\n")
        }
        for space in ["\u{00A0}", "\u{202F}", "\u{2007}"] {
            cleaned = cleaned.replacingOccurrences(of: space, with: " ")
        }
        for invisible in ["\u{FFFC}", "\u{200B}", "\u{FEFF}"] {
            cleaned = cleaned.replacingOccurrences(of: invisible, with: "")
        }

        let raw = cleaned.components(separatedBy: "\n").map { line -> (level: Int, line: ListLine?, text: String) in
            let text = String(line.reversed().drop(while: \.isWhitespace).reversed())
            guard let (level, parsed) = importedListLine(text) else { return (0, nil, text) }
            return (level, parsed, text)
        }

        // Kleinste Einrückung einer Liste ist die oberste Stufe.
        let base = raw.compactMap { $0.line == nil ? nil : $0.level }.min() ?? 0
        var lines: [String] = raw.map { entry in
            guard var line = entry.line else { return entry.text }
            line.indent = min(entry.level - base, 6)
            return line.text
        }

        // Leerzeilen zwischen zwei Listeneinträgen entfernen, mehr als eine Leerzeile zusammenfassen.
        var result: [String] = []
        for (index, line) in lines.enumerated() {
            if line.isEmpty {
                let previous = result.last
                let next = lines[(index + 1)...].first { !$0.isEmpty }
                if previous == nil || previous?.isEmpty == true { continue }
                if let previous, let next, ListLine(previous).marker != nil, ListLine(next).marker != nil { continue }
            }
            result.append(line)
        }
        while result.last?.isEmpty == true { result.removeLast() }
        lines = result
        return lines.joined(separator: "\n")
    }

    /// Listenzeile in einem fremden Format erkennen: Einrückungsstufe und Zeile.
    static func importedListLine(_ text: String) -> (Int, ListLine)? {
        var level = 0
        var spaces = 0
        var rest = Substring(text)
        while let first = rest.first, first == "\t" || first == " " {
            if first == "\t" { level += 1 } else { spaces += 1 }
            rest = rest.dropFirst()
        }
        level += spaces / 4

        // Schon im eigenen Format?
        let own = ListLine(String(rest))
        if let marker = own.marker {
            return (level, ListLine(marker: marker, content: own.content))
        }

        let markers: [(String, ListMarker)] = [
            ("- [ ]", .checkbox(isDone: false)), ("- [x]", .checkbox(isDone: true)), ("- [X]", .checkbox(isDone: true)),
            ("* [ ]", .checkbox(isDone: false)), ("* [x]", .checkbox(isDone: true)),
            ("[ ]", .checkbox(isDone: false)), ("[x]", .checkbox(isDone: true)), ("[X]", .checkbox(isDone: true)),
            ("☐", .checkbox(isDone: false)), ("□", .checkbox(isDone: false)), ("◯", .checkbox(isDone: false)),
            ("☑", .checkbox(isDone: true)), ("☒", .checkbox(isDone: true)), ("✓", .checkbox(isDone: true)),
            ("✔", .checkbox(isDone: true)), ("✅", .checkbox(isDone: true)),
            ("•", .bullet), ("◦", .bullet), ("▪", .bullet), ("▫", .bullet), ("‣", .bullet), ("∙", .bullet),
            ("*", .bullet), ("-", .dash), ("–", .dash), ("—", .dash), ("⁃", .dash),
        ]
        for (symbol, marker) in markers where rest.hasPrefix(symbol) {
            let after = rest.dropFirst(symbol.count)
            guard let space = after.first, space.isWhitespace else { continue }
            let content = after.drop(while: \.isWhitespace)
            guard !content.isEmpty || marker.kind == .checklist else { return nil }
            return (level, ListLine(marker: marker, content: String(content)))
        }

        // „1.“ oder „1)“ mit Leerraum danach, nicht „2.5 kg“.
        let digits = rest.prefix(while: \.isASCIIDigit)
        let after = rest.dropFirst(digits.count)
        if !digits.isEmpty, digits.count <= 3, let number = Int(digits),
           let punctuation = after.first, punctuation == "." || punctuation == ")",
           let space = after.dropFirst().first, space.isWhitespace {
            let content = after.dropFirst().drop(while: \.isWhitespace)
            guard !content.isEmpty else { return nil }
            return (level, ListLine(marker: .number(number), content: String(content)))
        }
        return nil
    }
}

private extension Character {
    var isASCIIDigit: Bool { isASCII && isNumber }
}
