import SwiftUI
import SwiftData

/// 计划页：任务集分组 + 滑动操作（置顶/归档/删除）
struct PlanView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \PlanItem.sortOrder) private var allItems: [PlanItem]
    @Query(sort: \PlanGroup.sortOrder) private var groups: [PlanGroup]

    @State private var selectedGroupID: UUID? = nil  // nil = 所有任务
    @State private var showAddSheet = false
    @State private var showAddGroupAlert = false
    @State private var newGroupName = ""

    // 筛选：仅未归档 + 按选中分组过滤 + 置顶优先
    private var filteredItems: [PlanItem] {
        allItems
            .filter { !$0.isArchived }
            .filter {
                guard let gid = selectedGroupID else { return true }
                return $0.groupID == gid
            }
            .sorted { a, b in
                if a.isPinned != b.isPinned { return a.isPinned }
                return a.sortOrder < b.sortOrder
            }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // 分组导航栏
                groupPillsView

                // 任务列表
                if filteredItems.isEmpty {
                    emptyState
                } else {
                    taskList
                }
            }
            .background(lm.backgroundColor)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(lm.localized("计划"))
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 4) {
                        // 新建任务集
                        Button {
                            showAddGroupAlert = true
                        } label: {
                            Image(systemName: "folder.badge.plus")
                                .foregroundColor(lm.primaryColor)
                        }

                        // 新建任务
                        Button {
                            showAddSheet = true
                        } label: {
                            Image(systemName: "plus")
                                .foregroundColor(lm.primaryColor)
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                addPlanSheet
            }
            .alert(lm.localized("新建任务集"), isPresented: $showAddGroupAlert) {
                TextField(lm.localized("任务集名称"), text: $newGroupName)
                Button(lm.localized("取消"), role: .cancel) { newGroupName = "" }
                Button(lm.localized("添加")) {
                    let t = newGroupName.trimmingCharacters(in: .whitespaces)
                    if !t.isEmpty {
                        let group = PlanGroup(name: t, sortOrder: groups.count)
                        modelContext.insert(group)
                        try? modelContext.save()
                        newGroupName = ""
                    }
                }
            }
        }
    }

    // MARK: - 分组导航

    private var groupPillsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                // 所有任务
                Button {
                    selectedGroupID = nil
                } label: {
                    Text(lm.localized("所有任务"))
                        .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                        .fontWeight(selectedGroupID == nil ? .semibold : .regular)
                        .foregroundColor(selectedGroupID == nil ? lm.buttonTextColor : lm.textColor)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(selectedGroupID == nil ? lm.primaryColor : lm.cardBackgroundColor)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)

                ForEach(groups) { group in
                    Button {
                        selectedGroupID = group.id
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(Color(hex: group.color))
                                .frame(width: 8, height: 8)
                            Text(group.name)
                                .font(.appFont(.subheadline, useSerif: lm.useSerifFont))
                                .fontWeight(selectedGroupID == group.id ? .semibold : .regular)
                        }
                        .foregroundColor(selectedGroupID == group.id ? lm.buttonTextColor : lm.textColor)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(selectedGroupID == group.id ? lm.primaryColor : lm.cardBackgroundColor)
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(lm.localized("删除"), role: .destructive) {
                            modelContext.delete(group)
                            if selectedGroupID == group.id { selectedGroupID = nil }
                            try? modelContext.save()
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
        }
        .background(lm.backgroundColor)
    }

    // MARK: - 任务列表（带滑动操作）

    private var taskList: some View {
        List {
            ForEach(filteredItems) { item in
                planRow(item)
                    .listRowInsets(EdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .swipeActions(edge: .leading) {
                        Button {
                            pinItem(item)
                        } label: {
                            Label(lm.localized("置顶"), systemImage: "pin")
                        }
                        .tint(.blue)
                    }
                    .swipeActions(edge: .trailing) {
                        Button(role: .destructive) {
                            deleteItem(item)
                        } label: {
                            Label(lm.localized("删除"), systemImage: "trash")
                        }
                        .tint(.red)
                        Button {
                            archiveItem(item)
                        } label: {
                            Label(lm.localized("归档"), systemImage: "archivebox")
                        }
                        .tint(.gray)
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
    }

    // MARK: - 任务行（卡片样式）

    private func planRow(_ item: PlanItem) -> some View {
        HStack(spacing: 12) {
            // 置顶图标
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.caption2)
                    .foregroundColor(lm.primaryColor)
            }

            // 完成状态勾选
            Button {
                item.isCompleted.toggle()
                try? modelContext.save()
            } label: {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(item.isCompleted ? lm.primaryColor : lm.secondaryTextColor)
            }
            .buttonStyle(.plain)

            // 标题 + 分组标签
            VStack(alignment: .leading, spacing: 4) {
                Text(item.title)
                    .font(.appFont(.body, useSerif: lm.useSerifFont))
                    .foregroundColor(item.isCompleted ? lm.secondaryTextColor : lm.textColor)
                    .strikethrough(item.isCompleted)

                if let gid = item.groupID, let group = groups.first(where: { $0.id == gid }) {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color(hex: group.color))
                            .frame(width: 6, height: 6)
                        Text(group.name)
                            .font(.appFont(.caption2, useSerif: lm.useSerifFont))
                            .foregroundColor(lm.secondaryTextColor)
                    }
                }
            }

            Spacer()
        }
        .padding(14)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
    }

    // MARK: - 操作

    private func pinItem(_ item: PlanItem) {
        item.isPinned.toggle()
        if item.isPinned {
            // 置顶到最前（仅基于已可见项，排除已归档）
            let minOrder = (filteredItems.filter { $0.isPinned }.min(by: { $0.sortOrder < $1.sortOrder })?.sortOrder ?? 0) - 1
            item.sortOrder = min(minOrder, 0)
        }
        try? modelContext.save()
    }

    private func archiveItem(_ item: PlanItem) {
        item.isArchived = true
        try? modelContext.save()
    }

    private func deleteItem(_ item: PlanItem) {
        modelContext.delete(item)
        try? modelContext.save()
    }

    // MARK: - 空状态

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "list.bullet.clipboard")
                .font(.system(size: 44))
                .foregroundColor(lm.primaryColor.opacity(0.35))
            Text(lm.localized("还没有计划"))
                .font(.appFont(.body, useSerif: lm.useSerifFont))
                .foregroundColor(lm.secondaryTextColor)
            Text(lm.localized("提前规划任务，开工前查看清单"))
                .font(.appFont(.caption, useSerif: lm.useSerifFont))
                .foregroundColor(lm.secondaryTextColor.opacity(0.7))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(lm.backgroundColor)
    }

    // MARK: - 添加任务弹窗

    private var addPlanSheet: some View {
        AddPlanSheet(selectedGroupID: selectedGroupID, groups: groups) { title, groupID in
            let newItem = PlanItem(title: title, groupID: groupID, sortOrder: allItems.count)
            modelContext.insert(newItem)
            try? modelContext.save()
            showAddSheet = false
        }
    }
}

// MARK: - 添加计划弹窗

private struct AddPlanSheet: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.dismiss) private var dismiss

    let selectedGroupID: UUID?
    let groups: [PlanGroup]
    let onAdd: (String, UUID?) -> Void

    @State private var title = ""
    @State private var selectedGroup: UUID?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextField(lm.localized("输入任务…"), text: $title, axis: .vertical)
                    .font(.appFont(.body, useSerif: lm.useSerifFont))
                    .textFieldStyle(.plain)
                    .padding()
                    .background(lm.cardBackgroundColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(20)
                    .lineLimit(2...5)

                if !groups.isEmpty {
                    // 分组选择
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            Button {
                                selectedGroup = nil
                            } label: {
                                Text(lm.localized("所有任务"))
                                    .font(.appFont(.caption, useSerif: lm.useSerifFont))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedGroup == nil ? lm.primaryColor : lm.cardBackgroundColor)
                                    .foregroundColor(selectedGroup == nil ? lm.buttonTextColor : lm.textColor)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)

                            ForEach(groups) { group in
                                Button {
                                    selectedGroup = group.id
                                } label: {
                                    HStack(spacing: 4) {
                                        Circle()
                                            .fill(Color(hex: group.color))
                                            .frame(width: 6, height: 6)
                                        Text(group.name)
                                            .font(.appFont(.caption, useSerif: lm.useSerifFont))
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(selectedGroup == group.id ? lm.primaryColor : lm.cardBackgroundColor)
                                    .foregroundColor(selectedGroup == group.id ? lm.buttonTextColor : lm.textColor)
                                    .clipShape(Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 20)
                    }
                }

                Spacer()
            }
            .background(lm.backgroundColor)
            .navigationTitle(lm.localized("添加计划"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(lm.localized("取消")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(lm.localized("添加")) {
                        let t = title.trimmingCharacters(in: .whitespaces)
                        guard !t.isEmpty else { return }
                        onAdd(t, selectedGroup)
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
