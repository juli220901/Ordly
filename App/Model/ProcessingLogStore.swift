import Foundation
import Observation
import SortedNotesCore

/// Feature I18: speichert das Verarbeitungsprotokoll in `UserDefaults`.
@MainActor
@Observable
final class ProcessingLogStore {
    private(set) var log: ProcessingLog

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        log = defaults.data(forKey: SettingsKey.processingLog)
            .flatMap { try? JSONDecoder().decode(ProcessingLog.self, from: $0) } ?? ProcessingLog()
    }

    func add(_ entry: ProcessingLogEntry) {
        log.add(entry)
        save()
    }

    func clear() {
        log.removeAll()
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(log) {
            defaults.set(data, forKey: SettingsKey.processingLog)
        }
    }
}
