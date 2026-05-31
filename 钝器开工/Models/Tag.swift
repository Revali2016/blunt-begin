import Foundation
import SwiftData

/// 标签模型：用于分类工作时段，支持预设和用户自定义
@Model
final class Tag {
    var id: UUID
    var name: String         // 中文名
    var nameEn: String       // 英文名
    var color: String        // hex 颜色值，不含 #
    var sortOrder: Int       // 排序权重，越小越靠前
    var isPreset: Bool       // 是否预设标签（预设不可删除）

    init(name: String, nameEn: String, color: String, sortOrder: Int, isPreset: Bool) {
        self.id = UUID()
        self.name = name
        self.nameEn = nameEn
        self.color = color
        self.sortOrder = sortOrder
        self.isPreset = isPreset
    }
}
