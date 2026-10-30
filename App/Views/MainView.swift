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
    @State private var path = DemoScene.current?.initialPath ?? []
    @State private var showsSettings = DemoScene.current == .settings
    @State private var toast: SortingCoordinator.SortResult?

    var body: some View {
        NavigationStack(path: $path) {
            EditorView(text: $draft, paperStyle: paperStyle, focusOnAppear: DemoScene.current != .settings)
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
                            .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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
                    }
                }
        }
        .overlay(alignment: .bottom) {
            if showsSortingFeedback {
                SortingToast(isSorting: coordinator.isSorting, result: toast)
                    .padding(.bottom, 12)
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
                try? await Task.sleep(for: .seconds(2.5))
                if toast == result {
                    withAnimation { toast = nil }
                }
            }
        }
    }

    private func commitDraft() {
        if coordinator.addNote(draft) {
            draft = ""
        }
    }
}

/// Kurze Rückmeldung, während und nachdem eine Notiz einsortiert wurde.
private struct SortingToast: View {
    let isSorting: Bool
    let result: SortingCoordinator.SortResult?

    var body: some View {
        Group {
            if let result {
                Label("Einsortiert in \(result.category.name)", systemImage: result.category.symbol)
            } else if isSorting {
                HStack(spacing: 8) {
                    ProgressView()
                    Text("Wird einsortiert …")
                }
            }
        }
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.regularMaterial, in: Capsule())
        .opacity(result == nil && !isSorting ? 0 : 1)
        .transition(.move(edge: .bottom).combined(with: .opacity))
    }
}
