import AppKit
import ServiceManagement

let followService = SMAppService.agent(plistName: "local.edgeguard.follow.plist")

// Quartz uses top-left coordinates. AppKit's origin is at the primary screen's bottom left.
struct Target {
    let id: Int
    let frame: CGRect
    let windowAbove: Int?

    func strip(width: CGFloat) -> CGRect {
        CGRect(x: frame.minX, y: frame.minY + 12, width: width, height: frame.height - 60)
    }

    @MainActor static func current() -> Target? {
        // The hover trigger also runs in a visible, inactive ChatGPT window.
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: "com.openai.codex")
                .first(where: { !$0.isHidden && !$0.isTerminated }),
              let top = NSScreen.screens.first?.frame.maxY,
              let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]]
        else { return nil }
        var previous: Int?
        for row in windows {
            guard row[kCGWindowLayer as String] as? Int == 0,
                  (row[kCGWindowAlpha as String] as? Double ?? 1) > 0,
                  let id = row[kCGWindowNumber as String] as? Int else { continue }
            defer { previous = id }
            guard row[kCGWindowOwnerPID as String] as? Int == Int(app.processIdentifier),
                  let bounds = row[kCGWindowBounds as String] as? [String: Any],
                  let rect = CGRect(dictionaryRepresentation: bounds as CFDictionary)
            else { continue }
            // Ignore small popovers. Their own windows stay above the guard.
            guard rect.width >= 390, rect.height >= 300 else { continue }
            let frame = CGRect(x: rect.minX, y: top - rect.maxY, width: rect.width, height: rect.height)
            return Target(id: id, frame: frame, windowAbove: previous)
        }
        return nil
    }
}

final class StripView: NSView {
    var onHover: (Bool) -> Void = { _ in }
    override init(frame: CGRect) {
        super.init(frame: frame)
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseEnteredAndExited, .activeAlways, .inVisibleRect],
                                       owner: self, userInfo: nil))
    }
    required init?(coder: NSCoder) { nil }
    override func mouseEntered(with event: NSEvent) { onHover(true) }
    override func mouseExited(with event: NSEvent) { onHover(false) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}

final class GuardPanel: NSPanel {
    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }
    init() {
        super.init(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        isReleasedWhenClosed = false
        hasShadow = false
        hidesOnDeactivate = false
        isOpaque = false
        animationBehavior = .none
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .transient]
        level = .normal
        ignoresMouseEvents = false
        acceptsMouseMovedEvents = true
        highlight(false)
    }

    func highlight(_ active: Bool) {
        // Fully clear pixels can be ignored by WindowServer for hit testing.
        backgroundColor = active ? NSColor.systemBlue.withAlphaComponent(0.32) : NSColor.black.withAlphaComponent(0.015)
    }
}

@MainActor final class Edge: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let panel = GuardPanel()
    private var item: NSStatusItem!
    private static let widths = [12, 16, 24, 32]
    private var width: CGFloat = {
        let saved = UserDefaults.standard.integer(forKey: "stripWidth")
        return CGFloat(Edge.widths.contains(saved) ? saved : 16)
    }()
    private var paused = false
    private var highlighted = false
    private var attachedID: Int?
    private var nextCheck: TimeInterval = 0
    private var refreshUntil: TimeInterval = 0
    private var timer: Timer?
    private var state = ""
    private var hovering = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        item.button?.imagePosition = .imageOnly
        let strip = StripView(frame: .zero)
        strip.onHover = { [weak self] inside in
            guard let self else { return }
            self.hovering = inside && self.panel.isVisible
            self.showIcon()
        }
        panel.contentView = strip
        showIcon()
        item.button?.setAccessibilityLabel("EdgeGuard")
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        for event in [NSWorkspace.didActivateApplicationNotification, NSWorkspace.activeSpaceDidChangeNotification,
                      NSWorkspace.didHideApplicationNotification, NSWorkspace.didUnhideApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(resetTarget), name: event, object: nil)
        }
        NotificationCenter.default.addObserver(self, selector: #selector(resetTarget),
                                                name: NSApplication.didChangeScreenParametersNotification, object: nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(onQuit(_:)),
            name: NSWorkspace.didTerminateApplicationNotification, object: nil)
        resetTarget()
    }

    @objc func onQuit(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier == "com.openai.codex" else { return }
        quit()
    }

    private func showIcon() {
        let name = paused ? "pause.circle" : (hovering ? "shield.fill" : "shield.lefthalf.filled")
        let image = NSImage(systemSymbolName: name, accessibilityDescription: "EdgeGuard")
            ?? NSImage(systemSymbolName: "shield", accessibilityDescription: "EdgeGuard")
        image?.isTemplate = true
        item.button?.image = image
    }

    @objc func resetTarget() {
        showIcon()
        if paused {
            timer?.invalidate()
            timer = nil
            detach()
            describe("Paused")
            return
        }
        if timer == nil {
            let t = Timer(timeInterval: 0.06, target: self, selector: #selector(tick), userInfo: nil, repeats: true)
            t.tolerance = 0.01
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
        // Keep the strip in place while an app switch changes the window order.
        nextCheck = 0
        refreshUntil = ProcessInfo.processInfo.systemUptime + 0.6
        tick()
    }

    private func describe(_ message: String) {
        guard state != message else { return }
        state = message
        item.button?.toolTip = "EdgeGuard · " + message
    }

    private func detach() {
        if panel.isVisible { panel.orderOut(nil) }
        if hovering { hovering = false; showIcon() }
        nextCheck = 0
        attachedID = nil
    }

    @objc func tick() {
        guard !paused else { return }
        applyInput(option: NSEvent.modifierFlags.contains(.option), mouseDown: NSEvent.pressedMouseButtons != 0)
    }

    private func applyInput(option: Bool, mouseDown: Bool) {
        if option {
            detach()
            describe("Guard bypassed")
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        let followingDrag = mouseDown && NSWorkspace.shared.frontmostApplication?.bundleIdentifier == "com.openai.codex"
        guard followingDrag || now < refreshUntil || now >= nextCheck else { return }
        guard let target = Target.current() else {
            // WindowServer can temporarily omit a window during Dock and Space transitions.
            if panel.isVisible { refreshUntil = now + 1.5 }
            detach()
            nextCheck = now + 0.35
            describe("Waiting for a ChatGPT window")
            return
        }
        let rect = target.strip(width: width)
        if rect != panel.frame { panel.setFrame(rect, display: true) }
        // WindowServer lists front to back. Place the strip directly above its owner,
        // below any other app overlapping even a small part of the edge.
        if attachedID != target.id || !panel.isVisible || target.windowAbove != panel.windowNumber {
            panel.order(.above, relativeTo: target.id)
            attachedID = target.id
        }
        nextCheck = now + 0.32
        describe("Active · \(Int(width)) pt")
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector? = nil) -> NSMenuItem {
            let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            entry.target = self
            return entry
        }
        _ = add("EdgeGuard")
        _ = add(state)
        _ = add("Hold Option to click or scroll at the edge")
        menu.addItem(.separator())
        _ = add(paused ? "Resume Protection" : "Pause Protection", #selector(toggle))
        add("Show Protected Area", #selector(mark)).state = highlighted ? .on : .off
        menu.addItem(.separator())
        _ = add("Protected Width")
        for size in Self.widths {
            let entry = add("\(size) pt", #selector(resize(_:)))
            entry.state = Int(width) == size ? .on : .off
            entry.tag = size
        }
        menu.addItem(.separator())
        let follow = add("Launch with ChatGPT", #selector(toggleFollow))
        switch followService.status {
        case .enabled: follow.state = .on
        case .requiresApproval:
            follow.state = .mixed
            follow.title = "Launch with ChatGPT (Allow in System Settings…)"
        default: follow.state = .off
        }
        _ = add("Quit EdgeGuard", #selector(quit))
    }
    @objc func toggleFollow() {
        do {
            switch followService.status {
            case .enabled: try followService.unregister()
            case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
            default:
                try followService.register()
                if followService.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            let alert = NSAlert(error: error)
            alert.messageText = "Couldn’t update the launch setting"
            alert.runModal()
        }
    }

    @objc func toggle() { paused.toggle(); resetTarget() }
    @objc func mark() { highlighted.toggle(); panel.highlight(highlighted) }
    @objc func resize(_ sender: NSMenuItem) {
        guard Self.widths.contains(sender.tag) else { return }
        width = CGFloat(sender.tag)
        UserDefaults.standard.set(sender.tag, forKey: "stripWidth")
        resetTarget()
    }
    @objc func quit() { detach(); NSApp.terminate(nil) }

}

// One-time setup from the installed bundle. Normal launches always respect the user's choice.
if let command = CommandLine.arguments.dropFirst().first,
   ["--enable-follow", "--disable-follow", "--follow-status"].contains(command) {
    do {
        if command == "--disable-follow" {
            try followService.unregister()
        } else if command == "--enable-follow" && (followService.status == .notRegistered || followService.status == .notFound) {
            try followService.register()
        }
    } catch {
        print("Unable to update registration", error)
        exit(1)
    }
    switch followService.status {
    case .enabled: print("enabled")
    case .notRegistered: print("not registered")
    case .requiresApproval: print("requires approval")
    case .notFound: print("not found")
    @unknown default: print("unknown")
    }
    exit(0)
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = Edge()
app.delegate = delegate
app.run()
