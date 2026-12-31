import AppKit

enum TimerCommand: String {
    case resume, stop

    enum Decision { case send, unchanged, unavailable }

    func decision(tracking: Bool?) -> Decision {
        guard let tracking else { return self == .resume ? .unavailable : .send }
        return tracking == (self == .resume) ? .unchanged : .send
    }
}

// Hubstaff can bring its window forward after the CLI has already returned.
final class BackgroundStart: NSObject {
    static let key = "backgroundStart"
    static var enabled: Bool { UserDefaults.standard.bool(forKey: key) }

    static var hasAccess: Bool {
        #if compiler(>=6.4.4)
        if #available(macOS 27.3, *) {
            let target = [kAXTrustedCheckOptionTargetBundleIdentifier as String: hubstaffBundleID]
            return AXIsProcessTrustedWithOptions(target as CFDictionary)
        }
        #endif
        return AXIsProcessTrusted()
    }

    override init() {
        super.init()
        for event in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didActivateApplicationNotification,
                      NSWorkspace.didUnhideApplicationNotification] {
            NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(hideHubstaff), name: event, object: nil)
        }
        hideWindows()
    }

    deinit { NSWorkspace.shared.notificationCenter.removeObserver(self) }

    func hideWindows() {
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: hubstaffBundleID) {
            hide(app)
        }
    }

    private func hide(_ app: NSRunningApplication) {
        // Dockless apps can stay visible after NSRunningApplication.hide().
        if Self.hasAccess {
            let target = AXUIElementCreateApplication(app.processIdentifier)
            AXUIElementSetMessagingTimeout(target, 0.2)
            if AXUIElementSetAttributeValue(target, kAXHiddenAttribute as CFString, kCFBooleanTrue) == .success { return }
        }
        app.hide()
    }

    @objc private func hideHubstaff(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.bundleIdentifier == hubstaffBundleID, Self.enabled else { return }
        hide(app)
    }
}
