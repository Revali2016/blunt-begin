import SwiftUI
import SwiftData

// MARK: - 主页

/// 主页：中央大「开工」按钮 + 下方今日流水列表
struct HomeView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \WorkSession.startTime, order: .reverse) private var allSessions: [WorkSession]
    @Query private var tags: [Tag]

    @State private var showNewSession = false
    @State private var showSettings = false
    @State private var showHistory = false

    @Binding var pendingNewSession: Bool

    // 今日已完成会话，按时间倒序
    private var todaySessions: [WorkSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return allSessions.filter {
            calendar.startOfDay(for: $0.startTime) == today && $0.endTime != nil
        }
    }

    var body: some View {
        ZStack {
            // 背景色
            lm.backgroundColor.ignoresSafeArea()

            VStack(spacing: 0) {
                // 大开工按钮 — 占屏幕约 38% 高度
                Button {
                    showNewSession = true
                } label: {
                    Text(lm.localized("开工"))
                        .font(.appFont(size: 48, weight: .bold, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.isDarkTheme ? lm.textColor : .white)
                        .frame(maxWidth: .infinity)
                        .frame(height: UIScreen.main.bounds.height * 0.38)
                        .background(lm.primaryColor)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                }
                .padding(.horizontal, 24)
                .padding(.top, 60)

                // 今日流水标题
                HStack {
                    Text(lm.localized("今日流水"))
                        .font(.appFont(.title3, useSerif: lm.useSerifFont))
                        .fontWeight(.semibold)
                        .foregroundColor(lm.primaryColor)
                    Spacer()
                }
                .padding(.horizontal, 28)
                .padding(.top, 32)
                .padding(.bottom, 12)

                // 今日流水列表 / 空状态
                if todaySessions.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "cup.and.saucer")
                            .font(.system(size: 40))
                            .foregroundColor(lm.primaryColor.opacity(0.4))
                        Text(lm.localized("今天还没有开工"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                    }
                    Spacer()
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(todaySessions) { session in
                                SessionRow(session: session)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 20)
                    }
                }
            }

            // 右上角设置按钮
            VStack {
                HStack {
                    Spacer()
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.title2)
                            .foregroundColor(lm.primaryColor)
                            .padding(20)
                    }
                }
                Spacer()
            }

            // 右下角历史按钮
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button {
                        showHistory = true
                    } label: {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.title)
                            .foregroundColor(lm.primaryColor)
                            .padding(24)
                            .background(lm.cardBackgroundColor.opacity(0.9))
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
                    }
                    .padding(20)
                }
            }
        }
        .sheet(isPresented: $showNewSession) { NewSessionSheet() }
        .sheet(isPresented: $showSettings)  { SettingsView() }
        .sheet(isPresented: $showHistory)   { HistoryView() }
        .onAppear {
            SeedData.seedIfNeeded(modelContext: modelContext)
        }
        .onChange(of: pendingNewSession) { _, newVal in
            if newVal {
                showNewSession = true
                pendingNewSession = false
            }
        }
    }
}

// MARK: - 今日流水单行

private struct SessionRow: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext
    let session: WorkSession

    private var timeText: String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: session.startTime)
    }

    private var durationText: String {
        let mins = Int(session.duration / 60)
        if mins < 60 { return "\(mins) \(lm.localized("分钟"))" }
        let h = mins / 60
        let m = mins % 60
        if m == 0 { return "\(h) \(lm.localized("小时"))" }
        return "\(h) \(lm.localized("小时")) \(m) \(lm.localized("分钟"))"
    }

    var body: some View {
        HStack(spacing: 8) {
            Text(timeText)
                .font(.appFont(.caption, useSerif: lm.useSerifFont))
                .foregroundColor(lm.secondaryTextColor)
                .frame(width: 44, alignment: .leading)

            Text(session.title)
                .font(.appFont(.body, useSerif: lm.useSerifFont))
                .foregroundColor(lm.textColor)
                .lineLimit(1)

            Spacer()

            if let tag = session.tagName {
                Text(tag)
                    .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(lm.primaryColor.opacity(0.1))
                    .clipShape(Capsule())
            }

            Text(durationText)
                .font(.appFont(.caption, useSerif: lm.useSerifFont))
                .foregroundColor(lm.primaryColor)

            // 复工按钮：显式入口，点击创建同名新任务
            Button {
                let newSession = WorkSession(title: session.title)
                modelContext.insert(newSession)
                do {
                    try modelContext.save()
                } catch {
                    print("[SessionRow] Failed to save new session: \(error.localizedDescription)")
                }
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(lm.primaryColor)
                    .padding(6)
                    .background(lm.primaryColor.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 14)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
    }
}
