import SwiftUI

enum Route: Hashable {
    case categories
    /// `nil` steht für „Noch nicht sortiert“.
    case category(String?)
    case trash
}

struct RootView: View {
    @AppStorage(SettingsKey.onboardingCompleted) private var onboardingCompleted = false

    var body: some View {
        if onboardingCompleted {
            MainView()
        } else {
            OnboardingView()
        }
    }
}
