import AppKit
import MachO

// Subscribe before checking for an existing session so login ordering doesn't matter.
@MainActor final class Watcher: NSObject {
    private let targetID = "com.openai.codex"
    // launchd supplies a bundle-relative argv[0] and uses / as its working directory.
    private let toolURL: URL = {
        var length: UInt32 = 0
        _ = _NSGetExecutablePath(nil, &length)
        var buffer = [CChar](repeating: 0, count: Int(length))
        precondition(_NSGetExecutablePath(&buffer, &length) == 0)
        let binary = URL(fileURLWithFileSystemRepresentation: buffer, isDirectory: false, relativeTo: nil)
        return binary.resolvingSymlinksInPath().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
    }()
    private var opening = false

    func start() {
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(didLaunch(_:)),
            name: NSWorkspace.didLaunchApplicationNotification, object: nil)
        openIfNeeded()
    }

    @objc private func didLaunch(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier == targetID else { return }
        openIfNeeded()
    }

    private func openIfNeeded() {
        guard !opening,
              NSRunningApplication.runningApplications(withBundleIdentifier: targetID).contains(where: { !$0.isTerminated }),
              let toolID = Bundle(url: toolURL)?.bundleIdentifier,
              NSRunningApplication.runningApplications(withBundleIdentifier: toolID).isEmpty else { return }
        opening = true
        let config = NSWorkspace.OpenConfiguration()
        config.activates = false
        config.createsNewApplicationInstance = false
        NSWorkspace.shared.openApplication(at: toolURL, configuration: config) { _, error in
            if let error { NSLog("EdgeGuard launch failed: %@", error.localizedDescription) }
            Task { @MainActor in self.opening = false }
        }
    }
}

let watcher = Watcher()
watcher.start()
RunLoop.main.run()
