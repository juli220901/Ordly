import SortedNotesCore
import SwiftData
import SwiftUI

@main
struct SortedNotesApp: App {
    private let container: ModelContainer
    @State private var categoryStore: CategoryStore
    @State private var coordinator: SortingCoordinator

    init() {
        let demo = DemoScene.current
        if let demo {
            DemoData.prepareSettings(for: demo)
        }

        do {
            container = try ModelContainer(
                for: Note.self, ListItem.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: demo != nil)
            )
        } catch {
            fatalError("Datenbank konnte nicht geöffnet werden: \(error)")
        }

        let store = CategoryStore()
        let classifier: any NoteClassifier
        let shortener: any NoteShortener
        let status: @MainActor () -> String?
        if let demo {
            DemoData.insertNotes(for: demo, in: container.mainContext)
            classifier = DemoClassifier()
            shortener = DemoShortener()
            status = { nil }
        } else {
            classifier = FoundationModelsClassifier()
            shortener = FoundationModelsShortener()
            status = { FoundationModelsClassifier.unavailableMessage }
        }

        _categoryStore = State(initialValue: store)
        _coordinator = State(initialValue: SortingCoordinator(
            context: container.mainContext,
            sorter: NoteSorter(classifier: classifier),
            processor: NoteProcessor(shortener: shortener),
            categories: store,
            status: status
        ))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(coordinator)
                .environment(categoryStore)
        }
        .modelContainer(container)
    }
}
