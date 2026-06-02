import SwiftUI
import SwiftData

// MARK: - 主页

/// 主页：中央大「开工」按钮 + 今日流水列表 + 底部4个标签页
struct HomeView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \WorkSession.startTime, order: .reverse) private var allSessions: [WorkSession]
    @Query private var tags: [Tag]

    @State private var showNewSession = false
    @State private var selectedTab = 0
    @Namespace private var tabAnimation

    @AppStorage("bluntStreak") private var bluntStreak = 0

    @Binding var pendingNewSession: Bool
    let onSessionCreated: (() -> Void)?

    // 今日已完成会话，按时间倒序
    private var todaySessions: [WorkSession] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return allSessions.filter {
            calendar.startOfDay(for: $0.startTime) == today && $0.endTime != nil
        }
    }

    // 钝器值 emoji
    private var streakEmoji: String {
        if bluntStreak >= 100 { return "💎" }
        if bluntStreak >= 30  { return "⚔️" }
        if bluntStreak >= 21  { return "🛡️" }
        return "🔥"
    }

    var body: some View {
        ZStack {
            lm.backgroundColor.ignoresSafeArea()

            VStack(spacing: 0) {
                // 标签页内容
                Group {
                    switch selectedTab {
                    case 0: startTab
                    case 1: PlanView()
                    case 2: ReviewView(onSessionResumed: onSessionCreated)
                    case 3: SettingsView()
                    default: startTab
                    }
                }

                // 底部标签栏
                tabBarView
            }
        }
        .sheet(isPresented: $showNewSession) {
            NewSessionSheet(onStart: { title in
                createSession(title: title)
            })
        }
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

    // MARK: - 开始标签页

    private var startTab: some View {
        VStack(spacing: 0) {
            // 页面标题（统一风格）
            Text(lm.localized("钝器开工"))
                .font(.appFont(.headline, useSerif: lm.useSerifFont))
                .foregroundColor(lm.textColor)
                .padding(.top, 12)
                .padding(.bottom, 8)

            // 大开工按钮 — 占屏幕约 38% 高度
            Button {
                showNewSession = true
            } label: {
                Text(lm.localized("开始"))
                    .font(.appFont(size: 48, weight: .bold, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.buttonTextColor)
                    .frame(maxWidth: .infinity)
                    .frame(height: UIScreen.main.bounds.height * 0.36)
                    .background(lm.primaryColor)
                    .clipShape(RoundedRectangle(cornerRadius: 24))
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)

            // 今日流水标题
            HStack {
                Text(lm.localized("今日流水"))
                    .font(.appFont(.title3, useSerif: lm.useSerifFont))
                    .fontWeight(.semibold)
                    .foregroundColor(lm.primaryColor)
                Spacer()
            }
            .padding(.horizontal, 28)
            .padding(.top, 20)
            .padding(.bottom, 12)

            // 今日流水列表 / 空状态（含浮窗钝器值）
            ZStack(alignment: .bottomTrailing) {
                if todaySessions.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "cup.and.saucer")
                            .font(.system(size: 40))
                            .foregroundColor(lm.primaryColor.opacity(0.4))
                        Text(lm.localized("今天还没有开工"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(todaySessions) { session in
                                SessionRow(session: session, onResume: onSessionCreated)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 4)
                    }
                }

                // 钝器值浮窗（液态玻璃）
                if bluntStreak > 0 {
                    HStack(spacing: 8) {
                        Text(streakEmoji)
                            .font(.system(size: 28))
                        Text("\(lm.localized("坚持")) \(bluntStreak) \(lm.localized("天"))")
                            .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                            .fontWeight(.bold)
                            .foregroundColor(lm.primaryColor)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 12)
                    .background(.ultraThinMaterial)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .stroke(lm.primaryColor.opacity(0.3), lineWidth: 1)
                    )
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                    .padding(.trailing, 12)
                    .padding(.bottom, 4)
                }
            }
        }
    }

    // MARK: - 创建会话

    private func createSession(title: String) {
        let session = WorkSession(title: title)
        modelContext.insert(session)
        try? modelContext.save()
        onSessionCreated?()
    }

    // MARK: - 底部标签栏

    private let tabDefs: [(tag: Int, icon: String, key: String)] = [
        (0, "house", "开始"),
        (1, "list.bullet.clipboard", "计划"),
        (2, "chart.bar.xaxis", "回顾"),
        (3, "gearshape", "设置"),
    ]

    private var tabBarView: some View {
        HStack(spacing: 0) {
            ForEach(tabDefs, id: \.tag) { def in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        selectedTab = def.tag
                    }
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: def.icon)
                            .font(.system(size: 18, weight: selectedTab == def.tag ? .semibold : .regular))
                            .symbolVariant(selectedTab == def.tag ? .fill : .none)
                            .symbolRenderingMode(.hierarchical)
                        Text(lm.localized(def.key))
                            .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                            .fontWeight(selectedTab == def.tag ? .semibold : .regular)
                    }
                    .foregroundColor(selectedTab == def.tag ? .primary : .secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .buttonStyle(.plain)
                .background(
                    Group {
                        if selectedTab == def.tag {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(.regularMaterial)
                                .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                                .matchedGeometryEffect(id: "tab_bg", in: tabAnimation)
                        }
                    }
                )
                .contentShape(Rectangle())
            }
        }
        .padding(4)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 28))
        .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
        .frame(height: 60)
    }
}

// MARK: - 今日流水单行

private struct SessionRow: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \Tag.sortOrder) private var tags: [Tag]
    let session: WorkSession
    var onResume: (() -> Void)?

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

    /// 本地化标签名
    private var localizedTagName: String? {
        guard let name = session.tagName else { return nil }
        guard let tag = tags.first(where: { $0.name == name }) else { return name }
        return lm.currentLanguage == "zh" ? tag.name : tag.nameEn
    }

    var body: some View {
        HStack(spacing: 12) {
            Text(timeText)
                .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                .foregroundColor(lm.secondaryTextColor)
                .frame(width: 52, alignment: .leading)

            Text(session.title)
                .font(.appFont(.body, useSerif: lm.useSerifFont))
                .foregroundColor(lm.textColor)
                .lineLimit(1)

            Spacer()

            if let tag = localizedTagName {
                Text(tag)
                    .font(.appFont(.caption, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(lm.primaryColor.opacity(0.1))
                    .clipShape(Capsule())
            }

            Text(durationText)
                .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                .foregroundColor(lm.primaryColor)

            // 复工按钮
            Button {
                session.wasResumed = true
                let completed = session.duration
                session.startTime = Date().addingTimeInterval(-completed)
                session.endTime = nil
                try? modelContext.save()
                onResume?()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(lm.primaryColor)
                    .padding(8)
                    .background(lm.primaryColor.opacity(0.1))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 20)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
    }
}
