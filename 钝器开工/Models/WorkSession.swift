import Foundation
import SwiftData

/// 工作时段模型：记录一次专注会话的开始、结束与分类
@Model
final class WorkSession {
    var id: UUID
    var title: String
    var startTime: Date
    var endTime: Date?       // nil 表示进行中
    var tagName: String?     // nil 表示未归类
    var note: String?
    var createdAt: Date
    var wasResumed: Bool = false  // 标记是否通过复工启动（用于跳过标签选择）

    /// 计算时长：已完成的用 endTime - startTime，进行中的用当前时间
    var duration: TimeInterval {
        guard let end = endTime else {
            return Date().timeIntervalSince(startTime)
        }
        return end.timeIntervalSince(startTime)
    }

    init(title: String) {
        self.id = UUID()
        self.title = title
        self.startTime = Date()
        self.endTime = nil
        self.tagName = nil
        self.note = nil
        self.createdAt = Date()
        self.wasResumed = false
    }
}
