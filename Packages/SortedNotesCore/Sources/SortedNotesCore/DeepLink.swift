import Foundation

// Feature I6: Links aus den Widgets in die App, z. B. `ordly://neu`.

public enum DeepLink: Equatable, Sendable {
    /// Leeres Blatt mit Tastatur.
    case newNote
    /// Eine Kategorie öffnen.
    case category(String)

    public static let scheme = "ordly"

    public var url: URL {
        switch self {
        case .newNote:
            return URL(string: "\(Self.scheme)://neu")!
        case .category(let id):
            let encoded = id.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? id
            return URL(string: "\(Self.scheme)://kategorie/\(encoded)")!
        }
    }

    public init?(url: URL) {
        guard url.scheme?.lowercased() == Self.scheme else { return nil }
        switch url.host?.lowercased() {
        case "neu":
            self = .newNote
        case "kategorie":
            let id = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
            guard !id.isEmpty else { return nil }
            self = .category(id.removingPercentEncoding ?? id)
        default:
            return nil
        }
    }
}
