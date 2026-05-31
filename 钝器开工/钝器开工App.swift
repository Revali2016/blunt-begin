import SwiftUI
import SwiftData

/// App 入口：注入 LocalizationManager + SwiftData 容器
@main
struct 钝器开工App: App {
    @State private var lm = LocalizationManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(lm)
                .preferredColorScheme(lm.isDarkTheme ? .dark : .light)
        }
        .modelContainer(for: [WorkSession.self, Tag.self])
    }
}
