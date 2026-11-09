import AppIntents
import Foundation
import SortedNotesCore

/// Feature I31: Aktion „Notiz in Ordly importieren“ für die Kurzbefehle-App. Ein
/// Kurzbefehl sucht alle Apple Notizen und ruft die Aktion für jede einzeln auf
/// (Anleitung: `ImportGuideView`).
struct ImportNoteIntent: AppIntent {
    static let title: LocalizedStringResource = "Notiz in Ordly importieren"
    static let description = IntentDescription(
        "Legt eine Notiz in Ordly an, z. B. aus Apple Notizen. Bereits importierte Notizen werden übersprungen.",
        categoryName: "Import"
    )
    static let openAppWhenRun = false

    /// Optional, damit Kurzbefehle bei Notizen ohne Text (z. B. nur Fotos) nicht nachfragt.
    @Parameter(title: "Text")
    var text: String?

    @Parameter(title: "Erstellt am")
    var createdAt: Date?

    @Parameter(title: "Ordner", description: "Heißt eine Kategorie so, landet die Notiz direkt dort.")
    var folder: String?

    static var parameterSummary: some ParameterSummary {
        Summary("\(\.$text) in Ordly importieren") {
            \.$createdAt
            \.$folder
        }
    }

    @Dependency private var coordinator: SortingCoordinator

    /// `true`, wenn die Notiz neu angelegt oder wiederhergestellt wurde.
    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Bool> {
        guard AppFeature.importNotes.isEnabled else {
            throw ImportError.disabled
        }
        let outcome = coordinator.importNote(text ?? "", createdAt: createdAt, folder: folder)
        return .result(value: outcome == .imported || outcome == .repaired)
    }

    enum ImportError: Error, CustomLocalizedStringResourceConvertible {
        case disabled

        var localizedStringResource: LocalizedStringResource {
            "Der Import ist in Ordly ausgeschaltet (Einstellungen → Allgemein)."
        }
    }
}
