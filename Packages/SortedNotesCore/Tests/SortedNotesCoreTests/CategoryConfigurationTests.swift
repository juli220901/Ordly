import Foundation
import Testing
@testable import SortedNotesCore

struct CategoryConfigurationTests {
    @Test func otherIsAlwaysActiveAndLast() {
        let configuration = CategoryConfiguration(selectedIDs: ["filme", "einkauf"])
        #expect(configuration.activeCategories.map(\.id) == ["einkauf", "filme", "sonstiges"])
        #expect(configuration.isSelected("sonstiges"))
    }

    @Test func toggleSelection() {
        var configuration = CategoryConfiguration(selectedIDs: ["todo"])
        configuration.toggleSelection(of: "einkauf")
        configuration.toggleSelection(of: "todo")
        configuration.toggleSelection(of: "sonstiges")
        configuration.toggleSelection(of: "gibtsnicht")
        #expect(configuration.selectedIDs == ["einkauf"])
    }

    @Test func customCategoryGetsReadableUniqueID() {
        var configuration = CategoryConfiguration()
        let first = configuration.addCustomCategory(name: " Ideen für Urlaub! ", symbol: "star", hint: "")
        let second = configuration.addCustomCategory(name: "Ideen für Urlaub", symbol: "star", hint: "Reisen")
        let clash = configuration.addCustomCategory(name: "Einkauf", symbol: "cart", hint: "")
        let symbolsOnly = configuration.addCustomCategory(name: "🍷", symbol: "wineglass", hint: "")

        #expect(first.id == "ideen-fuer-urlaub")
        #expect(first.name == "Ideen für Urlaub!")
        #expect(first.hint == "Ideen für Urlaub!")
        #expect(second.id == "ideen-fuer-urlaub-2")
        #expect(clash.id == "einkauf-2")
        #expect(symbolsOnly.id == "eigene")
        #expect(configuration.isSelected(first.id))
        #expect(configuration.activeCategories.last == CategoryCatalog.other)
        #expect(configuration.category(withID: second.id)?.hint == "Reisen")
    }

    @Test func removingCustomCategoryCleansUp() {
        var configuration = CategoryConfiguration()
        let wine = configuration.addCustomCategory(name: "Weinliste", symbol: "wineglass", hint: "Weine")
        configuration.setFavorite(true, for: wine.id)
        configuration.setOptions(CategoryOptions(display: .checklist), for: wine.id)
        configuration.recordExample(text: "Riesling", categoryID: wine.id)

        configuration.removeCustomCategory(withID: wine.id)

        #expect(configuration.category(withID: wine.id) == nil)
        #expect(!configuration.selectedIDs.contains(wine.id))
        #expect(!configuration.favoriteIDs.contains(wine.id))
        #expect(configuration.options(for: wine.id) == CategoryOptions())
        #expect(configuration.examples.isEmpty)
    }

    @Test func catalogCategoriesCannotBeRemoved() {
        var configuration = CategoryConfiguration()
        configuration.removeCustomCategory(withID: "einkauf")
        #expect(configuration.isSelected("einkauf"))
    }

    @Test func favoritesOnlyShowSelectedCategoriesInOrder() {
        var configuration = CategoryConfiguration(selectedIDs: ["einkauf", "filme", "todo"], favoriteIDs: [])
        configuration.setFavorite(true, for: "filme")
        configuration.setFavorite(true, for: "einkauf")
        configuration.setFavorite(true, for: "reisen")
        #expect(configuration.favorites.map(\.id) == ["filme", "einkauf"])
        configuration.setFavorite(false, for: "filme")
        #expect(configuration.favorites.map(\.id) == ["einkauf"])
    }

    @Test func reorderFavorites() {
        var configuration = CategoryConfiguration(favoriteIDs: ["einkauf", "todo", "filme"])
        configuration.reorderFavorites(["filme", "gibtsnicht", "einkauf"])
        #expect(configuration.favoriteIDs == ["filme", "einkauf", "todo"])
    }

    @Test func examplesAreCappedDedupedAndShortened() {
        var configuration = CategoryConfiguration()
        for index in 0..<(CategoryConfiguration.maxExamples + 5) {
            configuration.recordExample(text: "Notiz \(index)", categoryID: "einkauf")
        }
        configuration.recordExample(text: "Notiz 10", categoryID: "todo")
        configuration.recordExample(text: "Zeile 1\nZeile 2" + String(repeating: "x", count: 200), categoryID: "todo")
        configuration.recordExample(text: "  \n ", categoryID: "todo")

        #expect(configuration.examples.count == CategoryConfiguration.maxExamples)
        #expect(configuration.examples.filter { $0.text == "Notiz 10" }.map(\.categoryID) == ["todo"])
        let long = configuration.examples.last
        #expect(long?.text.hasPrefix("Zeile 1 Zeile 2") == true)
        #expect(long?.text.count == SortingExample.maxTextLength)

        let onlyTodo = configuration.examples(for: [CategoryCatalog.category(withID: "todo")!], limit: 1)
        #expect(onlyTodo.count == 1 && onlyTodo[0].categoryID == "todo")
    }

    @Test func defaultsMakeShoppingAChecklist() {
        let configuration = CategoryConfiguration.default
        #expect(configuration.options(for: "einkauf") == CategoryOptions(display: .checklist, textProcessing: .shortened, corrects: true, groupsByAisle: true))
        #expect(configuration.options(for: "business") == CategoryOptions(textProcessing: .polished, corrects: true))
        #expect(configuration.options(for: "passwoerter") == CategoryOptions(isLocked: true))
        #expect(configuration.options(for: "gedanken") == CategoryOptions())
        #expect(!CategoryOptions().needsProcessing)
        #expect(CategoryOptions(display: .checklist).needsProcessing)
        #expect(CategoryOptions(textProcessing: .shortened).needsProcessing)
    }

    @Test func defaultsOnlyUseKnownCategories() {
        let ids = Set(CategoryCatalog.all.map(\.id))
        #expect(CategoryCatalog.defaultOptions.keys.allSatisfy(ids.contains))
    }

    @Test func storedOptionsWinButNewDefaultsFillGaps() throws {
        // Gespeichert vor den neuen Voreinstellungen: nur Einkauf, von Hand geändert.
        let json = #"{"options":{"einkauf":{"display":"text","textProcessing":"original"}}}"#
        let configuration = try JSONDecoder().decode(CategoryConfiguration.self, from: Data(json.utf8))
        #expect(configuration.options(for: "einkauf") == CategoryOptions())
        #expect(configuration.options(for: "business") == CategoryCatalog.defaultOptions["business"])
    }

    // MARK: Feature I37

    @Test func arrangedFollowsOwnOrderAndKeepsOtherLast() {
        var configuration = CategoryConfiguration(selectedIDs: ["einkauf", "todo", "filme"])
        #expect(configuration.arranged(configuration.activeCategories).map(\.id) == ["einkauf", "todo", "filme", "sonstiges"])
        configuration.reorderCategories(["filme", "sonstiges", "einkauf"])
        #expect(configuration.arranged(configuration.activeCategories).map(\.id) == ["filme", "einkauf", "todo", "sonstiges"])
        // Sortiert wird für das Modell weiter in Katalog-Reihenfolge.
        #expect(configuration.activeCategories.map(\.id) == ["einkauf", "todo", "filme", "sonstiges"])
    }

    @Test func reorderKeepsHiddenCategoriesBehind() {
        var configuration = CategoryConfiguration()
        configuration.reorderCategories(["filme", "buecher", "einkauf"])
        configuration.reorderCategories(["einkauf", "filme"])
        #expect(configuration.categoryOrder == ["einkauf", "filme", "buecher"])
    }

    @Test func pinningKeepsOrder() {
        var configuration = CategoryConfiguration(selectedIDs: ["einkauf", "todo", "filme"])
        configuration.setPinned(true, forCategory: "filme")
        configuration.setPinned(true, forCategory: "einkauf")
        #expect(configuration.pinned(among: configuration.activeCategories).map(\.id) == ["filme", "einkauf"])
        configuration.reorderPinned(["einkauf", "filme"])
        #expect(configuration.pinnedCategoryIDs == ["einkauf", "filme"])
        configuration.setPinned(false, forCategory: "einkauf")
        #expect(!configuration.isPinnedCategory("einkauf"))
        #expect(configuration.pinnedCategoryIDs == ["filme"])
    }

    @Test func movingMatchesSwiftUI() {
        let ids = ["a", "b", "c", "d"]
        #expect(CategoryConfiguration.moving(ids, from: [0], to: 3) == ["b", "c", "a", "d"])
        #expect(CategoryConfiguration.moving(ids, from: [3], to: 0) == ["d", "a", "b", "c"])
        #expect(CategoryConfiguration.moving(ids, from: [1], to: 4) == ["a", "c", "d", "b"])
    }

    @Test func orderAndPinsSurviveSaving() throws {
        var configuration = CategoryConfiguration()
        configuration.reorderCategories(["filme", "einkauf"])
        configuration.setPinned(true, forCategory: "todo")
        let decoded = try JSONDecoder().decode(CategoryConfiguration.self, from: JSONEncoder().encode(configuration))
        #expect(decoded.categoryOrder == ["filme", "einkauf"])
        #expect(decoded.pinnedCategoryIDs == ["todo"])
        #expect(try JSONDecoder().decode(CategoryConfiguration.self, from: Data("{}".utf8)).pinnedCategoryIDs.isEmpty)
    }

    @Test func optionsReadOlderVersions() throws {
        let decode = { (json: String) in try JSONDecoder().decode(CategoryOptions.self, from: Data(json.utf8)) }
        #expect(try decode(#"{"display":"text","textProcessing":"corrected"}"#)
                == CategoryOptions(textProcessing: .original, corrects: true))
        #expect(try decode(#"{"display":"checklist","textProcessing":"shortened"}"#)
                == CategoryOptions(display: .checklist, textProcessing: .shortened))
        #expect(try decode("{}") == CategoryOptions())
        #expect(CategoryOptions(corrects: true).needsProcessing)

        let options = CategoryOptions(textProcessing: .polished, corrects: true, polishStyle: .concise)
        #expect(try JSONDecoder().decode(CategoryOptions.self, from: JSONEncoder().encode(options)) == options)
    }

    @Test func migrationKeepsTheOldSelection() {
        let configuration = CategoryConfiguration.migrated(fromSelection: "reisen,einkauf,gibtsnicht")
        #expect(configuration.activeCategories.map(\.id) == ["einkauf", "reisen", "sonstiges"])
        #expect(configuration.options(for: "einkauf").display == .checklist)
    }

    @Test func jsonRoundTripAndMissingFields() throws {
        var configuration = CategoryConfiguration()
        configuration.addCustomCategory(name: "Weinliste", symbol: "wineglass", hint: "Weine")
        configuration.recordExample(text: "Riesling", categoryID: "weinliste")
        let data = try JSONEncoder().encode(configuration)
        #expect(try JSONDecoder().decode(CategoryConfiguration.self, from: data) == configuration)

        let partial = try JSONDecoder().decode(CategoryConfiguration.self, from: Data(#"{"selectedIDs":["todo"]}"#.utf8))
        #expect(partial.selectedIDs == ["todo"])
        #expect(partial.favoriteIDs == CategoryCatalog.defaultFavoriteIDs)
    }
}

struct RemovedPolishStyleTests {
    @Test func structuredBecomesSentences() throws {
        let json = Data(#"{"textProcessing":"polished","polishStyle":"structured"}"#.utf8)
        let options = try JSONDecoder().decode(CategoryOptions.self, from: json)
        #expect(options.polishStyle == .sentences)
        #expect(options.textProcessing == .polished)
    }
}

struct MergedCategoryTests {
    /// „Projektideen“ (`projekte`) gehört jetzt zu „Ideen & Projekte“ (`business`).
    @Test func storedProjectIdeasMoveToIdeas() throws {
        let json = """
        {"selectedIDs":["einkauf","projekte","business"],"favoriteIDs":["projekte"],
         "categoryOrder":["projekte","einkauf"],"pinnedCategoryIDs":["projekte"],
         "examples":[{"text":"Regal bauen","categoryID":"projekte"}],
         "options":{"projekte":{"display":"text"}},"customCategories":[]}
        """
        let configuration = try JSONDecoder().decode(CategoryConfiguration.self, from: Data(json.utf8))
        #expect(configuration.selectedIDs == ["einkauf", "business"])
        #expect(configuration.favoriteIDs == ["business"])
        #expect(configuration.categoryOrder == ["business", "einkauf"])
        #expect(configuration.pinnedCategoryIDs == ["business"])
        #expect(configuration.examples.map(\.categoryID) == ["business"])
        #expect(configuration.options["projekte"] == nil)
        #expect(CategoryCatalog.category(withID: "projekte") == nil)
        #expect(CategoryCatalog.currentID(for: "projekte") == "business")
    }

    @Test func widgetFindsMergedCategory() {
        let list = WidgetSnapshot.List(categoryID: "business", title: "Ideen & Projekte", symbol: "lightbulb", items: [], openCount: 0)
        let snapshot = WidgetSnapshot(isEnabled: true, list: nil, lists: [list], updatedAt: .now)
        #expect(snapshot.list(forCategoryID: "projekte")?.categoryID == "business")
    }
}
