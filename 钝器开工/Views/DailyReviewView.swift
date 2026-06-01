import SwiftUI
import SwiftData

/// 回顾页：按天展示每日总结卡片
struct DailyReviewView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \WorkSession.startTime, order: .reverse) private var allSessions: [WorkSession]
    @Query(sort: \Tag.sortOrder) private var tags: [Tag]

    // 仅已完成的会话
    private var completed: [WorkSession] {
        allSessions.filter { $0.endTime != nil }
    }

    // 按日期分组，含统计信息
    private var groups: [DayGroup] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!

        var dict: [Date: [WorkSession]] = [:]
        for s in completed {
            let day = calendar.startOfDay(for: s.startTime)
            dict[day, default: []].append(s)
        }

        return dict.map { day, sessions in
            let title: String
            if day == today {
                title = lm.localized("今天")
            } else if day == yesterday {
                title = lm.localized("昨天")
            } else {
                let f = DateFormatter()
                f.dateFormat = lm.currentLanguage == "zh" ? "MM月dd日" : "MMM dd"
                title = f.string(from: day)
            }
            let total = sessions.reduce(0) { $0 + $1.duration }
            let fastest = sessions.min { $0.duration < $1.duration }
            let slowest = sessions.max { $0.duration < $1.duration }
            return DayGroup(date: day, title: title, sessions: sessions,
                            totalDuration: total, fastest: fastest, slowest: slowest)
        }.sorted { $0.date > $1.date }
    }

    var body: some View {
        NavigationStack {
            Group {
                if completed.isEmpty {
                    emptyState
                } else {
                    listContent
                }
            }
            .background(lm.backgroundColor)
            .navigationTitle(lm.localized("回顾"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lm.localized("完成")) { dismiss() }
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "chart.bar.xaxis")
                .font(.system(size: 44))
                .foregroundColor(lm.primaryColor.opacity(0.35))
            Text(lm.localized("今天还没有开工"))
                .font(.appFont(.body, useSerif: lm.useSerifFont))
                .foregroundColor(lm.secondaryTextColor)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(lm.backgroundColor)
    }

    private var listContent: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(groups) { group in
                    dayCard(group)
                }
            }
            .padding(16)
        }
    }

    // MARK: - 每日卡片

    private func dayCard(_ group: DayGroup) -> some View {
        VStack(spacing: 0) {
            // 日期标题
            HStack {
                Text(group.title)
                    .font(.appFont(.headline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.textColor)
                Spacer()
                Text("🎯 \(group.sessions.count) 次")
                    .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                Text("·")
                    .foregroundColor(lm.secondaryTextColor)
                Text("⏱ \(formatDurationShort(group.totalDuration))")
                    .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
            }
            .padding(.bottom, 14)

            Divider()
                .padding(.bottom, 12)

            // 按标签分组
            let tagGroups = tagBreakdown(group.sessions)
            ForEach(tagGroups.indices, id: \.self) { index in
                let item = tagGroups[index]
                HStack(spacing: 8) {
                    Circle()
                        .fill(item.color.map { Color(hex: $0) } ?? Color.gray.opacity(0.4))
                        .frame(width: 10, height: 10)

                    Text(item.name)
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.textColor)

                    Spacer()

                    Text("\(item.count) 次")
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)

                    Text(formatDurationShort(item.duration))
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.primaryColor)
                        .frame(width: 56, alignment: .trailing)
                }
                .padding(.vertical, 4)
            }

            // 最快/最慢
            if group.sessions.count > 1, let fastest = group.fastest, let slowest = group.slowest {
                Divider()
                    .padding(.vertical, 10)

                HStack(spacing: 4) {
                    Text("最快：\(formatDurationShort(fastest.duration))")
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)
                    Text("·")
                        .foregroundColor(lm.secondaryTextColor.opacity(0.5))
                    Text("最长：\(formatDurationShort(slowest.duration))")
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)
                    Spacer()
                }
            }
        }
        .padding(20)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }

    // MARK: - 辅助

    /// 标签分组
    private func tagBreakdown(_ sessions: [WorkSession]) -> [(name: String, color: String?, count: Int, duration: TimeInterval)] {
        let grouped = Dictionary(grouping: sessions) { $0.tagName }
        return grouped.map { tagName, sessions in
            let color = tags.first { $0.name == tagName }?.color
            let name: String
            if let tagName = tagName {
                name = tagName
            } else {
                name = lm.currentLanguage == "zh" ? "未归类" : "Uncategorized"
            }
            let total = sessions.reduce(0) { $0 + $1.duration }
            return (name, color, sessions.count, total)
        }.sorted { $0.duration > $1.duration }
    }

    private func formatDurationShort(_ interval: TimeInterval) -> String {
        let mins = Int(interval / 60)
        if mins < 60 { return "\(mins)m" }
        let h = mins / 60
        let m = mins % 60
        if m == 0 { return "\(h)h" }
        return "\(h)h\(m)m"
    }
}

// MARK: - 日分组结构

private struct DayGroup: Identifiable {
    let date: Date
    let title: String
    let sessions: [WorkSession]
    let totalDuration: TimeInterval
    let fastest: WorkSession?
    let slowest: WorkSession?

    var id: Date { date }
}
