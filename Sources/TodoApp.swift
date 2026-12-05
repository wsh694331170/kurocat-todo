import AppKit
import ServiceManagement
import SwiftUI

struct TodoList: View {
    @ObservedObject var store: TodoStore
    let openBubbleSettings: () -> Void
    @State private var editing: TodoItem?
    @State private var adding = false
    @State private var selected: Set<UUID> = []
    @State private var filter = "全部"
    @State private var confirmDeletion = false

    private var visibleItems: [TodoItem] {
        let source = store.items.sorted {
            if $0.isDone != $1.isDone { return !$0.isDone }
            return ($0.dueAt ?? .distantFuture) < ($1.dueAt ?? .distantFuture)
        }
        switch filter {
        case "未完成": return source.filter { !$0.isDone }
        case "已完成": return source.filter(\.isDone)
        default: return source
        }
    }

    var body: some View {
        content
            .frame(minWidth: 600, maxWidth: .infinity, minHeight: 480, maxHeight: .infinity)
            .sheet(isPresented: $adding) { TodoEditor(store: store) }
            .sheet(item: $editing) { item in TodoEditor(store: store, item: item) }
            .alert("操作未完成", isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )) {
                Button("好", role: .cancel) { store.errorMessage = nil }
            } message: { Text(store.errorMessage ?? "") }
            .confirmationDialog("删除选中的待办？", isPresented: $confirmDeletion, titleVisibility: .visible) {
                Button("删除", role: .destructive) { deleteSelected() }
                Button("取消", role: .cancel) {}
            }
            .environment(\.locale, Locale(identifier: "zh_CN"))
            .tint(.indigo)
    }

    private var content: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 30).padding(.top, 20).padding(.bottom, 22)
            HStack(spacing: 8) {
                ForEach(["全部", "未完成", "已完成"], id: \.self) { option in
                    Button { filter = option } label: {
                        Text(option).font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(filter == option ? Color.white : Color.secondary)
                            .padding(.horizontal, 15).padding(.vertical, 8)
                            .background(filter == option ? Color.accentColor : Color.primary.opacity(0.055), in: Capsule())
                    }.buttonStyle(.plain)
                }
                Spacer()
                Text("\(store.items.filter { !$0.isDone }.count) 件待办")
                    .font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 30).padding(.bottom, 14)

            if visibleItems.isEmpty {
                emptyState.frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 9) {
                        ForEach(visibleItems) { item in
                            TodoRow(item: item, selected: selected.contains(item.id), toggle: { store.toggle(item.id) },
                                    edit: { editing = item }, select: { toggleSelection(item.id) })
                        }
                    }
                    .padding(.horizontal, 26).padding(.top, 4).padding(.bottom, 18)
                }
            }

            footer.padding(.horizontal, 30).padding(.vertical, 16)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 17).fill(LinearGradient(colors: [Color.indigo, Color.purple], startPoint: .topLeading, endPoint: .bottomTrailing))
                Image(systemName: "checklist").font(.system(size: 23, weight: .semibold)).foregroundStyle(.white)
            }.frame(width: 53, height: 53).shadow(color: .indigo.opacity(0.22), radius: 9, y: 5)
            VStack(alignment: .leading, spacing: 5) {
                Text("待办清单").font(.system(size: 26, weight: .bold, design: .rounded))
                Text(Date.now.formatted(.dateTime.locale(Locale(identifier: "zh_CN")).year().month().day().weekday(.wide)) + "  ·  把重要的事，交给桌宠记住")
                    .font(.system(size: 12)).foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: openBubbleSettings) {
                Label("提醒气泡", systemImage: "paintpalette")
                    .font(.system(size: 12, weight: .semibold)).padding(.horizontal, 11).padding(.vertical, 8)
                    .background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 11))
            }.buttonStyle(.plain).help("调整待办提醒气泡的样式和位置")
        }
    }

    private var footer: some View {
        HStack {
            if !selected.isEmpty {
                Button(role: .destructive) { confirmDeletion = true } label: {
                    Label("删除（\(selected.count)）", systemImage: "trash")
                }.buttonStyle(.borderless)
            } else {
                Label("到点后会显示独立提醒气泡", systemImage: "pawprint.fill")
                    .font(.system(size: 11)).foregroundStyle(.tertiary)
            }
            Spacer()
            Button { adding = true } label: {
                Label("新建待办", systemImage: "plus")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, 17).padding(.vertical, 10)
                    .background(LinearGradient(colors: [.indigo, .purple], startPoint: .leading, endPoint: .trailing), in: Capsule())
            }.buttonStyle(.plain).keyboardShortcut("n", modifiers: .command)
        }
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: filter == "已完成" ? "checkmark.circle" : "sparkles")
                .font(.system(size: 38, weight: .light)).foregroundStyle(Color.indigo.opacity(0.7))
            Text(filter == "已完成" ? "还没有已完成的待办" : filter == "未完成" ? "太棒了，待办都完成了" : "清单还是空的")
                .font(.system(size: 17, weight: .semibold))
            Text("点右下角「新建待办」，把要做的事记下来。")
                .font(.system(size: 12)).foregroundStyle(.secondary)
            if filter == "全部" { Button("新建第一条待办") { adding = true }.buttonStyle(.borderedProminent).tint(.indigo).padding(.top, 5) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func toggleSelection(_ id: UUID) {
        if selected.contains(id) { selected.remove(id) } else { selected.insert(id) }
    }
    private func deleteSelected() {
        if store.delete(selected) { selected.removeAll() }
    }
}

private struct TodoRow: View {
    let item: TodoItem
    let selected: Bool
    let toggle: () -> Void
    let edit: () -> Void
    let select: () -> Void

    var body: some View {
        HStack(spacing: 13) {
            Button(action: toggle) {
                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 21, weight: .regular))
                    .foregroundStyle(item.isDone ? Color.green : Color.secondary.opacity(0.55))
            }.buttonStyle(.plain)
            VStack(alignment: .leading, spacing: 7) {
                Text(item.title).font(.system(size: 14, weight: .medium))
                    .foregroundStyle(item.isDone ? Color.secondary : Color.primary)
                    .strikethrough(item.isDone).lineLimit(2)
                HStack(spacing: 5) {
                    Image(systemName: reminderIcon).font(.system(size: 10, weight: .semibold))
                    Text(reminderText).font(.system(size: 11, weight: .medium))
                    if item.notified && !item.isDone { Text("· 已提醒") }
                }.foregroundStyle(.secondary)
            }
            Spacer(minLength: 4)
            Button(action: select) {
                Image(systemName: selected ? "checkmark.square.fill" : "square")
                    .font(.system(size: 15, weight: .medium)).foregroundStyle(selected ? Color.indigo : Color.secondary.opacity(0.6))
                    .frame(width: 30, height: 30).background(Color.primary.opacity(0.045), in: Circle())
            }.buttonStyle(.plain).help("选中后可批量删除")
            Button(action: edit) {
                Image(systemName: "pencil").font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary)
                    .frame(width: 30, height: 30).background(Color.primary.opacity(0.045), in: Circle())
            }.buttonStyle(.plain).help("编辑待办")
        }
        .padding(.horizontal, 15).padding(.vertical, 12)
        .frame(minHeight: 70)
        .background(selected ? Color.indigo.opacity(0.075) : Color(nsColor: .controlBackgroundColor),
                    in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).strokeBorder(selected ? Color.indigo.opacity(0.22) : Color.primary.opacity(0.045)))
        .contentShape(RoundedRectangle(cornerRadius: 15))
        .onTapGesture(count: 2, perform: edit)
    }

    private var reminderIcon: String { item.dueAt == nil ? "bell.slash" : "bell" }
    private var reminderText: String {
        guard let due = item.dueAt else { return "不提醒" }
        let style = Date.FormatStyle().locale(Locale(identifier: "zh_CN")).hour().minute()
        if Calendar.current.isDateInToday(due) { return "今天 " + due.formatted(style) }
        return due.formatted(style.year().month().day())
    }
}

private struct TodoEditor: View {
    @ObservedObject var store: TodoStore
    var item: TodoItem?
    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var hasReminder: Bool
    @State private var due: Date
    @State private var validation = false
    @FocusState private var titleFocused: Bool

    init(store: TodoStore, item: TodoItem? = nil) {
        self.store = store
        self.item = item
        _title = State(initialValue: item?.title ?? "")
        _hasReminder = State(initialValue: item == nil || item?.dueAt != nil)
        _due = State(initialValue: item?.dueAt ?? TodoStore.defaultDue())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Image(systemName: item == nil ? "plus.circle.fill" : "pencil.circle.fill")
                    .font(.system(size: 32)).foregroundStyle(Color.indigo)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item == nil ? "新建待办" : "编辑待办").font(.system(size: 20, weight: .bold))
                    Text("记下来，剩下的交给桌宠提醒").font(.system(size: 12)).foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("要做什么？").font(.system(size: 12, weight: .semibold)).foregroundStyle(.secondary)
                TextField("例如：给植物浇水", text: $title)
                    .textFieldStyle(.plain).font(.system(size: 14)).focused($titleFocused)
                    .padding(12).background(Color.primary.opacity(0.055), in: RoundedRectangle(cornerRadius: 11))
            }
            VStack(alignment: .leading, spacing: 12) {
                Toggle(isOn: $hasReminder.animation(.easeInOut(duration: 0.2))) {
                    Label("设置提醒", systemImage: "bell.badge")
                        .font(.system(size: 13, weight: .semibold))
                }.toggleStyle(.switch).tint(.indigo)
                if hasReminder {
                    ReminderDatePicker(selection: $due)
                        .transition(.opacity.combined(with: .move(edge: .top)))
                } else {
                    Text("关闭后，这条待办不会发送到期提醒。")
                        .font(.system(size: 11)).foregroundStyle(.secondary).padding(.leading, 2)
                }
            }
            if validation { Text("请先填写待办内容。").font(.system(size: 11)).foregroundStyle(.red) }
            HStack {
                Button("取消") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(item == nil ? "添加待办" : "保存修改") { save() }
                    .buttonStyle(.borderedProminent).tint(.indigo).keyboardShortcut(.defaultAction)
            }
        }
        .padding(25).frame(width: 390)
        .onAppear { if item == nil { titleFocused = true } }
    }

    private func save() {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { validation = true; return }
        let reminder = hasReminder ? due : nil
        if item != nil, let reminder, reminder <= .now {
            let alert = NSAlert()
            alert.messageText = "提醒时间已到"
            alert.informativeText = "保存后会立即显示这条待办的提醒。"
            alert.addButton(withTitle: "立即提醒并保存")
            alert.addButton(withTitle: "修改时间")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
        }
        if store.save(id: item?.id, title: title, due: reminder) { dismiss() }
    }
}

@main
struct TodoApp {
    static func main() {
        let app = NSApplication.shared
        app.setActivationPolicy(.regular)
        let delegate = AppDelegate()
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = TodoStore()
    private lazy var presenter = ReminderPresenter(settings: store.bubbleSettings)
    private var scheduler: ReminderScheduler?
    private var window: NSWindow?
    private var statusItem: NSStatusItem?
    private var bubbleSettingsWindow: NSWindow?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let mainMenu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "显示待办清单", action: #selector(showList), keyEquivalent: "0").target = self
        appMenu.addItem(withTitle: "提醒气泡样式…", action: #selector(showSettings), keyEquivalent: ",").target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "退出待办清单", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)
        NSApp.mainMenu = mainMenu

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.image = NSImage(systemSymbolName: "checklist", accessibilityDescription: "待办清单")
        let menu = NSMenu()
        menu.addItem(withTitle: "打开待办清单", action: #selector(showList), keyEquivalent: "").target = self
        menu.addItem(withTitle: "测试提醒", action: #selector(testReminder), keyEquivalent: "").target = self
        let login = menu.addItem(withTitle: "登录时自动启动", action: #selector(toggleLogin), keyEquivalent: "")
        login.target = self
        menu.delegate = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "退出待办清单", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "").target = NSApp
        item.menu = menu
        statusItem = item
        scheduler = ReminderScheduler(store: store, presenter: presenter)
        showList()
    }

    @objc private func showList() {
        if window == nil {
            let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 700, height: 610),
                styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], backing: .buffered, defer: false)
            window.title = "待办清单"
            window.titleVisibility = .hidden
            window.titlebarAppearsTransparent = true
            window.isReleasedWhenClosed = false
            window.contentMinSize = NSSize(width: 600, height: 480)
            window.contentView = NSHostingView(rootView: TodoList(store: store, openBubbleSettings: { [weak self] in self?.showSettings() }))
            window.center()
            self.window = window
        }
        NSApp.activate(ignoringOtherApps: true)
        if window?.isMiniaturized == true { window?.deminiaturize(nil) }
        window?.makeKeyAndOrderFront(nil)
    }


    @objc private func testReminder() { presenter.show("这是待办提醒气泡的预览效果", preview: true) }

    @objc private func showSettings() {
        if bubbleSettingsWindow == nil {
            let view = BubbleSettingsView(settings: store.bubbleSettings, presenter: presenter) { [weak self] in
                self?.bubbleSettingsWindow?.close()
            }
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = "提醒气泡样式"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.setContentSize(NSSize(width: 450, height: 620))
            window.center()
            bubbleSettingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        bubbleSettingsWindow?.makeKeyAndOrderFront(nil)
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            switch service.status {
            case .enabled: try service.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default:
                guard Bundle.main.bundleURL.deletingLastPathComponent().lastPathComponent == "Applications" else {
                    showLoginMessage("请先双击 scripts/start.command，把应用安装到「应用程序」，再开启登录自启。")
                    return
                }
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch { showLoginMessage("无法更改登录启动设置：\(error.localizedDescription)") }
    }

    private func showLoginMessage(_ text: String) {
        showList()
        let alert = NSAlert()
        alert.messageText = "登录启动"
        alert.informativeText = text
        alert.addButton(withTitle: "好")
        if let window { alert.beginSheetModal(for: window) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        showList()
        return false
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

extension AppDelegate: NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {
        guard let login = menu.items.first(where: { $0.action == #selector(toggleLogin) }) else { return }
        let status = SMAppService.mainApp.status
        login.state = status == .enabled ? .on : .off
        login.title = status == .requiresApproval ? "登录时自动启动（前往系统设置授权）" : "登录时自动启动"
    }
}
