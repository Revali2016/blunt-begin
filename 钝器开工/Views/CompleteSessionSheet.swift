import SwiftUI
import SwiftData

/// 完成归类弹窗：可选标签或跳过，也可「继续开工」直接开始下一任务
struct CompleteSessionSheet: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.dismiss) private var dismiss

    @Query(sort: \Tag.sortOrder) private var tags: [Tag]
    @Query(sort: \TagFolder.sortOrder) private var folders: [TagFolder]

    let onComplete: (String?, String?) -> Void  // (tagName, note)
    let onContinue: (() -> Void)?

    @State private var selectedTag: String? = nil
    @State private var note = ""
    @State private var wisdom: String = Self.wisdomQuotes.randomElement()!

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 12), count: 4)

    /// 标签按文件夹分组
    private var groupedTags: [(folder: TagFolder?, tags: [Tag])] {
        var groups: [(TagFolder?, [Tag])] = []
        for folder in folders {
            let t = tags.filter { $0.folderId == folder.id }
            if !t.isEmpty {
                groups.append((folder, t))
            }
        }
        // 未归类的标签
        let unassigned = tags.filter { $0.folderId == nil }
        if !unassigned.isEmpty {
            groups.append((nil, unassigned))
        }
        return groups
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Text(lm.localized("这个属于？"))
                    .font(.appFont(.title2, useSerif: lm.useSerifFont))
                    .foregroundColor(lm.textColor)
                    .padding(.top, 20)
                    .padding(.bottom, 12)

                // 标签区域（可滚动）
                ScrollView {
                    VStack(spacing: 16) {
                        ForEach(groupedTags.indices, id: \.self) { index in
                            let group = groupedTags[index]
                            VStack(alignment: .leading, spacing: 8) {
                                // 文件夹名称标题
                                if let folder = group.folder {
                                    Text(folderName(folder))
                                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                                        .foregroundColor(lm.secondaryTextColor)
                                        .padding(.horizontal, 4)
                                }

                                LazyVGrid(columns: columns, spacing: 12) {
                                    ForEach(group.tags) { tag in
                                        Button {
                                            selectedTag = (selectedTag == tag.name) ? nil : tag.name
                                        } label: {
                                            VStack(spacing: 8) {
                                                Circle()
                                                    .fill(Color(hex: tag.color))
                                                    .frame(width: 40, height: 40)
                                                    .overlay(
                                                        selectedTag == tag.name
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
                                                selectedTag == tag.name
                                                    ? RoundedRectangle(cornerRadius: 12)
                                                        .stroke(lm.primaryColor, lineWidth: 2)
                                                    : nil
                                            )
                                        }
                                    }
                                }
                            }
                        }

                        // ── 备注 ──
                        TextField("记一句复盘…", text: $note, axis: .vertical)
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .textFieldStyle(.plain)
                            .padding()
                            .background(lm.cardBackgroundColor)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                            .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
                            .lineLimit(2...5)
                    }
                    .padding(.horizontal, 20)
                }

                // 底部按钮区
                VStack(spacing: 4) {
                    if let onContinue = onContinue {
                        Button {
                            onComplete(selectedTag, trimmedNote)
                            dismiss()
                            onContinue()
                        } label: {
                            Label(lm.localized("继续开工"), systemImage: "arrow.clockwise")
                                .font(.appFont(.body, useSerif: lm.useSerifFont))
                                .foregroundColor(lm.primaryColor)
                        }
                        .padding(.bottom, 4)
                    }

                    Button {
                        onComplete(nil, trimmedNote)
                        dismiss()
                    } label: {
                        Text(lm.localized("跳过，直接完成"))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                    }

                    Text(wisdom)
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.primaryColor.opacity(0.7))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                        .padding(.bottom, 20)
                }
                .padding(.top, 8)
            }
            .background(lm.backgroundColor)
        }
    }

    /// 心法池：每次弹出随机选一条
    private static let wisdomQuotes = [
        "慢在准备，败在完美",
        "快在行动，成在迭代",
        "完成永远优于完美",
        "钝器是开局的勇气，磨刀是长期的实力",
        "万事不求开局精，只求日日有精进",
        "粗糙开局 → 暴露问题 → 针对性优化 → 趋于完美",
        "没有行动，就没有真正的优化方向",
    ]

    private func folderName(_ folder: TagFolder) -> String {
        lm.currentLanguage == "zh" ? folder.name : folder.nameEn
    }

    /// 根据当前语言返回标签显示名
    private func displayName(for tag: Tag) -> String {
        lm.currentLanguage == "zh" ? tag.name : tag.nameEn
    }

    /// trim 后的 note，空字符串视为 nil
    private var trimmedNote: String? {
        let t = note.trimmingCharacters(in: .whitespaces)
        return t.isEmpty ? nil : t
    }
}
