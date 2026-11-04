import SortedNotesCore
import SwiftUI

enum SettingsRoute: Hashable {
    case categories
    case favorites
    case categoryOptions(String)
    case processingLog
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SortingCoordinator.self) private var coordinator
    @Environment(CategoryStore.self) private var store
    @AppStorage(SettingsKey.paperStyle) private var paperStyle = PaperStyle.lined
    @AppStorage(AppFeature.processingLog.settingsKey)
    private var showsProcessingLog = AppFeature.processingLog.isEnabledByDefault
    @State private var path: [SettingsRoute] = DemoScene.current?.settingsPath ?? []

    var body: some View {
        NavigationStack(path: $path) {
            Form {
                Section("Papier") {
                    Picker("Papier", selection: $paperStyle) {
                        ForEach(PaperStyle.allCases) { style in
                            Text(style.title).tag(style)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section {
                    NavigationLink(value: SettingsRoute.categories) {
                        LabeledContent("Kategorien", value: "\(store.configuration.activeCategories.count)")
                    }
                    NavigationLink(value: SettingsRoute.favorites) {
                        LabeledContent("Favoritenleiste", value: "\(store.configuration.favorites.count)")
                    }
                } footer: {
                    Text("Auswahl, eigene Kategorien, Ankreuzlisten, Kürzen und die Favoriten für die Leiste über der Tastatur.")
                }

                // Alle Schalter aus `AppFeature`, nach Gruppen. Übersicht: docs/FEATURE-SCHALTER.md
                ForEach(AppFeature.Group.allCases, id: \.self) { group in
                    Section {
                        ForEach(AppFeature.allCases.filter { $0.group == group }) { feature in
                            FeatureToggle(feature: feature)
                        }
                        if group == .development, showsProcessingLog {
                            NavigationLink(value: SettingsRoute.processingLog) {
                                Label("Protokoll ansehen", systemImage: "doc.text.magnifyingglass")
                            }
                        }
                    } header: {
                        Text(group == .sorting ? "Funktionen · \(group.title)" : group.title)
                    } footer: {
                        if group == .sorting {
                            Text("Schalte aus, was du nicht brauchst. Das Schreiben auf dem leeren Blatt bleibt immer gleich.")
                        }
                    }
                }

                Section("Apple Intelligence") {
                    Label(
                        coordinator.unavailableMessage ?? "Bereit. Notizen werden lokal auf deinem iPhone sortiert.",
                        systemImage: coordinator.unavailableMessage == nil ? "checkmark.circle" : "exclamationmark.triangle"
                    )
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .navigationDestination(for: SettingsRoute.self) { route in
                switch route {
                case .categories: CategoriesSettingsView()
                case .favorites: FavoritesSettingsView()
                case .categoryOptions(let id): CategoryOptionsView(categoryID: id)
                case .processingLog: ProcessingLogView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
        }
    }
}

private struct FeatureToggle: View {
    let feature: AppFeature
    @AppStorage private var isOn: Bool

    init(feature: AppFeature) {
        self.feature = feature
        _isOn = AppStorage(wrappedValue: feature.isEnabledByDefault, feature.settingsKey)
    }

    var body: some View {
        Toggle(isOn: $isOn) {
            Label {
                Text(feature.title)
                Text(feature.summary)
            } icon: {
                Image(systemName: feature.symbol)
            }
        }
    }
}
