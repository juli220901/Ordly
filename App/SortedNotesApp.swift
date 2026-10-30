import SortedNotesCore
import SwiftData
import SwiftUI

@main
struct SortedNotesApp: App {
    private let container: ModelContainer
    @State private var coordinator: SortingCoordinator

    init() {
        let demo = DemoScene.current
        do {
            container = try ModelContainer(
                for: Note.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: demo != nil)
            )
        } catch {
            fatalError("Datenbank konnte nicht geöffnet werden: \(error)")
        }

        let classifier: any NoteClassifier
        let status: @MainActor () -> String?
        if let demo {
            DemoData.prepare(demo, in: container.mainContext)
            classifier = DemoClassifier()
            status = { nil }
        } else {
            classifier = FoundationModelsClassifier()
            status = { FoundationModelsClassifier.unavailableMessage }
        }

        _coordinator = State(initialValue: SortingCoordinator(
            context: container.mainContext,
            sorter: NoteSorter(classifier: classifier),
            status: status
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(coordinator)
        }
        .modelContainer(container)
    }
}
