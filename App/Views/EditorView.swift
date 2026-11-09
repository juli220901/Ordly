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
                        .font(paperStyle == .lined ? .body.bold() : .title.bold())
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
            (textView as? LinedTextView)?.styleTitle()
            text.wrappedValue = textView.text
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            (textView as? LinedTextView)?.updateTypingFont()
        }
    }
}

/// Textfeld mit optionalen Linien wie auf einem Notizblock. Die Linien sind ein
/// Musterhintergrund und scrollen deshalb mit dem Text mit.
final class LinedTextView: UITextView {
    static let insets = UIEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)

    var showsLines = false {
        didSet {
            if showsLines != oldValue {
                updatePaper()
                styleTitle()
            }
        }
    }

    override var text: String! {
        didSet { styleTitle() }
    }

    private var bodyFont: UIFont { .preferredFont(forTextStyle: .body) }

    /// Wie in Apple Notizen ist die erste Zeile der Titel. Auf Linien nur fett,
    /// damit die Zeilen weiter auf den Linien liegen.
    private var titleFont: UIFont {
        let base = showsLines ? bodyFont : .preferredFont(forTextStyle: .title1)
        return base.fontDescriptor.withSymbolicTraits(.traitBold).map { UIFont(descriptor: $0, size: 0) } ?? base
    }

    /// Länge der ersten Zeile ohne Zeilenumbruch.
    private var titleLength: Int {
        let string = textStorage.string as NSString
        let newline = string.range(of: "\n")
        return newline.location == NSNotFound ? string.length : newline.location
    }

    /// Setzt die Schrift: erste Zeile als Titel, der Rest normal.
    func styleTitle() {
        // Nicht während einer Eingabe mit markiertem Text (z. B. Diktat), sonst bricht sie ab.
        guard markedTextRange == nil else { return }
        let length = textStorage.length
        let titleLength = titleLength
        textStorage.beginEditing()
        textStorage.addAttribute(.font, value: bodyFont, range: NSRange(location: 0, length: length))
        if titleLength > 0 {
            textStorage.addAttribute(.font, value: titleFont, range: NSRange(location: 0, length: titleLength))
        }
        textStorage.endEditing()
        updateTypingFont()
    }

    /// Neue Zeichen bekommen die Schrift der Zeile, in der der Cursor steht.
    func updateTypingFont() {
        typingAttributes[.font] = selectedRange.location <= titleLength ? titleFont : bodyFont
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
            view.styleTitle()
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
