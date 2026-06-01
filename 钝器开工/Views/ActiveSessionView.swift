import SwiftUI
import SwiftData
import Combine

/// 专注模式：全屏计时器 + 暂停/继续 + 完成按钮
struct ActiveSessionView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    var session: WorkSession
    @Binding var pendingNewSession: Bool

    @State private var isPaused = false
    @State private var elapsedSeconds: TimeInterval = 0
    @State private var pauseStartTime: Date?
    @State private var totalPausedDuration: TimeInterval = 0
    @State private var showCompleteSheet = false

    @AppStorage("bluntStreak") private var bluntStreak = 0
    @AppStorage("lastCompletionDate") private var lastCompletionDate = 0.0

    // 每秒刷新的计时器
    private let timer = Timer.publish(every: 1, tolerance: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            lm.backgroundColor.ignoresSafeArea()

            VStack(spacing: 32) {
                // 任务标题
                Text(session.title)
                    .font(.appFont(.title, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.textColor)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                    .padding(.top, 80)

                // 大号计时器 MM:SS / H:MM:SS
                Text(formatDuration(elapsedSeconds))
                    .font(.appFont(size: 72, weight: .thin, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Spacer()

                // 暂停状态提示
                if isPaused {
                    Text("⏸")
                        .font(.system(size: 32))
                        .opacity(0.6)
                }

                Spacer()

                // 底部控制按钮
                HStack(spacing: 24) {
                    // 暂停 / 继续
                    Button {
                        if isPaused { resume() } else { pause() }
                    } label: {
                        Text(isPaused ? lm.localized("继续") : lm.localized("暂停"))
                            .font(.appFont(.title3, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.primaryColor)
                            .frame(width: 140, height: 50)
                            .background(lm.cardBackgroundColor)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                            .shadow(color: .black.opacity(0.08), radius: 3, y: 1)
                    }

                    // 完成（更突出）
                    Button {
                        showCompleteSheet = true
                    } label: {
                        Text(lm.localized("完成"))
                            .font(.appFont(.title3, useSerif: lm.useSerifFont))
                            .fontWeight(.semibold)
                            .foregroundColor(lm.buttonTextColor)
                            .frame(width: 140, height: 50)
                            .background(lm.primaryColor)
                            .clipShape(RoundedRectangle(cornerRadius: 14))
                    }
                }
                .padding(.bottom, 60)
            }
        }
        .onReceive(timer) { _ in
            guard !isPaused else { return }
            elapsedSeconds = Date().timeIntervalSince(session.startTime) - totalPausedDuration
        }
        .onAppear {
            elapsedSeconds = Date().timeIntervalSince(session.startTime)
        }
        .sheet(isPresented: $showCompleteSheet) {
            CompleteSessionSheet(
                onComplete: { tagName, note in
                    session.endTime = Date()
                    session.tagName = tagName
                    session.note = note
                    try? modelContext.save()
                    updateStreak()
                },
                onContinue: {
                    pendingNewSession = true
                }
            )
        }
    }

    // MARK: - 计时控制

    private func pause() {
        isPaused = true
        pauseStartTime = Date()
    }

    private func resume() {
        if let start = pauseStartTime {
            totalPausedDuration += Date().timeIntervalSince(start)
            pauseStartTime = nil
        }
        isPaused = false
    }

    // MARK: - 钝器值

    private func updateStreak() {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let lastDate = Date(timeIntervalSinceReferenceDate: lastCompletionDate)
        let lastDay = calendar.startOfDay(for: lastDate)

        if lastDay == today {
            return  // 今天已完成过，不增加
        }
        if lastDay == calendar.date(byAdding: .day, value: -1, to: today) {
            bluntStreak += 1  // 连续
        } else {
            bluntStreak = 1   // 中断
        }
        lastCompletionDate = today.timeIntervalSinceReferenceDate
    }

    // MARK: - 时间格式化

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        let h = total / 3600, m = (total % 3600) / 60, s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }
}
