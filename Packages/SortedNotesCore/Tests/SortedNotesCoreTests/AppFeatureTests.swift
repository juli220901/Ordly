import Testing
@testable import SortedNotesCore

struct AppFeatureTests {
    @Test func settingsKeysAreUniqueAndPrefixed() {
        let keys = AppFeature.allCases.map(\.settingsKey)
        #expect(Set(keys).count == keys.count)
        #expect(keys.allSatisfy { $0.hasPrefix("feature.") })
    }

    @Test func everyFeatureIsDescribed() {
        for feature in AppFeature.allCases {
            #expect(!feature.title.isEmpty && !feature.summary.isEmpty && !feature.symbol.isEmpty)
        }
    }
}
