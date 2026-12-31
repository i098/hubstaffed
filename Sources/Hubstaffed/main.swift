import AppKit
import SwiftUI

let cliPath = "/Applications/Hubstaff.app/Contents/MacOS/HubstaffCLI"
let hubstaffURL = URL(fileURLWithPath: "/Applications/Hubstaff.app")
let pollInterval: TimeInterval = 10

struct Status: Decodable {
    struct Project: Decodable {
        let id: Int?
        let name: String
        let tracked_today: String
    }
    let active_project: Project?
    let tracking: Bool

    var seconds: Int {
        (active_project?.tracked_today ?? "0").split(separator: ":").reduce(0) { $0 * 60 + (Int($1) ?? 0) }
    }
}

let cliQueue = DispatchQueue(label: "hubstaff-cli")

func runCLI(_ command: String, autostart: Bool = false) -> Data? {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: cliPath)
    process.arguments = autostart ? ["--autostart", command] : [command]
    let pipe = Pipe()
    process.standardOutput = pipe
    process.standardError = FileHandle.nullDevice
    guard (try? process.run()) != nil else { return nil }
    // The CLI waits on Hubstaff over IPC; do not let a hung app block the queue.
    let timeout = DispatchWorkItem { process.terminate() }
    DispatchQueue.global().asyncAfter(deadline: .now() + 5, execute: timeout)
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    timeout.cancel()
    return process.terminationStatus == 0 ? data : nil
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let trackingImage = NSImage(systemSymbolName: "stopwatch.fill", accessibilityDescription: "Hubstaff timer running")
    let stoppedImage = NSImage(systemSymbolName: "stopwatch", accessibilityDescription: "Hubstaff timer stopped")
    let projectItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    let toggleItem = NSMenuItem(title: "", action: #selector(toggleTracking), keyEquivalent: "")

    var status: Status?
    var startDate = Date()
    var polling = false
    let dock = DockModel()
    let utility = DisplayUtility()
    let configurations = Configurations()
    let progress = WeeklyProgress()
    private var startPending = false
    private var backgroundStart: BackgroundStart?
    var lastTick = Date()
    var settingsWindow: NSWindow?
    var startReminder: NSAlert?

    func applicationDidFinishLaunching(_ notification: Notification) {
        configurations.prepare(dock: dock, utility: utility)
        if dock.pending == nil && HubstaffDock.nativeLocation == .neither {
            dock.pending = .neither
        }
        let button = statusItem.button!
        let size = NSFont.menuBarFont(ofSize: 0).pointSize
        button.font = .monospacedDigitSystemFont(ofSize: size, weight: .regular)
        button.imagePosition = .imageLeading

        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        projectItem.isEnabled = false
        let openItem = NSMenuItem(title: "Open Hubstaff", action: #selector(openHubstaff), keyEquivalent: "")
        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        let quitItem = NSMenuItem(title: "Quit \(appName)", action: #selector(quit), keyEquivalent: "q")
        for item in [toggleItem, openItem, settingsItem, quitItem] { item.target = self }
        menu.items = [projectItem, .separator(), toggleItem, openItem, .separator(), settingsItem, quitItem]
        statusItem.menu = menu

        render()
        poll()
        for (interval, action) in [(pollInterval, #selector(poll)), (1, #selector(tick))] {
            let timer = Timer(timeInterval: interval, target: self, selector: action, userInfo: nil, repeats: true)
            timer.tolerance = interval / 10
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    @objc func poll() {
        guard !polling else { return }
        polling = true
        cliQueue.async {
            let new = runCLI("status").flatMap { try? JSONDecoder().decode(Status.self, from: $0) }
            DispatchQueue.main.async {
                self.polling = false
                self.apply(new)
            }
        }
    }

    func apply(_ new: Status?) {
        if let new {
            let start = Date(timeIntervalSinceNow: -Double(new.seconds))
            // Whole-second readings jitter; only resync on a real difference.
            if status?.tracking != new.tracking || abs(start.timeIntervalSince(startDate)) > 1.5 {
                startDate = start
            }
        }
        status = new
        if settingsWindow?.isVisible == true && UserDefaults.standard.bool(forKey: WeeklyPlan.enabledKey) {
            cliQueue.async {
                let seconds = new.flatMap { status in
                    status.active_project?.id.flatMap { WeeklyProgress.tracked(projectID: $0, today: status.seconds) }
                }
                DispatchQueue.main.async { self.progress.seconds = seconds }
            }
        }
        utility.update(tracking: new?.tracking == true)
        render()
        applyPendingDock()
    }

    @objc func tick() {
        let now = Date()
        let previous = lastTick
        lastTick = now
        switch Schedule.action(after: previous, through: now) {
        case .start:
            send(.resume, scheduled: true)
        case .remind:
            if status?.tracking != true { remindToStart() }
        case .stop:
            if let startReminder, NSApp.modalWindow === startReminder.window { NSApp.abortModal() }
            send(.stop, scheduled: true)
        case nil:
            break
        }
        render()
    }

    func applyPendingDock() {
        guard let location = dock.pending, !dock.applying, status?.tracking != true else { return }
        dock.applying = true
        cliQueue.async {
            // Restarting Hubstaff would stop a running timer, so check again right before doing it.
            let fresh = runCLI("status").flatMap { try? JSONDecoder().decode(Status.self, from: $0) }
            let safe = fresh?.tracking == false || !HubstaffDock.isRunning
            let nativeError = safe ? HubstaffDock.setNativeLocation(location) : nil
            // A manual confirmation in System Settings must not block timer commands.
            DispatchQueue.global(qos: .userInitiated).async {
                let error = nativeError ?? (safe ? HubstaffDock.updateMenuControl(for: location) : nil)
                DispatchQueue.main.async {
                    self.dock.applying = false
                    self.dock.location = HubstaffDock.location
                    if safe { self.dock.pending = nil }
                    if let error { self.showAlert("Could not change Hubstaff’s icons", error) }
                }
            }
        }
    }

    /// Runs outside the timer callback and main queue so the clock and schedule keep going behind the alert.
    func onRunLoop(_ block: @escaping () -> Void) {
        RunLoop.main.perform(block)
        CFRunLoopWakeUp(CFRunLoopGetMain())
    }

    func showAlert(_ title: String, _ text: String) {
        onRunLoop {
            let alert = NSAlert()
            alert.messageText = title
            alert.informativeText = text
            NSApp.activate(ignoringOtherApps: true)
            alert.runModal()
        }
    }

    func remindToStart() {
        onRunLoop {
            let alert = NSAlert()
            alert.messageText = "Start the Hubstaff timer?"
            alert.addButton(withTitle: "Start Timer")
            alert.addButton(withTitle: "Not Now")
            NSApp.activate(ignoringOtherApps: true)
            self.startReminder = alert
            defer { self.startReminder = nil }
            if alert.runModal() == .alertFirstButtonReturn, self.status?.tracking != true { self.send(.resume) }
        }
    }

    @objc func render() {
        let tracking = status?.tracking ?? false
        let format = TimerFormat.current
        let seconds = status.map { tracking ? max(0, Int(Date().timeIntervalSince(startDate))) : $0.seconds }
        let title = format.title(seconds: seconds)
        let button = statusItem.button!
        button.imagePosition = format == .hidden ? .imageOnly : .imageLeading
        if button.title != title { button.title = title }
        button.image = tracking ? trackingImage : stoppedImage
        projectItem.title = status == nil ? "Hubstaff is not responding" : status?.active_project?.name ?? "No project selected"
        toggleItem.title = tracking ? "Stop Timer" : "Start Timer"
        toggleItem.isEnabled = status != nil && !startPending
    }

    func menuWillOpen(_ menu: NSMenu) { poll() }

    @objc func toggleTracking() {
        guard !startPending else { return }
        send(status?.tracking == true ? .stop : .resume)
    }

    func send(_ command: TimerCommand, scheduled: Bool = false) {
        let starting = command == .resume
        if starting {
            guard !startPending else { return }
            startPending = true
            toggleItem.isEnabled = false
        }
        cliQueue.async {
            let current = runCLI("status")
            let launch = current == nil && starting && scheduled && !HubstaffDock.isRunning
            if launch { self.prepareBackgroundStart() }
            let data = launch ? runCLI("status", autostart: true) : current
            let fresh = data.flatMap { try? JSONDecoder().decode(Status.self, from: $0) }
            let decision = command.decision(tracking: fresh?.tracking)
            if starting && !launch && decision == .send { self.prepareBackgroundStart() }
            let ok = decision == .unchanged || (decision == .send && runCLI(command.rawValue) != nil)
            DispatchQueue.main.async {
                if starting {
                    self.startPending = false
                    self.finishBackgroundStart(success: ok)
                }
                if decision == .unchanged {
                    self.apply(fresh)
                    return
                }
                if !ok {
                    self.showAlert("Could not \(starting ? "start" : "stop") the timer", "Hubstaff did not respond.")
                }
                self.poll()
            }
        }
    }

    private func prepareBackgroundStart() {
        guard BackgroundStart.enabled else { return }
        DispatchQueue.main.sync { self.backgroundStart = BackgroundStart() }
    }

    private func finishBackgroundStart(success: Bool) {
        guard let current = backgroundStart else { return }
        guard success, BackgroundStart.enabled else { backgroundStart = nil; return }
        current.hideWindows()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak current] in
            if BackgroundStart.enabled { current?.hideWindows() }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak current] in
            if self.backgroundStart === current { self.backgroundStart = nil }
        }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        utility.checkAccess(onReturn: true)
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        openSettings()
        return true
    }

    @objc func openSettings() {
        configurations.refreshLogin()
        if dock.pending == nil { dock.location = HubstaffDock.location }
        if settingsWindow == nil {
            let view = SettingsView(dock: dock, utility: utility, configurations: configurations, progress: progress) { [weak self] in self?.poll() }
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.title = appName
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate(ignoringOtherApps: true)
        settingsWindow?.makeKeyAndOrderFront(nil)
        poll()
    }

    @objc func openHubstaff() {
        backgroundStart = nil
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: hubstaffBundleID) where app.isHidden {
            app.unhide()
        }
        NSWorkspace.shared.openApplication(at: hubstaffURL, configuration: .init())
    }

    func applicationWillTerminate(_ notification: Notification) {
        utility.update(tracking: false)
    }

    @objc func quit() { NSApp.terminate(nil) }
}

let app = NSApplication.shared
// Finder can open a second copy while the login agent is still starting.
if let id = Bundle.main.bundleIdentifier {
    let instances = NSRunningApplication.runningApplications(withBundleIdentifier: id)
    let first = instances.min { a, b in
        if a.launchDate == b.launchDate { return a.processIdentifier < b.processIdentifier }
        return (a.launchDate ?? .distantPast) < (b.launchDate ?? .distantPast)
    }
    if let first, first.processIdentifier != getpid() { exit(0) }
}
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
