import SwiftUI
import SwiftData

/// 任务夹管理：列表展示所有任务夹，支持编辑名称和颜色、删除
struct PlanFolderManageView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \PlanGroup.sortOrder) private var groups: [PlanGroup]
    @Query(sort: \PlanItem.sortOrder) private var allItems: [PlanItem]

    @State private var showAddFolder = false
    @State private var newFolderName = ""
    @State private var showConfig: PlanGroup?

    var body: some View {
        List {
            ForEach(groups) { group in
                HStack(spacing: 12) {
                    Circle()
                        .fill(Color(hex: group.color))
                        .frame(width: 14, height: 14)

                    Text(group.name)
                        .font(.appFont(.body, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.textColor)

                    Spacer()

                    let count = allItems.filter { $0.groupID == group.id && !$0.isArchived }.count
                    Text("\(count) \(lm.localized("项"))")
                        .font(.appFont(.caption, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.secondaryTextColor)

                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundColor(lm.secondaryTextColor.opacity(0.4))
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
                .onTapGesture {
                    showConfig = group
                }
                .swipeActions(edge: .trailing) {
                    if groups.count > 1 {
                        Button(role: .destructive) {
                            modelContext.delete(group)
                            try? modelContext.save()
                        } label: {
                            Text(lm.localized("删除"))
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(lm.localized("任务夹管理"))
                    .font(.appFont(.headline, useSerif: lm.useSerifFont))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddFolder = true
                } label: {
                    Image(systemName: "plus")
                        .foregroundColor(lm.primaryColor)
                }
            }
        }
        .alert(lm.localized("新建任务夹"), isPresented: $showAddFolder) {
            TextField(lm.localized("任务夹名称"), text: $newFolderName)
            Button(lm.localized("取消"), role: .cancel) { newFolderName = "" }
            Button(lm.localized("添加")) {
                let t = newFolderName.trimmingCharacters(in: .whitespaces)
                if !t.isEmpty {
                    let group = PlanGroup(name: t, sortOrder: groups.count)
                    modelContext.insert(group)
                    try? modelContext.save()
                    newFolderName = ""
                }
            }
        }
        .sheet(item: $showConfig) { group in
            FolderConfigSheet(group: group)
        }
    }
}
