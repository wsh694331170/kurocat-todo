import AppKit
import SwiftUI

final class ReminderPresenter {
    private var panel: NSPanel?
    private var timer: Timer?
    private var expiresAt: TimeInterval = 0
    private var showingPreview = false
    private var layout: Placement?

    private let settings: BubbleSettings

    init(settings: BubbleSettings) { self.settings = settings }

    var isShowingReminder: Bool {
        !showingPreview && panel?.isVisible == true && ProcessInfo.processInfo.systemUptime < expiresAt
    }

    @discardableResult func show(_ title: String, preview: Bool = false) -> Bool {
        show(titles: [title], preview: preview)
    }

    @discardableResult func show(titles: [String], preview: Bool = false) -> Bool {
        if preview, isShowingReminder { return false }
        guard !titles.isEmpty, !NSScreen.screens.isEmpty else { return false }
        let detail = ReminderBatch.text(for: titles)
        let size = settings.fontSize
        let fill = settings.color(settings.backgroundHex)
        let ink = settings.color(settings.textHex)
        let position = settings.position
        let lines = detail.components(separatedBy: "\n")
        let font = NSFont.systemFont(ofSize: size, weight: .semibold)
        let measured = lines.map { ($0 as NSString).size(withAttributes: [.font: font]).width }.max() ?? 0
        let width = min(440, max(140, measured + size + 52))
        let height = ceil(size * 4 + 30)
        let panel = self.panel ?? NSPanel(contentRect: CGRect(x: 0, y: 0, width: width, height: height),
            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        // One level above kurocat-music's .statusBar floating window.
        panel.level = .statusBar + 1
        panel.ignoresMouseEvents = true
        panel.hidesOnDeactivate = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary]
        self.panel = panel
        showingPreview = preview
        layout = nil
        expiresAt = ProcessInfo.processInfo.systemUptime + settings.duration
        let refresh: () -> Void = { [weak self] in
            self?.reposition(width: width, height: height, preferred: position) { placement in
                SpeechBubble(text: detail, fill: fill, ink: ink, size: size,
                             position: placement.position, tailOffset: placement.tailOffset)
            }
        }
        refresh()
        panel.orderFrontRegardless()
        guard panel.isVisible else { return false }
        timer?.invalidate()
        let timer = Timer(timeInterval: 0.2, repeats: true) { _ in refresh() }
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
        if settings.soundEnabled { NSSound(named: NSSound.Name("Glass"))?.play() }
        return true
    }

    private struct Placement {
        let position: BubblePosition?
        let tailOffset: CGFloat
    }

    private func reposition(width: CGFloat, height: CGFloat, preferred: BubblePosition,
                            content: (Placement) -> SpeechBubble) {
        guard let panel else { return }
        guard ProcessInfo.processInfo.systemUptime < expiresAt else {
            panel.orderOut(nil)
            timer?.invalidate()
            timer = nil
            return
        }
        let screens = NSScreen.screens
        guard let primary = screens.first else { return }
        let anchor = petFrame(primaryTop: primary.frame.maxY)
        let screen = anchor.flatMap { pet in screens.first { $0.frame.contains(CGPoint(x: pet.midX, y: pet.midY)) } }
            ?? NSScreen.main ?? primary
        let safe = screen.visibleFrame.insetBy(dx: 12, dy: 12)
        let width = min(width, safe.width)
        let height = min(height, safe.height)
        var frame = CGRect(x: safe.maxX - width, y: safe.maxY - height, width: width, height: height)
        var placement = Placement(position: nil, tailOffset: 0)
        if let pet = anchor {
            let gap: CGFloat = 7
            let x = max(safe.minX, min(pet.midX - width / 2, safe.maxX - width))
            let y = max(safe.minY, min(pet.midY - height / 2, safe.maxY - height))
            for direction in [preferred] + [.above, .right, .left, .below].filter({ $0 != preferred }) {
                let origin: CGPoint
                switch direction {
                case .above: origin = CGPoint(x: x, y: pet.maxY + gap)
                case .below: origin = CGPoint(x: x, y: pet.minY - height - gap)
                case .left: origin = CGPoint(x: pet.minX - width - gap, y: y)
                case .right: origin = CGPoint(x: pet.maxX + gap, y: y)
                }
                let candidate = CGRect(origin: origin, size: frame.size)
                guard safe.contains(candidate) else { continue }
                frame = candidate
                let offset = direction == .above || direction == .below ? pet.midX - frame.midX : frame.midY - pet.midY
                placement = Placement(position: direction, tailOffset: offset.rounded())
                break
            }
        }
        if layout == nil || layout?.position != placement.position || layout?.tailOffset != placement.tailOffset {
            panel.contentView = NSHostingView(rootView: content(placement))
            layout = placement
        }
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }

    private func petFrame(primaryTop: CGFloat) -> CGRect? {
        let apps = NSWorkspace.shared.runningApplications.filter { app in
            let id = app.bundleIdentifier?.lowercased() ?? ""
            let name = app.localizedName?.lowercased() ?? ""
            return ["local.kurocat.friends", "com.kurocat.pet"].contains(id)
                || id.contains("oddpet") || name == "oddpet"
        }
        let pids = Set(apps.map(\.processIdentifier))
        guard !pids.isEmpty, let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] else { return nil }
        let candidates: [(Int, CGRect)] = windows.compactMap { window in
            guard let pid = window[kCGWindowOwnerPID as String] as? pid_t, pids.contains(pid),
                  let level = window[kCGWindowLayer as String] as? Int,
                  [NSWindow.Level.normal.rawValue, NSWindow.Level.floating.rawValue, NSWindow.Level.statusBar.rawValue].contains(level),
                  (window[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let bounds = window[kCGWindowBounds as String] as? NSDictionary,
                  let rect = CGRect(dictionaryRepresentation: bounds), rect.width >= 80, rect.height >= 80
            else { return nil }
            return (level, CGRect(x: rect.minX, y: primaryTop - rect.maxY, width: rect.width, height: rect.height))
        }
        return candidates.max { $0.0 < $1.0 }?.1
    }
}

final class ReminderScheduler {
    private let store: TodoStore
    private let presenter: ReminderPresenter
    private var timer: Timer?
    private var wakeObserver: NSObjectProtocol?
    private var shownWithoutSave: [UUID: Date] = [:]
    private var activeIDs: [UUID] = []
    private var nextSaveAttempt = Date.distantPast

    init(store: TodoStore, presenter: ReminderPresenter) {
        self.store = store
        self.presenter = presenter
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.check() }
        self.timer = timer
        timer.tolerance = 0.2
        RunLoop.main.add(timer, forMode: .common)
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification,
            object: nil, queue: .main) { [weak self] _ in self?.check() }
        check()
    }

    deinit {
        timer?.invalidate()
        if let wakeObserver { NSWorkspace.shared.notificationCenter.removeObserver(wakeObserver) }
    }

    private func check() {
        let now = Date()
        let due = store.due(at: now)
        let pending = due.filter { shownWithoutSave[$0.id] != $0.dueAt }
        if !presenter.isShowingReminder { activeIDs.removeAll() }
        if !pending.isEmpty {
            let batch = ReminderBatch.merge(pending: pending, activeIDs: activeIDs, items: store.items)
            if presenter.show(titles: batch.map(\.title)) {
                activeIDs = batch.map(\.id)
                for item in pending { shownWithoutSave[item.id] = item.dueAt }
                nextSaveAttempt = now
            }
        }
        let ids = Set(due.filter { shownWithoutSave[$0.id] == $0.dueAt }.map(\.id))
        guard !ids.isEmpty, now >= nextSaveAttempt else { return }
        nextSaveAttempt = now.addingTimeInterval(10)
        if store.markNotified(ids) { for id in ids { shownWithoutSave.removeValue(forKey: id) } }
    }
}
