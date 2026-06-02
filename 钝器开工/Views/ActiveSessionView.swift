import SwiftUI
import SwiftData
import Combine

/// 专注模式：全屏计时器 + 暂停/继续 + 完成按钮
struct ActiveSessionView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    var session: WorkSession
    @Binding var pendingNewSession: Bool
    var onComplete: (() -> Void)?

    @Query(sort: \Tag.sortOrder) private var tags: [Tag]

    @State private var isPaused = false
    @State private var elapsedSeconds: TimeInterval = 0
    @State private var pauseStartTime: Date?
    @State private var totalPausedDuration: TimeInterval = 0
    @State private var showCompleteSheet = false
    @State private var showTagPicker = false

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

                // 复工后标签显示/修改（仅复工后出现）
                if session.wasResumed {
                    tagBar
                }

                // 大号计时器 MM:SS / H:MM:SS
                Text(formatDuration(elapsedSeconds))
                    .font(.appFont(size: 72, weight: .thin, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.primaryColor)
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Spacer()

                // 暂停状态提示
                if isPaused {
                    Image(systemName: "pause.circle.fill")
                        .font(.system(size: 44))
                        .foregroundColor(lm.primaryColor)
                        .symbolRenderingMode(.hierarchical)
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
                        if session.wasResumed {
                            // 复工后的任务直接完成，跳过标签选择
                            session.endTime = Date()
                            try? modelContext.save()
                            updateStreak()
                            onComplete?()
                        } else {
                            showCompleteSheet = true
                        }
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
                    onComplete?()
                }
            )
        }
        .sheet(isPresented: $showTagPicker) {
            tagPickerSheet
        }
    }

    // MARK: - 复工标签栏

    /// 当前标签对应的颜色
    private var currentTagColor: Color? {
        guard let name = session.tagName else { return nil }
        return tags.first(where: { $0.name == name }).map { Color(hex: $0.color) }
    }

    /// 当前标签本地化显示名
    private var currentTagDisplayName: String? {
        guard let name = session.tagName else { return nil }
        guard let tag = tags.first(where: { $0.name == name }) else { return name }
        return tag.localizedName(for: lm.currentLanguage)
    }

    private var tagBar: some View {
        Button {
            showTagPicker = true
        } label: {
            HStack(spacing: 6) {
                if let displayName = currentTagDisplayName {
                    Circle()
                        .fill(currentTagColor ?? lm.primaryColor)
                        .frame(width: 10, height: 10)
                    Text(displayName)
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                    Image(systemName: "pencil")
                        .font(.caption2)
                } else {
                    Image(systemName: "tag")
                        .font(.caption)
                    Text(lm.localized("添加标签"))
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                }
            }
            .foregroundColor(lm.primaryColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(lm.primaryColor.opacity(0.1))
            .clipShape(Capsule())
            .overlay(
                Capsule().stroke(lm.primaryColor.opacity(0.25), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.top, -12)
    }

    // MARK: - 标签选择器

    private var tagPickerSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text(lm.localized("选择标签"))
                    .font(.appFont(.title3, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.textColor)
                    .padding(.top, 20)
                    .padding(.bottom, 12)

                ScrollView {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                        // 清除标签按钮
                        Button {
                            session.tagName = nil
                            try? modelContext.save()
                            showTagPicker = false
                        } label: {
                            VStack(spacing: 8) {
                                ZStack {
                                    Circle()
                                        .stroke(lm.secondaryTextColor, lineWidth: 2)
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "xmark")
                                        .font(.caption)
                                        .foregroundColor(lm.secondaryTextColor)
                                }
                                Text(lm.localized("无标签"))
                                    .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                                    .foregroundColor(lm.textColor)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(lm.cardBackgroundColor)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
                        }
                        .buttonStyle(.plain)

                        ForEach(tags) { tag in
                            Button {
                                session.tagName = tag.name
                                try? modelContext.save()
                                showTagPicker = false
                            } label: {
                                VStack(spacing: 8) {
                                    Circle()
                                        .fill(Color(hex: tag.color))
                                        .frame(width: 40, height: 40)
                                        .overlay(
                                            session.tagName == tag.name
                                                ? Circle().stroke(lm.primaryColor, lineWidth: 3)
                                                : nil
                                        )
                                    Text(displayName(for: tag))
                                        .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                                        .foregroundColor(lm.textColor)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.7)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(lm.cardBackgroundColor)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
                                .overlay(
                                    session.tagName == tag.name
                                        ? RoundedRectangle(cornerRadius: 12)
                                            .stroke(lm.primaryColor, lineWidth: 2)
                                        : nil
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                Button {
                    showTagPicker = false
                } label: {
                    Text(lm.localized("取消"))
                        .font(.appFont(.body, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)
                }
                .padding(.vertical, 16)
            }
            .background(lm.backgroundColor)
        }
    }

    private func displayName(for tag: Tag) -> String {
        tag.localizedName(for: lm.currentLanguage)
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
