import SwiftUI
import SwiftData

/// App 入口：注入 LocalizationManager + SwiftData 容器
@main
struct 钝器开工App: App {
    @State private var lm = LocalizationManager()
    @AppStorage("hasSeenOnboarding") private var hasSeenOnboarding = false

    var body: some Scene {
        WindowGroup {
            if hasSeenOnboarding {
                ContentView()
                    .environment(lm)
                    .preferredColorScheme(lm.isDarkTheme ? .dark : .light)
            } else {
                OnboardingView()
                    .environment(lm)
            }
        }
        .modelContainer(for: [WorkSession.self, Tag.self, TagFolder.self, PlanItem.self, PlanGroup.self])
    }
}
