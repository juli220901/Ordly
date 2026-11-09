import SwiftUI

enum Route: Hashable {
    case categories
    /// `nil` steht für „Noch nicht sortiert“.
    case category(String?)
    case trash
    /// Feature I11
    case archive
    /// Feature I29
    case allNotes
    /// Feature I22: Notiz einer Wiedervorlage, über die `reminderID`.
    case reminder(String)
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
