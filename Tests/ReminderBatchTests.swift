import Foundation

@main
struct ReminderBatchTests {
    static func main() {
        let now = Date()
        let first = TodoItem(title: "早到", dueAt: now.addingTimeInterval(-30))
        let next = TodoItem(title: "后来到", dueAt: now.addingTimeInterval(-5))
        let merged = ReminderBatch.merge(pending: [next], activeIDs: [first.id], items: [first, next], now: now)
        precondition(merged.map(\.id) == [next.id, first.id], "新到期任务优先，旧任务保留")
        let completed = TodoItem(title: "已完成", dueAt: now.addingTimeInterval(-1), isDone: true)
        let filtered = ReminderBatch.merge(pending: [], activeIDs: [completed.id], items: [completed], now: now)
        precondition(filtered.isEmpty, "已完成事项不进入提醒")
        precondition(ReminderBatch.text(for: ["甲", "乙", "丙"]).contains("另有 1 项"), "多项任务显示剩余数量")
        print("ReminderBatchTests passed")
    }
}
