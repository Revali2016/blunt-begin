import Foundation
import SwiftData

/// 计划任务集：用于对计划任务进行分组管理
@Model
final class PlanGroup {
    var id: UUID
    var name: String
    var sortOrder: Int
    var color: String     // hex 颜色值，不含 #

    init(name: String, color: String = "54A0FF", sortOrder: Int = 0) {
        self.id = UUID()
        self.name = name
        self.color = color
        self.sortOrder = sortOrder
    }
}
