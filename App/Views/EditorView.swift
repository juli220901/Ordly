import SortedNotesCore
import SwiftUI
import UIKit
import UIKit.UIGestureRecognizerSubclass

struct EditorView: View {
    @Binding var text: String
    let paperStyle: PaperStyle
    var focusOnAppear = true
    /// Jede Änderung öffnet die Tastatur.
    var focusRequest = 0
    /// Feature I39
    @AppStorage(AppFeature.textLists.settingsKey) private var listsEnabled = AppFeature.textLists.isEnabledByDefault

    var body: some View {
        PaperTextView(
            text: $text,
            showsLines: paperStyle == .lined,
            focusOnAppear: focusOnAppear,
            focusRequest: focusRequest,
            listsEnabled: listsEnabled
        )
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
    var listsEnabled = false

    func makeCoordinator() -> Coordinator {
        let coordinator = Coordinator(text: $text)
        coordinator.focusRequest = focusRequest
        return coordinator
    }

    func makeUIView(context: Context) -> LinedTextView {
        let view = LinedTextView()
        view.delegate = context.coordinator
        view.text = text
        view.listsEnabled = listsEnabled
        view.onListEdit = { [weak coordinator = context.coordinator, weak view] in
            guard let coordinator, let view else { return }
            coordinator.text.wrappedValue = view.text
        }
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
        view.listsEnabled = listsEnabled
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
            (textView as? LinedTextView)?.applyStyle()
            text.wrappedValue = textView.text
        }

        func textViewDidChangeSelection(_ textView: UITextView) {
            (textView as? LinedTextView)?.updateTypingAttributes()
        }
    }
}

/// Textfeld mit optionalen Linien wie auf einem Notizblock. Die Linien sind ein
/// Musterhintergrund und scrollen deshalb mit dem Text mit.
final class LinedTextView: UITextView {
    static let insets = UIEdgeInsets(top: 16, left: 20, bottom: 16, right: 20)
    /// Feature I39: Breite einer Einrückungsstufe.
    private static let indentWidth: CGFloat = 24

    var showsLines = false {
        didSet {
            if showsLines != oldValue {
                updatePaper()
                applyStyle()
            }
        }
    }

    /// Feature I39: Leiste über der Tastatur, Fortsetzen und Kürzel.
    var listsEnabled = false {
        didSet {
            guard listsEnabled != oldValue else { return }
            inputAccessoryView = listsEnabled ? makeListToolbar() : nil
            if isFirstResponder { reloadInputViews() }
        }
    }

    /// Nach einer Listen-Bearbeitung, die nicht über die Tastatur kam.
    var onListEdit: (() -> Void)?
    private(set) var isApplyingListEdit = false

    override var text: String! {
        didSet {
            // Neuer Text von außen (z. B. nach dem Einsortieren): alte Rückgängig-Schritte passen nicht mehr.
            if !isApplyingListEdit { undoManager?.removeAllActions() }
            applyStyle()
        }
    }

    /// Feature I39: Return setzt die Liste fort, Leerzeichen nach „-“ beginnt eine.
    /// Hier statt im Delegate, weil Bildschirm- und Hardware-Tastatur beide hier ankommen.
    override func insertText(_ text: String) {
        if listsEnabled, !isApplyingListEdit, markedTextRange == nil, selectedRange.length == 0 {
            if text == "\n", continueList(at: selectedRange.location) { return }
            if text == " ", applyShortcut(at: selectedRange.location) { return }
        }
        super.insertText(text)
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

    private var baseParagraphStyle: NSParagraphStyle {
        let style = NSMutableParagraphStyle()
        style.defaultTabInterval = Self.indentWidth
        style.tabStops = []
        return style
    }

    /// Setzt Schrift und Listen: erste Zeile als Titel, Listen mit hängendem Einzug,
    /// Checklisten-Kreise als Symbole, erledigte Einträge durchgestrichen.
    func applyStyle() {
        // Nicht während einer Eingabe mit markiertem Text (z. B. Diktat), sonst bricht sie ab.
        guard markedTextRange == nil else { return }
        let string = textStorage.string as NSString
        let full = NSRange(location: 0, length: string.length)
        let titleLength = titleLength
        let body = bodyFont
        var markers: [Checkbox] = []

        textStorage.beginEditing()
        textStorage.setAttributes(
            [.font: body, .foregroundColor: UIColor.label, .paragraphStyle: baseParagraphStyle],
            range: full
        )
        if titleLength > 0 {
            textStorage.addAttribute(.font, value: titleFont, range: NSRange(location: 0, length: titleLength))
        }

        // Feature I39
        string.enumerateSubstrings(in: full, options: [.byLines, .substringNotRequired]) { _, lineRange, enclosingRange, _ in
            let line = ListLine(string.substring(with: lineRange))
            guard let marker = line.marker else { return }
            let markerRange = NSRange(location: lineRange.location + line.indent, length: marker.text.utf16.count - 1)
            var markerWidth = (marker.text as NSString).size(withAttributes: [.font: body]).width

            if case .checkbox(let isDone) = marker {
                let glyphWidth = (ListMarker.unchecked as NSString).size(withAttributes: [.font: body]).width
                let kern = Checkbox.size(for: body) - glyphWidth
                markerWidth += kern
                self.textStorage.addAttributes([.foregroundColor: UIColor.clear, .kern: kern], range: markerRange)
                markers.append(Checkbox(location: markerRange.location, isDone: isDone))
                let contentRange = NSRange(
                    location: lineRange.location + line.prefixLength,
                    length: lineRange.length - line.prefixLength
                )
                if isDone, contentRange.length > 0 {
                    self.textStorage.addAttributes(
                        [.foregroundColor: UIColor.secondaryLabel, .strikethroughStyle: NSUnderlineStyle.single.rawValue],
                        range: contentRange
                    )
                }
            }

            let style = NSMutableParagraphStyle()
            style.setParagraphStyle(self.baseParagraphStyle)
            style.headIndent = CGFloat(line.indent) * Self.indentWidth + markerWidth
            self.textStorage.addAttribute(.paragraphStyle, value: style, range: enclosingRange)
        }
        textStorage.endEditing()

        checkboxes = markers
        needsCheckboxLayout = true
        setNeedsLayout()
        updateTypingAttributes()
    }

    /// Neue Zeichen bekommen die Schrift der Zeile, in der der Cursor steht.
    func updateTypingAttributes() {
        typingAttributes[.font] = selectedRange.location <= titleLength ? titleFont : bodyFont
        typingAttributes[.foregroundColor] = UIColor.label
        typingAttributes[.strikethroughStyle] = nil
        typingAttributes[.kern] = nil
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

        checkboxTap.hitTest = { [weak self] point in self?.checkbox(at: point) }
        checkboxTap.addTarget(self, action: #selector(toggleTappedCheckbox))
        checkboxTap.delegate = checkboxTapDelegate
        addGestureRecognizer(checkboxTap)

        registerForTraitChanges(
            [UITraitPreferredContentSizeCategory.self, UITraitUserInterfaceStyle.self]
        ) { (view: LinedTextView, _: UITraitCollection) in
            view.updatePaper()
            view.applyStyle()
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

    // MARK: - Feature I39: Checklisten-Kreise

    private struct Checkbox {
        let location: Int
        let isDone: Bool

        static func size(for font: UIFont) -> CGFloat { (font.pointSize * 1.3).rounded() }
    }

    private var checkboxes: [Checkbox] = []
    private var checkboxViews: [UIImageView] = []
    private var needsCheckboxLayout = false
    private var checkboxLayoutWidth: CGFloat = 0
    private let checkboxTap = CheckboxTapRecognizer()
    private let checkboxTapDelegate = CheckboxTapDelegate()

    override func layoutSubviews() {
        super.layoutSubviews()
        if needsCheckboxLayout || bounds.width != checkboxLayoutWidth {
            needsCheckboxLayout = false
            checkboxLayoutWidth = bounds.width
            layoutCheckboxes()
        }
    }

    /// Legt die Symbole über die (unsichtbaren) Zeichen `○` und `●`.
    private func layoutCheckboxes() {
        while checkboxViews.count < checkboxes.count {
            let view = UIImageView()
            view.contentMode = .center
            view.isUserInteractionEnabled = false
            addSubview(view)
            checkboxViews.append(view)
        }
        let size = Checkbox.size(for: bodyFont)
        let configuration = UIImage.SymbolConfiguration(pointSize: bodyFont.pointSize * 1.1, weight: .regular)
        for (index, view) in checkboxViews.enumerated() {
            guard index < checkboxes.count,
                  let start = position(from: beginningOfDocument, offset: checkboxes[index].location),
                  let end = position(from: start, offset: 1),
                  let range = textRange(from: start, to: end) else {
                view.isHidden = true
                continue
            }
            let rect = firstRect(for: range)
            guard !rect.isNull, !rect.isInfinite else {
                view.isHidden = true
                continue
            }
            let isDone = checkboxes[index].isDone
            view.image = UIImage(systemName: isDone ? "checkmark.circle.fill" : "circle", withConfiguration: configuration)
            view.tintColor = isDone ? tintColor : .systemGray2
            view.frame = CGRect(x: rect.minX, y: rect.midY - size / 2, width: size, height: size)
            view.isHidden = false
        }
    }

    /// Ort des Kreises, den der Finger trifft (großzügig, wie ein Knopf).
    private func checkbox(at point: CGPoint) -> Int? {
        for (index, view) in checkboxViews.enumerated() where index < checkboxes.count && !view.isHidden {
            if view.frame.insetBy(dx: -12, dy: -8).contains(point) {
                return checkboxes[index].location
            }
        }
        return nil
    }

    @objc private func toggleTappedCheckbox() {
        guard let location = checkboxTap.location else { return }
        let string = textStorage.string as NSString
        let lineRange = string.lineRange(for: NSRange(location: location, length: 0))
        let line = string.substring(with: lineRange).trimmingCharacters(in: .newlines)
        guard let toggled = NoteTextFormat.toggleCheckbox(line) else { return }
        let selection = selectedRange
        replaceText(in: NSRange(location: lineRange.location, length: (line as NSString).length), with: toggled)
        selectedRange = selection
        UISelectionFeedbackGenerator().selectionChanged()
    }

    // MARK: - Feature I39: Tippen in Listen

    /// Return in einer Listenzeile. `true`, wenn die Eingabe erledigt ist.
    func continueList(at location: Int) -> Bool {
        let (range, line) = line(containing: location)
        guard let edit = NoteTextFormat.newline(in: line, caret: location - range.location) else { return false }
        replaceText(
            in: NSRange(location: range.location + edit.range.lowerBound, length: edit.range.count),
            with: edit.replacement,
            caret: range.location + edit.caret
        )
        if case .number? = ListLine(line).marker {
            renumber(after: selectedRange.location)
        }
        return true
    }

    /// Leerzeichen nach `-`, `*` oder `[]` am Zeilenanfang. `true`, wenn erledigt.
    func applyShortcut(at location: Int) -> Bool {
        let (range, _) = line(containing: location)
        let before = (textStorage.string as NSString).substring(with: NSRange(location: range.location, length: location - range.location))
        guard let edit = NoteTextFormat.shortcut(beforeCaret: before) else { return false }
        replaceText(
            in: NSRange(location: range.location, length: (before as NSString).length),
            with: edit.replacement,
            caret: range.location + edit.caret
        )
        return true
    }

    func toggleList(_ kind: ListKind) {
        editSelectedLines { lines, previous in
            NoteTextFormat.toggle(kind, lines: lines, previousLine: previous)
        }
    }

    func indentLines(by step: Int) {
        editSelectedLines { lines, _ in NoteTextFormat.indent(lines: lines, by: step) }
    }

    /// Ersetzt die ausgewählten Zeilen. Bei einer Zeile bleibt der Cursor an seiner Stelle im Inhalt.
    private func editSelectedLines(_ transform: ([String], String?) -> [String]) {
        let string = textStorage.string as NSString
        var range = string.lineRange(for: selectedRange)
        if range.length > 0, string.substring(with: NSRange(location: NSMaxRange(range) - 1, length: 1)) == "\n" {
            range.length -= 1
        }
        let lines = string.substring(with: range).components(separatedBy: "\n")
        let previous: String? = range.location > 0
            ? line(containing: range.location - 1).text
            : nil
        let replacement = transform(lines, previous)
        guard replacement != lines else { return }
        let joined = replacement.joined(separator: "\n")

        if lines.count == 1, selectedRange.length == 0 {
            let offset = selectedRange.location - range.location
            let contentOffset = max(offset - ListLine(lines[0]).prefixLength, 0)
            let caret = range.location + ListLine(replacement[0]).prefixLength + contentOffset
            replaceText(in: range, with: joined, caret: min(caret, range.location + (joined as NSString).length))
        } else {
            replaceText(in: range, with: joined)
            selectedRange = NSRange(location: range.location, length: (joined as NSString).length)
        }
        if case .number? = ListLine(replacement.last ?? "").marker {
            renumber(after: range.location + (joined as NSString).length)
        }
    }

    /// Zählt die nummerierten Zeilen nach der Zeile mit `location` weiter.
    private func renumber(after location: Int) {
        let string = textStorage.string
        let ns = string as NSString
        let lines = string.components(separatedBy: "\n")
        let index = ns.substring(to: min(location, ns.length)).components(separatedBy: "\n").count - 1
        let renumbered = NoteTextFormat.renumber(lines: lines, after: index)
        guard renumbered != lines else { return }
        let start = lines.prefix(index + 1).reduce(0) { $0 + ($1 as NSString).length + 1 }
        guard start <= ns.length else { return }
        let tail = renumbered.dropFirst(index + 1).joined(separator: "\n")
        let selection = selectedRange
        replaceText(in: NSRange(location: start, length: ns.length - start), with: tail)
        selectedRange = selection
    }

    private func line(containing location: Int) -> (range: NSRange, text: String) {
        let string = textStorage.string as NSString
        var range = string.lineRange(for: NSRange(location: min(location, string.length), length: 0))
        if range.length > 0, string.substring(with: NSRange(location: NSMaxRange(range) - 1, length: 1)) == "\n" {
            range.length -= 1
        }
        return (range, string.substring(with: range))
    }

    /// Ersetzt Text über `UITextInput`, damit Rückgängig funktioniert.
    private func replaceText(in range: NSRange, with replacement: String, caret: Int? = nil) {
        guard let start = position(from: beginningOfDocument, offset: range.location),
              let end = position(from: start, offset: range.length),
              let textRange = textRange(from: start, to: end) else { return }
        isApplyingListEdit = true
        replace(textRange, withText: replacement)
        isApplyingListEdit = false
        if let caret {
            selectedRange = NSRange(location: caret, length: 0)
        }
        applyStyle()
        onListEdit?()
    }

    private func makeListToolbar() -> UIToolbar {
        let toolbar = UIToolbar(frame: CGRect(x: 0, y: 0, width: 320, height: 44))
        func item(_ title: String, _ symbol: String, _ action: @escaping () -> Void) -> UIBarButtonItem {
            let item = UIBarButtonItem(primaryAction: UIAction(title: title, image: UIImage(systemName: symbol)) { _ in action() })
            item.accessibilityLabel = title
            return item
        }
        let checklist = item(ListKind.checklist.title, ListKind.checklist.symbol) { [weak self] in self?.toggleList(.checklist) }
        let lists = UIBarButtonItem(
            title: "Liste",
            image: UIImage(systemName: "list.bullet"),
            menu: UIMenu(children: [ListKind.bullet, .dash, .numbered].map { kind in
                UIAction(title: kind.title, image: UIImage(systemName: kind.symbol)) { [weak self] _ in self?.toggleList(kind) }
            })
        )
        lists.accessibilityLabel = "Liste"
        let outdent = item("Ausrücken", "decrease.indent") { [weak self] in self?.indentLines(by: -1) }
        let indent = item("Einrücken", "increase.indent") { [weak self] in self?.indentLines(by: 1) }
        let done = item("Tastatur ausblenden", "keyboard.chevron.compact.down") { [weak self] in self?.resignFirstResponder() }
        toolbar.items = [checklist, lists, outdent, indent, .flexibleSpace(), done]
        toolbar.sizeToFit()
        return toolbar
    }
}

/// Feature I39: Tippen auf einen Checklisten-Kreis. Erkennt sofort beim Berühren,
/// ob ein Kreis getroffen ist, sonst scheitert es gleich und die Textauswahl
/// des Textfelds läuft normal weiter.
private final class CheckboxTapRecognizer: UIGestureRecognizer {
    var hitTest: (CGPoint) -> Int? = { _ in nil }
    private(set) var location: Int?
    private var start = CGPoint.zero

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        guard touches.count == 1, let touch = touches.first, let view,
              let hit = hitTest(touch.location(in: view)) else {
            state = .failed
            return
        }
        location = hit
        start = touch.location(in: view)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        guard let touch = touches.first, let view else { return }
        let point = touch.location(in: view)
        if hypot(point.x - start.x, point.y - start.y) > 10 {
            state = .failed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        state = location == nil ? .failed : .recognized
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent) {
        state = .failed
    }

    override func reset() {
        location = nil
    }
}

private final class CheckboxTapDelegate: NSObject, UIGestureRecognizerDelegate {
    /// Die Gesten des Textfelds warten, bis klar ist, dass kein Kreis getroffen wurde.
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldBeRequiredToFailBy otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
