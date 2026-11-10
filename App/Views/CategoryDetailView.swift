import SortedNotesCore
import SwiftData
import SwiftUI

/// Notizen einer Kategorie, als Ankreuzliste oder einzeln. Bei `categoryID == nil`
/// die noch unsortierten.
struct CategoryDetailView: View {
    let categoryID: String?
    @Environment(CategoryStore.self) private var store
    @Environment(SortingCoordinator.self) private var coordinator

    var body: some View {
        let category = categoryID.flatMap(store.configuration.category(withID:))

        Group {
            if let categoryID, coordinator.isLocked(categoryID) {
                LockedCategoryView(categoryID: categoryID)
            } else if let categoryID, store.configuration.options(for: categoryID).display == .checklist {
                ChecklistView(categoryID: categoryID, symbol: category?.symbol ?? "checklist")
            } else {
                NotesListView(categoryID: categoryID, symbol: category?.symbol ?? "tray")
            }
        }
        .navigationTitle(category?.name ?? (categoryID == nil ? "Noch nicht sortiert" : "Kategorie"))
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                if let categoryID, category != nil, !coordinator.isLocked(categoryID) {
                    NavigationLink {
                        CategoryOptionsView(categoryID: categoryID)
                    } label: {
                        Label("Kategorie-Einstellungen", systemImage: "slider.horizontal.3")
                    }
                }
            }
        }
    }
}

private struct NotesListView: View {
    let categoryID: String?
    let symbol: String
    @Environment(SortingCoordinator.self) private var coordinator
    @Environment(CategoryStore.self) private var store
    @AppStorage(AppFeature.pinning.settingsKey) private var allowsPinning = AppFeature.pinning.isEnabledByDefault
    @AppStorage(AppFeature.similarNotes.settingsKey) private var findsSimilar = AppFeature.similarNotes.isEnabledByDefault
    @AppStorage(SettingsKey.dismissedSimilarPairs) private var dismissedPairs = ""
    @AppStorage(AppFeature.archive.settingsKey) private var allowsArchive = AppFeature.archive.isEnabledByDefault
    @State private var calendarDraft: CalendarDraft?
    @State private var remindersExport: RemindersExport?
    /// Feature I33
    @AppStorage(AppFeature.resortOther.settingsKey) private var allowsResort = AppFeature.resortOther.isEnabledByDefault
    @State private var confirmsResort = false
    /// Feature I35
    @AppStorage(AppFeature.otherSuggestions.settingsKey)
    private var showsSuggestions = AppFeature.otherSuggestions.isEnabledByDefault
    @State private var openedNote: Note?
    @Query private var notes: [Note]

    init(categoryID: String?, symbol: String) {
        self.categoryID = categoryID
        self.symbol = symbol
        _notes = Query(
            filter: Note.visible(inCategory: categoryID),
            sort: \Note.createdAt,
            order: .reverse
        )
    }

    /// Abschnitte wie in Apple Notizen: „Angeheftet“ (I26), „Mit Frist“ nach Datum (I23),
    /// dann die übrigen nach Datum, die neuesten zuerst.
    private var sections: [NoteSection] {
        let configuration = store.configuration
        let pinned = allowsPinning ? notes.filter(\.isPinned) : []
        let rest = allowsPinning ? notes.filter { !$0.isPinned } : notes
        let withDeadline = rest.compactMap { note in note.deadline(using: configuration).map { (note, $0) } }
            .sorted { $0.1 < $1.1 }
            .map(\.0)
        let deadlineIDs = Set(withDeadline.map(\.persistentModelID))
        let others = rest.filter { !deadlineIDs.contains($0.persistentModelID) }

        var sections: [NoteSection] = []
        if !pinned.isEmpty {
            sections.append(NoteSection(id: "pinned", title: "Angeheftet", notes: pinned))
        }
        if !withDeadline.isEmpty {
            sections.append(NoteSection(id: "deadlines", title: "Mit Frist", notes: withDeadline))
        }
        return sections + NoteSection.byDate(others)
    }

    var body: some View {
        let sections = sections
        let ordered = sections.flatMap(\.notes)

        List {
            if findsSimilar, let pair = similarPair(in: ordered) {
                SimilarNotesBanner(first: pair.0, second: pair.1) {
                    withAnimation { coordinator.merge(pair.1, into: pair.0) }
                } onDismiss: {
                    withAnimation { dismiss(pair.0, pair.1) }
                }
            }

            ForEach(sections) { section in
                NoteSectionView(section: section, row: row)
            }
        }
        .noteListToolbar(count: notes.count)
        .toolbar {
            // Feature I33
            if allowsResort, categoryID == CategoryCatalog.otherID, notes.contains(where: { !$0.isManuallyAssigned }) {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Neu sortieren", systemImage: "arrow.triangle.2.circlepath") {
                        confirmsResort = true
                    }
                }
            }
        }
        .confirmationDialog("Sonstiges neu sortieren?", isPresented: $confirmsResort, titleVisibility: .visible) {
            Button("Neu sortieren") {
                coordinator.resortOther()
            }
        } message: {
            Text("Ordly sortiert die Notizen aus „Sonstiges“ noch einmal, z. B. nach neuen Kategorien. Notizen, die du selbst hierher verschoben hast, bleiben.")
        }
        .overlay {
            if notes.isEmpty {
                ContentUnavailableView(
                    "Noch keine Notizen",
                    systemImage: symbol,
                    description: Text("Neue Notizen landen hier automatisch.")
                )
            }
        }
        .calendarEventSheet($calendarDraft)
        .remindersExportSheet($remindersExport)
        // Feature I35: Zeilen mit Vorschlägen öffnen die Notiz selbst, damit die Knöpfe antippbar bleiben.
        .navigationDestination(item: $openedNote) { note in
            NoteDetailView(note: note)
        }
    }

    /// Feature I35: vorgeschlagene, aktive Kategorien für eine Notiz in „Sonstiges“.
    private func suggestedCategories(for note: Note) -> [NoteCategory] {
        guard showsSuggestions, categoryID == CategoryCatalog.otherID, !note.isManuallyAssigned else { return [] }
        let active = store.configuration.activeCategories
        return note.suggestionIDs.compactMap { id in
            id == CategoryCatalog.otherID ? nil : active.first { $0.id == id }
        }
    }

    @ViewBuilder
    private func rowContent(_ note: Note) -> some View {
        let suggestions = suggestedCategories(for: note)
        if suggestions.isEmpty {
            NavigationLink {
                NoteDetailView(note: note)
            } label: {
                NoteRow(note: note)
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    openedNote = note
                } label: {
                    HStack(spacing: 8) {
                        NoteRow(note: note)
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                SuggestionButtons(categories: suggestions) { category in
                    withAnimation { coordinator.move(note, to: category.id) }
                }
            }
        }
    }

    private func row(_ note: Note) -> some View {
        rowContent(note)
        .swipeActions(edge: .leading) {
            if allowsPinning {
                Button(note.isPinned ? "Lösen" : "Anheften", systemImage: note.isPinned ? "pin.slash" : "pin") {
                    withAnimation { coordinator.togglePin(note) }
                }
                .tint(.orange)
            }
        }
        .swipeActions(edge: .trailing) {
            Button("Löschen", systemImage: "trash", role: .destructive) {
                withAnimation { coordinator.delete(note) }
            }
            // Feature I11
            if allowsArchive {
                Button("Archivieren", systemImage: "archivebox") {
                    withAnimation { coordinator.archive(note) }
                }
                .tint(.indigo)
            }
        }
        .contextMenu {
            if allowsPinning {
                Button(note.isPinned ? "Lösen" : "Anheften", systemImage: note.isPinned ? "pin.slash" : "pin") {
                    coordinator.togglePin(note)
                }
            }
            ReminderMenu(note: note)
            CalendarMenuButton(note: note) { calendarDraft = $0 }
            RemindersMenuButton(note: note) { remindersExport = $0 }
            MoveMenu(note: note)
            if allowsArchive {
                Button("Archivieren", systemImage: "archivebox") {
                    coordinator.archive(note)
                }
            }
            Button("Löschen", systemImage: "trash", role: .destructive) {
                coordinator.delete(note)
            }
        }
    }

    // MARK: Feature I24

    private func pairKey(_ a: Note, _ b: Note) -> String {
        [a.createdAt, b.createdAt].map { String(Int($0.timeIntervalSince1970)) }.sorted().joined(separator: "+")
    }

    private func similarPair(in notes: [Note]) -> (Note, Note)? {
        // Reine Fotonotizen (Feature F8) haben keinen Text zum Vergleichen.
        let candidates = Array(notes.filter { !$0.text.isEmpty }.prefix(100))
        let dismissed = Set(dismissedPairs.split(separator: ",").map(String.init))
        for pair in SimilarNotes.pairs(in: candidates.map(\.text)) {
            let first = candidates[pair.first]
            let second = candidates[pair.second]
            if !dismissed.contains(pairKey(first, second)) {
                return (first, second)
            }
        }
        return nil
    }

    private func dismiss(_ a: Note, _ b: Note) {
        dismissedPairs = (dismissedPairs.isEmpty ? "" : dismissedPairs + ",") + pairKey(a, b)
    }
}

/// Feature I24: Hinweis auf zwei ähnliche Notizen.
private struct SimilarNotesBanner: View {
    let first: Note
    let second: Note
    let onMerge: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Label("Ähnliche Notizen", systemImage: "rectangle.on.rectangle")
                    .font(.subheadline.weight(.semibold))
                Group {
                    Text("„\(first.text)“")
                    Text("„\(second.text)“")
                }
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(2)
                HStack {
                    Button("Zusammenführen", action: onMerge)
                        .buttonStyle(.borderedProminent)
                    Button("Ignorieren", action: onDismiss)
                        .buttonStyle(.bordered)
                }
                .controlSize(.small)
            }
            .padding(.vertical, 4)
        } footer: {
            Text("Beim Zusammenführen wandert der Text der älteren Notiz in die neuere, die ältere kommt in den Papierkorb.")
        }
    }
}

/// Feature I35: Knöpfe mit möglichen Kategorien unter einer Notiz in „Sonstiges“.
private struct SuggestionButtons: View {
    let categories: [NoteCategory]
    let onSelect: (NoteCategory) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(categories) { category in
                    Button {
                        onSelect(category)
                    } label: {
                        Label(category.name, systemImage: category.symbol)
                            .lineLimit(1)
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                    .controlSize(.small)
                    .accessibilityLabel("Nach \(category.name) verschieben")
                }
            }
        }
        .scrollClipDisabled()
    }
}

/// Zeile wie in Apple Notizen: fetter Titel, darunter Datum und Vorschau,
/// darunter Kategorie und kleine Angaben, rechts das erste Foto.
struct NoteRow: View {
    let note: Note
    var showsCategory = false
    @Environment(CategoryStore.self) private var store
    @AppStorage(AppFeature.reminders.settingsKey) private var allowsReminders = AppFeature.reminders.isEnabledByDefault
    @AppStorage(AppFeature.linkPreviews.settingsKey) private var showsLinks = AppFeature.linkPreviews.isEnabledByDefault

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            details
            // Feature F8: erstes Foto als Vorschaubild.
            if let image = note.sortedImages.first {
                Spacer(minLength: 0)
                Thumbnail(key: String(describing: image.persistentModelID), side: 52) { image.data }
            }
        }
        .padding(.vertical, 2)
    }

    private var details: some View {
        let parts = NoteListLayout.titleAndPreview(of: note.displayText)
        let deadline = note.deadline(using: store.configuration)
        let remindAt = allowsReminders ? note.remindAt.flatMap { $0 > .now ? $0 : nil } : nil
        let link = showsLinks ? LinkDetection.links(in: note.text).first : nil
        let hasInfoLine = showsCategory || deadline != nil || remindAt != nil || link != nil || note.archivedAt != nil

        return VStack(alignment: .leading, spacing: 2) {
            Text(parts.title.isEmpty ? "Neue Notiz" : parts.title)
                .font(.headline)
                .lineLimit(1)
            HStack(spacing: 6) {
                NoteRowDate(date: note.createdAt)
                    .foregroundStyle(.primary)
                if !parts.preview.isEmpty {
                    Text(parts.preview)
                        .foregroundStyle(.secondary)
                }
            }
            .font(.subheadline)
            .lineLimit(1)

            if hasInfoLine {
                HStack(spacing: 8) {
                    if showsCategory {
                        let category = note.categoryID.flatMap(store.configuration.category(withID:))
                        CompactLabel(category?.name ?? "Noch nicht sortiert", systemImage: category?.symbol ?? "hourglass")
                    }
                    // Feature I23
                    if let deadline {
                        DeadlineBadge(deadline: deadline)
                    }
                    // Feature I22
                    if let remindAt {
                        CompactLabel(remindAt.formatted(.dateTime.weekday(.abbreviated).hour().minute()), systemImage: "bell")
                    }
                    // Feature I10: nur die Adresse, ohne etwas zu laden.
                    if let link {
                        CompactLabel(LinkDetection.displayHost(of: link), systemImage: "link")
                    }
                    // Feature I11: in der Suche erkennbar.
                    if note.archivedAt != nil {
                        CompactLabel("Archiv", systemImage: "archivebox")
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .padding(.top, 1)
            }
        }
    }
}

/// Menüeinträge zum Verschieben einer Notiz in eine andere Kategorie.
struct MoveMenu: View {
    let note: Note
    @Environment(CategoryStore.self) private var store
    @Environment(SortingCoordinator.self) private var coordinator

    var body: some View {
        Menu("Verschieben nach", systemImage: "folder") {
            ForEach(store.configuration.activeCategories) { category in
                Button(category.name, systemImage: category.symbol) {
                    coordinator.move(note, to: category.id)
                }
                .disabled(category.id == note.categoryID)
            }
        }
    }
}

struct NoteDetailView: View {
    @Bindable var note: Note
    @Environment(SortingCoordinator.self) private var coordinator
    @AppStorage(SettingsKey.paperStyle) private var paperStyle = PaperStyle.lined
    @AppStorage(AppFeature.pinning.settingsKey) private var allowsPinning = AppFeature.pinning.isEnabledByDefault
    @AppStorage(AppFeature.reminders.settingsKey) private var allowsReminders = AppFeature.reminders.isEnabledByDefault
    @State private var picksReminderDate = false
    @State private var reminderDate = Date.now.addingTimeInterval(3_600)
    @State private var reminderFailed = false
    @State private var calendarDraft: CalendarDraft?
    @State private var remindersExport: RemindersExport?
    @State private var imageSource: ImageSource?
    @AppStorage(AppFeature.calendarEvents.settingsKey)
    private var allowsCalendar = AppFeature.calendarEvents.isEnabledByDefault
    @AppStorage(AppFeature.images.settingsKey) private var allowsImages = AppFeature.images.isEnabledByDefault
    @AppStorage(AppFeature.archive.settingsKey) private var allowsArchive = AppFeature.archive.isEnabledByDefault
    @AppStorage(AppFeature.linkPreviews.settingsKey) private var showsLinks = AppFeature.linkPreviews.isEnabledByDefault

    /// Feature F7: Unter der Notiz steht ein Terminvorschlag.
    private var showsCalendarSuggestion: Bool {
        allowsCalendar && note.appointment() != nil
    }

    /// Unter dem Text steht etwas (Termin, Erinnerung, Original oder Link).
    private var hasExtras: Bool {
        note.originalText != nil || note.remindAt != nil || showsCalendarSuggestion
            || (showsLinks && !LinkDetection.links(in: note.text).isEmpty)
    }

    var body: some View {
        EditorView(text: $note.text, paperStyle: paperStyle, focusOnAppear: false)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    // Feature F8
                    let images = note.sortedImages
                    if !images.isEmpty {
                        ImageStrip(
                            items: images.map { image in
                                ImageStripItem(id: String(describing: image.persistentModelID)) { image.data }
                            },
                            onRemove: { id in
                                if let image = images.first(where: { String(describing: $0.persistentModelID) == id }) {
                                    coordinator.deleteImage(image)
                                }
                            }
                        )
                    }
                    extras
                }
                .background(.bar)
            }
            .navigationTitle(note.createdAt.formatted(date: .abbreviated, time: .shortened))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Mehr", systemImage: "ellipsis") {
                        if allowsPinning, note.archivedAt == nil {
                            Button(note.isPinned ? "Lösen" : "Anheften", systemImage: note.isPinned ? "pin.slash" : "pin") {
                                coordinator.togglePin(note)
                            }
                        }
                        // Feature F8
                        if allowsImages {
                            Menu("Foto hinzufügen", systemImage: "photo.badge.plus") {
                                AddImageMenuItems { imageSource = $0 } onPaste: {
                                    coordinator.addImages(PastedImages.data(), to: note)
                                }
                            }
                        }
                        ReminderMenu(note: note) {
                            picksReminderDate = true
                        } onFailure: {
                            reminderFailed = true
                        }
                        CalendarMenuButton(note: note) { calendarDraft = $0 }
                        RemindersMenuButton(note: note) { remindersExport = $0 }
                        MoveMenu(note: note)
                        if let original = note.originalText {
                            Button("Original wiederherstellen", systemImage: "arrow.uturn.backward") {
                                note.text = original
                                note.originalText = nil
                            }
                        }
                        // Feature I11
                        if note.archivedAt != nil {
                            Button("Zurückholen", systemImage: "arrow.uturn.backward") {
                                coordinator.unarchive(note)
                            }
                        } else if allowsArchive {
                            Button("Archivieren", systemImage: "archivebox") {
                                coordinator.archive(note)
                            }
                        }
                    }
                }
            }
            .imageInput($imageSource) { images in
                coordinator.addImages(images, to: note)
            }
            .remindersExportSheet($remindersExport)
            .sheet(isPresented: $picksReminderDate) {
                NavigationStack {
                    DatePicker("Erinnern am", selection: $reminderDate, in: Date.now...)
                        .datePickerStyle(.graphical)
                        .padding()
                        .navigationTitle("Erinnern am")
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar {
                            ToolbarItem(placement: .cancellationAction) {
                                Button("Abbrechen") { picksReminderDate = false }
                            }
                            ToolbarItem(placement: .confirmationAction) {
                                Button("Sichern") {
                                    picksReminderDate = false
                                    Task {
                                        let scheduled = await coordinator.setReminder(for: note, at: reminderDate)
                                        if !scheduled {
                                            reminderFailed = true
                                        }
                                    }
                                }
                            }
                        }
                }
                .presentationDetents([.medium, .large])
            }
            .calendarEventSheet($calendarDraft)
            .alert("Mitteilungen nicht erlaubt", isPresented: $reminderFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Erlaube Mitteilungen für Ordly in den iOS-Einstellungen, um Erinnerungen zu bekommen.")
            }
            .onChange(of: note.text) {
                note.updatedAt = .now
            }
    }

    /// Termin, Erinnerung, Link-Vorschau und Original unter dem Text.
    private var extras: some View {
        VStack(alignment: .leading, spacing: 8) {
            CalendarSuggestionBar(note: note) { calendarDraft = $0 }
                .font(.footnote)
            LinkPreviews(text: note.text)
            if allowsReminders, let remindAt = note.remindAt, remindAt > .now {
                Label("Erinnerung \(remindAt.formatted(date: .abbreviated, time: .shortened))", systemImage: "bell")
                    .font(.footnote)
            }
            if let original = note.originalText {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Original")
                        .font(.caption.weight(.semibold))
                    Text(original)
                        .font(.footnote)
                }
            }
        }
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.vertical, hasExtras ? 10 : 0)
    }
}
