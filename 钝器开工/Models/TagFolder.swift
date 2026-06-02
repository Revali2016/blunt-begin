import Foundation
import SwiftData

/// 标签夹模型：用于对标签进行分组管理
@Model
final class TagFolder {
    var id: UUID
    var name: String         // 中文名
    var nameEn: String       // 英文名
    var nameJa: String?      // 日文名（可选，兜底 nameEn）
    var nameKo: String?      // 韩文名（可选，兜底 nameEn）
    var sortOrder: Int       // 排序权重，越小越靠前
    var isPreset: Bool       // 是否预设标签夹（预设不可删除）

    init(name: String, nameEn: String, sortOrder: Int, isPreset: Bool, nameJa: String? = nil, nameKo: String? = nil) {
        self.id = UUID()
        self.name = name
        self.nameEn = nameEn
        self.nameJa = nameJa
        self.nameKo = nameKo
        self.sortOrder = sortOrder
        self.isPreset = isPreset
    }

    /// 根据当前语言返回本地化显示名
    func localizedName(for language: String) -> String {
        switch language {
        case "zh": return name
        case "ja": return nameJa ?? nameEn
        case "ko": return nameKo ?? nameEn
        default:   return nameEn
        }
    }
}
