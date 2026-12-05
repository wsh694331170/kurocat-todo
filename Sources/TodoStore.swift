import Combine
import Foundation
import SwiftUI

enum BubblePosition: String, CaseIterable, Identifiable, Codable {
    case above, below, left, right
    var id: String { rawValue }
    var title: String {
        switch self { case .above: "桌宠上方"; case .below: "桌宠下方"; case .left: "桌宠左侧"; case .right: "桌宠右侧" }
    }
}

final class BubbleSettings: ObservableObject {
    @Published var backgroundHex: String { didSet { save() } }
    @Published var textHex: String { didSet { save() } }
    @Published var fontSize: Double { didSet { save() } }
    @Published var position: BubblePosition { didSet { save() } }
    @Published var duration: Double { didSet { save() } }
    @Published var soundEnabled: Bool { didSet { save() } }
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        backgroundHex = defaults.string(forKey: "bubble.background") ?? "#262238"
        textHex = defaults.string(forKey: "bubble.text") ?? "#FFFFFF"
        let savedSize = defaults.object(forKey: "bubble.fontSize") as? Double ?? 15
        fontSize = savedSize.isFinite ? min(24, max(12, savedSize)) : 15
        position = BubblePosition(rawValue: defaults.string(forKey: "bubble.position") ?? "above") ?? .above
        let savedDuration = defaults.object(forKey: "bubble.duration") as? Double ?? 10
        duration = savedDuration.isFinite ? min(300, max(2, savedDuration)) : 10
        soundEnabled = defaults.object(forKey: "bubble.sound") as? Bool ?? true
    }

    private func save() {
        defaults.set(backgroundHex, forKey: "bubble.background")
        defaults.set(textHex, forKey: "bubble.text")
        defaults.set(fontSize, forKey: "bubble.fontSize")
        defaults.set(position.rawValue, forKey: "bubble.position")
        defaults.set(duration, forKey: "bubble.duration")
        defaults.set(soundEnabled, forKey: "bubble.sound")
    }

    func color(_ hex: String) -> Color {
        let clean = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        guard let value = UInt64(clean, radix: 16) else { return .indigo }
        return Color(.sRGB, red: Double((value >> 16) & 0xff) / 255,
                     green: Double((value >> 8) & 0xff) / 255,
                     blue: Double(value & 0xff) / 255, opacity: 1)
    }
}

struct TodoItem: Codable, Identifiable {
    var id = UUID()
    var title: String
    var dueAt: Date?
    var isDone = false
    var notified = false
    var createdAt = Date()
}

final class TodoStore: ObservableObject {
    @Published private(set) var items: [TodoItem] = []
    @Published var errorMessage: String?
    let bubbleSettings = BubbleSettings()
    private let url: URL
    private var loaded = false

    init(url: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/kurocat-todo/todos.json")) {
        self.url = url
        do {
            items = try JSONDecoder().decode([TodoItem].self, from: Data(contentsOf: url))
            loaded = true
        } catch let error as CocoaError where error.code == .fileReadNoSuchFile {
            loaded = true
        } catch {
            errorMessage = "无法读取待办文件。原文件未被覆盖，请检查文件后重新打开应用。"
        }
    }

    static func defaultDue(from now: Date = Date()) -> Date {
        Date(timeIntervalSinceReferenceDate: ceil(now.timeIntervalSinceReferenceDate / 60) * 60 + 15 * 60)
    }

    @discardableResult private func commit(_ updated: [TodoItem]) -> Bool {
        guard loaded else {
            errorMessage = "待办文件未能读取，无法保存更改。"
            return false
        }
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(updated).write(to: url, options: .atomic)
            items = updated
            return true
        } catch {
            errorMessage = "无法保存待办，请检查文件夹权限或磁盘空间。"
            return false
        }
    }

    func save(id: UUID?, title: String, due: Date?) -> Bool {
        let title = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return false }
        var updated = items
        if let id {
            guard let i = updated.firstIndex(where: { $0.id == id }) else { return false }
            if updated[i].dueAt != due { updated[i].notified = false }
            updated[i].title = title
            updated[i].dueAt = due
        } else {
            updated.insert(TodoItem(title: title, dueAt: due), at: 0)
        }
        return commit(updated)
    }

    func toggle(_ id: UUID) {
        var updated = items
        guard let i = updated.firstIndex(where: { $0.id == id }) else { return }
        updated[i].isDone.toggle()
        commit(updated)
    }

    func delete(_ ids: Set<UUID>) -> Bool { commit(items.filter { !ids.contains($0.id) }) }

    func due(at now: Date) -> [TodoItem] {
        items.filter { item in
            !item.isDone && !item.notified && (item.dueAt.map { $0 <= now } ?? false)
        }.sorted { ($0.dueAt ?? .distantFuture) < ($1.dueAt ?? .distantFuture) }
    }

    @discardableResult func markNotified(_ ids: Set<UUID>) -> Bool {
        commit(items.map { item in
            var item = item
            if ids.contains(item.id) { item.notified = true }
            return item
        })
    }
}
