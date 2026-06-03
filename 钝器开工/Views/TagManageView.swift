import SwiftUI
import SwiftData

/// 标签管理：列表展示所有标签，支持新增和删除（预设不可删）
struct TagManageView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \Tag.sortOrder) private var tags: [Tag]

    @State private var showAddAlert = false
    @State private var newTagName = ""

    // 预设颜色池，新增标签时随机分配
    private let colorPool = [
        "E74C3C", "3498DB", "2ECC71", "F39C12", "9B59B6", "1ABC9C",
        "E91E63", "00BCD4", "FF5722", "607D8B"
    ]

    var body: some View {
        List {
            ForEach(tags) { tag in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color(hex: tag.color))
                        .frame(width: 18, height: 18)

                    Text(displayName(for: tag))
                        .font(.appFont(.body, useSerif: lm.useSerifFont))

                    Spacer()

                    if tag.isPreset {
                        Text(lm.localized("预设"))
                            .font(.appFont(.caption, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(lm.secondaryTextColor.opacity(0.12))
                            .clipShape(Capsule())
                    }
                }
                .padding(.vertical, 2)
            }
            .onDelete { indexSet in
                for idx in indexSet where !tags[idx].isPreset {
                    modelContext.delete(tags[idx])
                }
                try? modelContext.save()
            }
        }
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
        .navigationTitle(lm.localized("标签管理"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showAddAlert = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
        .alert(lm.localized("添加标签"), isPresented: $showAddAlert) {
            TextField(lm.localized("请输入标签名称"), text: $newTagName)
            Button(lm.localized("取消"), role: .cancel) { newTagName = "" }
            Button(lm.localized("添加")) { addTag() }
        }
    }

    private func displayName(for tag: Tag) -> String {
        lm.currentLanguage == "zh" ? tag.name : tag.nameEn
    }

    private func addTag() {
        let name = newTagName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let maxOrder = (tags.map(\.sortOrder).max() ?? 0) + 1
        let color = colorPool.randomElement() ?? "95A5A6"
        let tag = Tag(name: name, nameEn: name, color: color, sortOrder: maxOrder, isPreset: false)
        modelContext.insert(tag)
        try? modelContext.save()
        newTagName = ""
    }
}
