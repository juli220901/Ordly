import SortedNotesCore
import SwiftUI

/// Feature I38: Funktionen-Tour. Stellt alle Funktionen Station für Station
/// mit einer kleinen Animation vor. Geöffnet aus den Einstellungen.
struct FeatureTourView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var selection: FeatureTour.Step
    /// Nach „Einschalten“ neu zeichnen, weil die Schalter in `UserDefaults` liegen.
    @State private var revision = 0

    private let steps = FeatureTour.Step.allCases

    init(start: FeatureTour.Step = .sorting) {
        _selection = State(initialValue: start)
    }

    private var index: Int { steps.firstIndex(of: selection) ?? 0 }

    var body: some View {
        NavigationStack {
            TabView(selection: $selection) {
                ForEach(steps) { step in
                    TourPage(step: step, revision: $revision)
                        .tag(step)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .safeAreaInset(edge: .bottom) { footer }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("\(index + 1) von \(steps.count)")
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schließen", systemImage: "xmark") { dismiss() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
        .sensoryFeedback(.selection, trigger: selection)
    }

    private var footer: some View {
        VStack(spacing: 16) {
            HStack(spacing: 6) {
                ForEach(steps) { step in
                    Capsule()
                        .fill(step == selection ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: step == selection ? 18 : 6, height: 6)
                }
            }
            .animation(.snappy, value: selection)
            .accessibilityHidden(true)

            Button {
                if index + 1 < steps.count {
                    withAnimation { selection = steps[index + 1] }
                } else {
                    dismiss()
                }
            } label: {
                Text(index + 1 < steps.count ? "Weiter" : "Fertig")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }
}

private struct TourPage: View {
    let step: FeatureTour.Step
    @Binding var revision: Int

    private var isEnabled: Bool {
        _ = revision
        return step.isEnabled { $0.isEnabled }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                TourIllustration(step: step)
                    .frame(height: 280)
                    .frame(maxWidth: 340)
                    .padding(.top, 8)
                    .accessibilityHidden(true)

                VStack(spacing: 12) {
                    Label(step.title, systemImage: step.symbol)
                        .font(.title2.bold())
                        .labelStyle(TourTitleLabelStyle())
                    Text(step.text)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Label(step.hint, systemImage: "hand.point.up.left")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12))

                if !isEnabled {
                    HStack {
                        Label("Ausgeschaltet", systemImage: "eye.slash")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Einschalten") {
                            for feature in step.features {
                                UserDefaults.standard.set(true, forKey: feature.settingsKey)
                            }
                            revision += 1
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
            }
            .padding(.horizontal, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

private struct TourTitleLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 8) {
            configuration.icon
                .font(.title3)
                .foregroundStyle(Color.accentColor)
            configuration.title
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Animationen

private struct TourIllustration: View {
    let step: FeatureTour.Step

    var body: some View {
        switch step {
        case .sorting: SortingScene()
        case .splitting: SplittingScene()
        case .other: OtherScene()
        case .editor: EditorScene()
        case .checklists: ChecklistScene()
        case .overview: OverviewScene()
        case .notes: NotesScene()
        case .tidyUp: TidyUpScene()
        case .remember: RememberScene()
        case .lock: LockScene()
        case .everywhere: EverywhereScene()
        }
    }
}

/// Zählt die Phasen einer Animation im Kreis. Mit „Bewegung reduzieren“ bleibt
/// sie auf `restingPhase` stehen.
private struct Looping<Content: View>: View {
    let phases: Int
    var restingPhase = 1
    var interval: Duration = .seconds(1.8)
    @ViewBuilder let content: (Int) -> Content

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = 0

    var body: some View {
        content(reduceMotion ? restingPhase : phase)
            .task {
                guard !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: interval)
                    let next = (phase + 1) % phases
                    withAnimation(next == 0 ? .easeInOut(duration: 0.4) : .spring(duration: 0.7)) {
                        phase = next
                    }
                }
            }
    }
}

private struct Stage<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 28)
                    .fill(Color.accentColor.opacity(0.07))
            )
            .clipShape(RoundedRectangle(cornerRadius: 28))
    }
}

private struct Chip: View {
    let name: String
    let symbol: String
    var isHighlighted = false

    var body: some View {
        Label(name, systemImage: symbol)
            .font(.footnote.weight(.medium))
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(
                isHighlighted ? Color.accentColor.opacity(0.25) : Color(.secondarySystemBackground),
                in: Capsule()
            )
            .scaleEffect(isHighlighted ? 1.1 : 1)
    }
}

private struct PaperCard: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.callout)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 18)
            .padding(.vertical, 20)
            .frame(maxWidth: 220)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.08), radius: 8, y: 3)
    }
}

private struct Row: View {
    let symbol: String
    let title: String
    var detail: String?
    var tint: Color = .accentColor

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
                .frame(width: 22)
            Text(title)
                .lineLimit(1)
            Spacer(minLength: 4)
            if let detail {
                Text(detail)
                    .foregroundStyle(.secondary)
            }
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .frame(height: 40)
        .background(Color(.systemBackground))
    }
}

private struct ListCard<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(spacing: 0) { content }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
            .padding(.horizontal, 20)
    }
}

private struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 32)
            .padding(.top, 4)
    }
}

/// Notiz fliegt in „Einkauf“, danach der Hinweis mit „Ändern“.
private struct SortingScene: View {
    var body: some View {
        Looping(phases: 4, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 34) {
                    PaperCard(text: "Milch und Eier kaufen")
                        .scaleEffect(phase >= 1 ? 0.3 : 1)
                        .offset(y: phase >= 1 ? 90 : 0)
                        .opacity(phase >= 1 ? 0 : 1)
                    HStack(spacing: 8) {
                        Chip(name: "Einkauf", symbol: "cart", isHighlighted: phase >= 1)
                        Chip(name: "Filme", symbol: "film")
                        Chip(name: "Ideen", symbol: "lightbulb")
                    }
                }
                .padding(.top, 30)
                .overlay(alignment: .top) {
                    if phase >= 2 {
                        HStack(spacing: 8) {
                            Image(systemName: "cart")
                            Text("Einsortiert in Einkauf")
                            Text("Ändern")
                                .foregroundStyle(Color.accentColor)
                                .fontWeight(.semibold)
                        }
                        .font(.footnote)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(.regularMaterial, in: Capsule())
                        .padding(.top, 14)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                }
            }
        }
    }
}

/// Eine Notiz mit zwei Themen teilt sich auf zwei Kategorien auf.
private struct SplittingScene: View {
    var body: some View {
        Looping(phases: 3, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 40) {
                    ZStack {
                        if phase == 0 {
                            PaperCard(text: "Milch kaufen und Dune schauen")
                                .transition(.opacity)
                        } else {
                            HStack(spacing: 12) {
                                PaperCard(text: "Milch kaufen")
                                    .offset(x: phase == 2 ? -30 : 0, y: phase == 2 ? 70 : 0)
                                    .scaleEffect(phase == 2 ? 0.3 : 1)
                                    .opacity(phase == 2 ? 0 : 1)
                                PaperCard(text: "Dune schauen")
                                    .offset(x: phase == 2 ? 30 : 0, y: phase == 2 ? 70 : 0)
                                    .scaleEffect(phase == 2 ? 0.3 : 1)
                                    .opacity(phase == 2 ? 0 : 1)
                            }
                            .padding(.horizontal, 16)
                            .transition(.scale(scale: 0.9).combined(with: .opacity))
                        }
                    }
                    .frame(height: 90)
                    HStack(spacing: 40) {
                        Chip(name: "Einkauf", symbol: "cart", isHighlighted: phase == 2)
                        Chip(name: "Filme", symbol: "film", isHighlighted: phase == 2)
                    }
                }
            }
        }
    }
}

/// Ähnliches in „Sonstiges“ führt zum Vorschlag einer neuen Kategorie.
private struct OtherScene: View {
    private let notes = ["Monstera gießen", "Basilikum umtopfen", "Kakteenerde kaufen"]

    var body: some View {
        Looping(phases: 3, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 12) {
                    if phase >= 1 {
                        HStack(spacing: 10) {
                            Image(systemName: "wand.and.stars")
                                .foregroundStyle(Color.accentColor)
                            Text("Neue Kategorie „Pflanzen“?")
                                .font(.subheadline.weight(.medium))
                            Spacer(minLength: 0)
                            Text("Anlegen")
                                .font(.footnote.weight(.semibold))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color.accentColor.opacity(phase == 2 ? 0.35 : 0.15), in: Capsule())
                        }
                        .padding(12)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 20)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    SectionTitle(text: phase == 2 ? "Pflanzen" : "Sonstiges")
                    ListCard {
                        ForEach(Array(notes.enumerated()), id: \.offset) { offset, note in
                            Row(
                                symbol: phase == 2 ? "leaf" : "tray",
                                title: note,
                                tint: phase == 2 ? .green : .secondary
                            )
                            if offset < notes.count - 1 { Divider().padding(.leading, 44) }
                        }
                    }
                }
            }
        }
    }
}

/// Favoritenleiste über der Tastatur und ein angehängtes Foto.
private struct EditorScene: View {
    var body: some View {
        Looping(phases: 3, restingPhase: 1) { phase in
            Stage {
                VStack(spacing: 0) {
                    HStack(alignment: .top, spacing: 12) {
                        Text("Weißwein für Samstag")
                            .font(.callout)
                        Spacer()
                        RoundedRectangle(cornerRadius: 8)
                            .fill(LinearGradient(colors: [.orange.opacity(0.7), .pink.opacity(0.6)],
                                                 startPoint: .topLeading, endPoint: .bottomTrailing))
                            .frame(width: 54, height: 54)
                            .overlay { Image(systemName: "photo").foregroundStyle(.white) }
                    }
                    .padding(16)
                    .frame(maxHeight: .infinity, alignment: .top)
                    .background(Color(.systemBackground))
                    .opacity(phase == 2 ? 0 : 1)
                    .scaleEffect(phase == 2 ? 0.4 : 1, anchor: .bottomLeading)

                    HStack(spacing: 8) {
                        Chip(name: "Weinliste", symbol: "wineglass", isHighlighted: phase >= 1)
                        Chip(name: "Einkauf", symbol: "cart")
                        Chip(name: "Filme", symbol: "film")
                    }
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(.bar)

                    KeyboardSketch()
                        .frame(height: 96)
                }
            }
        }
    }
}

private struct KeyboardSketch: View {
    var body: some View {
        VStack(spacing: 6) {
            ForEach([10, 9, 7], id: \.self) { count in
                HStack(spacing: 5) {
                    ForEach(0..<count, id: \.self) { _ in
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color(.systemBackground).opacity(0.9))
                            .frame(width: 22, height: 24)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemGray5))
    }
}

/// Einkaufsliste nach Abteilungen, Einträge werden nacheinander abgehakt.
private struct ChecklistScene: View {
    private let sections: [(title: String, items: [(name: String, detail: String?)])] = [
        ("Obst & Gemüse", [("Äpfel", nil), ("Bananen", nil)]),
        ("Kühlregal", [("Milch", "×2"), ("Butter", nil)]),
    ]

    var body: some View {
        Looping(phases: 5, restingPhase: 2, interval: .seconds(1.1)) { phase in
            Stage {
                VStack(spacing: 6) {
                    ForEach(Array(sections.enumerated()), id: \.offset) { sectionIndex, section in
                        SectionTitle(text: section.title)
                        ListCard {
                            ForEach(Array(section.items.enumerated()), id: \.offset) { itemIndex, item in
                                let isDone = sectionIndex * 2 + itemIndex < phase
                                HStack(spacing: 10) {
                                    Image(systemName: isDone ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(isDone ? Color.accentColor : .secondary)
                                        .contentTransition(.symbolEffect(.replace))
                                    Text(item.name)
                                        .strikethrough(isDone)
                                        .foregroundStyle(isDone ? .secondary : .primary)
                                    if let detail = item.detail {
                                        Text(detail)
                                            .font(.caption.weight(.semibold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.accentColor.opacity(0.15), in: Capsule())
                                    }
                                    Spacer()
                                    if sectionIndex == 1, itemIndex == 1 {
                                        Label("bis Fr.", systemImage: "clock")
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                    }
                                }
                                .font(.subheadline)
                                .padding(.horizontal, 12)
                                .frame(height: 38)
                                if itemIndex < section.items.count - 1 { Divider().padding(.leading, 44) }
                            }
                        }
                    }
                }
            }
        }
    }
}

/// Kategorie nach rechts wischen und oben anheften.
private struct OverviewScene: View {
    private let categories = [
        (id: "einkauf", name: "Einkauf", symbol: "cart", count: "8"),
        (id: "filme", name: "Filme", symbol: "film", count: "5"),
        (id: "rezepte", name: "Rezepte", symbol: "fork.knife", count: "12"),
        (id: "buecher", name: "Bücher", symbol: "book", count: "3"),
    ]

    var body: some View {
        Looping(phases: 3, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "magnifyingglass")
                        Text("Suchen")
                        Spacer()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(Color(.systemBackground).opacity(0.8), in: Capsule())
                    .padding(.horizontal, 20)
                    .padding(.bottom, 4)

                    SectionTitle(text: "Kategorien")
                    ListCard {
                        let ordered = phase == 2
                            ? categories.filter { $0.id == "rezepte" } + categories.filter { $0.id != "rezepte" }
                            : categories
                        ForEach(ordered, id: \.id) { category in
                            let isSwiped = phase == 1 && category.id == "rezepte"
                            let isPinned = phase == 2 && category.id == "rezepte"
                            Row(symbol: category.symbol, title: category.name, detail: category.count)
                                .overlay(alignment: .trailing) {
                                    if isPinned {
                                        Image(systemName: "pin.fill")
                                            .font(.caption)
                                            .foregroundStyle(.orange)
                                            .padding(.trailing, 40)
                                            .transition(.scale.combined(with: .opacity))
                                    }
                                }
                                .offset(x: isSwiped ? 76 : 0)
                                .background(alignment: .leading) {
                                    Image(systemName: "pin.fill")
                                        .foregroundStyle(.white)
                                        .frame(width: 76)
                                        .frame(maxHeight: .infinity)
                                        .background(.orange)
                                        .opacity(isSwiped ? 1 : 0)
                                }
                                .clipped()
                            if category.id != ordered.last?.id { Divider().padding(.leading, 44) }
                        }
                    }
                }
            }
        }
    }
}

/// Angeheftete Notiz rutscht nach oben, ähnliche Notizen werden erkannt.
private struct NotesScene: View {
    var body: some View {
        Looping(phases: 3, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 10) {
                    if phase == 2 {
                        HStack(spacing: 10) {
                            Image(systemName: "rectangle.on.rectangle")
                                .foregroundStyle(Color.accentColor)
                            Text("2 ähnliche Notizen")
                                .font(.subheadline.weight(.medium))
                            Spacer(minLength: 0)
                            Text("Zusammenführen")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Color.accentColor)
                        }
                        .padding(12)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
                        .padding(.horizontal, 20)
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    ListCard {
                        let pinned = phase >= 1
                        let rows: [(id: String, symbol: String, title: String, tint: Color)] = [
                            ("app", pinned ? "pin.fill" : "lightbulb", "App für Vereine", pinned ? .orange : .accentColor),
                            ("cafe", "lightbulb", "Café mit Werkstatt", .accentColor),
                            ("link", "link", "ordly.app/ideen", .blue),
                            ("cafe2", "lightbulb", "Werkstatt-Café eröffnen", .accentColor),
                        ]
                        let ordered = pinned ? rows : [rows[1], rows[2], rows[0], rows[3]]
                        ForEach(ordered, id: \.id) { row in
                            Row(symbol: row.symbol, title: row.title, tint: row.tint)
                                .overlay(alignment: .trailing) {
                                    if row.id == "link" {
                                        RoundedRectangle(cornerRadius: 6)
                                            .fill(LinearGradient(colors: [.blue.opacity(0.5), .teal.opacity(0.5)],
                                                                 startPoint: .top, endPoint: .bottom))
                                            .frame(width: 44, height: 30)
                                            .padding(.trailing, 12)
                                    }
                                }
                            if row.id != ordered.last?.id { Divider().padding(.leading, 44) }
                        }
                    }
                }
            }
        }
    }
}

/// Notiz nach links wischen und archivieren.
private struct TidyUpScene: View {
    var body: some View {
        Looping(phases: 3, restingPhase: 1) { phase in
            Stage {
                VStack(spacing: 6) {
                    SectionTitle(text: "To-dos")
                    ListCard {
                        if phase < 2 {
                            Row(symbol: "checkmark.circle.fill", title: "Steuererklärung abgeben", tint: .green)
                                .offset(x: phase == 1 ? -150 : 0)
                                .background(alignment: .trailing) {
                                    HStack(spacing: 0) {
                                        Image(systemName: "archivebox.fill")
                                            .frame(width: 75)
                                            .frame(maxHeight: .infinity)
                                            .background(.indigo)
                                        Image(systemName: "trash.fill")
                                            .frame(width: 75)
                                            .frame(maxHeight: .infinity)
                                            .background(.red)
                                    }
                                    .foregroundStyle(.white)
                                    .opacity(phase == 1 ? 1 : 0)
                                }
                                .clipped()
                                .transition(.move(edge: .leading).combined(with: .opacity))
                            Divider().padding(.leading, 44)
                        }
                        Row(symbol: "circle", title: "Fahrrad zur Inspektion", tint: .secondary)
                        Divider().padding(.leading, 44)
                        Row(symbol: "circle", title: "Pfand wegbringen", tint: .secondary)
                    }
                    SectionTitle(text: "Aufbewahrt")
                    ListCard {
                        Row(symbol: "archivebox", title: "Archiv", detail: phase == 2 ? "1" : "0", tint: .indigo)
                            .contentTransition(.numericText())
                        Divider().padding(.leading, 44)
                        Row(symbol: "trash", title: "Papierkorb", detail: "30 Tage", tint: .red)
                    }
                }
            }
        }
    }
}

/// Mitteilung zur Wiedervorlage und Termin in den Kalender.
private struct RememberScene: View {
    var body: some View {
        Looping(phases: 3, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 18) {
                    HStack(alignment: .top, spacing: 10) {
                        RoundedRectangle(cornerRadius: 7)
                            .fill(Color.accentColor)
                            .frame(width: 30, height: 30)
                            .overlay { Image(systemName: "note.text").foregroundStyle(.white).font(.footnote) }
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Ordly").font(.footnote.weight(.semibold))
                            Text("Oma anrufen").font(.footnote)
                        }
                        Spacer()
                        Text("jetzt").font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(12)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                    .padding(.horizontal, 20)
                    .offset(y: phase >= 1 ? 0 : -150)
                    .opacity(phase >= 1 ? 1 : 0)

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Zahnarzt Dienstag 14 Uhr")
                            .font(.callout)
                        HStack(spacing: 8) {
                            Image(systemName: phase == 2 ? "checkmark.circle.fill" : "calendar.badge.plus")
                                .contentTransition(.symbolEffect(.replace))
                            Text(phase == 2 ? "Im Kalender eingetragen" : "Di., 14:00 · In Kalender eintragen")
                        }
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(phase == 2 ? Color.green : Color.accentColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background((phase == 2 ? Color.green : Color.accentColor).opacity(0.12), in: Capsule())
                    }
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 14))
                    .shadow(color: .black.opacity(0.06), radius: 6, y: 2)
                    .padding(.horizontal, 20)
                }
            }
        }
    }
}

/// Face ID entsperrt das Tagebuch.
private struct LockScene: View {
    var body: some View {
        Looping(phases: 3, restingPhase: 2) { phase in
            Stage {
                VStack(spacing: 16) {
                    Image(systemName: phase == 0 ? "lock.fill" : phase == 1 ? "faceid" : "lock.open.fill")
                        .font(.system(size: 44))
                        .foregroundStyle(phase == 2 ? Color.green : Color.accentColor)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(height: 56)
                    ListCard {
                        Row(symbol: "book.closed", title: "Tagebuch", detail: "Heute")
                        Divider().padding(.leading, 44)
                        Group {
                            Row(symbol: "text.alignleft", title: "Heute war ein guter Tag, weil …", tint: .secondary)
                            Divider().padding(.leading, 44)
                            Row(symbol: "text.alignleft", title: "Gedanken zum Umzug", tint: .secondary)
                        }
                        .blur(radius: phase == 2 ? 0 : 6)
                    }
                }
            }
        }
    }
}

/// Widget auf dem Home-Bildschirm und Abgleich über iCloud.
private struct EverywhereScene: View {
    private let items = ["Äpfel", "Milch ×2", "Brot"]

    var body: some View {
        Looping(phases: 4, restingPhase: 3, interval: .seconds(1.1)) { phase in
            Stage {
                HStack(spacing: 22) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Einkauf", systemImage: "cart")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                        ForEach(Array(items.enumerated()), id: \.offset) { offset, item in
                            if offset < phase {
                                HStack(spacing: 6) {
                                    Image(systemName: "circle").font(.caption2)
                                    Text(item).font(.caption)
                                }
                                .transition(.move(edge: .leading).combined(with: .opacity))
                            }
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .frame(width: 130, height: 130, alignment: .topLeading)
                    .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 22))
                    .shadow(color: .black.opacity(0.08), radius: 8, y: 3)

                    VStack(spacing: 14) {
                        Image(systemName: "icloud")
                            .font(.system(size: 34))
                            .foregroundStyle(Color.accentColor)
                            .symbolEffect(.pulse, options: .repeating)
                        HStack(spacing: 12) {
                            Image(systemName: "iphone")
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Image(systemName: "ipad")
                        }
                        .font(.title2)
                        Label("Apple Notizen", systemImage: "square.and.arrow.down")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
