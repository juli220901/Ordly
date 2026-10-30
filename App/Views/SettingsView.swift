import SortedNotesCore
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SortingCoordinator.self) private var coordinator
    @AppStorage(SettingsKey.paperStyle) private var paperStyle = PaperStyle.lined
    @AppStorage(SettingsKey.selectedCategories) private var selection = CategorySelection.default

    var body: some View {
        NavigationStack {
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
                    NavigationLink {
                        ScrollView {
                            CategoryGrid(selection: $selection)
                                .padding()
                        }
                        .navigationTitle("Kategorien")
                    } label: {
                        LabeledContent("Kategorien", value: "\(selection.categories.count)")
                    }
                } footer: {
                    Text("Neue Notizen werden nur in die ausgewählten Kategorien einsortiert.")
                }

                Section {
                    ForEach(AppFeature.allCases) { feature in
                        FeatureToggle(feature: feature)
                    }
                } header: {
                    Text("Funktionen")
                } footer: {
                    Text("Schalte aus, was du nicht brauchst. Das Schreiben und automatische Sortieren bleibt immer gleich.")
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
