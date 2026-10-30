import FoundationModels
import SortedNotesCore

/// Sortiert mit Apples On-Device-Sprachmodell (Apple Intelligence).
struct FoundationModelsClassifier: NoteClassifier {
    func classify(
        _ note: String,
        among categories: [NoteCategory],
        examples: [SortingExample]
    ) async throws -> String {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = ClassificationPrompt(note: note, categories: categories, examples: examples)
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
        } catch {
            throw FoundationModelsSupport.mapped(error)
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

@Generable
struct Essentials {
    @Guide(description: "Die wesentlichen Einträge der Notiz, jeder so kurz wie möglich")
    var entries: [String]
}

/// Kürzt Notizen mit dem On-Device-Sprachmodell aufs Nötigste.
struct FoundationModelsShortener: NoteShortener {
    func essentials(of note: String, in category: NoteCategory) async throws -> [String] {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = ShorteningPrompt(note: note, category: category)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        do {
            let response = try await session.respond(
                to: prompt.text,
                generating: Essentials.self,
                options: GenerationOptions(sampling: .greedy)
            )
            return response.content.entries
        } catch {
            throw FoundationModelsSupport.mapped(error)
        }
    }
}

enum FoundationModelsSupport {
    static func availableModel() throws -> SystemLanguageModel {
        let model = SystemLanguageModel.default
        guard case .available = model.availability else {
            throw ClassificationError.temporarilyUnavailable
        }
        return model
    }

    /// Vorübergehende Fehler werden zu `temporarilyUnavailable`, damit später erneut versucht wird.
    static func mapped(_ error: any Error) -> any Error {
        guard let generationError = error as? LanguageModelSession.GenerationError else { return error }
        switch generationError {
        case .rateLimited, .concurrentRequests, .assetsUnavailable:
            return ClassificationError.temporarilyUnavailable
        default:
            return error
        }
    }
}
