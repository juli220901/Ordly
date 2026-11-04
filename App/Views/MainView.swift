import SortedNotesCore
import SwiftUI
import UIKit

/// Startbildschirm: das leere Blatt. Von hier geht es zu Kategorien und Einstellungen.
struct MainView: View {
    @Environment(SortingCoordinator.self) private var coordinator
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
    @State private var path = DemoScene.current?.initialPath ?? []
    @State private var showsSettings = DemoScene.current?.showsSettings ?? false
    @State private var toast: SortingCoordinator.SortResult?

    private var draftIsEmpty: Bool {
        draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack(path: $path) {
            EditorView(text: $draft, paperStyle: paperStyle, focusOnAppear: !(DemoScene.current?.showsSettings ?? false))
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    if showsFavoritesBar {
                        FavoritesBar(isEnabled: !draftIsEmpty) { category in
                            commitDraft(to: category.id)
                        }
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        NavigationLink(value: Route.categories) {
                            Label("Kategorien", systemImage: "square.grid.2x2")
                        }
                    }
                    ToolbarItem(placement: .principal) {
                        Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    ToolbarItemGroup(placement: .topBarTrailing) {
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
                    case .reminder(let id): ReminderNoteView(reminderID: id)
                    }
                }
        }
        .overlay(alignment: .top) {
            // Nur auf dem leeren Blatt, damit der Hinweis keine Listen verdeckt.
            if showsSortingFeedback, path.isEmpty, !showsSettings {
                SortingToast(
                    isSorting: coordinator.isSorting,
                    result: toast,
                    onChange: allowsQuickChange ? { result, categoryID in
                        coordinator.changeCategory(of: result, to: categoryID)
                    } : nil
                )
                .padding(.top, 56)
            }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsView()
        }
        .onChange(of: showsSettings, initial: true) { _, isShown in
            // Die Tastatur des Editors würde sonst die Einstellungen verdecken.
            if isShown {
                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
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
                // Beim nächsten Öffnen wieder direkt auf dem leeren Blatt starten.
                path = []
                showsSettings = false
                coordinator.lockAll()
            case .active:
                coordinator.sortPending()
            default:
                break
            }
        }
        .onChange(of: coordinator.lastResult) { _, result in
            guard let result else { return }
            withAnimation { toast = result }
            Task {
                // Mit „Ändern“ etwas länger sichtbar, damit man es antippen kann.
                try? await Task.sleep(for: .seconds(allowsQuickChange ? 5 : 2.5))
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

    /// Speichert den Entwurf als Notiz, mit `categoryID` direkt in dieser Kategorie.
    private func commitDraft(to categoryID: String? = nil) {
        if coordinator.addNote(draft, categoryID: categoryID) {
            draft = ""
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

/// Kurze Rückmeldung, während und nachdem eine Notiz einsortiert wurde. Mit
/// `onChange` gibt es „Ändern“, um direkt eine andere Kategorie zu wählen (Feature I17).
private struct SortingToast: View {
    let isSorting: Bool
    let result: SortingCoordinator.SortResult?
    let onChange: ((SortingCoordinator.SortResult, String) -> Void)?
    @Environment(CategoryStore.self) private var store

    var body: some View {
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
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: Capsule())
        .opacity(result == nil && !isSorting ? 0 : 1)
        .transition(.move(edge: .top).combined(with: .opacity))
        .allowsHitTesting(result != nil && onChange != nil)
    }
}
