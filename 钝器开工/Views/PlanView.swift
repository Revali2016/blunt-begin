import SwiftUI
import SwiftData

/// 计划页：任务夹选择 → 任务列表（两级导航）
struct PlanView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \PlanGroup.sortOrder) private var groups: [PlanGroup]
    @Query(sort: \PlanItem.sortOrder) private var allItems: [PlanItem]

    @State private var navPath: [UUID] = []
    @State private var showAddFolder = false
    @State private var newFolderName = ""
    @State private var configGroup: PlanGroup?
    @State private var didInitialSetup = false

    var body: some View {
        NavigationStack(path: $navPath) {
            folderListView
                .navigationDestination(for: UUID.self) { groupID in
                    PlanTaskListView(groupID: groupID)
                }
        }
        .onAppear {
            ensureDefaultFolder()
        }
        .sheet(item: $configGroup) { group in
            FolderConfigSheet(group: group)
        }
    }

    // MARK: - 默认任务夹

    private func ensureDefaultFolder() {
        guard !didInitialSetup else { return }
        didInitialSetup = true

        if groups.isEmpty {
            let defaultGroup = PlanGroup(name: lm.localized("默认"), sortOrder: 0)
            modelContext.insert(defaultGroup)
            try? modelContext.save()
            // 用刚创建的 ID 导航（@Query 可能还没刷新）
            DispatchQueue.main.async {
                if navPath.isEmpty {
                    navPath.append(defaultGroup.id)
                }
            }
        } else {
            DispatchQueue.main.async {
                if navPath.isEmpty, let first = groups.first {
                    navPath.append(first.id)
                }
            }
        }
    }

    // MARK: - 任务夹列表

    private var folderListView: some View {
        List {
            ForEach(groups) { group in
                NavigationLink(value: group.id) {
                    folderRow(group)
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .contextMenu {
                    Button {
                        configGroup = group
                    } label: {
                        Label(lm.localized("编辑"), systemImage: "pencil")
                    }

                    if groups.count > 1 {
                        Button(role: .destructive) {
                            modelContext.delete(group)
                            try? modelContext.save()
                        } label: {
                            Label(lm.localized("删除"), systemImage: "trash")
                        }
                    }
                }
            }
            .onDelete { indexSet in
                for index in indexSet where groups.count > 1 {
                    modelContext.delete(groups[index])
                }
                try? modelContext.save()
            }

            // 新建任务夹按钮
            Button {
                showAddFolder = true
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                        .foregroundColor(lm.primaryColor)
                    Text(lm.localized("新建任务夹"))
                        .font(.appFont(.body, useSerif: lm.useSerifFont))
                        .foregroundColor(lm.primaryColor)
                }
                .padding(.vertical, 8)
            }
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(lm.localized("计划"))
                    .font(.appFont(.headline, useSerif: lm.useSerifFont))
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showAddFolder = true
                } label: {
                    Image(systemName: "folder.badge.plus")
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
    }

    private func folderRow(_ group: PlanGroup) -> some View {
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
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.04), radius: 2, y: 1)
    }
}

// MARK: - 任务夹内任务列表

private struct PlanTaskListView: View {
    @Environment(LocalizationManager.self) var lm
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \PlanGroup.sortOrder) private var groups: [PlanGroup]
    @Query(sort: \PlanItem.sortOrder) private var allItems: [PlanItem]

    let groupID: UUID

    @State private var showAddSheet = false
    @State private var showConfig = false
    @State private var showArchivePicker = false
    @State private var itemToArchive: PlanItem?

    private var group: PlanGroup? {
        groups.first { $0.id == groupID }
    }

    private var items: [PlanItem] {
        allItems
            .filter { $0.groupID == groupID && !$0.isArchived }
            .sorted { a, b in
                if a.isPinned != b.isPinned { return a.isPinned }
                return a.sortOrder < b.sortOrder
            }
    }

    var body: some View {
        Group {
            if items.isEmpty {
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
                Text(group?.name ?? "")
                    .font(.appFont(.headline, useSerif: lm.useSerifFont))
            }
            ToolbarItem(placement: .topBarTrailing) {
                HStack(spacing: 20) {
                    Button {
                        showConfig = true
                    } label: {
                        Image(systemName: "gearshape")
                            .foregroundColor(lm.primaryColor)
                    }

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
            addTaskSheet
        }
        .sheet(isPresented: $showConfig) {
            if let g = group {
                FolderConfigSheet(group: g)
            }
        }
        .sheet(isPresented: $showArchivePicker) {
            archiveFolderPicker
        }
    }

    // MARK: - 任务列表

    private var taskList: some View {
        List {
            ForEach(items) { item in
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
                            itemToArchive = item
                            showArchivePicker = true
                        } label: {
                            Label(lm.localized("移动到…"), systemImage: "arrow.right.doc")
                        }
                        .tint(.gray)
                    }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(lm.backgroundColor)
    }

    // MARK: - 任务行

    private func planRow(_ item: PlanItem) -> some View {
        HStack(spacing: 12) {
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.caption2)
                    .foregroundColor(lm.primaryColor)
            }

            Button {
                item.isCompleted.toggle()
                try? modelContext.save()
            } label: {
                Image(systemName: item.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundColor(item.isCompleted ? lm.primaryColor : lm.secondaryTextColor)
            }
            .buttonStyle(.plain)

            Text(item.title)
                .font(.appFont(.body, useSerif: lm.useSerifFont))
                .foregroundColor(item.isCompleted ? lm.secondaryTextColor : lm.textColor)
                .strikethrough(item.isCompleted)

            Spacer()
        }
        .padding(14)
        .background(lm.cardBackgroundColor)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.06), radius: 4, y: 2)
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

    // MARK: - 操作

    private func pinItem(_ item: PlanItem) {
        item.isPinned.toggle()
        if item.isPinned {
            let minOrder = (items.filter { $0.isPinned }.min(by: { $0.sortOrder < $1.sortOrder })?.sortOrder ?? 0) - 1
            item.sortOrder = min(minOrder, 0)
        }
        try? modelContext.save()
    }

    private func archiveItem(_ item: PlanItem, to targetGroupID: UUID?) {
        item.groupID = targetGroupID
        try? modelContext.save()
    }

    // MARK: - 移动到文件夹选择

    private var archiveFolderPicker: some View {
        NavigationStack {
            List {
                // 移出所有文件夹
                Button {
                    if let item = itemToArchive {
                        item.groupID = nil
                        try? modelContext.save()
                    }
                    showArchivePicker = false
                    itemToArchive = nil
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: "square.dashed")
                            .font(.title3)
                            .foregroundColor(lm.secondaryTextColor)
                            .frame(width: 24)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(lm.localized("移出文件夹"))
                                .font(.appFont(.body, useSerif: lm.useSerifFont))
                                .foregroundColor(lm.textColor)
                            Text(lm.localized("任务移出所有文件夹，不归属于任何任务夹"))
                                .font(.appFont(.caption, useSerif: lm.useSerifFont))
                                .foregroundColor(lm.secondaryTextColor)
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.clear)

                // 各任务夹
                ForEach(groups) { group in
                    Button {
                        if let item = itemToArchive {
                            archiveItem(item, to: group.id)
                        }
                        showArchivePicker = false
                        itemToArchive = nil
                    } label: {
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
                                .foregroundColor(lm.secondaryTextColor.opacity(0.3))
                        }
                        .padding(.vertical, 4)
                    }
                    .listRowBackground(Color.clear)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(lm.backgroundColor)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(lm.localized("移动到任务夹"))
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(lm.localized("取消")) {
                        showArchivePicker = false
                        itemToArchive = nil
                    }
                    .foregroundColor(lm.primaryColor)
                }
            }
        }
    }

    private func deleteItem(_ item: PlanItem) {
        modelContext.delete(item)
        try? modelContext.save()
    }

    // MARK: - 添加任务弹窗

    @State private var newTaskTitle = ""

    private var addTaskSheet: some View {
        NavigationStack {
            VStack(spacing: 0) {
                TextField(lm.localized("输入任务…"), text: $newTaskTitle, axis: .vertical)
                    .font(.appFont(.body, useSerif: lm.useSerifFont))
                    .textFieldStyle(.plain)
                    .padding()
                    .background(lm.cardBackgroundColor)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .padding(20)
                    .lineLimit(2...5)

                Spacer()
            }
            .background(lm.backgroundColor)
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(lm.localized("添加计划"))
                        .font(.appFont(.headline, useSerif: lm.useSerifFont))
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(lm.localized("取消")) {
                        newTaskTitle = ""
                        showAddSheet = false
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(lm.localized("添加")) {
                        let t = newTaskTitle.trimmingCharacters(in: .whitespaces)
                        guard !t.isEmpty else { return }
                        let newItem = PlanItem(title: t, groupID: groupID, sortOrder: allItems.count)
                        modelContext.insert(newItem)
                        try? modelContext.save()
                        newTaskTitle = ""
                        showAddSheet = false
                    }
                    .disabled(newTaskTitle.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}
