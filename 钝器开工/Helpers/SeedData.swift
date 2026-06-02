import Foundation
import SwiftData

/// 预设标签夹 + 标签数据：首次启动时将预设数据写入数据库
enum SeedData {

    /// 预设标签夹定义（只存储名称和排序，ID 在 seed 时生成）
    static let presetFolders: [(name: String, nameEn: String, sortOrder: Int, nameJa: String?, nameKo: String?)] = [
        ("学习力", "Learning",   0, "学習",   "학습"),
        ("创作力", "Creation",   1, "創作",   "창작"),
        ("行动力", "Action",     2, "行動",   "행동"),
        ("生活力", "Lifestyle",  3, "生活",   "생활"),
        ("工作力", "Work",       4, "仕事",   "업무"),
        ("通用",   "General",    5, "一般",   "일반"),
    ]

    /// 预设标签定义：name, nameEn, color, sortOrder, folderIndex, nameJa?, nameKo?
    static let presetTags: [(name: String, nameEn: String, color: String, sortOrder: Int, folderIndex: Int, nameJa: String?, nameKo: String?)] = [
        // 学习力 (0)
        ("学习",   "Study",        "4A90D9", 0, 0, "勉強",   "공부"),
        ("阅读",   "Reading",      "8E44AD", 1, 0, "読書",   "독서"),
        ("语言",   "Language",     "F39C12", 2, 0, "言語",   "언어"),
        // 创作力 (1)
        ("写作",   "Writing",      "E67E22", 0, 1, "執筆",   "작문"),
        ("编程",   "Coding",       "2C3E50", 1, 1, "プログラミング", "코딩"),
        ("设计",   "Design",       "1ABC9C", 2, 1, "デザイン", "디자인"),
        ("绘画",   "Drawing",      "E91E63", 3, 1, "絵画",   "그림"),
        // 行动力 (2)
        ("运动",   "Sports",       "27AE60", 0, 2, "運動",   "운동"),
        ("专注",   "Focus",        "3498DB", 1, 2, "集中",   "집중"),
        ("冥想",   "Meditation",   "9B59B6", 2, 2, "瞑想",   "명상"),
        // 生活力 (3)
        ("练字",   "Calligraphy",  "D35400", 0, 3, "習字",   "서예"),
        ("音乐",   "Music",        "FF5722", 1, 3, "音楽",   "음악"),
        ("家务",   "Chores",       "607D8B", 2, 3, "家事",   "집안일"),
        ("社交",   "Social",       "00BCD4", 3, 3, "交流",   "사교"),
        // 工作力 (4)
        ("工作",   "Work",         "54A0FF", 0, 4, "仕事",   "업무"),
        ("会议",   "Meeting",      "FF9F43", 1, 4, "会議",   "회의"),
        ("复盘",   "Review",       "1DD1A1", 2, 4, "振り返り", "회고"),
        ("理财",   "Finance",      "CA8A4C", 3, 4, "資産管理", "재테크"),
        // 通用 (5)
        ("其他",   "Other",        "95A5A6", 0, 5, "その他", "기타"),
    ]

    /// 在标签表为空时写入预设数据（标签夹 → 标签）
    static func seedIfNeeded(modelContext: ModelContext) {
        // 检查是否已 seed（看是否有标签夹）
        let folderCount = (try? modelContext.fetchCount(FetchDescriptor<TagFolder>())) ?? 0
        guard folderCount == 0 else { return }

        // 清理遗留标签：定向越野（此前已从预设移除）
        if let oldTags = try? modelContext.fetch(FetchDescriptor<Tag>()),
           let target = oldTags.first(where: { $0.name == "定向越野" }) {
            modelContext.delete(target)
            try? modelContext.save()
        }

        // 插入标签夹
        var folderIDs: [UUID] = []
        for item in presetFolders {
            let folder = TagFolder(
                name: item.name,
                nameEn: item.nameEn,
                sortOrder: item.sortOrder,
                isPreset: true,
                nameJa: item.nameJa,
                nameKo: item.nameKo
            )
            modelContext.insert(folder)
            folderIDs.append(folder.id)
        }
        try? modelContext.save()

        // 插入标签（引用标签夹 ID）
        for item in presetTags {
            let tag = Tag(
                name: item.name,
                nameEn: item.nameEn,
                color: item.color,
                sortOrder: item.sortOrder,
                isPreset: true,
                folderId: folderIDs[item.folderIndex],
                nameJa: item.nameJa,
                nameKo: item.nameKo
            )
            modelContext.insert(tag)
        }
        try? modelContext.save()
    }
}
