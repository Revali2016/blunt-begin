import SwiftUI
import SwiftData

/// 历史记录：按日期分组（今天 / 昨天 / 更早），每组显示总时长与会话列表
struct HistoryView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \WorkSession.startTime, order: .reverse) private var allSessions: [WorkSession]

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

        // 使用 Date 作为分组 key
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
            return DateGroup(date: day, title: title, totalDuration: total,
                             sessions: sessions.sorted { $0.startTime > $1.startTime })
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
            .navigationTitle(lm.localized("历史"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(lm.localized("完成")) { dismiss() }
                        .foregroundColor(lm.primaryColor)
                }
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

    // MARK: - 列表

    private var listContent: some View {
        List {
            ForEach(groups, id: \.date) { group in
                Section {
                    // 当日总时长
                    HStack {
                        Text("\(lm.localized("总计")) · \(formatDuration(group.totalDuration))")
                            .font(.appFont(.caption, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.primaryColor)
                        Spacer()
                    }
                    .listRowBackground(Color.clear)

                    // 各会话
                    ForEach(group.sessions) { session in
                        sessionRow(session)
                    }
                } header: {
                    Text(group.title)
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.textColor)
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
    }

    // MARK: - 单条会话行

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
                if let tag = session.tagName {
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
        let completed = session.duration
        session.startTime = Date().addingTimeInterval(-completed)
        session.endTime = nil
        try? modelContext.save()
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
