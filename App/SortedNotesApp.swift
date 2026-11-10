import AppIntents
import SortedNotesCore
import SwiftData
import SwiftUI
import UserNotifications

@main
struct SortedNotesApp: App {
    private let container: ModelContainer
    @State private var categoryStore: CategoryStore
    @State private var logStore: ProcessingLogStore
    @State private var coordinator: SortingCoordinator
    /// Feature F8
    @State private var draftImages: DraftImages

    init() {
        let demo = DemoScene.current
        if let demo {
            DemoData.prepareSettings(for: demo)
        }

        do {
            // Feature I12: mit iCloud-Sync, wenn eingeschaltet.
            container = try CloudSync.makeContainer(inMemory: demo != nil)
        } catch {
            fatalError("Datenbank konnte nicht geöffnet werden: \(error)")
        }

        let store = CategoryStore(syncsWithICloud: CloudSync.isActive)
        let images = DraftImages()
        if let demo {
            DemoData.prepareDraftImages(images, for: demo)
        }
        let log = ProcessingLogStore()
        let classifier: any NoteClassifier
        let shortener: any NoteShortener
        let rewriter: any NoteRewriter
        let splitter: any NoteSplitter
        let aisleAssigner: any AisleAssigner
        let suggester: any CategorySuggester
        let status: @MainActor () -> String?
        if let demo {
            DemoData.insertNotes(for: demo, in: container.mainContext)
            classifier = DemoClassifier()
            shortener = DemoTextModel()
            rewriter = DemoTextModel()
            splitter = DemoTextModel()
            aisleAssigner = DemoTextModel()
            suggester = DemoTextModel()
            status = { nil }
        } else {
            classifier = FoundationModelsClassifier()
            shortener = FoundationModelsShortener()
            rewriter = FoundationModelsRewriter()
            splitter = FoundationModelsSplitter()
            aisleAssigner = FoundationModelsAisleAssigner()
            suggester = FoundationModelsCategorySuggester()
            status = { FoundationModelsClassifier.unavailableMessage }
        }

        let coordinator = SortingCoordinator(
            context: container.mainContext,
            sorter: NoteSorter(classifier: classifier),
            splitter: splitter,
            processor: NoteProcessor(shortener: shortener, rewriter: rewriter, aisleAssigner: aisleAssigner),
            suggester: suggester,
            categories: store,
            log: log,
            status: status
        )

        // Feature I39: früher importierte Listen einmalig aufräumen.
        if demo == nil {
            coordinator.moveNotesOfMergedCategories()
            coordinator.formatImportedNotes()
        }

        // Feature I22: Antippen einer Mitteilung öffnet die Notiz.
        UNUserNotificationCenter.current().delegate = NotificationRouter.shared
        NotificationRouter.shared.onOpen = { [weak coordinator] id in
            coordinator?.reminderToOpen = id
        }

        _categoryStore = State(initialValue: store)
        _logStore = State(initialValue: log)
        _coordinator = State(initialValue: coordinator)
        // Feature I31: für die Kurzbefehl-Aktion `ImportNoteIntent`.
        AppDependencyManager.shared.add(dependency: coordinator)
        _draftImages = State(initialValue: images)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                // Ausdrücklich gesetzt, weil iOS die Akzentfarbe aus dem Asset-Katalog nicht überall übernimmt.
                .tint(Color("AccentColor"))
                .environment(coordinator)
                .environment(categoryStore)
                .environment(logStore)
                .environment(draftImages)
        }
        .modelContainer(container)
    }
}
