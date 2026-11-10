import SortedNotesCore
import SwiftUI

// Notizlisten im Stil von Apple Notizen: Abschnitte nach Datum, unten die
// Anzahl und der Knopf für eine neue Notiz.

/// Ein Abschnitt einer Notizliste, z. B. „Angeheftet“ oder „Heute“.
struct NoteSection: Identifiable {
    let id: String
    let title: String
    let notes: [Note]

    /// Teilt Notizen nach `date` in Abschnitte wie „Heute“, „Gestern“, „Oktober“ oder „2025“.
    static func byDate(_ notes: [Note], date: (Note) -> Date = \.createdAt) -> [NoteSection] {
        NoteListLayout.grouped(notes, date: date).map { group in
            NoteSection(id: group.group.title, title: group.group.title, notes: group.elements)
        }
    }
}

/// `Section` mit großem Titel wie in Apple Notizen.
struct NoteSectionView<Row: View>: View {
    let section: NoteSection
    @ViewBuilder let row: (Note) -> Row

    var body: some View {
        Section {
            ForEach(section.notes) { note in
                row(note)
            }
        } header: {
            Text(section.title)
        }
        .headerProminence(.increased)
    }
}

extension EnvironmentValues {
    /// Springt zurück zum leeren Blatt und öffnet die Tastatur.
    @Entry var startNewNote: () -> Void = {}
}

extension View {
    /// Wie in Apple Notizen: großer Titel, in der Fußleiste in der Mitte `count` Notizen,
    /// rechts eine neue Notiz.
    func noteListToolbar(count: Int?) -> some View {
        let status = count.flatMap { $0 > 0 ? ($0 == 1 ? "1 Notiz" : "\($0) Notizen") : nil }
        return modifier(NoteListToolbar(status: status))
    }

    /// Wie `noteListToolbar(count:)`, mit eigenem Text in der Mitte, z. B. „12 offen“.
    func noteListToolbar(status: String?) -> some View {
        modifier(NoteListToolbar(status: status))
    }
}

private struct NoteListToolbar: ViewModifier {
    let status: String?
    @Environment(\.startNewNote) private var startNewNote
    /// Feature I30
    @AppStorage(AppFeature.newNoteButton.settingsKey)
    private var showsNewNoteButton = AppFeature.newNoteButton.isEnabledByDefault

    func body(content: Content) -> some View {
        content
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
            if let status {
                ToolbarItem(placement: .status) {
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
                .sharedBackgroundVisibility(.hidden)
            }
            if showsNewNoteButton {
                ToolbarSpacer(placement: .bottomBar)
                ToolbarItem(placement: .bottomBar) {
                    Button("Neue Notiz", systemImage: "square.and.pencil", action: startNewNote)
                }
            }
        }
    }
}

/// Datum einer Zeile wie in Apple Notizen: heute die Uhrzeit, gestern „Gestern“,
/// in der letzten Woche der Wochentag, sonst das kurze Datum.
struct NoteRowDate: View {
    let date: Date

    var body: some View {
        switch NoteListLayout.rowDate(for: date) {
        case .time: Text(date, format: .dateTime.hour().minute())
        case .yesterday: Text("Gestern")
        case .weekday: Text(date, format: .dateTime.weekday(.wide))
        case .date: Text(date, format: .dateTime.day(.twoDigits).month(.twoDigits).year(.twoDigits))
        }
    }
}
