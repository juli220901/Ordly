import SortedNotesCore
import SwiftData
import SwiftUI

/// Einstellungen → Kategorien: aktive Kategorien, Auswahl und eigene Kategorien.
struct CategoriesSettingsView: View {
    @Environment(CategoryStore.self) private var store
    @State private var showsNewCategory = false

    var body: some View {
        List {
            Section {
                ForEach(store.configuration.activeCategories) { category in
                    NavigationLink {
                        CategoryOptionsView(categoryID: category.id)
                    } label: {
                        Label {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(category.name)
                                let detail = summary(for: category.id)
                                if !detail.isEmpty {
                                    Text(detail)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        } icon: {
                            Image(systemName: category.symbol)
                        }
                    }
                }
            } header: {
                Text("Aktive Kategorien")
            } footer: {
                Text("Tippe auf eine Kategorie, um Darstellung, Textbearbeitung und Favoriten einzustellen.")
            }

            Section {
                NavigationLink {
                    CategorySelectionView()
                } label: {
                    Label("Kategorien auswählen", systemImage: "checklist")
                }
                Button {
                    showsNewCategory = true
                } label: {
                    Label("Eigene Kategorie erstellen", systemImage: "plus")
                }
            }
        }
        .navigationTitle("Kategorien")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showsNewCategory) {
            CustomCategoryForm(category: nil)
        }
    }

    private func summary(for id: String) -> String {
        let options = store.configuration.options(for: id)
        var parts: [String] = []
        if options.display == .checklist { parts.append("Ankreuzliste") }
        switch options.textProcessing {
        case .original: break
        case .polished: parts.append("ausformuliert (\(options.polishStyle.title))")
        case .shortened: parts.append("gekürzt")
        }
        if options.corrects, options.textProcessing != .polished { parts.append("korrigiert") }
        if AppFeature.aisleGrouping.isEnabled, options.display == .checklist, options.groupsByAisle { parts.append("Abteilungen") }
        if AppFeature.deadlines.isEnabled, options.detectsDeadlines { parts.append("Fristen") }
        if AppFeature.categoryLock.isEnabled, options.isLocked { parts.append("gesperrt") }
        if store.configuration.isFavorite(id) { parts.append("Favorit") }
        if store.configuration.isCustom(id) { parts.append("eigene") }
        return parts.joined(separator: " · ")
    }
}

/// Raster zum An- und Abwählen der Kategorien.
struct CategorySelectionView: View {
    var body: some View {
        ScrollView {
            CategoryGrid()
                .padding()
        }
        .navigationTitle("Kategorien auswählen")
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// Einstellungen einer einzelnen Kategorie.
struct CategoryOptionsView: View {
    let categoryID: String
    @Environment(CategoryStore.self) private var store
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var editsCategory = false
    @State private var confirmsDeletion = false
    @AppStorage(AppFeature.aisleGrouping.settingsKey) private var allowsAisles = AppFeature.aisleGrouping.isEnabledByDefault
    @AppStorage(AppFeature.deadlines.settingsKey) private var allowsDeadlines = AppFeature.deadlines.isEnabledByDefault
    @AppStorage(AppFeature.categoryLock.settingsKey) private var allowsLock = AppFeature.categoryLock.isEnabledByDefault

    var body: some View {
        if let category = store.configuration.category(withID: categoryID) {
            form(for: category)
        } else {
            ContentUnavailableView("Kategorie gelöscht", systemImage: "trash")
        }
    }

    private func form(for category: NoteCategory) -> some View {
        let options = store.configuration.options(for: categoryID)
        let isCustom = store.configuration.isCustom(categoryID)

        return Form {
            Section {
                Picker("Darstellung", selection: optionBinding(\.display)) {
                    ForEach(CategoryOptions.Display.allCases, id: \.self) { display in
                        Text(display.title).tag(display)
                    }
                }
            } footer: {
                Text(options.display.summary)
            }

            Section {
                Picker("Text", selection: optionBinding(\.textProcessing)) {
                    ForEach(CategoryOptions.TextProcessing.allCases, id: \.self) { processing in
                        Text(processing.title).tag(processing)
                    }
                }
            } footer: {
                Text(options.textProcessing.summary + " Gilt für neue Notizen.")
            }

            if options.textProcessing == .polished {
                Section {
                    Picker("Stil", selection: optionBinding(\.polishStyle)) {
                        ForEach(PolishStyle.allCases, id: \.self) { style in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(style.title)
                                Text(style.summary)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .tag(style)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                } header: {
                    Text("Stil beim Ausformulieren")
                }
            }

            Section {
                Toggle("Rechtschreibung korrigieren", isOn: optionBinding(\.corrects))
                    .disabled(options.textProcessing == .polished)
            } footer: {
                Text(options.textProcessing == .polished
                     ? "Beim Ausformulieren wird immer korrigiert."
                     : "Korrigiert Rechtschreibung, Grammatik und Zeichensetzung, ohne Wörter oder Stil zu ändern. Das Original bleibt gespeichert.")
            }

            if allowsAisles, options.display == .checklist {
                Section {
                    Toggle("Nach Abteilungen gruppieren", isOn: optionBinding(\.groupsByAisle))
                } footer: {
                    Text("Apple Intelligence ordnet jeden Eintrag einer Abteilung im Supermarkt zu, z. B. Obst & Gemüse oder Kühlregal. Gilt für neue Notizen.")
                }
            }

            if allowsDeadlines {
                Section {
                    Toggle("Fristen erkennen", isOn: optionBinding(\.detectsDeadlines))
                } footer: {
                    Text("Angaben wie „bis Freitag“, „morgen“ oder „12.11.“ werden erkannt. Notizen mit Frist stehen oben, Überfälliges ist rot markiert.")
                }
            }

            if allowsLock {
                Section {
                    Toggle("Mit Face ID sperren", isOn: optionBinding(\.isLocked))
                } footer: {
                    Text("Die Kategorie lässt sich nur nach Face ID oder Code öffnen und taucht nicht in der Suche auf.")
                }
            }

            Section {
                Toggle("In der Favoritenleiste", isOn: favoriteBinding)
            } footer: {
                Text("Reihenfolge und alle Favoriten auf einen Blick: Einstellungen → Favoritenleiste.")
            }

            if isCustom {
                Section {
                    Button("Bearbeiten", systemImage: "pencil") {
                        editsCategory = true
                    }
                    Button("Kategorie löschen", systemImage: "trash", role: .destructive) {
                        confirmsDeletion = true
                    }
                } footer: {
                    Text("Beim Löschen wandern die Notizen dieser Kategorie nach „Sonstiges“.")
                }
            }
        }
        .navigationTitle(category.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $editsCategory) {
            CustomCategoryForm(category: category)
        }
        .confirmationDialog("„\(category.name)“ löschen?", isPresented: $confirmsDeletion, titleVisibility: .visible) {
            Button("Kategorie löschen", role: .destructive) {
                deleteCategory()
            }
        } message: {
            Text("Die Notizen bleiben erhalten und wandern nach „Sonstiges“.")
        }
    }

    private func optionBinding<Value>(_ keyPath: WritableKeyPath<CategoryOptions, Value>) -> Binding<Value> {
        Binding(
            get: { store.configuration.options(for: categoryID)[keyPath: keyPath] },
            set: { newValue in
                var options = store.configuration.options(for: categoryID)
                options[keyPath: keyPath] = newValue
                store.configuration.setOptions(options, for: categoryID)
            }
        )
    }

    private var favoriteBinding: Binding<Bool> {
        Binding(
            get: { store.configuration.isFavorite(categoryID) },
            set: { store.configuration.setFavorite($0, for: categoryID) }
        )
    }

    private func deleteCategory() {
        let id: String? = categoryID
        let descriptor = FetchDescriptor<Note>(predicate: #Predicate { $0.categoryID == id })
        for note in (try? context.fetch(descriptor)) ?? [] {
            note.categoryID = CategoryCatalog.otherID
            note.needsProcessing = true
        }
        try? context.save()
        store.configuration.removeCustomCategory(withID: categoryID)
        dismiss()
    }
}

/// Formular zum Anlegen oder Bearbeiten einer eigenen Kategorie.
struct CustomCategoryForm: View {
    /// `nil`: neue Kategorie anlegen.
    let category: NoteCategory?
    @Environment(CategoryStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var hint: String
    @State private var symbol: String

    private static let symbols = [
        "folder", "star", "heart", "bookmark", "tag", "flag", "bell", "lightbulb",
        "sparkles", "cart", "bag", "gift", "wineglass", "cup.and.saucer", "fork.knife", "birthday.cake",
        "leaf", "pawprint", "car", "bicycle", "airplane", "house", "briefcase", "graduationcap",
        "book", "film", "music.note", "gamecontroller", "camera", "paintbrush", "hammer", "wrench.and.screwdriver",
        "dumbbell", "figure.walk", "stethoscope", "pills", "eurosign", "person", "person.3", "globe",
    ]

    init(category: NoteCategory?) {
        self.category = category
        _name = State(initialValue: category?.name ?? "")
        _hint = State(initialValue: category?.hint ?? "")
        _symbol = State(initialValue: category?.symbol ?? "folder")
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Name") {
                    TextField("z. B. Weinliste", text: $name)
                }

                Section {
                    TextField("Was gehört in diese Kategorie?", text: $hint, axis: .vertical)
                        .lineLimit(2...4)
                } header: {
                    Text("Beschreibung")
                } footer: {
                    Text("Hilft Apple Intelligence beim Einsortieren, z. B. „Weine, die ich probieren oder kaufen möchte“.")
                }

                Section("Symbol") {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 44), spacing: 8)], spacing: 8) {
                        ForEach(Self.symbols, id: \.self) { candidate in
                            Button {
                                symbol = candidate
                            } label: {
                                Image(systemName: candidate)
                                    .font(.title3)
                                    .frame(width: 44, height: 44)
                                    .background(
                                        symbol == candidate ? Color.accentColor.opacity(0.2) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 10)
                                    )
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(candidate)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle(category == nil ? "Neue Kategorie" : "Kategorie bearbeiten")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Abbrechen") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Sichern") { save() }
                        .disabled(trimmedName.isEmpty)
                }
            }
        }
    }

    private func save() {
        let trimmedHint = hint.trimmingCharacters(in: .whitespacesAndNewlines)
        if let category {
            store.configuration.updateCustomCategory(NoteCategory(
                id: category.id,
                name: trimmedName,
                symbol: symbol,
                hint: trimmedHint.isEmpty ? trimmedName : trimmedHint
            ))
        } else {
            store.configuration.addCustomCategory(name: trimmedName, symbol: symbol, hint: trimmedHint)
        }
        dismiss()
    }
}

/// Favoriten für die Leiste über der Tastatur auswählen und sortieren.
struct FavoritesSettingsView: View {
    @Environment(CategoryStore.self) private var store
    @AppStorage(AppFeature.favoritesBar.settingsKey)
    private var showsFavoritesBar = AppFeature.favoritesBar.isEnabledByDefault

    var body: some View {
        let favorites = store.configuration.favorites
        let others = store.configuration.activeCategories.filter { !store.configuration.isFavorite($0.id) }

        List {
            Section {
                Toggle("Favoritenleiste anzeigen", isOn: $showsFavoritesBar)
            }

            Section {
                ForEach(favorites) { category in
                    Label(category.name, systemImage: category.symbol)
                }
                .onMove { source, destination in
                    var ids = favorites.map(\.id)
                    ids.move(fromOffsets: source, toOffset: destination)
                    store.configuration.reorderFavorites(ids)
                }
                .onDelete { offsets in
                    for index in offsets {
                        store.configuration.setFavorite(false, for: favorites[index].id)
                    }
                }
            } header: {
                Text("In der Leiste")
            } footer: {
                Text(favorites.isEmpty
                     ? "Noch keine Favoriten. Füge unten Kategorien hinzu."
                     : "Zum Sortieren „Bearbeiten“ tippen und an den Griffen ziehen. Zum Entfernen nach links wischen.")
            }

            if !others.isEmpty {
                Section("Hinzufügen") {
                    ForEach(others) { category in
                        Button {
                            withAnimation {
                                store.configuration.setFavorite(true, for: category.id)
                            }
                        } label: {
                            HStack {
                                Label(category.name, systemImage: category.symbol)
                                Spacer()
                                Image(systemName: "plus.circle.fill")
                                    .foregroundStyle(Color.accentColor)
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .navigationTitle("Favoritenleiste")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            EditButton()
        }
    }
}
