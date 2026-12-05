import Foundation

enum ReminderBatch {
    // 新到期的事项优先；旧事项在气泡仍显示且尚未完成时保留。
    static func merge(pending: [TodoItem], activeIDs: [UUID], items: [TodoItem], now: Date = Date()) -> [TodoItem] {
        let byID = Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var seen = Set<UUID>()
        let active = activeIDs.compactMap { byID[$0] }.filter {
            !$0.isDone && ($0.dueAt.map { $0 <= now } ?? false)
        }
        return (pending + active).filter { seen.insert($0.id).inserted }
    }

    static func text(for titles: [String]) -> String {
        let lines = titles.prefix(2).map { title in
            let clean = title.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            guard titles.count > 1 else { return clean }
            return "• " + (clean.count > 16 ? String(clean.prefix(15)) + "…" : clean)
        }
        if titles.count > 2 {
            return (lines + ["另有 \(titles.count - 2) 项 · 查看待办清单"]).joined(separator: "\n")
        }
        return lines.joined(separator: "\n")
    }
}
