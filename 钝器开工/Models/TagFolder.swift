import Foundation
import SwiftData

/// 标签夹模型：用于对标签进行分组管理
@Model
final class TagFolder {
    var id: UUID
    var name: String         // 中文名
    var nameEn: String       // 英文名
    var sortOrder: Int       // 排序权重，越小越靠前
    var isPreset: Bool       // 是否预设标签夹（预设不可删除）

    init(name: String, nameEn: String, sortOrder: Int, isPreset: Bool) {
        self.id = UUID()
        self.name = name
        self.nameEn = nameEn
        self.sortOrder = sortOrder
        self.isPreset = isPreset
    }
}
