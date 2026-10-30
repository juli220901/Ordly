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
