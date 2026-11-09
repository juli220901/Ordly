import Foundation
import Observation

/// Feature F8: Fotos, die im Editor an den Entwurf gehängt wurden. Sie liegen als
/// Dateien vor, damit sie wie der Entwurfstext das Schließen der App überstehen.
@MainActor
@Observable
final class DraftImages {
    struct Item: Identifiable, Equatable {
        let id: String
        let url: URL
    }

    private(set) var items: [Item] = []

    @ObservationIgnored private let directory: URL

    init() {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        directory = base.appendingPathComponent("Entwurf-Fotos", isDirectory: true)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let files = (try? FileManager.default.contentsOfDirectory(
            at: directory, includingPropertiesForKeys: [.creationDateKey]
        )) ?? []
        items = files
            .filter { $0.pathExtension == "jpg" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
            .map { Item(id: $0.lastPathComponent, url: $0) }
    }

    var isEmpty: Bool { items.isEmpty }

    /// `data` muss schon verkleinertes JPEG sein.
    func add(_ data: Data) {
        // Zeitstempel vorne, damit die Reihenfolge beim nächsten Start erhalten bleibt.
        let name = String(format: "%.0f-%@.jpg", Date.now.timeIntervalSince1970 * 1000, UUID().uuidString)
        let url = directory.appendingPathComponent(name)
        guard (try? data.write(to: url, options: .atomic)) != nil else { return }
        items.append(Item(id: name, url: url))
    }

    func remove(_ item: Item) {
        try? FileManager.default.removeItem(at: item.url)
        items.removeAll { $0.id == item.id }
    }

    /// Daten aller Fotos, in der Reihenfolge des Anhängens.
    func data() -> [Data] {
        items.compactMap { try? Data(contentsOf: $0.url) }
    }

    func removeAll() {
        for item in items {
            try? FileManager.default.removeItem(at: item.url)
        }
        items = []
    }
}
