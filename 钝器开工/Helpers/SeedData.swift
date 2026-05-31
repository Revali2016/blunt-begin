import SwiftData

/// 预设标签数据：首次启动时将 8 个预设标签写入数据库
enum SeedData {

    static let presetTags: [(name: String, nameEn: String, color: String, sortOrder: Int)] = [
        ("学习",   "Study",         "4A90D9", 0),
        ("写作",   "Writing",       "E67E22", 1),
        ("运动",   "Sports",        "27AE60", 2),
        ("阅读",   "Reading",       "8E44AD", 3),
        ("编程",   "Coding",        "2C3E50", 4),
        ("练字",   "Calligraphy",   "D35400", 5),
        ("其他",   "Other",         "95A5A6", 6),
    ]

    /// 仅在标签表为空时写入预设数据
    static func seedIfNeeded(modelContext: ModelContext) {
        // 清理遗留标签：定向越野（此前已从预设移除）
        let allTags = try? modelContext.fetch(FetchDescriptor<Tag>())
        if let oldTags = allTags?.filter({ $0.name == "定向越野" }), !oldTags.isEmpty {
            for tag in oldTags { modelContext.delete(tag) }
            try? modelContext.save()  // 必须 save，否则删除不持久化（尤其当标签表非空时）
        }

        let descriptor = FetchDescriptor<Tag>()
        guard let existing = try? modelContext.fetch(descriptor), existing.isEmpty else {
            return
        }
        for item in presetTags {
            let tag = Tag(
                name: item.name,
                nameEn: item.nameEn,
                color: item.color,
                sortOrder: item.sortOrder,
                isPreset: true
            )
            modelContext.insert(tag)
        }
        try? modelContext.save()
    }
}
