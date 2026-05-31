import SwiftUI
import SwiftData

/// 根路由：检测是否有进行中的会话，自动切换到对应视图
struct ContentView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    // 查询所有 endTime == nil 的会话（进行中），理论上最多一个
    @Query(filter: #Predicate<WorkSession> { $0.endTime == nil },
           sort: \WorkSession.startTime, order: .reverse)
    private var activeSessions: [WorkSession]

    @State private var pendingNewSession = false

    var body: some View {
        ZStack {
            lm.backgroundColor.ignoresSafeArea()

            if let session = activeSessions.first {
                ActiveSessionView(session: session, pendingNewSession: $pendingNewSession)
                    .transition(.opacity)
            } else {
                HomeView(pendingNewSession: $pendingNewSession)
                    .transition(.opacity)
            }

        }
        .animation(.easeInOut(duration: 0.3), value: activeSessions.first?.id)
        .onAppear {
            SeedData.seedIfNeeded(modelContext: modelContext)
        }
    }
}
