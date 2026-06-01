import SwiftUI
import SwiftData

/// 标签管理：列表展示所有标签，支持新建、编辑、删除（预设不可删）
struct TagManageView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Tag.sortOrder) private var tags: [Tag]

    @State private var showForm = false
    @State private var formMode: TagFormMode = .create

    // 删除确认
    @State private var tagToDelete: Tag?
    @State private var showDeleteAlert = false

    var body: some View {
        List {
            ForEach(tags) { tag in
                Button {
                    formMode = .edit(tag)
                    showForm = true
                } label: {
                    HStack(spacing: 12) {
                        Circle()
                            .fill(Color(hex: tag.color))
                            .frame(width: 18, height: 18)

                        Text(displayName(for: tag))
                            .font(.appFont(.body, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.textColor)

                        Spacer()

                        if tag.isPreset {
                            Text(lm.localized("预设"))
                                .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                                .foregroundColor(lm.secondaryTextColor)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(lm.secondaryTextColor.opacity(0.12))
                                .clipShape(Capsule())
                        }

                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundColor(lm.secondaryTextColor.opacity(0.4))
                    }
                    .padding(.vertical, 2)
                }
                .buttonStyle(.plain)
                .swipeActions(edge: .trailing) {
                    if !tag.isPreset {
                        Button(role: .destructive) {
                            tagToDelete = tag
                            showDeleteAlert = true
                        } label: {
                            Text(lm.localized("删除"))
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
        .navigationTitle(lm.localized("标签管理"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    formMode = .create
                    showForm = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
        .sheet(isPresented: $showForm) {
            TagFormSheet(mode: formMode)
        }
        .alert(
            deleteTitle,
            isPresented: $showDeleteAlert
        ) {
            Button(lm.localized("取消"), role: .cancel) {
                tagToDelete = nil
            }
            Button(lm.localized("删除"), role: .destructive) {
                if let tag = tagToDelete {
                    modelContext.delete(tag)
                    try? modelContext.save()
                    tagToDelete = nil
                }
            }
        } message: {
            Text(lm.localized("关联的已完成会话不受影响"))
        }
    }

    // MARK: - Helpers

    private func displayName(for tag: Tag) -> String {
        lm.currentLanguage == "zh" ? tag.name : tag.nameEn
    }

    private var deleteTitle: String {
        let name = tagToDelete.map { displayName(for: $0) } ?? ""
        return "\(lm.localized("确定删除标签"))「\(name)」？"
    }
}
