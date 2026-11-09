import Foundation
import NaturalLanguage
import SortedNotesCore

/// Bewertet mit Apples Text-Embeddings (NaturalLanguage), wie gut eine Notiz
/// thematisch zu jeder Kategorie passt. Läuft auf jedem Gerät, auch ohne Apple Intelligence.
actor EmbeddingCategoryScorer: CategoryScorer {
    enum Kind: Sendable { case sentence, contextual }

    private let kind: Kind
    private var cache: [String: [Double]] = [:]
    private lazy var sentenceEmbedding = NLEmbedding.sentenceEmbedding(for: .german)
    private lazy var contextualEmbedding: NLContextualEmbedding? = {
        guard let embedding = NLContextualEmbedding(language: .german), embedding.hasAvailableAssets else { return nil }
        do {
            try embedding.load()
            return embedding
        } catch {
            return nil
        }
    }()

    init(kind: Kind = .contextual) {
        self.kind = kind
    }

    func scores(for note: String, among categories: [NoteCategory], examples: [SortingExample]) async -> [String: Double] {
        guard let rawNote = vector(for: note) else { return [:] }

        // Jede Kategorie wird durch mehrere kurze Texte beschrieben: Name, jeder Teil
        // des Hinweises und frühere Korrekturen des Nutzers. Es zählt der beste Treffer.
        var phrases: [(categoryID: String, vector: [Double])] = []
        for category in categories {
            for text in Self.phrases(of: category) {
                if let vector = vector(for: text) { phrases.append((category.id, vector)) }
            }
            for example in examples where example.categoryID == category.id {
                if let vector = vector(for: example.text) { phrases.append((category.id, vector)) }
            }
        }
        guard !phrases.isEmpty else { return [:] }

        // Zentrieren: Gemittelte Token-Vektoren ähneln sich alle stark. Zieht man den
        // gemeinsamen Mittelwert ab, treten die Unterschiede zwischen Themen hervor.
        let mean = Self.mean(phrases.map(\.vector))
        let noteVector = Self.subtract(mean, from: rawNote)

        var result: [String: Double] = [:]
        for phrase in phrases {
            let similarity = Self.cosine(noteVector, Self.subtract(mean, from: phrase.vector))
            result[phrase.categoryID] = max(result[phrase.categoryID] ?? -.infinity, similarity)
        }
        return result
    }

    nonisolated static func phrases(of category: NoteCategory) -> [String] {
        // „Nicht: …“ grenzt nur für das Sprachmodell ab und wäre für das Embedding irreführend.
        let positive = category.hint.components(separatedBy: "Nicht:")[0]
        let parts = positive
            .split(whereSeparator: { ",:;.".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        return [category.name, "\(category.name): \(positive)"] + parts
    }

    private nonisolated static func mean(_ vectors: [[Double]]) -> [Double] {
        guard let first = vectors.first else { return [] }
        var sum = [Double](repeating: 0, count: first.count)
        for vector in vectors {
            for index in sum.indices { sum[index] += vector[index] }
        }
        return sum.map { $0 / Double(vectors.count) }
    }

    private nonisolated static func subtract(_ mean: [Double], from vector: [Double]) -> [Double] {
        guard mean.count == vector.count else { return vector }
        return zip(vector, mean).map { $0 - $1 }
    }

    nonisolated static func description(of category: NoteCategory) -> String {
        "\(category.name): \(category.hint)"
    }

    private func vector(for text: String) -> [Double]? {
        if let cached = cache[text] { return cached }
        let computed: [Double]?
        switch kind {
        case .sentence:
            computed = sentenceEmbedding?.vector(for: text)
        case .contextual:
            computed = contextualVector(for: text)
        }
        if let computed { cache[text] = computed }
        return computed
    }

    /// Mittelwert der Token-Vektoren.
    private func contextualVector(for text: String) -> [Double]? {
        guard let embedding = contextualEmbedding,
              let result = try? embedding.embeddingResult(for: text, language: .german) else { return nil }
        var sum = [Double](repeating: 0, count: embedding.dimension)
        var count = 0
        result.enumerateTokenVectors(in: text.startIndex..<text.endIndex) { vector, _ in
            for index in sum.indices { sum[index] += vector[index] }
            count += 1
            return true
        }
        guard count > 0 else { return nil }
        return sum.map { $0 / Double(count) }
    }

    private nonisolated static func cosine(_ a: [Double], _ b: [Double]) -> Double {
        var dot = 0.0, normA = 0.0, normB = 0.0
        for index in a.indices {
            dot += a[index] * b[index]
            normA += a[index] * a[index]
            normB += b[index] * b[index]
        }
        guard normA > 0, normB > 0 else { return 0 }
        return dot / (normA.squareRoot() * normB.squareRoot())
    }
}
