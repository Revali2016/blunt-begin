import SwiftUI
import SwiftData

/// 根路由：手动管理活跃会话状态，确保创建后立即切换
struct ContentView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @State private var activeSession: WorkSession?
    @State private var pendingNewSession = false

    var body: some View {
        ZStack {
            lm.backgroundColor.ignoresSafeArea()

            if let session = activeSession {
                ActiveSessionView(
                    session: session,
                    pendingNewSession: $pendingNewSession,
                    onComplete: {
                        activeSession = nil
                    }
                )
                .transition(.opacity)
            } else {
                HomeView(
                    pendingNewSession: $pendingNewSession,
                    onSessionCreated: {
                        refetchActiveSession()
                    }
                )
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.3), value: activeSession?.id)
        .onAppear {
            SeedData.seedIfNeeded(modelContext: modelContext)
            refetchActiveSession()
        }
    }

    /// 手动查询当前是否有进行中的会话
    private func refetchActiveSession() {
        let predicate = #Predicate<WorkSession> { $0.endTime == nil }
        var descriptor = FetchDescriptor<WorkSession>(
            predicate: predicate,
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        activeSession = try? modelContext.fetch(descriptor).first
    }
}
