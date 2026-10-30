import Foundation
import Observation
import SortedNotesCore

/// Hält die `CategoryConfiguration` und speichert jede Änderung in `UserDefaults`.
@MainActor
@Observable
final class CategoryStore {
    var configuration: CategoryConfiguration {
        didSet { save() }
    }

    @ObservationIgnored private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: SettingsKey.categoryConfiguration),
           let stored = try? JSONDecoder().decode(CategoryConfiguration.self, from: data) {
            configuration = stored
        } else if let oldSelection = defaults.string(forKey: SettingsKey.selectedCategories) {
            configuration = .migrated(fromSelection: oldSelection)
        } else {
            configuration = .default
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(configuration) {
            defaults.set(data, forKey: SettingsKey.categoryConfiguration)
        }
    }
}
