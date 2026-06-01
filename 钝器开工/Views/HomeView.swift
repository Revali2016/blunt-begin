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

    @AppStorage("bluntStreak") private var bluntStreak = 0

    @Binding var pendingNewSession: Bool

    // 今日已完成会话，按时间倒序
    private var todaySessions: [WorkSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return allSessions.filter {
            calendar.startOfDay(for: $0.startTime) == today && $0.endTime != nil
        }
    }

    // 今日总计
    private var todayTotalDuration: TimeInterval {
        todaySessions.reduce(0) { $0 + $1.duration }
    }

    private var todayFastest: WorkSession? {
        todaySessions.min { $0.duration < $1.duration }
    }

    private var todaySlowest: WorkSession? {
        todaySessions.max { $0.duration < $1.duration }
    }

    // 按 tagName 分组，按总时长降序
    private var todayTagGroups: [(tagName: String?, color: String?, count: Int, totalDuration: TimeInterval)] {
        let grouped = Dictionary(grouping: todaySessions) { $0.tagName }
        return grouped.map { tagName, sessions in
            let color = tags.first { $0.name == tagName }?.color
            let total = sessions.reduce(0) { $0 + $1.duration }
            return (tagName, color, sessions.count, total)
        }.sorted { $0.totalDuration > $1.totalDuration }
    }

    // 未归类标签显示名
    private var uncategorizedLabel: String {
        lm.currentLanguage == "zh" ? "未归类" : "Uncategorized"
    }

    // 钝器值 emoji 和标签
    private var streakEmoji: String {
        if bluntStreak >= 100 { return "💎" }
        if bluntStreak >= 30  { return "⚔️" }
        if bluntStreak >= 21  { return "🛡️" }
        return "🔥"
    }

    private var streakLabel: String {
        if bluntStreak >= 100 { return "钝器宗师" }
        if bluntStreak >= 30  { return "钝器大师" }
        if bluntStreak >= 21  { return "钝器高手" }
        if bluntStreak >= 7   { return "钝器学徒" }
        return "钝器值"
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
                        .foregroundColor(lm.buttonTextColor)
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
                    // 今日总览卡片
                    todayOverviewCard
                        .padding(.horizontal, 20)
                        .padding(.bottom, 16)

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

    // MARK: - 今日总览卡片

    private var todayOverviewCard: some View {
        VStack(spacing: 0) {
            // ── 头部：总次数 + 总时长 ──
            HStack(spacing: 6) {
                Text("今日开工")
                    .font(.appFont(.headline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.textColor)
                Spacer()
                Text("🎯 \(todaySessions.count) 次")
                    .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                Text("·")
                    .foregroundColor(lm.secondaryTextColor)
                Text("⏱ \(formatDurationShort(todayTotalDuration))")
                    .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
            }
            .padding(.bottom, 14)

            // ── 钝器值 ──
            if bluntStreak > 0 {
                HStack(spacing: 4) {
                    Text("\(streakEmoji) \(streakLabel) \(bluntStreak) 天")
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.primaryColor)
                    Spacer()
                }
                .padding(.bottom, 10)
            }

            // ── 分隔线 ──
            Divider()
                .padding(.bottom, 12)

            // ── 按标签分组 ──
            ForEach(todayTagGroups, id: \.tagName) { group in
                HStack(spacing: 8) {
                    Circle()
                        .fill(group.color.map { Color(hex: $0) } ?? Color.gray.opacity(0.4))
                        .frame(width: 10, height: 10)

                    Text(group.tagName ?? uncategorizedLabel)
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.textColor)

                    Spacer()

                    Text("\(group.count) 次")
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)

                    Text(formatDurationShort(group.totalDuration))
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.primaryColor)
                        .frame(width: 56, alignment: .trailing)
                }
                .padding(.vertical, 4)
            }

            // ── 分隔线 ──
            if todaySessions.count > 1 {
                Divider()
                    .padding(.vertical, 10)

                // ── 最快 / 最慢 ──
                HStack(spacing: 4) {
                    if let fastest = todayFastest {
                        Text("最快：\(formatDurationShort(fastest.duration))")
                            .font(.appFont(.caption, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                    }
                    Text("·")
                        .foregroundColor(lm.secondaryTextColor.opacity(0.5))
                    if let slowest = todaySlowest {
                        Text("最长：\(formatDurationShort(slowest.duration))")
                            .font(.appFont(.caption, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                    }
                    Spacer()
                }
            }
        }
        .padding(20)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }

    // MARK: - 格式化工具

    /// 短时长格式：≥1h 显示 "1h25m"，<1h 显示 "25m"
    private func formatDurationShort(_ interval: TimeInterval) -> String {
        let mins = Int(interval / 60)
        if mins < 60 { return "\(mins)m" }
        let h = mins / 60
        let m = mins % 60
        if m == 0 { return "\(h)h" }
        return "\(h)h\(m)m"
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

            // 复工按钮：重新打开已完成的任务，继续计时（非新建）
            Button {
                // 保留已完成的时长，从当前时间减去已完成部分来排除间隙
                let completed = session.duration
                session.startTime = Date().addingTimeInterval(-completed)
                session.endTime = nil
                do {
                    try modelContext.save()
                } catch {
                    print("[SessionRow] Failed to resume session: \(error.localizedDescription)")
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
