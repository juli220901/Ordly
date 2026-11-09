import Foundation
import SortedNotesCore
import UIKit
import Vision

// Feature F8: Fotos verkleinern und mit Vision auswerten (Text und grobe
// Bildinhalte), damit das Sprachmodell auch Fotonotizen einsortieren kann.

enum ImageAnalyzer {
    /// Längste Kante gespeicherter Fotos in Pixeln.
    static let maximumDimension: CGFloat = 2_048

    /// Verkleinert ein Foto und speichert es als JPEG.
    static func jpegData(from image: UIImage) -> Data? {
        let size = image.size
        let scale = min(1, maximumDimension / max(size.width, size.height, 1))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: 0.8)
    }

    static func jpegData(from data: Data) -> Data? {
        UIImage(data: data).flatMap(jpegData(from:))
    }

    /// Liest Text und Bildinhalte, ohne den Main Thread zu blockieren.
    static func analyze(_ data: Data) async -> ImageAnalysis {
        await Task.detached(priority: .utility) {
            let text = VNRecognizeTextRequest()
            text.recognitionLevel = .accurate
            text.recognitionLanguages = ["de-DE", "en-US"]
            text.usesLanguageCorrection = true
            let classification = VNClassifyImageRequest()

            let handler = VNImageRequestHandler(data: data)
            try? handler.perform([text, classification])

            let lines = (text.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            let labels = (classification.results ?? [])
                .filter { $0.confidence >= 0.3 }
                .sorted { $0.confidence > $1.confidence }
                .prefix(ImageContext.maximumLabels)
                .map(\.identifier)
            return ImageAnalysis(recognizedText: lines.joined(separator: "\n"), labels: Array(labels))
        }.value
    }
}

extension NoteImage {
    var analysis: ImageAnalysis {
        ImageAnalysis(
            recognizedText: recognizedText ?? "",
            labels: (labels ?? "").split(separator: ",").map(String.init)
        )
    }
}
