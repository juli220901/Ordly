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

struct FeatureTourTests {
    @Test func everyFeatureIsInTheTour() {
        let shown = FeatureTour.Step.allCases.flatMap(\.features)
        #expect(Set(shown).count == shown.count, "Eine Funktion steht in zwei Stationen")
        #expect(Set(shown).union(FeatureTour.hiddenFeatures) == Set(AppFeature.allCases))
        #expect(Set(shown).isDisjoint(with: FeatureTour.hiddenFeatures))
    }

    @Test func everyStepIsDescribed() {
        for step in FeatureTour.Step.allCases {
            #expect(!step.title.isEmpty && !step.text.isEmpty && !step.hint.isEmpty && !step.symbol.isEmpty)
            #expect(!step.features.isEmpty)
        }
    }

    @Test func stepIsEnabledWhenAnyFeatureIsOn() {
        #expect(FeatureTour.Step.tidyUp.isEnabled { $0 == .trash })
        #expect(!FeatureTour.Step.tidyUp.isEnabled { $0 == .pinning })
    }
}
