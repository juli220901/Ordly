import SortedNotesCore
import SwiftUI

enum SettingsRoute: Hashable {
    case categories
    case favorites
    case categoryOptions(String)
    case processingLog
    /// Feature I31
    case importGuide
}

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SortingCoordinator.self) private var coordinator
    @Environment(CategoryStore.self) private var store
    @Environment(ProcessingLogStore.self) private var logStore
    @Environment(DraftImages.self) private var draftImages
    /// Feature I34
    @AppStorage(AppFeature.resetData.settingsKey) private var allowsReset = AppFeature.resetData.isEnabledByDefault
    @State private var confirmsReset = false
    @AppStorage(SettingsKey.paperStyle) private var paperStyle = PaperStyle.lined
    @AppStorage(AppFeature.processingLog.settingsKey)
    private var showsProcessingLog = AppFeature.processingLog.isEnabledByDefault
    @AppStorage(AppFeature.iCloudSync.settingsKey)
    private var syncsWithICloud = AppFeature.iCloudSync.isEnabledByDefault
    @AppStorage(AppFeature.importNotes.settingsKey)
    private var allowsImport = AppFeature.importNotes.isEnabledByDefault
    /// Feature I36
    @AppStorage(AppFeature.resortAll.settingsKey) private var allowsResortAll = AppFeature.resortAll.isEnabledByDefault
    @State private var resortCount: Int?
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
                    // Feature I36
                    if allowsResortAll {
                        Button("Alle Notizen neu sortieren", systemImage: "arrow.clockwise") {
                            resortCount = coordinator.resortableNotes().count
                        }
                        .disabled(coordinator.isSorting)
                    }
                } footer: {
                    Text("Auswahl, eigene Kategorien, Ankreuzlisten, Kürzen und die Favoriten für die Leiste über der Tastatur.")
                }
                .confirmationDialog(
                    "Alle Notizen neu sortieren?",
                    isPresented: Binding(get: { resortCount != nil }, set: { if !$0 { resortCount = nil } }),
                    titleVisibility: .visible
                ) {
                    if let count = resortCount, count > 0 {
                        Button(count == 1 ? "1 Notiz neu sortieren" : "\(count) Notizen neu sortieren") {
                            coordinator.resortAll()
                        }
                    }
                } message: {
                    if resortCount == 0 {
                        Text("Es gibt keine Notizen, die Ordly neu sortieren kann.")
                    } else {
                        Text("Ordly sortiert die Notizen mit deinen aktuellen Kategorien und dem, was es aus deinen Korrekturen gelernt hat. Unsichere landen in „Sonstiges“, mit Vorschlägen. Es bleiben: Notizen, die du selbst verschoben hast, Notizen mit abgehakten Einträgen und gesperrte Kategorien.")
                    }
                }

                // Feature I31
                if allowsImport {
                    Section {
                        NavigationLink(value: SettingsRoute.importGuide) {
                            Label("Apple Notizen importieren", systemImage: "square.and.arrow.down.on.square")
                        }
                    } footer: {
                        Text("Schritt für Schritt erklärt: deine bisherigen Notizen mit einem Kurzbefehl nach Ordly holen.")
                    }
                }

                // Alle Schalter aus `AppFeature`, nach Gruppen. Übersicht: docs/FEATURE-SCHALTER.md
                ForEach(AppFeature.Group.allCases, id: \.self) { group in
                    Section {
                        ForEach(AppFeature.allCases.filter { $0.group == group }) { feature in
                            FeatureToggle(feature: feature)
                            if feature == .calendarEvents {
                                CalendarModePicker()
                            }
                        }
                        if group == .development, showsProcessingLog {
                            NavigationLink(value: SettingsRoute.processingLog) {
                                Label("Protokoll ansehen", systemImage: "doc.text.magnifyingglass")
                            }
                        }
                        // Feature I34
                        if group == .development, allowsReset {
                            Button("Alle Daten löschen", systemImage: "trash", role: .destructive) {
                                confirmsReset = true
                            }
                        }
                    } header: {
                        Text(group == .sorting ? "Funktionen · \(group.title)" : group.title)
                    } footer: {
                        if group == .sorting {
                            Text("Schalte aus, was du nicht brauchst. Das Schreiben auf dem leeren Blatt bleibt immer gleich.")
                        } else if group == .general, let status = iCloudStatus {
                            Text(status)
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
                case .importGuide: ImportGuideView()
                }
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .confirmationDialog("Alle Daten löschen?", isPresented: $confirmsReset, titleVisibility: .visible) {
                Button("Alles löschen", role: .destructive) {
                    dismiss()
                    DataReset.run(coordinator: coordinator, categories: store, log: logStore, draftImages: draftImages)
                }
            } message: {
                Text(CloudSync.isActive
                    ? "Alle Notizen, Kategorien und Einstellungen werden gelöscht, auch in iCloud und auf deinen anderen Geräten. Ordly startet danach wie neu installiert. Deine Apple Notizen bleiben unberührt."
                    : "Alle Notizen, Kategorien und Einstellungen werden gelöscht. Ordly startet danach wie neu installiert. Deine Apple Notizen bleiben unberührt.")
            }
        }
    }
}

extension SettingsView {
    /// Feature I12: Hinweis, ob der Schalter schon wirkt.
    private var iCloudStatus: String? {
        switch (CloudSync.state, syncsWithICloud) {
        case (.active, true): "iCloud-Sync ist aktiv."
        case (.active, false): "iCloud-Sync endet beim nächsten Start der App."
        case (.failed, _): "iCloud ist gerade nicht erreichbar. Bist du in den iOS-Einstellungen bei iCloud angemeldet?"
        case (.off, true): "iCloud-Sync beginnt beim nächsten Start der App."
        case (.off, false): nil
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
