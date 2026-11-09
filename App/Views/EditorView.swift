import SwiftUI
import UIKit

struct EditorView: View {
    @Binding var text: String
    let paperStyle: PaperStyle
    var focusOnAppear = true
    /// Jede Änderung öffnet die Tastatur.
    var focusRequest = 0

    var body: some View {
        PaperTextView(text: $text, showsLines: paperStyle == .lined, focusOnAppear: focusOnAppear, focusRequest: focusRequest)
            .overlay(alignment: .topLeading) {
                if text.isEmpty {
                    Text("Schreib einfach los …")
                        .foregroundStyle(.tertiary)
                        .padding(.top, LinedTextView.insets.top)
                        .padding(.leading, LinedTextView.insets.left)
                        .allowsHitTesting(false)
                }
            }
            .background(Color(.systemBackground))
    }
}

/// `UITextView` statt `TextEditor`, damit die Linien exakt zur Schrift passen.
struct PaperTextView: UIViewRepresentable {
    @Binding var text: String
    var showsLines: Bool
    var focusOnAppear: Bool
    var focusRequest = 0

    func makeCoordinator() -> Coordinator {
        let coordinator = Coordinator(text: $text)
        coordinator.focusRequest = focusRequest
        return coordinator
    }

    func makeUIView(context: Context) -> LinedTextView {
        let view = LinedTextView()
        view.delegate = context.coordinator
        view.text = text
        if focusOnAppear {
            DispatchQueue.main.async { view.becomeFirstResponder() }
        }
        return view
    }

    func updateUIView(_ view: LinedTextView, context: Context) {
        context.coordinator.text = $text
        if view.text != text {
            view.text = text
        }
        view.showsLines = showsLines
        if context.coordinator.focusRequest != focusRequest {
            context.coordinator.focusRequest = focusRequest
            DispatchQueue.main.async { view.becomeFirstResponder() }
        }
    }

    final class Coordinator: NSObject, UITextViewDelegate {
        var text: Binding<String>
        var focusRequest = 0

        init(text: Binding<String>) {
            self.text = text
        }

        func textViewDidChange(_ textView: UITextView) {
            text.wrappedValue = textView.text
        }
    }
}

/// Textfeld mit optionalen Linien wie auf einem Notizblock. Die Linien sind ein
/// Musterhintergrund und scrollen deshalb mit dem Text mit.
final class LinedTextView: UITextView {
    static let insets = UIEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)

    var showsLines = false {
        didSet {
            if showsLines != oldValue { updatePaper() }
        }
    }

    init() {
        super.init(frame: .zero, textContainer: nil)
        font = .preferredFont(forTextStyle: .body)
        adjustsFontForContentSizeCategory = true
        textContainerInset = Self.insets
        textContainer.lineFragmentPadding = 0
        alwaysBounceVertical = true
        keyboardDismissMode = .interactive
        backgroundColor = .clear

        registerForTraitChanges(
            [UITraitPreferredContentSizeCategory.self, UITraitUserInterfaceStyle.self]
        ) { (view: LinedTextView, _: UITraitCollection) in
            view.updatePaper()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) wird nicht unterstützt")
    }

    private func updatePaper() {
        guard showsLines, let font else {
            backgroundColor = .clear
            return
        }

        // Eine Musterkachel ist eine Zeile hoch, die Linie liegt knapp unter der Grundlinie.
        let lineHeight = font.lineHeight
        let lineY = (textContainerInset.top + font.ascender + 3).truncatingRemainder(dividingBy: lineHeight)
        let lineColor = UIColor.separator.resolvedColor(with: traitCollection)
        let hairline = 1 / max(traitCollection.displayScale, 1)

        let image = UIGraphicsImageRenderer(size: CGSize(width: 8, height: lineHeight)).image { context in
            lineColor.setFill()
            context.fill(CGRect(x: 0, y: lineY, width: 8, height: hairline))
        }
        backgroundColor = UIColor(patternImage: image)
    }
}
