import Foundation
import Observation
import SortedNotesCore

/// Hält die `CategoryConfiguration` und speichert jede Änderung in `UserDefaults`.
/// Mit iCloud-Sync (Feature I12) zusätzlich im iCloud-Schlüsselspeicher, damit
/// alle Geräte dieselben Kategorien kennen.
@MainActor
@Observable
final class CategoryStore {
    var configuration: CategoryConfiguration {
        didSet {
            if !isApplyingRemoteChange { save() }
        }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cloud: NSUbiquitousKeyValueStore?
    @ObservationIgnored private var isApplyingRemoteChange = false
    @ObservationIgnored private var observer: NSObjectProtocol?

    private static let cloudKey = "categoryConfiguration"
    private static let cloudDateKey = "categoryConfigurationUpdatedAt"
    /// Wann dieses Gerät die Kategorien zuletzt mit iCloud abgeglichen hat.
    private static let lastSyncKey = "categoryConfigurationSyncedAt"

    init(defaults: UserDefaults = .standard, syncsWithICloud: Bool = false) {
        self.defaults = defaults
        self.cloud = syncsWithICloud ? .default : nil
        if let data = defaults.data(forKey: SettingsKey.categoryConfiguration),
           let stored = try? JSONDecoder().decode(CategoryConfiguration.self, from: data) {
            configuration = stored
        } else if let oldSelection = defaults.string(forKey: SettingsKey.selectedCategories) {
            configuration = .migrated(fromSelection: oldSelection)
        } else {
            configuration = .default
        }

        guard let cloud else { return }
        cloud.synchronize()
        // Beim ersten Abgleich gewinnt iCloud, damit ein neues Gerät die
        // Kategorien der anderen übernimmt. Danach die neuere Fassung.
        let firstSync = defaults.object(forKey: Self.lastSyncKey) == nil
        if let remote = remoteConfiguration(),
           firstSync || remote.date > (defaults.object(forKey: Self.lastSyncKey) as? Date ?? .distantPast) {
            apply(remote.configuration, date: remote.date)
        } else {
            save()
        }
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloud,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let remote = self.remoteConfiguration() else { return }
                self.apply(remote.configuration, date: remote.date)
            }
        }
    }

    /// Feature I34: zurück zur Auswahl ab Werk (mit iCloud-Sync auch dort).
    func reset() {
        configuration = .default
    }

    private func remoteConfiguration() -> (configuration: CategoryConfiguration, date: Date)? {
        guard let cloud,
              let data = cloud.data(forKey: Self.cloudKey),
              let configuration = try? JSONDecoder().decode(CategoryConfiguration.self, from: data) else { return nil }
        let date = cloud.object(forKey: Self.cloudDateKey) as? Date ?? .distantPast
        return (configuration, date)
    }

    private func apply(_ remote: CategoryConfiguration, date: Date) {
        if remote != configuration {
            isApplyingRemoteChange = true
            configuration = remote
            isApplyingRemoteChange = false
        }
        if let data = try? JSONEncoder().encode(remote) {
            defaults.set(data, forKey: SettingsKey.categoryConfiguration)
        }
        defaults.set(date, forKey: Self.lastSyncKey)
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(configuration) else { return }
        defaults.set(data, forKey: SettingsKey.categoryConfiguration)
        if let cloud {
            let now = Date.now
            cloud.set(data, forKey: Self.cloudKey)
            cloud.set(now, forKey: Self.cloudDateKey)
            defaults.set(now, forKey: Self.lastSyncKey)
        }
    }
}
