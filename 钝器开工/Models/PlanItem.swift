import Foundation
import SwiftData

/// 计划任务模型：提前规划待办事项，开工前可查看
@Model
final class PlanItem {
    var id: UUID
    var title: String
    var isCompleted: Bool
    var isPinned: Bool
    var isArchived: Bool
    var sortOrder: Int
    var groupID: UUID?
    var createdAt: Date

    init(title: String, groupID: UUID? = nil, sortOrder: Int = 0) {
        self.id = UUID()
        self.title = title
        self.isCompleted = false
        self.isPinned = false
        self.isArchived = false
        self.sortOrder = sortOrder
        self.groupID = groupID
        self.createdAt = Date()
    }
}
