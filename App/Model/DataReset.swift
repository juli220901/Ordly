import Foundation

/// Feature I34: setzt Ordly komplett zurück, wie frisch installiert. Danach startet
/// die Einführung, weil `onboardingCompleted` mit den übrigen Einstellungen gelöscht wird.
@MainActor
enum DataReset {
    static func run(
        coordinator: SortingCoordinator,
        categories: CategoryStore,
        log: ProcessingLogStore,
        draftImages: DraftImages
    ) {
        coordinator.deleteEverything()
        draftImages.removeAll()
        log.clear()
        categories.reset()

        // Alle Einstellungen: Entwurf, Schalter, Kategorien, Import- und Hinweis-Stände.
        if let domain = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: domain)
        }

        // Widgets zeigen danach den leeren Stand.
        coordinator.updateWidgets()
    }
}
