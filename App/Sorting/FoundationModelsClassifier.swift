import FoundationModels
import SortedNotesCore

/// Sortiert mit Apples On-Device-Sprachmodell (Apple Intelligence).
struct FoundationModelsClassifier: NoteClassifier {
    func classify(_ note: String, among categories: [NoteCategory]) async throws -> String {
        let model = SystemLanguageModel.default
        guard case .available = model.availability else {
            throw ClassificationError.temporarilyUnavailable
        }

        let prompt = ClassificationPrompt(note: note, categories: categories)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        // Guided generation: Das Modell darf nur mit einer der Kategorie-IDs antworten.
        let choice = DynamicGenerationSchema(
            name: "Kategorie",
            description: "ID der passenden Kategorie",
            anyOf: categories.map(\.id)
        )
        let schema = try GenerationSchema(root: choice, dependencies: [])

        do {
            let response = try await session.respond(
                to: prompt.text,
                schema: schema,
                options: GenerationOptions(sampling: .greedy)
            )
            return try response.content.value(String.self)
        } catch let error as LanguageModelSession.GenerationError {
            switch error {
            case .rateLimited, .concurrentRequests, .assetsUnavailable:
                throw ClassificationError.temporarilyUnavailable
            default:
                throw error
            }
        }
    }

    /// Hinweis für die Oberfläche, wenn nicht sortiert werden kann, sonst `nil`.
    static var unavailableMessage: String? {
        switch SystemLanguageModel.default.availability {
        case .available:
            nil
        case .unavailable(.deviceNotEligible):
            "Dieses Gerät unterstützt Apple Intelligence nicht. Notizen können nicht automatisch sortiert werden."
        case .unavailable(.appleIntelligenceNotEnabled):
            "Aktiviere Apple Intelligence in den Einstellungen, damit deine Notizen sortiert werden."
        case .unavailable(.modelNotReady):
            "Das Sprachmodell wird noch geladen. Deine Notizen werden sortiert, sobald es bereit ist."
        case .unavailable:
            "Apple Intelligence ist gerade nicht verfügbar."
        }
    }
}
