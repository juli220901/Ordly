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

        // Guided generation: Erst das Thema in wenigen Wörtern, dann einer der Kategorienamen
        // (`NoteSorter` bildet den Namen auf die ID ab).
        // Das Thema zuerst zu benennen verringert die Neigung des kleinen Modells,
        // einfach Kategorien vom Anfang der Liste zu nehmen.
        let choice = DynamicGenerationSchema(
            name: "Kategorie",
            description: "Name der passenden Kategorie",
            anyOf: ClassificationPrompt.ordered(categories).map(\.name)
        )
        let answer = DynamicGenerationSchema(
            name: "Zuordnung",
            properties: [
                .init(name: "thema", description: "Worum geht es in der Notiz? Zwei bis vier Wörter", schema: .init(type: String.self)),
                .init(name: "kategorie", schema: choice),
            ]
        )
        let schema = try GenerationSchema(root: answer, dependencies: [])

        do {
            let response = try await session.respond(
                to: prompt.text,
                schema: schema,
                options: GenerationOptions(sampling: .greedy)
            )
            return try response.content.value(String.self, forProperty: "kategorie")
        } catch LanguageModelSession.GenerationError.guardrailViolation {
            // Z. B. Songtexte mit derber Sprache: noch einmal mit den lockeren Regeln,
            // die Apple für das Verarbeiten von Nutzertexten vorsieht.
            return try await classifyPermissively(prompt: prompt, categories: categories)
        } catch {
            throw FoundationModelsSupport.mapped(error)
        }
    }

    /// Mit `permissiveContentTransformations` gibt es nur freie Textantworten, keine
    /// geführte Ausgabe. Der Kategoriename wird deshalb aus der Antwort herausgesucht.
    private func classifyPermissively(prompt: ClassificationPrompt, categories: [NoteCategory]) async throws -> String {
        let model = SystemLanguageModel(guardrails: .permissiveContentTransformations)
        guard case .available = model.availability else { throw ClassificationError.temporarilyUnavailable }
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))
        do {
            let response = try await session.respond(to: prompt.text, options: GenerationOptions(sampling: .greedy))
            return ClassificationPrompt.categoryName(in: response.content, among: categories) ?? response.content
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
    func essentials(of note: String, in category: NoteCategory, correctingSpelling: Bool) async throws -> [String] {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = ShorteningPrompt(note: note, category: category, correctingSpelling: correctingSpelling)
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

@Generable
struct Segments {
    @Guide(description: "Die Abschnitte der Notiz im Wortlaut, jeder zu genau einem Thema")
    var segments: [String]
}

/// Teilt Notizen mit mehreren Themen mit dem On-Device-Sprachmodell auf.
struct FoundationModelsSplitter: NoteSplitter {
    func segments(of note: String) async throws -> [String] {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = SplitPrompt(note: note)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        do {
            let response = try await session.respond(
                to: prompt.text,
                generating: Segments.self,
                options: GenerationOptions(sampling: .greedy)
            )
            return response.content.segments
        } catch {
            throw FoundationModelsSupport.mapped(error)
        }
    }
}

@Generable
struct CorrectedNote {
    @Guide(description: "Nur der korrigierte Text der Notiz, ohne Einleitung oder Kommentar")
    var text: String
}

@Generable
struct PolishedDraft {
    @Guide(description: "Kurzer Titel mit höchstens sechs Wörtern, oder leer")
    var title: String
    @Guide(description: "Text in ganzen Sätzen, ohne Einleitung, oder leer")
    var text: String
    @Guide(description: "Kurze Stichpunkte ohne Aufzählungszeichen, oder leer")
    var points: [String]
}

/// Korrigiert oder formuliert Notizen mit dem On-Device-Sprachmodell aus.
struct FoundationModelsRewriter: NoteRewriter {
    func correct(_ note: String, in category: NoteCategory) async throws -> String {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = CorrectionPrompt(note: note, category: category)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        do {
            let response = try await session.respond(
                to: prompt.text,
                generating: CorrectedNote.self,
                options: GenerationOptions(sampling: .greedy)
            )
            return response.content.text
        } catch {
            throw FoundationModelsSupport.mapped(error)
        }
    }

    func polish(_ note: String, style: PolishStyle, in category: NoteCategory) async throws -> PolishedText {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = PolishPrompt(note: note, style: style, category: category)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        do {
            let response = try await session.respond(
                to: prompt.text,
                generating: PolishedDraft.self,
                options: GenerationOptions(sampling: .greedy)
            )
            let draft = response.content
            return PolishedText(title: draft.title, text: draft.text, points: draft.points)
        } catch {
            throw FoundationModelsSupport.mapped(error)
        }
    }
}

// MARK: Feature I20

@Generable
enum GeneratedAisle {
    case produce, bakery, dairy, meat, frozen, pantry, drinks, snacks, drugstore, household, other
}

@Generable
struct AisleList {
    @Guide(description: "Für jeden Eintrag in derselben Reihenfolge die passende Abteilung")
    var aisles: [GeneratedAisle]
}

/// Ordnet Einträge einer Einkaufsliste mit dem On-Device-Sprachmodell Abteilungen zu.
struct FoundationModelsAisleAssigner: AisleAssigner {
    func aisles(for items: [String]) async throws -> [Aisle] {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = AislePrompt(items: items)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        do {
            let response = try await session.respond(
                to: prompt.text,
                generating: AisleList.self,
                options: GenerationOptions(sampling: .greedy)
            )
            return response.content.aisles.map { Aisle(rawValue: String(describing: $0)) ?? .other }
        } catch {
            throw FoundationModelsSupport.mapped(error)
        }
    }
}

// MARK: Feature I21

@Generable
struct SuggestedCategory {
    @Guide(description: "Kurzer Name der neuen Kategorie, ein bis drei Wörter, oder leer")
    var name: String
    @Guide(description: "Kurze Beschreibung, was in die Kategorie gehört")
    var hint: String
    @Guide(description: "Nummern der Notizen, die in die neue Kategorie passen")
    var noteNumbers: [Int]
}

/// Schlägt mit dem On-Device-Sprachmodell eine neue Kategorie vor.
struct FoundationModelsCategorySuggester: CategorySuggester {
    func suggestCategory(for notes: [String], existing: [NoteCategory]) async throws -> CategorySuggestion? {
        let model = try FoundationModelsSupport.availableModel()
        let prompt = CategorySuggestionPrompt(notes: notes, existing: existing)
        let session = LanguageModelSession(model: model, instructions: Instructions(prompt.instructions))

        do {
            let response = try await session.respond(
                to: prompt.text,
                generating: SuggestedCategory.self,
                options: GenerationOptions(sampling: .greedy)
            )
            let result = response.content
            guard !result.name.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
            return CategorySuggestion(name: result.name, hint: result.hint, noteIndices: result.noteNumbers.map { $0 - 1 })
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
        case .guardrailViolation, .refusal:
            return ClassificationError.contentRejected
        default:
            return error
        }
    }
}
