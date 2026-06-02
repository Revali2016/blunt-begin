import SwiftUI
import SwiftData

/// 历史记录：按日期分组（今天 / 昨天 / 更早），每组显示总时长与会话列表
struct HistoryView: View {
    @Environment(LocalizationManager.self) var lm
    var onSessionResumed: (() -> Void)?

    @Query(sort: \WorkSession.startTime, order: .reverse) private var allSessions: [WorkSession]
    @Query(sort: \Tag.sortOrder) private var tags: [Tag]

    @State private var expandedNoteID: UUID?

    @Environment(\.modelContext) private var modelContext

    // 仅已完成的会话
    private var completed: [WorkSession] {
        allSessions.filter { $0.endTime != nil }
    }

    // 按日期分组
    private var groups: [DateGroup] {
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
                switch lm.currentLanguage {
                case "zh": f.dateFormat = "MM月dd日"
                case "ja": f.dateFormat = "M月d日"
                case "ko": f.dateFormat = "M월 d일"
                default:   f.dateFormat = "MMM dd"
                }
                title = f.string(from: day)
            }
            let total = sessions.reduce(0) { $0 + $1.duration }
            return DateGroup(date: day, title: title, totalDuration: total,
                             sessions: sessions.sorted { $0.startTime > $1.startTime })
        }.sorted { $0.date > $1.date }
    }

    var body: some View {
        Group {
            if completed.isEmpty {
                emptyState
            } else {
                listContent
            }
        }
    }

    // MARK: - 空状态

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 44))
                .foregroundColor(lm.primaryColor.opacity(0.35))
            Text(lm.localized("今天还没有开工"))
                .font(.appFont(.body, useSerif: lm.useSerifFont))
                .foregroundColor(lm.secondaryTextColor)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(lm.backgroundColor)
    }

    // MARK: - 列表（ScrollView + LazyVStack，卡片风格）

    private var listContent: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(groups, id: \.date) { group in
                    dayCard(group)
                }
            }
            .padding(16)
        }
    }

    // MARK: - 每日卡片

    private func dayCard(_ group: DateGroup) -> some View {
        VStack(spacing: 0) {
            // 日期标题 + 总时长
            HStack {
                Text(group.title)
                    .font(.appFont(.title3, useSerif: lm.useSerifFont))
                    .fontWeight(.bold)
                    .foregroundColor(lm.textColor)
                Spacer()
                Text(lm.localized("总计"))
                    .font(.appFont(.caption, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.secondaryTextColor)
                Text(formatDuration(group.totalDuration))
                    .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
            }
            .padding(.bottom, 14)

            Divider()
                .padding(.bottom, 8)

            // 各会话
            ForEach(group.sessions) { session in
                sessionRow(session)

                if session.id != group.sessions.last?.id {
                    Divider()
                        .padding(.vertical, 4)
                }
            }
        }
        .padding(20)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }

    // MARK: - 单条会话行

    /// 本地化标签名
    private func localizedTagName(for session: WorkSession) -> String? {
        guard let name = session.tagName else { return nil }
        guard let tag = tags.first(where: { $0.name == name }) else { return name }
        return lm.currentLanguage == "zh" ? tag.name : tag.nameEn
    }

    private func sessionRow(_ session: WorkSession) -> some View {
        let hasNote = !(session.note?.trimmingCharacters(in: .whitespaces) ?? "").isEmpty
        let isExpanded = expandedNoteID == session.id

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.title)
                        .font(.appFont(.body, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.textColor)
                    Text(formatTime(session.startTime))
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)
                }
                Spacer()
                if hasNote {
                    Button {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            expandedNoteID = isExpanded ? nil : session.id
                        }
                    } label: {
                        Text("💬")
                            .font(.system(size: 16))
                    }
                    .buttonStyle(.plain)
                }
                if let tag = localizedTagName(for: session) {
                    Text(tag)
                        .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.primaryColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(lm.primaryColor.opacity(0.1))
                        .clipShape(Capsule())
                }
                Text(formatDuration(session.duration))
                    .font(.appFont(.caption, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                    .frame(width: 56, alignment: .trailing)

                // 复工按钮
                Button {
                    resumeSession(session)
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
            .padding(.vertical, 2)

            // 展开备注
            if isExpanded, let note = session.note {
                Text(note)
                    .font(.appFont(.caption, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.secondaryTextColor)
                    .padding(.top, 6)
                    .padding(.bottom, 4)
            }
        }
    }

    // MARK: - 复工

    private func resumeSession(_ session: WorkSession) {
        session.wasResumed = true
        let completed = session.duration
        session.startTime = Date().addingTimeInterval(-completed)
        session.endTime = nil
        try? modelContext.save()
        onSessionResumed?()
    }

    // MARK: - 格式化工具

    private func formatTime(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f.string(from: date)
    }

    private func formatDuration(_ interval: TimeInterval) -> String {
        let mins = Int(interval / 60)
        if mins < 60 { return "\(mins) \(lm.localized("分钟"))" }
        let h = mins / 60
        let m = mins % 60
        if m == 0 { return "\(h) \(lm.localized("小时"))" }
        return "\(h) \(lm.localized("小时")) \(m) \(lm.localized("分钟"))"
    }
}

// MARK: - 日期分组结构

private struct DateGroup {
    let date: Date
    let title: String
    let totalDuration: TimeInterval
    let sessions: [WorkSession]
}
