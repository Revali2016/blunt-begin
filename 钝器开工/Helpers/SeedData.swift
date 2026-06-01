import Foundation
import SwiftData

/// 预设标签夹 + 标签数据：首次启动时将预设数据写入数据库
enum SeedData {

    /// 预设标签夹定义（只存储名称和排序，ID 在 seed 时生成）
    static let presetFolders: [(name: String, nameEn: String, sortOrder: Int)] = [
        ("学习力", "Learning",   0),
        ("创作力", "Creation",   1),
        ("行动力", "Action",     2),
        ("生活力", "Lifestyle",  3),
        ("工作力", "Work",       4),
        ("通用",   "General",    5),
    ]

    /// 预设标签定义：name, nameEn, color, sortOrder, folderIndex（对应 presetFolders 下标）
    static let presetTags: [(name: String, nameEn: String, color: String, sortOrder: Int, folderIndex: Int)] = [
        // 学习力 (0)
        ("学习",   "Study",        "4A90D9", 0, 0),
        ("阅读",   "Reading",      "8E44AD", 1, 0),
        ("语言",   "Language",     "F39C12", 2, 0),
        // 创作力 (1)
        ("写作",   "Writing",      "E67E22", 0, 1),
        ("编程",   "Coding",       "2C3E50", 1, 1),
        ("设计",   "Design",       "1ABC9C", 2, 1),
        ("绘画",   "Drawing",      "E91E63", 3, 1),
        // 行动力 (2)
        ("运动",   "Sports",       "27AE60", 0, 2),
        ("专注",   "Focus",        "3498DB", 1, 2),
        ("冥想",   "Meditation",   "9B59B6", 2, 2),
        // 生活力 (3)
        ("练字",   "Calligraphy",  "D35400", 0, 3),
        ("音乐",   "Music",        "FF5722", 1, 3),
        ("家务",   "Chores",       "607D8B", 2, 3),
        ("社交",   "Social",       "00BCD4", 3, 3),
        // 工作力 (4)
        ("工作",   "Work",         "54A0FF", 0, 4),
        ("会议",   "Meeting",      "FF9F43", 1, 4),
        ("复盘",   "Review",       "1DD1A1", 2, 4),
        ("理财",   "Finance",      "CA8A4C", 3, 4),
        // 通用 (5)
        ("其他",   "Other",        "95A5A6", 0, 5),
    ]

    /// 在标签表为空时写入预设数据（标签夹 → 标签）
    static func seedIfNeeded(modelContext: ModelContext) {
        // 清理遗留标签：定向越野（此前已从预设移除）
        let allExistingTags = try? modelContext.fetch(FetchDescriptor<Tag>())
        if let oldTags = allExistingTags?.filter({ $0.name == "定向越野" }), !oldTags.isEmpty {
            for tag in oldTags { modelContext.delete(tag) }
            try? modelContext.save()
        }

        // 检查是否已 seed（看是否有标签夹）
        let folderCount = (try? modelContext.fetchCount(FetchDescriptor<TagFolder>())) ?? 0
        guard folderCount == 0 else { return }

        // 迁移旧数据：删除所有旧标签（升级到标签夹版本时）
        if let existingTags = try? modelContext.fetch(FetchDescriptor<Tag>()),
           !existingTags.isEmpty {
            for tag in existingTags { modelContext.delete(tag) }
        }
        try? modelContext.save()

        // 1) 插入标签夹
        var folderIDs: [UUID] = []
        for item in presetFolders {
            let folder = TagFolder(
                name: item.name,
                nameEn: item.nameEn,
                sortOrder: item.sortOrder,
                isPreset: true
            )
            modelContext.insert(folder)
            folderIDs.append(folder.id)
        }
        try? modelContext.save()

        // 2) 插入标签（引用标签夹 ID）
        for item in presetTags {
            let tag = Tag(
                name: item.name,
                nameEn: item.nameEn,
                color: item.color,
                sortOrder: item.sortOrder,
                isPreset: true,
                folderId: folderIDs[item.folderIndex]
            )
            modelContext.insert(tag)
        }
        try? modelContext.save()
    }
}
