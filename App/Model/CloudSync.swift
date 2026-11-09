import Foundation
import SortedNotesCore
import SwiftData

// Feature I12: iCloud-Sync. Notizen gleicht SwiftData über CloudKit ab
// (private Datenbank des Nutzers), die Kategorien über den iCloud-Schlüsselspeicher.
// Der Schalter wirkt beim nächsten Start, weil die Datenbank nur beim Start
// geöffnet wird.

enum CloudSync {
    static let containerID = "iCloud.com.juli220901.sortednotes"

    enum State {
        case off
        case active
        /// Eingeschaltet, aber die iCloud-Datenbank ließ sich nicht öffnen.
        case failed
    }

    /// Zustand seit dem Start der App.
    private(set) static var state: State = .off

    static var isActive: Bool { state == .active }

    /// Öffnet die Datenbank, mit iCloud-Sync, wenn der Schalter an ist.
    /// Ohne ausdrückliches `.none` würde SwiftData den iCloud-Container aus den
    /// Entitlements automatisch nutzen.
    static func makeContainer(inMemory: Bool) throws -> ModelContainer {
        let schema = Schema([Note.self, ListItem.self, NoteImage.self])
        if !inMemory, AppFeature.iCloudSync.isEnabled {
            do {
                let configuration = ModelConfiguration(schema: schema, cloudKitDatabase: .private(containerID))
                let container = try ModelContainer(for: schema, configurations: configuration)
                state = .active
                return container
            } catch {
                state = .failed
            }
        }
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: configuration)
    }
}
