import SortedNotesCore
import SwiftUI
import UIKit

/// Startbildschirm: das leere Blatt. Von hier geht es zu Kategorien und Einstellungen.
struct MainView: View {
    @Environment(SortingCoordinator.self) private var coordinator
    @Environment(DraftImages.self) private var draftImages
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage(SettingsKey.draft) private var draft = ""
    @AppStorage(SettingsKey.paperStyle) private var paperStyle = PaperStyle.lined
    @AppStorage(AppFeature.sortButton.settingsKey)
    private var showsSortButton = AppFeature.sortButton.isEnabledByDefault
    @AppStorage(AppFeature.sortingFeedback.settingsKey)
    private var showsSortingFeedback = AppFeature.sortingFeedback.isEnabledByDefault
    @AppStorage(AppFeature.favoritesBar.settingsKey)
    private var showsFavoritesBar = AppFeature.favoritesBar.isEnabledByDefault
    @AppStorage(AppFeature.quickChange.settingsKey)
    private var allowsQuickChange = AppFeature.quickChange.isEnabledByDefault
    @AppStorage(AppFeature.images.settingsKey) private var allowsImages = AppFeature.images.isEnabledByDefault
    /// Feature F8: Mediathek oder Kamera ist offen.
    @State private var imageSource: ImageSource?
    /// Feature I6: Zähler, um die Tastatur nach dem Widget „Neue Notiz“ zu öffnen.
    @State private var focusRequest = 0
    @State private var path = DemoScene.current?.initialPath ?? []
    @State private var showsSettings = DemoScene.current?.showsSettings ?? false
    @State private var toast: SortingCoordinator.SortResult?
    /// Feature F7: Terminvorschlag im Hinweis und der geöffnete Kalender-Dialog.
    @State private var toastAppointment: CalendarDraft?
    @State private var calendarDraft: CalendarDraft?
    /// Feature F7: Dialog, der sich öffnet, sobald die App wieder vorne ist.
    @State private var pendingCalendarDraft: CalendarDraft?
    @AppStorage(CalendarEntryMode.settingsKey) private var calendarMode = CalendarEntryMode.defaultMode

    private var draftIsEmpty: Bool {
        draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && draftImages.isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            EditorView(
                text: $draft,
                paperStyle: paperStyle,
                focusOnAppear: !(DemoScene.current?.showsSettings ?? false),
                focusRequest: focusRequest
            )
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    VStack(spacing: 0) {
                        // Feature F8: Fotos am Entwurf
                        if !draftImages.isEmpty {
                            ImageStrip(
                                items: draftImages.items.map { item in
                                    ImageStripItem(id: item.id) { try? Data(contentsOf: item.url) }
                                },
                                onRemove: { id in
                                    if let item = draftImages.items.first(where: { $0.id == id }) {
                                        draftImages.remove(item)
                                    }
                                }
                            )
                        }
                        // Fortschritt vieler Notizen, z. B. nach einem Import (Feature I31).
                        if let progress = coordinator.progress {
                            SortProgressBar(progress: progress)
                                .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        if showsFavoritesBar {
                            FavoritesBar(isEnabled: !draftIsEmpty) { category in
                                commitDraft(to: category.id)
                            }
                        }
                    }
                    .animation(.default, value: coordinator.progress == nil)
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        NavigationLink(value: Route.categories) {
                            Label("Kategorien", systemImage: "square.grid.2x2")
                        }
                    }
                    ToolbarItem(placement: .principal) {
                        // Kurzform, wenn neben den Knöpfen wenig Platz ist („Mo., 9. Nov.“).
                        // `fixedSize`, sonst kürzt die Toolbar die lange Form, statt die kurze zu nehmen.
                        ViewThatFits {
                            Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide)).fixedSize()
                            Text(Date.now, format: .dateTime.weekday(.abbreviated).day().month(.abbreviated)).fixedSize()
                            Text(Date.now, format: .dateTime.day().month(.abbreviated))
                        }
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
                        if allowsImages {
                            Menu("Foto hinzufügen", systemImage: "photo.badge.plus") {
                                AddImageMenuItems { imageSource = $0 } onPaste: {
                                    PastedImages.data().forEach(draftImages.add)
                                }
                            }
                        }
                        if showsSortButton {
                            Button("Einsortieren", systemImage: "tray.and.arrow.down") {
                                commitDraft()
                                coordinator.sortPending()
                            }
                            .disabled(draftIsEmpty)
                        }

                        Button("Einstellungen", systemImage: "gearshape") {
                            showsSettings = true
                        }
                    }
                }
                .navigationBarTitleDisplayMode(.inline)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .categories: CategoriesView()
                    case .category(let id): CategoryDetailView(categoryID: id)
                    case .trash: TrashView()
                    case .archive: ArchiveView()
                    case .allNotes: AllNotesView()
                    case .reminder(let id): ReminderNoteView(reminderID: id)
                    }
                }
        }
        // Feature I30: Knopf „Neue Notiz“ unten in den Listen.
        .environment(\.startNewNote) {
            path = []
            focusRequest += 1
        }
        .overlay(alignment: .top) {
            // Nur auf dem leeren Blatt, damit der Hinweis keine Listen verdeckt.
            if showsSortingFeedback, path.isEmpty, !showsSettings {
                SortingToast(
                    isSorting: coordinator.isSorting,
                    progress: coordinator.progress,
                    result: toast,
                    onChange: allowsQuickChange ? { result, categoryID in
                        coordinator.changeCategory(of: result, to: categoryID)
                    } : nil,
                    onChooseAlternative: { result, category in
                        coordinator.changeCategory(of: result, to: category.id)
                    },
                    appointment: toastAppointment,
                    onAddToCalendar: { draft in
                        withAnimation { toast = nil }
                        calendarDraft = draft
                    }
                )
                .padding(.top, 56)
            }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsView()
        }
        .imageInput($imageSource) { images in
            images.forEach(draftImages.add)
        }
        .calendarEventSheet($calendarDraft)
        .onChange(of: showsSettings, initial: true) { _, isShown in
            // Die Tastatur des Editors würde sonst die Einstellungen verdecken.
            if isShown {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
            } else {
                // Feature I6: Schalter könnten sich geändert haben.
                coordinator.updateWidgets()
                presentPendingCalendarDraft()
            }
        }
        .onOpenURL { url in
            // Feature I6: Links aus den Widgets
            guard let link = DeepLink(url: url) else { return }
            showsSettings = false
            switch link {
            case .newNote:
                path = []
                focusRequest += 1
            case .category(let id):
                path = [.categories, .category(id)]
            }
        }
        .task {
            coordinator.purgeTrash()
            coordinator.sortPending()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                commitDraft()
                coordinator.sortPendingInBackground()
                coordinator.updateWidgets()
                // Beim nächsten Öffnen wieder direkt auf dem leeren Blatt starten.
                path = []
                showsSettings = false
                coordinator.lockAll()
            case .active:
                coordinator.sortPending()
                presentPendingCalendarDraft()
            default:
                break
            }
        }
        .onChange(of: coordinator.lastResult) { _, result in
            guard let result else { return }
            // Feature F7: schon automatisch eingetragen, sonst Vorschlag oder gleich der Dialog.
            let appointment = result.addedAppointment == nil ? coordinator.calendarDraft(for: result) : nil
            let opensDialog = calendarMode == .openDialog && appointment != nil
            withAnimation {
                toast = result
                toastAppointment = opensDialog ? nil : appointment
            }
            if opensDialog, let appointment {
                presentCalendar(appointment)
            }
            Task {
                // Mit „Ändern“, Rückfrage oder Terminvorschlag länger sichtbar, damit man es antippen kann.
                let seconds: Double = toastAppointment != nil ? 8 : result.alternative != nil ? 6
                    : result.addedAppointment != nil || allowsQuickChange ? 5 : 2.5
                try? await Task.sleep(for: .seconds(seconds))
                if toast == result {
                    withAnimation { toast = nil }
                }
            }
        }
        .onChange(of: coordinator.reminderToOpen) { _, id in
            // Feature I22: Notiz aus einer Mitteilung öffnen.
            guard let id else { return }
            showsSettings = false
            path = [.reminder(id)]
            coordinator.reminderToOpen = nil
        }
    }

    /// Feature F7: öffnet Apples Dialog, wenn die App vorne ist und nichts anderes offen ist.
    private func presentCalendar(_ draft: CalendarDraft) {
        if scenePhase == .active, !showsSettings, calendarDraft == nil {
            calendarDraft = draft
        } else {
            pendingCalendarDraft = draft
        }
    }

    private func presentPendingCalendarDraft() {
        guard let draft = pendingCalendarDraft, draft.note.calendarEventAddedAt == nil, draft.note.deletedAt == nil else {
            pendingCalendarDraft = nil
            return
        }
        pendingCalendarDraft = nil
        presentCalendar(draft)
    }

    /// Speichert den Entwurf als Notiz, mit `categoryID` direkt in dieser Kategorie.
    private func commitDraft(to categoryID: String? = nil) {
        if coordinator.addNote(draft, images: draftImages.data(), categoryID: categoryID) {
            draft = ""
            draftImages.removeAll()
        }
        if categoryID != nil {
            coordinator.sortPending()
        }
    }
}

/// Leiste über der Tastatur: Notiz mit einem Tipp in eine Lieblingskategorie legen.
private struct FavoritesBar: View {
    @Environment(CategoryStore.self) private var store
    let isEnabled: Bool
    let onSelect: (NoteCategory) -> Void

    var body: some View {
        let favorites = store.configuration.favorites
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                if favorites.isEmpty {
                    Text("Favoriten legst du unter Einstellungen → Favoritenleiste fest.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
                ForEach(favorites) { category in
                    Button {
                        onSelect(category)
                    } label: {
                        Label(category.name, systemImage: category.symbol)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.accentColor.opacity(0.14), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
        .background(.bar)
    }
}

/// Schmale Leiste über der Tastatur: „Einsortieren“, Balken, „37 von 204“.
private struct SortProgressBar: View {
    let progress: SortingCoordinator.Progress

    var body: some View {
        HStack(spacing: 12) {
            Text(progress.phase == .sorting ? "Einsortieren" : "Aufbereiten")
                .fontWeight(.medium)
                .layoutPriority(1)
            ProgressView(value: progress.fraction)
                .animation(.default, value: progress.done)
            Text("\(progress.done) von \(progress.total)")
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .contentTransition(.numericText())
                .layoutPriority(1)
        }
        .font(.footnote)
        .lineLimit(1)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.bar)
    }
}

/// Text „37 von 204“ und Balken.
struct SortProgressView: View {
    let progress: SortingCoordinator.Progress

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(progress.phase == .sorting ? "Notizen werden einsortiert" : "Notizen werden aufbereitet")
                Spacer(minLength: 16)
                Text("\(progress.done) von \(progress.total)")
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            ProgressView(value: progress.fraction)
                .animation(.default, value: progress.done)
        }
    }
}

/// Kurze Rückmeldung, während und nachdem eine Notiz einsortiert wurde. Mit
/// `onChange` gibt es „Ändern“, um direkt eine andere Kategorie zu wählen (Feature I17),
/// mit `appointment` den Vorschlag, den Termin in den Kalender einzutragen (Feature F7).
private struct SortingToast: View {
    let isSorting: Bool
    /// Bei mehreren Notizen, z. B. nach einem Import: Balken statt einzelner Rückmeldungen.
    let progress: SortingCoordinator.Progress?
    let result: SortingCoordinator.SortResult?
    let onChange: ((SortingCoordinator.SortResult, String) -> Void)?
    /// Feature F5: Rückfrage „Oder …?“, wenn sich das Modell nicht sicher war.
    let onChooseAlternative: (SortingCoordinator.SortResult, NoteCategory) -> Void
    let appointment: CalendarDraft?
    let onAddToCalendar: (CalendarDraft) -> Void
    @Environment(CategoryStore.self) private var store
    @Environment(\.openURL) private var openURL

    /// Der Terminvorschlag gehört zum gerade angezeigten Ergebnis.
    private var visibleAppointment: CalendarDraft? {
        result == nil ? nil : appointment
    }

    var body: some View {
        // Bei vielen Notizen zeigt die Leiste unten den Fortschritt.
        if progress == nil {
            resultToast
        }
    }

    private var resultToast: some View {
        VStack(alignment: .leading, spacing: 8) {
            status
            if let result, let alternative = result.alternative {
                Button {
                    onChooseAlternative(result, alternative)
                } label: {
                    Label("Oder \(alternative.name)?", systemImage: alternative.symbol)
                }
                .fontWeight(.semibold)
            }
            if let visibleAppointment {
                Button {
                    onAddToCalendar(visibleAppointment)
                } label: {
                    Label(
                        "\(visibleAppointment.appointment.dateText) in den Kalender",
                        systemImage: "calendar.badge.plus"
                    )
                }
                .fontWeight(.semibold)
            }
            // Feature F7, „Automatisch eintragen“: Antippen öffnet den Kalender an dem Tag.
            if let added = result?.addedAppointment {
                Button {
                    if let url = CalendarWriter.showURL(for: added) {
                        openURL(url)
                    }
                } label: {
                    Label("Im Kalender: \(added.dateText)", systemImage: "calendar.badge.checkmark")
                }
                .fontWeight(.semibold)
            }
        }
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .opacity(result == nil && !isSorting ? 0 : 1)
        .transition(.move(edge: .top).combined(with: .opacity))
        .allowsHitTesting(result != nil && (onChange != nil || visibleAppointment != nil
            || result?.alternative != nil || result?.addedAppointment != nil))
    }

    private var status: some View {
        HStack(spacing: 12) {
            if let result, let first = result.categories.first {
                if result.categories.count == 1 {
                    Label("Einsortiert in \(first.name)", systemImage: first.symbol)
                    if let onChange {
                        Menu("Ändern") {
                            ForEach(store.configuration.activeCategories) { category in
                                Button(category.name, systemImage: category.symbol) {
                                    onChange(result, category.id)
                                }
                                .disabled(category.id == first.id)
                            }
                        }
                        .fontWeight(.semibold)
                    }
                } else {
                    Label(
                        "Aufgeteilt: \(result.categories.map(\.name).joined(separator: ", "))",
                        systemImage: "scissors"
                    )
                }
            } else if isSorting {
                ProgressView()
                Text("Wird einsortiert …")
            }
        }
    }
}
